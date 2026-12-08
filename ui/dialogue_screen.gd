class_name DialogueScreen
extends CasePanel
## The conversation screen (M2-4; spec docs/specs/M2-4.md). Shows one
## DialogueSession on the shared CasePanel and sends every effect to the
## orchestrator's story_command, which applies and records it. Thin: it picks
## nothing (Dialogue.for_person does) and never touches the case state itself.
##
## `game` is duck-typed like Hud.game: get_story(), story_command(cmd, arg),
## text_scale(). Every shown line passes through the narrative provider's
## rephrase (offline: unchanged); the result is shown, never stored.

signal closed

var person := ""
var dir := Dialogue.DIR  # the fixture's template shot points this at a directory with no files
var session: DialogueSession = null

var _game = null
var _story: StoryDirector = null
var _cast := {}
var _ctx := {}
var _dry := {}  # person -> true: a conversation ended with their clue still held (this play session only)
var _shown := {}


## The conversation sits at the foot of the screen, so the panel never
## covers Clay and the person he talks to (the camera keeps him centred).
func _init() -> void:
	super._init()
	var center: Control = _frame.get_parent()
	center.remove_child(_frame)
	var foot := VBoxContainer.new()
	foot.set_anchors_preset(Control.PRESET_FULL_RECT)
	foot.offset_bottom = -(MARGIN + 28.0)  # clear of the HUD hint row
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	foot.add_child(_frame)
	add_child(foot)
	center.queue_free()


## False when the person has nothing to say at all (the screen stays shut).
func open(p_person: String, game) -> bool:
	_game = game
	_story = game.get_story()
	if _story == null or _story.state == null:
		return false
	person = p_person
	_cast = StoryDirector.load_cast()
	var trust := _story.trust_of(person)
	var file := Dialogue.for_person(_story.case, _story.state, person, _cast, _dry.has(person), dir, trust)
	_ctx = Dialogue.context(_story.case, _story.state, person, trust)
	session = DialogueSession.new()
	if not session.start(file, _ctx):
		session = null
		return false
	_send(session.opening_effects)
	if session.is_done():
		_close()
		return true
	_show()
	return true


## "ui_accept", "ui_cancel", "ui_up", "ui_down" (the bare CasePanel names work too).
func handle_action(action: String) -> void:
	if session == null:
		return
	var a := action.trim_prefix("ui_")
	match a:
		"up", "down":
			super.handle_action(a)
			_shown["cursor"] = index
		"accept":
			var choices: Array = session.view()["choices"]
			if choices.is_empty():
				_send(session.advance())
			else:
				_send(session.choose(clampi(index, 0, choices.size() - 1)))
			_step_done()
		"cancel":
			# Backing out cannot lose a clue: the node's pending effects fire first.
			_send(session.finish())
			_step_done()


## {"title", "body", "choices", "cursor"} as shown now (tests).
func shown() -> Dictionary:
	return _shown.duplicate(true)


## The panel content for one line: speaker, text, the choices when showing.
static func content_for(title: String, body: String, choices: Array, _pad: bool = false) -> Dictionary:
	var hints: Array = [["accept", "Choose" if not choices.is_empty() else "Next"], ["cancel", "Leave"]]
	if not choices.is_empty():
		hints.push_front(["move", "Pick"])
	return {"tag": "", "title": title, "body": body, "rows": choices.duplicate(), "hints": hints}


func _step_done() -> void:
	if session.is_done():
		_close()
	else:
		_show()


func _show() -> void:
	var v := session.view()
	var who := String(v["who"])
	var title := "Notebook" if who == "note" else Dialogue.person_name(_cast, who)
	var key := "%s/%s/%d" % [person, String(v["node"]), int(v["line"])]
	var body := _rephrase(key, Dialogue.render(String(v["text"]), _cast))
	var choices: Array = []
	for c in v["choices"]:
		choices.append(Dialogue.render(String(c), _cast))
	var scale := 1.0
	if _game != null and _game.has_method("text_scale"):
		scale = float(_game.text_scale())
	show_panel(content_for(title, body, choices), scale)
	_shown = {"title": title, "body": body, "choices": choices, "cursor": index}


## Effects are commands: find, trust and quest go through the orchestrator.
func _send(effects: Array) -> void:
	for e in effects:
		var effect := String(e)
		var word := effect.get_slice(":", 0)
		var arg := effect.substr(word.length() + 1)
		match word:
			"find":
				if _game.story_command("find", arg):
					session.found_any = true
			"trust":
				_game.story_command("trust", "%s|%d" % [person, int(arg)])
				_ctx["trust"] = _story.trust_of(person)
			"quest":
				_game.story_command("quest", arg)


func _close() -> void:
	# The last line of defence (spec, for_person rule 3): a conversation that
	# ended with the person still holding an available clue and nothing found
	# falls to the template next time.
	if session != null and not session.found_any and _story != null and _story.state != null:
		for c in _story.state.available(_story.case):
			if String(c["source"]) == "talk:%s" % person:
				_dry[person] = true
				break
	session = null
	hide_panel()
	closed.emit()


## The narrative provider (autoload Narrative, NarrativeProvider.rephrase) may rephrase a selected line for display; it never
## selects one and its result is never stored. Offline it returns the text.
func _rephrase(key: String, text: String) -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var narrative: Node = tree.root.get_node_or_null("Narrative") if tree != null and tree.root != null else null
	if narrative == null:
		return text  # tests, before the autoloads are in the tree
	return narrative.rephrase(key, text)

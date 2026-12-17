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
##
## M2-7: while the person has an open lie (Interview.can_present), every
## choice list ends with "Present evidence...", and a conversation that would
## end with no choices ends on "Present evidence..." / "Leave" instead. The
## evidence list sends the `present` command; what it shows comes from
## Interview.judge (asked first) and the state after the command.

signal closed

const PRESENT_ROW := "Present evidence..."
const LEAVE_ROW := "Leave"
const EMPTY_HOLDINGS := "Nothing to show them yet."
const EVIDENCE_ROWS := 8

var person := ""
var dir := Dialogue.DIR  # the fixture's template shot points this at a directory with no files
var session: DialogueSession = null

var _game = null
var _story: StoryDirector = null
var _cast := {}
var _ctx := {}
var _dry := {}  # person -> true: a conversation ended with their clue still held (this play session only)
var _shown := {}
var _mode := "talk"      # "talk", "evidence", "deflect", "caught", "named" (M2-8)
var _closing := false    # talk mode: the session ended and the closing list shows
var _holdings: Array = []  # evidence mode: clue ids, rows in this order
var _evidence_at := 0    # cursor in the evidence list, kept across a deflection
var _wrong := {}         # person -> wrong presentations seen this play session (deflect lines cycle)
var _caught_clue := ""   # caught mode: the interview clue just found
var _last_body := ""     # the last talk line, kept above the closing list
var _last_who := ""      # who said it (M2-11)
var _hints_on := false   # M2-11: Story-mode hints (main passes CaseHints.enabled; never read here)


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
	_mode = "talk"
	_closing = false
	_caught_clue = ""
	_cast = StoryDirector.load_cast()
	var trust := _story.trust_of(person)
	var file := Dialogue.for_person(_story.case, _story.state, person, _cast, _dry.has(person), dir, trust, _more())
	_ctx = Dialogue.context(_story.case, _story.state, person, trust, _more())
	session = DialogueSession.new()
	if not session.start(file, _ctx):
		session = null
		return false
	_send(session.opening_effects)
	_step_done()
	return true


## Plays one node of the person's own file and closes after it (M2-8: the
## named suspect answers the accusation from their `named` node). No evidence
## list and no closing list. False when the file or the node is missing.
func open_node(p_person: String, game, node_id: String) -> bool:
	_game = game
	_story = game.get_story()
	if _story == null or _story.state == null:
		return false
	person = p_person
	_mode = "named"
	_closing = false
	_caught_clue = ""
	_cast = StoryDirector.load_cast()
	var file := Dialogue.load_file(person, dir)
	if file.is_empty():
		return false
	_ctx = Dialogue.context(_story.case, _story.state, person, _story.trust_of(person), _more())
	session = DialogueSession.new()
	if not session.play_node(file, _ctx, node_id):
		session = null
		return false
	_send(session.opening_effects)
	_step_done()
	return true


## M2-11: Story-mode hints on or off. Main calls this on open and when the
## difficulty changes; an open conversation redraws its mark at once.
func set_hints(on: bool) -> void:
	_hints_on = on
	if visible and session != null:
		_content.erase("title_mark")
		_content.erase("hint_line")
		_mark(_content, _marked_speaker())
		var row := index
		var top := _top
		_layout()
		index = row
		_top = top
		_keep_in_view()
		_footer.text = footer_text()
		_refresh_rows()


## M2-11: the person's own line is marked while evidence in hand contradicts
## an open lie of theirs (CaseHints.contradicted_lines; empty with hints off or
## once the lie is caught). The mark says that it is contradicted, never by what.
func is_contradicted() -> bool:
	return _story != null and _story.state != null and _mode != "named" \
		and not CaseHints.contradicted_lines(_story.case, _story.state, person, _hints_on).is_empty()


## Who speaks the text shown now: the person (talk line, closing list, evidence prompt) or not.
func _marked_speaker() -> String:
	match _mode:
		"evidence":
			return person
		"talk":
			if _closing:
				return _last_who
			return String(session.view()["who"]) if session != null and not session.is_done() else ""
	return ""


func _mark(content: Dictionary, who: String) -> void:
	if who == person and is_contradicted():
		content["title_mark"] = true
		content["hint_line"] = CaseText.hint("interview_mark")


## "ui_accept", "ui_cancel", "ui_up", "ui_down" (the bare CasePanel names work too).
func handle_action(action: String) -> void:
	if session == null:
		return
	var a := action.trim_prefix("ui_")
	if (a != "up" and a != "down") or _mode == "deflect":
		give_feedback(a)  # M4-3: up and down get theirs from super
	match a:
		"up", "down":
			if _mode == "deflect":
				return
			super.handle_action(a)
			_shown["cursor"] = index
			if _mode == "evidence":
				_evidence_at = index
		"accept":
			match _mode:
				"evidence":
					if not _holdings.is_empty():
						_present(String(_holdings[clampi(index, 0, _holdings.size() - 1)]))
					return
				"deflect":
					_show_evidence()
					return
			if _closing:
				if index == 0:
					_show_evidence()
				else:
					_close()
				return
			var choices: Array = session.view()["choices"]
			if not choices.is_empty() and _present_row() and index == choices.size():
				_show_evidence()
				return
			if choices.is_empty():
				_send(session.advance())
			else:
				_send(session.choose(clampi(index, 0, choices.size() - 1)))
			_step_done()
		"cancel":
			match _mode:
				"evidence", "deflect":
					_mode = "talk"
					_show()
					return
			if _closing:
				_close()
				return
			# Backing out cannot lose a clue: the node's pending effects fire first.
			_send(session.finish())
			_step_done(true)


## {"title", "body", "choices", "cursor", "mode"} as shown now (tests).
func shown() -> Dictionary:
	return _shown.duplicate(true)


## The panel content for one line: speaker, text, the choices when showing.
static func content_for(title: String, body: String, choices: Array, _pad: bool = false) -> Dictionary:
	var hints: Array = [["accept", "Choose" if not choices.is_empty() else "Next"], ["cancel", "Leave"]]
	if not choices.is_empty():
		hints.push_front(["move", "Pick"])
	return {"tag": "", "title": title, "body": body, "rows": choices.duplicate(), "hints": hints}


## After a step: close, offer the closing list (an open lie), or show the line.
## `leaving` (cancel) closes even when a lie is open.
func _step_done(leaving: bool = false) -> void:
	if session.is_done():
		if _mode == "caught":
			_end_caught()
		elif not leaving and _present_row():
			_closing = true
			_show()
		else:
			_close()
	else:
		_show()


## True while this person has an open lie (the "Present evidence..." row shows).
func _present_row() -> bool:
	return _story != null and _story.state != null and _mode == "talk" \
		and Interview.can_present(_story.case, _story.state, person)


func _text_scale() -> float:
	if _game != null and _game.has_method("text_scale"):
		return float(_game.text_scale())
	return 1.0


func _show() -> void:
	if _mode == "talk" and _closing:
		var title := Dialogue.person_name(_cast, person)
		var rows: Array = [PRESENT_ROW, LEAVE_ROW]
		var body := _last_body
		var closing := content_for(title, body, rows)
		_mark(closing, _last_who)
		show_panel(closing, _text_scale())
		_shown = {"title": title, "body": body, "choices": rows, "cursor": index, "mode": "talk"}
		return
	var v := session.view()
	var who := String(v["who"])
	var title := "Notebook" if who == "note" else Dialogue.person_name(_cast, who)
	var key := "%s/%s/%d" % [person, String(v["node"]), int(v["line"])]
	var body := _rephrase(key, Dialogue.render(String(v["text"]), _cast))
	var choices: Array = []
	for c in v["choices"]:
		choices.append(Dialogue.render(String(c), _cast))
	if not choices.is_empty() and _present_row():
		choices.append(PRESENT_ROW)
	var content := content_for(title, body, choices)
	_mark(content, who)
	show_panel(content, _text_scale())
	_shown = {"title": title, "body": body, "choices": choices, "cursor": index, "mode": _mode}
	if _mode == "talk":
		_last_body = body
		_last_who = who


# --- presenting evidence (M2-7) -------------------------------------------------

## Straight to the evidence list (the interview fixture). Only while a lie is open.
func open_evidence() -> void:
	if session != null and _present_row():
		_show_evidence()


## The person's interview block for an open lie, authored; {} when none.
func _interview_block(clue_id: String) -> Dictionary:
	var file := Dialogue.load_file(person, dir)
	if file.is_empty() or not Dialogue.check(file, _cast).is_empty():
		return {}
	var block = file.get("interview", {}).get(clue_id, {})
	if not (block is Dictionary) or block.is_empty():
		return {}
	var out: Dictionary = block.duplicate(true)
	out["file"] = file
	return out


## The evidence list: the person's prompt, then what Clay holds by title.
func _show_evidence() -> void:
	_mode = "evidence"
	_holdings = Interview.holdings(_story.case, _story.state)
	var open := Interview.open_clues(_story.case, _story.state, person)
	var prompt := InterviewTemplates.prompt(person)
	if not open.is_empty():
		var block := _interview_block(String(open[0]))
		if String(block.get("prompt", "")) != "":
			prompt = String(block["prompt"])
	var title := Dialogue.person_name(_cast, person)
	var body := _rephrase("%s/interview/prompt" % person, Dialogue.render(prompt, _cast))
	var rows: Array = []
	var texts: Array = []
	var presented: Array = _story.interviews.get(person, {}).get("presented", [])
	for id in _holdings:
		var t := String(CaseText.clue(_story.case, CaseState.clue(_story.case, String(id)), _cast)["title"])
		rows.append({"text": t, "dim": presented.has(id)})
		texts.append(t)
	var hints: Array = [["cancel", "Back"]]
	if _holdings.is_empty():
		body = EMPTY_HOLDINGS
	else:
		hints = [["move", "Pick"], ["accept", "Present"], ["cancel", "Back"]]
	var content := {"tag": "Present evidence", "title": title, "body": body, "rows": rows, "hints": hints,
		"max_rows": EVIDENCE_ROWS}
	_mark(content, person)
	show_panel(content, _text_scale())
	if not _holdings.is_empty():
		index = clampi(_evidence_at, 0, _holdings.size() - 1)
		_keep_in_view()
		_footer.text = footer_text()
		_refresh_rows()
	_shown = {"title": title, "body": body, "choices": texts, "cursor": index, "mode": "evidence",
		"dim": _dim_rows(rows)}


static func _dim_rows(rows: Array) -> Array:
	var out: Array = []
	for i in rows.size():
		if bool(rows[i]["dim"]):
			out.append(i)
	return out


## Judge first (what to show), then the command applies it.
func _present(clue_id: String) -> void:
	var verdict := Interview.judge(_story.case, _story.state, person, clue_id)
	_game.story_command("present", "%s|%s" % [person, clue_id])
	var interview := String(verdict["interview"])
	if String(verdict["result"]) == "caught" and _story.state.found.has(interview):
		_play_caught(interview)
		return
	var open := Interview.open_clues(_story.case, _story.state, person)
	var n := int(_wrong.get(person, 0))
	_wrong[person] = n + 1
	var line := InterviewTemplates.deflect(person, clue_id, n)
	if not open.is_empty():
		var block := _interview_block(String(open[0]))
		var authored: Array = block.get("deflect", [])
		if not authored.is_empty():
			line = String(authored[n % authored.size()])
	_mode = "deflect"
	var title := Dialogue.person_name(_cast, person)
	var body := _rephrase("%s/interview/deflect/%d" % [person, n], Dialogue.render(line, _cast))
	show_panel({"tag": "", "title": title, "body": body, "rows": [], "hints": [["accept", "Back"]]}, _text_scale())
	_shown = {"title": title, "body": body, "choices": [], "cursor": 0, "mode": "deflect"}


## The lie is caught: the authored caught node, else the template's.
func _play_caught(clue_id: String) -> void:
	_mode = "caught"
	_closing = false
	_caught_clue = clue_id
	var block := _interview_block(clue_id)
	var file: Dictionary = block.get("file", {})
	var node := String(block.get("caught", ""))
	if file.is_empty() or node == "":
		file = InterviewTemplates.caught_file(_story.case, CaseState.clue(_story.case, clue_id), person, _cast)
		node = InterviewTemplates.NODE
	_ctx = Dialogue.context(_story.case, _story.state, person, _story.trust_of(person), _more())
	session = DialogueSession.new()
	session.found_any = true
	if not session.play_node(file, _ctx, node):
		_end_caught()
		return
	_send(session.opening_effects)
	if session.is_done():
		_end_caught()
	else:
		_show()


func _end_caught() -> void:
	var text := "Lie caught: %s" % Dialogue.person_name(_cast, person)
	if _game != null and _game.has_method("toast"):
		_game.toast(text)
	_shown["toast"] = text
	var keep := _shown.duplicate(true)
	_close()
	_shown = keep


## What the story and the city know about this meeting (M3-2): the marks,
## M3-5: the quest rows (live) and the quests on offer,
## live, and, when the game can say (M3-4: `person_slot`, `person_mood`), the
## routine slot the person is met in and their zone's mood.
func _more() -> Dictionary:
	var more := {"marks": _story.marks, "quests": _story.quests, "offered": _story.quests_offered()}  # M3-5: quests live
	if _game != null and _game.has_method("person_slot"):
		more["at"] = String(_game.person_slot(person))
	if _game != null and _game.has_method("person_mood"):
		more["mood"] = String(_game.person_mood(person))
	return more


## Effects are commands: find, trust, quest and mark go through the orchestrator.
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
			"mark":
				_game.story_command("mark", arg)  # ctx["marks"] is Story's own list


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
	_mode = "talk"
	_closing = false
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

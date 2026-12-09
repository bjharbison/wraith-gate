class_name DialogueSession
extends RefCounted
## One conversation over a dialogue file (M2-4; spec docs/specs/M2-4.md).
##
## A session never changes the case state itself: advance() and choose()
## return the effects that fired, the caller sends them (main.story_command),
## and because ctx["state"] is the live CaseState, later conditions see the
## result. Pure: no autoload, no node.
##
## How a node plays: lines whose conditions hold are shown in order, one per
## press. After the last one the node's effects fire, then the choices whose
## conditions hold are listed. With no choice to list, the node's goto is
## followed, or the conversation ends. A node with no line that holds goes
## straight to its effects.

var found_any := false  # set by the screen when a find command succeeded
## Effects fired by start() itself (an entry node with no line that holds).
var opening_effects: Array = []

var _file := {}
var _ctx := {}
var _node_id := ""
var _lines: Array = []    # [{"who", "text", "index"}] that hold, for the current node
var _at := 0
var _fired := false       # the current node's effects have fired
var _choices: Array = []  # [{"text", "effects", "goto"}] listed now
var _done := true
var _idle := false
var _depth := 0


## False when this person has nothing to say at all.
func start(file: Dictionary, ctx: Dictionary) -> bool:
	_file = file
	_ctx = ctx
	found_any = false
	opening_effects = []
	_done = false
	_idle = false
	var entry := Dialogue.entry_node(file, ctx)
	if entry != "":
		opening_effects = _enter(entry)
		return true
	var idle := Dialogue.idle_line(file, ctx)
	if idle != "":
		_idle = true
		_node_id = ""
		_lines = [{"who": String(ctx.get("person", "")), "text": idle, "index": 0}]
		_at = 0
		_fired = true
		_choices = []
		return true
	_done = true
	return false


## Starts a session at a given node (M2-7: an interview's `caught` node).
## False when the node does not exist. Effects the node fires on entry are in
## opening_effects, as with start().
func play_node(file: Dictionary, ctx: Dictionary, node_id: String) -> bool:
	_file = file
	_ctx = ctx
	found_any = false
	opening_effects = []
	_done = false
	_idle = false
	_depth = 0
	if _node(node_id).is_empty():
		_done = true
		return false
	opening_effects = _enter(node_id)
	return true


## {"who", "text" (raw), "choices": [String], "done", "node", "line"}.
## "choices" is non-empty only when the current node's lines are finished.
func view() -> Dictionary:
	var texts: Array = []
	for c in _choices:
		texts.append(String(c["text"]))
	var line: Dictionary = _lines[mini(_at, _lines.size() - 1)] if not _lines.is_empty() else {}
	return {"who": String(line.get("who", "")), "text": String(line.get("text", "")), "choices": texts,
		"done": _done, "node": _node_id, "line": int(line.get("index", 0))}


func is_done() -> bool:
	return _done


## The next line. Returns the effects this step fired ([] mostly).
func advance() -> Array:
	if _done or not _choices.is_empty():
		return []
	if _at < _lines.size() - 1:
		_at += 1
		return []
	if _idle:
		_done = true
		return []
	var out := _fire()
	out.append_array(_after_lines())
	return out


## Picks view()["choices"][index]: returns that choice's effects (and any a
## lineless node it leads to fires), then moves on.
func choose(index: int) -> Array:
	if _done or index < 0 or index >= _choices.size():
		return []
	var c: Dictionary = _choices[index]
	_choices = []
	var out: Array = (c.get("effects", []) as Array).duplicate()
	var to := String(c.get("goto", ""))
	if to == "":
		_done = true
	else:
		out.append_array(_enter(to))
	return out


## Backing out (Decision 4): the current node's effects that have not fired
## yet fire now, and the conversation ends. Returns them.
func finish() -> Array:
	var out: Array = []
	if not _done and not _fired:
		out = _fire()
	_done = true
	_choices = []
	return out


## True while the current node still has effects that have not fired.
func has_pending() -> bool:
	return not _done and not _fired and not _node(_node_id).get("effects", []).is_empty()


func _node(id: String) -> Dictionary:
	return _file.get("nodes", {}).get(id, {})


## Enters a node. A node with no line that holds fires at once and moves on;
## returns what fired on the way.
func _enter(id: String) -> Array:
	_depth += 1
	if _depth > 64:  # Dialogue.check refuses goto loops; this only stops a broken template
		_done = true
		return []
	var node := _node(id)
	if node.is_empty():
		_done = true
		return []
	_node_id = id
	_lines = []
	var lines: Array = node.get("lines", [])
	for i in lines.size():
		if Dialogue.all_hold(lines[i].get("when", []), _ctx):
			_lines.append({"who": String(lines[i].get("who", "")), "text": String(lines[i].get("text", "")), "index": i})
	_at = 0
	_fired = false
	_choices = []
	if not _lines.is_empty():
		_depth = 0
		return []
	var out := _fire()
	out.append_array(_after_lines())
	_depth = 0
	return out


func _fire() -> Array:
	_fired = true
	return (_node(_node_id).get("effects", []) as Array).duplicate()


## After the last line (and the effects): list choices, else follow the goto,
## else end.
func _after_lines() -> Array:
	var node := _node(_node_id)
	_choices = []
	for c in node.get("choices", []):
		if Dialogue.all_hold(c.get("when", []), _ctx):
			_choices.append(c)
	if not _choices.is_empty():
		return []
	var to := String(node.get("goto", ""))
	if to == "":
		_done = true
		return []
	return _enter(to)

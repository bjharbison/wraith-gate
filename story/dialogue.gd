class_name Dialogue
extends RefCounted
## Dialogue files: load, check, conditions, coverage, text.
##
## A file is `story/dialogue/<person>.json` (schema: docs/STORY.md, "Dialogue
## files"). Pure: the case and the state come in as arguments, nothing here
## reads an autoload, and nothing here changes the state. Dialogue never reveals
## a fact; it finds clues (`find:<clue id>`), and clues reveal facts.
##
## The truth is read in exactly one place, `context()`, which works out whether
## the file's own person is the culprit. No condition may name a `truth:` fact.

const DIR := "res://story/dialogue/"
const VERSION := 1
const TRUST_MIN := -3
const TRUST_MAX := 3
const MAX_TEXT := 240
const MAX_CHOICES := 4
const MAX_DEFLECTS := 6
const LAST_BEAT := 15
const FILE_KEYS := ["person", "version", "entries", "nodes", "idle", "interview"]
const CONDITIONS := ["fact", "found", "can_find", "clue", "after", "before", "guilty", "innocent", "caught", "trust", "accused",
	"mark", "at", "mood", "quest"]
const BARE_CONDITIONS := ["guilty", "innocent", "caught", "accused"]
const EFFECTS := ["find", "trust", "quest", "mark"]
## M3-2. Where a person is met (their routine's slot) and how their zone feels.
## Both come in through the context; "" (never met by routine, a steady zone)
## holds for neither, so every `at:` and `mood:` line needs a plain one beside it.
const AT_SLOTS := ["home", "work", "haunt"]
## M4-23: `at:off` holds when the person is met away from work, in the "home"
## or the "haunt" slot. A condition only: the context never carries "off".
const AT_OFF := "off"
## M3-5: the second part of a `quest:<id>:<part>` condition, besides a step id.
const QUEST_PARTS := ["offered", "active", "kept", "broken"]
const MOODS := ["afraid", "hopeful"]
const INTERVIEW_CLUES := ["c_catch_first", "c_catch_castellan", "c_catch_keystone"]
const SPEAKERS := ["clay", "note"]


## {} when the file is missing or is not a JSON object.
static func load_file(person: String, dir: String = DIR) -> Dictionary:
	var path := dir.path_join(person + ".json")
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


## Every cast id a line may be spoken by or name: core, side, player, victim.
static func cast_ids(cast: Dictionary) -> Array:
	var ids: Array = []
	for group in ["core", "side"]:
		for c in cast.get(group, []):
			ids.append(String(c["id"]))
	for single in ["player", "victim"]:
		if cast.has(single):
			ids.append(String(cast[single]["id"]))
	return ids


static func person_name(cast: Dictionary, id: String) -> String:
	for group in ["core", "side"]:
		for c in cast.get(group, []):
			if String(c["id"]) == id:
				return String(c["name"])
	for single in ["player", "victim"]:
		if cast.has(single) and String(cast[single]["id"]) == id:
			return String(cast[single]["name"])
	return id


## Error strings; [] when the file is sound.
static func check(file: Dictionary, cast: Dictionary) -> Array:
	var errors: Array = []
	var ids := cast_ids(cast)
	var person := String(file.get("person", ""))
	if not ids.has(person) or person == "clay" or person == "voss":
		errors.append("person '%s' is not a cast id" % person)
	if int(file.get("version", 0)) != VERSION:
		errors.append("version must be %d" % VERSION)
	for key in file:
		if not FILE_KEYS.has(key):
			errors.append("unknown key '%s'" % key)
	var nodes = file.get("nodes", {})
	if typeof(nodes) != TYPE_DICTIONARY:
		errors.append("nodes must be a dictionary")
		nodes = {}
	var entries = file.get("entries", [])
	if typeof(entries) != TYPE_ARRAY:
		errors.append("entries must be a list")
		entries = []
	for e in entries:
		var where := "entry -> %s" % e.get("node", "")
		if not nodes.has(e.get("node", "")):
			errors.append("%s: no such node" % where)
		_check_conds(e.get("when", []), where, errors)
	for id in nodes:
		_check_node(String(id), nodes[id], nodes, ids, errors)
	for id in _goto_loops(nodes):
		errors.append("node %s: goto loop with no choice in it" % id)
	var idle = file.get("idle", [])
	if typeof(idle) != TYPE_ARRAY:
		errors.append("idle must be a list")
		idle = []
	for i in idle.size():
		_check_conds(idle[i].get("when", []), "idle %d" % i, errors)
		_check_text(idle[i].get("text", ""), "idle %d" % i, ids, errors)
	var interview = file.get("interview", {})
	if typeof(interview) != TYPE_DICTIONARY:
		errors.append("interview must be a dictionary")
		interview = {}
	for clue_id in interview:
		_check_interview(String(clue_id), interview[clue_id], nodes, ids, errors)
	return errors


static func _check_node(id: String, node, nodes: Dictionary, ids: Array, errors: Array) -> void:
	var where := "node %s" % id
	if typeof(node) != TYPE_DICTIONARY or typeof(node.get("lines")) != TYPE_ARRAY:
		errors.append("%s: lines are required" % where)
		return
	for key in node:
		if not ["lines", "effects", "choices", "goto"].has(key):
			errors.append("%s: unknown key '%s'" % [where, key])
	var lines: Array = node["lines"]
	for i in lines.size():
		var line: Dictionary = lines[i]
		var lw := "%s line %d" % [where, i]
		var who := String(line.get("who", ""))
		if not SPEAKERS.has(who) and (not ids.has(who) or who == "voss"):
			errors.append("%s: who '%s' is not clay, note or a cast id" % [lw, who])
		_check_text(line.get("text", ""), lw, ids, errors)
		_check_conds(line.get("when", []), lw, errors)
	_check_effects(node.get("effects", []), where, errors)
	var choices: Array = node.get("choices", [])
	if choices.size() > MAX_CHOICES:
		errors.append("%s: more than %d choices" % [where, MAX_CHOICES])
	for i in choices.size():
		var choice: Dictionary = choices[i]
		var cw := "%s choice %d" % [where, i]
		_check_text(choice.get("text", ""), cw, ids, errors)
		_check_conds(choice.get("when", []), cw, errors)
		_check_effects(choice.get("effects", []), cw, errors)
		var cg := String(choice.get("goto", ""))
		if cg != "" and not nodes.has(cg):
			errors.append("%s: goto '%s' is not a node" % [cw, cg])
	var g := String(node.get("goto", ""))
	if g != "" and not nodes.has(g):
		errors.append("%s: goto '%s' is not a node" % [where, g])


static func _check_interview(clue_id: String, block, nodes: Dictionary, ids: Array, errors: Array) -> void:
	var where := "interview %s" % clue_id
	if not INTERVIEW_CLUES.has(clue_id):
		errors.append("%s: not an interview clue id" % where)
	if typeof(block) != TYPE_DICTIONARY:
		errors.append("%s: must be a dictionary" % where)
		return
	var caught := String(block.get("caught", ""))
	if not nodes.has(caught):
		errors.append("%s: caught '%s' is not a node" % [where, caught])
	else:
		for effect in nodes[caught].get("effects", []):
			if String(effect).begins_with("find:"):
				errors.append("%s: the caught node may not find a clue (the catch is the find)" % where)
	var deflect = block.get("deflect", [])
	if typeof(deflect) != TYPE_ARRAY or deflect.is_empty() or deflect.size() > MAX_DEFLECTS:
		errors.append("%s: deflect needs 1 to %d lines" % [where, MAX_DEFLECTS])
	else:
		for i in deflect.size():
			_check_text(deflect[i], "%s deflect %d" % [where, i], ids, errors)
	if block.has("prompt"):
		_check_text(block["prompt"], "%s prompt" % where, ids, errors)


static func _check_conds(conds, where: String, errors: Array) -> void:
	if typeof(conds) != TYPE_ARRAY:
		errors.append("%s: when must be a list" % where)
		return
	for c in conds:
		var problem := cond_error(String(c))
		if problem != "":
			errors.append("%s: %s" % [where, problem])


static func _check_effects(effects, where: String, errors: Array) -> void:
	if typeof(effects) != TYPE_ARRAY:
		errors.append("%s: effects must be a list" % where)
		return
	for e in effects:
		var problem := effect_error(String(e))
		if problem != "":
			errors.append("%s: %s" % [where, problem])


## "" when the condition is well formed.
static func cond_error(cond: String) -> String:
	var body := cond.substr(1) if cond.begins_with("!") else cond
	var word := body.get_slice(":", 0)
	var arg := body.substr(word.length() + 1) if body.length() > word.length() else ""
	if not CONDITIONS.has(word):
		return "unknown condition '%s'" % cond
	if BARE_CONDITIONS.has(word):
		return "" if arg == "" and body == word else "condition '%s' takes no argument" % cond
	if arg == "":
		return "condition '%s' needs an argument" % cond
	match word:
		"fact":
			if arg == "truth" or arg.begins_with("truth:"):
				return "condition '%s' reads the truth" % cond
		"clue":
			var req := arg.substr(arg.get_slice(":", 0).length() + 1)
			if arg.get_slice(":", 0) == "" or req == "":
				return "condition '%s' must be clue:<clue id>:<fact>" % cond
			if req == "truth" or req.begins_with("truth:"):
				return "condition '%s' reads the truth" % cond
		"after", "before":
			if not arg.is_valid_int() or int(arg) < 1 or int(arg) > LAST_BEAT:
				return "condition '%s' needs a beat from 1 to %d" % [cond, LAST_BEAT]
		"trust":
			if not arg.is_valid_int() or int(arg) < TRUST_MIN or int(arg) > TRUST_MAX:
				return "condition '%s' needs a trust from %d to %d" % [cond, TRUST_MIN, TRUST_MAX]
		"mark":
			if not is_mark_id(arg):
				return "condition '%s' needs a mark id (lower case, digits, underscores)" % cond
		"at":
			if not AT_SLOTS.has(arg) and arg != AT_OFF:
				return "condition '%s' must be at:home, at:work, at:haunt or at:off" % cond
		"mood":
			if not MOODS.has(arg):
				return "condition '%s' must be mood:afraid or mood:hopeful" % cond
		"quest":
			var qid := arg.get_slice(":", 0)
			var part := arg.substr(qid.length() + 1)
			if not is_quest_id(qid) or part == "" or part.contains(":"):
				return "condition '%s' must be quest:<q_ id>:offered|active|kept|broken|<step id>" % cond
			if not QUEST_PARTS.has(part) and not (part.begins_with("s_") and is_mark_id(part)):
				return "condition '%s' must be quest:<q_ id>:offered|active|kept|broken|<step id>" % cond
	return ""


## M3-5: a quest id is q_ then a-z, 0-9 and underscores.
static func is_quest_id(id: String) -> bool:
	return id.begins_with("q_") and id.length() > 2 and is_mark_id(id)


## A mark is something said once and remembered (M3-2): `mark:<id>` as an effect
## sets it, as a condition reads it. Ids are a-z, 0-9 and underscores, 40 at most.
static func is_mark_id(id: String) -> bool:
	if id == "" or id.length() > 40:
		return false
	for ch in id:
		if not ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_"):
			return false
	return true


## "" when the effect is well formed.
static func effect_error(effect: String) -> String:
	var word := effect.get_slice(":", 0)
	var arg := effect.substr(word.length() + 1) if effect.length() > word.length() else ""
	if not EFFECTS.has(word):
		return "unknown effect '%s'" % effect
	if arg == "":
		return "effect '%s' needs an argument" % effect
	if word == "trust":
		var sign := arg.substr(0, 1)
		var n := arg.substr(1)
		if not (sign == "+" or sign == "-") or not n.is_valid_int() or int(n) < 1 or int(n) > TRUST_MAX:
			return "effect '%s' must be trust:+n or trust:-n, n from 1 to %d" % [effect, TRUST_MAX]
	if word == "mark" and not is_mark_id(arg):
		return "effect '%s' needs a mark id (lower case, digits, underscores)" % effect
	if word == "quest":
		# M3-5: quest:<id> starts it (a choice), quest:<id>:<step id> completes a talk step.
		var qid := arg.get_slice(":", 0)
		var step := arg.substr(qid.length() + 1)
		if not is_quest_id(qid) or (arg.contains(":") and not (step.begins_with("s_") and is_mark_id(step))):
			return "effect '%s' must be quest:<q_ id> or quest:<q_ id>:<step id>" % effect
	return ""


static func _check_text(text, where: String, ids: Array, errors: Array) -> void:
	if typeof(text) != TYPE_STRING or String(text).strip_edges() == "":
		errors.append("%s: empty text" % where)
		return
	var t := String(text)
	if t.length() > MAX_TEXT:
		errors.append("%s: text longer than %d characters" % [where, MAX_TEXT])
	if t.contains("truth:"):
		errors.append("%s: text names a truth fact" % where)
	var rest := t
	var at := rest.find("{")
	while at != -1:
		var end := rest.find("}", at)
		if end == -1:
			break
		var inner := rest.substr(at + 1, end - at - 1)
		var kind := inner.get_slice(":", 0)
		var value := inner.substr(kind.length() + 1) if inner.length() > kind.length() else ""
		var ok := false
		if kind == "name":
			ok = ids.has(value)
		elif kind == "time":
			ok = value.length() == 4 and value.is_valid_int() and not value.begins_with("-") and not value.begins_with("+")
		if not ok:
			errors.append("%s: unknown brace '{%s}'" % [where, inner])
		rest = rest.substr(0, at) + rest.substr(end + 1)
		at = rest.find("{")
	if rest.contains("{") or rest.contains("}"):
		errors.append("%s: unmatched brace" % where)


## Nodes that sit on a cycle of plain gotos with no choice anywhere on it.
static func _goto_loops(nodes: Dictionary) -> Array:
	var bad: Array = []
	for start in nodes:
		var seen := {}
		var at := String(start)
		while at != "" and nodes.has(at) and typeof(nodes[at]) == TYPE_DICTIONARY:
			if seen.has(at):
				if at == String(start):
					bad.append(at)
				break
			seen[at] = true
			if not (nodes[at].get("choices", []) as Array).is_empty():
				break
			at = String(nodes[at].get("goto", ""))
	return bad


## What conditions are judged against. `guilty` is the one window onto the truth.
## `more` (M3-2) carries what the story and the city know and the case state
## does not: "marks" (Array of mark ids, StoryDirector.marks, passed live so a
## mark set mid-conversation is seen), "at" (one of AT_SLOTS or "") and "mood"
## (one of MOODS or ""). M3-5: "quests" (StoryDirector.quests, live: id -> row)
## and "offered" (Array of quest ids on offer). Anything else in it is ignored.
static func context(case: Dictionary, state: CaseState, person: String, trust: int, more: Dictionary = {}) -> Dictionary:
	var marks = more.get("marks", [])
	var at := String(more.get("at", ""))
	var mood := String(more.get("mood", ""))
	return {
		"case": case, "state": state, "person": person,
		"trust": clampi(trust, TRUST_MIN, TRUST_MAX),
		"guilty": String(case["truth"]["culprit"]) == person,
		"marks": marks if marks is Array else [],
		"at": at if AT_SLOTS.has(at) else "",
		"mood": mood if MOODS.has(mood) else "",
		"quests": more["quests"] if more.get("quests") is Dictionary else {},
		"offered": more["offered"] if more.get("offered") is Array else [],
	}


static func holds(cond: String, ctx: Dictionary) -> bool:
	if cond.begins_with("!"):
		return not holds(cond.substr(1), ctx)
	var state: CaseState = ctx["state"]
	var case: Dictionary = ctx["case"]
	var word := cond.get_slice(":", 0)
	var arg := cond.substr(word.length() + 1) if cond.length() > word.length() else ""
	match word:
		"fact":
			return not arg.begins_with("truth") and state.knows(arg)
		"found":
			return state.found.has(arg)
		"can_find":
			var c := CaseState.clue(case, arg)
			return not c.is_empty() and state.is_available(case, c)
		"clue":
			var clue_id := arg.get_slice(":", 0)
			return clue_reveals(case, clue_id, arg.substr(clue_id.length() + 1))
		"after":
			return state.beat >= int(arg)
		"before":
			return state.beat < int(arg)
		"guilty":
			return bool(ctx["guilty"])
		"innocent":
			return not bool(ctx["guilty"])
		"caught":
			return state.knows("caught:%s" % ctx["person"])
		"trust":
			return int(ctx["trust"]) >= int(arg)
		"accused":
			return state.accused != ""
		"mark":
			return (ctx.get("marks", []) as Array).has(arg)
		"at":
			var slot := String(ctx.get("at", ""))
			if arg == AT_OFF:
				return slot == "home" or slot == "haunt"
			return slot == arg
		"mood":
			return String(ctx.get("mood", "")) == arg
		"quest":
			return quest_holds(arg, ctx)
	return false


## M3-5: quest:<id>:offered (on offer and not taken), active, kept, broken, or
## <step id> (active and that step is current: the row's "at").
static func quest_holds(arg: String, ctx: Dictionary) -> bool:
	var qid := arg.get_slice(":", 0)
	var part := arg.substr(qid.length() + 1)
	var rows = ctx.get("quests", {})
	var row = rows.get(qid, null) if rows is Dictionary else null
	if part == "offered":
		var offered = ctx.get("offered", [])
		return row == null and offered is Array and offered.has(qid)
	if not row is Dictionary:
		return false
	var st := String(row.get("state", ""))
	match part:
		"active", "kept", "broken":
			return st == part
	return st == "active" and String(row.get("at", "")) == part


## True when this case's clue with that id reveals the fact, or a fact below it
## (the prefix rule of `CaseState.knows`). This is how a line written for one
## casting of a clue stays out of a case where the clue says something else: it
## reads what the clue is about to tell the player, never the truth block.
static func clue_reveals(case: Dictionary, clue_id: String, requirement: String) -> bool:
	if requirement == "" or requirement.begins_with("truth"):
		return false
	var c := CaseState.clue(case, clue_id)
	if c.is_empty():
		return false
	for f in c["reveals"]:
		if String(f) == requirement or String(f).begins_with(requirement + ":"):
			return true
	return false


static func all_hold(conds: Array, ctx: Dictionary) -> bool:
	for c in conds:
		if not holds(String(c), ctx):
			return false
	return true


## The node a conversation starts at: the first entry whose conditions hold.
static func entry_node(file: Dictionary, ctx: Dictionary) -> String:
	for e in file.get("entries", []):
		if all_hold(e.get("when", []), ctx):
			return String(e["node"])
	return ""


static func idle_line(file: Dictionary, ctx: Dictionary) -> String:
	for line in file.get("idle", []):
		if all_hold(line.get("when", []), ctx):
			return String(line["text"])
	return ""


## Effects that fire whatever the player picks: the entry node's, then each node
## reached by a plain goto, up to the first node that offers any choice.
static func forced_effects(file: Dictionary, ctx: Dictionary) -> Array:
	var out: Array = []
	var nodes: Dictionary = file.get("nodes", {})
	var at := entry_node(file, ctx)
	var seen := {}
	while at != "" and nodes.has(at) and not seen.has(at):
		seen[at] = true
		out.append_array(nodes[at].get("effects", []))
		if not (nodes[at].get("choices", []) as Array).is_empty():
			break
		at = String(nodes[at].get("goto", ""))
	return out


## True when talking to this person now finds the clue without the player
## having to pick the right choice. `for_person` falls back to a template
## conversation when this is false for the clue the person holds.
static func gives(file: Dictionary, ctx: Dictionary, clue_id: String) -> bool:
	return forced_effects(file, ctx).has("find:%s" % clue_id)


## Clue ids in `find:` effects of nodes reachable from any entry, conditions ignored.
static func clues_covered(file: Dictionary) -> Array:
	var nodes: Dictionary = file.get("nodes", {})
	var todo: Array = []
	for e in file.get("entries", []):
		todo.append(String(e.get("node", "")))
	var seen := {}
	var out: Array = []
	while not todo.is_empty():
		var id := String(todo.pop_back())
		if id == "" or seen.has(id) or not nodes.has(id):
			continue
		seen[id] = true
		var node: Dictionary = nodes[id]
		var effects: Array = (node.get("effects", []) as Array).duplicate()
		for choice in node.get("choices", []):
			effects.append_array(choice.get("effects", []))
			todo.append(String(choice.get("goto", "")))
		todo.append(String(node.get("goto", "")))
		for effect in effects:
			if String(effect).begins_with("find:") and not out.has(String(effect).substr(5)):
				out.append(String(effect).substr(5))
	return out


## Fills the two substitutions text may carry: {name:<cast id>} and {time:<hhmm>}.
static func render(text: String, cast: Dictionary) -> String:
	var out := text
	var at := out.find("{")
	while at != -1:
		var end := out.find("}", at)
		if end == -1:
			break
		var inner := out.substr(at + 1, end - at - 1)
		var kind := inner.get_slice(":", 0)
		var value := inner.substr(kind.length() + 1) if inner.length() > kind.length() else ""
		var shown := inner
		if kind == "name":
			shown = person_name(cast, value)
		elif kind == "time" and value.length() == 4:
			shown = "%s:%s" % [value.substr(0, 2), value.substr(2, 2)]
		out = out.substr(0, at) + shown + out.substr(end + 1)
		at = out.find("{", at + shown.length())
	return out


## What a conversation with this person uses now, the one fallback rule (M2-4):
## the authored file when it is sound and, if the person holds available talk
## clues, gives one of them without a choice; otherwise DialogueTemplates for
## the first clue held (case order). Since M3-1b the file is asked about every
## clue held, not only the first: a person who holds an optional clue from an
## earlier beat and a later one the file gives first still speaks their authored
## lines, and the other clue gets its turn in the next conversation. `dry` (the
## screen saw a conversation end with a clue still held and nothing found)
## forces the template. `trust` is the person's trust and `more` the rest of
## the context (M3-2: marks, at, mood), for entry conditions that read them.
static func for_person(case: Dictionary, state: CaseState, person: String, cast: Dictionary,
		dry: bool = false, dir: String = DIR, trust: int = 0, more: Dictionary = {}) -> Dictionary:
	var held: Array = []
	for c in state.available(case):
		if String(c["source"]) == "talk:%s" % person:
			held.append(c)
	var first: Dictionary = held[0] if not held.is_empty() else {}
	var file := load_file(person, dir)
	if file.is_empty() or not check(file, cast).is_empty():
		return DialogueTemplates.build(case, state, person, first, cast)
	if held.is_empty():
		return file
	if not dry:
		var forced := forced_effects(file, context(case, state, person, trust, more))
		for c in held:
			if forced.has("find:%s" % String(c["id"])):
				return file
	return DialogueTemplates.build(case, state, person, first, cast)

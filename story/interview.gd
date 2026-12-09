class_name Interview
extends RefCounted
## Presenting evidence to a person who lied (M2-7; spec docs/specs/M2-7.md).
## Pure logic over the case and the player's CaseState: no autoload, no node,
## no vectors. The case already says what breaks a lie: an interview clue's
## `requires` are the facts that contradict it. A held clue contradicts when it
## reveals one of them and all of them are known. Never reads the truth.

const HOLD_SOURCES := ["site", "record", "talk"]  # what Clay can put on the table
const WRONG_TRUST := -1


## Interview clues of this person that are open: not found, beat reached, zone
## open now. Their requires may still be unknown. Case order.
static func open_clues(case: Dictionary, state: CaseState, person: String) -> Array:
	var out: Array = []
	if state == null or case.is_empty():
		return out
	var source := "interview:%s" % person
	for c in case.get("clues", []):
		if String(c["source"]) != source or state.found.has(c["id"]):
			continue
		if int(c["beat"]) > state.beat or not BeatSheet.is_open(String(c["zone"]), state.beat):
			continue
		out.append(String(c["id"]))
	return out


## Found clue ids Clay can present, newest first: by beat descending, then
## reverse case order. Sources in HOLD_SOURCES only.
static func holdings(case: Dictionary, state: CaseState) -> Array:
	var rows: Array = []
	if state == null or case.is_empty():
		return rows
	var clues: Array = case.get("clues", [])
	for i in clues.size():
		var c: Dictionary = clues[i]
		if state.found.has(c["id"]) and HOLD_SOURCES.has(CaseData.source_kind(String(c["source"]))):
			rows.append([int(c["beat"]), i, String(c["id"])])
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] > b[0] if a[0] != b[0] else a[1] > b[1])
	var out: Array = []
	for r in rows:
		out.append(r[2])
	return out


## Held clue ids that contradict an open lie of this person right now: the
## interview clue's requires are all known and the held clue reveals one of
## them (prefix rule as CaseState.knows). holdings() order. [] if none.
static func contradicting(case: Dictionary, state: CaseState, person: String) -> Array:
	var out: Array = []
	var open := open_clues(case, state, person)
	if open.is_empty():
		return out
	for held in holdings(case, state):
		for id in open:
			if _breaks(case, state, CaseState.clue(case, id), String(held)):
				out.append(held)
				break
	return out


## What presenting this clue to this person does. Never changes anything.
## {"result": "caught", "interview": <interview clue id>}
## {"result": "deflect", "interview": ""}     an open lie exists, this does not break it
## {"result": "nothing", "interview": ""}     no open lie, or the clue is not held
static func judge(case: Dictionary, state: CaseState, person: String, clue_id: String) -> Dictionary:
	var open := open_clues(case, state, person)
	if open.is_empty() or not holdings(case, state).has(clue_id):
		return {"result": "nothing", "interview": ""}
	for id in open:
		if _breaks(case, state, CaseState.clue(case, id), clue_id):
			return {"result": "caught", "interview": String(id)}
	return {"result": "deflect", "interview": ""}


## True when this person has an open interview clue: the screen shows the row.
static func can_present(case: Dictionary, state: CaseState, person: String) -> bool:
	return not open_clues(case, state, person).is_empty()


## All of the lie's requires are known and the held clue reveals one of them.
static func _breaks(case: Dictionary, state: CaseState, lie: Dictionary, held_id: String) -> bool:
	if lie.is_empty() or not state.knows_all(lie["requires"]):
		return false
	var held := CaseState.clue(case, held_id)
	if held.is_empty():
		return false
	for r in lie["requires"]:
		var req := String(r)
		for f in held["reveals"]:
			var fact := String(f)
			if fact == req or fact.begins_with(req + ":"):
				return true
	return false

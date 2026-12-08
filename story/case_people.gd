class_name CasePeople
extends RefCounted
## Who stands where, by clue (M2-4; spec docs/specs/M2-4.md, Decision 6).
## A person stands at their first available talk or interview clue's place,
## else where their last found clue was, while that place is open. No walking,
## no schedule: M3-4 replaces where() and nothing else. Pure: zones and place
## keys only; cells come from CaseWorld.place_cell.

const PHONE_CLUES := ["c_tod_report"]  # a call, not a meeting: no body, prompt "answer the phone"
const SOURCES := ["talk", "interview"]


## Ids with a talk: or interview: clue, in first-appearance order.
static func everyone(case: Dictionary) -> Array:
	var out: Array = []
	for c in case.get("clues", []):
		var person := _person(c)
		if person != "" and not out.has(person):
			out.append(person)
	return out


## [{"person", "zone", "place", "clue" (first available talk/interview clue id or ""), "phone": bool}]
static func where(case: Dictionary, state: CaseState) -> Array:
	var out: Array = []
	if state == null or case.is_empty():
		return out
	var gone := _gone(case, state)
	for person in everyone(case):
		if gone.has(person):
			continue
		var holding := {}
		var last := {}
		for c in case["clues"]:
			if _person(c) != person:
				continue
			if holding.is_empty() and _holds(state, c):
				holding = c
			if state.found.has(c["id"]) and (last.is_empty() or int(c["beat"]) >= int(last["beat"])):
				last = c
		if not holding.is_empty():
			out.append({"person": person, "zone": String(holding["zone"]), "place": String(holding["place"]),
				"clue": String(holding["id"]), "phone": PHONE_CLUES.has(String(holding["id"]))})
		elif not last.is_empty() and BeatSheet.is_open(String(last["zone"]), state.beat):
			out.append({"person": person, "zone": String(last["zone"]), "place": String(last["place"]),
				"clue": "", "phone": PHONE_CLUES.has(String(last["id"]))})
	return out


## The lost ally of every beat reached, and the accused (bible section 6).
static func _gone(case: Dictionary, state: CaseState) -> Array:
	var out: Array = []
	var beats: Array = case.get("beats", [])
	for i in mini(state.beat, beats.size()):
		var loses = beats[i].get("loses", {})
		if loses is Dictionary and String(loses.get("ally", "")) != "":
			out.append(String(loses["ally"]))
	if state.accused != "":
		out.append(state.accused)
	return out


## A talk clue holds when it is available; an interview clue when its beat
## has come and its zone is open, even before its requires are known (the
## person is there to be pressed; M2-7 decides when the catch lands).
static func _holds(state: CaseState, c: Dictionary) -> bool:
	if state.found.has(c["id"]):
		return false
	if CaseData.source_kind(String(c["source"])) == "interview":
		return int(c["beat"]) <= state.beat and BeatSheet.is_open(String(c["zone"]), state.beat)
	return state.is_available({}, c)


static func _person(c: Dictionary) -> String:
	var source := String(c.get("source", ""))
	if not SOURCES.has(CaseData.source_kind(source)):
		return ""
	return CaseData.source_person(source)

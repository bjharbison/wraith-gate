class_name CasePeople
extends RefCounted
## Who stands where, by clue (M2-4; spec docs/specs/M2-4.md, Decision 6).
## A person stands at their first available talk or interview clue's place,
## else where their last found clue was, while that place is open. No walking,
## side characters keep a routine since M3-4. Pure: zones and place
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


## [{"person", "zone", "place", "clue", "phone", "as"}]
## side: cast["side"] ([] gives today's rule for everyone, which is how old
## tests call it). more (M3-4): {"gone": ids besides the beat's lost ally and
## the accused, "moods": {zone id: "afraid"|"hopeful"|""}, "failed": zone ids,
## "rooms": interior ids that have a layout}. The rule, in order, for everyone
## of the case then every side id not in it (roster order): gone people have
## no row; a holder stands at the clue; the core six stand where their last
## found clue was; a side character follows the routine of the beat's
## day-part (a shut zone sends them home, fear empties a haunt, a fallen zone
## or an unopened one hides them). Spec: docs/specs/M3-4.md.
static func where(case: Dictionary, state: CaseState, side: Array = [], more: Dictionary = {}) -> Array:
	var out: Array = []
	if state == null or case.is_empty():
		return out
	var gone := _gone(case, state)
	for g in more.get("gone", []):
		gone.append(String(g))
	var routines := {}
	for s in side:
		if s is Dictionary and s.has("id"):
			routines[String(s["id"])] = s
	var people := everyone(case)
	for s in side:
		if s is Dictionary and s.has("id") and not people.has(String(s["id"])):
			people.append(String(s["id"]))
	var part := BeatSheet.part_at(state.beat)
	for person in people:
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
			var slot := ""
			if routines.has(person):
				var r: Dictionary = routines[person].get("routine", {}).get(part, {})
				if String(r.get("zone", "")) == String(holding["zone"]) and String(r.get("place", "")) == String(holding["place"]):
					slot = String(r.get("as", ""))
			out.append({"person": person, "zone": String(holding["zone"]), "place": String(holding["place"]),
				"clue": String(holding["id"]), "phone": PHONE_CLUES.has(String(holding["id"])), "as": slot})
		elif not routines.has(person):
			if not last.is_empty() and BeatSheet.is_open(String(last["zone"]), state.beat):
				out.append({"person": person, "zone": String(last["zone"]), "place": String(last["place"]),
					"clue": "", "phone": PHONE_CLUES.has(String(last["id"])), "as": ""})
		else:
			var row := _routine_row(routines[person], part, state.beat, more)
			if not row.is_empty():
				row["person"] = person
				out.append(row)
	return out


## The routine slot a row was placed in: "home", "work", "haunt" or "".
static func slot_of(row: Dictionary) -> String:
	return String(row.get("as", ""))


## Rule 4 of where() for one side character holding nothing. {} = no row.
static func _routine_row(entry: Dictionary, part: String, beat: int, more: Dictionary) -> Dictionary:
	var r: Dictionary = entry.get("routine", {}).get(part, {})
	if r.is_empty():
		return {}
	var home: Dictionary = entry.get("home_at", {})
	var zone := String(r.get("zone", ""))
	var place := String(r.get("place", ""))
	var slot := String(r.get("as", ""))
	var moods: Dictionary = more.get("moods", {})
	var sent_home := false
	if BeatSheet.closed_at(beat).has(zone) or (slot == "haunt" and String(moods.get(zone, "")) == "afraid"):
		zone = String(home.get("zone", ""))
		place = String(home.get("place", ""))
		slot = "home"
		sent_home = true
	if zone == "" or Array(more.get("failed", [])).has(zone):
		return {}  # they have left the district: a fallen zone is permanent
	if not BeatSheet.is_open(zone, beat):
		return {}
	var inside = r.get("inside", {})
	if not sent_home and inside is Dictionary and not inside.is_empty():
		var room := String(inside.get("room", ""))
		if Array(more.get("rooms", [])).has(room) and BeatSheet.is_open(room, beat):
			zone = room
			place = String(inside.get("place", ""))
	return {"zone": zone, "place": place, "clue": "", "phone": false, "as": slot}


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

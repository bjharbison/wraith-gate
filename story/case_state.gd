class_name CaseState
extends RefCounted
## What the player has established in one case: the beat, the facts known, the
## clues found, the name accused (M2-1; design: docs/STORY.md). The one set of
## progress rules: the game advances through it and CaseValidator walks the same
## functions to prove a case can be finished. Pure tile-free logic; takes the
## case dictionary as an argument and never reads an autoload.

signal beat_changed(beat: int)
signal fact_revealed(fact: String)

var beat := 1
var known := {}  # fact -> true
var found := {}  # clue id -> true
var accused := ""


## A requirement is met by the fact itself or by any known fact below it:
## "clears:kade" is met by "clears:kade:gate_camera".
func knows(requirement: String) -> bool:
	if known.has(requirement):
		return true
	var prefix := requirement + ":"
	for f in known:
		if String(f).begins_with(prefix):
			return true
	return false


func knows_all(requirements: Array) -> bool:
	for r in requirements:
		if not knows(String(r)):
			return false
	return true


static func clue(case: Dictionary, clue_id: String) -> Dictionary:
	for c in case["clues"]:
		if c["id"] == clue_id:
			return c
	return {}


## A clue can be found when its beat has come, its zone is open at the current
## beat, and everything it requires is known. Before the accusation, beat-15
## clues stay shut even if the beat number says otherwise.
func is_available(_case: Dictionary, c: Dictionary) -> bool:
	if found.has(c["id"]) or int(c["beat"]) > beat:
		return false
	if not BeatSheet.is_open(String(c["zone"]), beat):
		return false
	return knows_all(c["requires"])


## Clues that can be found now, in case order.
func available(case: Dictionary) -> Array:
	var out: Array = []
	for c in case["clues"]:
		if is_available(case, c):
			out.append(c)
	return out


## Marks the clue found and learns its facts. False when it cannot be found now.
func find(case: Dictionary, clue_id: String) -> bool:
	var c := clue(case, clue_id)
	if c.is_empty() or not is_available(case, c):
		return false
	found[clue_id] = true
	for f in c["reveals"]:
		_learn(String(f))
	return true


func can_advance(case: Dictionary) -> bool:
	if beat >= BeatSheet.COUNT:
		return false
	return knows_all(case["beats"][beat]["unlock"])  # index beat = beat number beat + 1


## Moves to the next beat when its unlock facts are known. One beat per call.
func advance(case: Dictionary) -> bool:
	if not can_advance(case):
		return false
	beat += 1
	beat_changed.emit(beat)
	return true


## The accusation opens in the Finale once the decisive trace has been found
## (a fact about the method, so opening it tells the player nothing about who).
func can_accuse(case: Dictionary) -> bool:
	return accused == "" and beat == CaseData.BEAT_FINALE and knows_all(case["accusation"]["opens_on"])


## Names a suspect. Permanent: there is no un-accusing (bible section 6).
## Returns {} when the accusation is not open or the id is not a suspect.
func accuse(case: Dictionary, suspect: String) -> Dictionary:
	if not can_accuse(case) or not CaseData.SUSPECTS.has(suspect):
		return {}
	accused = suspect
	var pillars: Dictionary = deduce(case).get(suspect, {})
	_learn("accused:%s" % suspect)
	_learn("standing:accusation_made")
	return {
		"suspect": suspect,
		"correct": suspect == String(case["truth"]["culprit"]),
		"supported": bool(pillars.get("means", false)) and bool(pillars.get("opportunity", false))
			and bool(pillars.get("motive", false)),
	}


## What the known facts support against each suspect: means, opportunity,
## motive, and whether a clearing fact is known. The board's theory check and
## the Story-mode hints read this; it never looks at the truth.
##   means: a trace of some method is known and so is this suspect's access to it.
##   opportunity: a time of death (reported or true) and where the record puts
##     them are known, and nothing known clears them. Under the reported window
##     this is a theory; clearing facts are what end one.
##   motive: a document ties a motive to them.
func deduce(_case: Dictionary) -> Dictionary:
	var traced := {}  # method -> true
	var tod_known := false
	for f in known:
		var p := String(f).split(":")
		if p[0] == "trace" and p.size() > 1:
			traced[p[1]] = true
		elif p[0] == "tod_true" or p[0] == "tod_reported":
			tod_known = true
	var out := {}
	for s in CaseData.SUSPECTS:
		var means := false
		for m in traced:
			var access: Dictionary = CaseData.METHODS.get(m, {}).get("access", {})
			if access.has(s) and known.has("access:%s:%s" % [s, access[s]]):
				means = true
		var cleared := knows("clears:%s" % s)
		var placed := knows("alibi_true:%s" % s)
		var motive := false
		for f in known:
			var p := String(f).split(":")
			if p[0] == "motive_doc" and p.size() > 2 and p[2] == s:
				motive = true
		out[s] = {"means": means, "opportunity": tod_known and placed and not cleared,
			"motive": motive, "cleared": cleared}
	return out


## Suspects with all three pillars supported by what is known.
func viable(case: Dictionary) -> Array:
	var d := deduce(case)
	var out: Array = []
	for s in CaseData.SUSPECTS:
		if d[s]["means"] and d[s]["opportunity"] and d[s]["motive"]:
			out.append(s)
	return out


func to_save() -> Dictionary:
	var facts: Array = known.keys()
	facts.sort()
	var clues: Array = found.keys()
	clues.sort()
	return {"beat": beat, "facts": facts, "found": clues, "accused": accused}


## Defensive: unknown clue ids and a beat outside 1..15 are dropped, so a save
## from a different case version cannot put the state somewhere unreachable.
func apply_save(case: Dictionary, data: Dictionary) -> void:
	beat = clampi(int(data.get("beat", 1)), 1, BeatSheet.COUNT)
	known.clear()
	found.clear()
	for f in data.get("facts", []):
		known[String(f)] = true
	for id in data.get("found", []):
		if not clue(case, String(id)).is_empty():
			found[String(id)] = true
	accused = String(data.get("accused", ""))
	if not CaseData.SUSPECTS.has(accused):
		accused = ""


func _learn(fact: String) -> void:
	if not known.has(fact):
		known[fact] = true
		fact_revealed.emit(fact)

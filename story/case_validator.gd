class_name CaseValidator
extends RefCounted
## Proves a generated case can be finished before the player sees it (M2-1).
## The mystery-novel rules of bible section 5 as checks, plus the structure a
## case must have. It walks CaseState, the same progress rules the game runs,
## so what is proved here is what is played. Design: docs/STORY.md.
##
## validate() returns {"ok": bool, "errors": [String]}; each error starts with
## the rule it breaks ("R1" to "R7", or "shape").

const WALK_LIMIT := 400  # steps; a walk that needs more is reported as stuck


static func validate(case: Dictionary, cast: Dictionary) -> Dictionary:
	var errors: Array = []
	_check_truth(case, cast, errors)
	if errors.is_empty():
		_check_shape(case, cast, errors)
	if errors.is_empty():
		_check_rules(case, errors)
	return {"ok": errors.is_empty(), "errors": errors}


# --- the two walks -----------------------------------------------------------

## The eager player: finds everything that can be found (required clues only
## when required_only), advances whenever possible, accuses the culprit when
## the accusation opens. Returns the state and the beat each fact was learned in.
static func walk(case: Dictionary, required_only: bool = false) -> Dictionary:
	var state := CaseState.new()
	var learned := {}
	var fact_beat := func(f: String) -> void:
		if not learned.has(f):
			learned[f] = state.beat
	state.fact_revealed.connect(fact_beat)
	var steps := 0
	var moved := true
	while moved and steps < WALK_LIMIT:
		moved = false
		for c in state.available(case):
			if required_only and not c["required"]:
				continue
			if state.find(case, c["id"]):
				moved = true
				steps += 1
		if state.can_accuse(case) and _ready_to_accuse(case, state, required_only):
			state.accuse(case, String(case["truth"]["culprit"]))
			moved = true
		if state.advance(case):
			moved = true
			steps += 1
	return {"state": state, "learned": learned, "stuck": steps >= WALK_LIMIT}


## The lazy player: at each beat finds only the clues that unlock the next
## beat, so everything else is still to do when a zone closes. After reaching
## the Finale it goes back for whatever the accusation needs. If this player
## can finish, no closing zone strands a clue the case requires.
static func lazy_walk(case: Dictionary) -> Dictionary:
	var state := CaseState.new()
	var steps := 0
	while state.beat < CaseData.BEAT_FINALE and steps < WALK_LIMIT:
		steps += 1
		if state.advance(case):
			continue
		var needed: Array = case["beats"][state.beat]["unlock"]
		if not _find_towards(case, state, needed):
			break
	var want := CaseGenerator.accusation_facts(case)
	while steps < WALK_LIMIT and not state.knows_all(want):
		steps += 1
		if not _find_towards(case, state, want):
			break
	return {"state": state, "stuck": steps >= WALK_LIMIT}


## Finds one available clue that helps towards the wanted facts: one that
## reveals a missing fact, or failing that one that reveals something a clue
## holding a missing fact requires. False when nothing available helps.
static func _find_towards(case: Dictionary, state: CaseState, wanted: Array) -> bool:
	var goals: Array = []
	for w in wanted:
		if not state.knows(String(w)):
			goals.append(String(w))
	var seen := {}
	while not goals.is_empty():
		var next: Array = []
		for c in state.available(case):
			if _reveals_any(c, goals):
				return state.find(case, c["id"])
		for c in case["clues"]:
			if state.found.has(c["id"]) or not _reveals_any(c, goals):
				continue
			for r in c["requires"]:
				if not state.knows(String(r)) and not seen.has(r):
					seen[r] = true
					next.append(String(r))
		goals = next
	return false


static func _reveals_any(c: Dictionary, goals: Array) -> bool:
	for f in c["reveals"]:
		for g in goals:
			if f == g or String(f).begins_with(String(g) + ":"):
				return true
	return false


static func _ready_to_accuse(case: Dictionary, state: CaseState, required_only: bool) -> bool:
	for c in state.available(case):
		if required_only and not c["required"]:
			continue
		if int(c["beat"]) <= CaseData.BEAT_FINALE:
			return false  # an eager player finishes looking first
	return true


# --- truth and shape ---------------------------------------------------------

static func _check_truth(case: Dictionary, cast: Dictionary, errors: Array) -> void:
	for key in ["version", "seed", "mode", "truth", "beats", "clues", "facts", "accusation"]:
		if not case.has(key):
			errors.append("shape: case has no '%s'" % key)
	if not errors.is_empty():
		return
	var t: Dictionary = case["truth"]
	var by_id := {}
	for c in cast.get("core", []):
		by_id[c["id"]] = c
	var culprit := String(t.get("culprit", ""))
	if not CaseData.SUSPECTS.has(culprit) or not bool(by_id.get(culprit, {}).get("culprit_capable", false)):
		errors.append("shape: culprit '%s' cannot be a culprit" % culprit)
		return
	if not by_id[culprit]["motives"].has(t.get("motive", "")):
		errors.append("shape: motive '%s' is not one of %s's" % [t.get("motive", ""), culprit])
	if not by_id[culprit]["methods"].has(t.get("method", "")) or not CaseData.METHODS.has(t.get("method", "")):
		errors.append("shape: method '%s' is not one of %s's" % [t.get("method", ""), culprit])
	elif not CaseData.METHODS[t["method"]]["access"].has(culprit):
		errors.append("shape: %s has no means for %s" % [culprit, t["method"]])
	if not CaseData.TOD_WINDOWS.has(t.get("tod_true", "")):
		errors.append("shape: time of death '%s' is not a known window" % t.get("tod_true", ""))
	var keystone := String(t.get("keystone", ""))
	if not CaseData.KEYSTONES.has(keystone):
		errors.append("shape: unknown keystone '%s'" % keystone)
		return
	var k: Dictionary = CaseData.KEYSTONES[keystone]
	if k["holder"] == culprit:
		errors.append("shape: the culprit holds the keystone lie")
	if not k["culprits"].has(culprit):
		errors.append("shape: keystone %s cannot shield %s" % [keystone, culprit])
	if not k["methods"].is_empty() and not k["methods"].has(t.get("method", "")):
		errors.append("shape: keystone %s does not fit method %s" % [keystone, t.get("method", "")])
	var first := String(t.get("first_theory", ""))
	var second := String(t.get("second_theory", ""))
	if not CaseData.theory_pairs(culprit, keystone).has([first, second]):
		errors.append("shape: theories %s then %s are not allowed with culprit %s and keystone %s" % [first, second, culprit, keystone])
	var accomplice := String(t.get("accomplice", ""))
	if accomplice != "":
		if accomplice == culprit or accomplice == first or not bool(by_id.get(accomplice, {}).get("accomplice_capable", false)):
			errors.append("shape: '%s' cannot be the accomplice" % accomplice)


static func _check_shape(case: Dictionary, _cast: Dictionary, errors: Array) -> void:
	if case["beats"].size() != BeatSheet.COUNT:
		errors.append("shape: %d beats, expected %d" % [case["beats"].size(), BeatSheet.COUNT])
		return
	var ids := {}
	var kinds := {}
	var sites := {}
	for c in case["clues"]:
		var id := String(c["id"])
		if ids.has(id):
			errors.append("shape: duplicate clue id %s" % id)
		ids[id] = true
		kinds[c["kind"]] = true
		if not CaseData.EVIDENCE_KINDS.has(c["kind"]):
			errors.append("shape: %s has unknown kind %s" % [id, c["kind"]])
		if not CaseData.SOURCES.has(CaseData.source_kind(c["source"])):
			errors.append("shape: %s has unknown source %s" % [id, c["source"]])
		if int(c["beat"]) < 1 or int(c["beat"]) > BeatSheet.COUNT:
			errors.append("shape: %s has beat %s" % [id, c["beat"]])
			continue
		if c["place"] != "" and CaseData.zone_of_place(c["place"]) != c["zone"]:
			errors.append("shape: %s is at %s, which is not in %s" % [id, c["place"], c["zone"]])
		if not BeatSheet.is_open(c["zone"], int(c["beat"])):
			errors.append("shape: %s is in %s, which is not open at beat %d" % [id, c["zone"], c["beat"]])
		if c["reveals"].is_empty():
			errors.append("shape: %s reveals nothing" % id)
		if c["source"] == "site":
			if int(c["site"]) < 0:
				errors.append("shape: %s has no evidence site in %s" % [id, c["zone"]])
			var key := "%s#%d" % [c["zone"], c["site"]]
			if sites.has(key):
				errors.append("shape: %s shares evidence site %s" % [id, key])
			sites[key] = true
		if c["kind"] == "dimensional" and not _reveals_any(c, ["gate"]):
			errors.append("shape: dimensional clue %s says nothing about the aperture" % id)
		for f in c["reveals"]:
			if String(f).begins_with("truth:"):
				errors.append("shape: %s reveals a truth fact directly" % id)
		if c["fallback"] != "":
			var fz := CaseData.zone_of_place(c["fallback"])
			if fz == "" or not BeatSheet.is_open(fz, int(c["beat"])):
				errors.append("shape: fallback of %s (%s) is not open at beat %d" % [id, c["fallback"], c["beat"]])
	if kinds.size() < CaseData.MIN_KINDS:
		errors.append("shape: only %d evidence kinds used, need %d" % [kinds.size(), CaseData.MIN_KINDS])
	var acc: Dictionary = case["accusation"]
	for pillar in ["means", "opportunity", "motive"]:
		if acc["pillars"].get(pillar, []).is_empty() or not ids.has(acc["links"].get(pillar, "")):
			errors.append("shape: the accusation has no %s link" % pillar)


# --- the seven rules ---------------------------------------------------------

static func _check_rules(case: Dictionary, errors: Array) -> void:
	var t: Dictionary = case["truth"]
	var culprit := String(t["culprit"])
	var first := String(t["first_theory"])

	# R1: the culprit is met on screen before the Midpoint.
	var met := BeatSheet.COUNT + 1
	for c in case["clues"]:
		if CaseData.source_person(c["source"]) == culprit:
			met = mini(met, int(c["beat"]))
	if met >= CaseData.BEAT_MIDPOINT:
		errors.append("R1: culprit %s is not met before the Midpoint (first at beat %d)" % [culprit, met])

	# R2: everything the accusation needs is obtainable from required clues
	# alone, and a required clue never depends on a side character being there.
	var required_walk := walk(case, true)
	var rs: CaseState = required_walk["state"]
	var want := CaseGenerator.accusation_facts(case)
	for f in want:
		if not rs.knows(f):
			errors.append("R2: %s cannot be reached through required clues" % f)
	if rs.accused != culprit:
		errors.append("R2: the required route stops at beat %d and never reaches the accusation" % rs.beat)
	elif rs.beat != BeatSheet.COUNT:
		errors.append("R2: the case does not reach the Final Image after the accusation")
	for c in case["clues"]:
		if c["required"] and _is_side(c["source"]) and c["fallback"] == "":
			errors.append("R2: required clue %s depends on %s with no fallback" % [c["id"], c["source"]])

	# The eager walk must find every clue: nothing is unreachable.
	var full := walk(case)
	var fs: CaseState = full["state"]
	if full["stuck"]:
		errors.append("shape: the walk did not settle in %d steps" % WALK_LIMIT)
	for c in case["clues"]:
		if not fs.found.has(c["id"]):
			errors.append("shape: clue %s can never be found" % c["id"])

	# R3: each herring has an innocent explanation the player can reach, and
	# what clears a suspect is a different kind of evidence from what accused them.
	var herring_kind := {}
	var clear_kind := {}
	for c in case["clues"]:
		for f in c["reveals"]:
			var p := String(f).split(":")
			if p[0] == "herring":
				herring_kind[p[1]] = c["kind"]
			elif p[0] == "clears":
				clear_kind[p[1]] = c["kind"]
	for s in herring_kind:
		if not fs.knows("herring_explained:%s" % s):
			errors.append("R3: the herring about %s is never explained" % s)
		if clear_kind.get(s, "") == herring_kind[s]:
			errors.append("R3: %s is cleared by the same kind of evidence (%s) that accused them" % [s, herring_kind[s]])
		if s == culprit:
			errors.append("R3: a herring points at the culprit")

	# R4: the Midpoint clears the first leading theory.
	var cleared_at := int(full["learned"].get("clears:%s:%s" % [first, CaseData.PEOPLE[first]["clear"]["why"]], 0))
	if cleared_at != CaseData.BEAT_MIDPOINT:
		errors.append("R4: the first theory (%s) is cleared at beat %d, not the Midpoint" % [first, cleared_at])

	# R5: All Is Lost costs an ally, a zone or a clue, and never one the Finale
	# needs: the lazy player, who left everything for later, can still finish.
	var lost: Dictionary = case["beats"][CaseData.BEAT_ALL_IS_LOST - 1].get("loses", {})
	if lost.is_empty():
		errors.append("R5: All Is Lost takes nothing")
	if CaseData.SUSPECTS.has(lost.get("ally", "")):
		errors.append("R5: All Is Lost removes a suspect")
	var lazy := lazy_walk(case)
	var ls: CaseState = lazy["state"]
	for f in want:
		if not ls.knows(f):
			errors.append("R5: %s is lost for a player who left it until after beat %d" % [f, ls.beat])

	# R6: no beat's unlock can be met before the previous beat's.
	var earliest := {}  # fact -> the earliest beat any clue can reveal it
	for c in case["clues"]:
		for f in c["reveals"]:
			earliest[f] = mini(int(earliest.get(f, BeatSheet.COUNT)), int(c["beat"]))
	earliest["standing:accusation_made"] = CaseData.BEAT_FINALE
	for n in range(2, BeatSheet.COUNT + 1):
		var latest := 0
		for u in case["beats"][n - 1]["unlock"]:
			var at := BeatSheet.COUNT + 1
			for f in earliest:
				if f == u or String(f).begins_with(String(u) + ":"):
					at = mini(at, int(earliest[f]))
			if at > BeatSheet.COUNT:
				errors.append("R6: beat %d needs %s, which no clue reveals" % [n, u])
			latest = maxi(latest, at)
		if latest != n - 1:
			errors.append("R6: beat %d can be unlocked from beat %d" % [n, latest])

	# R7: with every fact known, exactly one suspect has means, opportunity and
	# motive; the culprit has no clearing fact and every innocent has one.
	var all := CaseState.new()
	for f in case["facts"]:
		all.known[f] = true
	var viable := all.viable(case)
	if viable != [culprit]:
		errors.append("R7: suspects with all three pillars are %s, expected only %s" % [viable, culprit])
	for s in CaseData.SUSPECTS:
		var cleared := all.knows("clears:%s" % s)
		if s == culprit and cleared:
			errors.append("R7: a fact clears the culprit")
		if s != culprit and not cleared:
			errors.append("R7: nothing clears %s" % s)
	if fs.viable(case) != [culprit]:
		errors.append("R7: the finished investigation supports %s, not only %s" % [fs.viable(case), culprit])


static func _is_side(source: String) -> bool:
	var who := CaseData.source_person(source)
	return who != "" and who != "varga" and not CaseData.SUSPECTS.has(who)

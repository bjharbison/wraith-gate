class_name CaseGenerator
extends RefCounted
## Seed -> case (M2-1; design: docs/STORY.md, rules: bible sections 2 and 5).
## Rolls the truth (culprit, motive, method, time of death, accomplice, keystone
## lie, the two leading theories), then casts facts into the fifteen beats as
## clues. The result is a plain dictionary (strings, numbers, arrays: safe to
## write as JSON) that CaseValidator must pass before anyone sees it; a case
## that fails is rolled again on the next sub-seed.
##
## No autoloads, no global RNG, no tile positions: a seeded clue names a zone
## and an index into that zone's evidence sites, and the caller resolves it.

const STREAM := "%s::case::v%d::%d"  # seed, CASE_VERSION, attempt
const CANON_PATH := "res://story/canon_case.json"  # the Canon Case, frozen (M2-3)


## cast: story/data/cast.json parsed. site_counts: zone or interior id -> how
## many evidence sites its layout has. opts: "mode" ("canon" forces the cast's
## canon truth; default: canon when the seed is the canon seed, else "new"),
## "truth" (a full truth to build as given, for tests), "check" (a Callable
## case -> {"ok", "errors"} used instead of CaseValidator.validate).
## "fresh" (true: build the Canon Case from the tables even though it is
## frozen; the freeze tool and the drift test use it), "canon_path" (tests).
## Returns the case, with "ok" false and "errors" filled if no attempt passed.
##
## The Canon Case (the canon seed in canon mode) is not built here in play: it
## is read from story/canon_case.json (frozen(); M2-3), so a later change to the
## tables or to build() cannot move the case its text was written for.
static func generate(seed: String, cast: Dictionary, site_counts: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var canon_seed := String(cast.get("canon", {}).get("seed", ""))
	var mode := String(opts.get("mode", ""))
	if mode == "":
		mode = "canon" if seed == canon_seed else "new"
	if mode == "canon" and seed == canon_seed and not opts.has("truth") and not opts.has("check") \
			and not bool(opts.get("fresh", false)):
		var kept := frozen(cast, site_counts, String(opts.get("canon_path", CANON_PATH)))
		if not kept.is_empty():
			return kept
	var check: Callable = opts.get("check", Callable())
	var last := {}
	for attempt in CaseData.MAX_ATTEMPTS:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(STREAM % [seed, CaseData.CASE_VERSION, attempt])
		var truth: Dictionary
		if opts.has("truth"):
			truth = opts["truth"].duplicate(true)
		elif mode == "canon":
			truth = canon_truth(cast)
		else:
			truth = roll_truth(rng, cast)
		var case := build(seed, mode, attempt, truth, rng, site_counts)
		var verdict: Dictionary = check.call(case) if check.is_valid() else CaseValidator.validate(case, cast)
		case["ok"] = bool(verdict.get("ok", false))
		case["errors"] = verdict.get("errors", [])
		if case["ok"]:
			return case
		last = case
		if opts.has("truth"):
			break  # a given truth cannot be re-rolled
	return last


## The frozen Canon Case, or {} when it cannot be used: the file is missing or
## broken, it was frozen for another seed, CASE_VERSION or truth than the cast
## file's canon block, it names an evidence site the layout no longer has, or
## it no longer passes the validator. The caller then generates, and
## test_canon_case_frozen fails, so a stale file is seen and never played.
static func frozen(cast: Dictionary, site_counts: Dictionary, path: String = CANON_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var reader := JSON.new()  # parse() reports by its return value; parse_string would log an engine error
	if reader.parse(FileAccess.get_file_as_string(path)) != OK or not (reader.data is Dictionary) or not cast.has("canon"):
		return {}
	var case: Dictionary = thaw(reader.data)
	if String(case.get("seed", "")) != String(cast["canon"].get("seed", "")) or String(case.get("mode", "")) != "canon":
		return {}
	if not (case.get("version") is int) or case["version"] != CaseData.CASE_VERSION:
		return {}
	if not (case.get("truth") is Dictionary) or case["truth"] != canon_truth(cast):
		return {}
	if not (case.get("clues") is Array):
		return {}
	for c in case["clues"]:
		if not (c is Dictionary):
			return {}
		if String(c.get("source", "")) == "site":
			var site = c.get("site", -1)
			if not (site is int) or site < 0 or site >= int(site_counts.get(String(c.get("zone", "")), 0)):
				return {}
	if not bool(CaseValidator.validate(case, cast).get("ok", false)):
		return {}
	case["ok"] = true
	case["errors"] = []
	return case


## JSON gives every number back as a float; a case holds only whole numbers.
## Returns a deep copy with each whole float as an int, so a frozen case is
## the same dictionary the generator made.
static func thaw(value):
	if value is float and value == floorf(value):
		return int(value)
	if value is Array:
		var out_a: Array = []
		for v in value:
			out_a.append(thaw(v))
		return out_a
	if value is Dictionary:
		var out_d := {}
		for k in value:
			out_d[k] = thaw(value[k])
		return out_d
	return value


## The Canon Case's truth, from the cast file's "canon" block.
static func canon_truth(cast: Dictionary) -> Dictionary:
	var c: Dictionary = cast["canon"]
	return {
		"culprit": c["culprit"], "motive": c["motive"], "method": c["method"],
		"tod_true": c["tod_true"], "tod_reported": c["tod_reported"],
		"accomplice": c["accomplice"], "keystone": c["keystone"],
		"keystone_holder": CaseData.KEYSTONES[c["keystone"]]["holder"],
		"first_theory": c["first_theory"], "second_theory": c["second_theory"],
	}


## Every choice is drawn from a list already filtered to what the tables allow,
## so a rolled truth is valid by construction; the validator still checks it.
static func roll_truth(rng: RandomNumberGenerator, cast: Dictionary) -> Dictionary:
	var capable: Array = []
	var helpers: Array = []
	var by_id := {}
	for c in cast["core"]:
		by_id[c["id"]] = c
		if c["culprit_capable"] and CaseData.SUSPECTS.has(c["id"]):
			capable.append(c["id"])
		if c["accomplice_capable"]:
			helpers.append(c["id"])
	var culprit: String = _pick(rng, capable)
	var motive: String = _pick(rng, by_id[culprit]["motives"])
	var keystone: String = _pick(rng, CaseData.keystones_for(culprit, by_id[culprit]["methods"]))
	var method: String = _pick(rng, CaseData.methods_for(keystone, by_id[culprit]["methods"]))
	var pair: Array = _pick(rng, CaseData.theory_pairs(culprit, keystone))
	var tod: String = _pick(rng, CaseData.TOD_WINDOWS)
	var accomplice := ""
	var wants_helper := rng.randf() < CaseData.ACCOMPLICE_CHANCE
	helpers.erase(culprit)
	helpers.erase(pair[0])  # the first theory is fully explained at the Midpoint
	var helper: String = _pick(rng, helpers)  # drawn either way, so the stream does not fork
	if wants_helper:
		accomplice = helper
	return {
		"culprit": culprit, "motive": motive, "method": method,
		"tod_true": tod, "tod_reported": CaseData.TOD_REPORTED,
		"accomplice": accomplice, "keystone": keystone,
		"keystone_holder": CaseData.KEYSTONES[keystone]["holder"],
		"first_theory": pair[0], "second_theory": pair[1],
	}


## Casts a truth into beats and clues. rng is used only for evidence sites.
static func build(seed: String, mode: String, attempt: int, truth: Dictionary,
		rng: RandomNumberGenerator, site_counts: Dictionary) -> Dictionary:
	var culprit := String(truth["culprit"])
	var motive := String(truth["motive"])
	var method := String(truth["method"])
	var tod := String(truth["tod_true"])
	var first := String(truth["first_theory"])
	var second := String(truth["second_theory"])
	var keystone := String(truth["keystone"])
	var holder := String(CaseData.KEYSTONES[keystone]["holder"])
	var accomplice := String(truth["accomplice"])
	var m: Dictionary = CaseData.METHODS[method]
	var k: Dictionary = CaseData.KEYSTONES[keystone]
	var ft: Dictionary = CaseData.FIRST_THEORIES[first]
	var st: Dictionary = k["second"][second]
	var tod_shift := keystone == "tod_shift"
	var tod_beat := 13 if tod_shift else 10
	var tod_fact := "tod_true:%s" % tod
	var clues: Array = []

	# 1 Opening Image, 2 Theme Stated, 3 Set-Up
	clues.append(_clue("c_call", 1, "witness", "talk:varga", "office_window", [], ["standing:call_logged"], true))
	clues.append(_clue("c_evidence_kit", 2, "witness", "talk:greaves", "greaves_desk", [], ["standing:kit_signed"], true, "", "greaves_desk"))
	clues.append(_clue("c_captain_line", 3, "witness", "talk:brandt", "captain_office", [], ["standing:accident_line"], true, "", "captain_office"))
	clues.append(_clue("c_tod_report", 3, "witness", "talk:castellan", "car_pool", [],
		["tod_reported:%s" % truth["tod_reported"], "lie:castellan", "alibi_claim:castellan:%s" % CaseData.PEOPLE["castellan"]["claim"]], true))

	# 4 Catalyst: it is murder; three people lie on the plaza.
	clues.append(_clue("c_scene_trace", 4, "environmental", "record", "examiners_bay", [],
		["trace:%s:%s" % [method, m["early"]]], true, "means"))
	for s in ["kade", "lin", "rhee"]:
		clues.append(_clue("c_lie_%s" % s, 4, "witness", "talk:%s" % s, CaseData.PEOPLE[s]["lie"]["place"], [],
			["lie:%s" % s, "alibi_claim:%s:%s" % [s, CaseData.PEOPLE[s]["claim"]]], true))

	# 5 Debate, 6 Break into Two, 7 B Story
	clues.append(_clue("c_calendar", 5, "digital", "record", "examiners_bay", [], ["standing:courier_meeting"], true))
	clues.append(_clue("c_first_sighting", 6, "witness", "talk:%s" % ft["witness"], ft["sighting_place"], [],
		[ft["sighting"]], true, "herring:%s" % first, ft["sighting_fallback"]))
	clues.append(_clue_in("c_lie_okafor", 7, "witness", "talk:okafor", "paper_lantern", "", [],
		["lie:okafor", "alibi_claim:okafor:%s" % CaseData.PEOPLE["okafor"]["claim"]], true))

	# 8 Fun and Games: the first theory is built and its lie caught.
	clues.append(_clue("c_shuttle_camera", 8, "dimensional", "talk:finch", "shuttle_dock", [],
		["standing:aperture_open", "gate:helix_plaza:flicker"], false))
	clues.append(_clue("c_argument", 8, "witness", "talk:ansah", "shuttle_dock", [], ["standing:argument_0138"], false))
	clues.append(_clue("c_wiped_camera", 8, "witness", "talk:moreau", "arcade_court", [], ["standing:camera_wiped"], false))
	clues.append(_clue("c_castellan_morgue", 8, "witness", "talk:castellan", "morgue", [], ["seen:castellan:morgue:0300"], false))
	clues.append(_clue_in("c_herring_first", 8, ft["kind"], ft["source"], ft["zone"], ft["place"], [],
		["herring:%s:%s" % [first, ft["herring"]], "alibi_true:%s:%s" % [first, CaseData.PEOPLE[first]["true"]]],
		true, "herring:%s" % first, ft["fallback"]))
	clues.append(_clue_in("c_motive_first", 8, "digital", "record", "neon_arcade", "feed_booth", [],
		["motive_doc:%s:%s" % [CaseData.PEOPLE[first]["motive"], first]], false, "herring:%s" % first))
	clues.append(_clue_in("c_catch_first", 8, "witness", "interview:%s" % first, ft["interview_zone"], ft["interview_place"],
		["herring:%s:%s" % [first, ft["herring"]]], ["caught:%s" % first, "secret:%s" % first], true))
	clues.append(_clue_in("c_mid_trace", int(m["mid"]["beat"]), m["mid"]["kind"], "site", m["mid"]["zone"], "", [],
		["trace:%s:%s" % [method, m["mid"]["detail"]]], false, "means"))

	# 9 Midpoint: the first theory falls, the courier case opens, the second forms.
	clues.append(_clue("c_clear_first", 9, CaseData.PEOPLE[first]["clear"]["kind"], "record", "container_yard", [],
		["clears:%s:%s" % [first, CaseData.PEOPLE[first]["clear"]["why"]], "herring_explained:%s" % first],
		true, "clears:%s" % first))
	clues.append(_clue("c_courier_case", 9, "forensic", "record", "container_yard", [],
		["motive_doc:%s:%s" % [motive, culprit], "standing:ledger", "standing:figures_falsified",
			"standing:patent_voss_only", "standing:board_forced_run"], true, "motive"))
	clues.append(_clue("c_herring_second", 9, st["kind"], st["source"], st["place"], [],
		["herring:%s:%s" % [second, st["herring"]], "alibi_true:%s:%s" % [second, CaseData.PEOPLE[second]["true"]]],
		true, "herring:%s" % second, st["fallback"]))
	clues.append(_clue_in("c_gate_residue", 9, "dimensional", "site", "the_stacks", "", [],
		["gate:the_stacks:open", "standing:aperture_open"], false))

	# 10 Bad Guys Close In
	clues.append(_clue("c_story_printed", 10, "witness", "talk:marchetti", "arcade_court", [],
		["standing:story_printed"], true, "", "feed_booth"))
	if m["access"].has(second):
		clues.append(_clue("c_access_second", 10, "digital", "record", "feed_booth", [],
			["access:%s:%s" % [second, m["access"][second]]], false, "herring:%s" % second))
	clues.append(_clue("c_motive_second", 10, "digital", "record", "feed_booth", [],
		["motive_doc:%s:%s" % [CaseData.PEOPLE[second]["motive"], second]], false, "herring:%s" % second))
	if not tod_shift:
		clues.append(_clue("c_probe_note", 10, "forensic", "talk:auberon", "morgue", [],
			["keystone_doc:tod_shift:probe_note"], true, "opportunity", "morgue"))
		clues.append(_clue("c_catch_castellan", 10, "witness", "interview:castellan", "morgue",
			["keystone_doc:tod_shift:probe_note"], ["caught:castellan", "secret:castellan", tod_fact], true, "opportunity"))

	# Clearing links for the innocents who were never a leading theory.
	for s in CaseData.SUSPECTS:
		if s == culprit or s == first or s == second:
			continue
		var cl: Dictionary = CaseData.PEOPLE[s]["clear"]
		var needs: Array = [tod_fact] if cl["needs_tod"] else []
		clues.append(_clue("c_clear_%s" % s, maxi(8, tod_beat) if cl["needs_tod"] else 8, cl["kind"], cl["source"], cl["place"],
			needs, ["clears:%s:%s" % [s, cl["why"]]], true, "clears:%s" % s, cl["fallback"]))

	# 11 All Is Lost, 12 Dark Night
	clues.append(_clue("c_varga_report", 11, "forensic", "record", "varga_desk", [], ["secret:varga", "lie:varga"], true))
	clues.append(_clue("c_does_not_fit", 12, "digital", "board", "clay_desk", [], ["standing:does_not_fit"], true))

	# 13 Break into Three: the keystone lie is caught and every alibi re-sorts.
	var doc: Dictionary = k["doc"]
	var doc_fact := "keystone_doc:%s:%s" % [keystone, doc["detail"]]
	clues.append(_clue("c_keystone_doc", 13, doc["kind"], doc["source"], doc["place"], [], [doc_fact], true, "opportunity", doc["fallback"]))
	var caught: Array = ["caught:%s" % holder, "secret:%s" % holder]
	if tod_shift:
		caught.append(tod_fact)
	clues.append(_clue_in("c_catch_keystone", 13, "witness", "interview:%s" % holder, k["interview_zone"], k["interview_place"],
		[doc_fact], caught, true, "opportunity"))
	var sc: Dictionary = CaseData.PEOPLE[second]["clear"]
	clues.append(_clue("c_clear_second", 13, sc["kind"], sc["source"], sc["place"], ["caught:%s" % holder, tod_fact],
		["clears:%s:%s" % [second, sc["why"]], "herring_explained:%s" % second], true, "clears:%s" % second, sc["fallback"]))
	var gap: Dictionary = CaseData.PEOPLE[culprit]["gap_clue"]
	clues.append(_clue("c_opportunity", 13, gap["kind"], gap["source"], gap["place"], ["caught:%s" % holder, tod_fact],
		["alibi_true:%s:%s" % [culprit, CaseData.PEOPLE[culprit]["gap"]]], true, "opportunity", gap["fallback"]))
	clues.append(_clue("c_outflow_route", 13, "witness", "talk:tam", "ferry_stage", [], ["standing:outflow_route"], false))

	# 14 Finale: means, in Sublevel Seven. 15 Final Image: the hook.
	var decisive := "trace:%s:%s" % [method, m["decisive"]]
	var access := "access:%s:%s" % [culprit, m["access"][culprit]]
	clues.append(_clue_in("c_decisive_trace", 14, m["decisive_kind"], "record", "sublevel_seven", "", [], [decisive], true, "means"))
	clues.append(_clue_in("c_access", 14, "forensic", "record", "sublevel_seven", "", [decisive], [access], true, "means"))
	if accomplice != "":
		clues.append(_clue_in("c_accomplice", 14, "digital", "record", "sublevel_seven", "", [decisive],
			["accomplice:%s:%s" % [accomplice, CaseData.PEOPLE[accomplice]["accomplice_act"]]], false))
	clues.append(_clue("c_routing_code", 15, "digital", "record", "office_window", ["standing:accusation_made"],
		["standing:routing_code"], false))

	clues.sort_custom(func(a, b): return int(a["beat"]) < int(b["beat"]) if a["beat"] != b["beat"] else String(a["id"]) < String(b["id"]))
	_assign_sites(clues, rng, site_counts)

	var clears := {}
	for s in CaseData.SUSPECTS:
		if s != culprit:
			clears[s] = "clears:%s:%s" % [s, CaseData.PEOPLE[s]["clear"]["why"]]
	var facts := {}
	for c in clues:
		for f in c["reveals"]:
			facts[f] = true
	var fact_list: Array = facts.keys()
	fact_list.sort()
	var full_truth := truth.duplicate(true)
	full_truth["keystone_holder"] = holder
	return {
		"version": CaseData.CASE_VERSION, "seed": seed, "mode": mode, "attempt": attempt,
		"truth": full_truth,
		"truth_facts": ["truth:culprit:%s" % culprit, "truth:motive:%s" % motive, "truth:method:%s" % method,
			"truth:accomplice:%s" % (accomplice if accomplice != "" else "none"), "truth:tod:%s" % tod],
		"beats": BeatSheet.cast(full_truth),
		"clues": clues,
		"facts": fact_list,
		"accusation": {
			"opens_on": [decisive],
			"pillars": {
				"means": [decisive, access],
				"opportunity": [tod_fact, "alibi_true:%s:%s" % [culprit, CaseData.PEOPLE[culprit]["gap"]]],
				"motive": ["motive_doc:%s:%s" % [motive, culprit]],
			},
			"links": {"means": "c_access", "opportunity": "c_opportunity", "motive": "c_courier_case"},
			"clears": clears,
		},
		"ok": false, "errors": [],
	}


## Every fact the accusation needs to stand: the three pillars against the
## culprit and one clearing fact for each innocent.
static func accusation_facts(case: Dictionary) -> Array:
	var out: Array = []
	var acc: Dictionary = case["accusation"]
	for pillar in ["means", "opportunity", "motive"]:
		for f in acc["pillars"][pillar]:
			if not out.has(f):
				out.append(f)
	for s in CaseData.SUSPECTS:
		if acc["clears"].has(s):
			out.append(acc["clears"][s])
	return out


static func _clue(id: String, beat: int, kind: String, source: String, place: String, requires: Array,
		reveals: Array, required: bool, role: String = "", fallback: String = "") -> Dictionary:
	return _clue_in(id, beat, kind, source, CaseData.zone_of_place(place), place, requires, reveals, required, role, fallback)


## A clue. zone: the zone or interior it is found in. place: a landmark in it,
## or "" (a seeded site, or an interior whose layout is not written yet).
## site: index into the zone's evidence sites for source "site", else -1.
## fallback: the landmark where the same facts can be found as a record if the
## person named in source is gone ("" when the source is not a side character).
static func _clue_in(id: String, beat: int, kind: String, source: String, zone: String, place: String,
		requires: Array, reveals: Array, required: bool, role: String = "", fallback: String = "") -> Dictionary:
	return {"id": id, "beat": beat, "kind": kind, "source": source, "zone": zone, "place": place, "site": -1,
		"requires": requires.duplicate(), "reveals": reveals.duplicate(), "required": required, "role": role,
		"fallback": fallback}


## Seeded clues take distinct evidence sites, zone by zone, in clue order. A
## zone with no sites (or fewer than it needs) leaves site at -1; the validator
## reports it.
static func _assign_sites(clues: Array, rng: RandomNumberGenerator, site_counts: Dictionary) -> void:
	var zones: Array = site_counts.keys()
	zones.sort()
	var order := {}
	for z in zones:
		var idx: Array = range(int(site_counts[z]))
		for i in range(idx.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = idx[i]
			idx[i] = idx[j]
			idx[j] = t
		order[z] = idx
	for c in clues:
		if c["source"] == "site" and order.has(c["zone"]) and not order[c["zone"]].is_empty():
			c["site"] = int(order[c["zone"]].pop_front())


static func _pick(rng: RandomNumberGenerator, options: Array):
	return options[rng.randi_range(0, options.size() - 1)]

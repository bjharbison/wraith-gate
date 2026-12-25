class_name StoryDirector
extends Node
## Generates the case truth first, deterministically from seed + generation
## version. LLMs never touch anything here; they only decorate the facts.
## Autoload name: Story.

const GENERATION_VERSION_STABLE := 1
const GENERATION_VERSION_NEXT := 2
const GENERATION_VERSION := GENERATION_VERSION_STABLE  # kept so existing callers compile

const SUSPECTS := [
	{"id": "kade", "name": "Marcus Kade", "role": "Helix security chief"},
	{"id": "lin", "name": "Dr. Imogen Lin", "role": "Voss's research partner"},
	{"id": "okafor", "name": "Tobi Okafor", "role": "fixer, Neon Heights"},
	{"id": "rhee", "name": "Sela Rhee", "role": "Helix board liaison"},
]
const MOTIVES := ["buried test data", "a stolen patent", "a blackmail ledger", "a board coup"]
const EVIDENCE_KINDS := ["forensic", "digital", "witness"]
const CAST_PATH := "res://story/data/cast.json"

signal evidence_collected(evidence_id: String)
signal case_file_complete
signal clue_found(clue_id: String)  # generation 2 (M2-1)
signal fact_revealed(fact: String)
signal beat_changed(beat: int)
signal lie_caught(person: String, clue_id: String)  # M2-7: emitted only by find_clue
signal theory_checked(result: Dictionary)  # M2-6: after every board check
signal accusation_made(result: Dictionary)  # M2-8: once, after a successful accuse
signal quest_changed(id: String, what: String)  # M3-5: "made", "step", "kept", "broken"

var seed_text := ""
var generation_version := GENERATION_VERSION_STABLE
var rng := RandomNumberGenerator.new()
var murderer := ""
var motive := ""
## Generation 1: the three street pickups [{id, kind, cell:[x,y], points_to, collected}].
## Generation 2 with a case (M2-5): one entry per clue the bound CaseWorld can
## place, in case order: {id (the clue id), kind, cell, space, source, person,
## points_to "", available, collected}. The view and the bot filter it.
var evidence: Array = []
## Generation 2 on the region (M2-1): the validated case and the player's
## progress through it. {} and null on the slice. M2-8 drives the beats'
## gates (docs/STORY.md).
var case := {}
var state: CaseState = null
## Set by bind_world (M2-5); null on the slice and in pure tests.
var world: CaseWorld = null
## The Investigation Board (M2-6): {"links": [[a, b], ...], "theory": {"suspect",
## "means", "opportunity", "motive"}, "failed": int}. board_command is its one
## writer; BoardLogic decides everything about it.
var board := BoardLogic.empty_board()
## The result of the latest "theory" command (BoardLogic.check_theory); not saved.
var last_check := {}
## Per person (M2-4, M2-7): {"trust": int, "presented": [clue ids shown that
## did not break a lie, in order, no repeats], "caught": bool (an interview
## clue of theirs is found)}. Trust is -3..3 and gates optional lines only.
var interviews := {}
## Quest ids a dialogue started (M2-4 stores them; M3-5 acts on them).
var quests_started: Array = []
## M3-5 (docs/STORY.md section 12). The slate (CaseText.quests from
## quests_path, read in generate()); the rows (id -> Quests.new_row() shape),
## saved in flags["quests"] once non-empty; fates (side id -> "gone"), saved in
## flags["fates"] once non-empty and never unset. Quests decides; this applies.
var quests_path := CaseText.QUESTS_PATH
var quest_slate := {}
var quests := {}
var fates := {}
var _quest_roster: Array = []   # the roster quests_tick was last given (clear targets)
var _quest_place: Callable      # the place lookup quests_tick was last given
var _quest_changes: Array = []  # changes made by commands, returned by the next quests_tick
## M3-2: things said once and remembered (`mark:<id>` in dialogue): who Clay
## has met, which want he has heard. Append-only; saved in flags["marks"] once
## there is one. Dialogue reads it through the context; nothing else decides on it.
var marks: Array = []
## What the beats and the accusation did (M2-8), saved as story.flags. Keys, all
## optional: "ungated" (a save from before M2-8: every gate open, for good),
## "beats_applied" (highest beat whose city effect has run), "varga_out",
## "gates" (gate: facts from beat city effects, for M3), "accusation"
## ({suspect, correct, supported, outcome, links}), "epilogue_seen",
## "aperture_page_seen" (M4-14: CaseFlow.APERTURE_FLAG; main writes it),
## "case_file_seen" (M4-11: CaseFile.SEEN_FLAG; main writes it when the closing page closes).
## M4-21: rebuild_accusation writes accusation and epilogue_seen for a file that lost them.
var flags := {}


## Call before generate(). null unbinds.
var _cast_ids: Array = []  # core then side ids, read once (gone_people)

func bind_world(p_world: CaseWorld) -> void:
	world = p_world
	if world != null:
		world.absent_source = fated  # M3-3: a gone holder's talk clue becomes its fallback record


## M3-3: side ids a quest outcome has taken out of the city, in the order it
## happened (the keys of `fates`). Not the beat's lost ally and not the accused:
## those are the story's own and their clues are cast around them.
func fated() -> Array:
	var out: Array = []
	for id in fates:
		if String(fates[id]) == "gone":
			out.append(String(id))
	return out


static func is_known_version(version: int) -> bool:
	return version == GENERATION_VERSION_STABLE or version == GENERATION_VERSION_NEXT


## The stream is seeded from seed + version, so a save always regenerates
## the world it was made in. Version 2 is behind --gen=2 until M2-1.
func generate(seed: String, district: Dictionary, version: int = GENERATION_VERSION_STABLE) -> void:
	if not is_known_version(version):
		push_warning("StoryDirector: unknown generation version %d; using %d." % [version, GENERATION_VERSION_STABLE])
		version = GENERATION_VERSION_STABLE
	seed_text = seed
	generation_version = version
	rng = RandomNumberGenerator.new()
	rng.seed = hash("%s::story::v%d" % [seed, version])
	case = {}
	state = null
	board = BoardLogic.empty_board()
	last_check = {}
	interviews = {}
	quests_started = []
	marks = []
	flags = {}
	quests = {}
	fates = {}
	_quest_changes = []
	_quest_roster = []
	quest_slate = Quests.load_slate(quests_path)
	# The version 1 roll always draws on this stream: spawn_roster and
	# spawn_region read the same stream after it, so the draw order must not
	# move. On generation 2 with a case its three pickups are thrown away (M2-5).
	_roll_v1(district)
	if version == GENERATION_VERSION_NEXT and district.has("site_counts"):
		# The case rolls on its own streams (seed::case::v2::attempt), so it
		# never moves a spawn.
		case = CaseGenerator.generate(seed, load_cast(), district["site_counts"])
		state = CaseState.new()
		state.fact_revealed.connect(func(f: String) -> void: fact_revealed.emit(f))
		state.beat_changed.connect(func(b: int) -> void: beat_changed.emit(b))
		if not bool(case.get("ok", false)):
			push_error("StoryDirector: no valid case for seed '%s': %s" % [seed, case.get("errors", [])])
		_build_evidence()
		_refresh_evidence()


## Generation 2: one evidence entry per placeable clue, in case order.
func _build_evidence() -> void:
	evidence = []
	if world == null:
		return
	for c in case.get("clues", []):
		var pt := world.point(c)
		if pt.is_empty():
			continue
		var cell: Vector2i = pt["cell"]
		evidence.append({"id": String(c["id"]), "kind": String(c["kind"]), "cell": [cell.x, cell.y],
			"space": String(pt["space"]), "source": String(pt["source"]), "person": String(pt["person"]),
			"points_to": "", "available": false, "collected": false})


## Generation 2: available and collected follow the case state.
func _refresh_evidence() -> void:
	if state == null:
		return
	for e in evidence:
		var c := CaseState.clue(case, e["id"])
		e["available"] = not c.is_empty() and state.is_available(case, c)
		e["collected"] = state.found.has(e["id"])


## The cast roster (story/data/cast.json) parsed; {} if the file is missing or broken.
static func load_cast(path: String = CAST_PATH) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text) if text != "" else null
	return parsed if parsed is Dictionary else {}


func _roll_v1(district: Dictionary) -> void:
	murderer = SUSPECTS[rng.randi_range(0, SUSPECTS.size() - 1)]["id"]
	motive = MOTIVES[rng.randi_range(0, MOTIVES.size() - 1)]
	var sites: Array = district["evidence_candidates"].duplicate()
	_shuffle(sites)
	var herring := _other_suspect()
	evidence.clear()
	for i in EVIDENCE_KINDS.size():
		var cell: Vector2i = sites[i]
		evidence.append({
			"id": "ev_%d" % i,
			"kind": EVIDENCE_KINDS[i],
			"cell": [cell.x, cell.y],
			# Two of three point at the murderer, one is a red herring:
			# every case is solvable from the full set.
			"points_to": herring if i == 2 else murderer,
			"collected": false,
		})


## The one way a clue is found in play (M2-1): the evidence pickup, a dialogue
## effect, an interview and the board all end here. Learns the clue's facts,
## then moves the beat on for as long as the next beat's unlock facts are
## known. False when there is no case or the clue cannot be found now.
func find_clue(clue_id: String) -> bool:
	if state == null or not state.find(case, clue_id):
		return false
	clue_found.emit(clue_id)
	var c := CaseState.clue(case, clue_id)
	var source := String(c.get("source", ""))
	if source.begins_with("interview:"):
		var person := source.substr(10)
		_row(person)["caught"] = true
		lie_caught.emit(person, clue_id)
	while state.advance(case):
		pass
	_refresh_evidence()
	evidence_collected.emit(clue_id)  # existing listeners (main's toast) keep working
	return true


## Generation 1 only: the walk-over pickup. On generation 2 a clue is found
## through find_clue (CaseWorld.try_find) and this returns false.
func collect(evidence_id: String) -> bool:
	if state != null:
		return false
	for e in evidence:
		if e["id"] == evidence_id and not e["collected"]:
			e["collected"] = true
			evidence_collected.emit(evidence_id)
			if collected_count() == evidence.size():
				case_file_complete.emit()
			return true
	return false


func collected_count() -> int:
	var n := 0
	for e in evidence:
		if e["collected"]:
			n += 1
	return n


func is_solvable() -> bool:
	var votes := {}
	for e in evidence:
		votes[e["points_to"]] = int(votes.get(e["points_to"], 0)) + 1
	return int(votes.get(murderer, 0)) > evidence.size() / 2


func suspect_name(id: String) -> String:
	for s in SUSPECTS:
		if s["id"] == id:
			return s["name"]
	return "Unknown"


## Generation 1 (or no case): {"collected": ids}, unchanged, so slice hashes
## do not move. Generation 2 with a case (M2-5): found clue ids as collected,
## plus beat, facts, accused and board.
func to_save() -> Dictionary:
	if state != null:
		var s := state.to_save()
		var out := {"collected": s["found"], "beat": s["beat"], "facts": s["facts"],
			"accused": s["accused"], "board": board.duplicate(true)}
		# M2-4: written only once something is in them, so a run that never
		# talks keeps the state hash it had before (bot and replay hashes).
		# M2-7: a row that only says "caught" is derived from the found clues
		# (apply_save rebuilds it), so a run that never talks or presents still
		# writes nothing here.
		if _interviews_hold_choices():
			out["interviews"] = interviews.duplicate(true)
		# M2-8: flags join the same key, and only once something is in them, so
		# an ungated bot run that never accuses keeps its hash.
		var f: Dictionary = flags.duplicate(true)
		if not quests_started.is_empty():
			f["quests_started"] = quests_started.duplicate()
		if not marks.is_empty():
			f["marks"] = marks.duplicate()
		if not quests.is_empty():
			f["quests"] = quests.duplicate(true)  # M3-5
		if not fates.is_empty():
			f["fates"] = fates.duplicate()
		if not f.is_empty():
			out["flags"] = f
		return out
	var ids: Array = []
	for e in evidence:
		if e["collected"]:
			ids.append(e["id"])
	return {"collected": ids}


## Generation 2: a save written before M2-5 has beat 0 and ev_ ids; it loads at
## beat 1 with nothing found (CaseState.apply_save drops unknown ids).
func apply_save(data: Dictionary) -> void:
	if state != null:
		state.apply_save(case, {"beat": maxi(1, int(data.get("beat", 1))), "facts": data.get("facts", []),
			"found": data.get("collected", []), "accused": data.get("accused", "")})
		var b = data.get("board", {})
		# M2-6: unknown or unfound clue ids, unknown suspects and malformed pairs
		# are dropped; keys the board does not know are kept.
		board = BoardLogic.clean(case, state, b if b is Dictionary else {})
		last_check = {}
		interviews = {}
		var iv = data.get("interviews", {})
		if iv is Dictionary:
			for person in iv:
				if iv[person] is Dictionary:
					var row: Dictionary = iv[person].duplicate(true)
					row["trust"] = clampi(int(row.get("trust", 0)), Dialogue.TRUST_MIN, Dialogue.TRUST_MAX)
					# M2-7: only clues of this case, no repeats; caught is
					# recomputed below from the found clues, never trusted.
					var shown: Array = []
					var given = row.get("presented", [])
					if given is Array:
						for id in given:
							if not CaseState.clue(case, String(id)).is_empty() and not shown.has(String(id)):
								shown.append(String(id))
					row["presented"] = shown
					row["caught"] = false
					interviews[String(person)] = row
		for c in case.get("clues", []):
			var source := String(c["source"])
			if source.begins_with("interview:") and state.found.has(c["id"]):
				_row(source.substr(10))["caught"] = true
		quests_started = []
		marks = []
		flags = {}
		quests = {}
		fates = {}
		_quest_changes = []
		var saved_flags = data.get("flags", {})
		if saved_flags is Dictionary:
			flags = saved_flags.duplicate(true)
			flags.erase("quests_started")
			flags.erase("marks")
			flags.erase("quests")
			flags.erase("fates")
			_load_quests(saved_flags.get("quests", {}), saved_flags.get("fates", {}))
			if saved_flags.get("marks") is Array:
				for m in saved_flags["marks"]:
					if Dialogue.is_mark_id(String(m)) and not marks.has(String(m)):
						marks.append(String(m))
			if flags.has("beats_applied"):
				# JSON reads every number as a float; the count is whole (M2-9).
				flags["beats_applied"] = int(flags["beats_applied"])
			if saved_flags.get("quests_started") is Array:
				for q in saved_flags["quests_started"]:
					if not quests_started.has(String(q)):
						quests_started.append(String(q))
		_refresh_evidence()
		return
	var ids: Array = data.get("collected", [])
	for e in evidence:
		e["collected"] = ids.has(e["id"])


## The full interview record of a person, created on first use (M2-7).
func _row(person: String) -> Dictionary:
	if not interviews.has(person):
		interviews[person] = {"trust": 0, "presented": [], "caught": false}
	var row: Dictionary = interviews[person]
	if not row.has("presented"):
		row["presented"] = []
	if not row.has("caught"):
		row["caught"] = false
	return row


## True when some row carries something the found clues do not: trust or a
## presentation.
func _interviews_hold_choices() -> bool:
	for person in interviews:
		var row: Dictionary = interviews[person]
		if int(row.get("trust", 0)) != 0 or not (row.get("presented", []) as Array).is_empty():
			return true
	return false


## Applies a presentation (M2-7). caught: finds the interview clue through
## CaseWorld.try_find (the reach-checked path of any find). deflect: the first
## time this clue is shown to this person, trust drops by one (clamped) and the
## clue id is appended to presented; shown again, nothing changes. nothing: no
## change. Returns Interview.judge's dictionary plus "changed".
func present(person: String, clue_id: String, space: String, pos: Vector2) -> Dictionary:
	var none := {"result": "nothing", "interview": "", "changed": false}
	if state == null:
		return none
	var verdict := Interview.judge(case, state, person, clue_id)
	match String(verdict["result"]):
		"caught":
			if world == null or not world.try_find(self, String(verdict["interview"]), space, pos):
				return none
			return {"result": "caught", "interview": String(verdict["interview"]), "changed": true}
		"deflect":
			var row := _row(person)
			if (row["presented"] as Array).has(clue_id):
				return {"result": "deflect", "interview": "", "changed": false}
			row["presented"].append(clue_id)
			row["trust"] = clampi(int(row["trust"]) + Interview.WRONG_TRUST, Dialogue.TRUST_MIN, Dialogue.TRUST_MAX)
			return {"result": "deflect", "interview": "", "changed": true}
	return none


func trust_of(person: String) -> int:
	return int(interviews.get(person, {}).get("trust", 0))


## Clamped to Dialogue.TRUST_MIN..TRUST_MAX; returns the new value.
func add_trust(person: String, delta: int) -> int:
	var row := _row(person)
	row["trust"] = clampi(int(row.get("trust", 0)) + delta, Dialogue.TRUST_MIN, Dialogue.TRUST_MAX)
	return int(row["trust"])


## The story commands that need no world (M2-4), shared by main.story_command
## and BotRunner.story_command so a replay applies them the same way:
##   trust "<person>|<signed int>": add_trust; true only when the value moved.
##   quest "<id>": appends once.
##   mark "<id>" (M3-2): appends once; refused unless Dialogue.is_mark_id.
## find (reach) and grant stay with their callers. False when nothing changed.
func apply_command(command: String, arg: String) -> bool:
	if state == null:
		return false
	match command:
		"trust":
			var parts := arg.split("|")
			if parts.size() != 2 or parts[0] == "" or not parts[1].is_valid_int():
				return false
			var before := trust_of(parts[0])
			return add_trust(parts[0], int(parts[1])) != before
		"quest":
			# M3-5: "<id>" starts a quest on offer; "<id>:<step id>" completes
			# the current step when it is that talk step.
			if arg.contains(":"):
				return _quest_talk(arg.get_slice(":", 0), arg.substr(arg.find(":") + 1))
			return _quest_start(arg)
		"mark":
			if not Dialogue.is_mark_id(arg) or marks.has(arg):
				return false
			marks.append(arg)
			return true
	return false


## The board's one writer (M2-6).
##   link "<clue a>|<clue b>": toggles the link (BoardLogic.toggle_link).
##   theory BoardLogic.encode_theory(...): sets the theory, runs the check (none
##     when no suspect is chosen), counts a check that did not hold in
##     board["failed"], emits theory_checked, and returns true.
## False when there is no case or the arg is refused (nothing changes then).
func board_command(command: String, arg: String) -> bool:
	if state == null:
		return false
	match command:
		"link":
			var parts := arg.split("|")
			if parts.size() != 2:
				return false
			return BoardLogic.toggle_link(case, state, board, parts[0], parts[1])
		"theory":
			var theory := BoardLogic.decode_theory(arg)
			# The suspect of the previous check (a selection with nobody ran no check).
			var before := String(board.get("theory", {}).get("suspect", ""))
			if theory.is_empty() or not BoardLogic.set_theory(case, state, board, theory):
				return false
			last_check = BoardLogic.check_theory(case, state, board)
			if not last_check.is_empty():
				# M2-11: failed counts checks in a row on one suspect that did not hold;
				# a check that holds, or one on someone else, starts it again.
				if bool(last_check["holds"]) or (before != "" and before != String(last_check["suspect"])):
					board["failed"] = 0
				if not bool(last_check["holds"]):
					board["failed"] = int(board.get("failed", 0)) + 1
				theory_checked.emit(last_check.duplicate(true))
			return true
	return false


## Names a suspect with one found clue per pillar (M2-8). CaseFlow.outcome
## judges the links first, then CaseState.accuse makes it permanent, the result
## goes in flags["accusation"] and the beat moves on (15). {} when the
## accusation is not open or the id is not a suspect; nothing changes then.
## A link that is not an offerable clue for its pillar is stored as "".
func accuse(suspect: String, links: Dictionary) -> Dictionary:
	if state == null or not state.can_accuse(case) or not CaseData.SUSPECTS.has(suspect):
		return {}
	var kept := {}
	for pillar in CaseFlow.PILLARS:
		var id := String(links.get(pillar, ""))
		kept[pillar] = id if CaseFlow.offerable(case, state, pillar).has(id) else ""
	var outcome := CaseFlow.outcome(case, state, suspect, kept)
	var r := state.accuse(case, suspect)
	if r.is_empty():
		return {}
	var acc := {"suspect": suspect, "correct": bool(r["correct"]), "supported": bool(r["supported"]),
		"outcome": outcome, "links": kept}
	flags["accusation"] = acc
	while state.advance(case):
		pass
	_refresh_evidence()
	accusation_made.emit(acc.duplicate(true))
	return acc.duplicate(true)


## M4-21: a file written before M4-22 after the accusation has the accused and
## no record. Rebuilds flags["accusation"] as accuse() would have written it for
## this name with no links offered, and marks the epilogue read. True when it
## wrote. Does nothing when nobody is accused or a record is there.
func rebuild_accusation() -> bool:
	if state == null or state.accused == "":
		return false
	var have = flags.get("accusation", null)
	if have is Dictionary and not have.is_empty():
		return false
	var suspect := state.accused
	var links := {}
	for pillar in CaseFlow.PILLARS:
		links[pillar] = ""
	var outcome := CaseFlow.outcome(case, state, suspect, links)
	var p: Dictionary = state.deduce(case).get(suspect, {})
	flags["accusation"] = {"suspect": suspect, "correct": outcome != "wrong",
		"supported": bool(p.get("means", false)) and bool(p.get("opportunity", false)) and bool(p.get("motive", false)),
		"outcome": outcome, "links": links}
	flags["epilogue_seen"] = true
	return true


## True when this person can no longer be met: an ally a beat took (Varga from
## beat 11), the person wrongly accused, and the culprit after a wrong accusation.
func is_gone(person: String) -> bool:
	if state == null or person == "":
		return false
	if String(fates.get(person, "")) == "gone":
		return true  # M3-5: a quest's broken (or kept) outcome
	for n in range(1, state.beat + 1):
		if String(BeatSheet.beat(n)["loses"].get("ally", "")) == person:
			return true
	var acc = flags.get("accusation", {})
	if acc is Dictionary and String(acc.get("outcome", "")) == "wrong":
		# A consequence, not a conclusion: nothing the player is shown is decided here.
		if person == String(acc.get("suspect", "")) or person == String(case["truth"]["culprit"]):
			return true
	return false


## Everyone is_gone() is true for, core and side, in cast order (M3-4). M3-5:
## a side character whose fate is "gone" is in it through is_gone.
func gone_people() -> Array:
	var out: Array = []
	if state == null:
		return out
	if _cast_ids.is_empty():
		var cast := load_cast()
		for group in ["core", "side"]:
			for c in cast.get(group, []):
				_cast_ids.append(String(c["id"]))
	for id in _cast_ids:
		if is_gone(id):
			out.append(id)
	return out


func is_case_closed() -> bool:
	return state != null and state.accused != "" and state.beat == BeatSheet.COUNT


func _other_suspect() -> String:
	var others: Array = []
	for s in SUSPECTS:
		if s["id"] != murderer:
			others.append(s["id"])
	return others[rng.randi_range(0, others.size() - 1)]


## Fisher-Yates on this director's own stream.
func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


# --- quests (M3-5; docs/STORY.md section 12) -----------------------------------------

## Quest ids on offer now (Quests.offered), judged for each giver with this
## director's marks and trust. [] with no case.
func quests_offered() -> Array:
	if state == null or quest_slate.is_empty():
		return []
	return Quests.offered(quest_slate, quests, state.beat, func(person: String) -> Dictionary:
		return Dialogue.context(case, state, person, trust_of(person), {"marks": marks}))


## True while no roster has been given (BotRunner.quest_world builds one then).
func wants_roster() -> bool:
	return _quest_roster.is_empty()


## "" or "gone".
func fate_of(person: String) -> String:
	return String(fates.get(person, ""))


func _quest_start(id: String) -> bool:
	if id == "" or not quests_offered().has(id):
		return false
	var row := Quests.new_row()
	quests[id] = row
	if not quests_started.has(id):
		quests_started.append(id)
	_enter_step(Quests.quest(quest_slate, id), row)
	_quest_note(id, "made", [])
	return true


## The talk step's command: refused unless that step is current and its goal is talk.
func _quest_talk(id: String, step_id: String) -> bool:
	var q := Quests.quest(quest_slate, id)
	if q.is_empty() or not quests.has(id):
		return false
	var row: Dictionary = quests[id]
	var step := Quests.current_step(q, row)
	if step.is_empty() or String(step.get("id", "")) != step_id or String(step["goal"].get("kind", "")) != "talk":
		return false
	_next_step(id, q, row)
	return true


## Interact at a fetch point (CaseWorld.quest_point_in_reach): the current
## step is a fetch and its point is in reach of Clay. Main and the runner route
## the story command "quest_take" (arg: quest id) here.
func quest_take(id: String, space: String, pos: Vector2) -> bool:
	if state == null or world == null or not quests.has(id):
		return false
	var q := Quests.quest(quest_slate, id)
	var row: Dictionary = quests[id]
	var step := Quests.current_step(q, row)
	if step.is_empty():
		return false
	var goal: Dictionary = step.get("goal", {})
	if String(goal.get("kind", "")) != "fetch":
		return false
	var at := world.place_cell(String(goal.get("zone", "")), String(goal.get("place", "")))
	if at.is_empty() or not world.in_reach(at, space, pos):
		return false
	_next_step(id, q, row)
	return true


## Moves a row to its next step (or past the last: kept on the next tick).
func _next_step(id: String, q: Dictionary, row: Dictionary) -> void:
	row["step"] = int(row["step"]) + 1
	_enter_step(q, row)
	if not Quests.current_step(q, row).is_empty():
		_quest_note(id, "step", [])


## Sets "at" and fixes a clear step's targets (with the roster last given).
func _enter_step(q: Dictionary, row: Dictionary) -> void:
	var step := Quests.current_step(q, row)
	row["at"] = String(step.get("id", ""))
	row["targets"] = []
	_fix_targets(step, row)


func _fix_targets(step: Dictionary, row: Dictionary) -> void:
	var goal: Dictionary = step.get("goal", {})
	if String(goal.get("kind", "")) != "clear" or not (row["targets"] as Array).is_empty():
		return
	if _quest_roster.is_empty() or not _quest_place.is_valid():
		return
	var at: Array = _quest_place.call(String(goal.get("zone", "")), String(goal.get("place", "")))
	row["targets"] = Quests.clear_targets(goal, _quest_roster, at)


func _quest_note(id: String, what: String, effects: Array) -> void:
	_quest_changes.append({"id": id, "what": what, "effects": effects})
	quest_changed.emit(id, what)


## Called once a tick by main and the runner, after find and beat work:
##   1. every active quest whose current step is met (Quests.step_met) moves on;
##   2. a quest whose last step is done is kept: its `kept` effects are applied;
##   3. every overdue quest is broken: its `broken` effects are applied.
## world: {"defeated": Array, "roster": Array (as Quests.clear_targets), "place":
## Callable(zone, place) -> [x, y] or []}. Returns the changes since the last
## call, commands' included: [{"id", "what", "effects": [the city and reward
## effects the caller applies]}]; trust, fate and mark are applied here.
func quests_tick(world_info: Dictionary) -> Array:
	if state == null or quest_slate.is_empty():
		var none := _quest_changes
		_quest_changes = []
		return none
	var roster = world_info.get("roster", [])
	if roster is Array and not roster.is_empty():
		_quest_roster = roster
	var place = world_info.get("place", null)
	if place is Callable and place.is_valid():
		_quest_place = place
	var defeated: Array = world_info.get("defeated", [])
	var knows := func(f: String) -> bool: return state.knows(f)
	for id in Quests.ids(quest_slate):
		if not quests.has(id) or String(quests[id].get("state", "")) != "active":
			continue
		var q := Quests.quest(quest_slate, id)
		var row: Dictionary = quests[id]
		for _guard in Quests.MAX_STEPS + 1:
			var step := Quests.current_step(q, row)
			if step.is_empty():
				break
			_fix_targets(step, row)
			if not Quests.step_met(q, row, defeated, knows):
				break
			_next_step(id, q, row)
		if int(row["step"]) >= (q.get("steps", []) as Array).size():
			row["state"] = "kept"
			row["at"] = ""
			_quest_note(id, "kept", _apply_outcome(q.get("kept", {})))
	for id in Quests.overdue(quest_slate, quests, state.beat):
		if not quests.has(id):
			quests[id] = {"state": "broken", "step": 0, "targets": [], "at": ""}
		var row: Dictionary = quests[id]
		row["state"] = "broken"
		row["at"] = ""
		_quest_note(id, "broken", _apply_outcome(Quests.quest(quest_slate, id).get("broken", {})))
	var out := _quest_changes
	_quest_changes = []
	return out


## Applies trust, fate and mark; returns the city and reward effects for the caller.
func _apply_outcome(outcome: Dictionary) -> Array:
	var rest: Array = []
	for e in outcome.get("effects", []):
		var p := Quests.parse_effect(String(e))
		match String(p.get("kind", "")):
			"trust":
				add_trust(String(p["a"]), int(p["n"]))
			"fate":
				if _is_side(String(p["a"])) and Quests.FATES.has(String(p["b"])):
					fates[String(p["a"])] = String(p["b"])
			"mark":
				if not marks.has(String(p["a"])):
					marks.append(String(p["a"]))
			"city", "reward":
				rest.append(String(e))
	return rest


func _is_side(person: String) -> bool:
	for c in load_cast().get("side", []):
		if String(c["id"]) == person:
			return true
	return false


## Rows and fates from a save: unknown quest ids, step indexes outside the
## quest, states outside Quests.STATES, fates outside Quests.FATES or for a
## non-side id are dropped. "at" is worked out again from the slate.
func _load_quests(saved_quests, saved_fates) -> void:
	if saved_quests is Dictionary:
		for id in saved_quests:
			var q := Quests.quest(quest_slate, String(id))
			var r = saved_quests[id]
			if q.is_empty() or not r is Dictionary or not Quests.STATES.has(String(r.get("state", ""))):
				continue
			var step := int(r.get("step", 0))
			if step < 0 or step > (q.get("steps", []) as Array).size():
				continue
			var targets: Array = []
			if r.get("targets") is Array:
				for t in r["targets"]:
					targets.append(String(t))
			var row := {"state": String(r["state"]), "step": step, "targets": targets, "at": ""}
			row["at"] = String(Quests.current_step(q, row).get("id", ""))
			quests[String(id)] = row
	if saved_fates is Dictionary:
		for person in saved_fates:
			if Quests.FATES.has(String(saved_fates[person])) and _is_side(String(person)):
				fates[String(person)] = String(saved_fates[person])

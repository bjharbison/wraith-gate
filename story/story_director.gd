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

var seed_text := ""
var generation_version := GENERATION_VERSION_STABLE
var rng := RandomNumberGenerator.new()
var murderer := ""
var motive := ""
var evidence: Array = []  # [{id, kind, cell:[x,y], points_to, collected}]
## Generation 2 on the region (M2-1): the validated case and the player's
## progress through it. {} and null on the slice. Not saved yet and nothing
## advances it yet: M2-5 turns its clues into the evidence above and M2-8
## drives the beats (docs/STORY.md).
var case := {}
var state: CaseState = null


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
	# The three street pickups still come from the version 1 roll on this
	# stream until M2-5 replaces them with the case's clues; spawn_roster and
	# spawn_region read the same stream after it, so the draw order must not move.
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
	while state.advance(case):
		pass
	return true


func collect(evidence_id: String) -> bool:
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


func to_save() -> Dictionary:
	var ids: Array = []
	for e in evidence:
		if e["collected"]:
			ids.append(e["id"])
	return {"collected": ids}


func apply_save(data: Dictionary) -> void:
	var ids: Array = data.get("collected", [])
	for e in evidence:
		e["collected"] = ids.has(e["id"])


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

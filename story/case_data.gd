class_name CaseData
extends RefCounted
## Every table the case generator rolls from (M2-1). Story rules as data, the
## way CombatData holds combat numbers. Source: docs/story/BIBLE.md sections 2
## and 5; design: docs/STORY.md. A static test keeps the ids here in step with
## the bible. Nothing in this file is text for the player.

const CASE_VERSION := 2
const SUSPECTS := ["kade", "lin", "okafor", "rhee", "castellan"]
const EVIDENCE_KINDS := ["forensic", "digital", "witness", "environmental", "dimensional"]
const MIN_KINDS := 4
const TOD_WINDOWS := ["0145_0155", "0150_0200", "0155_0205"]
const TOD_REPORTED := "0220_0240"
const MAX_ATTEMPTS := 32  # deterministic re-rolls before the generator gives up
const ACCOMPLICE_CHANCE := 0.5
const BEAT_MIDPOINT := 9
const BEAT_ALL_IS_LOST := 11
const BEAT_FINALE := 14

## Fact kinds (bible section 5, fact vocabulary). truth: facts are never revealed.
const FACT_KINDS := ["standing", "secret", "lie", "caught", "alibi_claim", "alibi_true", "seen", "access",
	"trace", "tod_reported", "tod_true", "motive_doc", "clears", "herring", "herring_explained", "gate",
	"keystone_doc", "accomplice", "accused"]

## Clue sources. talk: a conversation; interview: a lie caught by presenting
## evidence; site: a seeded evidence site in the zone; record: a thing examined
## at a landmark; board: a step taken on the Investigation Board.
const SOURCES := ["talk", "interview", "site", "record", "board"]

## Landmark or room -> the zone or interior it is in. Checked against the
## layouts by a test; interiors without a layout yet have no landmarks here
## and their clues carry place "".
const PLACES := {
	"office_window": "clay_office", "clay_desk": "clay_office", "varga_desk": "clay_office",
	"greaves_desk": "clay_office", "evidence_room": "clay_office", "captain_office": "clay_office",
	"precinct": "precinct_row", "car_pool": "precinct_row", "morgue": "precinct_row", "row_corner": "precinct_row",
	"helix_tower": "helix_plaza", "sealed_lift": "helix_plaza", "plaza_gate": "helix_plaza",
	"shuttle_dock": "helix_plaza", "examiners_bay": "helix_plaza",
	"paper_lantern": "neon_arcade", "seo_cart": "neon_arcade", "shuttle_stop": "neon_arcade",
	"feed_booth": "neon_arcade", "arcade_court": "neon_arcade",
	"cutter_shop": "the_stacks", "container_yard": "the_stacks", "stacks_shelter": "the_stacks",
	"tower_outflow": "canal_edge", "mission": "canal_edge", "ferry_stage": "canal_edge",
	"west_bridge": "canal_edge", "east_bridge": "canal_edge",
}

## Standing facts a clue may reveal (bible section 2 and the beat table).
const STANDING := [
	"call_logged", "kit_signed", "accident_line", "courier_meeting", "aperture_open",
	"argument_0138", "camera_wiped", "ledger", "figures_falsified", "patent_voss_only",
	"board_forced_run", "story_printed", "does_not_fit", "outflow_route",
	"accusation_made", "routing_code",
]

## Methods: the trace found early at the van (it is murder), a second trace
## found in the city, the decisive trace in Sublevel Seven, and who has the means.
const METHODS := {
	"purge_lock": {
		"early": "frost_burn", "decisive": "console_override", "decisive_kind": "digital",
		"mid": {"detail": "chill", "kind": "environmental", "zone": "precinct_row", "beat": 8},
		"access": {"lin": "lattice_key", "kade": "security_master", "rhee": "board_token", "castellan": "cloned_key"},
	},
	"emitter_surge": {
		"early": "scorch_cuff", "decisive": "tuning_file", "decisive_kind": "digital",
		"mid": {"detail": "device_casing", "kind": "forensic", "zone": "the_stacks", "beat": 9},
		"access": {"lin": "lattice_knowledge", "okafor": "planted_device"},
	},
	"suit_feed": {
		"early": "collar_residue", "decisive": "locker_log", "decisive_kind": "digital",
		"mid": {"detail": "canister_stamp", "kind": "forensic", "zone": "the_stacks", "beat": 9},
		"access": {"kade": "lockers", "rhee": "locker_override", "okafor": "canister", "castellan": "chemistry"},
	},
}

## Per suspect: what they claim, where the record puts them, the gap in that
## record when they are guilty, the clue that clears them when they are not,
## the clue that shows the gap when they are, what they did if they are the
## accomplice, and where Clay first hears the lie.
const PEOPLE := {
	"kade": {
		"claim": "gate_until_0235", "true": "sublevel_0205", "gap": "off_gate_0144",
		"lie": {"beat": 4, "place": "plaza_gate"},
		"clear": {"why": "gate_camera", "kind": "witness", "source": "talk:marsh", "place": "shuttle_stop",
			"fallback": "feed_booth", "needs_tod": true},
		"gap_clue": {"kind": "digital", "source": "record", "place": "feed_booth", "fallback": ""},
		"accomplice_act": "reset_lock_log",
		"motive": "buried_test_data",  # the motive their secret gives them while they are a theory
	},
	"lin": {
		"claim": "shuttle_0140", "true": "shuttle_0210", "gap": "shuttle_0210",
		"lie": {"beat": 4, "place": "helix_tower"},
		"clear": {"why": "terminal_session", "kind": "witness", "source": "talk:ansah", "place": "shuttle_stop",
			"fallback": "feed_booth", "needs_tod": false},
		"gap_clue": {"kind": "witness", "source": "talk:seo", "place": "seo_cart", "fallback": "shuttle_stop"},
		"accomplice_act": "retuned_console",
		"motive": "stolen_patent",  # the motive their secret gives them while they are a theory
	},
	"okafor": {
		"claim": "lantern_all_night", "true": "shuttle_dock_0115", "gap": "lantern_gap_0140",
		"lie": {"beat": 7, "place": ""},  # his booth, inside the Paper Lantern
		"clear": {"why": "lantern_camera", "kind": "digital", "source": "talk:pim", "place": "paper_lantern",
			"fallback": "paper_lantern", "needs_tod": false},
		"gap_clue": {"kind": "digital", "source": "record", "place": "paper_lantern", "fallback": ""},
		"accomplice_act": "moved_the_case",
		"motive": "blackmail_ledger",  # the motive their secret gives them while they are a theory
	},
	"rhee": {
		"claim": "learned_at_six", "true": "call_0208", "gap": "tower_garage_0140",
		"lie": {"beat": 4, "place": "plaza_gate"},
		"clear": {"why": "landline", "kind": "digital", "source": "record", "place": "precinct",
			"fallback": "", "needs_tod": false},
		"gap_clue": {"kind": "witness", "source": "talk:marchetti", "place": "arcade_court", "fallback": "feed_booth"},
		"accomplice_act": "stalled_the_call",
		"motive": "board_coup",  # the motive their secret gives them while they are a theory
	},
	"castellan": {
		"claim": "tod_0220_0240", "true": "van_logged_out_0130", "gap": "intake_unsigned",
		"lie": {"beat": 3, "place": "car_pool"},  # by phone, on the walk to the car pool
		"clear": {"why": "morgue_intake", "kind": "witness", "source": "talk:auberon", "place": "morgue",
			"fallback": "morgue", "needs_tod": false},
		"gap_clue": {"kind": "forensic", "source": "record", "place": "morgue", "fallback": ""},
		"accomplice_act": "held_the_report",
		"motive": "blackmail_ledger",  # the motive their secret gives them while they are a theory
	},
}

## Who the early evidence can point at, and with what. The sighting forms the
## theory at beat 6, the herring makes it at beat 8, the interview at beat 8
## catches their lie with it, and the Midpoint clears them.
const FIRST_THEORIES := {
	"okafor": {
		"sighting": "seen:okafor:shuttle_stop:around_0200", "witness": "seo", "sighting_place": "seo_cart",
		"sighting_fallback": "shuttle_stop",
		"herring": "courier_case", "kind": "forensic", "source": "site", "zone": "neon_arcade", "place": "",
		"fallback": "", "interview_zone": "paper_lantern", "interview_place": "",
	},
	"lin": {
		"sighting": "seen:lin:shuttle_stop:after_0200", "witness": "seo", "sighting_place": "seo_cart",
		"sighting_fallback": "shuttle_stop",
		"herring": "late_shuttle", "kind": "digital", "source": "talk:finch", "zone": "helix_plaza", "place": "shuttle_dock",
		"fallback": "shuttle_dock", "interview_zone": "helix_plaza", "interview_place": "helix_tower",
	},
	"rhee": {
		"sighting": "seen:rhee:plaza_gate:before_0300", "witness": "marchetti", "sighting_place": "arcade_court",
		"sighting_fallback": "feed_booth",
		"herring": "call_0208", "kind": "witness", "source": "talk:marsh", "zone": "helix_plaza", "place": "plaza_gate",
		"fallback": "plaza_gate", "interview_zone": "helix_plaza", "interview_place": "plaza_gate",
	},
}

## Keystone lies (bible section 5): who holds it, which culprits it can shield,
## which innocents it can point at instead (with the clue that does the
## pointing, found at the Midpoint), which methods it needs ([] = any), and the
## record that breaks it at Break into Three.
const KEYSTONES := {
	"tod_shift": {
		"holder": "castellan", "culprits": ["lin", "okafor", "rhee"], "methods": [],
		"second": {
			"kade": {"herring": "badge_0205", "kind": "digital", "source": "talk:ansah", "place": "shuttle_dock", "fallback": "sealed_lift"},
		},
		"doc": {"detail": "probe_note", "kind": "forensic", "source": "talk:auberon", "place": "morgue", "fallback": "morgue"},
		"interview_zone": "precinct_row", "interview_place": "morgue",
	},
	"wiped_footage": {
		"holder": "kade", "culprits": ["lin", "okafor", "rhee", "castellan"], "methods": [],
		"second": {
			"lin": {"herring": "lattice_key_log", "kind": "digital", "source": "record", "place": "sealed_lift", "fallback": ""},
			"rhee": {"herring": "board_token_reader", "kind": "forensic", "source": "record", "place": "sealed_lift", "fallback": ""},
		},
		"doc": {"detail": "wipe_timestamp", "kind": "digital", "source": "record", "place": "feed_booth", "fallback": ""},
		"interview_zone": "precinct_row", "interview_place": "precinct",
	},
	"borrowed_token": {
		"holder": "rhee", "culprits": ["kade", "lin", "okafor", "castellan"], "methods": ["purge_lock", "suit_feed"],
		"second": {
			"okafor": {"herring": "token_fenced", "kind": "witness", "source": "talk:ruk", "place": "cutter_shop", "fallback": "cutter_shop"},
			"kade": {"herring": "token_custody", "kind": "digital", "source": "record", "place": "plaza_gate", "fallback": ""},
		},
		"doc": {"detail": "token_calendar", "kind": "digital", "source": "talk:marchetti", "place": "arcade_court", "fallback": "feed_booth"},
		"interview_zone": "precinct_row", "interview_place": "precinct",
	},
	"bought_witness": {
		"holder": "okafor", "culprits": ["kade", "lin", "rhee", "castellan"], "methods": [],
		"second": {
			"rhee": {"herring": "car_on_quay", "kind": "witness", "source": "talk:dragan", "place": "paper_lantern", "fallback": "feed_booth"},
			"castellan": {"herring": "van_on_shuttle_lane", "kind": "digital", "source": "record", "place": "feed_booth", "fallback": ""},
		},
		"doc": {"detail": "courier_payment", "kind": "witness", "source": "talk:moreau", "place": "cutter_shop", "fallback": "stacks_shelter"},
		"interview_zone": "paper_lantern", "interview_place": "",
	},
}


static func zone_of_place(place: String) -> String:
	return String(PLACES.get(place, ""))


## "talk:seo" -> "seo"; "" for site, record and board.
static func source_person(source: String) -> String:
	var parts := source.split(":")
	return parts[1] if parts.size() > 1 else ""


static func source_kind(source: String) -> String:
	return source.split(":")[0]


## Every keystone that can shield this culprit with at least one valid pair of
## theories, in table order. A keystone holder is never the culprit.
static func keystones_for(culprit: String, methods: Array) -> Array:
	var out: Array = []
	for id in KEYSTONES:
		var k: Dictionary = KEYSTONES[id]
		if k["holder"] == culprit or not k["culprits"].has(culprit):
			continue
		if methods_for(id, methods).is_empty():
			continue
		if theory_pairs(culprit, id).is_empty():
			continue
		out.append(id)
	return out


## The culprit's methods this keystone allows, in the culprit's order.
static func methods_for(keystone: String, methods: Array) -> Array:
	var allowed: Array = KEYSTONES[keystone]["methods"]
	var out: Array = []
	for m in methods:
		if allowed.is_empty() or allowed.has(m):
			out.append(m)
	return out


## Every valid [first, second] theory pair: both innocent, different, the first
## is not the keystone holder (bible), the second is one this keystone points at
## and is not its holder.
static func theory_pairs(culprit: String, keystone: String) -> Array:
	var k: Dictionary = KEYSTONES[keystone]
	var out: Array = []
	for second in k["second"]:
		if second == culprit or second == k["holder"]:
			continue
		for first in FIRST_THEORIES:
			if first == culprit or first == second or first == k["holder"]:
				continue
			out.append([first, second])
	return out

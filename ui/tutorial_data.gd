class_name TutorialData
extends RefCounted
## M4-2: the lessons, as data. A lesson is one line in the HUD's lesson strip,
## shown when its `when` holds over the snapshot (TutorialProbe plus main's
## screen and card), after its `after` lessons, until its `done` event happens
## or `timeout` seconds on screen pass; then never again (Tutorial).
## Pure data: no node, no autoload. Slots in `text` are {<Hud.DEFAULT_LABELS id>}
## and {hold_sprint}; Tutorial.render fills them.

const WHEN_KEYS := ["has_case", "aggro", "weapon", "hurt", "pickup_near", "hack_ok", "inside", "point", "present_near", "prompt",
	"beat_min", "clues_min", "level_min"]
const DONE_EVENTS := ["move", "interact", "sprint", "zoom", "board_open", "pulse", "dash", "swap", "hack", "pickup", "examine",
	"link", "theory", "present", "sheet", "settings"]

## In teaching order: the first unseen lesson that can show is the one shown.
const LESSONS := [
	{"id": "move", "text": "{move} to walk. The rain will wait for you.",
		"when": {}, "after": [], "done": "move", "timeout": 20.0},
	{"id": "interact", "text": "{interact} answers what the prompt offers: a door, a phone, a face.",
		"when": {"prompt": true, "aggro": false}, "after": ["move"], "done": "interact", "timeout": 30.0},
	{"id": "sprint", "text": "{hold_sprint} to run. The cyan bar pays for it, and for the dash.",
		"when": {"inside": false, "aggro": false}, "after": ["move"], "done": "sprint", "timeout": 25.0},
	{"id": "zoom", "text": "{zoom} moves the camera in and out.",
		"when": {"inside": false, "aggro": false}, "after": ["sprint"], "done": "zoom", "timeout": 15.0},
	{"id": "clue", "text": "Logged. What you find goes on the board. {board} opens it.",
		"when": {"has_case": true, "clues_min": 1, "aggro": false}, "after": [], "done": "board_open", "timeout": 30.0},
	{"id": "pulse", "text": "An Echo. {attack} fires the pulse gun. Keep some street between you.",
		"when": {"aggro": true, "weapon": "pulse"}, "after": [], "done": "pulse", "timeout": 20.0},
	{"id": "dash", "text": "{dash} dashes. Nothing lands on you mid-dash.",
		"when": {"aggro": true}, "after": ["pulse"], "done": "dash", "timeout": 20.0},
	{"id": "katana", "text": "{swap_weapon} draws the katana. A cut stops an Echo mid-swing.",
		"when": {"aggro": true}, "after": ["dash"], "done": "swap", "timeout": 25.0},
	{"id": "hack", "text": "{hack} jams the nearest Echo. It stands still. Use that.",
		"when": {"aggro": true, "hack_ok": true}, "after": ["katana"], "done": "hack", "timeout": 25.0},
	{"id": "heal", "text": "Hurt? The glowing cells on the ground mend you. Walk over one.",
		"when": {"hurt": true, "pickup_near": true}, "after": [], "done": "pickup", "timeout": 20.0},
	{"id": "examine", "text": "Something was left untidy here. {interact} takes a closer look.",
		"when": {"point": "examine"}, "after": [], "done": "examine", "timeout": 30.0},
	{"id": "board", "text": "{board}, open a clue, link it to one that belongs with it.",
		"when": {"beat_min": 5, "clues_min": 2, "aggro": false}, "after": ["clue"], "done": "link", "timeout": 40.0},
	{"id": "theory", "text": "The board's Theory page: name a suspect, then run the check.",
		"when": {"beat_min": 5, "clues_min": 2, "aggro": false}, "after": ["board"], "done": "theory", "timeout": 40.0},
	{"id": "present", "text": "Their story has a hole. Talk again and present what breaks it.",
		"when": {"present_near": true}, "after": [], "done": "present", "timeout": 40.0},
	{"id": "sheet", "text": "That pick is permanent. {pause} has it on the Character sheet.",
		"when": {"level_min": 2, "aggro": false}, "after": [], "done": "sheet", "timeout": 20.0},
	{"id": "pause", "text": "Too rough or too soft? {pause}, Settings: difficulty, health, text.",
		"when": {"aggro": false}, "after": ["dash"], "done": "settings", "timeout": 20.0},
]


## Lesson ids in LESSONS order.
static func ids() -> Array:
	var out: Array = []
	for row in LESSONS:
		out.append(row["id"])
	return out


## The row for an id; {} for an unknown id.
static func lesson(id: String) -> Dictionary:
	for row in LESSONS:
		if row["id"] == id:
			return row
	return {}


## A stored seen list made safe: strings only, known ids only, no repeats, in
## LESSONS order. Anything that is not an Array gives null (SettingsStore ignores it).
static func clean_seen(value):
	if not (value is Array):
		return null
	var out: Array = []
	for id in ids():
		for v in value:
			if v is String and v == id:
				out.append(id)
				break
	return out

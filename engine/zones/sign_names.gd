class_name SignNames
extends RefCounted
## Names on shop boards (M1-3, M1-4). Copied from docs/story/BIBLE.md, section 7
## "Signs", upper-cased for the boards; a static check keeps the two in step.
## Presentation only: a hash of the seed picks which lot carries which name.

const NAMES := {
	"precinct_row": [
		"BAIL BONDS OPEN LATE", "ROW DINER", "GANTRY HARDWARE", "LEGAL AID", "UNION HALL 41",
		"LOST PROPERTY", "NIGHT COURT ANNEX", "DRY CLEANER", "BRICK & BARREL", "ROW PHARMACY",
		"SECOND SHIFT COFFEE", "KEYS CUT",
	],
	"neon_arcade": [
		"SEO NOODLE", "OHM & SONS REPAIR", "LUCKY VOLT", "BLUE HOUR PAWN", "TIN ORCHID",
		"HALCYON BATHS", "KESTREL LOANS", "NIGHT SHIFT PHARMACY", "GOLDEN RELAY", "STATIC RECORDS",
		"MOTH & FLAME", "BAY SIGNAL NEWS", "WREN TAILOR", "COBALT KARAOKE", "THIRD RAIL BAR",
		"GHOST PEPPER", "UNDERSTORY BOOKS", "VESPER CAB CO", "GLASS KOI", "AFTERIMAGE PHOTO",
		"TWO MOONS TEA", "PARALLAX ARCADE", "LOW TIDE TATTOO", "OPEN ALL NIGHT",
	],
}

## Landmark building kind -> its fixed board (bible: "Fixed boards").
const FIXED := {
	"precinct": "ROW PRECINCT", "morgue": "CITY MORGUE", "paper_lantern": "PAPER LANTERN",
	"feed_booth": "NINE FEEDS", "booth": "CAR POOL", "stop_shelter": "SHUTTLE",
}


## The name for the sign on the lot at (x, y): picked by hash of seed, zone and lot, so a seed
## reshuffles the names and a lot keeps its name for the whole save. "" for a zone with no list.
static func pick(zone_id: String, seed: String, x: int, y: int) -> String:
	var names: Array = NAMES.get(zone_id, [])
	if names.is_empty():
		return ""
	return String(names[absi(hash("%s::sign::%s::%d:%d" % [seed, zone_id, x, y])) % names.size()])

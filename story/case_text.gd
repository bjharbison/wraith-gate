class_name CaseText
extends RefCounted
## Title and body for a clue (M2-5; spec docs/specs/M2-5.md 3.2), and since
## M2-3 the other authored text of a case: beat cards and objectives,
## epilogues, hint lines and the notebook page per beat (and since M4-14 the
## finale table, finale.json). Clue lookup:
## the Canon table (M2-3) for the Canon Case, then the variants table (M3-1),
## then the authored fallback lines below. One of the pure case files: no
## autoload, no Region, no vectors. The variants table is keyed by a fact the
## clue reveals, and by nothing else (M3-1; docs/STORY.md section 10, rules 9
## to 14): the text agrees with the case because it is chosen by what the clue
## itself tells the player. The text never decides anything. Only {name} and
## {place} are substituted, and only the fallback lines use them (bible
## section 9, rule 1). A fallback line is picked by hash() of the clue id:
## presentation, never an RNG.

const CANON_PATH := "res://story/text/canon_clues.json"  # {clue id: {title, body}}; M2-3 writes it
const CLUES_PATH := "res://story/text/clues.json"        # {clue id: {"<fact>": {title, body}, "default": {...}}}; M3-1
const BEATS_PATH := "res://story/text/beats.json"          # {beat id: {card, objective}}; every case (M2-3)
const EPILOGUES_PATH := "res://story/text/epilogues.json"  # {outcome: {title, body}, "canon": {outcome[:accused]: {...}}, "new": {outcome:accused: {...}}}
const HINTS_PATH := "res://story/text/hints.json"          # {key: line}; Story-mode hints (M2-11 shows them)
const QUESTS_PATH := "res://story/text/quests.json"        # {"version": 1, "quests": [...]}; M3-3 writes it, M3-5 reads it (Quests)
const PROMISES_PATH := "res://story/text/promises.json"    # {key: word or line}; M3-14 (Quests.PROMISE_KEYS)
const CITY_PATH := "res://story/text/city.json"            # {"version": 1, "lines": {zone id: {"afraid", "hopeful", "fallen"}}}; M3-15
const SYSTEM_PATH := "res://story/text/system.json"        # {key: line}; M4-15 (checkpoints, the downed screen)
const FINALE_PATH := "res://story/text/finale.json"        # {"aperture": {tag, title, body}, key: line}; M4-14
const MAP_PATH := "res://story/text/map.json"              # {key: word}; M4-10 (CityMap.WORD_KEYS)
const CASEFILE_PATH := "res://story/text/casefile.json"    # {key: label, line or format}; M4-11 (CaseFile.KEYS)
const VENDORS_PATH := "res://story/text/vendors.json"      # {vendor id: {key: line}}; M4-12
const VENDOR_KEYS := ["item", "offer", "shut", "bought", "credits", "full"]
const CREDITS_PATH := "res://story/text/credits.json"      # {"version": 1, "pages": [{"title", "lines"}]}; M4-16
const JOURNAL_PATH := "res://story/text/journal.json"      # {"canon": {beat id: {title, body}}, "new": {beat id: {"<fact>" | "default": {title, body}}}}
const KIND_LABEL := {"forensic": "Forensic", "digital": "Digital", "witness": "Witness",
	"environmental": "Environmental", "dimensional": "Dimensional"}

## Every CaseData.PLACES key as the text calls it (bible section 7). A test
## keeps the two in step.
const PLACE_NAMES := {
	"office_window": "the office window", "clay_desk": "Clay's desk", "varga_desk": "Varga's desk",
	"greaves_desk": "Greaves's desk", "evidence_room": "the evidence room", "captain_office": "the Captain's office",
	"precinct": "the precinct", "car_pool": "the car pool", "morgue": "the city morgue",
	"row_corner": "the Row at Gantry Street",
	"helix_tower": "Helix Tower", "sealed_lift": "the sealed lift", "plaza_gate": "the plaza gate",
	"shuttle_dock": "the shuttle dock", "examiners_bay": "the examiner's bay",
	"paper_lantern": "the Paper Lantern", "seo_cart": "Mama Seo's cart", "shuttle_stop": "the shuttle stop",
	"feed_booth": "Nine's feed booth", "arcade_court": "Arcade Court",
	"cutter_shop": "Ruk's cutter shop", "container_yard": "the container yard", "stacks_shelter": "the Stacks shelter",
	"tower_outflow": "the tower outflow", "mission": "Sister Amparo's mission", "ferry_stage": "Tam's ferry stage",
	"west_bridge": "the west bridge", "east_bridge": "the east bridge",
}

## Zones and interiors, for a clue with no landmark (a seeded site, or an
## interior with no layout yet).
const ZONE_NAMES := {
	"precinct_row": "Precinct Row", "helix_plaza": "Helix Plaza", "neon_arcade": "Neon Arcade",
	"the_stacks": "the Stacks", "canal_edge": "Canal Edge",
	"clay_office": "the precinct", "paper_lantern": "the Paper Lantern", "sublevel_seven": "Sublevel Seven",
}

const FALLBACK := {
	"talk": {
		"witness": [
			{"title": "{name}, on the record", "body": "{name} talks. Not much of it is for you, but one part of it you write down."},
			{"title": "What {name} said", "body": "It takes a while to get there. {name} gets there. You keep the part that has a time in it."},
		],
		"digital": [{"title": "From {name}'s screen", "body": "{name} turns the screen so you can read it, then turns it back before you can read the rest."}],
		"forensic": [{"title": "What {name} handed over", "body": "{name} slides it across without looking at it. People do that with things they have looked at too long."}],
		"dimensional": [{"title": "What {name} saw", "body": "{name} describes it twice and it is not the same twice. The parts that match go in the notebook."}],
		"any": [{"title": "A word with {name}", "body": "{name} gives you one thing worth the walk. You take it."}],
	},
	"interview": {
		"any": [
			{"title": "{name} changes the story", "body": "You put it on the table. {name} looks at it for a long time, and then the story is a different story."},
			{"title": "{name}, second version", "body": "Nobody enjoys being shown their own lie. {name} takes it better than most, and tells you what it was covering."},
		],
	},
	"site": {
		"forensic": [{"title": "Bagged and tagged", "body": "Small, wet, and not where it belongs. It goes in a bag with the time and {place} written on it."}],
		"environmental": [{"title": "A mark that should not be here", "body": "The rain has had a go at it and lost. You photograph it against the notebook for scale."}],
		"dimensional": [{"title": "Residue", "body": "The air over it is colder than the air beside it, and the reader will not hold a number. You log it anyway."}],
		"any": [{"title": "Something left behind", "body": "Somebody left in a hurry, or wanted it to look that way. Either one is worth a line."}],
	},
	"record": {
		"digital": [
			{"title": "On the log", "body": "The log at {place} has a line for it. Logs do not remember faces, only times, and the time is the part you needed."},
			{"title": "A record at {place}", "body": "Somebody kept a record. Somebody always does. This one says what you hoped nobody had written down."},
		],
		"forensic": [{"title": "Held at {place}", "body": "It has been sitting at {place} the whole time, labelled and waiting for someone to ask the right question."}],
		"environmental": [{"title": "The scene, such as it is", "body": "Helix tidied. They missed this, at {place}, because you have to know what clean is supposed to look like."}],
		"witness": [{"title": "A statement on file", "body": "Signed, dated, filed at {place}. Whoever gave it is not here to change it."}],
		"dimensional": [{"title": "A reading at {place}", "body": "The instruments at {place} recorded something they have no column for. Somebody wrote it in the margin."}],
		"any": [{"title": "On file at {place}", "body": "It was at {place} all along. Most things are somewhere all along."}],
	},
	"board": {
		"any": [{"title": "It does not fit", "body": "Everything on the board agrees with everything else, except one thing. You look at the one thing."}],
	},
}

static var _tables := {}  # path -> parsed table


## {"title": String, "body": String}. Never empty. canon_path and clues_path
## are for tests (temporary tables under user://).
static func clue(case: Dictionary, c: Dictionary, cast: Dictionary = {},
		canon_path: String = CANON_PATH, clues_path: String = CLUES_PATH) -> Dictionary:
	var id := String(c.get("id", ""))
	var entry := {}
	if String(case.get("mode", "")) == "canon":
		entry = _entry(load_table(canon_path).get(id, null))
	if entry.is_empty():
		var variants = load_table(clues_path).get(id, null)
		if variants is Dictionary:
			var keys: Array = c.get("reveals", [])
			for k in variants.keys():
				if keys.has(k):
					entry = _entry(variants[k])
					if not entry.is_empty():
						break
			if entry.is_empty():
				entry = _entry(variants.get("default", null))
	if entry.is_empty():
		entry = fallback(c)
	return _fill(entry, c, cast)


## The beat card for a beat id ("midpoint"): its title, its one line and the
## objective. The same for every case: these lines name no one a New Case could
## recast. The title is what the player reads as the chapter's name; the sheet's
## own names (Catalyst, Midpoint) are screenwriting terms and are never shown.
## An unknown id gives the sheet-less fallback: empty strings.
static func beat(beat_id: String, path: String = BEATS_PATH) -> Dictionary:
	var row = load_table(path).get(beat_id, null)
	if row is Dictionary:
		return {"title": String(row.get("title", "")), "card": String(row.get("card", "")),
			"objective": String(row.get("objective", ""))}
	return {"title": "", "card": "", "objective": ""}


## The epilogue for an outcome ("proven", "unproven", "wrong"). The Canon Case
## has its own, and for a wrong name one per person named ("wrong:kade"). A New
## Case has one per outcome and person named ("proven:rhee", "wrong:lin"; M3-1b):
## the accused is the player's own choice and the outcome is what the accusation
## screen was told, so the page can say the name the player said. Nothing here
## reads the truth, which is why a New Case "wrong" page never says who did it.
## A case with no page for that name gets the three general ones.
## {"title": "", "body": ""} for an unknown key.
static func epilogue(key: String, case: Dictionary = {}, accused: String = "", path: String = EPILOGUES_PATH) -> Dictionary:
	var table := load_table(path)
	var entry := {}
	var mode := String(case.get("mode", ""))
	if mode == "canon" and table.get("canon") is Dictionary:
		if accused != "":
			entry = _entry(table["canon"].get("%s:%s" % [key, accused], null))
		if entry.is_empty():
			entry = _entry(table["canon"].get(key, null))
	elif mode == "new" and accused != "" and table.get("new") is Dictionary:
		entry = _entry(table["new"].get("%s:%s" % [key, accused], null))
	if entry.is_empty():
		entry = _entry(table.get(key, null))
	return entry if not entry.is_empty() else {"title": "", "body": ""}


## A Story-mode hint line ("" for an unknown key). Whole and fixed: nothing is
## ever substituted into a hint.
static func hint(key: String, path: String = HINTS_PATH) -> String:
	var line = load_table(path).get(key, "")
	return line if line is String else ""


## A word or line of the promises table (M3-14); "" for an unknown key. Whole and fixed.
static func promise_word(key: String, path: String = PROMISES_PATH) -> String:
	var line = load_table(path).get(key, "")
	return line if line is String else ""


## A seller's line (M4-12; "" for an unknown vendor or key). "{price}" and
## "{credits}" are replaced with str(int(slots[...])) when slots has the key;
## nothing else is ever put into the line.
static func vendor_line(vendor_id: String, key: String, slots: Dictionary = {}, path: String = VENDORS_PATH) -> String:
	var row = load_table(path).get(vendor_id, null)
	if not (row is Dictionary) or not VENDOR_KEYS.has(key):
		return ""
	var line = row.get(key, "")
	if not (line is String):
		return ""
	var out: String = line
	for slot in ["price", "credits"]:
		if slots.has(slot):
			out = out.replace("{%s}" % slot, str(int(slots[slot])))
	return out


## A page of the finale table (M4-14): {"tag", "title", "body"}, all Strings;
## three "" for an unknown key or a key that is not a page. Whole and fixed.
static func finale(key: String, path: String = FINALE_PATH) -> Dictionary:
	var row = load_table(path).get(key, null)
	if row is Dictionary:
		return {"tag": String(row.get("tag", "")), "title": String(row.get("title", "")),
			"body": String(row.get("body", ""))}
	return {"tag": "", "title": "", "body": ""}


## A line of the finale table ("objective_open", "sealed_toast", "lock_toast";
## M4-14); "" for an unknown key or a key that is a page. Whole and fixed.
static func finale_line(key: String, path: String = FINALE_PATH) -> String:
	var line = load_table(path).get(key, "")
	return line if line is String else ""


## A word of the map table (M4-10; CityMap.WORD_KEYS); "" for an unknown key. Whole and fixed.
static func map_word(key: String, path: String = MAP_PATH) -> String:
	var line = load_table(path).get(key, "")
	return line if line is String else ""


## A label, line or format of the case file table (M4-11); "" for an unknown key. Whole and fixed.
static func casefile_line(key: String, path: String = CASEFILE_PATH) -> String:
	var line = load_table(path).get(key, "")
	return line if line is String else ""


## A line of the system table (M4-15); "" for an unknown key. Whole and fixed.
static func system(key: String, path: String = SYSTEM_PATH) -> String:
	var line = load_table(path).get(key, "")
	return line if line is String else ""


## The line under a zone's name for a look (M3-15). "" for the steady look, an unknown
## zone or look, and a room. Whole and fixed: nothing is substituted into it.
static func city_line(zone: String, look: String, path: String = CITY_PATH) -> String:
	var lines = load_table(path).get("lines", {})
	if not (lines is Dictionary) or not lines.has(zone) or not (lines[zone] is Dictionary):
		return ""
	var line = lines[zone].get(look, "")
	return line if line is String else ""


## Clay's notebook page for a beat: what the night looks like once that beat is
## reached. The Canon Case has an authored page for each of the fifteen. A New
## Case reads the "new" block (M3-1b): per beat, pages keyed by a fact, and the
## page shown is the first whose key a required clue of an earlier beat reveals
## (prefix rule), else the beat's "default" page. So a page is chosen by what
## the walk to that beat must already have found (which first sighting, which
## early trace) and never by the truth block. A beat with no page gets the beat
## card's title and line. Never empty for a beat of the sheet.
static func journal(case: Dictionary, beat_id: String, path: String = JOURNAL_PATH, beats_path: String = BEATS_PATH) -> Dictionary:
	var mode := String(case.get("mode", ""))
	if mode == "canon":
		var pages = load_table(path).get("canon", null)
		if pages is Dictionary:
			var entry := _entry(pages.get(beat_id, null))
			if not entry.is_empty():
				return entry
	elif mode == "new":
		var block = load_table(path).get("new", null)
		var variants = block.get(beat_id, null) if block is Dictionary else null
		if variants is Dictionary:
			var known := facts_before(case, beat_id)
			for key in variants.keys():
				if String(key) != "default" and _reveals(known, String(key)):
					var entry := _entry(variants[key])
					if not entry.is_empty():
						return entry
			var plain := _entry(variants.get("default", null))
			if not plain.is_empty():
				return plain
	var card := beat(beat_id, beats_path)
	return {"title": card["title"], "body": card["card"]}


## Every fact a required clue of an earlier beat reveals: what Clay must know
## when the beat with this id starts, whatever optional clues were skipped.
## [] for a beat the case does not have.
static func facts_before(case: Dictionary, beat_id: String) -> Array:
	var n := 0
	for b in case.get("beats", []):
		if b is Dictionary and String(b.get("id", "")) == beat_id:
			n = int(b.get("n", 0))
	var out: Array = []
	for c in case.get("clues", []):
		if c is Dictionary and bool(c.get("required", false)) and int(c.get("beat", 0)) < n:
			for f in c.get("reveals", []):
				out.append(String(f))
	return out


## True when one of the facts is the key or sits below it ("seen:lin" is met by
## "seen:lin:shuttle_stop:after_0200"). A key that names the truth never matches.
static func _reveals(facts: Array, key: String) -> bool:
	if key == "truth" or key.begins_with("truth:"):
		return false
	for f in facts:
		if f == key or String(f).begins_with(key + ":"):
			return true
	return false


## The authored fallback line for a clue: FALLBACK[source][kind], else
## FALLBACK[source]["any"], picked by hash() of the id.
static func fallback(c: Dictionary) -> Dictionary:
	var source := CaseData.source_kind(String(c.get("source", "")))
	var group: Dictionary = FALLBACK.get(source, FALLBACK["site"])
	var lines: Array = group.get(String(c.get("kind", "")), group["any"])
	return lines[posmod(hash(String(c.get("id", ""))), lines.size())]


## "Mama Jun Seo"; the id capitalised if unknown.
static func person_name(cast: Dictionary, id: String) -> String:
	for group in ["core", "side"]:
		for p in cast.get(group, []):
			if p is Dictionary and String(p.get("id", "")) == id:
				return String(p.get("name", id.capitalize()))
	for single in ["player", "victim"]:
		var p = cast.get(single, null)
		if p is Dictionary and String(p.get("id", "")) == id:
			return String(p.get("name", id.capitalize()))
	return id.capitalize()


## CaseData.PLACES key -> "Clay's desk"; for place "" the zone or interior's name.
static func place_name(place: String, zone: String) -> String:
	if place != "" and PLACE_NAMES.has(place):
		return PLACE_NAMES[place]
	return String(ZONE_NAMES.get(zone, zone.capitalize()))


## {} if missing or not a dictionary; cached per path.
static func load_table(path: String) -> Dictionary:
	if _tables.has(path):
		return _tables[path]
	var out := {}
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			out = parsed
	_tables[path] = out
	return out


## The quest slate (M3-5): {} when missing or not an object. Quests.check judges it.
static func quests(path: String = QUESTS_PATH) -> Dictionary:
	return load_table(path)


## The credits pages (M4-16): [{"title": String, "lines": Array of String}]. []
## when the file is missing, is not an object or has no "pages" array. An entry
## that is not a dictionary with a String title and an Array of lines is left
## out; every line comes back a String. Fixed text: nothing is substituted.
static func credits(path: String = CREDITS_PATH) -> Array:
	var out: Array = []
	var pages = load_table(path).get("pages")
	if not (pages is Array):
		return out
	for p in pages:
		if not (p is Dictionary) or not (p.get("title") is String) or not (p.get("lines") is Array):
			continue
		var lines: Array = []
		for l in p["lines"]:
			# JSON numbers are floats: str() of a whole one would read "7.0".
			lines.append(str(int(l)) if l is float and l == floorf(l) else str(l))
		out.append({"title": p["title"], "lines": lines})
	return out


## Tests write temporary tables; this drops the cache.
static func clear_cache() -> void:
	_tables.clear()


static func _entry(v) -> Dictionary:
	if v is Dictionary and String(v.get("title", "")) != "" and String(v.get("body", "")) != "":
		return {"title": String(v["title"]), "body": String(v["body"])}
	return {}


static func _fill(entry: Dictionary, c: Dictionary, cast: Dictionary) -> Dictionary:
	var person := CaseData.source_person(String(c.get("source", "")))
	var who := person_name(cast, person) if person != "" else "Someone"
	var where := place_name(String(c.get("place", "")), String(c.get("zone", "")))
	var out := {}
	for k in ["title", "body"]:
		out[k] = String(entry[k]).replace("{name}", who).replace("{place}", where)
	return out

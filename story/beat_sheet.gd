class_name BeatSheet
extends RefCounted
## The fifteen beats as data (M2-1; bible section 6, design: docs/STORY.md).
## One sheet for every case: a beat names the facts that unlock it, the zones
## and interiors it opens or closes, who Clay first meets in it, what it costs
## him, the quests it starts and what it does to the city. Fact templates carry
## slots in braces; BeatSheet.cast() fills them from a rolled truth. Slots are
## for fact ids only, never for text the player reads.

const COUNT := 15

## The city's clock is the beat (M3-4): each beat has a day-part. Equal to
## cast.json "day_parts"; a static test keeps them equal.
const PARTS := ["late_night", "morning", "afternoon", "evening"]

## Slots a template may use. Filled by slots_for(truth).
const SLOTS := ["culprit", "motive", "method", "early", "decisive", "tod", "first", "second",
	"holder", "keystone", "first_sighting", "first_herring", "second_herring", "gap", "access"]

## city: change applied once when the beat starts. stability is added to every
## zone record, or to the zones listed in "zones"; clamped by LivingCity.
const BEATS := [
	{"n": 1, "part": "late_night", "id": "opening_image", "name": "Opening Image",
		"unlock": [], "opens": ["precinct_row", "clay_office"], "closes": [],
		"meets": ["varga"], "loses": {}, "quests": [], "city": {}},
	{"n": 2, "part": "late_night", "id": "theme_stated", "name": "Theme Stated",
		"unlock": ["standing:call_logged"], "opens": [], "closes": [],
		"meets": ["greaves"], "loses": {}, "quests": [], "city": {}},
	{"n": 3, "part": "late_night", "id": "set_up", "name": "Set-Up",
		"unlock": ["standing:kit_signed"], "opens": [], "closes": [],
		"meets": ["brandt", "castellan"], "loses": {}, "quests": [], "city": {"stability": -2}},
	{"n": 4, "part": "morning", "id": "catalyst", "name": "Catalyst",
		"unlock": ["tod_reported:0220_0240", "standing:accident_line"], "opens": ["helix_plaza"], "closes": [],
		"meets": ["kade", "lin", "rhee"], "loses": {}, "quests": [], "city": {"stability": -2, "zones": ["helix_plaza"]}},
	{"n": 5, "part": "morning", "id": "debate", "name": "Debate",
		"unlock": ["trace:{method}:{early}", "lie:kade", "lie:lin", "lie:rhee"], "opens": [], "closes": [],
		"meets": [], "loses": {}, "quests": [], "city": {}},
	{"n": 6, "part": "afternoon", "id": "break_into_two", "name": "Break into Two",
		"unlock": ["standing:courier_meeting"], "opens": ["neon_arcade", "paper_lantern"], "closes": [],
		"meets": ["seo"], "loses": {}, "quests": [], "city": {"stability": -3, "zones": ["neon_arcade"]}},
	{"n": 7, "part": "evening", "id": "b_story", "name": "B Story",
		"unlock": ["{first_sighting}"], "opens": [], "closes": [],
		"meets": ["okafor", "pim", "dragan"], "loses": {}, "quests": [], "city": {}},
	{"n": 8, "part": "evening", "id": "fun_and_games", "name": "Fun and Games",
		"unlock": ["lie:okafor"], "opens": [], "closes": [],
		"meets": ["finch", "ansah", "moreau", "marsh", "auberon", "marchetti"], "loses": {},
		"quests": [], "city": {"stability": -3}},
	{"n": 9, "part": "late_night", "id": "midpoint", "name": "Midpoint",
		"unlock": ["herring:{first}:{first_herring}", "caught:{first}"], "opens": ["the_stacks"], "closes": [],
		"meets": ["ruk"], "loses": {}, "quests": [],
		"city": {"stability": -12, "zones": ["the_stacks"], "gate": "gate:the_stacks:open"}},
	{"n": 10, "part": "late_night", "id": "bad_guys_close_in", "name": "Bad Guys Close In",
		"unlock": ["clears:{first}", "motive_doc:{motive}:{culprit}", "herring:{second}:{second_herring}"],
		"opens": [], "closes": [],
		"meets": [], "loses": {}, "quests": [], "city": {"stability": -6, "zones": ["neon_arcade"]}},
	{"n": 11, "part": "late_night", "id": "all_is_lost", "name": "All Is Lost",
		"unlock": ["standing:story_printed"], "opens": [], "closes": ["helix_plaza"],
		"meets": [], "loses": {"ally": "varga", "zone": "helix_plaza"}, "quests": [],
		"city": {"stability": -10, "zones": ["precinct_row"]}},
	{"n": 12, "part": "late_night", "id": "dark_night", "name": "Dark Night",
		"unlock": ["secret:varga"], "opens": [], "closes": [],
		"meets": [], "loses": {}, "quests": [], "city": {}},
	{"n": 13, "part": "late_night", "id": "break_into_three", "name": "Break into Three",
		"unlock": ["standing:does_not_fit"], "opens": ["canal_edge"], "closes": [],
		"meets": ["tam", "amparo"], "loses": {}, "quests": [], "city": {"stability": 4}},
	{"n": 14, "part": "late_night", "id": "finale", "name": "Finale",
		"unlock": ["caught:{holder}", "tod_true:{tod}", "alibi_true:{culprit}:{gap}", "clears:{second}"],
		"opens": ["sublevel_seven"], "closes": [],
		"meets": [], "loses": {}, "quests": [], "city": {"gate": "gate:helix_plaza:open"}},
	{"n": 15, "part": "morning", "id": "final_image", "name": "Final Image",
		"unlock": ["standing:accusation_made"], "opens": [], "closes": [],
		"meets": [], "loses": {}, "quests": [], "city": {"gate": "gate:canal_edge:marked"}},
]


static func beat(n: int) -> Dictionary:
	return BEATS[clampi(n, 1, COUNT) - 1]


## Zones and interiors Clay may be in at beat n, in the order they first open.
## A pure function of the beat number, like Region's gates; a test keeps the two
## in step.
static func open_at(n: int) -> Array:
	var out: Array = []
	for b in BEATS:
		if int(b["n"]) > n:
			break
		for z in b["opens"]:
			if not out.has(z):
				out.append(z)
		for z in b["closes"]:
			out.erase(z)
	return out


static func is_open(place_zone: String, n: int) -> bool:
	return open_at(n).has(place_zone)


## The day-part of beat n (clamped like beat()). M3-4.
static func part_at(n: int) -> String:
	return String(beat(n)["part"])


## Zones and interiors that were open and have been closed by a beat <= n and
## not reopened (today: helix_plaza from beat 11). Never a zone that has not
## opened yet. M3-4.
static func closed_at(n: int) -> Array:
	var opened: Array = []
	var out: Array = []
	for b in BEATS:
		if int(b["n"]) > n:
			break
		for z in b["opens"]:
			if not opened.has(z):
				opened.append(z)
			out.erase(z)
		for z in b["closes"]:
			if opened.has(z) and not out.has(z):
				out.append(z)
	return out


## The values a truth gives to the template slots.
static func slots_for(truth: Dictionary) -> Dictionary:
	var culprit := String(truth["culprit"])
	var method := String(truth["method"])
	var first := String(truth["first_theory"])
	var second := String(truth["second_theory"])
	var keystone := String(truth["keystone"])
	var m: Dictionary = CaseData.METHODS[method]
	var k: Dictionary = CaseData.KEYSTONES[keystone]
	return {
		"culprit": culprit, "motive": String(truth["motive"]), "method": method,
		"early": m["early"], "decisive": m["decisive"], "tod": String(truth["tod_true"]),
		"first": first, "second": second, "holder": k["holder"], "keystone": keystone,
		"first_sighting": CaseData.FIRST_THEORIES[first]["sighting"],
		"first_herring": CaseData.FIRST_THEORIES[first]["herring"],
		"second_herring": k["second"][second]["herring"],
		"gap": CaseData.PEOPLE[culprit]["gap"],
		"access": m["access"][culprit],
	}


static func fill(template: String, slots: Dictionary) -> String:
	return template.format(slots)


## The sheet with every unlock template filled for this truth. "clears:x" in an
## unlock (no reason given) matches any clearing fact about x.
static func cast(truth: Dictionary) -> Array:
	var slots := slots_for(truth)
	var out: Array = []
	for b in BEATS:
		var copy: Dictionary = b.duplicate(true)
		copy.erase("part")  # M3-4: the clock is read from the sheet, never from a case (cases stay byte-identical)
		var unlock: Array = []
		for t in b["unlock"]:
			unlock.append(fill(t, slots))
		copy["unlock"] = unlock
		out.append(copy)
	return out

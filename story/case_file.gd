class_name CaseFile
extends RefCounted
## The case file (M4-11; docs/specs/M4-11.md): the page that says what the
## player did once the case is closed. The verdict the accusation recorded and
## the person named, how much evidence and how many lies were found, the
## promises kept and broken and who left, the streets cleared and the zones
## lost, the level, and the code that gives anyone the same case.
## One of the pure case files: no autoload, no Region, no vectors, no RNG. It
## reads plain dictionaries it is handed and never the case's answer: the
## outcome is the one the director stored at the accusation, never worked out
## again, and the page never says who did it.

const SEEN_FLAG := "case_file_seen"
const KEYS := ["title", "verdict", "verdict_proven", "verdict_unproven", "verdict_wrong", "named",
	"evidence", "lies", "count", "promises", "promises_value", "gone", "streets", "streets_value",
	"lost", "level", "level_value", "code", "canon", "share", "share_canon", "keep_walking", "title_screen"]


## The accusation as the director recorded it: {"suspect": String, "outcome":
## String} from story_save["flags"]["accusation"]; {} when there is none, when
## the outcome is not in CaseFlow.OUTCOMES or when the suspect is "".
static func accusation(story_save: Dictionary) -> Dictionary:
	var acc = _flags(story_save).get("accusation", null)
	if not acc is Dictionary:
		return {}
	var suspect = acc.get("suspect", "")
	var outcome = acc.get("outcome", "")
	if not suspect is String or not outcome is String or suspect == "" or not CaseFlow.OUTCOMES.has(outcome):
		return {}
	return {"suspect": suspect, "outcome": outcome}


## Story.is_case_closed() said from a save.
static func is_closed(story_save: Dictionary) -> bool:
	if accusation(story_save).is_empty():
		return false
	var accused = story_save.get("accused", "")
	return accused is String and accused != "" and int(_num(story_save.get("beat", 0))) == BeatSheet.COUNT


## What main shows next when no story screen is open: "" when not closed;
## "epilogue" when flags has no true "epilogue_seen"; "casefile" when it has no
## true SEEN_FLAG; else "". flags: Story.flags. The bot is main's business.
static func closing_screen(flags: Dictionary, closed: bool) -> String:
	if not closed:
		return ""
	if not (flags.get("epilogue_seen", false) is bool and bool(flags["epilogue_seen"])):
		return "epilogue"
	if not (flags.get(SEEN_FLAG, false) is bool and bool(flags[SEEN_FLAG])):
		return "casefile"
	return ""


## {"found", "clues", "caught", "lies"}: the found ids that are clue ids of this
## case (each once), every clue, the found clues whose source begins
## "interview:", and all such clues.
static func counts(case: Dictionary, story_save: Dictionary) -> Dictionary:
	var clues = case.get("clues", [])
	if not clues is Array:
		clues = []
	var lie_ids := {}
	var all_ids := {}
	for c in clues:
		if not c is Dictionary:
			continue
		var id := String(c.get("id", ""))
		all_ids[id] = true
		if String(c.get("source", "")).begins_with("interview:"):
			lie_ids[id] = true
	var seen := {}
	var collected = story_save.get("collected", [])
	if collected is Array:
		for id in collected:
			if id is String and all_ids.has(id):
				seen[id] = true
	var caught := 0
	for id in seen:
		if lie_ids.has(id):
			caught += 1
	return {"found": seen.size(), "clues": clues.size(), "caught": caught, "lies": lie_ids.size()}


## {"kept": int, "broken": int, "gone": [side ids]}. kept / broken: rows of
## flags.quests whose id is on the slate with that state (an active row counts
## as neither). gone: the keys of flags.fates whose value is "gone", in order.
static func promises(story_save: Dictionary, quest_slate: Dictionary) -> Dictionary:
	var flags := _flags(story_save)
	var rows = flags.get("quests", {})
	if not rows is Dictionary:
		rows = {}
	var kept := 0
	var broken := 0
	for id in Quests.ids(quest_slate):
		var row = rows.get(id, null)
		if not row is Dictionary:
			continue
		match String(row.get("state", "")):
			"kept":
				kept += 1
			"broken":
				broken += 1
	var gone: Array = []
	var fates = flags.get("fates", {})
	if fates is Dictionary:
		for id in fates:
			if fates[id] is String and fates[id] == "gone":
				gone.append(String(id))
	return {"kept": kept, "broken": broken, "gone": gone}


## The page: [{"label": String, "value": String}], [] when not is_closed().
## case: Story.case (its "seed", "mode" and each clue's "id" and "source");
## story_save: Story.to_save(); quest_slate: Story.quest_slate; cast: the cast
## file, for names; more: {"defeated", "enemies", "level", "zones_lost" (display
## names), "difficulty" (the label as shown)}, a missing key read as 0, [] or "".
static func rows(case: Dictionary, story_save: Dictionary, quest_slate: Dictionary, cast: Dictionary, more: Dictionary) -> Array:
	if not is_closed(story_save):
		return []
	var acc := accusation(story_save)
	var out: Array = []
	var n := counts(case, story_save)
	out.append(_row(L("verdict"), L("verdict_" + String(acc["outcome"]))))
	out.append(_row(L("named"), CaseText.person_name(cast, String(acc["suspect"]))))
	out.append(_row(L("evidence"), L("count") % [n["found"], n["clues"]]))
	out.append(_row(L("lies"), L("count") % [n["caught"], n["lies"]]))
	var p := promises(story_save, quest_slate)
	if not Quests.ids(quest_slate).is_empty():
		out.append(_row(L("promises"), L("promises_value") % [p["kept"], p["broken"]]))
	if not (p["gone"] as Array).is_empty():
		var names: Array = []
		for id in p["gone"]:
			names.append(CaseText.person_name(cast, String(id)))
		out.append(_row(L("gone"), ", ".join(names)))
	var enemies := int(_num(more.get("enemies", 0)))
	if enemies > 0:
		var defeated := int(_num(more.get("defeated", 0)))
		out.append(_row(L("streets"), L("streets_value") % [clampi(defeated, 0, enemies), enemies]))
	var lost = more.get("zones_lost", [])
	if lost is Array and not lost.is_empty():
		var zones: Array = []
		for z in lost:
			zones.append(String(z))
		out.append(_row(L("lost"), ", ".join(zones)))
	var level := maxi(1, int(_num(more.get("level", 0))))
	var difficulty = more.get("difficulty", "")
	if difficulty is String and difficulty != "":
		out.append(_row(L("level"), L("level_value") % [level, difficulty]))
	else:
		out.append(_row(L("level"), str(level)))
	var canon := String(case.get("mode", "")) == "canon"
	out.append(_row(L("code"), L("canon") if canon else String(case.get("seed", ""))))
	out.append(_row("", L("share_canon") if canon else L("share")))
	return out


static func L(key: String) -> String:
	return CaseText.casefile_line(key)


static func _row(label: String, value: String) -> Dictionary:
	return {"label": label, "value": value}


static func _flags(story_save: Dictionary) -> Dictionary:
	var f = story_save.get("flags", {})
	return f if f is Dictionary else {}


static func _num(v) -> float:
	return float(v) if (v is int or v is float) else 0.0

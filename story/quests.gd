class_name Quests
extends RefCounted
## Quests as data (M3-5; docs/STORY.md section 12). Pure: no autoload, no
## Region, no vectors. A quest is a promise Clay makes to someone in the city:
## one to four steps, a deadline in beats, and two endings (kept, broken), each
## permanent. The slate is story/text/quests.json (M3-3 writes it), read through
## CaseText. Nothing here changes any state: the director (StoryDirector) owns
## the rows and applies outcomes; this file judges.
##
## A row (StoryDirector.quests[id]): {"state": "active" | "kept" | "broken",
## "step": index of the current step (steps.size() once the last is done and
## the keep is due), "targets": enemy ids of a current clear step, "at": the
## current step's id ("" when none; what the `quest:<id>:<step>` condition reads)}.

const VERSION := 1
const MAX_STEPS := 4
const GOAL_KINDS := ["talk", "clear", "fetch", "fact"]
const STATES := ["active", "kept", "broken"]            # a quest never started and not broken has no row
const OPEN_REFUSED := ["guilty", "innocent", "can_find", "at", "mood", "quest"]
const FATES := ["gone"]
const EFFECT_KINDS := ["trust", "fate", "city", "reward", "mark"]
const CITY_KEYS := ["stability", "panic", "hope"]
const REWARD_KINDS := ["xp", "credits"]
const MAX_TITLE := 40
const MAX_ASK := 200
const MAX_STEP_TEXT := 160
const MAX_OUTCOME_TEXT := 200
const MAX_CITY := 20.0
const MAX_REWARD := 200
const LAST_BEAT := 15
## M3-14: promises on screen. The urgency words and toast lines are in
## story/text/promises.json (CaseText.promise_word); a quest's "hint" is its offer toast.
const MAX_HINT := 80
const PROMISE_KEYS := ["soon", "last", "offer_tag", "step_tag", "warning"]
const URGENT_BEATS := 2          # "soon" at this many beats left, "last" at 1


## The slate as read (CaseText.quests): {} when missing or not an object.
static func load_slate(path: String = CaseText.QUESTS_PATH) -> Dictionary:
	return CaseText.quests(path)


## a to z, digits and underscores, starting with the prefix.
static func _is_id(id: String, prefix: String) -> bool:
	return id.begins_with(prefix) and id.length() > prefix.length() and Dialogue.is_mark_id(id)


static func _side_ids(cast: Dictionary) -> Array:
	var out: Array = []
	for c in cast.get("side", []):
		out.append(String(c["id"]))
	return out


## Error strings; [] when sound. places: {zone or interior id: [landmark ids]}
## from the caller (CaseWorld.quest_places); a goal naming an unknown place is
## an error.
static func check(slate: Dictionary, cast: Dictionary, places: Dictionary) -> Array:
	var errors: Array = []
	if int(slate.get("version", 0)) != VERSION:
		errors.append("version must be %d" % VERSION)
	var list = slate.get("quests", null)
	if not list is Array:
		errors.append("quests must be a list")
		return errors
	var side := _side_ids(cast)
	var people: Array = []
	for id in Dialogue.cast_ids(cast):
		if id != "clay" and id != "voss":
			people.append(id)
	var seen := {}
	for q in list:
		if not q is Dictionary:
			errors.append("a quest is not an object")
			continue
		var id := String(q.get("id", ""))
		var where := "quest %s" % id
		if not _is_id(id, "q_"):
			errors.append("%s: id must start q_ and use a-z, 0-9 and _" % where)
		if seen.has(id):
			errors.append("%s: duplicate id" % where)
		seen[id] = true
		if not side.has(String(q.get("giver", ""))):
			errors.append("%s: giver '%s' is not a side character" % [where, q.get("giver", "")])
		_check_text(q.get("title", ""), MAX_TITLE, where + " title", errors)
		_check_text(q.get("ask", ""), MAX_ASK, where + " ask", errors)
		if q.has("hint"):
			_check_text(q["hint"], MAX_HINT, where + " hint", errors)
		var open = q.get("open", [])
		if not open is Array:
			errors.append("%s: open must be a list" % where)
		else:
			for c in open:
				var cond := String(c)
				var problem := Dialogue.cond_error(cond)
				if problem != "":
					errors.append("%s open: %s" % [where, problem])
				var word := (cond.substr(1) if cond.begins_with("!") else cond).get_slice(":", 0)
				if OPEN_REFUSED.has(word):
					errors.append("%s open: '%s' may not decide an offer" % [where, cond])
		var dl = q.get("deadline", 0)
		if not (dl is int or dl is float) or int(dl) != float(dl) or int(dl) < 0 or int(dl) > LAST_BEAT:
			errors.append("%s: deadline must be 0 or a beat from 1 to %d" % [where, LAST_BEAT])
		var steps = q.get("steps", [])
		if not steps is Array or steps.is_empty() or steps.size() > MAX_STEPS:
			errors.append("%s: needs 1 to %d steps" % [where, MAX_STEPS])
			steps = steps if steps is Array else []
		var step_ids := {}
		for s in steps:
			if not s is Dictionary:
				errors.append("%s: a step is not an object" % where)
				continue
			var sid := String(s.get("id", ""))
			var sw := "%s step %s" % [where, sid]
			if not _is_id(sid, "s_") or step_ids.has(sid):
				errors.append("%s: step id must start s_, be unique and use a-z, 0-9 and _" % sw)
			step_ids[sid] = true
			_check_text(s.get("text", ""), MAX_STEP_TEXT, sw + " text", errors)
			_check_goal(s.get("goal", {}), sw, people, places, errors)
		for ending in ["kept", "broken"]:
			var o = q.get(ending, {})
			var ow := "%s %s" % [where, ending]
			if not o is Dictionary:
				errors.append("%s: must be an object" % ow)
				continue
			_check_text(o.get("text", ""), MAX_OUTCOME_TEXT, ow + " text", errors)
			var effects = o.get("effects", [])
			if not effects is Array:
				errors.append("%s: effects must be a list" % ow)
				continue
			for e in effects:
				var problem := effect_error(String(e), people, side, places)
				if problem != "":
					errors.append("%s: %s" % [ow, problem])
	return errors


static func _check_text(text, most: int, where: String, errors: Array) -> void:
	if not text is String or String(text).strip_edges() == "":
		errors.append("%s: empty" % where)
	elif String(text).length() > most:
		errors.append("%s: longer than %d characters" % [where, most])
	elif String(text).contains("truth:"):
		errors.append("%s: names a truth fact" % where)


static func _check_goal(goal, where: String, people: Array, places: Dictionary, errors: Array) -> void:
	if not goal is Dictionary or not GOAL_KINDS.has(String(goal.get("kind", ""))):
		errors.append("%s: unknown goal kind" % where)
		return
	match String(goal["kind"]):
		"talk":
			if not people.has(String(goal.get("person", ""))):
				errors.append("%s: talk goal person '%s' is not a cast id" % [where, goal.get("person", "")])
		"clear", "fetch":
			var zone := String(goal.get("zone", ""))
			var place := String(goal.get("place", ""))
			if not places.has(zone) or not (places[zone] as Array).has(place):
				errors.append("%s: '%s' is not a landmark of '%s'" % [where, place, zone])
			if String(goal["kind"]) == "clear":
				var r = goal.get("radius", 0)
				var least = goal.get("least", 0)
				if not (r is int or r is float) or float(r) <= 0.0:
					errors.append("%s: clear radius must be above 0" % where)
				if not (least is int or least is float) or int(least) < 1:
					errors.append("%s: clear least must be 1 or more" % where)
		"fact":
			var fact := String(goal.get("fact", ""))
			if fact == "" or fact == "truth" or fact.begins_with("truth:"):
				errors.append("%s: fact goal must name a known-fact requirement, never truth" % where)


## "" when an outcome effect is sound. people: cast ids a line may name; side:
## side cast ids (the only fates); places: city zones are its keys.
static func effect_error(effect: String, people: Array, side: Array, places: Dictionary) -> String:
	var p := parse_effect(effect)
	if p.is_empty():
		return "malformed effect '%s'" % effect
	match String(p["kind"]):
		"trust":
			if not people.has(String(p["a"])):
				return "effect '%s': not a cast id" % effect
		"fate":
			if not side.has(String(p["a"])):
				return "effect '%s': a fate is for a side character only" % effect
			if not FATES.has(String(p["b"])):
				return "effect '%s': the only fate is gone" % effect
		"city":
			if not places.has(String(p["a"])):
				return "effect '%s': unknown zone" % effect
			if absf(float(p["n"])) > MAX_CITY:
				return "effect '%s': at most %d" % [effect, int(MAX_CITY)]
		"reward":
			if int(p["n"]) > MAX_REWARD:
				return "effect '%s': at most %d" % [effect, MAX_REWARD]
	return ""


static func quest(slate: Dictionary, id: String) -> Dictionary:
	var list = slate.get("quests", [])
	if list is Array:
		for q in list:
			if q is Dictionary and String(q.get("id", "")) == id:
				return q
	return {}


## Slate order.
static func ids(slate: Dictionary) -> Array:
	var out: Array = []
	var list = slate.get("quests", [])
	if list is Array:
		for q in list:
			if q is Dictionary:
				out.append(String(q.get("id", "")))
	return out


static func deadline_of(q: Dictionary) -> int:
	return int(q.get("deadline", 0))


## Quest ids on offer now: no row in `state`, every `open` condition holds for
## the giver (ctx_for: Callable(person) -> Dialogue context), and the deadline
## not reached.
static func offered(slate: Dictionary, state: Dictionary, beat: int, ctx_for: Callable) -> Array:
	var out: Array = []
	for id in ids(slate):
		if state.has(id):
			continue
		var q := quest(slate, id)
		var dl := deadline_of(q)
		if dl > 0 and beat >= dl:
			continue
		var ctx: Dictionary = ctx_for.call(String(q.get("giver", "")))
		if Dialogue.all_hold(q.get("open", []), ctx):
			out.append(id)
	return out


static func new_row() -> Dictionary:
	return {"state": "active", "step": 0, "targets": [], "at": ""}


## The current step of an active row, {} otherwise.
static func current_step(q: Dictionary, row: Dictionary) -> Dictionary:
	if String(row.get("state", "")) != "active":
		return {}
	var steps: Array = q.get("steps", [])
	var i := int(row.get("step", 0))
	if i < 0 or i >= steps.size():
		return {}
	return steps[i]


## True when the current step's goal is met without a button: clear (every
## target in `defeated`; never with no targets fixed) or fact
## (knows.call(fact)). talk and fetch are never met here.
static func step_met(q: Dictionary, row: Dictionary, defeated: Array, knows: Callable) -> bool:
	var step := current_step(q, row)
	if step.is_empty():
		return false
	var goal: Dictionary = step.get("goal", {})
	match String(goal.get("kind", "")):
		"clear":
			var targets: Array = row.get("targets", [])
			if targets.is_empty():
				return false
			for t in targets:
				if not defeated.has(String(t)):
					return false
			return true
		"fact":
			var fact := String(goal.get("fact", ""))
			return fact != "" and not fact.begins_with("truth") and bool(knows.call(fact))
	return false


## The targets of a clear goal. roster: [{"id", "zone", "cell": [x, y]}] (plain
## arrays, no vectors), at: [x, y] the landmark cell. The zone's enemies within
## radius tiles of the landmark, sorted by distance then id; when fewer than
## least, the least nearest of that zone (fewer if the zone has fewer).
static func clear_targets(goal: Dictionary, roster: Array, at: Array) -> Array:
	if at.size() < 2:
		return []
	var zone := String(goal.get("zone", ""))
	var radius := float(goal.get("radius", 0))
	var least := int(goal.get("least", 1))
	var rows: Array = []
	for e in roster:
		if String(e.get("zone", "")) != zone:
			continue
		var cell: Array = e.get("cell", [])
		if cell.size() < 2:
			continue
		var dx := float(cell[0]) - float(at[0])
		var dy := float(cell[1]) - float(at[1])
		rows.append([sqrt(dx * dx + dy * dy), String(e["id"])])
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] if a[0] != b[0] else String(a[1]) < String(b[1]))
	var out: Array = []
	for r in rows:
		if float(r[0]) <= radius:
			out.append(r[1])
	if out.size() < least:
		out = []
		for i in mini(least, rows.size()):
			out.append(rows[i][1])
	return out


## Quest ids whose deadline has come (beat >= deadline > 0) and that are not
## kept or broken, in slate order.
static func overdue(slate: Dictionary, state: Dictionary, beat: int) -> Array:
	var out: Array = []
	for id in ids(slate):
		var dl := deadline_of(quest(slate, id))
		if dl <= 0 or beat < dl:
			continue
		var st := String(state.get(id, {}).get("state", ""))
		if st == "kept" or st == "broken":
			continue
		out.append(id)
	return out


## Splits an outcome effect: {"kind", "a", "b", "n"}; {} when malformed.
##   trust:<person>:+n / -n  -> a person, n signed int (1 to 3)
##   fate:<side id>:<fate>   -> a person, b fate
##   city:<zone>:<key>:<+/-number> -> a zone, b key, n signed float
##   reward:<xp|credits>:<n> -> a kind, n int (1 or more)
##   mark:<id>               -> a mark id
static func parse_effect(effect: String) -> Dictionary:
	var parts := effect.split(":")
	var kind := parts[0] if parts.size() > 0 else ""
	match kind:
		"trust":
			if parts.size() != 3 or parts[1] == "":
				return {}
			var sign := parts[2].substr(0, 1)
			var n := parts[2].substr(1)
			if not (sign == "+" or sign == "-") or not n.is_valid_int() or int(n) < 1 or int(n) > Dialogue.TRUST_MAX:
				return {}
			return {"kind": kind, "a": parts[1], "b": "", "n": int(n) * (1 if sign == "+" else -1)}
		"fate":
			if parts.size() != 3 or parts[1] == "" or parts[2] == "":
				return {}
			return {"kind": kind, "a": parts[1], "b": parts[2], "n": 0}
		"city":
			if parts.size() != 4 or parts[1] == "" or not CITY_KEYS.has(parts[2]):
				return {}
			var s := parts[3].substr(0, 1)
			var v := parts[3].substr(1)
			if not (s == "+" or s == "-") or not v.is_valid_float() or float(v) <= 0.0:
				return {}
			return {"kind": kind, "a": parts[1], "b": parts[2], "n": float(v) * (1.0 if s == "+" else -1.0)}
		"reward":
			if parts.size() != 3 or not REWARD_KINDS.has(parts[1]) or not parts[2].is_valid_int() or int(parts[2]) < 1:
				return {}
			return {"kind": kind, "a": parts[1], "b": "", "n": int(parts[2])}
		"mark":
			if parts.size() != 2 or not Dialogue.is_mark_id(parts[1]):
				return {}
			return {"kind": kind, "a": parts[1], "b": "", "n": 0}
	return {}


# --- M3-14: promises on screen (presentation only; nothing here changes a row) ---

## "" (no deadline, 3 or more beats left, or the deadline reached), "soon"
## (deadline - beat == 2) or "last" (deadline - beat == 1: the next beat breaks it).
static func urgency(q: Dictionary, beat: int) -> String:
	var dl := deadline_of(q)
	if dl <= 0:
		return ""
	var left := dl - beat
	if left == 1:
		return "last"
	if left == URGENT_BEATS:
		return "soon"
	return ""


## The person of an active row's current talk step, else "".
static func _talk_person(q: Dictionary, row) -> String:
	if not row is Dictionary:
		return ""
	var step := current_step(q, row)
	var goal = step.get("goal", {})
	if goal is Dictionary and String(goal.get("kind", "")) == "talk":
		return String(goal.get("person", ""))
	return ""


## Who gets a mark: {person id: "offer" | "step"}. "offer": the giver of each id
## in `offered`. "step": the goal person of each active row whose current step
## is a talk. "step" wins when both. state: StoryDirector.quests.
static func people_wanted(slate: Dictionary, state: Dictionary, offered: Array) -> Dictionary:
	var out := {}
	for id in offered:
		var giver := String(quest(slate, String(id)).get("giver", ""))
		if giver != "":
			out[giver] = "offer"
	for id in ids(slate):
		var who := _talk_person(quest(slate, id), state.get(id, null))
		if who != "":
			out[who] = "step"
	return out


## The promise the HUD shows: the id of the active row with a current step
## (current_step not empty) and the fewest beats left (deadline - beat); a quest
## with deadline 0 counts as never (after every deadline); slate order on a tie.
## "" when there is none.
static func most_urgent(slate: Dictionary, state: Dictionary, beat: int) -> String:
	var best := ""
	var best_left := 0
	for id in ids(slate):
		var row = state.get(id, null)
		if not row is Dictionary:
			continue
		var q := quest(slate, id)
		if current_step(q, row).is_empty():
			continue
		var dl := deadline_of(q)
		var left := (dl - beat) if dl > 0 else LAST_BEAT + 1000
		if best == "" or left < best_left:
			best = id
			best_left = left
	return best


## The caller's memory, as it is right after a new game or a load: nothing in
## it is news.
static func seen_now(offered: Array, beat: int) -> Dictionary:
	return {"offered": offered.duplicate(), "beat": beat}


## What to tell the player this tick; updates `seen` in place.
##   1. beat != seen["beat"]: seen["beat"] = beat; if any id in `offered` or any
##      active row has urgency "last", one {"kind": "warning", "id": ""}.
##   2. every id in `offered` not in seen["offered"], slate order:
##      {"kind": "offer", "id": id}. Then seen["offered"] = offered.duplicate().
## The warning comes first; never more than one per call.
static func notices(slate: Dictionary, state: Dictionary, offered: Array, beat: int, seen: Dictionary) -> Array:
	var out: Array = []
	if beat != int(seen.get("beat", 0)):
		seen["beat"] = beat
		var warn := false
		for id in ids(slate):
			var row = state.get(id, null)
			var live := offered.has(id) or (row is Dictionary and String(row.get("state", "")) == "active")
			if live and urgency(quest(slate, id), beat) == "last":
				warn = true
				break
		if warn:
			out.append({"kind": "warning", "id": ""})
	var before: Array = seen.get("offered", [])
	for id in ids(slate):
		if offered.has(id) and not before.has(id):
			out.append({"kind": "offer", "id": id})
	seen["offered"] = offered.duplicate()
	return out


## The line for a notice: "warning" -> the promises table's warning; "offer" ->
## the quest's "hint", "" when it has none (then no toast).
static func notice_text(slate: Dictionary, notice: Dictionary) -> String:
	match String(notice.get("kind", "")):
		"warning":
			return CaseText.promise_word("warning")
		"offer":
			var h = quest(slate, String(notice.get("id", ""))).get("hint", "")
			return h if h is String else ""
	return ""

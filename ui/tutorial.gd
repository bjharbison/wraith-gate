class_name Tutorial
extends RefCounted
## M4-2: judges the lessons of TutorialData against a plain snapshot dictionary
## (TutorialProbe.snapshot plus main's `screen` and `card`). Pure: no node, no
## autoload, no vectors; it never writes to the simulation. What was taught is
## a setting (`tutorial_seen`), never save or replay data.

const GAP_SECONDS := 2.0     # quiet time after a lesson ends before the next may show

var enabled := true
var seen: Array = []         # lesson ids, LESSONS order
var current := ""            # the lesson on screen now, "" for none

var _clocks := {}            # id -> seconds on screen so far
var _gap := 0.0
var _new: Array = []


## seen through TutorialData.clean_seen; clears current and the clocks.
func setup(p_seen: Array, p_enabled: bool) -> void:
	var cleaned = TutorialData.clean_seen(p_seen)
	seen = cleaned if cleaned != null else []
	enabled = p_enabled
	current = ""
	_clocks = {}
	_gap = 0.0
	_new = []


## The lesson's `when` against a snapshot. A key the snapshot lacks is false.
## Says nothing about screen, card or after.
static func holds(lesson: Dictionary, snap: Dictionary) -> bool:
	var when: Dictionary = lesson.get("when", {})
	for key in when:
		var k := String(key)
		if k.ends_with("_min"):
			var base := k.trim_suffix("_min")
			if not snap.has(base) or float(snap[base]) < float(when[key]):
				return false
		elif not snap.has(k) or typeof(snap[k]) != typeof(when[key]) or snap[k] != when[key]:
			return false
	return true


## holds(), every `after` id is seen, snap["screen"] == "" and snap["card"] is false.
func showable(lesson: Dictionary, snap: Dictionary) -> bool:
	if String(snap.get("screen", "")) != "" or bool(snap.get("card", false)):
		return false
	for a in lesson.get("after", []):
		if not seen.has(a):
			return false
	return holds(lesson, snap)


## One step. did: the DONE_EVENTS ids that happened since the last call. Returns `current`.
func tick(snap: Dictionary, did: Array, delta: float) -> String:
	if not enabled:
		current = ""
		return ""
	# Early rule: a lesson the player already did, in its moment, is never shown.
	for row in TutorialData.LESSONS:
		var id: String = row["id"]
		if id != current and not seen.has(id) and did.has(row["done"]) and holds(row, snap):
			_mark_seen(id)
	if current != "":
		var row := TutorialData.lesson(current)
		if did.has(row["done"]):
			_end_current()
		elif not showable(row, snap):
			current = ""  # unseen, clock kept: it returns when its moment does
		else:
			_clocks[current] = float(_clocks.get(current, 0.0)) + delta
			if float(_clocks[current]) >= float(row["timeout"]) - 0.0001:
				_end_current()
	else:
		_gap = maxf(0.0, _gap - delta)
		if _gap <= 0.0 and String(snap.get("screen", "")) == "" and not bool(snap.get("card", false)):
			for row in TutorialData.LESSONS:
				if not seen.has(row["id"]) and showable(row, snap):
					current = row["id"]
					break
	return current


## Ids that became seen since the last call, then forgets them.
func take_new() -> Array:
	var out := _new
	_new = []
	return out


## "Show again": seen, current and every clock cleared.
func reset() -> void:
	seen = []
	current = ""
	_clocks = {}
	_gap = 0.0
	_new = []


## The line as shown: slots filled through Hud.action_label (short form); an
## unknown slot is left as written.
static func render(text: String, pad: bool, sprint_mode: String = "hold", overrides: Dictionary = {}) -> String:
	var out := text
	var re := RegEx.create_from_string("\\{([a-z_]+)\\}")
	for m in re.search_all(text):
		var slot := m.get_string(1)
		var label := ""
		if slot == "hold_sprint":
			label = "%s %s" % ["Press" if sprint_mode == "toggle" else "Hold", Hud.action_label("sprint", pad, overrides)]
		else:
			label = Hud.action_label(slot, pad, overrides)
		if label != "":
			out = out.replace(m.get_string(), label)
	return out


func _end_current() -> void:
	_mark_seen(current)
	current = ""
	_gap = GAP_SECONDS


func _mark_seen(id: String) -> void:
	if seen.has(id):
		return
	seen.append(id)
	seen = TutorialData.clean_seen(seen)
	_new.append(id)
	_clocks.erase(id)

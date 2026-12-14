class_name SettingsMenu
extends CasePanel
## M4-2: the Settings page, shared by the pause menu and the title screen. A
## CasePanel, so it follows the text size and shows pad or keyboard hints. It
## stores nothing: each change is emitted once (setting_changed) and main
## stores and applies it, then calls update_settings. B goes back one level:
## Controls -> Settings -> whoever opened it. The Controls page is a read-only
## list of the default bindings until M4-8's remapping screen replaces it.

signal setting_changed(key: String, value)
signal controls_requested
signal closed

const ROWS := ["difficulty", "health", "quality", "text_scale", "reduced_motion", "tutorial", "sprint_mode", "controls", "back"]
const VALUE_ROWS := ["difficulty", "health", "quality", "text_scale", "reduced_motion", "tutorial", "sprint_mode"]
const TITLE := "Settings"
const NOTE := "Difficulty and health change the fight, never the case."     # moved from PauseMenu
const TEXT_SCALE_LABELS := ["Small", "Standard", "Large", "Largest"]         # by index of SettingsStore.TEXT_SCALES
const AGAIN_NOTE := "Hints will show again from the start."
const CONTROLS_TITLE := "Controls"
const CONTROLS_BODY := "These are the defaults."
const TUTORIAL_LABELS := ["On", "Off", "Show again"]

var mode := "page"            # "page" or "controls"

var _settings := {}
var _text_scale := 1.0
var _again := false           # the tutorial row is showing "Show again" (never stored)


static func health_label(steps: int) -> String:
	return "Standard" if steps <= 0 else "+%d%%" % (steps * int(CombatData.HEALTH_STEP * 100.0))


## The line under the title: on a difficulty with hints (Story) it says so
## (M2-11, CaseText.hint("menu_note")); other levels keep the standing note.
static func note_text(settings: Dictionary) -> String:
	var d := String(settings.get("difficulty", CombatData.DIFFICULTY_DEFAULT))
	if CaseHints.enabled(d):
		var line := CaseText.hint("menu_note")
		if line != "":
			return line
	return NOTE


## The nearest TEXT_SCALES entry (a hand-written 1.1 shows as Standard).
static func text_scale_index(value: float) -> int:
	var best := 0
	for i in SettingsStore.TEXT_SCALES.size():
		if absf(float(SettingsStore.TEXT_SCALES[i]) - value) < absf(float(SettingsStore.TEXT_SCALES[best]) - value):
			best = i
	return best


## again: the tutorial row is showing its third state.
static func row_label(id: String, settings: Dictionary, again: bool = false) -> String:
	match id:
		"difficulty":
			var d := String(settings.get("difficulty", CombatData.DIFFICULTY_DEFAULT))
			if not CombatData.is_difficulty(d):
				d = CombatData.DIFFICULTY_DEFAULT
			return "Difficulty   < %s >" % CombatData.DIFFICULTY_LABELS[d]
		"health":
			return "Clay's health   < %s >" % health_label(int(settings.get("health_steps", 0)))
		"quality":
			var q := String(settings.get("quality", ""))
			if not QualityPresets.is_valid(q):
				q = QualityPresets.detect_default()
			return "Quality   < %s >" % QualityPresets.LABELS[q]
		"text_scale":
			return "Text size   < %s >" % TEXT_SCALE_LABELS[text_scale_index(float(settings.get("text_scale", 1.0)))]
		"reduced_motion":
			return "Reduced motion   < %s >" % ("On" if bool(settings.get("reduced_motion", false)) else "Off")
		"tutorial":
			return "Tutorial hints   < %s >" % TUTORIAL_LABELS[_tutorial_index(settings, again)]
		"sprint_mode":
			return "Sprint   < %s >" % ("Toggle" if String(settings.get("sprint_mode", "hold")) == "toggle" else "Hold")
		"controls":
			return "Controls"
		"back":
			return "Back"
	return id


static func content_for(p_mode: String, settings: Dictionary, pad: bool, again: bool = false) -> Dictionary:
	if p_mode == "controls":
		return {"title": CONTROLS_TITLE, "body": CONTROLS_BODY, "rows": control_rows(pad), "max_rows": MAX_ROWS,
			"hints": [["move", "Choose"], ["cancel", "Back"]]}
	var rows: Array = []
	for id in ROWS:
		rows.append(row_label(id, settings, again and id == "tutorial"))
	return {"title": TITLE, "body": note_text(settings), "rows": rows,
		"hints": [["move", "Choose"], ["turn", "Change"], ["cancel", "Back"]]}


## The read-only list, from Hud.CONTROL_ROWS: name, then the two label columns
## (the connected device's first), then Back.
static func control_rows(pad_first: bool) -> Array:
	var out: Array = []
	for row in Hud.CONTROL_ROWS:
		var a := Hud.action_label(row[0], true, {}, false)
		var b := Hud.action_label(row[0], false, {}, false)
		out.append("%s   %s   %s" % [row[1], a if pad_first else b, b if pad_first else a])
	out.append("Back")
	return out


func open(settings: Dictionary, text_scale: float = 1.0, row: String = "difficulty") -> void:
	_settings = settings.duplicate(true)
	_text_scale = text_scale
	_again = false
	mode = "page"
	_redraw(maxi(0, ROWS.find(row)))


## Redraws at the new values and scale, cursor kept.
func update_settings(settings: Dictionary, text_scale: float) -> void:
	_settings = settings.duplicate(true)
	_text_scale = text_scale
	if visible:
		_redraw(index)


## The read-only Controls page; cancel or accept returns to "page" on the controls row.
func show_controls() -> void:
	mode = "controls"
	_again = false
	_redraw(0)


## The row id under the cursor ("" in controls mode).
func row_id() -> String:
	return ROWS[index] if mode == "page" and index >= 0 and index < ROWS.size() else ""


## What the body shows now (tests).
func body_shown() -> String:
	return String(_content.get("body", ""))


## The row texts shown now (tests).
func rows_shown() -> Array:
	var out: Array = []
	for r in _rows:
		out.append(String(r["text"]))
	return out


func handle_action(action: String) -> void:
	var a := action.trim_prefix("ui_")
	if mode == "controls":
		match a:
			"up", "down":
				super.handle_action(a)
			"accept", "cancel":
				mode = "page"
				_redraw(ROWS.find("controls"))
		return
	var id := row_id()
	match a:
		"up", "down":
			var was_again := _again
			_again = false
			super.handle_action(a)
			if was_again:
				_redraw(index)
		"left", "right":
			if id in VALUE_ROWS:
				_step(id, -1 if a == "left" else 1, false)
		"accept":
			if id == "controls":
				controls_requested.emit()
			elif id == "back":
				closed.emit()
			elif id in VALUE_ROWS:
				_step(id, 1, true)
		"cancel":
			closed.emit()


## One step on a value row. by_accept: a row that stops goes from its last value to its first.
func _step(id: String, dir: int, by_accept: bool) -> void:
	var key := id
	var value
	match id:
		"difficulty":
			value = CombatData.cycle_difficulty(String(_settings.get("difficulty", CombatData.DIFFICULTY_DEFAULT)), dir)
		"health":
			key = "health_steps"
			value = posmod(int(_settings.get("health_steps", 0)) + dir, CombatData.HEALTH_STEPS_MAX + 1)
		"quality":
			var q := String(_settings.get("quality", ""))
			value = QualityPresets.cycle(q if QualityPresets.is_valid(q) else QualityPresets.detect_default(), dir)
		"text_scale":
			var n: int = SettingsStore.TEXT_SCALES.size()
			var i := text_scale_index(float(_settings.get("text_scale", 1.0)))
			var to := i + dir
			if to >= n:
				if not by_accept:
					return
				to = 0
			if to < 0:
				return
			value = SettingsStore.TEXT_SCALES[to]
		"reduced_motion":
			value = not bool(_settings.get("reduced_motion", false))
		"sprint_mode":
			value = "hold" if String(_settings.get("sprint_mode", "hold")) == "toggle" else "toggle"
		"tutorial":
			_step_tutorial(dir, by_accept)
			return
	_settings[key] = value
	setting_changed.emit(key, value)
	_redraw(index)


## On, Off, Show again; stops at both ends. Show again is displayed, never
## stored: only an accept while it shows resets the lessons.
func _step_tutorial(dir: int, by_accept: bool) -> void:
	var i := _tutorial_index(_settings, _again)
	if by_accept and _again:
		_again = false
		_settings["tutorial_seen"] = []
		_settings["tutorial"] = true
		setting_changed.emit("tutorial_seen", [])
		setting_changed.emit("tutorial", true)
		_redraw(index)
		set_note(AGAIN_NOTE)
		return
	if dir < 0 and _again:
		_again = false  # back to the stored value
		_redraw(index)
		return
	var to := clampi(i + dir, 0, TUTORIAL_LABELS.size() - 1)
	if to == i:
		return
	if to == 2:
		_again = true
		_redraw(index)
		return
	_settings["tutorial"] = to == 0
	setting_changed.emit("tutorial", to == 0)
	_redraw(index)


static func _tutorial_index(settings: Dictionary, again: bool) -> int:
	if again:
		return 2
	return 0 if bool(settings.get("tutorial", true)) else 1


func _redraw(cursor: int) -> void:
	var pad := not Input.get_connected_joypads().is_empty()
	show_panel(content_for(mode, _settings, pad, _again), _text_scale)
	select_row(cursor)

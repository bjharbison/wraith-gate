class_name PauseMenu
extends Control
## The pause screen: one centred column, no values. Driven by Godot's built-in
## ui_* actions (D-pad, left stick, A, B by default). M4-2: the value rows moved
## to the Settings page (SettingsMenu), opened from the "settings" row; "Save"
## is new and keeps the menu open with a note; every size follows the text scale.
## M2-6: "Investigation Board" under Resume; dim and inert with no case
## (settings["has_case"] false), so ITEMS never changes shape.
## M3-6: "Quit to title" between load and quit (two presses, never saves), and
## the case line ("Case: New Case  EMBER-QUAY-41") under the note, from
## settings["case_label"]: this is where the seed is shown.
## M3-8: "Character sheet" directly above load; accept emits sheet_requested
## and main shows the read-only CharacterSheet in the menu's place.
## M3-5: "Notebook" directly after the board (the case pages and the promises);
## dim and inert with no case, like the board; accept emits notebook_requested.
## M4-10: "Map" directly after the Notebook; dim and inert with no case; accept
## emits map_requested and main shows the city map in the menu's place.

const ITEMS := ["resume", "board", "notebook", "map", "sheet", "settings", "save", "load", "title", "quit"]
const SAVED_NOTE := "Case file saved."
const SAVE_FAILED_NOTE := "Save failed."
const TITLE_LABEL := "Quit to title"
const TITLE_ARMED := "Quit to title: unsaved progress is lost. Press again."

## Layout is authored for 1280x800 (Steam Deck), like the HUD.
const MARGIN := 24.0
const TITLE_SIZE := 28
const ROW_SIZE := 22
const FOOTER_SIZE := 15
const ROW_GAP := 8.0
const SECTION_GAP := 24.0
const ROW_COLOR := Color("#cfe9ff")
const DIM_COLOR := Color("#5a6478")  # a row that does nothing now (the board with no case)

signal resume_requested
signal board_requested  # M2-6
signal load_requested
signal quit_requested
signal title_requested  # M3-6: the second press on "Quit to title"
signal sheet_requested  # M3-8
signal notebook_requested  # M3-5
signal map_requested  # M4-10
signal settings_requested  # M4-2
signal save_requested  # M4-2: the menu stays open; main answers with set_note
signal feedback(kind: String)  # M4-3: once per press, last (AudioDirector.ui)

var index := 0
var _settings := {}
var _rows: Array[Label] = []
var _markers: Array[Label] = []
var _footer: Label
var _note: Label
var _case_line: Label  # M3-6
var _title_armed := false  # M3-6: "Quit to title" pressed once
var _pad := false
var bindings := {}  # M4-8: the stored bindings; main sets it, the footer's load button follows it
var _scale := 1.0  # M4-2: the text scale given to open()
var _note_text := ""  # M4-2: set_note's line until the next open() or cursor move
var _title: Label
var _col: VBoxContainer
var _spacers: Array[Control] = []


static func next_index(index: int, dir: int, count: int) -> int:
	return posmod(index + dir, count)


static func item_label(item: String, _settings: Dictionary) -> String:
	match item:
		"resume":
			return "Resume"
		"board":
			return "Investigation Board"
		"notebook":
			return "Notebook"
		"map":
			return "Map"
		"sheet":
			return "Character sheet"
		"settings":
			return "Settings"
		"save":
			return "Save"
		"load":
			return "Load last save"
		"title":
			return TITLE_LABEL
		"quit":
			return "Quit to desktop"
	return item


## M3-6: the second note line, naming the case and its seed.
static func case_line(label: String) -> String:
	return "Case: %s" % label


## The title row's label now (tests): armed after one press.
func title_label() -> String:
	return TITLE_ARMED if _title_armed else TITLE_LABEL


## What the case line shows now (tests).
func case_line_shown() -> String:
	return _case_line.text if _case_line.visible else ""


## What the note shows now (tests).
func note_shown() -> String:
	return _note.text


## The menu's own buttons are fixed (M4-8); the load button follows the bindings.
static func footer_text(pad: bool, overrides: Dictionary = {}) -> String:
	var load := Hud.action_label("restart", pad, overrides)
	if pad:
		return "D-pad  choose   A  pick   B  resume   %s  load last save" % load
	return "Arrows  choose   Enter  pick   Esc  resume   %s  load last save" % load


## M4-2: gaps shrink with small text but do not grow past scale 1.0: nine
## rows at Largest only fit 800 tall that way (text never shrinks).
## M4-10: ten rows (the Map) were 766 tall at 1.5 against 752 of room, so above
## 1.0 the gaps now close again, to 0.6 of their size at 1.5.
static func gap_scale(s: float) -> float:
	if s <= 1.0:
		return s
	return maxf(0.6, 1.0 - 0.8 * (s - 1.0))


## M4-2: the column's size at text scale s (fallback-font metrics, like
## LevelUpMenu.layout_size): the widest of the rows (the title row armed), the
## footer, a note and the case line; the height of title, rows, three footer
## lines and the two section gaps.
static func layout_size(settings: Dictionary, s: float, pad: bool) -> Vector2:
	var sc := clampf(s, SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)
	var font := ThemeDB.fallback_font
	var row_size := roundi(ROW_SIZE * sc)
	var foot_size := roundi(FOOTER_SIZE * sc)
	var w := font.get_string_size("PAUSED", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(TITLE_SIZE * sc)).x
	for item in ITEMS:
		var text := TITLE_ARMED if item == "title" else item_label(item, settings)
		w = maxf(w, ROW_SIZE * sc * 1.2 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, row_size).x)
	var label := String(settings.get("case_label", ""))
	for line in [footer_text(pad), SAVED_NOTE, SAVE_FAILED_NOTE, case_line(label) if label != "" else ""]:
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, foot_size).x)
	var g := gap_scale(sc)
	var gap := ROW_GAP * g
	var h := font.get_height(roundi(TITLE_SIZE * sc)) + ITEMS.size() * (font.get_height(row_size) + gap) \
		+ 3.0 * (font.get_height(foot_size) + gap) + 2.0 * SECTION_GAP * g
	return Vector2(w, h)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.0, 0.0, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(ROW_GAP))
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(col)
	_col = col
	_title = _label(col, "PAUSED", TITLE_SIZE, Color.WHITE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spacer(col)
	for item in ITEMS:
		# Marker in its own fixed-width cell so the row text never shifts.
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(row)
		var marker := _label(row, ">", ROW_SIZE, Palette.CYAN)
		marker.custom_minimum_size = Vector2(ROW_SIZE * 1.2, 0)
		_markers.append(marker)
		_rows.append(_label(row, "", ROW_SIZE, ROW_COLOR))
	_spacer(col)
	_footer = _label(col, "", FOOTER_SIZE, Color("#7f8aa8"))
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note = _label(col, "", FOOTER_SIZE, Color("#7f8aa8"))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_case_line = _label(col, "", FOOTER_SIZE, Color("#7f8aa8"))
	_case_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func open(settings: Dictionary, text_scale: float = 1.0) -> void:
	_settings = settings.duplicate()
	_pad = not Input.get_connected_joypads().is_empty()
	_title_armed = false
	_note_text = ""
	_scale = clampf(text_scale, SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)
	_apply_scale()
	visible = true
	_refresh()


func close() -> void:
	visible = false


## Keeps the shown state in step (the board row, the case line).
func update_settings(settings: Dictionary) -> void:
	_settings = settings.duplicate()
	_refresh()


## M4-2: replaces the note line until the next open() or cursor move.
func set_note(text: String) -> void:
	_note_text = text
	_refresh()


func select(i: int) -> void:
	index = posmod(i, ITEMS.size())
	_title_armed = false
	_refresh()


func handle_action(action: String) -> void:
	var item: String = ITEMS[index]
	match action:
		"up":
			index = next_index(index, -1, ITEMS.size())
			_title_armed = false
			_note_text = ""
		"down":
			index = next_index(index, 1, ITEMS.size())
			_title_armed = false
			_note_text = ""
		"accept":
			match item:
				"resume":
					resume_requested.emit()
				"board":
					if bool(_settings.get("has_case", false)):
						board_requested.emit()
				"notebook":
					if bool(_settings.get("has_case", false)):
						notebook_requested.emit()
				"map":
					if bool(_settings.get("has_case", false)):
						map_requested.emit()
				"sheet":
					sheet_requested.emit()
				"settings":
					settings_requested.emit()
				"save":
					save_requested.emit()
				"load":
					load_requested.emit()
				"quit":
					quit_requested.emit()
				"title":
					if _title_armed:
						_title_armed = false
						title_requested.emit()
					else:
						_title_armed = true
		"cancel":
			resume_requested.emit()
	_refresh()
	var k := CasePanel.feedback_kind(action)
	if k != "":
		feedback.emit(k)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for pair in [["ui_up", "up"], ["ui_down", "down"], ["ui_left", "left"], ["ui_right", "right"],
			["ui_accept", "accept"], ["ui_cancel", "cancel"]]:
		if event.is_action_pressed(pair[0], true):
			handle_action(pair[1])
			get_viewport().set_input_as_handled()
			return


func _refresh() -> void:
	if _rows.is_empty():
		return
	for i in ITEMS.size():
		var selected := i == index
		_markers[i].modulate.a = 1.0 if selected else 0.0
		_rows[i].text = title_label() if ITEMS[i] == "title" else item_label(ITEMS[i], _settings)
		var col := Palette.CYAN if selected else ROW_COLOR
		if ITEMS[i] in ["board", "notebook", "map"] and not bool(_settings.get("has_case", false)):
			col = DIM_COLOR
		_rows[i].add_theme_color_override("font_color", col)
	_footer.text = footer_text(_pad, bindings)
	_note.text = _note_text
	_note.visible = _note_text != ""
	var label := String(_settings.get("case_label", ""))
	_case_line.text = case_line(label) if label != "" else ""
	_case_line.visible = label != ""


func _spacer(parent: Control) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, SECTION_GAP - ROW_GAP)
	parent.add_child(c)
	_spacers.append(c)


## M4-2: every font size and gap times the text scale.
func _apply_scale() -> void:
	if _col == null:
		return
	_col.add_theme_constant_override("separation", roundi(ROW_GAP * gap_scale(_scale)))
	_title.add_theme_font_size_override("font_size", roundi(TITLE_SIZE * _scale))
	for i in _rows.size():
		_rows[i].add_theme_font_size_override("font_size", roundi(ROW_SIZE * _scale))
		_markers[i].add_theme_font_size_override("font_size", roundi(ROW_SIZE * _scale))
		_markers[i].custom_minimum_size = Vector2(ROW_SIZE * _scale * 1.2, 0)
	for l in [_footer, _note, _case_line]:
		l.add_theme_font_size_override("font_size", roundi(FOOTER_SIZE * _scale))
	for c in _spacers:
		c.custom_minimum_size = Vector2(0, (SECTION_GAP - ROW_GAP) * gap_scale(_scale))


func _label(parent: Control, text: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

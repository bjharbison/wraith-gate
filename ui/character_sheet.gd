class_name CharacterSheet
extends Control
## Clay's Character Sheet (M3-8): read-only, opened from the pause menu.
## Level, XP, credits, the eight derived stats as "base -> current" (base is
## Clay with no picks and the standard health option; the arrow only when they
## differ), and the picks in order. Reads the dictionaries it is handed; never
## writes simulation state. Layout authored for 1280x800.

signal closed

const MARGIN := 24.0
const PAD := 28.0
const TITLE_SIZE := 30
const HEAD_SIZE := 19
const ROW_SIZE := 19
const FOOTER_SIZE := 15
const GAP := 8.0
const SECTION_GAP := 20.0
const COL_GAP := 36.0
const NAME := "CLAY MERCER"
const NO_PICKS := "No picks yet."
const TEXT_COLOR := Color("#cfe9ff")
const DIM_COLOR := Color("#7f8aa8")
const PANEL_BG := Color(0.03, 0.06, 0.1, 0.94)
const EDGE := Color("#2c3a5e")
const PICKS_W := 480.0

var _scale := 1.0
var _pad := false
var _title: Label
var _level: Label
var _credits: Label
var _grid: GridContainer
var _cells: Array = []  # [[name, base, current]] labels, STAT_ORDER
var _picks: Label
var _footer: Label


static func stat_name(key: String) -> String:
	return String(CombatData.STAT_NAMES.get(key, key))


## How a stat value reads on the sheet and the level-up cards.
static func stat_text(key: String, v: float) -> String:
	match key:
		"max_hp":
			return _num(v)
		"stamina_regen":
			return "%s/s" % _num(v)
		"dash_cooldown":
			return "%.2fs" % (v / CombatData.FPS)
		"speed":
			return "%.2f" % v
		"damage_taken_mult", "pulse_damage_mult", "katana_damage_mult", "credits_mult":
			return "%d%%" % roundi(v * 100.0)
	return _num(v)


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


## [[name, base_text, current_text], ...] in STAT_ORDER; current_text is ""
## when the stat is at its base.
static func rows(player: Dictionary, stats: Dictionary) -> Array:
	var base := CombatData.player_stats([])
	var out: Array = []
	for key in CombatData.STAT_ORDER:
		var b := stat_text(key, float(base[key]))
		var c := stat_text(key, float(stats.get(key, base[key])))
		out.append([stat_name(key), b, c if c != b else ""])
	return out


static func row_text(row: Array) -> String:
	return "%s   %s" % [row[0], row[1]] + ("" if String(row[2]) == "" else " -> %s" % row[2])


static func level_text(player: Dictionary) -> String:
	var xp := int(player.get("xp", 0))
	var lvl := CombatData.level_for_xp(xp)
	if CombatData.xp_to_next(xp) == 0:
		return "Level %d   XP %d   MAX" % [lvl, xp]
	return "Level %d   XP %d / %d" % [lvl, xp, xp + CombatData.xp_to_next(xp)]


static func credits_text(player: Dictionary) -> String:
	return "Credits %d" % int(player.get("credits", 0))


static func picks_text(player: Dictionary) -> String:
	var names: Array = []
	for id in player.get("level_choices", []):
		if CombatData.PERKS.has(id):
			names.append(String(CombatData.PERKS[id]["label"]))
	if names.is_empty():
		return NO_PICKS
	return "Picks: " + ", ".join(PackedStringArray(names))


static func footer_text(pad: bool) -> String:
	return "B  back" if pad else "Esc  back"


## The panel's size at a text scale (tests).
static func layout_size(player: Dictionary, stats: Dictionary, text_scale: float = 1.0) -> Vector2:
	var font := ThemeDB.fallback_font
	var rs := _sz(ROW_SIZE, text_scale)
	var cols := [0.0, 0.0, 0.0]
	for r in rows(player, stats):
		cols[0] = maxf(cols[0], font.get_string_size(String(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, rs).x)
		cols[1] = maxf(cols[1], font.get_string_size(String(r[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, rs).x)
		cols[2] = maxf(cols[2], font.get_string_size("-> " + String(r[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, rs).x)
	var w: float = cols[0] + cols[1] + cols[2] + 2.0 * COL_GAP
	var head := font.get_string_size(level_text(player), HORIZONTAL_ALIGNMENT_LEFT, -1, _sz(HEAD_SIZE, text_scale)).x \
		+ COL_GAP + font.get_string_size(credits_text(player), HORIZONTAL_ALIGNMENT_LEFT, -1, _sz(HEAD_SIZE, text_scale)).x
	w = maxf(w, head)
	w = maxf(w, PICKS_W * text_scale)
	var h := font.get_height(_sz(TITLE_SIZE, text_scale)) + GAP + font.get_height(_sz(HEAD_SIZE, text_scale))
	h += SECTION_GAP + CombatData.STAT_ORDER.size() * (font.get_height(rs) + GAP)
	h += SECTION_GAP + font.get_multiline_string_size(picks_text(player), HORIZONTAL_ALIGNMENT_LEFT, PICKS_W * text_scale, rs).y
	h += SECTION_GAP + font.get_height(_sz(FOOTER_SIZE, text_scale))
	return Vector2(w + 2.0 * PAD, h + 2.0 * PAD)


static func _sz(base: int, text_scale: float) -> int:
	return roundi(base * text_scale)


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
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.set_border_width_all(2)
	style.border_color = EDGE
	style.set_content_margin_all(PAD)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", int(GAP))
	panel.add_child(col)
	_title = _label(col, NAME, TITLE_SIZE, Color.WHITE)
	var head := HBoxContainer.new()  # level, XP and credits on one line
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", int(COL_GAP))
	col.add_child(head)
	_level = _label(head, "", HEAD_SIZE, TEXT_COLOR)
	_credits = _label(head, "", HEAD_SIZE, TEXT_COLOR)
	_spacer(col)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override("h_separation", int(COL_GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP))
	col.add_child(_grid)
	for key in CombatData.STAT_ORDER:
		var n := _label(_grid, "", ROW_SIZE, DIM_COLOR)
		var b := _label(_grid, "", ROW_SIZE, TEXT_COLOR)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var c := _label(_grid, "", ROW_SIZE, Palette.CYAN)
		_cells.append([n, b, c])
	_spacer(col)
	_picks = _label(col, "", ROW_SIZE, TEXT_COLOR)
	_picks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_picks.custom_minimum_size = Vector2(PICKS_W, 0)
	_spacer(col)
	_footer = _label(col, "", FOOTER_SIZE, DIM_COLOR)


func open(player: Dictionary, stats: Dictionary, text_scale: float = 1.0) -> void:
	_scale = text_scale
	_pad = not Input.get_connected_joypads().is_empty()
	_level.text = level_text(player)
	_credits.text = credits_text(player)
	var rs := rows(player, stats)
	for i in rs.size():
		_cells[i][0].text = String(rs[i][0])
		_cells[i][1].text = String(rs[i][1])
		_cells[i][2].text = "" if String(rs[i][2]) == "" else "-> " + String(rs[i][2])
	_picks.text = picks_text(player)
	_picks.custom_minimum_size = Vector2(PICKS_W * text_scale, 0)
	_footer.text = footer_text(_pad)
	for l in [_title, _level, _credits, _picks, _footer]:
		_rescale(l)
	for row in _cells:
		for l in row:
			_rescale(l)
	visible = true


func close() -> void:
	visible = false


## The text shown now, one line per row (tests and fixtures).
func shown_rows() -> Array:
	var out: Array = []
	for row in _cells:
		out.append("%s   %s %s" % [row[0].text, row[1].text, row[2].text])
	return out


func handle_action(action: String) -> void:
	if not visible:
		return
	if action == "cancel" or action == "accept":
		close()
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for pair in [["ui_cancel", "cancel"], ["ui_accept", "accept"]]:
		if event.is_action_pressed(pair[0]):
			handle_action(pair[1])
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") \
			or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()  # read-only: nothing to move


func _rescale(l: Label) -> void:
	l.add_theme_font_size_override("font_size", _sz(int(l.get_meta("base_size", 16)), _scale))


func _spacer(parent: Control) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, SECTION_GAP - GAP)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)


func _label(parent: Control, text: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.set_meta("base_size", font_size)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

class_name Hud
extends CanvasLayer
## Render-only HUD. Reads state; never mutates game data.

var game  # untyped on purpose: duck-typed access to the orchestrator

var _hp_fill: ColorRect
var _hp_back: ColorRect
var _st_fill: ColorRect
var _jam_tag: Label  # M3-10: "JAMMED" right of the stamina bar while a Hacker's bolt holds
var _stats: Label
var _objective: Label
var _toast: Label
var _center: Label
var _hint: Label
var _prompt: Label
var _vignette: ColorRect
var _promise: Label  # M3-14: the most urgent promise's current step, under the objective
var _promise_scale := -1.0
var _toast_time := 0.0
var _banner_name: Label  # M3-15: the place Clay walked into, top centre
var _banner_line: Label  # M3-15: one authored line about its mood, under the name
var _banner_time := 0.0
var _banner_hold := false
var reduced_motion := false  # M3-15: main sets it where it sets the view's; the banner does not fade
var toast_hold := false  # M3-14 fixtures: a frozen screenshot keeps the toast lit
var _hurt_time := 0.0
var _scale := 1.0  # M4-2: the text scale (set_text_scale)
var _lesson: PanelContainer  # M4-2: the lesson strip
var _lesson_mark: Label
var _lesson_label: Label
var _lesson_row: HBoxContainer
var _hint_context := "explore"
var _hint_case := true

const BAR_W := 260.0
## Layout is authored for ScreenFit.DESIGN (the Steam Deck); canvas_items stretch
## scales it up, and layout() is given the logical screen (M4-18).
const MARGIN := 24.0
const HINT_SIZE := 13
const TOAST_TOP := 140.0
const TOAST_SIZE := 15
const TOAST_W := 560.0
## The promise line (M3-14): one line (two when it wraps) under the objective,
## in the quest gold. The only HUD text that follows the text scale.
const PROMISE_TOP := 138.0       # where the objective ended before M4-17; the objective now ends one line higher
const PROMISE_SIZE := 14         # at text scale 1.0
const PROMISE_W := 620.0
const PROMISE_LINES := 2
const PROMISE_GAP := 6.0         # between the line's room and the toast
const ELLIPSIS := "…"
# Zone banner (M3-15): a place name and one line about its mood, top centre.
const BANNER_SECONDS := 2.0
const BANNER_FADE := 0.4            # the last part of BANNER_SECONDS; no fade with reduced motion
const BANNER_NAME_SIZE := 18
const BANNER_LINE_SIZE := 13
const BANNER_NAME_RECT := Rect2(520, 14, 240, 24)   # at the design size, both centred on its middle (M4-18: banner_rects)
const BANNER_LINE_RECT := Rect2(420, 40, 440, 19)
## Stamina bar (M1-14): yellow while Clay sprints, dim cyan while sprint is locked.
const STAMINA_SPRINT := Palette.YELLOW
const STAMINA_SPENT_ALPHA := 0.45
## Door prompt (M1-9): one line centred above the hint bar.
const PROMPT_SIZE := 18
const PROMPT_BOTTOM := 64.0  # px from the bottom edge to the prompt's top

var _pad := false
var _screen := ScreenFit.DESIGN  # M4-18: the logical screen, from the root control's size
var bindings := {}  # M4-8: the stored bindings (and move_stick); main sets it, prompts follow it

## The Aperture Warden's bar (M3-9): name above, fill, three pylon pips to its
## right (lit = standing, a small 2 / 1 when shielded), GUARDED over the fill
## while the guard is 0. Top of the screen, starting right of the widest health
## bar the clamps allow (a centred bar would cross a 450-hp bar), clear of the
## toast column.
const BOSS_W := 520.0
const BOSS_X := 540.0
const BOSS_TOP := 24.0
const BOSS_BAR_Y := 47.0  # M4-2: the bar's top at every text scale (BOSS_TOP + name 15 + 8)
const BOSS_NAME_SIZE := 15
const BOSS_BAR_H := 12.0
const BOSS_PIP := 14.0
const BOSS_PIP_GAP := 8.0
var _boss_root: Control
var _boss_name: Label
var _boss_fill: ColorRect
var _boss_guard: Label
var _boss_pips: Array = []
var _boss_pip_text: Array = []


## The health bar grows with Clay's max hp: 260 px at 100, 390 px at 300.
static func hp_bar_width(max_hp: float) -> float:
	return BAR_W * (0.75 + 0.25 * max_hp / float(CombatData.PLAYER["max_hp"]))


## Reads with get() so an older player dictionary still draws. jammed (M3-10,
## CombatSystem.is_jammed): the bar is drawn in CYAN_DIM, ahead of the rest.
const JAM_TAG := "JAMMED"


static func stamina_color(p: Dictionary, jammed := false) -> Color:
	if jammed:
		return Palette.CYAN_DIM
	if bool(p.get("sprint_lock", false)):
		return Color(Palette.CYAN, STAMINA_SPENT_ALPHA)
	if bool(p.get("sprinting", false)):
		return STAMINA_SPRINT
	return Palette.CYAN


## M4-2: id -> [controller label, keyboard label]; today's bindings, moved out
## of the old hint_text strings. "move", "zoom" and "quick_load" are groups
## (ACTION_GROUPS). The short form is the part before " / ".
const DEFAULT_LABELS := {
	"move": ["L-stick / D-pad", "WASD"], "sprint": ["LT", "Ctrl"], "attack": ["X / RT", "J / click"],
	"dash": ["A", "Space"], "swap_weapon": ["Y", "Q"], "hack": ["LB", "K"], "interact": ["B", "E"],
	"zoom": ["R-stick", "Wheel"], "board": ["R3", "Tab"], "map": ["RB", "M"], "pause": ["Start", "Esc"],
	"quick_save": ["Back", "F5"], "quick_load": ["Start, then Back", "F9 / R when paused"],
	"restart": ["Back", "R"],  # M4-8: the pause menu's load button
}
const ACTION_GROUPS := {"move": ["move_left", "move_right", "move_up", "move_down"], "zoom": ["zoom_in", "zoom_out"],
	"quick_load": ["quick_load", "restart"]}
const LESSON_SIZE := 18
const VIGNETTE_PEAK := 0.35
const VIGNETTE_PEAK_REDUCED := 0.15  # M4-2: the hurt flash under reduced motion


## M4-2: the one place a button is named. short: the part before " / ".
## An unknown id gives "". M4-8: overrides is the stored bindings value
## ({"pad", "keys"}, optionally "move_stick"). A single action names its first
## button through InputBindings.label_for; a group (move, zoom, quick_load), or
## the long form of an action still on its defaults, keeps DEFAULT_LABELS while
## every member is on its defaults, else joins its members' buttons.
static func action_label(action: String, pad: bool, overrides: Dictionary = {}, short: bool = true) -> String:
	if not DEFAULT_LABELS.has(action):
		return ""
	var stick := String(overrides.get("move_stick", "left"))
	var members: Array = ACTION_GROUPS.get(action, [action])
	if _on_defaults(members, pad, overrides):
		var label := String(DEFAULT_LABELS[action][0 if pad else 1])
		if pad and stick == "right" and action in ["move", "zoom"]:
			label = label.replace("R-stick", "L-stick") if action == "zoom" else label.replace("L-stick", "R-stick")
		return label.get_slice(" / ", 0) if short else label
	if action == "quick_load":
		var r := InputBindings.label_for("restart", pad, overrides, stick)
		if pad:
			return "Start, then %s" % r
		return "%s / %s when paused" % [InputBindings.label_for("quick_load", false, overrides, stick), r]
	if members.size() == 1:
		return InputBindings.label_for(action, pad, overrides, stick)
	var parts: Array = []
	for m in members:
		var l := InputBindings.label_for(m, pad, overrides, stick)
		if l != "" and not parts.has(l):
			parts.append(l)
	return " / ".join(parts)


## True when no member of the group has a changed slot on that device.
static func _on_defaults(members: Array, pad: bool, overrides: Dictionary) -> bool:
	var slot = overrides.get("pad" if pad else "keys", {})
	if not (slot is Dictionary):
		return true
	for m in members:
		var leader := String(InputSetup.FOLLOWS.get(m, {}).get("pad" if pad else "keys", ""))
		if slot.has(m) or (leader != "" and slot.has(leader)):
			return false
	return true


## The prompt line for what Interact would do: "<interact button>: enter the
## precinct". "" hides it. M4-8: the button follows the bindings.
static func prompt_text(action: String, pad: bool, overrides: Dictionary = {}) -> String:
	if action == "":
		return ""
	return "%s: %s" % [action_label("interact", pad, overrides), action]


## The Cyberdeck on the stats line (M3-7): "HACK" when off cooldown, else
## "HACK 3s" (whole seconds left, rounded up).
static func hack_text(p: Dictionary) -> String:
	var cd := int(p.get("cooldowns", {}).get("cyberdeck", 0))
	if cd <= 0:
		return "HACK"
	return "HACK %ds" % ceili(float(cd) / float(CombatData.FPS))


## The stats line (M4-17): weapon, hack, level, XP, credits. One line; the seed
## is on the pause menu's case line and in the case file, not here.
static func stats_text(p: Dictionary) -> String:
	return "%s   %s   LVL %d   XP %d   %d cr" % [
		"PULSE GUN" if p["weapon"] == "pulse" else "PLASMA KATANA", hack_text(p),
		p["level"], p["xp"], p["credits"]]


## M4-2: the bottom line: at most three prompts for what Clay is doing now.
## The full list is Settings > Controls.
const HINT_CONTEXTS := {"explore": ["sprint", "board", "pause"], "fight": ["attack", "dash", "swap_weapon"], "none": []}
const HINT_NAMES := {"sprint": "Sprint", "board": "Board", "pause": "Pause", "attack": "Attack", "dash": "Dash", "swap_weapon": "Swap"}


## "none" when quiet (a lesson or the beat card is up, Clay is down, the title
## is up), else "fight" with aggro, else "explore".
static func hint_context(aggro: bool, quiet: bool) -> String:
	if quiet:
		return "none"
	return "fight" if aggro else "explore"


## "Sprint LT   Board R3   Pause Start". has_case false drops "board".
static func hint_text(context: String, pad: bool, has_case: bool = true, overrides: Dictionary = {}) -> String:
	var parts: Array = []
	for id in HINT_CONTEXTS.get(context, []):
		if id == "board" and not has_case:
			continue
		parts.append("%s %s" % [HINT_NAMES[id], action_label(id, pad, overrides)])
	return "   ".join(parts)


static func _h(n: float) -> float:
	return ThemeDB.fallback_font.get_height(roundi(n))


## M4-2: every element's rectangle in logical pixels (ScreenFit) at text scale s
## on a logical screen of this size (M4-18; DESIGN by default), by name:
## "stats", "objective", "promise" (M3-14, its two lines' room), "toast" (four
## lines, no promise line above it), "card" (position only: BeatCard's top),
## "boss", "lesson" (its widest), "prompt", "hint", "center", "banner_name",
## "banner_line" (M4-18). At s == 1.0 every
## position but the objective's is the pre-M4-2 one, to the pixel; M4-17 took the
## seed line out of the stats and moved the objective up by one line. The top stack moves down as its
## lines grow; the bottom stack is built upward from the hint line.
static func layout(s: float, screen: Vector2 = ScreenFit.DESIGN) -> Dictionary:
	var sc := clampf(s, SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)
	var w := screen.x - 2.0 * MARGIN
	var d16 := _h(16 * sc) - _h(16)
	var out := {}
	out["stats"] = Rect2(MARGIN, 62.0, w, _h(16 * sc))
	out["objective"] = Rect2(MARGIN, 112.0 - _h(16) + d16, w, _h(16 * sc))
	out["promise"] = Rect2(MARGIN, PROMISE_TOP + 3.0 * d16, PROMISE_W, PROMISE_LINES * _h(PROMISE_SIZE * sc))
	out["toast"] = Rect2(MARGIN, TOAST_TOP + 3.0 * d16, minf(TOAST_W * sc, w), 4.0 * _h(TOAST_SIZE * sc))
	out["card"] = Rect2(0.0, BeatCard.TOP + 3.0 * d16 + 2.0 * (_h(TOAST_SIZE * sc) - _h(TOAST_SIZE)), 0.0, 0.0)
	out["boss"] = boss_rect(sc, screen)
	var hint_top := screen.y - 30.0 - (_h(HINT_SIZE * sc) - _h(HINT_SIZE))
	out["hint"] = Rect2(MARGIN, hint_top, w, _h(HINT_SIZE * sc))
	var prompt_top := hint_top - (PROMPT_BOTTOM - 30.0) - (_h(PROMPT_SIZE * sc) - _h(PROMPT_SIZE))
	out["prompt"] = Rect2(MARGIN, prompt_top, w, _h(PROMPT_SIZE * sc))
	var lh := _h(LESSON_SIZE * sc) + 16.0
	out["lesson"] = Rect2(MARGIN, prompt_top - 10.0 - lh, w, lh)
	out["center"] = Rect2(Vector2.ZERO, screen)
	var banner := banner_rects(screen)
	out["banner_name"] = banner[0]
	out["banner_line"] = banner[1]
	return out


## [name rect, line rect] (M4-18): BANNER_NAME_RECT and BANNER_LINE_RECT moved
## right by ScreenFit.shift_x(screen), so both stay on the screen's centre line.
static func banner_rects(screen: Vector2 = ScreenFit.DESIGN) -> Array:
	var dx := Vector2(ScreenFit.shift_x(screen), 0.0)
	return [Rect2(BANNER_NAME_RECT.position + dx, BANNER_NAME_RECT.size), Rect2(BANNER_LINE_RECT.position + dx, BANNER_LINE_RECT.size)]


## The logical screen changed (M4-18): store it and place everything again. A
## size under 1 px wide is ignored (a root off the tree has no size).
func set_screen(size: Vector2) -> void:
	if size.x < 1.0:
		return
	_screen = size
	set_text_scale(_scale)
	if _banner_name != null:
		var br := banner_rects(_screen)
		_banner_name.position = (br[0] as Rect2).position
		_banner_line.position = (br[1] as Rect2).position


## A built node's rectangle in logical pixels by name (tests): "banner_name",
## "banner_line", "boss".
func node_rect(name: String) -> Rect2:
	var c: Control = {"banner_name": _banner_name, "banner_line": _banner_line, "boss": _boss_root}.get(name)
	return Rect2(c.position, c.size) if c != null else Rect2()


func setup(orchestrator) -> void:
	game = orchestrator
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.color = Color(Palette.RED, 0.0)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_vignette)

	_hp_fill = _bar(root, Vector2(24, 24), Palette.RED)
	_hp_back = _hp_fill.get_parent()
	_st_fill = _bar(root, Vector2(24, 44), Palette.CYAN)
	_jam_tag = _label(root, Vector2(24 + BAR_W + 10, 39), 13, Palette.CYAN_DIM)
	_jam_tag.text = JAM_TAG
	_jam_tag.visible = false
	_stats = _label(root, Vector2(24, 62), 16, Color("#cfe9ff"))
	_objective = _label(root, (layout(1.0)["objective"] as Rect2).position, 16, Palette.GREEN)
	_promise = _label(root, Vector2(MARGIN, PROMISE_TOP), PROMISE_SIZE, Palette.QUEST)
	_promise.custom_minimum_size = Vector2(PROMISE_W, 0)
	_promise.size.x = PROMISE_W
	_promise.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_promise.clip_text = false
	_promise.visible = false
	_toast = _label(root, Vector2(MARGIN, TOAST_TOP), TOAST_SIZE, Color("#e8e8f0"))
	_toast.custom_minimum_size = Vector2(TOAST_W, 0)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _label(root, Vector2(MARGIN, 0), HINT_SIZE, Color("#7f8aa8"))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.offset_left = MARGIN
	_hint.offset_top = -30
	_pad = not Input.get_connected_joypads().is_empty()
	_hint.text = hint_text(_hint_context, _pad, _hint_case, bindings)
	Input.joy_connection_changed.connect(_on_joy_changed)
	_prompt = _label(root, Vector2.ZERO, PROMPT_SIZE, Palette.YELLOW)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.offset_top = -PROMPT_BOTTOM
	_prompt.offset_bottom = -PROMPT_BOTTOM + PROMPT_SIZE + 8
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_lesson(root)
	_banner_name = _banner_label(root, BANNER_NAME_RECT, BANNER_NAME_SIZE, Palette.PANEL_TEXT)
	_banner_line = _banner_label(root, BANNER_LINE_RECT, BANNER_LINE_SIZE, Palette.PANEL_DIM)
	_build_boss(root)
	_center = _label(root, Vector2.ZERO, 28, Color("#ffffff"))
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	set_text_scale(_scale)
	# M4-18: root fills the logical screen; a new window shape re-places the HUD.
	root.resized.connect(func() -> void: set_screen(root.size))
	set_screen(root.size)


## M4-2: the lesson strip, a CasePanel-look box with one line, over the prompt.
func _build_lesson(root: Control) -> void:
	_lesson = PanelContainer.new()
	_lesson.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Palette.PANEL_BACK, 0.88)
	box.border_color = Palette.PANEL_EDGE
	box.set_border_width_all(2)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	_lesson.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lesson.add_child(row)
	_lesson_row = row
	_lesson_mark = Label.new()
	_lesson_mark.text = ">"
	_lesson_mark.add_theme_color_override("font_color", Palette.CYAN)
	_lesson_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_lesson_mark)
	_lesson_label = Label.new()
	_lesson_label.add_theme_color_override("font_color", Palette.PANEL_TEXT)
	_lesson_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_lesson_label)
	_lesson.visible = false
	root.add_child(_lesson)


## M4-2: "" hides the strip. It appears and goes at once (no fade).
func set_lesson(text: String) -> void:
	if _lesson == null or (text == _lesson_label.text and _lesson.visible == (text != "")):
		return  # main calls this every frame
	_lesson_label.text = text
	_lesson.visible = text != ""
	_place_lesson()


func lesson_shown() -> String:
	return _lesson_label.text if _lesson != null and _lesson.visible else ""


## M4-2: the bottom line's context, set by main each frame.
## M4-8: the bindings every prompt names; the hint line follows at once.
func set_bindings(o: Dictionary) -> void:
	bindings = o.duplicate(true)
	if _hint != null:
		_hint.text = hint_text(_hint_context, _pad, _hint_case, bindings)


func set_hint_context(context: String, has_case: bool) -> void:
	if context == _hint_context and has_case == _hint_case:
		return
	_hint_context = context
	_hint_case = has_case
	if _hint != null:
		_hint.text = hint_text(_hint_context, _pad, _hint_case, bindings)


## M4-2: clamped to TEXT_SCALE_MIN..MAX; resizes every label and re-places them by layout(s).
func set_text_scale(s: float) -> void:
	_scale = clampf(s, SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)
	if _stats == null:
		return
	var L := layout(_scale, _screen)
	_font(_stats, 16)
	_stats.position = L["stats"].position
	_font(_objective, 16)
	_objective.position = L["objective"].position
	_font(_toast, TOAST_SIZE)
	_toast.custom_minimum_size = Vector2(L["toast"].size.x, 0)
	_toast.size.x = L["toast"].size.x
	_toast.position.y = toast_top(_promise != null and _promise.visible, _scale)
	# The bottom stack hangs from the bottom edge (the window may be taller than DESIGN).
	_font(_hint, HINT_SIZE)
	_hint.offset_top = L["hint"].position.y - _screen.y
	_hint.offset_bottom = _hint.offset_top + L["hint"].size.y
	_font(_prompt, PROMPT_SIZE)
	_prompt.offset_top = L["prompt"].position.y - _screen.y
	_prompt.offset_bottom = _prompt.offset_top + roundi(PROMPT_SIZE * _scale) + 8
	_font(_center, 28)
	_font(_lesson_mark, LESSON_SIZE)
	_lesson_row.add_theme_constant_override("separation", roundi(8 * _scale))
	_font(_lesson_label, LESSON_SIZE)
	_place_lesson()
	_place_boss()


func text_scale_now() -> float:
	return _scale


func _font(l: Label, base: int) -> void:
	l.add_theme_font_size_override("font_size", roundi(base * _scale))


func _place_lesson() -> void:
	if _lesson == null:
		return
	var r: Rect2 = layout(_scale, _screen)["lesson"]
	var font := ThemeDB.fallback_font
	var size := roundi(LESSON_SIZE * _scale)
	var tw := font.get_string_size("> " + _lesson_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 32.0
	var w := minf(tw, _screen.x - 2.0 * MARGIN)
	# Bottom-centre anchors, so a taller or wider window keeps it over the prompt.
	_lesson.anchor_left = 0.5
	_lesson.anchor_right = 0.5
	_lesson.anchor_top = 1.0
	_lesson.anchor_bottom = 1.0
	_lesson.custom_minimum_size = Vector2(w, r.size.y)
	_lesson.offset_left = -w * 0.5
	_lesson.offset_right = w * 0.5
	_lesson.offset_top = r.position.y - _screen.y
	_lesson.offset_bottom = r.position.y - _screen.y + r.size.y


## The lesson strip's rectangle in logical pixels (ScreenFit) now (tests).
func lesson_rect() -> Rect2:
	if _lesson == null:
		return Rect2()
	return Rect2(_screen.x * 0.5 + _lesson.offset_left, _screen.y + _lesson.offset_top, _lesson.offset_right - _lesson.offset_left, _lesson.offset_bottom - _lesson.offset_top)


## The top-left of a built label in logical pixels (ScreenFit) by name (tests): "stats",
## "objective", "toast", "hint", "prompt" (the last two hang from the bottom edge).
func label_pos(name: String) -> Vector2:
	match name:
		"hint":
			return Vector2(_hint.offset_left, _screen.y + _hint.offset_top)
		"prompt":
			return Vector2(_prompt.offset_left, _screen.y + _prompt.offset_top)
	var l: Label = {"stats": _stats, "objective": _objective, "toast": _toast}.get(name)
	return l.position if l != null else Vector2.ZERO


## A built label's font size by name (tests).
func label_font_size(name: String) -> int:
	var l: Label = {"stats": _stats, "objective": _objective, "toast": _toast, "hint": _hint, "prompt": _prompt, "lesson": _lesson_label}.get(name)
	return l.get_theme_font_size("font_size") if l != null else 0


## The whole boss block in logical pixels (ScreenFit): name, bar and pips. M4-18:
## it keeps its distance from the screen's centre line, so it moves right by
## ScreenFit.shift_x on a wider screen. M4-2: the bar
## stays at y 47 to 59 at every text scale; the name grows upward.
static func boss_rect(s: float = 1.0, screen: Vector2 = ScreenFit.DESIGN) -> Rect2:
	var top := BOSS_BAR_Y - (roundi(BOSS_NAME_SIZE * s) + 8.0)
	return Rect2(BOSS_X + ScreenFit.shift_x(screen), top, BOSS_W + 3.0 * (BOSS_PIP + BOSS_PIP_GAP) + BOSS_PIP_GAP, BOSS_BAR_Y + BOSS_BAR_H - top)


## M4-2: the boss name and pip numbers by the text scale; the bar never moves.
func _place_boss() -> void:
	if _boss_root == null:
		return
	var r := boss_rect(_scale, _screen)
	_boss_root.position = r.position
	_boss_root.size = r.size
	var bar_y := BOSS_BAR_Y - r.position.y
	_font(_boss_name, BOSS_NAME_SIZE)
	_boss_name.position = Vector2.ZERO
	(_boss_fill.get_parent() as Control).position = Vector2(0.0, bar_y)
	_font(_boss_guard, 12)
	for i in _boss_pips.size():
		var pip: ColorRect = _boss_pips[i]
		pip.position = Vector2(BOSS_W + BOSS_PIP_GAP + i * (BOSS_PIP + BOSS_PIP_GAP), bar_y - 1.0)
		var t: Label = _boss_pip_text[i]
		_font(t, 11)
		t.position = pip.position + Vector2(3.0, -(roundi(11 * _scale) + 6.0))


func _build_boss(root: Control) -> void:
	_boss_root = Control.new()
	_boss_root.position = Vector2(BOSS_X, BOSS_TOP)
	_boss_root.size = boss_rect().size
	_boss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_root.visible = false
	root.add_child(_boss_root)
	_boss_name = _label(_boss_root, Vector2.ZERO, BOSS_NAME_SIZE, Palette.PANEL_TEXT)
	_boss_fill = _bar(_boss_root, Vector2(0, BOSS_NAME_SIZE + 8.0), Palette.WARDEN_CORE)
	var back: ColorRect = _boss_fill.get_parent()
	back.size = Vector2(BOSS_W, BOSS_BAR_H)
	_boss_fill.size = Vector2(BOSS_W, BOSS_BAR_H)
	_boss_guard = _label(back, Vector2(BOSS_W * 0.5 - 34.0, -3.0), 12, Palette.PYLON_SHIELD)
	_boss_guard.text = "GUARDED"
	for i in 3:
		var pip := ColorRect.new()
		pip.position = Vector2(BOSS_W + BOSS_PIP_GAP + i * (BOSS_PIP + BOSS_PIP_GAP), BOSS_NAME_SIZE + 8.0 - 1.0)
		pip.size = Vector2(BOSS_PIP, BOSS_PIP)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_root.add_child(pip)
		_boss_pips.append(pip)
		var t := _label(_boss_root, pip.position + Vector2(3.0, -17.0), 11, Palette.PYLON_SHIELD)
		_boss_pip_text.append(t)


## view: CombatSystem.boss_view(); {} hides the bar.
func set_boss(view: Dictionary) -> void:
	if _boss_root == null:
		return
	_boss_root.visible = not view.is_empty()
	if view.is_empty():
		return
	_boss_name.text = String(view.get("name", ""))
	var frac := clampf(float(view.get("hp", 0.0)) / maxf(1.0, float(view.get("max_hp", 1.0))), 0.0, 1.0)
	_boss_fill.size.x = BOSS_W * frac
	_boss_guard.visible = float(view.get("guard", 1.0)) == 0.0
	var pylons: Array = view.get("pylons", [])
	for i in _boss_pips.size():
		var py: Dictionary = pylons[i] if i < pylons.size() else {}
		var alive := bool(py.get("alive", false))
		(_boss_pips[i] as ColorRect).color = Palette.PYLON_GLOW if alive else Color("#2a2d3a")
		var sh := int(py.get("shield", 0))
		(_boss_pip_text[i] as Label).text = str(sh) if alive and sh > 0 else ""


func boss_shown() -> bool:
	return _boss_root != null and _boss_root.visible


func _on_joy_changed(_device: int, _connected: bool) -> void:
	_pad = not Input.get_connected_joypads().is_empty()
	_hint.text = hint_text(_hint_context, _pad, _hint_case, bindings)


func _banner_label(root: Control, rect: Rect2, font_size: int, col: Color) -> Label:
	var l := _label(root, rect.position, font_size, col)
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.visible = false
	return l


## The place Clay just walked into, and one line under it ("" shows the name alone)
## (M3-15). hold keeps it up until the next banner (fixtures).
func banner(title: String, line: String = "", hold: bool = false) -> void:
	if _banner_name == null:
		return
	_banner_name.text = title
	_banner_line.text = line
	_banner_time = BANNER_SECONDS
	_banner_hold = hold
	_update_banner(0.0)


## [title, line], or ["", ""] when it is not showing (tests).
func banner_shown() -> Array:
	if _banner_name == null or not _banner_name.visible:
		return ["", ""]
	return [_banner_name.text, _banner_line.text if _banner_line.visible else ""]


func _update_banner(delta: float) -> void:
	if _banner_name == null:
		return
	if not _banner_hold:
		_banner_time = maxf(0.0, _banner_time - delta)
	var on := _banner_time > 0.0 and _banner_name.text != "" and not boss_shown()
	var a := 1.0
	if not reduced_motion and not _banner_hold:
		a = clampf(_banner_time / BANNER_FADE, 0.0, 1.0)
	_banner_name.visible = on
	_banner_line.visible = on and _banner_line.text != ""
	_banner_name.modulate.a = a
	_banner_line.modulate.a = a


func toast(text: String) -> void:
	_toast.text = text
	_toast_time = 4.0


## Seconds the current toast still has (M3-14: promise toasts wait for 0).
func toast_left() -> float:
	return _toast_time


## The promise line's text; "" when hidden (tests).
func promise_shown() -> String:
	return _promise.text if _promise != null and _promise.visible else ""


## "<step_tag>: <step text>", or "<step_tag>: <urgency word> <step text>" when
## Quests.urgency is not "". The promise is Quests.most_urgent; "" when none.
## Never a beat or a deadline number.
static func promise_text(slate: Dictionary, quests: Dictionary, beat: int) -> String:
	var id := Quests.most_urgent(slate, quests, beat)
	if id == "":
		return ""
	var q := Quests.quest(slate, id)
	var step := String(Quests.current_step(q, quests[id]).get("text", ""))
	var tag := CaseText.promise_word("step_tag")
	var u := Quests.urgency(q, beat)
	if u != "":
		return "%s: %s %s" % [tag, CaseText.promise_word(u), step]
	return "%s: %s" % [tag, step]


static func promise_font_size(scale: float) -> int:
	return roundi(PROMISE_SIZE * scale)


static func _promise_height(text: String, scale: float) -> float:
	var font := ThemeDB.fallback_font
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, PROMISE_W, promise_font_size(scale),
		-1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y


## The text as shown: whole when it wraps to PROMISE_LINES lines or fewer at
## PROMISE_W and this scale; otherwise whole words are dropped from the end until
## the text plus "…" fits.
static func promise_fit(text: String, scale: float) -> String:
	if text == "":
		return ""
	var room := PROMISE_LINES * ThemeDB.fallback_font.get_height(promise_font_size(scale)) + 0.5
	if _promise_height(text, scale) <= room:
		return text
	var words := text.split(" ", false)
	while words.size() > 1:
		words.remove_at(words.size() - 1)
		var cut := " ".join(words) + ELLIPSIS
		if _promise_height(cut, scale) <= room:
			return cut
	return ELLIPSIS


## Where the toast starts: TOAST_TOP with no promise line, else under the line's
## room (PROMISE_LINES lines at the scale) plus PROMISE_GAP.
static func toast_top(shown: bool, scale: float) -> float:
	var d := 3.0 * (_h(16 * scale) - _h(16))  # M4-2: the top stack moves down as its lines grow
	if not shown:
		return TOAST_TOP + d
	return PROMISE_TOP + d + PROMISE_LINES * ThemeDB.fallback_font.get_height(promise_font_size(scale)) + PROMISE_GAP


## action: what Interact does here ("enter the precinct", "leave") or "".
## M4-12: note is shown as it is when there is no action (a shut seller's
## line: not something Interact does, so no key in front).
func set_prompt(action: String, note: String = "") -> void:
	if _prompt != null:
		_prompt.text = prompt_line(action, note, _pad, bindings)


## The prompt label's text (M4-12): prompt_text(action, pad) when action != "",
## else the note as it is (no key in front).
static func prompt_line(action: String, note: String, pad: bool, overrides: Dictionary = {}) -> String:
	if action != "":
		return prompt_text(action, pad, overrides)
	return note


## The buy prompt's action (M4-12): the seller's "offer" line with its clamped
## price and Clay's credits.
static func vend_text(vendor_id: String, credits: int) -> String:
	return CaseText.vendor_line(vendor_id, "offer", {"price": CombatData.vendor_price(vendor_id), "credits": credits})


func prompt_shown() -> String:
	return _prompt.text if _prompt != null else ""


func hurt() -> void:
	_hurt_time = 0.35


func show_center(text: String) -> void:
	_center.text = text


func _process(delta: float) -> void:
	_update_banner(delta)
	if game == null:
		return
	var p: Dictionary = game.combat.player
	var hp_w := hp_bar_width(p["max_hp"])
	_hp_back.size.x = hp_w
	_hp_fill.size.x = hp_w * clampf(p["hp"] / p["max_hp"], 0.0, 1.0)
	_st_fill.size.x = BAR_W * clampf(p["stamina"] / p["max_stamina"], 0.0, 1.0)
	var jammed: bool = game.combat.is_jammed()
	_st_fill.color = stamina_color(p, jammed)
	_jam_tag.visible = jammed
	_stats.text = stats_text(p)
	var st = game.get_story()
	var open_line := String(game.finale_objective()) if game.has_method("finale_objective") else ""
	_objective.text = objective_text(st, open_line)
	_update_promise(st)
	if not toast_hold:
		_toast_time = maxf(0.0, _toast_time - delta)
	# M4-2: under reduced motion the toast holds full alpha, then goes at once.
	if reduced_motion:
		_toast.modulate.a = 1.0 if _toast_time > 0.0 else 0.0
	else:
		_toast.modulate.a = clampf(_toast_time, 0.0, 1.0)
	_hurt_time = maxf(0.0, _hurt_time - delta)
	_vignette.color.a = (VIGNETTE_PEAK_REDUCED if reduced_motion else VIGNETTE_PEAK) * (_hurt_time / 0.35)


## The promise line (M3-14): hidden with no case (the slice), with a story
## screen open, or with no active promise that has a step left.
func _update_promise(st) -> void:
	if _promise == null:
		return
	var scale := 1.0
	if game.has_method("text_scale"):
		scale = float(game.text_scale())
	var screen = game.get("story_screen")
	var line := ""
	if st != null and st.state != null and (screen == null or String(screen) == ""):
		line = promise_fit(promise_text(st.quest_slate, st.quests, int(st.state.beat)), scale)
	if scale != _promise_scale:
		_promise_scale = scale
		_promise.add_theme_font_size_override("font_size", promise_font_size(scale))
		_promise.position.y = layout(scale)["promise"].position.y
	_promise.text = line
	_promise.visible = line != ""
	_toast.position.y = toast_top(line != "", scale)


## The case line (M2-8): the beat's objective (CaseText) and the evidence
## count; "Case closed." once the accusation is made. The slice keeps its line.
## finale_line (M4-14): shown instead of "Case closed." while the aperture is
## still open; "" keeps today's line. Ignored unless the case is closed.
static func objective_text(st, finale_line: String = "") -> String:
	if st == null:
		return ""
	if st.state == null:
		return "Case: the murder of Dr. Elara Voss   Evidence %d/%d" % [st.collected_count(), st.evidence.size()]
	if st.is_case_closed():
		return finale_line if finale_line != "" else "Case closed."
	var goal := String(CaseText.beat(String(BeatSheet.beat(st.state.beat)["id"]))["objective"])
	return "%s   Evidence %d/%d" % [goal, st.collected_count(), st.evidence.size()]


func _bar(root: Control, pos: Vector2, col: Color) -> ColorRect:
	var back := ColorRect.new()
	back.position = pos
	back.size = Vector2(BAR_W, 12)
	back.color = Color("#10141f")
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)
	var fill := ColorRect.new()
	fill.size = Vector2(BAR_W, 12)
	fill.color = col
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	return fill


func _label(root: Control, pos: Vector2, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l


## Whether the JAMMED tag shows (tests).
func jam_shown() -> bool:
	return _jam_tag != null and _jam_tag.visible


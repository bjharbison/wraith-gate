class_name Hud
extends CanvasLayer
## Render-only HUD. Reads state; never mutates game data.

var game  # untyped on purpose: duck-typed access to the orchestrator

var _hp_fill: ColorRect
var _hp_back: ColorRect
var _st_fill: ColorRect
var _stats: Label
var _objective: Label
var _toast: Label
var _center: Label
var _hint: Label
var _prompt: Label
var _vignette: ColorRect
var _toast_time := 0.0
var _hurt_time := 0.0

const BAR_W := 260.0
## Layout is authored for 1280x800 (Steam Deck); canvas_items stretch scales it up.
const MARGIN := 24.0
const HINT_SIZE := 13
const TOAST_TOP := 140.0
const TOAST_SIZE := 15
const TOAST_W := 560.0
## Stamina bar (M1-14): yellow while Clay sprints, dim cyan while sprint is locked.
const STAMINA_SPRINT := Palette.YELLOW
const STAMINA_SPENT_ALPHA := 0.45
## Door prompt (M1-9): one line centred above the hint bar.
const PROMPT_SIZE := 18
const PROMPT_BOTTOM := 64.0  # px from the bottom edge to the prompt's top

var _pad := false


## The health bar grows with Clay's max hp: 260 px at 100, 390 px at 300.
static func hp_bar_width(max_hp: float) -> float:
	return BAR_W * (0.75 + 0.25 * max_hp / float(CombatData.PLAYER["max_hp"]))


## Reads with get() so an older player dictionary still draws.
static func stamina_color(p: Dictionary) -> Color:
	if bool(p.get("sprint_lock", false)):
		return Color(Palette.CYAN, STAMINA_SPENT_ALPHA)
	if bool(p.get("sprinting", false)):
		return STAMINA_SPRINT
	return Palette.CYAN


## The prompt line for what Interact would do: "E: enter the precinct" /
## "B: leave". "" hides it.
static func prompt_text(action: String, pad: bool) -> String:
	if action == "":
		return ""
	return "%s: %s" % ["B" if pad else "E", action]


## The Cyberdeck on the stats line (M3-7): "HACK" when off cooldown, else
## "HACK 3s" (whole seconds left, rounded up).
static func hack_text(p: Dictionary) -> String:
	var cd := int(p.get("cooldowns", {}).get("cyberdeck", 0))
	if cd <= 0:
		return "HACK"
	return "HACK %ds" % ceili(float(cd) / float(CombatData.FPS))


## Control hints for the bottom line: controller names when a pad is connected.
static func hint_text(pad: bool) -> String:
	if pad:
		return "Move L-stick / D-pad   Sprint LT   Attack X / RT   Dash A   Swap Y   Hack LB   Interact B   Zoom R-stick   Board R3   Pause Start   Save Back"
	return "Move WASD   Sprint Ctrl   Attack J / click   Dash Space   Swap Q   Hack K   Interact E   Zoom wheel   Board Tab   Save F5   Load F9   Pause Esc"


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
	_stats = _label(root, Vector2(24, 62), 16, Color("#cfe9ff"))
	_objective = _label(root, Vector2(24, 112), 16, Palette.GREEN)
	_toast = _label(root, Vector2(MARGIN, TOAST_TOP), TOAST_SIZE, Color("#e8e8f0"))
	_toast.custom_minimum_size = Vector2(TOAST_W, 0)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _label(root, Vector2(MARGIN, 0), HINT_SIZE, Color("#7f8aa8"))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.offset_left = MARGIN
	_hint.offset_top = -30
	_pad = not Input.get_connected_joypads().is_empty()
	_hint.text = hint_text(_pad)
	Input.joy_connection_changed.connect(_on_joy_changed)
	_prompt = _label(root, Vector2.ZERO, PROMPT_SIZE, Palette.YELLOW)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.offset_top = -PROMPT_BOTTOM
	_prompt.offset_bottom = -PROMPT_BOTTOM + PROMPT_SIZE + 8
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center = _label(root, Vector2.ZERO, 28, Color("#ffffff"))
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _on_joy_changed(_device: int, _connected: bool) -> void:
	_pad = not Input.get_connected_joypads().is_empty()
	_hint.text = hint_text(_pad)


func toast(text: String) -> void:
	_toast.text = text
	_toast_time = 4.0


## action: what Interact does here ("enter the precinct", "leave") or "".
func set_prompt(action: String) -> void:
	if _prompt != null:
		_prompt.text = prompt_text(action, _pad)


func prompt_shown() -> String:
	return _prompt.text if _prompt != null else ""


func hurt() -> void:
	_hurt_time = 0.35


func show_center(text: String) -> void:
	_center.text = text


func _process(delta: float) -> void:
	if game == null:
		return
	var p: Dictionary = game.combat.player
	var hp_w := hp_bar_width(p["max_hp"])
	_hp_back.size.x = hp_w
	_hp_fill.size.x = hp_w * clampf(p["hp"] / p["max_hp"], 0.0, 1.0)
	_st_fill.size.x = BAR_W * clampf(p["stamina"] / p["max_stamina"], 0.0, 1.0)
	_st_fill.color = stamina_color(p)
	_stats.text = "%s   %s   LVL %d   XP %d   %d cr\nSeed %s" % [
		"PULSE GUN" if p["weapon"] == "pulse" else "PLASMA KATANA", hack_text(p),
		p["level"], p["xp"], p["credits"], game.seed_text]
	var st = game.get_story()
	_objective.text = objective_text(st)
	_toast_time = maxf(0.0, _toast_time - delta)
	_toast.modulate.a = clampf(_toast_time, 0.0, 1.0)
	_hurt_time = maxf(0.0, _hurt_time - delta)
	_vignette.color.a = 0.35 * (_hurt_time / 0.35)


## The case line (M2-8): the beat's objective (CaseText) and the evidence
## count; "Case closed." once the accusation is made. The slice keeps its line.
static func objective_text(st) -> String:
	if st == null:
		return ""
	if st.state == null:
		return "Case: the murder of Dr. Elara Voss   Evidence %d/%d" % [st.collected_count(), st.evidence.size()]
	if st.is_case_closed():
		return "Case closed."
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

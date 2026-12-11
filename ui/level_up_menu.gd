class_name LevelUpMenu
extends Control
## The level-up choice (M3-8): three perk cards side by side, pick one, it
## sticks. Emits chosen(slot); it never touches the simulation. main.gd passes
## the slot to CombatSystem as the "pick" input on the next tick. Cannot be
## cancelled. Built like PauseMenu: constants at the top, ui_* actions in
## _unhandled_input, MOUSE_FILTER_IGNORE. Layout authored for 1280x800.

signal chosen(slot: int)  # 1-based slot in the offer

const MARGIN := 24.0
const CARD_W := 340.0
const CARD_GAP := 24.0
const CARD_PAD := 18.0
const CARD_MIN_H := 250.0
const BORDER := 3.0
const TITLE_SIZE := 34
const SUB_SIZE := 18
const LABEL_SIZE := 24
const TEXT_SIZE := 17
const EFFECT_SIZE := 17
const RANK_SIZE := 15
const FOOTER_SIZE := 15
const GAP := 10.0
const SECTION_GAP := 22.0
const SUBTITLE := "Pick one. It sticks."
const MARKER := "> "
const TEXT_COLOR := Color("#cfe9ff")
const DIM_COLOR := Color("#7f8aa8")
const CARD_BG := Color(0.03, 0.06, 0.1, 0.92)
const EDGE := Color("#2c3a5e")

var index := 0
var suspended := false  # main sets this while the pause menu is over the offer
var health_steps := 0  # the health option, so a Max HP card shows real numbers
var _offer: Array = []
var _choices: Array = []
var _level := 2
var _scale := 1.0
var _pad := false
var _title: Label
var _sub: Label
var _row: HBoxContainer
var _footer: Label
var _cards: Array = []  # [{panel, style, label, text, effect, rank}]


## {label, text, effect, rank} for the card of perk_id, picked after choices.
## effect comes from CombatData.player_stats before and after, never a hand string.
static func card_text(perk_id: String, choices: Array, health_steps: int = 0) -> Dictionary:
	var P: Dictionary = CombatData.PERKS.get(perk_id, {})
	if P.is_empty():
		return {"label": perk_id, "text": "", "effect": "", "rank": ""}
	var key := CombatData.perk_stat_key(perk_id)
	var before := CombatData.player_stats(choices, health_steps)
	var after_choices := choices.duplicate()
	after_choices.append(perk_id)
	var after := CombatData.player_stats(after_choices, health_steps)
	var effect := "%s %s -> %s" % [CharacterSheet.stat_name(key),
		CharacterSheet.stat_text(key, before[key]), CharacterSheet.stat_text(key, after[key])]
	var rank := mini(CombatData.perk_count(choices, perk_id) + 1, int(P["max"]))
	return {"label": String(P["label"]), "text": String(P["text"]), "effect": effect, "rank": "%d / %d" % [rank, int(P["max"])]}


static func title_text(level: int) -> String:
	return "LEVEL %d" % level


static func footer_text(pad: bool) -> String:
	if pad:
		return "D-pad  choose   A  take it"
	return "Arrows  choose   Enter  take it"


static func card_width(_text_scale: float = 1.0) -> float:
	return CARD_W


## The whole layout's size at a text scale (tests): three cards at the
## tallest card's height, title, sub-line, footer.
static func layout_size(offer: Array, choices: Array, text_scale: float = 1.0) -> Vector2:
	var font := ThemeDB.fallback_font
	var inner := CARD_W - 2.0 * CARD_PAD
	var card_h := 0.0
	for id in offer:
		var t := card_text(String(id), choices)
		var h := 2.0 * CARD_PAD + 3.0 * GAP
		h += font.get_multiline_string_size(MARKER + String(t["label"]), HORIZONTAL_ALIGNMENT_LEFT, inner, _sz(LABEL_SIZE, text_scale)).y
		h += font.get_multiline_string_size(String(t["text"]), HORIZONTAL_ALIGNMENT_LEFT, inner, _sz(TEXT_SIZE, text_scale)).y
		h += font.get_multiline_string_size(String(t["effect"]), HORIZONTAL_ALIGNMENT_LEFT, inner, _sz(EFFECT_SIZE, text_scale)).y
		h += font.get_height(_sz(RANK_SIZE, text_scale))
		card_h = maxf(card_h, maxf(h, CARD_MIN_H))
	var n := offer.size()
	var w := n * CARD_W + maxf(0.0, n - 1) * CARD_GAP
	for pad in [false, true]:
		w = maxf(w, font.get_string_size(footer_text(pad), HORIZONTAL_ALIGNMENT_LEFT, -1, _sz(FOOTER_SIZE, text_scale)).x)
	w = maxf(w, font.get_string_size(title_text(6), HORIZONTAL_ALIGNMENT_LEFT, -1, _sz(TITLE_SIZE, text_scale)).x)
	var h := font.get_height(_sz(TITLE_SIZE, text_scale)) + GAP + font.get_height(_sz(SUB_SIZE, text_scale)) \
		+ SECTION_GAP + card_h + SECTION_GAP + font.get_height(_sz(FOOTER_SIZE, text_scale))
	return Vector2(w, h)


static func _sz(base: int, text_scale: float) -> int:
	return roundi(base * text_scale)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.0, 0.0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", int(GAP))
	center.add_child(col)
	_title = _label(col, "", TITLE_SIZE, Color.WHITE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub = _label(col, SUBTITLE, SUB_SIZE, DIM_COLOR)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spacer(col)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", int(CARD_GAP))
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_row)
	for i in CombatData.OFFER_SIZE:
		_cards.append(_make_card())
	_spacer(col)
	_footer = _label(col, "", FOOTER_SIZE, DIM_COLOR)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _make_card() -> Dictionary:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(CARD_W, CARD_MIN_H)
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.set_border_width_all(int(BORDER))
	style.border_color = EDGE
	style.set_content_margin_all(CARD_PAD)
	panel.add_theme_stylebox_override("panel", style)
	_row.add_child(panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", int(GAP))
	panel.add_child(box)
	var label := _label(box, "", LABEL_SIZE, Color.WHITE)
	var text := _label(box, "", TEXT_SIZE, TEXT_COLOR)
	var effect := _label(box, "", EFFECT_SIZE, Palette.CYAN)
	var rank := _label(box, "", RANK_SIZE, DIM_COLOR)
	for l in [label, text, effect]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(CARD_W - 2.0 * CARD_PAD, 0)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return {"panel": panel, "style": style, "label": label, "text": text, "effect": effect, "rank": rank}


## level: the level being chosen for; offer: perk ids; choices: picks so far.
func open(level: int, offer: Array, choices: Array, text_scale: float = 1.0) -> void:
	_level = level
	_offer = offer.duplicate()
	_choices = choices.duplicate()
	_scale = text_scale
	_pad = not Input.get_connected_joypads().is_empty()
	index = clampi(index, 0, maxi(0, _offer.size() - 1)) if visible else 0
	visible = true
	_refresh()


func close() -> void:
	visible = false
	suspended = false


func is_open() -> bool:
	return visible


func select(i: int) -> void:
	if _offer.is_empty():
		return
	index = posmod(i, _offer.size())
	_refresh()


func handle_action(action: String) -> void:
	if not visible or _offer.is_empty():
		return
	match action:
		"left", "up":
			index = posmod(index - 1, _offer.size())
		"right", "down":
			index = posmod(index + 1, _offer.size())
		"accept":
			chosen.emit(index + 1)
		# "cancel": the offer cannot be dismissed
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or suspended:
		return
	for pair in [["ui_left", "left"], ["ui_right", "right"], ["ui_up", "up"], ["ui_down", "down"], ["ui_accept", "accept"]]:
		if event.is_action_pressed(pair[0], true):
			handle_action(pair[1])
			get_viewport().set_input_as_handled()
			return


func _refresh() -> void:
	_title.text = title_text(_level)
	_footer.text = footer_text(_pad)
	for l in [_title, _sub, _footer]:
		_rescale(l)
	for i in _cards.size():
		var c: Dictionary = _cards[i]
		var shown := i < _offer.size()
		c["panel"].visible = shown
		if not shown:
			continue
		var t := card_text(String(_offer[i]), _choices, health_steps)
		var selected := i == index
		c["label"].text = (MARKER if selected else "") + String(t["label"])
		c["text"].text = String(t["text"])
		c["effect"].text = String(t["effect"])
		c["rank"].text = "Rank %s" % t["rank"]
		c["style"].border_color = Palette.CYAN if selected else EDGE
		c["label"].add_theme_color_override("font_color", Palette.CYAN if selected else Color.WHITE)
		c["panel"].modulate = Color.WHITE if selected else Color(0.82, 0.82, 0.86)
		for k in ["label", "text", "effect", "rank"]:
			_rescale(c[k])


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


## The cards' panels (tests and fixtures).
func card_panels() -> Array:
	var out: Array = []
	for c in _cards:
		out.append(c["panel"])
	return out

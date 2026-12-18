class_name CasePanel
extends Control
## The framed panel every story screen uses (M2-5; spec docs/specs/M2-5.md
## 3.3): the examine view now, then dialogue (M2-4), interviews (M2-7), the
## board (M2-6) and the accusation (M2-8). Built in code like PauseMenu, lives
## on main's menu CanvasLayer, hidden until shown. Controller-first: ui_* moves
## and confirms, Interact closes a panel with no list (the button that opened
## it). Holds no story state: it shows content and emits what was pressed.

signal accepted(index: int)   # ui_accept; index is the cursor row, -1 when the panel has no list
signal cancelled              # ui_cancel
signal moved(index: int)      # cursor moved (ui_up / ui_down)
signal turned(dir: int)       # ui_left -1 / ui_right +1 (pages; M2-6)
## M4-3: once per press on an open panel: "move", "accept" or "cancel" (AudioDirector.ui).
## handle_action emits it first; a subclass emits it for the presses it does not hand to super.
signal feedback(kind: String)

const WIDTH := 880.0
const MARGIN := 24.0
const TITLE_SIZE := 26
const BODY_SIZE := 20
const ROW_SIZE := 20
const TAG_SIZE := 15
const FOOTER_SIZE := 15
const MAX_ROWS := 9          # rows visible at once; the list scrolls to keep the cursor in view
const MAX_ROWS_TALL := 12    # a content that asks for it with "max_rows" (M4-11: the case file)
const BODY_MAX_LINES := 8    # a longer body scrolls inside the panel, never off the screen (6 until M2-3)
const LINE_GAP := 3          # between wrapped body lines; the label is given the same number (M2-3)
const PAD := 20.0            # inside the frame
const GAP := 8.0
const ROW_GAP := 2.0
const EDGE := 2
const SCREEN := Vector2(1280, 800)  # authored for the Steam Deck, like the HUD and PauseMenu

const RING_SIZE := 14.0     # M2-11: the Story-mode hint ring, at text scale 1
const RING_GAP := 6.0

const PAD_LABELS := {"accept": "A", "cancel": "B", "turn": "Left / Right", "move": "Up / Down"}
const KEY_LABELS := {"accept": "Enter", "cancel": "Esc", "turn": "Left / Right", "move": "Up / Down"}

var index := 0
var _content := {}
var _rows: Array = []
var _scale := 1.0
var _pad := false
var _top := 0  # first visible row

var _frame: PanelContainer
var _tag: Label
var _title: Label
var _body: Label
var _body_scroll: ScrollContainer
var _list: VBoxContainer
var _footer: Label
var _title_ring: HintRing   # M2-11: before the title when content["title_mark"]
var _hint_box: HBoxContainer  # M2-11: the hint line above the footer (content["hint_line"])
var _hint_ring: HintRing
var _hint_label: Label


## The Story-mode hint mark (M2-11): a small ring in Palette.HINT. It never
## pulses, so reduced motion needs nothing more.
class HintRing extends Control:
	var scale_by := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func set_scale_by(s: float) -> void:
		scale_by = s
		var d := RING_SIZE * s
		custom_minimum_size = Vector2(d, d)
		queue_redraw()

	func _draw() -> void:
		var d := RING_SIZE * scale_by
		draw_arc(Vector2(d, d) * 0.5, d * 0.5 - 2.0 * scale_by, 0.0, TAU, 24, Palette.HINT, 2.5 * scale_by, true)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.0, 0.0, 0.35)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_frame = PanelContainer.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Palette.PANEL_BACK, 0.88)
	box.border_color = Palette.PANEL_EDGE
	box.set_border_width_all(EDGE)
	box.set_content_margin_all(PAD)
	_frame.add_theme_stylebox_override("panel", box)
	center.add_child(_frame)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", int(GAP))
	_frame.add_child(col)
	_tag = _label(col, TAG_SIZE, Palette.PANEL_DIM)
	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_theme_constant_override("separation", int(RING_GAP))
	col.add_child(title_row)
	_title_ring = HintRing.new()
	_title_ring.visible = false
	title_row.add_child(_title_ring)
	_title = _label(title_row, TITLE_SIZE, Palette.PANEL_TEXT)
	_body_scroll = ScrollContainer.new()
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_body_scroll)
	_body = _label(_body_scroll, BODY_SIZE, Palette.PANEL_TEXT)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_constant_override("line_spacing", LINE_GAP)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list = VBoxContainer.new()
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", int(ROW_GAP))
	col.add_child(_list)
	_hint_box = HBoxContainer.new()
	_hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_box.add_theme_constant_override("separation", int(RING_GAP))
	_hint_box.visible = false
	col.add_child(_hint_box)
	_hint_ring = HintRing.new()
	_hint_box.add_child(_hint_ring)
	_hint_label = _label(_hint_box, FOOTER_SIZE, Palette.HINT)
	_footer = _label(col, FOOTER_SIZE, Palette.PANEL_DIM)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if Engine.get_main_loop() != null and not Input.joy_connection_changed.is_connected(_on_joy):
		Input.joy_connection_changed.connect(_on_joy)


## content: {"tag", "title", "body", "rows": [String] or [{"text", "header", "dim", "mark"}],
##  "hints": [[action, label], ...]} with action "accept", "cancel", "turn" or "move",
##  and optionally "max_rows" (rows visible at once, default MAX_ROWS; M2-7).
##  M2-11 (Story-mode hints): a row's "mark" draws the hint ring before it,
##  "title_mark" draws it before the title, "hint_line" shows one line in
##  Palette.HINT above the footer.
func show_panel(content: Dictionary, text_scale: float = 1.0) -> void:
	_content = content.duplicate(true)
	_scale = clampf(text_scale, SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)
	_pad = not Input.get_connected_joypads().is_empty()
	_rows = normalize_rows(_content.get("rows", []))
	index = next_row(_rows, -1, 1) if not _rows.is_empty() else 0
	_top = 0
	visible = true
	_layout()


func hide_panel() -> void:
	visible = false


func is_open() -> bool:
	return visible


func set_rows(rows: Array, keep_index: bool = true) -> void:
	_rows = normalize_rows(rows)
	if _rows.is_empty():
		index = 0
	elif not keep_index or index >= _rows.size() or bool(_rows[index]["header"]):
		index = next_row(_rows, -1 if not keep_index else index - 1, 1)
	_layout()


## Puts the cursor on row i (a header moves it to the next row) and redraws
## (M2-6: the board returns to the row it left).
func select_row(i: int) -> void:
	if _rows.is_empty():
		return
	index = clampi(i, 0, _rows.size() - 1)
	if bool(_rows[index]["header"]):
		index = next_row(_rows, index, 1)
	_keep_in_view()
	_footer.text = footer_text()
	_refresh_rows()


## A one-off line in front of the footer's hints until the next redraw or cursor
## move (M2-6: "Pinned as means against Marcus Kade").
func set_note(text: String) -> void:
	_footer.text = footer_text() if text == "" else "%s      %s" % [text, footer_text()]


## What the footer shows now (tests).
func footer_shown() -> String:
	return _footer.text


## M2-11 (tests): the hint line shown now ("" when none), the rows that carry
## the ring, and whether the title does.
func hint_line_shown() -> String:
	return _hint_label.text if _hint_box.visible else ""


func marked_rows() -> Array:
	var out: Array = []
	for i in _rows.size():
		if bool(_rows[i]["mark"]):
			out.append(i)
	return out


func title_marked() -> bool:
	return _title_ring.visible


## "up", "down", "left", "right", "accept", "cancel"; the input handler and the tests call this.
## M4-3: the feedback kind of a press ("" for none).
static func feedback_kind(action: String) -> String:
	match action.trim_prefix("ui_"):
		"up", "down", "left", "right":
			return "move"
		"accept":
			return "accept"
		"cancel":
			return "cancel"
	return ""


## M4-3: emits feedback for one press (subclasses call it for what they keep from super).
func give_feedback(action: String) -> void:
	var k := feedback_kind(action)
	if k != "":
		feedback.emit(k)


func handle_action(action: String) -> void:
	give_feedback(action)
	match action:
		"up", "down":
			if _rows.is_empty():
				# No list: Up and Down read on through a body longer than its box.
				if body_overflows():
					var step := roundi(ThemeDB.fallback_font.get_height(roundi(BODY_SIZE * _scale)) + LINE_GAP)
					_body_scroll.scroll_vertical = maxi(0, _body_scroll.scroll_vertical + (-step if action == "up" else step))
				return
			var to := next_row(_rows, index, -1 if action == "up" else 1)
			if to != index:
				index = to
				_keep_in_view()
				_refresh_rows()
				_footer.text = footer_text()
			moved.emit(index)
		"left":
			turned.emit(-1)
		"right":
			turned.emit(1)
		"accept":
			accepted.emit(index if not _rows.is_empty() else -1)
		"cancel":
			cancelled.emit()


## What the footer shows now: the scroll mark (when the list scrolls, or a body
## with no list runs past its box), then the hints.
func footer_text() -> String:
	var mark := scroll_mark()
	if mark == "" and _rows.is_empty() and body_overflows():
		mark = "Up / Down  Read on"
	var hints := hint_text(_content.get("hints", []), _pad)
	return hints if mark == "" else "%s      %s" % [mark, hints]


## "1-8 of 20" while the list holds more rows than it shows, else "" (M2-7).
func scroll_mark() -> String:
	var shown := visible_rows(_content)
	if _rows.size() <= shown:
		return ""
	return "%d-%d of %d" % [_top + 1, mini(_rows.size(), _top + shown), _rows.size()]


## Rows visible at once for this content.
static func visible_rows(content: Dictionary) -> int:
	return clampi(int(content.get("max_rows", MAX_ROWS)), 1, MAX_ROWS_TALL)


static func hint_text(hints: Array, pad: bool) -> String:
	var parts: Array = []
	for h in hints:
		if not (h is Array) or h.size() < 2:
			continue
		var names: Dictionary = PAD_LABELS if pad else KEY_LABELS
		parts.append("%s  %s" % [names.get(String(h[0]), String(h[0])), String(h[1])])
	return "   ".join(parts)


## The next selectable row from `from` in direction dir, skipping headers and
## wrapping. from itself when nothing else can be selected.
static func next_row(rows: Array, from: int, dir: int) -> int:
	var n := rows.size()
	if n == 0:
		return 0
	var step := 1 if dir >= 0 else -1
	var i := from
	for k in n:
		i = posmod(i + step, n)
		if not _is_header(rows[i]):
			return i
	return clampi(from, 0, n - 1)


static func normalize_rows(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		if r is Dictionary:
			out.append({"text": String(r.get("text", "")), "header": bool(r.get("header", false)),
				"dim": bool(r.get("dim", false)), "mark": bool(r.get("mark", false))})
		else:
			out.append({"text": String(r), "header": false, "dim": false, "mark": false})
	return out


static func _is_header(r) -> bool:
	return r is Dictionary and bool(r.get("header", false))


## The frame's size for this content (font metrics only, no window needed).
## The list is capped at MAX_ROWS and the body at BODY_MAX_LINES and at what
## the screen leaves; both scroll.
static func panel_size(content: Dictionary, text_scale: float, pad: bool) -> Vector2:
	var s := clampf(text_scale, SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)
	var w := panel_width(s)
	var h := _fixed_height(content, s)
	var body := String(content.get("body", ""))
	if body != "":
		h += GAP + body_height(content, s)
	return Vector2(w, h)


static func panel_width(s: float) -> float:
	return minf(WIDTH * s, SCREEN.x - 2.0 * MARGIN)


## Everything but the body.
static func _fixed_height(content: Dictionary, s: float) -> float:
	var font := ThemeDB.fallback_font
	var h := 2.0 * PAD
	if String(content.get("tag", "")) != "":
		h += font.get_height(roundi(TAG_SIZE * s)) + GAP
	h += font.get_height(roundi(TITLE_SIZE * s))
	var rows: Array = content.get("rows", [])
	if not rows.is_empty():
		var shown := mini(rows.size(), visible_rows(content))
		h += GAP + shown * font.get_height(roundi(ROW_SIZE * s)) + (shown - 1) * ROW_GAP
	if String(content.get("hint_line", "")) != "":
		h += GAP + maxf(font.get_height(roundi(FOOTER_SIZE * s)), RING_SIZE * s)
	h += GAP + font.get_height(roundi(FOOTER_SIZE * s))
	return h


## The body's box: its wrapped height, at most BODY_MAX_LINES lines and at
## most what the screen leaves after the rest of the panel.
static func body_height(content: Dictionary, s: float) -> float:
	var body := String(content.get("body", ""))
	if body == "":
		return 0.0
	var font := ThemeDB.fallback_font
	var size := roundi(BODY_SIZE * s)
	var inner := panel_width(s) - 2.0 * PAD
	var room := SCREEN.y - 2.0 * MARGIN - _fixed_height(content, s) - GAP
	var cap := BODY_MAX_LINES * font.get_height(size) + (BODY_MAX_LINES - 1) * LINE_GAP
	return maxf(0.0, minf(text_height(body, inner, size), minf(cap, room)))


## The height a wrapped body takes in the label: its lines plus LINE_GAP between
## them. Until M2-3 the gap was left out, so the last line of any body of four
## lines or more was cut by the box.
static func text_height(text: String, inner: float, size: int) -> float:
	if text == "":
		return 0.0
	var font := ThemeDB.fallback_font
	var h := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, inner, size).y
	var lines := maxi(1, roundi(h / font.get_height(size)))
	return h + (lines - 1) * LINE_GAP


## True when the whole body shows without scrolling at this text scale.
static func body_fits(content: Dictionary, text_scale: float) -> bool:
	var s := clampf(text_scale, SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)
	var full := text_height(String(content.get("body", "")), panel_width(s) - 2.0 * PAD, roundi(BODY_SIZE * s))
	return full <= body_height(content, s) + 0.5


## The shown body is longer than its box (it scrolls).
func body_overflows() -> bool:
	return String(_content.get("body", "")) != "" and not body_fits(_content, _scale)


func _layout() -> void:
	var s := _scale
	var size_now := panel_size(_content, s, _pad)
	_frame.custom_minimum_size = Vector2(size_now.x, 0)
	_size(_tag, TAG_SIZE)
	_size(_title, TITLE_SIZE)
	_size(_body, BODY_SIZE)
	_size(_footer, FOOTER_SIZE)
	_tag.text = String(_content.get("tag", ""))
	_tag.visible = _tag.text != ""
	_title.text = String(_content.get("title", ""))
	_title_ring.visible = bool(_content.get("title_mark", false))
	_title_ring.set_scale_by(s)
	_size(_hint_label, FOOTER_SIZE)
	_hint_label.text = String(_content.get("hint_line", ""))
	_hint_box.visible = _hint_label.text != ""
	_hint_ring.set_scale_by(s)
	_body.text = String(_content.get("body", ""))
	_body_scroll.visible = _body.text != ""
	var inner := size_now.x - 2.0 * PAD
	_body.custom_minimum_size = Vector2(inner, 0)
	var box_h := body_height(_content, s)
	var full := text_height(_body.text, inner, roundi(BODY_SIZE * s))
	# A body that fits shows no scroll bar; a longer one scrolls inside the frame.
	_body_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if full <= box_h + 0.5 \
		else ScrollContainer.SCROLL_MODE_AUTO
	_body_scroll.custom_minimum_size = Vector2(inner, box_h)
	_body_scroll.scroll_vertical = 0
	_keep_in_view()
	_footer.text = footer_text()
	_refresh_rows()


func _refresh_rows() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_list.visible = not _rows.is_empty()
	var end := mini(_rows.size(), _top + visible_rows(_content))
	for i in range(_top, end):
		var r: Dictionary = _rows[i]
		var col := Palette.PANEL_TEXT
		if r["header"] or r["dim"]:
			col = Palette.PANEL_DIM
		if i == index and not r["header"]:
			col = Palette.CYAN
		var mark := "> " if i == index and not r["header"] else "  "
		var parent: Control = _list
		if r["mark"]:
			# The ring stands where the indent was, so the text barely moves.
			mark = "> " if i == index else " "
			var line := HBoxContainer.new()
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_theme_constant_override("separation", 0)
			_list.add_child(line)
			var ring := HintRing.new()
			ring.set_scale_by(_scale)
			line.add_child(ring)
			parent = line
		var l := _label(parent, ROW_SIZE, col)
		_size(l, ROW_SIZE)
		l.text = (mark if not r["header"] else "") + String(r["text"])


func _keep_in_view() -> void:
	if index < _top:
		_top = index
	elif index >= _top + visible_rows(_content):
		_top = index - visible_rows(_content) + 1
	_top = clampi(_top, 0, maxi(0, _rows.size() - visible_rows(_content)))


func _on_joy(_device: int, _connected: bool) -> void:
	_pad = not Input.get_connected_joypads().is_empty()
	if visible:
		_footer.text = footer_text()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if (pad or event is InputEventKey) and pad != _pad and event.is_pressed():
		_pad = pad
		_footer.text = footer_text()
	for pair in [["ui_up", "up"], ["ui_down", "down"], ["ui_left", "left"], ["ui_right", "right"],
			["ui_accept", "accept"], ["ui_cancel", "cancel"]]:
		if event.is_action_pressed(pair[0], true):
			handle_action(pair[1])
			get_viewport().set_input_as_handled()
			return
	# Interact closes a panel with no list, with the button that opened it.
	if _rows.is_empty() and InputMap.has_action("interact") and event.is_action_pressed("interact"):
		handle_action("accept")
		get_viewport().set_input_as_handled()


func _size(l: Label, base: int) -> void:
	l.add_theme_font_size_override("font_size", roundi(base * _scale))


func _label(parent: Control, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

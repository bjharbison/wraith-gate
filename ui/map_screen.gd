class_name MapScreen
extends Control
## The city map (M4-10; docs/specs/M4-10.md): draws the dictionary CityMap.view
## returns and nothing else. One picture at one pixel per tile (made once per
## world, shown with nearest filtering), markers and names painted over it, a
## side column with the title, a legend and the footer. Opened by main with M /
## RB or from the pause menu; B, Esc or the map button closes it. Reads only
## what it is handed; changes no state.

signal closed
signal feedback(kind: String)  # M4-3: the close press (AudioDirector.ui)

const MARGIN := 24.0
const SIDE_W := 256.0            # the column right of the picture
const GAP := 16.0
const PX_MAX := 6                # pixels per tile at most
const TAG := "MAP"
const LEGEND_SIZE := 16          # tag, title and footer use CasePanel's sizes
const ZONE_SIZE := 16            # a zone's name on the picture
const WORD_SIZE := 12            # the word under it
const LABEL_SIZE := 12           # a landmark's name
const LABEL_SCALE_CAP := 1.5     # landmark names grow no further than this
const DOT_R := 2.5               # landmark dot; every marker size is times the text scale
const DOOR_HALF := 4.0
const CLAY_R := 5.0
const MARK_HALF := 6.0           # the gold diamond
const LEAD_R := 10.0             # the hint ring
const SHADE := 1.0               # alpha of Palette.BG over the game (0.86 let the HUD show through)
const CLOSED_DIM := 0.62         # alpha of Palette.BG over a closed zone
const ROW_GAP := 6.0             # between side-column rows, times the scale
const OUTLINE := 4               # the dark edge on every name drawn over the picture

var _view := {}
var _scale := 1.0
var _pad := false
var _lay := {}
var _labels: Array = []
var _blocks: Array = []
var _shade: ColorRect
var _picture: TextureRect
var _overlay: Control
var _image: Image = null
var _screen := ScreenFit.DESIGN  # M4-18: the logical screen, from this control's own size


class Overlay extends Control:
	var screen: MapScreen

	func _init(p_screen: MapScreen) -> void:
		screen = p_screen
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		screen.paint(self)


static func _font() -> Font:
	return ThemeDB.fallback_font


static func _clamp_scale(text_scale: float) -> float:
	return clampf(text_scale, SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)


static func _text_size(text: String, font_size: int) -> Vector2:
	return Vector2(_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, _font().get_height(font_size))


## {"px", "map": Rect2, "side": Rect2}. The picture does not grow with the text
## scale or the screen (PX_MAX); M4-18: the picture and the side column are one
## block, centred on the logical screen (DESIGN by default: the map at 24, 40).
static func layout(map_size: Vector2i, _text_scale: float, screen: Vector2 = ScreenFit.DESIGN) -> Dictionary:
	var room := Vector2(screen.x - 2.0 * MARGIN - SIDE_W - GAP, screen.y - 2.0 * MARGIN)
	var w := maxi(map_size.x, 1)
	var h := maxi(map_size.y, 1)
	var px := mini(PX_MAX, maxi(1, floori(minf(room.x / w, room.y / h))))
	var size := Vector2(w * px, h * px)
	var top := floorf((screen.y - size.y) * 0.5)
	var left := floorf((screen.x - (size.x + GAP + SIDE_W)) * 0.5)
	var map := Rect2(Vector2(left, top), size)
	var side := Rect2(Vector2(map.end.x + GAP, top), Vector2(SIDE_W, size.y))
	return {"px": float(px), "map": map, "side": side}


## The cell's centre on screen.
static func to_px(lay: Dictionary, cell: Vector2i) -> Vector2:
	var map: Rect2 = lay["map"]
	return map.position + (Vector2(cell) + Vector2(0.5, 0.5)) * float(lay["px"])


static func _zone_screen_rect(lay: Dictionary, r: Rect2i) -> Rect2:
	var map: Rect2 = lay["map"]
	return Rect2(map.position + Vector2(r.position) * float(lay["px"]), Vector2(r.size) * float(lay["px"]))


## Per zone: {"id", "name_rect", "word_rect"}: the name 8 px right and 6 px down
## from the zone's corner, the word under it (an empty word has no width).
static func zone_blocks(view: Dictionary, lay: Dictionary, text_scale: float) -> Array:
	var s := _clamp_scale(text_scale)
	var out: Array = []
	for z in view.get("zones", []):
		var zr := _zone_screen_rect(lay, z["rect"])
		var at := zr.position + Vector2(8.0, 6.0)
		var ns := _text_size(String(z["name"]), roundi(ZONE_SIZE * s))
		var word := String(z.get("word", ""))
		var ws := _text_size(word, roundi(WORD_SIZE * s)) if word != "" else Vector2.ZERO
		out.append({"id": z["id"], "name_rect": Rect2(at, ns), "word_rect": Rect2(at + Vector2(0.0, ns.y), ws)})
	return out


## Where each name goes: [{"id", "text", "rect", "crowded"}], every landmark then
## every labelled door. A fixed rule, so the same view always draws the same map.
static func place_labels(view: Dictionary, lay: Dictionary, text_scale: float) -> Array:
	var s := _clamp_scale(text_scale)
	var fs := roundi(LABEL_SIZE * minf(s, LABEL_SCALE_CAP))
	var map: Rect2 = lay["map"]
	var taken: Array = []
	for b in zone_blocks(view, lay, s):
		taken.append(b["name_rect"])
		if (b["word_rect"] as Rect2).size.x > 0.0:
			taken.append(b["word_rect"])
	var items: Array = []
	for l in view.get("landmarks", []):
		var p := to_px(lay, l["cell"])
		var r := DOT_R * s + 1.0
		taken.append(Rect2(p - Vector2(r, r), Vector2(2.0 * r, 2.0 * r)))
		items.append({"id": l["id"], "text": String(l["name"]), "at": p})
	for d in view.get("doors", []):
		var p := to_px(lay, d["cell"])
		var r := DOOR_HALF * s + 1.0
		taken.append(Rect2(p - Vector2(r, r), Vector2(2.0 * r, 2.0 * r)))
		if bool(d.get("label", false)):
			items.append({"id": d["id"], "text": String(d["name"]), "at": p})
	var out: Array = []
	for it in items:
		var ts := _text_size(String(it["text"]), fs)
		var p: Vector2 = it["at"]
		var g0 := DOT_R * s + 4.0
		var chosen := Rect2()
		var found := false
		for g in [g0, g0 + ts.y, g0 + 2.0 * ts.y]:
			for c in _candidates(p, ts, g):
				var rc: Rect2 = c
				if not map.encloses(rc):
					continue
				var clash := false
				for t in taken:
					if rc.intersects(t):
						clash = true
						break
				if not clash:
					chosen = rc
					found = true
					break
			if found:
				break
		if not found:
			chosen = Rect2(Vector2(p.x + g0, p.y - ts.y * 0.5), ts)
			chosen.position.x = clampf(chosen.position.x, map.position.x, map.end.x - ts.x)
			chosen.position.y = clampf(chosen.position.y, map.position.y, map.end.y - ts.y)
		taken.append(chosen)
		out.append({"id": it["id"], "text": it["text"], "rect": chosen, "crowded": not found})
	return out


## East, west, south, north, then the four corners, g from the dot.
static func _candidates(p: Vector2, ts: Vector2, g: float) -> Array:
	return [
		Rect2(Vector2(p.x + g, p.y - ts.y * 0.5), ts),
		Rect2(Vector2(p.x - g - ts.x, p.y - ts.y * 0.5), ts),
		Rect2(Vector2(p.x - ts.x * 0.5, p.y + g), ts),
		Rect2(Vector2(p.x - ts.x * 0.5, p.y - g - ts.y), ts),
		Rect2(Vector2(p.x + g, p.y - g - ts.y), ts),
		Rect2(Vector2(p.x - g - ts.x, p.y - g - ts.y), ts),
		Rect2(Vector2(p.x + g, p.y + g), ts),
		Rect2(Vector2(p.x - g - ts.x, p.y + g), ts),
	]


## The side column, top to bottom: [[text, base font size], ...] (a legend row
## carries its kind third): the tag, the title, the legend, then the footer.
static func side_rows(view: Dictionary, pad: bool) -> Array:
	var out: Array = [[TAG, CasePanel.TAG_SIZE], [String(view.get("title", "")), CasePanel.TITLE_SIZE]]
	for row in view.get("legend", []):
		out.append([String(row[1]), LEGEND_SIZE, String(row[0])])
	out.append([CasePanel.hint_text([["cancel", "Close"]], pad), CasePanel.FOOTER_SIZE])
	return out


## The width of the marker box before a legend word, with a 4 px gap (times the scale).
static func legend_box(text_scale: float) -> float:
	return (LEGEND_SIZE * 1.5 + 4.0) * _clamp_scale(text_scale)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(Palette.BG, SHADE)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_picture = TextureRect.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_picture)
	_overlay = Overlay.new(self)
	add_child(_overlay)


func set_base(image: Image) -> void:
	_image = image
	_picture.texture = ImageTexture.create_from_image(image) if image != null else null


func open(view: Dictionary, text_scale: float = 1.0) -> void:
	_view = view
	_scale = _clamp_scale(text_scale)
	_pad = not Input.get_connected_joypads().is_empty()
	visible = true
	_relay()


## The layout lines of open(), again on the stored view and screen (M4-18).
func _relay() -> void:
	var size: Vector2i = _view.get("size", Vector2i(160, 120))
	_lay = layout(size, _scale, _screen)
	_blocks = zone_blocks(_view, _lay, _scale)
	_labels = place_labels(_view, _lay, _scale)
	_picture.position = (_lay["map"] as Rect2).position
	_picture.size = (_lay["map"] as Rect2).size
	_overlay.queue_redraw()


## The logical screen changed (M4-18): store it, and lay out again when open.
## A size under 1 px wide is ignored.
func set_screen(size: Vector2) -> void:
	if size.x < 1.0:
		return
	_screen = size
	if visible:
		_relay()


## The picture's rectangle now (tests).
func picture_rect() -> Rect2:
	return Rect2(_picture.position, _picture.size)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		set_screen(size)


## Hides; does not emit.
func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


## The view it was handed (tests).
func shown() -> Dictionary:
	return _view


## "cancel" closes and emits closed; anything else does nothing.
func handle_action(action: String) -> void:
	if not visible:
		return
	if action == "cancel":
		close()
		feedback.emit(CasePanel.feedback_kind("cancel"))
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if (pad or event is InputEventKey) and pad != _pad and event.is_pressed():
		_pad = pad
		_overlay.queue_redraw()
	if event.is_action_pressed("ui_cancel") or (InputMap.has_action("map") and event.is_action_pressed("map")):
		handle_action("cancel")
		get_viewport().set_input_as_handled()


# --- drawing ---------------------------------------------------------------------

func _text(c: CanvasItem, at: Vector2, text: String, font_size: int, col: Color) -> void:
	var base := at + Vector2(0.0, _font().get_ascent(font_size))
	c.draw_string_outline(_font(), base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, OUTLINE, Color(Palette.BG, 0.95))
	c.draw_string(_font(), base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


func _diamond(c: CanvasItem, p: Vector2, half: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -half), p + Vector2(half, 0), p + Vector2(0, half), p + Vector2(-half, 0)]), col)


## One marker of a kind at p (the picture and the legend share it).
func _marker(c: CanvasItem, kind: String, p: Vector2) -> void:
	var s := _scale
	match kind:
		"landmark":
			c.draw_circle(p, DOT_R * s, Palette.PANEL_TEXT)
		"door":
			var h := DOOR_HALF * s
			c.draw_rect(Rect2(p - Vector2(h, h), Vector2(2.0 * h, 2.0 * h)), Palette.LAMP, false, 2.0)
		"lead":
			c.draw_arc(p, LEAD_R * s, 0.0, TAU, 32, Palette.HINT, 2.5 * s, true)
		"offer", "step":
			_diamond(c, p, MARK_HALF * s, Palette.QUEST)
			if kind == "step":
				c.draw_arc(p, (MARK_HALF + 3.0) * s, 0.0, TAU, 28, Palette.QUEST, 2.0, true)
		"clay":
			c.draw_circle(p, CLAY_R * s + 2.0, Color.WHITE)
			c.draw_circle(p, CLAY_R * s, Palette.CYAN)


func paint(c: CanvasItem) -> void:
	if not visible or _lay.is_empty():
		return
	var map: Rect2 = _lay["map"]
	var px := float(_lay["px"])
	for z in _view.get("zones", []):
		if not bool(z.get("open", true)):
			c.draw_rect(_zone_screen_rect(_lay, z["rect"]), Color(Palette.BG, CLOSED_DIM))
	for g in _view.get("gates", []):
		if not bool(g.get("open", true)):
			var r: Rect2i = g["rect"]
			c.draw_rect(Rect2(map.position + Vector2(r.position) * px, Vector2(r.size) * px), Color(Palette.RED, 0.7))
	for l in _view.get("landmarks", []):
		_marker(c, "landmark", to_px(_lay, l["cell"]))
	for d in _view.get("doors", []):
		_marker(c, "door", to_px(_lay, d["cell"]))
	for e in _view.get("leads", []):
		_marker(c, "lead", to_px(_lay, e["cell"]))
	for p in _view.get("people", []):
		_marker(c, String(p["kind"]), to_px(_lay, p["cell"]))
	var cl: Dictionary = _view.get("clay", {})
	if not cl.is_empty():
		_marker(c, "clay", to_px(_lay, cl["cell"]))
	var zones: Array = _view.get("zones", [])
	for i in mini(zones.size(), _blocks.size()):
		var z: Dictionary = zones[i]
		var b: Dictionary = _blocks[i]
		_text(c, (b["name_rect"] as Rect2).position, String(z["name"]), roundi(ZONE_SIZE * _scale), Color.WHITE)
		var word := String(z.get("word", ""))
		if word != "":
			var col := Palette.PANEL_DIM if not bool(z.get("open", true)) else Palette.PANEL_TEXT
			_text(c, (b["word_rect"] as Rect2).position, word, roundi(WORD_SIZE * _scale), col)
	var fs := roundi(LABEL_SIZE * minf(_scale, LABEL_SCALE_CAP))
	for l in _labels:
		_text(c, (l["rect"] as Rect2).position, String(l["text"]), fs, Palette.PANEL_TEXT)
	_paint_side(c)


func _paint_side(c: CanvasItem) -> void:
	var side: Rect2 = _lay["side"]
	var rows := side_rows(_view, _pad)
	var y := side.position.y
	var box := legend_box(_scale)
	for i in rows.size() - 1:
		var row: Array = rows[i]
		var fs := roundi(int(row[1]) * _scale)
		var h := _font().get_height(fs)
		var col := Palette.PANEL_DIM if i == 0 else (Color.WHITE if i == 1 else Palette.PANEL_TEXT)
		if row.size() > 2:
			_marker(c, String(row[2]), Vector2(side.position.x + LEGEND_SIZE * 0.75 * _scale, y + h * 0.5))
			_text(c, Vector2(side.position.x + box, y), String(row[0]), fs, col)
		else:
			_text(c, Vector2(side.position.x, y), String(row[0]), fs, col)
		y += h + ROW_GAP * _scale
	var foot: Array = rows[rows.size() - 1]
	var ffs := roundi(int(foot[1]) * _scale)
	_text(c, Vector2(side.position.x, side.end.y - _font().get_height(ffs)), String(foot[0]), ffs, Palette.PANEL_DIM)

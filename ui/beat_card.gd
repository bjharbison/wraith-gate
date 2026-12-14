class_name BeatCard
extends CasePanel
## The card a new beat shows (M2-8): the beat's title (CaseText.beat(id)
## ["title"], never the sheet's name or number) over its one line. Built on
## CasePanel for the look, but not a story screen: no shade, it sits at the top
## of the screen, the game keeps running and it takes no input but ui_accept
## (which dismisses it without consuming the press). It fades after
## SHOW_SECONDS; with reduced motion it appears and vanishes without a fade.

const SHOW_SECONDS := 5.0
const FADE_SECONDS := 1.0
const TOP := 196.0  # below the HUD's case line and a two-line toast (Hud.TOAST_TOP)

var reduced_motion := false
var hold := false  # fixtures: stays until dismissed
var _left := 0.0
var _top_box: VBoxContainer


func _init() -> void:
	super._init()
	get_child(0).visible = false  # CasePanel's shade: the world stays readable
	var center: Control = _frame.get_parent()
	center.remove_child(_frame)
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.offset_top = TOP
	_top_box = top
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	top.add_child(_frame)
	add_child(top)
	center.queue_free()
	process_mode = Node.PROCESS_MODE_INHERIT


## M4-2: the card's top at text scale s, under the HUD's top stack (Hud.layout).
static func top_for(s: float) -> float:
	return (Hud.layout(s)["card"] as Rect2).position.y


## title: CaseText.beat(id)["title"]; line: its card.
func show_beat(title: String, line: String, text_scale: float = 1.0) -> void:
	_top_box.offset_top = top_for(text_scale)
	show_panel({"tag": "", "title": title, "body": line, "rows": [], "hints": []}, text_scale)
	_footer.visible = false
	_left = SHOW_SECONDS
	modulate.a = 1.0


func _process(delta: float) -> void:
	if not visible or hold:
		return
	_left -= delta
	if _left <= 0.0:
		dismiss()
		return
	modulate.a = 1.0 if reduced_motion else clampf(_left / FADE_SECONDS, 0.0, 1.0)


func dismiss() -> void:
	_left = 0.0
	hold = false
	modulate.a = 1.0
	hide_panel()


## Seconds left on screen (tests).
func time_left() -> float:
	return _left if visible else 0.0


func handle_action(action: String) -> void:
	if action.trim_prefix("ui_") == "accept":
		dismiss()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_accept"):
		dismiss()  # not marked handled: the game still gets the press

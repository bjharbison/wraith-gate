class_name ControlsScreen
extends CasePanel
## M4-8: the Controls page behind Settings. One row per action with two
## columns, controller and keyboard / mouse; Accept on a row waits for the new
## button (any device) and a button already in use swaps with the action that
## had it, so nothing is ever left unbound. It stores nothing: each change is
## emitted once (bindings_changed, move_stick_changed) and main stores it in
## Settings and calls InputBindings.apply. Menu navigation (ui_*) is fixed, so
## whatever the gameplay map becomes, this page can be reached and reset.

signal bindings_changed(overrides: Dictionary)
signal move_stick_changed(value: String)
signal closed

const TITLE := "Controls"
const BODY := "Choose a control and press the new button. A button in use swaps."
const CAPTURE_SECONDS := 5.0
const CAPTURE_NOTE := "Press the new button for %s. Wait to cancel."
const CANCEL_NOTE := "No change."
const RESET_NOTE := "Reset every control?"
const RESET_DONE := "Every control is back to its default."
const RESET_ROW := "Reset to defaults"
const NONE := "-"
const COL_GAP := "      "

var _overrides := {"pad": {}, "keys": {}}
var _move_stick := "left"
var _text_scale := 1.0
var _capturing := ""         # the action waiting for a button ("" when not)
var _capture_left := 0.0
var _confirm := false        # Reset asked once
var capture_hold := false    # a --screenshot fixture: the wait never times out


## Row ids in screen order: move_stick, the actions in InputSetup.LABELS, reset, back.
static func row_ids() -> Array:
	var out: Array = ["move_stick"]
	for row in InputSetup.LABELS:
		out.append(String(row[0]))
	out.append_array(["reset", "back"])
	return out


## cols: the pixel x (at ROW_SIZE) where the pad and keys columns start; the
## gap before each is filled with spaces so the columns line up (0: one gap).
static func row_label(id: String, overrides: Dictionary, move_stick: String, cols: Array = [0.0, 0.0]) -> String:
	match id:
		"move_stick":
			return "Move stick   < %s >" % ("Right" if move_stick == "right" else "Left")
		"reset":
			return RESET_ROW
		"back":
			return "Back"
	var p := InputBindings.label_for(id, true, overrides, move_stick)
	var k := InputBindings.label_for(id, false, overrides, move_stick)
	var name := InputSetup.label_of(id)
	var pad_text := p if p != "" else NONE
	var first := name + _fill(name, float(cols[0]))
	return first + pad_text + _fill(first + pad_text, float(cols[1])) + (k if k != "" else NONE)


## Spaces from the end of text to x pixels (at ROW_SIZE); COL_GAP when x is 0
## or already passed.
static func _fill(text: String, x: float) -> String:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_SIZE).x
	var sp := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_SIZE).x
	if x <= 0.0 or sp <= 0.0 or w + 2.0 * sp > x:
		return COL_GAP
	return " ".repeat(roundi((x - w) / sp))


## Where the two columns start: past the widest name, then past the widest pad label.
static func columns(overrides: Dictionary, move_stick: String) -> Array:
	var font := ThemeDB.fallback_font
	var gap := font.get_string_size(COL_GAP, HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_SIZE).x
	var a := 0.0
	var b := 0.0
	for row in InputSetup.LABELS:
		a = maxf(a, font.get_string_size(String(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_SIZE).x)
	for row in InputSetup.LABELS:
		var p := InputBindings.label_for(String(row[0]), true, overrides, move_stick)
		b = maxf(b, font.get_string_size(p if p != "" else NONE, HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_SIZE).x)
	return [a + gap, a + gap + b + gap]


static func content_for(overrides: Dictionary, pad: bool, move_stick: String = "left") -> Dictionary:
	var rows: Array = []
	var cols := columns(overrides, move_stick)
	for id in row_ids():
		rows.append(row_label(id, overrides, move_stick, cols))
	return {"title": TITLE, "body": BODY, "rows": rows, "max_rows": MAX_ROWS,
		"hints": [["move", "Choose"], ["accept", "Change"], ["cancel", "Back"]]}


func open(overrides: Dictionary, pad: bool = false, move_stick: String = "left", text_scale: float = 1.0) -> void:
	_overrides = InputBindings.cleaned(overrides)
	_move_stick = move_stick if move_stick in SettingsStore.MOVE_STICKS else "left"
	_text_scale = text_scale
	_capturing = ""
	_confirm = false
	_pad = pad
	_redraw(0)


## Redraws at new values (main after it stored a change), cursor kept.
func update_bindings(overrides: Dictionary, move_stick: String, text_scale: float) -> void:
	_overrides = InputBindings.cleaned(overrides)
	_move_stick = move_stick
	_text_scale = text_scale
	if visible:
		_redraw(index)


func is_capturing() -> bool:
	return _capturing != ""


## The row id under the cursor.
func row_id() -> String:
	var ids := row_ids()
	return String(ids[index]) if index >= 0 and index < ids.size() else ""


## The row texts shown now (tests).
func rows_shown() -> Array:
	var out: Array = []
	for r in _rows:
		out.append(String(r["text"]))
	return out


## What a press of this event would do while capturing, without waiting for
## input (tests and fixtures; _input calls it too). Not bindable: ignored.
func capture(event: InputEvent) -> void:
	if _capturing == "":
		return
	var token := InputBindings.token_of(event)
	if token == "":
		return
	var action := _capturing
	_capturing = ""
	var device := InputBindings.device_of(token)
	var leader := String(InputSetup.FOLLOWS.get(action, {}).get(device, ""))
	if leader != "":
		_redraw(index)
		set_note("%s follows %s on that device." % [InputSetup.label_of(action), InputSetup.label_of(leader)])
		return
	var before := InputBindings.tokens(action, device, _overrides)
	var r := InputBindings.rebind(_overrides, action, token)
	if r["overrides"] == InputBindings.cleaned(_overrides):
		_redraw(index)
		set_note(CANCEL_NOTE)
		return
	_overrides = r["overrides"]
	bindings_changed.emit(_overrides.duplicate(true))
	_redraw(index)
	var note := "%s: %s." % [InputSetup.label_of(action), InputBindings.label(token)]
	var other := String(r["swapped_with"])
	if other != "" and not before.is_empty():
		note += " %s is now %s." % [InputSetup.label_of(other), InputBindings.label(before[0])]
	set_note(note)


func handle_action(action: String) -> void:
	if _capturing != "":
		return  # the press is the new button, never navigation
	var a := action.trim_prefix("ui_")
	var id := row_id()
	if _confirm or (a != "up" and a != "down"):
		give_feedback(a)  # M4-3: up and down get theirs from super
	if _confirm:
		match a:
			"accept":
				_confirm = false
				_overrides = {"pad": {}, "keys": {}}
				_move_stick = "left"
				bindings_changed.emit({"pad": {}, "keys": {}})
				move_stick_changed.emit("left")
				_redraw(index)
				set_note(RESET_DONE)
			"cancel", "up", "down":
				_confirm = false
				_redraw(index)
		return
	match a:
		"up", "down":
			super.handle_action(a)
		"left", "right":
			if id == "move_stick":
				_flip_stick()
		"accept":
			match id:
				"move_stick":
					_flip_stick()
				"reset":
					_confirm = true
					var yes := CasePanel.hint_text([["accept", "yes"], ["cancel", "no"]], _pad)
					set_note("%s  %s" % [RESET_NOTE, yes])
				"back":
					closed.emit()
				_:
					_capturing = id
					_capture_left = CAPTURE_SECONDS
					set_note(CAPTURE_NOTE % InputSetup.label_of(id))
		"cancel":
			closed.emit()


## A note takes the whole footer line (the hints come back on the next
## redraw or cursor move): a long action name with the hints would not fit.
func set_note(text: String) -> void:
	_footer.text = text if text != "" else footer_text()


func _flip_stick() -> void:
	_move_stick = "left" if _move_stick == "right" else "right"
	move_stick_changed.emit(_move_stick)
	_redraw(index)


func _process(delta: float) -> void:
	if _capturing == "" or capture_hold:
		return
	_capture_left -= delta
	if _capture_left <= 0.0:
		_capturing = ""
		_redraw(index)
		set_note(CANCEL_NOTE)


## While waiting for a button every press is taken here, before the panel's
## navigation and main's pause, so binding Start does not also close the menu.
func _input(event: InputEvent) -> void:
	if not visible or _capturing == "":
		return
	if event is InputEventMouseMotion:
		return
	if InputBindings.token_of(event) != "":
		capture(event)
	get_viewport().set_input_as_handled()


func _redraw(cursor: int) -> void:
	var pad := _pad
	show_panel(content_for(_overrides, pad, _move_stick), _text_scale)
	_pad = pad
	_footer.text = footer_text()
	select_row(cursor)

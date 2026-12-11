class_name InputSetup
extends RefCounted
## Controller-first input map, registered in code so it is reviewable in one
## place and testable without the editor. Steam Deck layout first.

const DEADZONE := 0.2
const TRIGGER_DEADZONE := 0.5  # LT counts as held past half travel (sprint, M1-14); zoom on the right stick needs a firm push (M3-7)

## Every action the game registers. Tests check each one is on a controller.
const ACTIONS := [
	"move_left", "move_right", "move_up", "move_down", "attack", "dash", "sprint",
	"swap_weapon", "interact", "pause", "zoom_in", "zoom_out", "quick_save", "quick_load", "restart",
	"board", "hack",
]
## Actions with no pad binding of their own, and the controller path instead.
const KEYBOARD_ONLY := {
	"quick_load": "Start to pause, then Back loads the last save",
}


static func register() -> void:
	_action("move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0), _joy(JOY_BUTTON_DPAD_LEFT)])
	_action("move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0), _joy(JOY_BUTTON_DPAD_RIGHT)])
	_action("move_up", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0), _joy(JOY_BUTTON_DPAD_UP)])
	_action("move_down", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0), _joy(JOY_BUTTON_DPAD_DOWN)])
	_action("attack", [_key(KEY_J), _mouse(MOUSE_BUTTON_LEFT), _joy(JOY_BUTTON_X), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_action("dash", [_key(KEY_SPACE), _key(KEY_SHIFT), _joy(JOY_BUTTON_A)])
	# Sprint (M1-14): hold LT past half travel, or either Ctrl key.
	_action("sprint", [_key(KEY_CTRL), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)], TRIGGER_DEADZONE)
	_action("swap_weapon", [_key(KEY_Q), _joy(JOY_BUTTON_Y)])
	# Interact (M1-9): doors now, dialogue later (M2-4).
	_action("interact", [_key(KEY_E), _joy(JOY_BUTTON_B)])
	_action("pause", [_key(KEY_ESCAPE), _joy(JOY_BUTTON_START)])
	# Zoom (M3-7): the right stick, up in and down out, so LB is free for Hack; RB stays free.
	_action("zoom_in", [_mouse(MOUSE_BUTTON_WHEEL_UP), _axis(JOY_AXIS_RIGHT_Y, -1.0)], TRIGGER_DEADZONE)
	_action("zoom_out", [_mouse(MOUSE_BUTTON_WHEEL_DOWN), _axis(JOY_AXIS_RIGHT_Y, 1.0)], TRIGGER_DEADZONE)
	# Back is the case-file button: saves during play, loads when paused or down.
	_action("quick_save", [_key(KEY_F5), _joy(JOY_BUTTON_BACK)])
	_action("quick_load", [_key(KEY_F9)])
	_action("restart", [_key(KEY_R), _joy(JOY_BUTTON_BACK)])
	# The Investigation Board (M2-6): R3 is the one button nothing else uses, and it
	# stays free when M3-7 moves zoom to the right stick's axis.
	_action("board", [_key(KEY_TAB), _joy(JOY_BUTTON_RIGHT_STICK)])
	# The Cyberdeck's Hack (M3-7): LB, K or the right mouse button.
	_action("hack", [_key(KEY_K), _mouse(MOUSE_BUTTON_RIGHT), _joy(JOY_BUTTON_LEFT_SHOULDER)])


## Routes a save/load/restart press to a command: "save", "load" or "" (ignored).
## Back sits on both quick_save and restart, so the state decides which it means.
static func system_command(action: String, paused: bool, downed: bool) -> String:
	match action:
		"restart":
			return "load" if paused or downed else ""
		"quick_save":
			return "" if paused or downed else "save"
		"quick_load":
			return "load"
	return ""


static func _action(name: String, events: Array, deadzone: float = DEADZONE) -> void:
	if InputMap.has_action(name):
		return
	InputMap.add_action(name, deadzone)
	for ev in events:
		InputMap.action_add_event(name, ev)


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


static func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


static func _joy(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


static func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e

class_name InputBindings
extends RefCounted
## M4-8: button remapping as data. A binding is a short token ("key:Space",
## "joy:a", "axis:lt", "mouse:left"); InputSetup.DEFAULTS holds the code's
## bindings and the settings file holds only the slots a player changed:
## {"pad": {action: token}, "keys": {action: token}}. Static and pure apart
## from InputMap in apply. Bindings are settings: they never reach the
## simulation, which gets the same input dictionary whatever the buttons are.

const JOY := {
	"a": JOY_BUTTON_A, "b": JOY_BUTTON_B, "x": JOY_BUTTON_X, "y": JOY_BUTTON_Y,
	"lb": JOY_BUTTON_LEFT_SHOULDER, "rb": JOY_BUTTON_RIGHT_SHOULDER,
	"l3": JOY_BUTTON_LEFT_STICK, "r3": JOY_BUTTON_RIGHT_STICK,
	"back": JOY_BUTTON_BACK, "start": JOY_BUTTON_START,
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
}
const JOY_LABELS := {
	"a": "A", "b": "B", "x": "X", "y": "Y", "lb": "LB", "rb": "RB", "l3": "L3", "r3": "R3",
	"back": "Back", "start": "Start", "up": "D-pad Up", "down": "D-pad Down", "left": "D-pad Left", "right": "D-pad Right",
}
## axis name -> [JoyAxis, sign]; the triggers have no sign in their token.
const AXES := {
	"lt": [JOY_AXIS_TRIGGER_LEFT, 1.0], "rt": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"lx-": [JOY_AXIS_LEFT_X, -1.0], "lx+": [JOY_AXIS_LEFT_X, 1.0], "ly-": [JOY_AXIS_LEFT_Y, -1.0], "ly+": [JOY_AXIS_LEFT_Y, 1.0],
	"rx-": [JOY_AXIS_RIGHT_X, -1.0], "rx+": [JOY_AXIS_RIGHT_X, 1.0], "ry-": [JOY_AXIS_RIGHT_Y, -1.0], "ry+": [JOY_AXIS_RIGHT_Y, 1.0],
}
const AXIS_LABELS := {
	"lt": "LT", "rt": "RT",
	"lx-": "L-stick left", "lx+": "L-stick right", "ly-": "L-stick up", "ly+": "L-stick down",
	"rx-": "R-stick left", "rx+": "R-stick right", "ry-": "R-stick up", "ry+": "R-stick down",
}
const TRIGGERS := ["lt", "rt"]
const MOUSE := {
	"left": MOUSE_BUTTON_LEFT, "right": MOUSE_BUTTON_RIGHT, "middle": MOUSE_BUTTON_MIDDLE,
	"wheel_up": MOUSE_BUTTON_WHEEL_UP, "wheel_down": MOUSE_BUTTON_WHEEL_DOWN,
}
const MOUSE_LABELS := {"left": "Left click", "right": "Right click", "middle": "Middle click", "wheel_up": "Wheel up", "wheel_down": "Wheel down"}
## Key names that read better short or spelled out.
const KEY_LABELS := {"Escape": "Esc", "Left": "Left arrow", "Right": "Right arrow", "Up": "Up arrow", "Down": "Down arrow"}
const DEVICES := ["pad", "keys"]
const STICK_SWAP := {"lx-": "rx-", "lx+": "rx+", "ly-": "ry-", "ly+": "ry+", "rx-": "lx-", "rx+": "lx+", "ry-": "ly-", "ry+": "ly+"}


## The token for a press, "" for anything not bindable: motion, a stick, a key
## echo, a release, a trigger short of InputSetup.TRIGGER_DEADZONE.
static func token_of(event: InputEvent) -> String:
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return ""
		var code: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if code == KEY_NONE:
			return ""
		var name := OS.get_keycode_string(code)
		return "" if name == "" else "key:" + name
	if event is InputEventMouseButton:
		if not event.pressed:
			return ""
		for n in MOUSE:
			if MOUSE[n] == event.button_index:
				return "mouse:" + n
		return ""
	if event is InputEventJoypadButton:
		if not event.pressed:
			return ""
		for n in JOY:
			if JOY[n] == event.button_index:
				return "joy:" + n
		return ""
	if event is InputEventJoypadMotion:
		for n in TRIGGERS:
			if AXES[n][0] == event.axis and event.axis_value >= InputSetup.TRIGGER_DEADZONE:
				return "axis:" + n
		return ""  # sticks are never captured
	return ""


## The event a token stands for; null for an unknown token.
static func event_of(token: String) -> InputEvent:
	var kind := token.get_slice(":", 0)
	var name := token.substr(kind.length() + 1)
	match kind:
		"key":
			if name == "":
				return null
			var code := OS.find_keycode_from_string(name)
			if code == KEY_NONE:
				return null
			var e := InputEventKey.new()
			e.physical_keycode = code
			return e
		"mouse":
			if not MOUSE.has(name):
				return null
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE[name]
			return e
		"joy":
			if not JOY.has(name):
				return null
			var e := InputEventJoypadButton.new()
			e.button_index = JOY[name]
			return e
		"axis":
			if not AXES.has(name):
				return null
			var e := InputEventJoypadMotion.new()
			e.axis = AXES[name][0]
			e.axis_value = AXES[name][1]
			return e
	return null


## "pad" | "keys" | "" (unknown).
static func device_of(token: String) -> String:
	if event_of(token) == null:
		return ""
	return "pad" if token.begins_with("joy:") or token.begins_with("axis:") else "keys"


static func is_stick(token: String) -> bool:
	return token.begins_with("axis:") and not TRIGGERS.has(token.substr(5))


## "X", "LT", "D-pad Left", "Space", "Left click", "Wheel up"; "?" if unknown.
static func label(token: String) -> String:
	if event_of(token) == null:
		return "?"
	var kind := token.get_slice(":", 0)
	var name := token.substr(kind.length() + 1)
	match kind:
		"key":
			return String(KEY_LABELS.get(name, name))
		"mouse":
			return String(MOUSE_LABELS[name])
		"joy":
			return String(JOY_LABELS[name])
		"axis":
			return String(AXIS_LABELS[name])
	return "?"


## The tokens of one action on one device, overrides applied. An override
## replaces the whole default list for that slot with the one token, except the
## move actions' stick halves, which belong to move_stick and stay. A FOLLOWS
## follower has its leader's tokens on that device. move_stick "right" swaps
## every stick half (left <-> right) in the result.
static func tokens(action: String, device: String, overrides: Dictionary, move_stick: String = "left") -> Array:
	if not InputSetup.DEFAULTS.has(action) or not DEVICES.has(device):
		return []
	var leader := String(InputSetup.FOLLOWS.get(action, {}).get(device, ""))
	if leader != "":
		return tokens(leader, device, overrides, move_stick)
	var out: Array = (InputSetup.DEFAULTS[action][device] as Array).duplicate()
	var slot = _slot(overrides, device).get(action)
	if slot is String:
		var keep: Array = []
		if action in InputSetup.MOVE_ACTIONS:
			for t in out:
				if is_stick(t):
					keep.append(t)
		out = [slot] + keep
	if move_stick == "right":
		for i in out.size():
			if is_stick(out[i]):
				out[i] = "axis:" + String(STICK_SWAP[String(out[i]).substr(5)])
	return out


## The first token's label, for prompts: label_for("interact", true, o) -> "B";
## "" when the action has nothing on that device.
static func label_for(action: String, pad: bool, overrides: Dictionary, move_stick: String = "left") -> String:
	var t := tokens(action, "pad" if pad else "keys", overrides, move_stick)
	return "" if t.is_empty() else label(t[0])


## Who else uses this token on its device, [] if nobody. A FOLLOWS pair counts
## as one (the leader is named).
static func users(token: String, overrides: Dictionary, except: String) -> Array:
	var device := device_of(token)
	var out: Array = []
	if device == "":
		return out
	for action in InputSetup.ACTIONS:
		if action == except or _follows(action, device) != "":
			continue
		if except != "" and _follows(except, device) == action:
			continue
		if tokens(action, device, overrides).has(token):
			out.append(action)
	return out


## New overrides with action on token: {"overrides", "swapped_with": action or ""}.
## If another action used the token it gets action's previous first token (a
## swap). Unchanged: a token for no device, an unknown action, a follower on
## that device, the action's own first token, or a swap that would leave the
## other action with nothing (action had no button on that device).
static func rebind(overrides: Dictionary, action: String, token: String) -> Dictionary:
	var o := cleaned(overrides)
	var same := {"overrides": o, "swapped_with": ""}
	var device := device_of(token)
	if device == "" or not InputSetup.DEFAULTS.has(action) or _follows(action, device) != "":
		return same
	var before := tokens(action, device, o)
	if not before.is_empty() and before[0] == token:
		return same
	var others := users(token, o, action)
	var other := ""
	if not others.is_empty():
		if before.is_empty():
			return same
		other = String(others[0])
	var out := o.duplicate(true)
	out[device][action] = token
	if other != "":
		out[device][other] = before[0]
	out = _canonical(out)
	return {"overrides": out, "swapped_with": other}


## Drops unknown actions and tokens, tokens on the wrong device, followers, a
## slot equal to its default, and any override that would leave two actions on
## one token (the later one in InputSetup.ACTIONS dropped). Never errors; a
## cleaned value is stable.
static func cleaned(overrides) -> Dictionary:
	var out := {"pad": {}, "keys": {}}
	if not (overrides is Dictionary):
		return out
	for device in DEVICES:
		var src = overrides.get(device)
		if not (src is Dictionary):
			continue
		for action in InputSetup.ACTIONS:
			if not src.has(action):
				continue
			var t = src[action]
			if not (t is String) or device_of(t) != device or _follows(action, device) != "":
				continue
			out[device][action] = t
		# Two actions on one token: drop the later override until none share.
		while true:
			var pair := _first_clash(out, device)
			if pair.is_empty():
				break
			out[device].erase(pair[1] if out[device].has(pair[1]) else pair[0])
	return _canonical(out)


## InputSetup.register(cleaned(overrides), move_stick).
static func apply(overrides: Dictionary, move_stick: String = "left") -> void:
	InputSetup.register(cleaned(overrides), move_stick)


## The first two actions (in InputSetup.ACTIONS order) that share a token on
## device, [] when none do. A FOLLOWS pair is one action.
static func _first_clash(overrides: Dictionary, device: String) -> Array:
	var seen := {}
	for action in InputSetup.ACTIONS:
		if _follows(action, device) != "":
			continue
		for t in tokens(action, device, overrides):
			if seen.has(t) and seen[t] != action:
				return [seen[t], action]
			seen[t] = action
	return []


## A slot on its default's first button is dropped, so the default list comes
## back whole (and a later change of a default still reaches a player who never
## moved that action), unless the default's other buttons would then clash.
static func _canonical(overrides: Dictionary) -> Dictionary:
	var out := {"pad": {}, "keys": {}}
	for device in DEVICES:
		for action in _slot(overrides, device):
			out[device][action] = String(overrides[device][action])
	for device in DEVICES:
		for action in (out[device] as Dictionary).keys():
			var d: Array = InputSetup.DEFAULTS[action][device]
			if d.is_empty() or d[0] != out[device][action]:
				continue
			var trial := out.duplicate(true)
			trial[device].erase(action)
			if d.size() == 1 or _first_clash(trial, device).is_empty():
				out = trial
	return out


static func _slot(overrides: Dictionary, device: String) -> Dictionary:
	var s = overrides.get(device, {})
	return s if s is Dictionary else {}


static func _follows(action: String, device: String) -> String:
	return String(InputSetup.FOLLOWS.get(action, {}).get(device, ""))

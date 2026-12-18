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
	"board", "hack", "map",
]
## Actions with no pad binding of their own, and the controller path instead.
const KEYBOARD_ONLY := {
	"quick_load": "Start to pause, then Back loads the last save",
}


## M4-8: action -> {"pad": [tokens], "keys": [tokens]} (tokens: InputBindings):
## the bindings the hand-written register() made, as data. The first token of
## each list is the slot the Controls screen shows and changes.
const DEFAULTS := {
	"move_left": {"pad": ["joy:left", "axis:lx-"], "keys": ["key:A", "key:Left"]},
	"move_right": {"pad": ["joy:right", "axis:lx+"], "keys": ["key:D", "key:Right"]},
	"move_up": {"pad": ["joy:up", "axis:ly-"], "keys": ["key:W", "key:Up"]},
	"move_down": {"pad": ["joy:down", "axis:ly+"], "keys": ["key:S", "key:Down"]},
	"attack": {"pad": ["joy:x", "axis:rt"], "keys": ["key:J", "mouse:left"]},
	"dash": {"pad": ["joy:a"], "keys": ["key:Space", "key:Shift"]},
	# Sprint (M1-14): hold LT past half travel, or either Ctrl key.
	"sprint": {"pad": ["axis:lt"], "keys": ["key:Ctrl"]},
	"swap_weapon": {"pad": ["joy:y"], "keys": ["key:Q"]},
	# Interact (M1-9): doors, then dialogue (M2-4).
	"interact": {"pad": ["joy:b"], "keys": ["key:E"]},
	"pause": {"pad": ["joy:start"], "keys": ["key:Escape"]},
	# Zoom (M3-7): the right stick, up in and down out, so LB is free for Hack.
	"zoom_in": {"pad": ["axis:ry-"], "keys": ["mouse:wheel_up"]},
	"zoom_out": {"pad": ["axis:ry+"], "keys": ["mouse:wheel_down"]},
	# Back is the case-file button: saves during play, loads when paused or down.
	"quick_save": {"pad": ["joy:back"], "keys": ["key:F5"]},
	"quick_load": {"pad": [], "keys": ["key:F9"]},
	"restart": {"pad": ["joy:back"], "keys": ["key:R"]},
	# The Investigation Board (M2-6): R3.
	"board": {"pad": ["joy:r3"], "keys": ["key:Tab"]},
	# The Cyberdeck's Hack (M3-7): LB, K or the right mouse button.
	"hack": {"pad": ["joy:lb"], "keys": ["key:K", "mouse:right"]},
	# The city map (M4-10): RB was the last free shoulder button; M on the keyboard.
	"map": {"pad": ["joy:rb"], "keys": ["key:M"]},
}
## Actions that need a firm push on an axis (sprint on LT, zoom on the right stick).
const DEADZONES := {"sprint": TRIGGER_DEADZONE, "zoom_in": TRIGGER_DEADZONE, "zoom_out": TRIGGER_DEADZONE}
## Shown and changed as one row with another action on that device (Back is the
## case-file button: it saves in play and loads when paused or down).
const FOLLOWS := {"restart": {"pad": "quick_save"}}
## The four actions whose stick halves move_stick switches as a whole.
const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]
## What the Controls screen calls each action, in screen order.
const LABELS := [["move_up", "Move up"], ["move_down", "Move down"], ["move_left", "Move left"], ["move_right", "Move right"],
	["attack", "Attack"], ["dash", "Dash"], ["sprint", "Sprint"], ["swap_weapon", "Swap weapon"], ["hack", "Hack"],
	["interact", "Interact"], ["board", "Investigation Board"], ["map", "Map"], ["zoom_in", "Zoom in"], ["zoom_out", "Zoom out"],
	["pause", "Pause"], ["quick_save", "Save / load last save"], ["quick_load", "Load last save"], ["restart", "Load last save (paused)"]]


## The Controls screen's name for an action ("" if unknown).
static func label_of(action: String) -> String:
	for row in LABELS:
		if row[0] == action:
			return String(row[1])
	return ""


## Registers every action from DEFAULTS with overrides laid over them (M4-8).
## overrides: {"pad": {action: token}, "keys": {action: token}} (the settings
## value, cleaned here). move_stick "right" swaps the two sticks. It replaces an
## action that exists, so it can be called again after a change.
static func register(overrides: Dictionary = {}, move_stick: String = "left") -> void:
	var o := InputBindings.cleaned(overrides)
	for name in ACTIONS:
		if InputMap.has_action(name):
			InputMap.erase_action(name)
		InputMap.add_action(name, float(DEADZONES.get(name, DEADZONE)))
		for device in ["keys", "pad"]:
			for token in InputBindings.tokens(name, device, o, move_stick):
				var ev := InputBindings.event_of(token)
				if ev != null:
					InputMap.action_add_event(name, ev)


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

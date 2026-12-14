class_name SprintToggle
extends RefCounted
## M4-2: Sprint Hold or Toggle, resolved where input is read. The simulation
## still gets one bool ("sprint"), so replays, the bot and every hash are
## untouched. Reads the player dictionary and writes nothing.

const STOP_TICKS := 6        # ticks without movement that end a toggled sprint (a stick passing through centre does not)

var latched := false
var _still := 0


## What the simulation gets as "sprint" this tick. mode "hold" (or anything unknown): `held`, and the latch is cleared.
## mode "toggle": a press flips the latch; a press that could not start a sprint (sprint_lock, or not sprinting
## and stamina below CombatData.SPRINT["min_start"]) leaves it off. The latch drops when `dash` is true, when
## player["sprint_lock"] is true, when stamina is 0, or after STOP_TICKS ticks in a row with `moving` false.
func resolve(mode: String, held: bool, pressed: bool, moving: bool, dash: bool, player: Dictionary) -> bool:
	if mode != "toggle":
		reset()
		return held
	var locked := bool(player.get("sprint_lock", false))
	var stamina := float(player.get("stamina", 0.0))
	if pressed:
		if latched:
			latched = false
		elif not locked and (bool(player.get("sprinting", false)) or stamina >= float(CombatData.SPRINT["min_start"])):
			latched = true
			_still = 0
	if not latched:
		return false
	if dash or locked or stamina <= 0.0:
		reset()
		return false
	if moving:
		_still = 0
	else:
		_still += 1
		if _still >= STOP_TICKS:
			reset()
			return false
	return true


func reset() -> void:
	latched = false
	_still = 0

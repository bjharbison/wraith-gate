class_name Checkpoint
extends RefCounted
## When the checkpoint file is written (M4-15). Pure: no autoload, no node, no
## input, no RNG, no file access. It decides when; main writes.
##
## main notes what happened (a beat began, a door, a zone, the epilogue closed)
## and asks tick() once per simulated tick. start, beat and closed wait for calm;
## a door or zone needs calm and MIN_GAP_TICKS since the last checkpoint and is
## dropped otherwise. The door into Sublevel Seven is noted with must: it is held
## like a beat and ignores the gap.

const MIN_GAP_TICKS := 3600      # 60 s of play between two door or zone checkpoints
const DOWN_HOLD_TICKS := 45      # ticks between Clay falling and the downed screen
const REASONS := ["start", "beat", "door", "zone", "closed"]
const HELD := ["start", "beat", "closed"]   # wait for calm; a door or zone is dropped instead
const SLOT := "auto"

var pending := ""            # a reason waiting for calm ("" for none)
var ticks_since_last := 0    # simulated ticks since the last checkpoint, new game or load; stops at MIN_GAP_TICKS
var _must := false           # pending is a door that is held and ignores the gap (Sublevel Seven)
var _now := ""               # a door or zone noted since the last tick()


## Nothing is hunting Clay and nothing covers the world: not downed, no boss
## fight, not hunted, story_screen == "", not at the title.
static func calm(downed: bool, boss_fight: bool, hunted: bool, story_screen: String, at_title: bool) -> bool:
	return not downed and not boss_fight and not hunted and story_screen == "" and not at_title


## false for a reason not in REASONS and whenever not calm. A HELD reason: true
## when calm. "door" and "zone": calm and ticks_since_last >= MIN_GAP_TICKS.
static func due(reason: String, is_calm: bool, p_ticks_since_last: int) -> bool:
	if not REASONS.has(reason) or not is_calm:
		return false
	if HELD.has(reason):
		return true
	return p_ticks_since_last >= MIN_GAP_TICKS


## A new game (start true: pending = "start") or a load (start false: nothing
## pending). Both: ticks_since_last = 0, _must false, _now "".
func reset(start: bool) -> void:
	pending = "start" if start else ""
	ticks_since_last = 0
	_must = false
	_now = ""


## Something happened this tick. Unknown reason: nothing. A HELD reason replaces
## whatever is pending (and clears _must). A door or zone with must true becomes
## pending with _must set, unless something is already pending. Any other door or
## zone is kept for the next tick() only, and only when nothing is pending.
func note(reason: String, must: bool = false) -> void:
	if not REASONS.has(reason):
		return
	if HELD.has(reason):
		pending = reason
		_must = false
		return
	if pending != "":
		return
	if must:
		pending = reason
		_must = true
		return
	_now = reason


## Once per simulated tick, after the tick's note() calls. Returns the reason to
## write a checkpoint for now, or "".
func tick(is_calm: bool) -> String:
	ticks_since_last = mini(ticks_since_last + 1, MIN_GAP_TICKS)
	var r := pending if pending != "" else _now
	_now = ""
	if r == "":
		return ""
	if not due(r, is_calm, MIN_GAP_TICKS if _must else ticks_since_last):
		return ""   # a pending reason stays; a plain door or zone is gone
	pending = ""
	_must = false
	ticks_since_last = 0
	return r

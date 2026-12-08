class_name BotPlayer
extends RefCounted
## A player that needs no human. Produces the same input dictionary a person
## does, from a small goal planner: survive, fight, collect, clear, done.
## Reads simulation state and never writes it. Uses no RNG.

const SURVIVE_HP := 0.35
const SURVIVE_ENTER := 6.0
const SURVIVE_LEAVE := 9.0
const FIGHT_MARGIN := 2.0
const FIGHT_KEEP := 4.0  # a chosen fight target is kept out to aggro + this (no LOS needed)
const REPATH := 20
const TARGET_REFRESH := 20  # ticks between collect-target re-evaluations
const UNREACHABLE_TRIES := 2
const HEAL_SEEK := 0.6  # look for a cell below this fraction of max hp (M1-15)
const HEAL_RANGE := 16.0  # tiles, straight line
const COMPASS := [
	Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1),
	Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1),
]

var combat: CombatSystem
var grid: WorldGrid
var story: StoryDirector
var clear_all := false

var _path: Array = []
var _path_goal := Vector2(INF, INF)
var _repath := 0
var _surviving := false
var _collect_id := ""
var _collect_refresh := 0
var _empty_paths := {}  # evidence id -> consecutive empty find_path results
var _blocked_id := ""
var _goal := {}
var _fight_id := ""
var _goal_frame := -1
var _heal_id := ""
var _heal_refresh := 0


func _init(p_combat: CombatSystem, p_grid: WorldGrid, p_story: StoryDirector, p_opts: Dictionary = {}) -> void:
	combat = p_combat
	grid = p_grid
	story = p_story
	clear_all = bool(p_opts.get("clear_all", false))


## Drops cached paths and targets (the runner calls this after a restore).
func reset() -> void:
	_path = []
	_path_goal = Vector2(INF, INF)
	_repath = 0
	_surviving = false
	_collect_id = ""
	_collect_refresh = 0
	_goal = {}
	_goal_frame = -1
	_fight_id = ""
	_heal_id = ""
	_heal_refresh = 0


func is_done() -> bool:
	return goal()["kind"] == "done"


## {"kind": "survive|fight|heal|collect|wait|clear|done|blocked", "target": Vector2, "id": String}
## Evaluated once per simulation frame; later calls in the same frame reuse it.
func goal() -> Dictionary:
	if _goal_frame == combat.frame and not _goal.is_empty():
		return _goal
	_goal = _choose()
	_goal_frame = combat.frame
	return _goal


func _choose() -> Dictionary:
	var p: Dictionary = combat.player
	if _all_collected() and (not clear_all or _nearest_hostile(INF) == null):
		return {"kind": "done", "target": p["pos"], "id": ""}
	if _blocked_id != "":
		return {"kind": "blocked", "target": p["pos"], "id": _blocked_id}

	var threat = _nearest_aggro(SURVIVE_LEAVE)
	var low: bool = p["hp"] < p["max_hp"] * SURVIVE_HP
	if not low or threat == null:
		_surviving = false
	elif not _surviving and p["pos"].distance_to(threat["pos"]) <= SURVIVE_ENTER:
		_surviving = true
	if _surviving:
		return {"kind": "survive", "target": threat["pos"], "id": threat["id"]}

	var foe = _fight_target()
	if foe != null:
		return {"kind": "fight", "target": foe["pos"], "id": foe["id"]}

	var pk := _heal_target()
	if not pk.is_empty():
		return {"kind": "heal", "target": pk["pos"], "id": pk["id"]}

	if not _all_collected():
		var ev := _collect_target()
		if _blocked_id != "":
			return {"kind": "blocked", "target": p["pos"], "id": _blocked_id}
		if not ev.is_empty():
			var c := Vector2i(int(ev["cell"][0]), int(ev["cell"][1]))
			return {"kind": "collect", "target": Iso.cell_center(c), "id": ev["id"]}
		if story.state != null:
			# Generation 2: only off-street clues are open; the runner takes
			# them on its next calm tick (M2-5's grant). Stand still meanwhile.
			return {"kind": "wait", "target": p["pos"], "id": ""}

	if clear_all:
		var h = _nearest_hostile(INF)
		if h != null:
			return {"kind": "clear", "target": h["pos"], "id": h["id"]}
	return {"kind": "done", "target": p["pos"], "id": ""}


## Raw input; the runner quantizes it.
func next_input() -> Dictionary:
	var g := goal()
	match g["kind"]:
		"survive":
			return _survive(_enemy(g["id"]))
		"fight":
			return _fight(_enemy(g["id"]))
		"heal", "collect", "clear":
			return {"move": _follow(g["target"]), "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false}
	return {"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false}


# --- tactics ------------------------------------------------------------------

## Kiting: move away along the clearest compass direction, keep shooting,
## dash out of a melee windup aimed at Clay once it is past half its frames.
func _survive(threat: Dictionary) -> Dictionary:
	var p: Dictionary = combat.player
	var input := {"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false}
	var away: Vector2 = (p["pos"] - threat["pos"]).normalized()
	if away == Vector2.ZERO:
		away = -p["facing"]
	var best := Vector2.ZERO
	var best_dot := -INF
	for d in COMPASS:
		var dir: Vector2 = d.normalized()
		if not grid.is_walkable_point(p["pos"] + dir * 1.5):
			continue
		var dot := dir.dot(away)
		if dot > best_dot:
			best_dot = dot
			best = dir
	input["move"] = best
	for e in combat.enemies:
		if not e["alive"] or e["state"] != "windup":
			continue
		var R: Dictionary = CombatData.ROLES[e["role"]]
		if R["kind"] == "melee" and e["pos"].distance_to(p["pos"]) < float(R["range"]) + 1.0 \
				and e["state_frame"] > CombatSystem.windup_frames_of(e) / 2 and p["dash_cd"] == 0:
			input["dash"] = true
			return input
	if p["weapon"] != "pulse":
		if p["action"].is_empty():
			input["swap"] = true
	elif grid.line_of_sight(p["pos"], threat["pos"]):
		input["attack"] = true
	return input


## DemoPilot's tactics and numbers.
func _fight(target: Dictionary) -> Dictionary:
	var p: Dictionary = combat.player
	var to_t: Vector2 = target["pos"] - p["pos"]
	var dist := to_t.length()
	var input := {"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false}

	# Dodge a melee windup aimed at Clay, sideways to the attack.
	for e in combat.enemies:
		if e["alive"] and e["state"] == "windup" and e["pos"].distance_to(p["pos"]) < 2.0 \
				and e["state_frame"] > 20 and p["dash_cd"] == 0:
			input["dash"] = true
			input["move"] = e["attack_dir"].orthogonal()
			return input

	var want := "katana" if dist < 2.0 else "pulse"
	if p["weapon"] != want and p["action"].is_empty():
		input["swap"] = true

	if p["weapon"] == "katana" and dist < 1.4:
		input["move"] = to_t.normalized() * 0.2  # face the target
		input["attack"] = true
	elif p["weapon"] == "pulse" and dist < 8.0 and grid.line_of_sight(p["pos"], target["pos"]):
		input["attack"] = true
		input["move"] = to_t.normalized() * (0.6 if dist > 3.0 else 0.0)
	else:
		input["move"] = _follow(target["pos"])
	return input


## DemoPilot's path following: re-path every 20 ticks or when the path is
## empty (or the goal moved to another cell), pop a waypoint within 0.2 tiles.
func _follow(goal_pos: Vector2) -> Vector2:
	var p: Dictionary = combat.player
	_repath -= 1
	if _repath <= 0 or _path.is_empty() or Iso.cell_of(goal_pos) != Iso.cell_of(_path_goal):
		_path = grid.find_path(p["pos"], goal_pos)
		_path_goal = goal_pos
		_repath = REPATH
	if not _path.is_empty() and p["pos"].distance_to(_path[0]) < 0.2:
		_path.pop_front()
	if _path.is_empty():
		var d: Vector2 = goal_pos - p["pos"]
		return d.normalized() if d.length() > 0.05 else Vector2.ZERO
	return (_path[0] - p["pos"]).normalized()


# --- target choice ------------------------------------------------------------

## Spec rule, plus hysteresis (a run-time correction, see docs/specs/M0-5.md):
## the current target is kept while it is aggro or within its aggro radius +
## FIGHT_KEEP, so the bot does not flip between a fight at the edge of the
## radius and a collect walk that leads back out of it.
func _fight_target():
	var p: Dictionary = combat.player
	var kept := _enemy(_fight_id)
	if not kept.is_empty() and kept["alive"]:
		var KR: Dictionary = CombatData.ROLES[kept["role"]]
		if kept["aggro"] or (not KR["passive"]
				and p["pos"].distance_to(kept["pos"]) <= float(KR["aggro"]) + FIGHT_KEEP):
			return kept
	_fight_id = ""
	var best = null
	var best_d := INF
	for e in combat.enemies:
		if not e["alive"]:
			continue
		var R: Dictionary = CombatData.ROLES[e["role"]]
		var d: float = p["pos"].distance_to(e["pos"])
		var eligible: bool = e["aggro"] or (not R["passive"]
			and d <= float(R["aggro"]) + FIGHT_MARGIN and grid.line_of_sight(p["pos"], e["pos"]))
		if eligible and d < best_d:
			best = e
			best_d = d
	if best != null:
		_fight_id = best["id"]
	return best


## Uncollected evidence with the shortest path. Re-evaluated every
## TARGET_REFRESH ticks; each evaluation counts empty paths per item, and two
## in a row mark that item unreachable.
func _collect_target() -> Dictionary:
	var current := _evidence(_collect_id)
	_collect_refresh -= 1
	if not current.is_empty() and _wanted(current) and _collect_refresh > 0:
		return current
	_collect_refresh = TARGET_REFRESH
	var p: Dictionary = combat.player
	var best := {}
	var best_len := INF
	for ev in story.evidence:
		if not _wanted(ev):
			continue
		var c := Vector2i(int(ev["cell"][0]), int(ev["cell"][1]))
		var n := 0.0
		if Iso.cell_of(p["pos"]) != c:
			var path := grid.find_path(p["pos"], Iso.cell_center(c))
			if path.is_empty():
				_empty_paths[ev["id"]] = int(_empty_paths.get(ev["id"], 0)) + 1
				if _empty_paths[ev["id"]] >= UNREACHABLE_TRIES:
					_blocked_id = ev["id"]
				continue
			n = path.size()
		_empty_paths[ev["id"]] = 0
		if n < best_len:
			best_len = n
			best = ev
	_collect_id = String(best.get("id", ""))
	return best


## A health cell worth a detour (M1-15): the kept one while it lies and Clay is
## hurt; otherwise, below HEAL_SEEK, the nearest by straight distance within
## HEAL_RANGE that has a path, re-picked at most every TARGET_REFRESH ticks.
## An unreachable cell is skipped, never a blocked result.
func _heal_target() -> Dictionary:
	var p: Dictionary = combat.player
	if p["hp"] >= p["max_hp"]:
		_heal_id = ""
		return {}
	if _heal_id != "":
		var kept = combat.pickup_by_id(_heal_id)
		if kept != null:
			return kept
		_heal_id = ""
	if p["hp"] >= p["max_hp"] * HEAL_SEEK or combat.pickups.is_empty():
		return {}
	_heal_refresh -= 1
	if _heal_refresh > 0:
		return {}
	_heal_refresh = TARGET_REFRESH
	var near: Array = []
	for c in combat.pickups:
		var d: float = p["pos"].distance_to(c["pos"])
		if d <= HEAL_RANGE:
			near.append([d, c])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for pair in near:
		var c: Dictionary = pair[1]
		if Iso.cell_of(p["pos"]) == Iso.cell_of(c["pos"]) or not grid.find_path(p["pos"], c["pos"]).is_empty():
			_heal_id = c["id"]
			return c
	return {}


## Generation 1: every pickup collected. Generation 2 (M2-5): no available
## street clue is left to walk to and no off-street clue is available (the
## runner grants those); at beat 14 that is the case open for the accusation.
func _all_collected() -> bool:
	if story.state == null:
		return story.collected_count() >= story.evidence.size()
	for ev in story.evidence:
		if ev["available"] and not ev["collected"]:
			return false
	return true


## An evidence entry worth walking to: generation 1 any uncollected pickup;
## generation 2 an available, unfound clue on the street.
func _wanted(ev: Dictionary) -> bool:
	if ev["collected"]:
		return false
	if story.state == null:
		return true
	return bool(ev.get("available", false)) and String(ev.get("space", "")) == ""


func _nearest_aggro(radius: float):
	var best = null
	var best_d := radius
	for e in combat.enemies:
		if e["alive"] and e["aggro"]:
			var d: float = combat.player["pos"].distance_to(e["pos"])
			if d <= best_d:
				best = e
				best_d = d
	return best


func _nearest_hostile(radius: float):
	var best = null
	var best_d := radius
	for e in combat.enemies:
		if e["alive"] and not CombatData.ROLES[e["role"]]["passive"]:
			var d: float = combat.player["pos"].distance_to(e["pos"])
			if d <= best_d:
				best = e
				best_d = d
	return best


func _enemy(id: String) -> Dictionary:
	for e in combat.enemies:
		if e["id"] == id:
			return e
	return {}


func _evidence(id: String) -> Dictionary:
	if id == "":
		return {}
	for ev in story.evidence:
		if ev["id"] == id:
			return ev
	return {}

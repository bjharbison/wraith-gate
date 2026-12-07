class_name DemoPilot
extends RefCounted
## Scripted player for README captures (`-- --capture=DIR`). Produces the same
## input dictionary a human would, so the capture shows real gameplay rules.
## Not used in normal play.

var combat: CombatSystem
var grid: WorldGrid
var _path: Array = []
var _repath := 0


func _init(p_combat: CombatSystem, p_grid: WorldGrid) -> void:
	combat = p_combat
	grid = p_grid


func next_input() -> Dictionary:
	var p: Dictionary = combat.player
	var target = _nearest()
	if target == null:
		return {"move": Vector2.ZERO}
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
		_repath -= 1
		if _repath <= 0 or _path.is_empty():
			_path = grid.find_path(p["pos"], target["pos"])
			_repath = 20
		if not _path.is_empty():
			if p["pos"].distance_to(_path[0]) < 0.2:
				_path.pop_front()
			if not _path.is_empty():
				input["move"] = (_path[0] - p["pos"]).normalized()
	return input


func _nearest():
	var best = null
	var best_d := INF
	for e in combat.enemies:
		if not e["alive"]:
			continue
		var d: float = combat.player["pos"].distance_to(e["pos"])
		if d < best_d:
			best = e
			best_d = d
	return best

class_name WorldSpaces
extends RefCounted
## The places Clay can be (M1-9): "" is the street (the region grid), anything
## else an interior id. Simulation layer, no nodes. The only thing that moves
## Clay between grids: main.gd and BotRunner both call step() once per tick
## after combat.step(), so the bot can never take a door the player could not.
## The view only reads `current`. Design: docs/REGION.md section 8.

const DOOR_RADIUS := 1.2  # tiles from a door cell (street) or an exit cell (inside)
const NO_CHANGE := "-"

var region: Region
var interiors := {}  # id -> Interior
var current := ""  # "" = the street
var entered_from := Vector2i.ZERO  # the street door cell used to get in


func setup(p_region: Region, layouts: Dictionary) -> void:
	region = p_region
	interiors = {}
	for id in layouts.keys():
		var room := Interior.new()
		room.build(layouts[id])
		interiors[String(id)] = room
	current = ""
	entered_from = region.player_spawn() if region != null else Vector2i.ZERO


## The grid of the current space.
func grid() -> WorldGrid:
	if current != "" and interiors.has(current):
		return interiors[current].grid
	return region.grid


func interior(id: String) -> Interior:
	return interiors.get(id)


func is_inside() -> bool:
	return current != ""


## The interior exists in this build and the story has reached its beat.
func is_door_open(door: Dictionary) -> bool:
	if door.is_empty() or not interiors.has(String(door.get("id", ""))):
		return false
	return region.beat == Region.OPEN_ALL or region.beat >= int(door.get("open_from", 0))


## On the street: the nearest open door within DOOR_RADIUS of pos, else {}.
func door_in_reach(pos: Vector2) -> Dictionary:
	if current != "":
		return {}
	var best := {}
	var best_d := DOOR_RADIUS
	for d in region.data.get("doors", []):
		if not is_door_open(d):
			continue
		var dist := pos.distance_to(Iso.cell_center(d["cell"]))
		if dist <= best_d:
			best = d
			best_d = dist
	return best


## Inside: an exit cell within DOOR_RADIUS of pos.
func exit_in_reach(pos: Vector2) -> bool:
	if current == "" or not interiors.has(current):
		return false
	for cell in interiors[current].exits():
		if pos.distance_to(Iso.cell_center(cell)) <= DOOR_RADIUS:
			return true
	return false


## "" or what Interact would do here: "enter the precinct" / "leave".
func prompt(pos: Vector2) -> String:
	if current == "":
		var d := door_in_reach(pos)
		if d.is_empty():
			return ""
		return "enter " + interiors[String(d["id"])].display_name()
	return "leave" if exit_in_reach(pos) else ""


## Once per tick, after combat.step(). Returns the id of the space entered this
## tick ("" for the street), or NO_CHANGE ("-"). Needs Interact pressed, and
## Clay up, with no action running and not dashing.
func step(combat: CombatSystem, input: Dictionary) -> String:
	if not bool(input.get("interact", false)):
		return NO_CHANGE
	var p: Dictionary = combat.player
	if float(p["hp"]) <= 0.0 or not Dictionary(p["action"]).is_empty() or int(p["dash_frames"]) > 0:
		return NO_CHANGE
	if current == "":
		var d := door_in_reach(p["pos"])
		if d.is_empty():
			return NO_CHANGE
		enter(combat, String(d["id"]))
		return current
	if exit_in_reach(p["pos"]):
		leave(combat)
		return ""
	return NO_CHANGE


## Also used by load and fixtures. Clay stands one tile inside the first exit,
## facing north.
func enter(combat: CombatSystem, interior_id: String) -> void:
	var room: Interior = interiors.get(interior_id)
	if room == null:
		return
	var door := region.door(interior_id)
	if not door.is_empty():
		entered_from = door["cell"]
	current = interior_id
	var first: Vector2i = room.exits()[0]
	combat.enter_space(interior_id, room.grid, Iso.cell_center(first) + Vector2(0, -1))
	combat.player["facing"] = Vector2(0, -1)


## Back on the street at the door cell Clay came in by, facing south.
func leave(combat: CombatSystem) -> void:
	current = ""
	combat.enter_space("", region.grid, Iso.cell_center(entered_from))
	combat.player["facing"] = Vector2(0, 1)


func to_save() -> Dictionary:
	return {"space": current, "entered_from": [entered_from.x, entered_from.y]}


## data: the save's player dictionary. Call on a world whose combat is on the
## street (fresh setup), after the player and zones are applied. A known
## interior is entered (the caller then re-applies the saved position if it is
## walkable there); an unknown one leaves Clay on the street at entered_from,
## or at the region spawn if that cell is not walkable.
func apply_save(data: Dictionary, combat: CombatSystem) -> void:
	current = ""
	var from = data.get("entered_from", null)
	var cell := region.player_spawn()
	if typeof(from) == TYPE_ARRAY and from.size() == 2:
		var c := Vector2i(int(from[0]), int(from[1]))
		if region.grid.is_walkable(c):
			cell = c
	entered_from = cell
	var saved := String(data.get("space", ""))
	if saved == "":
		return
	if interiors.has(saved):
		enter(combat, saved)
	else:
		combat.player["pos"] = Iso.cell_center(entered_from)


## The arena position rule (M3-9), after a load has put Clay back in a room:
## in Sublevel Seven with the Warden not defeated, a position in the arena or
## the lock (y < trigger_y + 1) becomes the room's spawn, so a save made
## mid-fight comes back in the antechamber with the fight fresh.
func keep_out_of_arena(combat: CombatSystem) -> void:
	var B := CombatData.BOSS
	if current != String(B["interior"]) or combat.boss_defeated():
		return
	if float(combat.player["pos"].y) < float(B["trigger_y"]) + 1.0:
		combat.player["pos"] = Iso.cell_center(interiors[current].spawn())

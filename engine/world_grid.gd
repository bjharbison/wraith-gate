class_name WorldGrid
extends RefCounted
## Walkability, pathfinding and line of sight in tile space.
## Deterministic and renderer-free: the 3D view never feeds back into this.

var size := Vector2i.ZERO
var astar := AStarGrid2D.new()
var _blocked := {}  # Vector2i -> true: walls. Stop feet, sight and shots.
var _water := {}  # Vector2i -> true: stops feet only (the canal).


## district: "size", "buildings" (rows starting x, y, w, h) and, optionally,
## "water" (rows x, y, w, h).
func build(district: Dictionary) -> void:
	size = district["size"]
	_blocked.clear()
	_water.clear()
	for b in district["buildings"]:
		for x in range(int(b[0]), int(b[0]) + int(b[2])):
			for y in range(int(b[1]), int(b[1]) + int(b[3])):
				_blocked[Vector2i(x, y)] = true
	for w in district.get("water", []):
		for x in range(int(w[0]), int(w[0]) + int(w[2])):
			for y in range(int(w[1]), int(w[1]) + int(w[3])):
				_water[Vector2i(x, y)] = true
	astar = AStarGrid2D.new()
	astar.region = Rect2i(Vector2i.ZERO, size)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for cell in _blocked.keys():
		astar.set_point_solid(cell, true)
	for cell in _water.keys():
		astar.set_point_solid(cell, true)


## Walls a rectangle of street off, or opens it again (a region gate). Only
## for cells that are street in the authored layout: opening never removes a
## building, because gates and buildings never overlap (tested).
func set_rect_blocked(rect: Rect2i, blocked: bool) -> void:
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var cell := Vector2i(x, y)
			if not in_bounds(cell):
				continue
			if blocked:
				_blocked[cell] = true
			else:
				_blocked.erase(cell)
			astar.set_point_solid(cell, blocked or _water.has(cell))


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func is_walkable(cell: Vector2i) -> bool:
	return in_bounds(cell) and not _blocked.has(cell) and not _water.has(cell)


func is_water(cell: Vector2i) -> bool:
	return _water.has(cell)


## True for walls and for everything outside the map. Water does not block
## sight or shots.
func blocks_sight(cell: Vector2i) -> bool:
	return not in_bounds(cell) or _blocked.has(cell)


## True when a circle of radius r centred on p touches only walkable tiles.
func is_walkable_point(p: Vector2, r: float = 0.3) -> bool:
	for off in [Vector2(-r, -r), Vector2(r, -r), Vector2(-r, r), Vector2(r, r)]:
		if not is_walkable(Iso.cell_of(p + off)):
			return false
	return true


## Moves p by delta, sliding along walls axis by axis. Never ends inside a wall.
func move_and_slide(p: Vector2, delta: Vector2, r: float = 0.3) -> Vector2:
	var out := p
	var try_x := Vector2(out.x + delta.x, out.y)
	if is_walkable_point(try_x, r):
		out = try_x
	var try_y := Vector2(out.x, out.y + delta.y)
	if is_walkable_point(try_y, r):
		out = try_y
	return out


## Tile-space waypoints (cell centres) from a to b, excluding the start cell.
## Empty when unreachable.
func find_path(from: Vector2, to: Vector2) -> Array:
	var a := Iso.cell_of(from)
	var b := Iso.cell_of(to)
	if not is_walkable(a) or not is_walkable(b):
		return []
	var ids := astar.get_id_path(a, b)
	var out: Array = []
	for i in range(1, ids.size()):
		out.append(Iso.cell_center(ids[i]))
	return out


## Grid raycast with half-tile sampling. Buildings block sight; water does not.
func line_of_sight(from: Vector2, to: Vector2) -> bool:
	var dist := from.distance_to(to)
	var steps := maxi(1, ceili(dist / 0.25))
	for i in range(1, steps):
		var p := from.lerp(to, float(i) / steps)
		if blocks_sight(Iso.cell_of(p)):
			return false
	return true


func walkable_cells() -> Array:
	var out: Array = []
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			if is_walkable(c):
				out.append(c)
	return out

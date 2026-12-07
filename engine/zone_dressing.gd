class_name ZoneDressing
extends RefCounted
## Seeded street clutter for a zone (M1-3): bins, crates, hydrants, benches
## against the walls. Presentation only. Its own RNG stream from the seed (never
## Story.rng, never saved), so the same seed always dresses a zone the same way
## and the map itself never changes. Props never block: they are not in the grid.

const DENSITY := {"precinct_row": 0.06, "neon_arcade": 0.11, "helix_plaza": 0.02, "the_stacks": 0.09, "canal_edge": 0.07}  # props per wall-side street tile; default 0.05
const DEFAULT_DENSITY := 0.05
const KEEP_CLEAR := 2.0  # tiles from sites, landmarks, doors, gates, lights, steam vents
const MIN_SPACING := 2.0  # tiles between two props
const WALL_OFFSET := 0.32  # a prop sits this far from its tile centre, toward the wall
const WIDE_ROLES := ["prop.dumpster", "prop.bench"]  # only where the street is 3+ tiles wide
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


## Deterministic for (region layout, zone, seed). [{"role": String, "pos": Vector2, "yaw": float}]
## pos is in tiles; yaw (radians, about +Y) turns the model's +Z front away from the wall.
static func plan(region: Region, zone_id: String, seed: String) -> Array:
	var roles: Array = AssetTable.PROP_SETS.get(zone_id, [])
	if roles.is_empty() or not region.has_zone(zone_id):
		return []
	var small: Array = []
	for r in roles:
		if not WIDE_ROLES.has(r):
			small.append(r)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s::dress::%s" % [seed, zone_id])
	var density := float(DENSITY.get(zone_id, DEFAULT_DENSITY))
	var keep := {}
	for c in keep_clear_cells(region):
		_mark(keep, c)
	var rect := region.zone_rect(zone_id)
	var out: Array = []
	var taken := {}
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			var wall := wall_side(region, cell)
			if wall == Vector2i.ZERO or keep.has(cell):
				continue
			if rng.randf() >= density:
				continue
			if taken.has(cell):
				continue
			var role := String(roles[rng.randi_range(0, roles.size() - 1)])
			if WIDE_ROLES.has(role) and street_width(region, cell, -wall) < 3 and not small.is_empty():
				role = String(small[rng.randi_range(0, small.size() - 1)])
			var away := Vector2(-wall)
			out.append({
				"role": role,
				"pos": Iso.cell_center(cell) + Vector2(wall) * WALL_OFFSET,
				"yaw": atan2(away.x, away.y),
			})
			_mark(taken, cell)
	return out


## The one 4-neighbour direction that is a wall or building, or ZERO if the cell
## is not street or has none or more than one. The map edge counts as a wall;
## water does not.
static func wall_side(region: Region, cell: Vector2i) -> Vector2i:
	var grid := region.grid
	if not grid.is_walkable(cell):
		return Vector2i.ZERO
	var found := Vector2i.ZERO
	var count := 0
	for d in DIRS:
		var n: Vector2i = cell + d
		if not grid.in_bounds(n) or (not grid.is_walkable(n) and not grid.is_water(n)):
			found = d
			count += 1
	return found if count == 1 else Vector2i.ZERO


## Walkable tiles in a line from cell (itself included) in direction dir, up to 3.
static func street_width(region: Region, cell: Vector2i, dir: Vector2i) -> int:
	var n := 0
	var c := cell
	while n < 3 and region.grid.is_walkable(c):
		n += 1
		c += dir
	return n


## Every cell props keep clear of: evidence and encounter sites, landmark cells,
## door cells, gate cells, street lights and steam vents, across the whole region.
static func keep_clear_cells(region: Region) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for id in region.zone_ids():
		var lay := region.layout(id)
		for key in ["evidence_sites", "encounter_sites", "street_lights", "steam_vents"]:
			for c in lay.get(key, []):
				out.append(c)
		for lm in lay.get("landmarks", {}).values():
			out.append(lm["cell"])
	for d in region.data.get("doors", []):
		out.append(d["cell"])
	for gid in region.gate_ids():
		var r: Rect2i = region.gate(gid)["cells"]
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				out.append(Vector2i(x, y))
	return out


## Marks every cell closer than 2 tiles to c (KEEP_CLEAR and MIN_SPACING are
## both 2: on a tile grid that is exactly the 3x3 block around c).
static func _mark(cells: Dictionary, c: Vector2i) -> void:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			cells[c + Vector2i(dx, dy)] = true

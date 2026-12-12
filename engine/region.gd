class_name Region
extends RefCounted
## A region is several zones on one tile grid: the simulation side of the
## streamed world. It owns the WorldGrid, knows which zone a tile is in, opens
## and closes the gates between zones from the story beat, and answers the two
## distance questions everything else asks: which zones should be drawn
## (wanted_zones) and which should be fully simulated (active_zones).
##
## Tile space only; no nodes. The view (RegionView) reads this and never
## writes it. Rules and data shapes: docs/REGION.md.

const OPEN_ALL := -1  # beat value that opens every gate (until M2-8 drives beats)
const LOAD_MARGIN := 32.0  # tiles: draw a zone this close to Clay (the camera sees about 31)
const UNLOAD_MARGIN := 40.0  # tiles: a drawn zone stays until it is this far away
const ACTIVE_MARGIN := 18.0  # tiles: simulate a zone's enemies this close (max aggro 11, plus chase)

var data := {}
var layouts := {}  # zone id -> layout dictionary
var grid := WorldGrid.new()
var beat := OPEN_ALL
var _order: Array = []  # zone ids, data order
var _zones := {}  # id -> zone entry
var _gate_order: Array = []
var _gates := {}  # id -> gate entry
var _open := {}  # gate id -> bool
var _district := {}


static func downtown(start_beat: int = OPEN_ALL) -> Region:
	var r := Region.new()
	r.build(DowntownRegion.REGION, DowntownRegion.layouts(), start_beat)
	return r


## The world a generation version is played in: 1 is the slice street, 2 is
## Downtown. Returns {"district": Dictionary, "grid": WorldGrid, "region":
## Region or null}. main.gd and the bot runner both build their world here,
## so a save or a replay always regenerates the map it was made on.
static func world_for(version: int) -> Dictionary:
	if version >= 2:
		var r := Region.downtown()
		return {"district": r.as_district(), "grid": r.grid, "region": r}
	var g := WorldGrid.new()
	g.build(DistrictData.DOWNTOWN)
	return {"district": DistrictData.DOWNTOWN, "grid": g, "region": null}


## Spawns a world's enemies (M1-8): the region's zone rosters when the world
## is a region, else the slice roster on the district's candidates. new_game,
## load_game and the bot runner all spawn through here, so they cannot drift.
static func spawn_world(world: Dictionary, combat: CombatSystem, rng: RandomNumberGenerator) -> void:
	if world.get("region") != null:
		combat.spawn_region(rng, world["region"])
		combat.spawn_boss_room()  # M3-9: authored, consumes no rng
	else:
		combat.spawn_roster(rng, world["district"]["enemy_candidates"])


func build(region_data: Dictionary, zone_layouts: Dictionary, start_beat: int = OPEN_ALL) -> void:
	data = region_data
	layouts = zone_layouts
	_order.clear()
	_zones.clear()
	_gate_order.clear()
	_gates.clear()
	_open.clear()
	for z in data["zones"]:
		_order.append(String(z["id"]))
		_zones[String(z["id"])] = z
	for g in data["gates"]:
		_gate_order.append(String(g["id"]))
		_gates[String(g["id"])] = g
		_open[String(g["id"])] = true
	_district = _compose()
	grid = WorldGrid.new()
	grid.build(_district)
	beat = OPEN_ALL
	apply_beat(start_beat)


# --- zones ---------------------------------------------------------------------

func size() -> Vector2i:
	return data["size"]


func zone_ids() -> Array:
	return _order.duplicate()


func has_zone(id: String) -> bool:
	return _zones.has(id)


func zone(id: String) -> Dictionary:
	return _zones.get(id, {})


func zone_rect(id: String) -> Rect2i:
	return _zones[id]["rect"] if _zones.has(id) else Rect2i()


func zone_name(id: String) -> String:
	return String(_zones[id]["name"]) if _zones.has(id) else ""


func layout(id: String) -> Dictionary:
	return layouts.get(id, {})


## "" outside the map.
func zone_at(cell: Vector2i) -> String:
	for id in _order:
		if (_zones[id]["rect"] as Rect2i).has_point(cell):
			return id
	return ""


func zone_of(pos: Vector2) -> String:
	return zone_at(Iso.cell_of(pos))


## Tiles from pos to the nearest tile of the zone; 0 inside it.
func distance_to_zone(pos: Vector2, id: String) -> float:
	var r: Rect2i = zone_rect(id)
	var dx := maxf(maxf(float(r.position.x) - pos.x, pos.x - float(r.end.x)), 0.0)
	var dy := maxf(maxf(float(r.position.y) - pos.y, pos.y - float(r.end.y)), 0.0)
	return Vector2(dx, dy).length()


## Zones to draw: the one Clay is in, every zone within LOAD_MARGIN, and any
## zone in `loaded` that is still within UNLOAD_MARGIN (so standing on a line
## never loads and unloads a zone over and over). Data order.
func wanted_zones(pos: Vector2, loaded: Array = []) -> Array:
	var here := zone_of(pos)
	var out: Array = []
	for id in _order:
		var d := distance_to_zone(pos, id)
		if id == here or d <= LOAD_MARGIN or (loaded.has(id) and d <= UNLOAD_MARGIN):
			out.append(id)
	return out


## Zones whose enemies are stepped every tick (M1-8): the one Clay is in and
## any within ACTIVE_MARGIN. Depends on simulation state only, never on what
## the view has loaded, so a replay is exact on any machine.
func active_zones(pos: Vector2) -> Array:
	var here := zone_of(pos)
	var out: Array = []
	for id in _order:
		if id == here or distance_to_zone(pos, id) <= ACTIVE_MARGIN:
			out.append(id)
	return out


# --- gates and beats -------------------------------------------------------------

func gate_ids() -> Array:
	return _gate_order.duplicate()


func gate(id: String) -> Dictionary:
	return _gates.get(id, {})


func is_gate_open(id: String) -> bool:
	return bool(_open.get(id, false))


## The whole gate rule: open from open_from until closed_from (0 = never closes).
static func gate_open_at(g: Dictionary, at_beat: int) -> bool:
	if at_beat == OPEN_ALL:
		return true
	var closes := int(g.get("closed_from", 0))
	return at_beat >= int(g["open_from"]) and (closes == 0 or at_beat < closes)


## Sets every gate from the beat alone, so a save only needs the beat number.
## Returns the ids of the gates that changed.
func apply_beat(new_beat: int) -> Array:
	beat = new_beat
	var changed: Array = []
	for id in _gate_order:
		var want := gate_open_at(_gates[id], new_beat)
		if want != _open[id]:
			_open[id] = want
			grid.set_rect_blocked(_gates[id]["cells"], not want)
			changed.append(id)
	return changed


## Zones joined to `id` by a gate that is open now. Data order.
func neighbors(id: String) -> Array:
	var out: Array = []
	for gid in _gate_order:
		if not _open[gid]:
			continue
		var g: Dictionary = _gates[gid]
		var other := ""
		if g["a"] == id:
			other = g["b"]
		elif g["b"] == id:
			other = g["a"]
		if other != "" and not out.has(other):
			out.append(other)
	out.sort_custom(func(a, b): return _order.find(a) < _order.find(b))
	return out


## Zones Clay can walk to from the start zone through open gates. Data order.
func open_zones() -> Array:
	var seen := {String(data["start_zone"]): true}
	var queue: Array = [String(data["start_zone"])]
	while not queue.is_empty():
		for n in neighbors(queue.pop_front()):
			if not seen.has(n):
				seen[n] = true
				queue.append(n)
	var out: Array = []
	for id in _order:
		if seen.has(id):
			out.append(id)
	return out


func is_zone_open(id: String) -> bool:
	return open_zones().has(id)


# --- content lookups -------------------------------------------------------------

func player_spawn() -> Vector2i:
	return data["player_spawn"]


## {} when unknown. Keys: name, rect (Rect2i), cell (Vector2i), zone.
func landmark(name: String) -> Dictionary:
	for id in _order:
		var marks: Dictionary = layout(id).get("landmarks", {})
		if marks.has(name):
			var out: Dictionary = marks[name].duplicate()
			out["zone"] = id
			return out
	return {}


func landmark_names(zone_id: String = "") -> Array:
	var out: Array = []
	for id in _order:
		if zone_id == "" or zone_id == id:
			out.append_array(layout(id).get("landmarks", {}).keys())
	return out


func door(interior_id: String) -> Dictionary:
	for d in data.get("doors", []):
		if d["id"] == interior_id:
			return d
	return {}


## kind: "evidence_sites", "encounter_sites" or "street_lights". All zones in
## data order when zone_id is "".
func sites(kind: String, zone_id: String = "") -> Array:
	var out: Array = []
	for id in _order:
		if zone_id == "" or zone_id == id:
			out.append_array(layout(id).get(kind, []))
	return out


## The region as one district dictionary: what WorldGrid.build(), the v1 story
## roll and the bot already read. Gates are not in it; they are grid state.
func as_district() -> Dictionary:
	return _district


func _compose() -> Dictionary:
	var buildings: Array = []
	var water: Array = []
	for id in _order:
		buildings.append_array(layout(id).get("buildings", []))
		water.append_array(layout(id).get("water", []))
	buildings.append_array(data.get("borders", []))
	var site_counts := {}
	for id in _order:
		site_counts[id] = layout(id).get("evidence_sites", []).size()
	return {
		"id": String(data["id"]),
		"name": String(data["name"]),
		"size": data["size"],
		"player_spawn": data["player_spawn"],
		"buildings": buildings,
		"water": water,
		"evidence_candidates": sites("evidence_sites"),
		"site_counts": site_counts,  # zone id -> evidence sites; a case's seeded clues index into them (M2-1)
		"enemy_candidates": sites("encounter_sites"),
		"street_lights": sites("street_lights"),
	}

class_name RegionView
extends Node3D
## Streams a region's zones in and out around Clay. Region.wanted_zones()
## decides which zones should exist; this node starts them, builds them a few
## items per frame and frees the ones that fell out of range. It also shows a
## barrier across every closed gate. Read-only: the simulation never asks
## what is loaded.

signal zones_changed(loaded: Array)

const BUILD_ITEMS_PER_FRAME := 10
## Streaming stops building for the frame once this much time has gone (M1-10;
## one item always builds). View only, so wall-clock time may decide it.
const BUILD_MS_PER_FRAME := 4.0
const BACKDROP_MARGIN := 64.0  # tiles of lower city drawn beyond the region's edge
const BACKDROP_Y := -1.6  # below the canal bed
## Omni shadows (M1-10): only the preset's "max_shadowed_lights" visible lamps
## nearest Clay cast one, across every loaded zone, re-picked once he has moved
## SHADOW_REPICK tiles or a zone changed. A preset may ask for at most
## SHADOWED_LIGHTS_MAX (each is six shadow-map faces a frame).
const SHADOW_REPICK := 2.0
const SHADOWED_LIGHTS_MAX := 8

var region: Region
var zones := {}  # zone id -> ZoneView
var gate_views := {}  # gate id -> Node3D
var _preset := {}
var seed := ""  # presentation only: shop names and clutter (ZoneView)
var _shadow_from := Vector2.INF  # where the shadowed lights were last picked


func setup(p_region: Region, p_seed := "") -> void:
	region = p_region
	seed = p_seed
	add_child(make_backdrop(Vector2(region.size())))
	for id in region.gate_ids():
		var cells: Rect2i = region.gate(id)["cells"]
		var root := Node3D.new()
		root.name = "Gate_" + id
		root.position = Vector3(cells.position.x + cells.size.x * 0.5, 0.0, cells.position.y + cells.size.y * 0.5)
		add_child(root)
		var size := Vector3(cells.size.x, 0.0, cells.size.y)
		PrimitiveKit.box(Vector3(0, 1.1, 0), Vector3(size.x - 0.2, 2.2, size.z - 0.2), MaterialLibrary.alpha(Palette.RED, 0.28), root)
		for y in [0.5, 1.2, 1.9]:
			PrimitiveKit.box(Vector3(0, y, 0), Vector3(size.x, 0.12, size.z), MaterialLibrary.emissive(Palette.RED.darkened(0.2), 1.0), root)
		gate_views[id] = root
	_sync_gates()


## The city below the city (M1-5): one plane under the whole map and well past
## its edge, drawn by the backdrop shader. size is the map size in tiles.
static func make_backdrop(size: Vector2) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "Backdrop"
	var plane := PlaneMesh.new()
	plane.size = size + Vector2.ONE * BACKDROP_MARGIN * 2.0
	m.mesh = plane
	m.position = Vector3(size.x * 0.5, BACKDROP_Y, size.y * 0.5)
	m.material_override = MaterialLibrary.backdrop()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Loaded zone ids (built or still building), region data order.
func loaded_ids() -> Array:
	var out: Array = []
	for id in region.zone_ids():
		if zones.has(id):
			out.append(id)
	return out


func is_settled() -> bool:
	for id in zones.keys():
		if not zones[id].is_built():
			return false
	return true


## Call every rendered frame with Clay's tile position.
func update(pos: Vector2) -> void:
	var changed := _retarget(pos)
	var budget := BUILD_ITEMS_PER_FRAME
	# Nearest unfinished zone first, so what Clay walks toward is ready first.
	var pending: Array = []
	for id in loaded_ids():
		if not zones[id].is_built():
			pending.append(id)
	pending.sort_custom(func(a, b): return region.distance_to_zone(pos, a) < region.distance_to_zone(pos, b))
	if not pending.is_empty():
		var zv: ZoneView = zones[pending[0]]
		if zv.build_step(budget, BUILD_MS_PER_FRAME):
			zv.apply_quality(_preset)
			changed = true
	_sync_gates()
	if changed or _shadow_from.distance_to(pos) >= SHADOW_REPICK:
		pick_shadows(pos)
	if changed:
		zones_changed.emit(loaded_ids())


## Blocking: everything wanted at pos exists and is complete when this returns
## (new game, load, fixtures, screenshots).
func load_now(pos: Vector2) -> void:
	_retarget(pos)
	for id in loaded_ids():
		var zv: ZoneView = zones[id]
		while not zv.build_step(1000):
			pass
		zv.apply_quality(_preset)
	_sync_gates()
	pick_shadows(pos)
	zones_changed.emit(loaded_ids())


func apply_quality(preset: Dictionary) -> void:
	_preset = preset
	for id in zones.keys():
		if zones[id].is_built():
			zones[id].apply_quality(preset)
	if _shadow_from != Vector2.INF:
		pick_shadows(_shadow_from)


func budget_lights() -> Array:
	var out: Array = []
	for id in loaded_ids():
		out.append_array(zones[id].budget_lights)
	return out


## The preset's shadow count, clamped; 0 when the preset has omni shadows off.
func shadow_budget() -> int:
	if not bool(_preset.get("omni_shadows", false)):
		return 0
	return clampi(int(_preset.get("max_shadowed_lights", 0)), 0, SHADOWED_LIGHTS_MAX)


## Gives a shadow to the visible lamps of built zones nearest pos, and takes it
## from every other one. View only.
func pick_shadows(pos: Vector2) -> void:
	_shadow_from = pos
	var lights: Array = []
	var points: Array = []
	for id in loaded_ids():
		var zv: ZoneView = zones[id]
		if not zv.is_built():
			continue
		for l in zv.budget_lights:
			l.shadow_enabled = false
			if l.visible:
				lights.append(l)
				points.append(light_tile(l))
	for i in nearest(points, pos, shadow_budget()):
		lights[i].shadow_enabled = true


func shadowed_lights() -> Array:
	var out: Array = []
	for l in budget_lights():
		if l.shadow_enabled:
			out.append(l)
	return out


## A light's place on the tile grid (x, z of its position under this node);
## works before the view is in the tree.
func light_tile(light: Node3D) -> Vector2:
	var t := Transform3D.IDENTITY
	var n: Node = light
	while n != null and n != self:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return Vector2(t.origin.x, t.origin.z)


## Indices of the n points nearest pos; ties keep index order. Pure.
static func nearest(points: Array, pos: Vector2, n: int) -> Array:
	var idx: Array = range(points.size())
	idx.sort_custom(func(a, b):
		var da: float = pos.distance_squared_to(points[a])
		var db: float = pos.distance_squared_to(points[b])
		return da < db or (da == db and a < b))
	return idx.slice(0, maxi(n, 0))


func _retarget(pos: Vector2) -> bool:
	var want := region.wanted_zones(pos, loaded_ids())
	var changed := false
	for id in zones.keys():
		if not want.has(id):
			zones[id].queue_free()
			zones.erase(id)
			MaterialLibrary.forget_look(id)  # M3-15: its per-zone window and mist copies go with it
			changed = true
	for id in want:
		if not zones.has(id):
			var zv := ZoneView.new()
			zv.setup(region, id, seed)
			add_child(zv)
			zones[id] = zv
			changed = true
	return changed


## M3-15: for every zone view, sync_look(CityData.look_id(moods.get(id, ""),
## failed.has(id)), delta, snap). The moods come from main (people_more); the
## view never reads the city.
func sync_looks(moods: Dictionary, failed: Array, delta: float, snap: bool) -> void:
	for id in zones:
		(zones[id] as ZoneView).sync_look(CityData.look_id(String(moods.get(id, "")), failed.has(id)), delta, snap)


func _sync_gates() -> void:
	for id in gate_views.keys():
		gate_views[id].visible = not region.is_gate_open(id)

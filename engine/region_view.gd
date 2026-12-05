class_name RegionView
extends Node3D
## Streams a region's zones in and out around Clay. Region.wanted_zones()
## decides which zones should exist; this node starts them, builds them a few
## items per frame and frees the ones that fell out of range. It also shows a
## barrier across every closed gate. Read-only: the simulation never asks
## what is loaded.

signal zones_changed(loaded: Array)

const BUILD_ITEMS_PER_FRAME := 10
const BACKDROP_MARGIN := 64.0  # tiles of lower city drawn beyond the region's edge
const BACKDROP_Y := -1.6  # below the canal bed

var region: Region
var zones := {}  # zone id -> ZoneView
var gate_views := {}  # gate id -> Node3D
var _preset := {}
var seed := ""  # presentation only: shop names and clutter (ZoneView)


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
		if zv.build_step(budget):
			zv.apply_quality(_preset)
			changed = true
	_sync_gates()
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
	zones_changed.emit(loaded_ids())


func apply_quality(preset: Dictionary) -> void:
	_preset = preset
	for id in zones.keys():
		if zones[id].is_built():
			zones[id].apply_quality(preset)


func budget_lights() -> Array:
	var out: Array = []
	for id in loaded_ids():
		out.append_array(zones[id].budget_lights)
	return out


func _retarget(pos: Vector2) -> bool:
	var want := region.wanted_zones(pos, loaded_ids())
	var changed := false
	for id in zones.keys():
		if not want.has(id):
			zones[id].queue_free()
			zones.erase(id)
			changed = true
	for id in want:
		if not zones.has(id):
			var zv := ZoneView.new()
			zv.setup(region, id, seed)
			add_child(zv)
			zones[id] = zv
			changed = true
	return changed


func _sync_gates() -> void:
	for id in gate_views.keys():
		gate_views[id].visible = not region.is_gate_open(id)

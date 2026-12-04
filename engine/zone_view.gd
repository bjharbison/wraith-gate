class_name ZoneView
extends Node3D
## Draws one zone of a region: ground, water, the walls on its side of a
## border, buildings and street lights. Built a few items per frame
## (build_step) so walking into a new zone never stalls a frame. Read-only:
## nothing here feeds back into the simulation.
##
## Today every building is a BuildingKit stand-in. M1-3 and M1-4 dress zones
## with kit pieces; they change BuildingKit and add dressing steps here.

const GROUND_CHUNK := 4  # tiles; small because lights are assigned per mesh

var zone_id := ""
var region: Region
## Sign and street lights in build order: this zone's part of the light budget.
var budget_lights: Array[OmniLight3D] = []
var building_count := 0
var _steps: Array = []  # pending build items: [kind, payload]
var _built := false


func setup(p_region: Region, p_zone_id: String) -> void:
	region = p_region
	zone_id = p_zone_id
	name = "Zone_" + zone_id
	var rect := region.zone_rect(zone_id)
	var lay := region.layout(zone_id)
	_steps = [["ground", rect]]
	for w in lay.get("water", []):
		_steps.append(["water", w])
	for b in region.data.get("borders", []):
		if rect.has_point(Vector2i(int(b[0]), int(b[1]))):
			_steps.append(["building", b])
	for b in lay.get("buildings", []):
		_steps.append(["building", b])
	for cell in lay.get("street_lights", []):
		_steps.append(["light", cell])
	_built = _steps.is_empty()


func is_built() -> bool:
	return _built


## Builds up to max_items pending items. True once the zone is complete.
func build_step(max_items: int) -> bool:
	var n := 0
	while n < max_items and not _steps.is_empty():
		var step: Array = _steps.pop_front()
		match String(step[0]):
			"ground":
				_build_ground(step[1])
			"water":
				_build_water(step[1])
			"building":
				var b: Array = step[1]
				BuildingKit.build(self, b, int(b[0]) * 1000 + int(b[1]), budget_lights)
				building_count += 1
			"light":
				_build_street_light(step[1])
		n += 1
	_built = _steps.is_empty()
	return _built


## Lights past the preset's cap are hidden in build order (per zone).
func apply_quality(preset: Dictionary) -> void:
	var cap := int(preset.get("max_dynamic_lights", budget_lights.size()))
	var shadows := bool(preset.get("omni_shadows", false))
	for i in budget_lights.size():
		budget_lights[i].visible = i < cap
		budget_lights[i].shadow_enabled = shadows


func _build_ground(rect: Rect2i) -> void:
	var mat := MaterialLibrary.shared("asphalt")
	for cx in range(rect.position.x, rect.end.x, GROUND_CHUNK):
		for cz in range(rect.position.y, rect.end.y, GROUND_CHUNK):
			var w := mini(GROUND_CHUNK, rect.end.x - cx)
			var d := mini(GROUND_CHUNK, rect.end.y - cz)
			var m := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(w, d)
			m.mesh = plane
			m.position = Vector3(cx + w * 0.5, 0.0, cz + d * 0.5)
			m.material_override = mat
			add_child(m)


func _build_water(w: Array) -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(w[2]), float(w[3]))
	m.mesh = plane
	m.position = Vector3(float(w[0]) + float(w[2]) * 0.5, 0.03, float(w[1]) + float(w[3]) * 0.5)
	m.material_override = MaterialLibrary.shared("water")
	add_child(m)
	# A lit edge wherever the water meets a bank (not where two water rows meet),
	# so the quay reads at gameplay zoom.
	var edge := MaterialLibrary.emissive(Palette.CYAN.darkened(0.5), 0.9)
	var x0 := int(w[0])
	var x1 := int(w[0]) + int(w[2])
	for side in [[int(w[1]) - 1, float(w[1])], [int(w[1]) + int(w[3]), float(w[1]) + float(w[3])]]:
		var run_start := -1
		for x in range(x0, x1 + 1):
			var bank: bool = x < x1 and not region.grid.is_water(Vector2i(x, int(side[0])))
			if bank and run_start < 0:
				run_start = x
			elif not bank and run_start >= 0:
				var len := float(x - run_start)
				PrimitiveKit.box(Vector3(run_start + len * 0.5, 0.05, float(side[1])), Vector3(len, 0.06, 0.12), edge, self)
				run_start = -1


func _build_street_light(cell: Vector2i) -> void:
	var lamp := AssetTable.spawn("prop.street_light")
	lamp.position = Iso.to_world(Iso.cell_center(cell))
	add_child(lamp)
	var mood: Dictionary = region.zone(zone_id).get("mood", {})
	for child in lamp.find_children("*", "OmniLight3D", true, false):
		if mood.has("lamp"):
			child.light_color = Palette.get_color(String(mood["lamp"]))
		budget_lights.append(child)

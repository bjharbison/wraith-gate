class_name ZoneView
extends Node3D
## Draws one zone of a region: ground, water, the walls on its side of a
## border, buildings and street lights. Built a few items per frame
## (build_step) so walking into a new zone never stalls a frame. Read-only:
## nothing here feeds back into the simulation.
##
## Build order: ground, water, lane paint, buildings (kit pieces with signs
## where AssetTable.BUILDING_KINDS knows the kind), kerbs, street lights, seeded
## clutter (ZoneDressing) and one small flavour step per zone. The seed only
## changes presentation (shop names, clutter); walls never move.

const GROUND_CHUNK := 4  # tiles; small because lights are assigned per mesh

var zone_id := ""
var region: Region
## Sign and street lights in build order: this zone's part of the light budget.
var budget_lights: Array[OmniLight3D] = []
var building_count := 0
var prop_count := 0
var seed := ""
var _steps: Array = []  # pending build items: [kind, payload]
var _built := false


func setup(p_region: Region, p_zone_id: String, p_seed := "") -> void:
	region = p_region
	zone_id = p_zone_id
	seed = p_seed
	name = "Zone_" + zone_id
	var rect := region.zone_rect(zone_id)
	var lay := region.layout(zone_id)
	_steps = [["ground", rect]]
	for w in lay.get("water", []):
		_steps.append(["water", w])
	_steps.append(["paint", rect])
	var rows: Array = []
	for b in region.data.get("borders", []):
		if rect.has_point(Vector2i(int(b[0]), int(b[1]))):
			rows.append(b)
	rows.append_array(lay.get("buildings", []))
	for b in rows:
		_steps.append(["building", b])
	for b in rows:
		if _wants_kerb(b):
			_steps.append(["kerb", b])
	for cell in lay.get("street_lights", []):
		_steps.append(["light", cell])
	for p in ZoneDressing.plan(region, zone_id, seed):
		_steps.append(["prop", p])
	_steps.append(["flavour", zone_id])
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
			"paint":
				_build_paint(step[1])
			"building":
				var b: Array = step[1]
				BuildingKit.build(self, b, int(b[0]) * 1000 + int(b[1]), budget_lights, _sign_opts(b))
				building_count += 1
			"kerb":
				_build_kerb(step[1])
			"light":
				_build_street_light(step[1])
			"prop":
				_build_prop(step[1])
			"flavour":
				_build_flavour()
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
	var lamp := AssetTable.spawn("prop.streetlight")
	lamp.name = "StreetLight"
	lamp.position = Iso.to_world(Iso.cell_center(cell))
	# The kit lamp's arm points along -X; turn it out over the street.
	var away := Vector2(-ZoneDressing.wall_side(region, cell))
	if away == Vector2.ZERO:
		away = Vector2(1, 0)
	lamp.rotation.y = atan2(away.y, -away.x)
	add_child(lamp)
	var box := BuildingKit.aabb_of(lamp)
	var light := OmniLight3D.new()
	light.position = Vector3(box.position.x + 0.2, box.end.y - 0.25, 0.0) if box.size.y > 0.5 else Vector3(0, 3.4, 0)
	var mood: Dictionary = region.zone(zone_id).get("mood", {})
	light.light_color = Palette.get_color(String(mood["lamp"])) if mood.has("lamp") else Palette.LAMP_LIGHT
	light.light_energy = 2.2
	light.omni_range = 6.0
	light.shadow_enabled = false
	lamp.add_child(light)
	budget_lights.append(light)


# --- dressing (M1-3) ---------------------------------------------------------------

## Kit pieces and stand-in facades bring their own base; walls and containers
## get a kerb slab here. Blocking props sit on the street.
func _wants_kerb(b: Array) -> bool:
	var kind := String(b[6]) if b.size() > 6 else ""
	return kind in BuildingKit.WALL_KINDS or kind == "container"


func _build_kerb(b: Array) -> void:
	var w := float(b[2])
	var d := float(b[3])
	PrimitiveKit.box(Vector3(float(b[0]) + w * 0.5, 0.04, float(b[1]) + d * 0.5), Vector3(w + 0.25, 0.08, d + 0.25), MaterialLibrary.shared("curb"), self)


## Which face a building's sign goes on, and the shop name for a signed row.
func _sign_opts(b: Array) -> Dictionary:
	var x := int(b[0])
	var y := int(b[1])
	var w := int(b[2])
	var h := int(b[3])
	var south := 0
	for i in range(x, x + w):
		if region.grid.is_walkable(Vector2i(i, y + h)):
			south += 1
	var east := 0
	for j in range(y, y + h):
		if region.grid.is_walkable(Vector2i(x + w, j)):
			east += 1
	var face := "south"
	if south * 2 < w and east * 2 >= h:
		face = "east"
	var opts := {"face": face}
	if String(b[5]) != "":
		opts["sign_text"] = SignNames.pick(zone_id, seed, x, y)
	return opts


func _build_prop(p: Dictionary) -> void:
	var n := AssetTable.spawn(String(p["role"]))
	if n == null:
		return
	n.name = "Prop"
	n.position = Iso.to_world(p["pos"])
	n.rotation.y = float(p["yaw"])
	add_child(n)
	prop_count += 1


## Lane dashes down the middle of every street run at least 4 tiles wide (and
## no wider than 6, so squares stay plain) and 8 long, plus a zebra crossing at
## each gate mouth. One MultiMeshInstance3D: one draw call for the whole zone.
func _build_paint(rect: Rect2i) -> void:
	var xforms: Array[Transform3D] = []
	for horizontal in [true, false]:
		var runs := {}  # "centre" -> {along index: true}
		var outer := rect.size.x if horizontal else rect.size.y
		for a in outer:
			var b := 0
			var inner := rect.size.y if horizontal else rect.size.x
			while b < inner:
				var start := b
				while b < inner and _walk(rect, horizontal, a, b):
					b += 1
				var width := b - start
				if width >= 4 and width <= 6:
					var key := "%.1f" % ((start + b) * 0.5)
					if not runs.has(key):
						runs[key] = {}
					runs[key][a] = true
				b += 1
		for key in runs.keys():
			var centre := float(key)
			var along: Array = runs[key].keys()
			along.sort()
			var i := 0
			while i < along.size():
				var j := i
				while j + 1 < along.size() and int(along[j + 1]) == int(along[j]) + 1:
					j += 1
				if j - i + 1 >= 8:
					for k in range(i + 1, j, 2):
						var a0 := float(along[k]) + 0.5
						var pos := Vector3(rect.position.x + a0, 0.012, rect.position.y + centre) if horizontal else Vector3(rect.position.x + centre, 0.012, rect.position.y + a0)
						var basis := Basis.from_scale(Vector3(0.9, 1.0, 0.08)) if horizontal else Basis.from_scale(Vector3(0.08, 1.0, 0.9))
						xforms.append(Transform3D(basis, pos))
				i = j + 1
	for gid in region.gate_ids():
		var g := region.gate(gid)
		if g["a"] != zone_id and g["b"] != zone_id:
			continue
		var cells: Rect2i = g["cells"]
		var along_x := cells.size.x < cells.size.y  # the passage runs east-west
		var mouths: Array = []
		if along_x:
			mouths = [cells.position.x - 1, cells.end.x]
		else:
			mouths = [cells.position.y - 1, cells.end.y]
		for m in mouths:
			var span := cells.size.y if along_x else cells.size.x
			for s in span * 2:
				var t := (s + 0.5) * 0.5
				var cell := Vector2i(int(m), cells.position.y + int(t)) if along_x else Vector2i(cells.position.x + int(t), int(m))
				if not rect.has_point(cell):
					continue
				var pos := Vector3(m + 0.5, 0.012, cells.position.y + t) if along_x else Vector3(cells.position.x + t, 0.012, m + 0.5)
				var basis := Basis.from_scale(Vector3(0.85, 1.0, 0.22)) if along_x else Basis.from_scale(Vector3(0.22, 1.0, 0.85))
				xforms.append(Transform3D(basis, pos))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var quad := BoxMesh.new()
	quad.size = Vector3(1.0, 0.02, 1.0)
	mm.mesh = quad
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Paint"
	mmi.multimesh = mm
	mmi.material_override = MaterialLibrary.emissive(Palette.YELLOW, 0.4)
	add_child(mmi)


func _walk(rect: Rect2i, horizontal: bool, a: int, b: int) -> bool:
	var cell := Vector2i(rect.position.x + a, rect.position.y + b) if horizontal else Vector2i(rect.position.x + b, rect.position.y + a)
	return region.grid.is_walkable(cell)


## Small and cheap: the precinct's roof beacons; the Arcade's bulb strings over
## Lantern Street and the awning over the Lantern's door.
func _build_flavour() -> void:
	var lay := region.layout(zone_id)
	var marks: Dictionary = lay.get("landmarks", {})
	if marks.has("precinct"):
		var r: Rect2i = marks["precinct"]["rect"]
		var top := _height_of(r) + 0.25
		var c := Vector3(r.position.x + r.size.x * 0.5, top, r.position.y + r.size.y - 1.2)
		PrimitiveKit.box(c + Vector3(-0.5, 0, 0), Vector3(0.45, 0.3, 0.3), MaterialLibrary.emissive(Palette.CYAN.lerp(Color(0.2, 0.35, 1.0), 0.6), 3.0), self).name = "BeaconBlue"
		PrimitiveKit.box(c + Vector3(0.5, 0, 0), Vector3(0.45, 0.3, 0.3), MaterialLibrary.emissive(Palette.RED, 3.0), self).name = "BeaconRed"
	if marks.has("paper_lantern"):
		_build_bulbs()
		var lr: Rect2i = marks["paper_lantern"]["rect"]
		var door_x := lr.position.x + lr.size.x * 0.5
		for d in region.data.get("doors", []):
			if d["landmark"] == "paper_lantern":
				door_x = float(d["cell"].x) + 0.5
		# Below the name board (centred 2.2 up), so its glow never covers the letters.
		PrimitiveKit.box(Vector3(door_x, 1.55, lr.end.y + 0.35), Vector3(3.2, 0.06, 0.7), MaterialLibrary.emissive(Palette.MAGENTA.darkened(0.3), 0.9), self).name = "Awning"


## Strings of bulbs across Lantern Street (the street the Row gate opens onto)
## every 8 tiles, 4.2 up, cycling magenta, cyan and yellow.
func _build_bulbs() -> void:
	var g := region.gate("row_arcade")
	if g.is_empty():
		return
	var cells: Rect2i = g["cells"]
	var rect := region.zone_rect(zone_id)
	var cols := [Palette.MAGENTA, Palette.CYAN, Palette.YELLOW]
	var xforms: Array[Transform3D] = []
	var colours: Array[Color] = []
	var y0 := float(cells.position.y)
	var y1 := float(cells.end.y)
	for x in range(cells.end.x + 4, rect.end.x, 8):
		var open := true
		for y in range(cells.position.y, cells.end.y):
			if not region.grid.is_walkable(Vector2i(x, y)):
				open = false
		if not open:
			continue
		var n := int((y1 - y0) / 0.5) + 1
		for i in n:
			var t := float(i) / float(n - 1)
			var sag := sin(t * PI) * 0.35
			xforms.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.12), Vector3(x + 0.5, 4.2 - sag, y0 + t * (y1 - y0))))
			colours.append(cols[(i + x / 8) % cols.size()])
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	bulb.radial_segments = 6
	bulb.rings = 3
	mm.mesh = bulb
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colours[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Bulbs"
	mmi.multimesh = mm
	mmi.material_override = MaterialLibrary.bulbs()
	add_child(mmi)


func _height_of(r: Rect2i) -> float:
	for b in region.layout(zone_id).get("buildings", []):
		if int(b[0]) == r.position.x and int(b[1]) == r.position.y:
			return float(b[4])
	return 4.0

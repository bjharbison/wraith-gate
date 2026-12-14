class_name InteriorView
extends Node3D
## Draws one Interior (M1-9): floor, every layout row through BuildingKit,
## ceiling lamps from the layout's street_lights, and outer walls on the north
## and west edges only. No ceiling and no south or east walls: the fixed camera
## looks in from there. View only: reads the layout, never the simulation.

const WALL_HEIGHT := 3.3
const LAMP_HEIGHT := 2.8
const CHUNK := 4  # floor tiles per mesh side: lights are assigned per mesh

var interior: Interior
var budget_lights: Array[OmniLight3D] = []
var rows := 0  # layout rows built
var look_id := ""  # M3-15: the look last applied (a room takes its street door's zone's)


func setup(p_interior: Interior) -> void:
	interior = p_interior
	name = "Interior_" + interior.id
	var layout := interior.layout
	var size: Vector2i = layout["size"]
	_build_floor(size)
	_build_outer_walls(size)
	var i := 0
	var group := "in:" + interior.id
	MaterialLibrary.forget_look(group)  # a room is drawn by one view at a time
	MaterialLibrary.open_look_group(group)
	for b in layout.get("buildings", []):
		BuildingKit.build(self, b, i, budget_lights)
		i += 1
	MaterialLibrary.close_look_group()
	rows = i
	_build_water(layout.get("water", []))
	var lamp := Palette.get_color(String(layout.get("mood", {}).get("lamp", "LAMP_LIGHT")))
	for cell in layout.get("street_lights", []):
		var light := OmniLight3D.new()
		light.light_color = lamp
		light.light_energy = 3.0
		light.omni_range = 8.5
		light.position = Iso.to_world(Iso.cell_center(cell), LAMP_HEIGHT)
		add_child(light)
		budget_lights.append(light)
	_build_lamp_shades(layout)
	_build_exit_marks()


## M3-15: rooms take sign_dim only, at once (no ease, no fog or window change),
## when id differs from the last one applied.
func sync_look(id: String) -> void:
	if id == look_id:
		return
	look_id = id
	var row := CityData.look_of(id, id == "fallen")
	MaterialLibrary.set_look("in:" + interior.id, float(row["sign_dim"]), MaterialLibrary.LOOK_WINDOW_NEUTRAL, 1.0, 0.0)


func apply_quality(preset: Dictionary) -> void:
	var cap := int(preset.get("max_dynamic_lights", budget_lights.size()))
	var shadows := bool(preset.get("omni_shadows", false))
	for i in budget_lights.size():
		budget_lights[i].visible = i < cap
		budget_lights[i].shadow_enabled = shadows


func _build_floor(size: Vector2i) -> void:
	var mat := MaterialLibrary.shared("floor_office")
	for cx in range(0, size.x, CHUNK):
		for cz in range(0, size.y, CHUNK):
			var m := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			var w := mini(CHUNK, size.x - cx)
			var d := mini(CHUNK, size.y - cz)
			plane.size = Vector2(w, d)
			m.mesh = plane
			m.position = Vector3(cx + w * 0.5, 0.0, cz + d * 0.5)
			m.material_override = mat
			add_child(m)
	# A thin dark lip on the open south and east edges, so the floor reads as a cut.
	var lip := MaterialLibrary.shared("office_trim")
	PrimitiveKit.box(Vector3(size.x * 0.5, -0.1, size.y + 0.05), Vector3(size.x + 0.3, 0.2, 0.1), lip, self)
	PrimitiveKit.box(Vector3(size.x + 0.05, -0.1, size.y * 0.5), Vector3(0.1, 0.2, size.y), lip, self)


## North and west walls stand outside the grid. Never occluders: they are
## behind everything from the camera's side. The office window is cut into the
## north wall above the "office_window" landmark.
func _build_outer_walls(size: Vector2i) -> void:
	var wall := MaterialLibrary.shared("office_wall")
	var t := 0.3
	var win: Dictionary = interior.landmark("office_window")
	var north := Node3D.new()
	north.name = "NorthWall"
	add_child(north)
	if win.is_empty():
		PrimitiveKit.box(Vector3(size.x * 0.5 - t * 0.5, WALL_HEIGHT * 0.5, -t * 0.5), Vector3(size.x + t, WALL_HEIGHT, t), wall, north)
	else:
		var r: Rect2i = win["rect"]
		var x0 := float(r.position.x)
		var x1 := float(r.end.x)
		var sill := 1.0
		var head := sill + 1.2
		PrimitiveKit.box(Vector3((x0 - t) * 0.5, WALL_HEIGHT * 0.5, -t * 0.5), Vector3(x0 + t, WALL_HEIGHT, t), wall, north)
		PrimitiveKit.box(Vector3((x1 + size.x) * 0.5, WALL_HEIGHT * 0.5, -t * 0.5), Vector3(size.x - x1, WALL_HEIGHT, t), wall, north)
		PrimitiveKit.box(Vector3((x0 + x1) * 0.5, sill * 0.5, -t * 0.5), Vector3(x1 - x0, sill, t), wall, north)
		PrimitiveKit.box(Vector3((x0 + x1) * 0.5, (head + WALL_HEIGHT) * 0.5, -t * 0.5), Vector3(x1 - x0, WALL_HEIGHT - head, t), wall, north)
		# The glass: the Row's sodium light coming through the rain.
		var glass := MaterialLibrary.emissive(Palette.MOOD_ROW_LAMP.darkened(0.45), 1.3)
		var pane := PrimitiveKit.box(Vector3((x0 + x1) * 0.5, (sill + head) * 0.5, -t * 0.5), Vector3(x1 - x0, head - sill, 0.05), glass, north)
		pane.name = "Window"
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var west := PrimitiveKit.box(Vector3(-t * 0.5, WALL_HEIGHT * 0.5, size.y * 0.5), Vector3(t, WALL_HEIGHT, size.y), wall, self)
	west.name = "WestWall"


## Water rows (M3-9: Sublevel Seven's aperture well and pylon sockets): a
## quad on the wet water surface just over the floor (the floor is one plane,
## so a quad under it would not show) inside a thin dark rim, so the cells
## Clay cannot stand on read as holes. View only.
func _build_water(rects: Array) -> void:
	if rects.is_empty():
		return
	var mat := MaterialLibrary.surface("water", Palette.MOOD_SUBLEVEL_LAMP)
	var rim := MaterialLibrary.shared("office_trim")
	for r in rects:
		var x := float(r[0])
		var y := float(r[1])
		var w := float(r[2])
		var d := float(r[3])
		var lip := PrimitiveKit.box(Vector3(x + w * 0.5, 0.006, y + d * 0.5), Vector3(w + 0.16, 0.012, d + 0.16), rim, self)
		lip.name = "WaterRim"
		lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(w, d)
		m.mesh = plane
		m.material_override = mat
		m.position = Vector3(x + w * 0.5, 0.014, y + d * 0.5)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.name = "Water"
		add_child(m)


## M3-10: a layout with "lamp_shade": "paper" (the Lantern) hangs a lit paper
## sphere at each ceiling lamp, so the lamps that light the room are seen.
func _build_lamp_shades(layout: Dictionary) -> void:
	if String(layout.get("lamp_shade", "")) != "paper":
		return
	var lamp := Palette.get_color(String(layout.get("mood", {}).get("lamp", "LAMP_LIGHT")))
	var mat := MaterialLibrary.emissive(lamp, 1.8)
	for cell in layout.get("street_lights", []):
		var m := PrimitiveKit.sphere(self, Iso.to_world(Iso.cell_center(cell), LAMP_HEIGHT - 0.25), 0.26, mat)
		m.name = "PaperLamp"
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A warm strip on the floor at the exit cells, so the way out reads.
func _build_exit_marks() -> void:
	var mat := MaterialLibrary.emissive(Palette.MOOD_OFFICE_LAMP, 0.9)
	for cell in interior.exits():
		var c := Iso.cell_center(cell)
		var m := PrimitiveKit.box(Iso.to_world(c + Vector2(0, 0.35), 0.01), Vector3(0.9, 0.02, 0.2), mat, self)
		m.name = "Exit"
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

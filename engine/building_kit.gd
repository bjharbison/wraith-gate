class_name BuildingKit
extends RefCounted
## Code-built stand-in buildings, shared by the slice street and the region's
## zones. One row of layout data in, one occluder body out. M1-3 and M1-4
## replace kinds with kit pieces here, one kind at a time; a kind this file
## does not know keeps the plain facade, so new layout data never breaks.
##
## Row: [x, y, w, h, height, sign colour key or "", kind (optional)].
## Every body carries the "fade_materials" meta the camera's occlusion fade uses.

const WALL_KINDS := ["overline", "tower_wall", "arcade_wall", "stacks_wall"]
const LOW_KINDS := ["fence", "post"]
const CONTAINER_COLORS := ["CONTAINER_RUST", "CONTAINER_TEAL", "CONTAINER_OCHRE", "CONTAINER_SLATE"]


## Builds one row under parent and returns its body. key feeds the window and
## colour hashes (presentation only, never an RNG). A sign's light is appended
## to lights, the caller's budget list.
static func build(parent: Node3D, b: Array, key: int, lights: Array) -> Node3D:
	var kind := String(b[6]) if b.size() > 6 else ""
	if kind == "container":
		return _container(parent, b, key)
	if kind in LOW_KINDS:
		return _low(parent, b)
	if kind in WALL_KINDS:
		return _wall(parent, b)
	return _facade(parent, b, key, lights)


static func _body(parent: Node3D, b: Array) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := StaticBody3D.new()
	body.collision_layer = CameraRig.OCCLUDER_LAYER
	body.collision_mask = 0
	body.position = Vector3(float(b[0]) + w * 0.5, height * 0.5, float(b[1]) + d * 0.5)
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, height, d)
	shape.shape = box
	body.add_child(shape)
	return body


## A shipping container stack: one box per level, colour from a hash.
static func _container(parent: Node3D, b: Array, key: int) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := _body(parent, b)
	var fade: Array = []
	var levels := maxi(1, roundi(height / 2.6))
	var step := height / levels
	for i in levels:
		var hsh := absi(hash("c:%d:%d" % [key, i]))
		var col := Palette.get_color(CONTAINER_COLORS[hsh % CONTAINER_COLORS.size()])
		var mat := MaterialLibrary.solid(col, 0.7)
		fade.append(mat)
		var inset := 0.06 * float((hsh / 7) % 3)
		PrimitiveKit.box(Vector3(0, -height * 0.5 + step * (i + 0.5), 0), Vector3(w - 0.1 - inset, step - 0.06, d - 0.1 - inset), mat, body)
	body.set_meta("fade_materials", fade)
	return body


## Fences and security posts: too low to hide Clay, so no occluder body.
static func _low(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := Node3D.new()
	root.position = Vector3(float(b[0]) + w * 0.5, 0.0, float(b[1]) + d * 0.5)
	parent.add_child(root)
	PrimitiveKit.box(Vector3(0, height * 0.5, 0), Vector3(w - 0.3, height, d - 0.3), MaterialLibrary.shared("pole"), root)
	PrimitiveKit.box(Vector3(0, height + 0.04, 0), Vector3(w - 0.2, 0.08, d - 0.2), MaterialLibrary.emissive(Palette.CYAN.darkened(0.6), 0.5), root)
	return root


## Zone walls and the Overline: a plain slab with one trim line, no windows.
static func _wall(parent: Node3D, b: Array) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := _body(parent, b)
	var mat := MaterialLibrary.unique("facade_roof")
	var trim := MaterialLibrary.emissive(Palette.CYAN.darkened(0.55), 0.8)
	PrimitiveKit.box(Vector3.ZERO, Vector3(w, height, d), mat, body)
	PrimitiveKit.box(Vector3(0, height * 0.5 - 0.3, 0), Vector3(w + 0.06, 0.1, d + 0.06), trim, body)
	body.set_meta("fade_materials", [mat, trim])
	return body


static func _facade(parent: Node3D, b: Array, idx: int, lights: Array) -> StaticBody3D:
	var x := float(b[0])
	var y := float(b[1])
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var sign_key := String(b[5])
	var center := Vector3(x + w * 0.5, height * 0.5, y + d * 0.5)

	var body := StaticBody3D.new()
	body.collision_layer = CameraRig.OCCLUDER_LAYER
	body.collision_mask = 0
	body.position = center
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, height, d)
	shape.shape = box
	body.add_child(shape)

	var fade: Array = []
	var facade := MaterialLibrary.unique("facade")
	fade.append(facade)
	PrimitiveKit.box(Vector3.ZERO, Vector3(w, height, d), facade, body)
	var roof := MaterialLibrary.unique("facade_roof")
	fade.append(roof)
	PrimitiveKit.box(Vector3(0, height * 0.5 + 0.06, 0), Vector3(w + 0.1, 0.12, d + 0.1), roof, body)
	PrimitiveKit.box(Vector3(-w * 0.2, height * 0.5 + 0.35, -d * 0.15), Vector3(0.8, 0.5, 0.6), roof, body)

	# Window bands on the two camera-facing sides (+Z south, +X east).
	# Lit/unlit and colour come from a hash, not an RNG, so the view can never
	# touch a simulation stream.
	var floors := int(height / 0.9)
	for f in range(1, floors):
		var fy := -height * 0.5 + f * 0.9
		var hsh := absi(hash("%d:%d" % [idx, f]))
		if hsh % 3 != 0:
			var col := Palette.CYAN if hsh % 2 == 0 else Palette.YELLOW
			var win := MaterialLibrary.emissive(col.darkened(0.4), 0.8)
			fade.append(win)
			PrimitiveKit.box(Vector3(0, fy, d * 0.5 + 0.02), Vector3(w - 0.7, 0.16, 0.04), win, body)
		if (hsh / 3) % 3 != 0:
			var col2 := Palette.YELLOW if hsh % 2 == 0 else Palette.CYAN
			var win2 := MaterialLibrary.emissive(col2.darkened(0.4), 0.8)
			fade.append(win2)
			PrimitiveKit.box(Vector3(w * 0.5 + 0.02, fy, 0), Vector3(0.04, 0.16, d - 0.7), win2, body)

	# Curb slab (visual only; outside the fade set).
	PrimitiveKit.box(Vector3(center.x, 0.04, center.z), Vector3(w + 0.5, 0.08, d + 0.5), MaterialLibrary.shared("curb"), parent)

	if sign_key != "":
		var col: Color = Palette.SIGNS[sign_key]
		var sign_mat := MaterialLibrary.emissive(col, 3.0)
		fade.append(sign_mat)
		PrimitiveKit.box(Vector3(w * 0.5 - 0.5, -height * 0.5 + 1.7, d * 0.5 + 0.12), Vector3(0.24, 1.3, 0.14), sign_mat, body)
		PrimitiveKit.box(Vector3(-w * 0.1, -height * 0.5 + 0.95, d * 0.5 + 0.06), Vector3(w * 0.5, 0.12, 0.06), sign_mat, body)
		var light := OmniLight3D.new()
		light.light_color = col
		light.light_energy = 2.6
		light.omni_range = 6.5
		light.position = Vector3(x + w - 0.5, 1.8, y + d + 0.9)
		parent.add_child(light)
		lights.append(light)
	body.set_meta("fade_materials", fade)
	return body

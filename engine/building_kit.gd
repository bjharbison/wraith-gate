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
const PROP_KINDS := ["car", "cart", "stop_shelter"]  # blocking props: code-built or a fitted vehicle
const KIT_PIECE_MAX := 7.0  # tiles: a longer lot side is split so no piece stretches past ~1.4x
const SIGN_HEIGHT := 2.2  # board centre above the street
const VEHICLE_ROLES := ["vehicle.police", "vehicle.sedan"]
## Landmark kinds without a sign key still get a lit board in this colour.
const LANDMARK_SIGN_COLOURS := {"morgue": "cyan"}


## Builds one row under parent and returns its body. key feeds the window and
## colour hashes (presentation only, never an RNG). A sign's light is appended
## to lights, the caller's budget list.
## opts (from ZoneView, optional): "face" ("south" or "east") is the side the
## sign board goes on; "sign_text" is the shop name for a row with a sign key.
static func build(parent: Node3D, b: Array, key: int, lights: Array, opts := {}) -> Node3D:
	var kind := String(b[6]) if b.size() > 6 else ""
	if kind == "car":
		return _car(parent, b, key)
	if kind == "cart":
		return _cart(parent, b)
	if kind == "stop_shelter":
		return _stop_shelter(parent, b)
	if AssetTable.BUILDING_KINDS.has(kind):
		return _kit_building(parent, b, key, lights, opts)
	if kind == "container":
		return _container(parent, b, key)
	if kind in LOW_KINDS:
		return _low(parent, b)
	if kind in WALL_KINDS:
		return _wall(parent, b)
	return _facade(parent, b, key, lights)


## Merged AABB of every mesh under node, in node's own space (its own
## transform left out unless include_self). Works outside the tree; meshes under
## bone attachments are skipped (they are not posed outside the tree).
static func aabb_of(node: Node, include_self := false) -> AABB:
	var out := AABB()
	var first := true
	var start := Transform3D.IDENTITY
	if include_self and node is Node3D:
		start = (node as Node3D).transform
	var stack: Array = [[node, start]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is MeshInstance3D and n.mesh != null:
			var box: AABB = xf * n.mesh.get_aabb()
			out = box if first else out.merge(box)
			first = false
		elif n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
			var mbox: AABB = xf * n.multimesh.get_aabb()
			out = mbox if first else out.merge(mbox)
			first = false
		for c in n.get_children():
			if not c is BoneAttachment3D:
				stack.append([c, xf * c.transform if c is Node3D else xf])
	return out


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


# --- kit buildings (M1-3) ---------------------------------------------------------

## A kit model scaled (non-uniformly) so its footprint is w x d tiles and its height is `height`,
## standing on y = 0, centred on the origin. null if the role has no model.
static func fit(role: String, w: float, d: float, height: float) -> Node3D:
	if not AssetTable.MODELS.has(role):
		return null
	var inst := AssetTable.spawn(role)
	if inst == null:
		return null
	var box := aabb_of(inst)
	if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
		inst.free()
		return null
	var wrapper := Node3D.new()
	wrapper.name = "Kit"
	wrapper.add_child(inst)
	inst.position = Vector3(-(box.position.x + box.size.x * 0.5), -box.position.y, -(box.position.z + box.size.z * 0.5))
	wrapper.scale = Vector3(w / box.size.x, height / box.size.y, d / box.size.z)
	return wrapper


## Pieces a lot is cut into: [[x offset, z offset, w, d], ...] in tiles from the
## lot's north-west corner. A side longer than KIT_PIECE_MAX is split evenly.
static func kit_pieces(w: float, d: float) -> Array:
	var nx := maxi(1, ceili(w / KIT_PIECE_MAX))
	var nz := maxi(1, ceili(d / KIT_PIECE_MAX))
	var pw := w / nx
	var pd := d / nz
	var out: Array = []
	for iz in nz:
		for ix in nx:
			out.append([ix * pw, iz * pd, pw, pd])
	return out


static func _kit_building(parent: Node3D, b: Array, key: int, lights: Array, opts: Dictionary) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var kind := String(b[6])
	var roles: Array = AssetTable.BUILDING_KINDS[kind]
	var body := _body(parent, b)
	var meshes: Array[MeshInstance3D] = []
	var pieces := kit_pieces(w, d)
	for i in pieces.size():
		var pc: Array = pieces[i]
		var role := String(roles[absi(hash("k:%d:%d" % [key, i])) % roles.size()])
		var piece := fit(role, float(pc[2]) - 0.2, float(pc[3]) - 0.2, height)
		if piece == null:
			continue
		# Body origin is the lot centre at half height; pieces stand on the street.
		piece.name = "Kit%d" % i
		piece.position = Vector3(float(pc[0]) + float(pc[2]) * 0.5 - w * 0.5, -height * 0.5, float(pc[1]) + float(pc[3]) * 0.5 - d * 0.5)
		body.add_child(piece)
		for m in piece.find_children("*", "MeshInstance3D", true, false):
			meshes.append(m)
	body.set_meta("fade_meshes", meshes)
	var fade: Array = []
	var sign_key := String(b[5])
	var text := String(SignNames.FIXED.get(kind, opts.get("sign_text", "")))
	if sign_key == "" and SignNames.FIXED.has(kind):
		sign_key = String(LANDMARK_SIGN_COLOURS.get(kind, "cyan"))
	if sign_key != "" and text != "":
		var col: Color = Palette.SIGNS.get(sign_key, Palette.CYAN)
		var face := String(opts.get("face", "south"))
		var span := w if face == "south" else d
		var board := sign_board(text, col, minf(span - 1.0, 6.0))
		var up := minf(SIGN_HEIGHT, height - 0.45) - height * 0.5
		if face == "east":
			board.position = Vector3(w * 0.5 + 0.08, up, 0.0)
			board.rotation_degrees.y = 90.0
		else:
			board.position = Vector3(0.0, up, d * 0.5 + 0.08)
		body.add_child(board)
		fade.append_array(board.get_meta("fade_materials"))
		var light := OmniLight3D.new()
		light.light_color = col
		light.light_energy = 2.6
		light.omni_range = 6.5
		var front := Vector3(1.0, 0.0, 0.0) if face == "east" else Vector3(0.0, 0.0, 1.0)
		light.position = body.position + board.position + front * 0.9
		light.position.y = 1.8
		parent.add_child(light)
		lights.append(light)
		if kind == "paper_lantern":
			# The Lantern's second board: tall letters down its east corner.
			var tall := sign_board("L\nA\nN\nT\nE\nR\nN", col, 0.9, 3.4)
			tall.position = Vector3(w * 0.5 + 0.08, maxf(0.4, height - 2.2) - height * 0.5, d * 0.5 - 1.0)
			tall.rotation_degrees.y = 90.0
			tall.name = "SignTall"
			body.add_child(tall)
			fade.append_array(tall.get_meta("fade_materials"))
	body.set_meta("fade_materials", fade)
	body.set_meta("kit", true)
	return body


## An emissive backing box with a border and the name on it, front facing +Z,
## centred on the origin. Node named "Sign"; its materials are fresh copies (safe
## to fade) and listed in the "fade_materials" meta.
static func sign_board(text: String, col: Color, width: float, tall := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Sign"
	width = maxf(width, 0.8)
	var lines := text.split("\n")
	var board_h := tall if tall > 0.0 else 0.62
	# A dark board and a bright rim, so the name reads instead of drowning in glow.
	var back := MaterialLibrary.emissive(col.darkened(0.82), 0.6)
	var edge := MaterialLibrary.emissive(col, 2.2)
	PrimitiveKit.box(Vector3.ZERO, Vector3(width, board_h, 0.1), back, root)
	PrimitiveKit.box(Vector3(0, board_h * 0.5, 0.02), Vector3(width + 0.08, 0.05, 0.12), edge, root)
	PrimitiveKit.box(Vector3(0, -board_h * 0.5, 0.02), Vector3(width + 0.08, 0.05, 0.12), edge, root)
	var label := Label3D.new()
	label.name = "Text"
	label.text = text
	label.font_size = 64
	label.outline_size = 0
	label.modulate = col.lightened(0.55)
	label.no_depth_test = false
	label.shaded = false
	label.double_sided = false
	label.position = Vector3(0, 0, 0.07)
	# Text fills 85% of the width, and never more than 75% of the board's height.
	var font := label.font if label.font != null else ThemeDB.fallback_font
	var widest := 1.0
	for line in lines:
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	var line_px := font.get_height(64) * lines.size()
	label.pixel_size = minf(width * 0.85 / widest, board_h * 0.75 / line_px)
	root.add_child(label)
	root.set_meta("fade_materials", [back, edge])
	return root


## A parked car: a fitted vehicle model, long axis north-south. Low: not an occluder.
static func _car(parent: Node3D, b: Array, key: int) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var root := Node3D.new()
	root.name = "Car"
	root.position = Vector3(float(b[0]) + w * 0.5, 0.0, float(b[1]) + d * 0.5)
	parent.add_child(root)
	var role := String(VEHICLE_ROLES[absi(hash("car:%d" % key)) % VEHICLE_ROLES.size()])
	var car := fit(role, w - 0.3, d - 0.3, float(b[4]))
	if car != null:
		root.add_child(car)
	else:
		PrimitiveKit.box(Vector3(0, float(b[4]) * 0.5, 0), Vector3(w - 0.3, float(b[4]), d - 0.3), MaterialLibrary.shared("pole"), root)
	return root


## Mama Seo's cart: a box, a striped awning and the one warm light on the street.
## The light is deliberately not in any budget list, so no quality cap culls it.
static func _cart(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := Node3D.new()
	root.name = "Cart"
	root.position = Vector3(float(b[0]) + w * 0.5, 0.0, float(b[1]) + d * 0.5)
	parent.add_child(root)
	PrimitiveKit.box(Vector3(0, 0.5, 0), Vector3(w - 0.15, 1.0, d - 0.25), MaterialLibrary.shared("pole"), root)
	PrimitiveKit.box(Vector3(0, 1.02, 0), Vector3(w - 0.05, 0.05, d - 0.15), MaterialLibrary.shared("curb"), root)
	for sx in [-1.0, 1.0]:
		PrimitiveKit.box(Vector3(sx * (w * 0.5 - 0.12), (height - 0.1) * 0.5 + 0.5, 0.3), Vector3(0.05, height - 0.6, 0.05), MaterialLibrary.shared("pole"), root)
	var stripe_a := MaterialLibrary.emissive(Palette.YELLOW, 1.4)
	var stripe_b := MaterialLibrary.emissive(Palette.YELLOW.darkened(0.6), 0.8)
	var n := 4
	for i in n:
		var px := -w * 0.5 + (i + 0.5) * (w / n)
		PrimitiveKit.box(Vector3(px, height - 0.05, 0.05), Vector3(w / n, 0.08, d + 0.2), stripe_a if i % 2 == 0 else stripe_b, root)
	var light := OmniLight3D.new()
	light.name = "CartLight"
	light.light_color = Palette.YELLOW.lerp(Color(1.0, 0.6, 0.3), 0.4)
	light.light_energy = 1.6
	light.omni_range = 5.0
	light.position = Vector3(0, height - 0.4, 0.6)
	root.add_child(light)
	return root


## The shuttle stop: two posts, a roof with a cyan edge and a SHUTTLE board.
static func _stop_shelter(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := Node3D.new()
	root.name = "StopShelter"
	root.position = Vector3(float(b[0]) + w * 0.5, 0.0, float(b[1]) + d * 0.5)
	parent.add_child(root)
	for sz in [-1.0, 1.0]:
		PrimitiveKit.box(Vector3(-w * 0.3, height * 0.5, sz * (d * 0.5 - 0.2)), Vector3(0.1, height, 0.1), MaterialLibrary.shared("pole"), root)
	PrimitiveKit.box(Vector3(0, height, 0), Vector3(w + 0.2, 0.1, d), MaterialLibrary.shared("facade_roof"), root)
	var col: Color = Palette.SIGNS.get(String(b[5]), Palette.CYAN)
	PrimitiveKit.box(Vector3(0, height - 0.04, 0), Vector3(w + 0.26, 0.04, d + 0.06), MaterialLibrary.emissive(col, 1.6), root)
	PrimitiveKit.box(Vector3(-w * 0.3, 0.45, 0), Vector3(0.35, 0.08, d - 0.6), MaterialLibrary.shared("pole"), root)
	var board := sign_board(String(SignNames.FIXED["stop_shelter"]), col, minf(d - 0.4, 2.2))
	board.position = Vector3(w * 0.5 + 0.12, height - 0.45, 0)
	board.rotation_degrees.y = 90.0
	root.add_child(board)
	return root

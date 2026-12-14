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
const PROP_KINDS := ["car", "cart", "stop_shelter", "van", "truck", "shuttle", "crates", "ferry_hut"]  # blocking props: never occluders
## Kinds built here in code (or from fixed vehicle roles) rather than from AssetTable.BUILDING_KINDS.
const CODE_KINDS := ["container", "tower", "fence", "post", "overline", "tower_wall", "arcade_wall", "stacks_wall",
	"car", "cart", "stop_shelter", "van", "truck", "shuttle", "crates", "ferry_hut",
	"wall", "desk", "cabinet", "counter", "shelf", "pillar", "rack", "stage", "bar_booth", "table"]
## Interior kinds (M1-9): a plain wall slab, and furniture as boxes of the row's
## height. Furniture at or above OCCLUDER_MIN is an occluder and fades.
## M3-9: "pillar" (Sublevel Seven's cover: a wall slab with a cold strip at its
## foot) and "rack" (the antechamber's equipment racks, built as a shelf).
## M3-10, the Paper Lantern: "stage" (a low slab with a lit front edge),
## "bar_booth" (a table between two bench backs; "booth" is the Row's car-pool
## kiosk, a kit kind), "table" (a round top on one leg;
## the row still blocks its whole footprint). All three are low: no occluder.
const INTERIOR_KINDS := ["wall", "desk", "cabinet", "counter", "shelf", "pillar", "rack", "stage", "bar_booth", "table"]
const OCCLUDER_MIN := 2.0
const KIT_PIECE_MAX := 7.0  # tiles: a longer lot side is split so no piece stretches past ~1.4x
const SIGN_HEIGHT := 2.2  # board centre above the street
const VEHICLE_ROLES := ["vehicle.police", "vehicle.sedan"]
## Landmark kinds without a sign key still get a lit board in this colour.
const LANDMARK_SIGN_COLOURS := {"morgue": "cyan", "outflow": "yellow"}
const CONTAINER_LEVEL := 2.6  # height of one shipping container
## M1-19: one stack in CONTAINER_OPEN_EVERY has its bottom container open and
## lit from inside; one in CONTAINER_CABIN_EVERY carries a yard-office cabin.
## Both picked by hash() of the row key (presentation only, never an RNG).
const CONTAINER_OPEN_EVERY := 5
const CONTAINER_CABIN_EVERY := 4
const CABIN_HEIGHT := 1.5
const CABIN_LENGTH := 2.4
## Owner prefixes for the painted codes (invented, no real operator).
const CONTAINER_OWNERS := ["WGL", "HLX", "KSN", "ORB", "TAV", "MRD", "CNL", "STK"]
## The Overline: a solid wall to OVERLINE_BASE, pylons, then a deck on top.
const OVERLINE_BASE := 3.2
const OVERLINE_DECK_T := 0.4
const OVERLINE_DECK_W := 2.4
const OVERLINE_PYLON_STEP := 6.0
## The Helix tower's four setbacks, bottom up, as shares of the row height (16 units: 6, 4, 3, 3).
const TOWER_SETBACKS := [0.375, 0.25, 0.1875, 0.1875]
const TOWER_BOARD_UP := 8.0


## Builds one row under parent and returns its body. key feeds the window and
## colour hashes (presentation only, never an RNG). A sign's light is appended
## to lights, the caller's budget list.
## opts (from ZoneView, optional): "face" ("south" or "east") is the side the
## sign board goes on; "sign_text" is the shop name for a row with a sign key;
## "style" restyles kit pieces (MaterialLibrary.STYLES, Helix's white); for the
## Overline, "deck_east" (tiles the deck runs on past the row's east end, over a
## gate) and "board" (the street board over that gate). M1-16: "variant" picks
## the wall look of a kit building (MaterialLibrary.restyle), "detail" names a
## FacadeKit recipe (facade and roof clutter; none without it), and
## "open_south" / "open_east" say which walls face a street.
static func build(parent: Node3D, b: Array, key: int, lights: Array, opts := {}) -> Node3D:
	var kind := String(b[6]) if b.size() > 6 else ""
	match kind:
		"car":
			return _car(parent, b, key)
		"cart":
			return _cart(parent, b)
		"stop_shelter":
			return _stop_shelter(parent, b)
		"van", "truck":
			return _vehicle(parent, b, "vehicle.truck", kind.capitalize())
		"shuttle":
			return _shuttle(parent, b)
		"crates":
			return _crates(parent, b)
		"ferry_hut":
			return _ferry_hut(parent, b)
		"container":
			return _container(parent, b, key)
		"tower":
			return _tower(parent, b, key, lights)
		"fence":
			return _fence(parent, b)
		"post":
			return _post(parent, b)
		"overline":
			return _overline(parent, b, opts)
		"tower_wall":
			return _tower_wall(parent, b)
		"arcade_wall":
			return _arcade_wall(parent, b)
		"stacks_wall":
			return _stacks_wall(parent, b)
		"wall":
			return _interior_wall(parent, b)
		"pillar":
			return _pillar(parent, b)
		"desk", "cabinet", "counter", "shelf":
			return _furniture(parent, b, key, kind)
		"rack":
			return _furniture(parent, b, key, "shelf")
		"stage":
			return _stage(parent, b)
		"bar_booth":
			return _booth(parent, b)
		"table":
			return _table(parent, b)
	if AssetTable.BUILDING_KINDS.has(kind):
		return _kit_building(parent, b, key, lights, opts)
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
		var sign_mat := MaterialLibrary.neon(col, 3.0)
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


static var _shapes := {}  # role -> kit_shape() result


## Where a kit model's walls and main roof are, as shares of its bounding box:
## {"wall": Rect2 (x and z, 0..1), "roof": height share}. KayKit buildings stand
## on a wider base slab and carry tanks above the roof, so the box alone says
## neither. The roof is the level with the most upward-facing area in the top
## half; the walls are that level's outline. Cached per role; presentation only.
static func kit_shape(role: String) -> Dictionary:
	if _shapes.has(role):
		return _shapes[role]
	var shape := {"wall": Rect2(0.0, 0.0, 1.0, 1.0), "roof": 1.0}
	var inst: Node3D = AssetTable.spawn(role) if AssetTable.MODELS.has(role) else null
	if inst != null:
		var box := aabb_of(inst)
		if box.size.x > 0.0 and box.size.y > 0.0 and box.size.z > 0.0:
			var levels := {}  # bucket -> [area, min x, min z, max x, max z]
			var stack: Array = [[inst, Transform3D.IDENTITY]]
			while not stack.is_empty():
				var item: Array = stack.pop_back()
				var n: Node = item[0]
				var xf: Transform3D = item[1]
				if n is MeshInstance3D and n.mesh != null:
					var faces: PackedVector3Array = n.mesh.get_faces()
					for i in range(0, faces.size() - 2, 3):
						var a: Vector3 = xf * faces[i]
						var bb: Vector3 = xf * faces[i + 1]
						var c: Vector3 = xf * faces[i + 2]
						var cross := (bb - a).cross(c - a)
						var area := cross.length() * 0.5
						if area <= 0.0 or absf(cross.y) < cross.length() * 0.9:
							continue
						var share := ((a.y + bb.y + c.y) / 3.0 - box.position.y) / box.size.y
						if share < 0.5:
							continue
						var bucket := roundi(share * 40.0)
						if not levels.has(bucket):
							levels[bucket] = [0.0, INF, INF, -INF, -INF]
						var lv: Array = levels[bucket]
						lv[0] += area
						for v in [a, bb, c]:
							lv[1] = minf(lv[1], v.x)
							lv[2] = minf(lv[2], v.z)
							lv[3] = maxf(lv[3], v.x)
							lv[4] = maxf(lv[4], v.z)
				for ch in n.get_children():
					if not ch is BoneAttachment3D:
						stack.append([ch, xf * ch.transform if ch is Node3D else xf])
			var best := -1
			for bucket in levels.keys():
				if best < 0 or float(levels[bucket][0]) > float(levels[best][0]):
					best = bucket
			if best >= 0:
				var lv2: Array = levels[best]
				var x0 := (float(lv2[1]) - box.position.x) / box.size.x
				var z0 := (float(lv2[2]) - box.position.z) / box.size.z
				var x1 := (float(lv2[3]) - box.position.x) / box.size.x
				var z1 := (float(lv2[4]) - box.position.z) / box.size.z
				if x1 - x0 > 0.2 and z1 - z0 > 0.2:
					shape = {"wall": Rect2(x0, z0, x1 - x0, z1 - z0), "roof": clampf(float(best) / 40.0, 0.5, 1.0)}
		inst.free()
	_shapes[role] = shape
	return shape


static func _kit_building(parent: Node3D, b: Array, key: int, lights: Array, opts: Dictionary) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var kind := String(b[6])
	var roles: Array = AssetTable.BUILDING_KINDS[kind]
	var body := _body(parent, b)
	var meshes: Array[MeshInstance3D] = []
	var pieces := kit_pieces(w, d)
	var masses: Array = []
	for i in pieces.size():
		var pc: Array = pieces[i]
		var role := String(roles[absi(hash("k:%d:%d" % [key, i])) % roles.size()])
		var piece := fit(role, float(pc[2]) - 0.2, float(pc[3]) - 0.2, height)
		if piece == null:
			continue
		# Body origin is the lot centre at half height; pieces stand on the street.
		piece.name = "Kit%d" % i
		var style := String(opts.get("style", AssetTable.style_of(role)))
		if style != "" and (opts.has("style") or opts.has("variant")):
			MaterialLibrary.restyle(piece, style, int(opts.get("variant", 0)))
		if opts.has("detail"):
			# This piece's walls and roof in lot space, for the clutter.
			var shape := kit_shape(role)
			var wall: Rect2 = shape["wall"]
			var pw := float(pc[2]) - 0.2
			var pd := float(pc[3]) - 0.2
			var origin := Vector2(float(pc[0]) + 0.1 - w * 0.5, float(pc[1]) + 0.1 - d * 0.5)
			var mass_rect := Rect2(origin + Vector2(wall.position.x * pw, wall.position.y * pd), Vector2(wall.size.x * pw, wall.size.y * pd))
			# The industrial kit's modules are octagons: nothing square fits their
			# walls or rim, so they get roof pieces only, well inside the outline.
			var round := role.begins_with("industrial.")
			if round:
				mass_rect = mass_rect.grow(-0.14 * minf(mass_rect.size.x, mass_rect.size.y))
			masses.append({
				"rect": mass_rect,
				"top": float(shape["roof"]) * height,
				"south": not round and bool(opts.get("open_south", true)) and float(pc[1]) + float(pc[3]) >= d - 0.01,
				"east": not round and bool(opts.get("open_east", true)) and float(pc[0]) + float(pc[2]) >= w - 0.01,
				"roof_only": round,
			})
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
	if opts.has("detail"):
		fade.append_array(FacadeKit.build(body, height, masses, key, String(opts["detail"])))
		body.set_meta("facade_masses", masses)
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
	var back := MaterialLibrary.neon(col.darkened(0.82), 0.6)
	var edge := MaterialLibrary.neon(col, 2.2)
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


# --- M1-4: Helix, the Stacks, the canal, the Overline and the zone walls -------------

## A multimesh of boxes (one draw call): each transform scales a unit box.
static func _boxes(xforms: Array, mat: Material, parent: Node3D, name: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	mm.mesh = unit
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = name
	mmi.multimesh = mm
	mmi.material_override = mat
	parent.add_child(mmi)
	return mmi


static func _unit_box(pos: Vector3, size: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(size), pos)


## A low root node centred on the row, standing on the street (not an occluder).
static func _low_root(parent: Node3D, b: Array, name: String) -> Node3D:
	var root := Node3D.new()
	root.name = name
	root.position = Vector3(float(b[0]) + float(b[2]) * 0.5, 0.0, float(b[1]) + float(b[3]) * 0.5)
	parent.add_child(root)
	return root


## Shipping containers, code-built: one box per level in a container colour
## (hash), corrugation ribs and door rods on the camera-facing sides in one
## multimesh per stack. The industrial kit has no shipping container (its
## containers_* are gas canisters and its cargo crates stretch into cushions).
## M1-19: door hardware (seam, hinges, cam handles) and a painted code on each
## door end; container_look picks a few stacks whose bottom container stands
## open, lit from inside (emissive, no light), and some that carry a yard-office
## cabin with lit windows on the top level. Everything stays inside the row's
## footprint; only the cabin rises above the row (view only, not in collision).
static func _container(parent: Node3D, b: Array, key: int) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := _body(parent, b)
	var levels := maxi(1, roundi(height / CONTAINER_LEVEL))
	var step := height / levels
	var along_x := w >= d
	var length := (w if along_x else d) - 0.1
	var depth := (d if along_x else w) - 0.1
	var look := container_look(key, levels)
	var fade: Array = []
	var ribs: Array = []
	var hardware: Array = []
	# Local frame: a = along the length (toward the door end), c = across it.
	var at := func(a: float, y: float, c: float) -> Vector3:
		return Vector3(a, y, c) if along_x else Vector3(c, y, a)
	var sized := func(a: float, y: float, c: float) -> Vector3:
		return Vector3(a, y, c) if along_x else Vector3(c, y, a)
	for i in levels:
		var hsh := absi(hash("c:%d:%d" % [key, i]))
		var col := Palette.get_color(CONTAINER_COLORS[hsh % CONTAINER_COLORS.size()]).lightened(0.12)
		var mat := MaterialLibrary.grimy(col, 0.7, 0.6, "corrugated")
		fade.append(mat)
		var cy := -height * 0.5 + step * (i + 0.5)
		var inset := 0.0 if i == 0 else 0.04 * float((hsh / 7) % 3)  # the bottom box fills the row
		var size := Vector3(w - 0.1 - inset, step - 0.06, d - 0.1 - inset)
		PrimitiveKit.box(Vector3(0, cy, 0), size, mat, body).name = "Level%d" % i
		var rib_h := step - 0.3
		var side := depth * 0.5 - inset * 0.5 + 0.02  # the long face toward +Z (or +X)
		var t := 0.35
		while t < length - 0.2:
			var off := -length * 0.5 + t
			ribs.append(_unit_box(Vector3(off, cy, side) if along_x else Vector3(side, cy, off), Vector3(0.07, rib_h, 0.04) if along_x else Vector3(0.04, rib_h, 0.07)))
			t += 0.45
		var end := length * 0.5 - inset * 0.5 + 0.02  # the door end toward +X (or +Z)
		var half := (depth - inset) * 0.5  # half the door end's width
		if i == 0 and look["open"]:
			_open_doors(body, mat, fade, at, sized, end, cy, step, half, FacadeKit.roll(key, "look"))
			continue
		for rod in [-0.3, -0.1, 0.1, 0.3]:
			var o: float = rod * depth
			ribs.append(_unit_box(Vector3(end, cy, o) if along_x else Vector3(o, cy, end), Vector3(0.04, rib_h, 0.06) if along_x else Vector3(0.06, rib_h, 0.04)))
			# A cam handle on each locking rod, turned toward the door's middle.
			var toward := -signf(o) * 0.07
			hardware.append(_unit_box(at.call(end + 0.005, cy - step * 0.12, o + toward), sized.call(0.03, 0.05, 0.16)))
		# The seam between the two leaves, and three hinge blocks on each outer edge.
		hardware.append(_unit_box(at.call(end + 0.005, cy, 0.0), sized.call(0.03, step - 0.2, 0.03)))
		for sc in [-1.0, 1.0]:
			for hy in [-0.32, 0.0, 0.32]:
				hardware.append(_unit_box(at.call(end + 0.005, cy + hy * step, sc * (half - 0.06)), sized.call(0.03, 0.14, 0.07)))
		_painted_code(body, String(look["code"]) if i == 0 else container_code(key * 31 + i), along_x, end + 0.025, cy + step * 0.18, half)
	var rib_mat := MaterialLibrary.unique("facade_roof")
	fade.append(rib_mat)
	_boxes(ribs, rib_mat, body, "Ribs")
	var hw_mat := MaterialLibrary.unique("pole")
	fade.append(hw_mat)
	_boxes(hardware, hw_mat, body, "DoorHardware")
	if look["cabin"]:
		_yard_cabin(body, fade, at, sized, height * 0.5, length, depth, FacadeKit.roll(key, "look"))
	body.set_meta("fade_materials", fade)
	return body


## What a stack shows, from hash() of its row key alone (presentation only):
## "code" (its painted owner code), "open" (its bottom container stands open
## and lit) and "cabin" (a yard office on top). Pure; tests read it.
static func container_look(key: int, _levels: int) -> Dictionary:
	return {
		"code": container_code(key),
		"open": absi(hash("co:%d" % key)) % CONTAINER_OPEN_EVERY == 0,
		"cabin": absi(hash("cc:%d" % key)) % CONTAINER_CABIN_EVERY == 0,
	}


## A painted owner code on two lines, like "KSNU\n418203": three letters, U, six digits.
static func container_code(key: int) -> String:
	var hsh := absi(hash("code:%d" % key))
	return "%sU\n%06d" % [CONTAINER_OWNERS[hsh % CONTAINER_OWNERS.size()], (hsh / CONTAINER_OWNERS.size()) % 1000000]


## The bottom container stands open: a warm glow where the doors were (an
## emissive panel just inside the end, no light) and both leaves folded flat
## against the long sides, so nothing leaves the footprint.
static func _open_doors(body: Node3D, mat: Material, fade: Array, at: Callable, sized: Callable, end: float, cy: float, step: float, half: float, roll: float) -> void:
	var glow := MaterialLibrary.window_glow(Palette.MOOD_STACKS_LAMP.darkened(0.25), 0.75, roll)  # M3-15: dark when the yard's lights go
	var dark := MaterialLibrary.solid(Palette.MOOD_STACKS_LAMP.darkened(0.85), 0.9)
	fade.append_array([glow, dark])
	# A dark frame (the container's open mouth) and the lit inside within it.
	PrimitiveKit.box(at.call(end, cy, 0.0), sized.call(0.02, step - 0.2, half * 2.0 - 0.12), dark, body).name = "OpenFrame"
	PrimitiveKit.box(at.call(end + 0.005, cy - 0.05, 0.0), sized.call(0.02, step - 0.5, half * 2.0 - 0.36), glow, body).name = "OpenGlow"
	# Cargo inside, as dark shapes against the glow.
	var crates: Array = [
		_unit_box(at.call(end + 0.012, cy - step * 0.5 + 0.55, -half * 0.35), sized.call(0.02, 0.7, half * 0.55)),
		_unit_box(at.call(end + 0.012, cy - step * 0.5 + 0.4, half * 0.3), sized.call(0.02, 0.4, half * 0.6)),
	]
	_boxes(crates, dark, body, "OpenCargo")
	# The two door leaves, swung round flat against the long sides.
	var leaf := half - 0.02
	for sc in [-1.0, 1.0]:
		PrimitiveKit.box(at.call(end - leaf * 0.5 - 0.02, cy, sc * (half + 0.03)), sized.call(leaf, step - 0.2, 0.03), mat, body).name = "OpenLeaf"


## The owner code painted on the right-hand door leaf: pale, unlit paint (a
## Label3D, like a sign's text; it does not fade, as sign text does not).
static func _painted_code(body: Node3D, code: String, along_x: bool, end: float, y: float, half: float) -> void:
	var label := Label3D.new()
	label.name = "Code"
	label.text = code
	label.font_size = 48
	label.outline_size = 0
	label.modulate = Color(0.78, 0.78, 0.72, 0.85)
	label.shaded = false
	label.double_sided = false
	var font := label.font if label.font != null else ThemeDB.fallback_font
	var widest := 1.0
	for line in code.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x)
	label.pixel_size = half * 0.7 / widest
	var across := half * 0.5  # the middle of the right-hand leaf as the camera sees it
	if along_x:
		label.position = Vector3(end, y, -across)
		label.rotation_degrees.y = 90.0
	else:
		label.position = Vector3(across, y, end)
	body.add_child(label)


## A yard office on the stack's roof, at the end away from the doors: a cabin
## box, a roof slab and lit windows on the two camera-facing sides (emissive,
## no light). Inside the footprint; CABIN_HEIGHT above the row.
static func _yard_cabin(body: Node3D, fade: Array, at: Callable, sized: Callable, top: float, length: float, depth: float, roll: float) -> void:
	var shell := MaterialLibrary.grimy(Palette.get_color("CONTAINER_SLATE").lightened(0.2), 0.7, 0.5)
	var roof := MaterialLibrary.unique("facade_roof")
	var lit := MaterialLibrary.window_glow(Palette.LAMP.lerp(Palette.MOOD_STACKS_LAMP, 0.35).darkened(0.1), 0.6, roll)
	fade.append_array([shell, roof, lit])
	var cl := minf(CABIN_LENGTH, length - 0.4)
	var cd := depth - 0.3
	var ca := -length * 0.5 + 0.2 + cl * 0.5
	var cabin := Node3D.new()
	cabin.name = "Cabin"
	body.add_child(cabin)
	PrimitiveKit.box(at.call(ca, top + (CABIN_HEIGHT - 0.12) * 0.5, 0.0), sized.call(cl, CABIN_HEIGHT - 0.12, cd), shell, cabin).name = "Shell"
	PrimitiveKit.box(at.call(ca, top + CABIN_HEIGHT - 0.06, 0.0), sized.call(cl + 0.1, 0.12, cd + 0.1), roof, cabin).name = "Roof"
	var panes: Array = []
	var wy := top + CABIN_HEIGHT * 0.55
	# Two windows on the long side the camera sees, one on the end toward the doors.
	for f in [-0.25, 0.25]:
		panes.append(_unit_box(at.call(ca + f * cl, wy, cd * 0.5 + 0.01), sized.call(cl * 0.32, 0.5, 0.03)))
	panes.append(_unit_box(at.call(ca + cl * 0.5 + 0.01, wy, 0.0), sized.call(0.03, 0.5, cd * 0.5)))
	_boxes(panes, lit, cabin, "Windows")


## Helix glass: dark, smooth panes between mullions; with lit, one pane in three
## is on, cool white (the tower works nights). A fresh material, safe to fade.
static func tower_glass(lit: bool) -> ShaderMaterial:
	var windows := {"mode": "grid", "glow": 1.1, "lit": 0.3, "size": Vector2(1.0, 0.9), "warm": "MOOD_HELIX_LAMP"} if lit else {}
	return MaterialLibrary.grimy(Palette.KIT_HELIX.darkened(0.55), 0.25, 0.12, "glass", windows, 0.5)


## The Helix tower: four white setbacks, cyan window bands, a crown of fins and
## the HELIX board. Code-built: nothing in the kits is that big. One occluder.
static func _tower(parent: Node3D, b: Array, key: int, lights: Array) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := _body(parent, b)
	# Glass with mullions and lit panes drawn by the shader (M1-16), instead of
	# one emissive band per floor: every pane is its own window.
	var glass := tower_glass(true)
	var fin := MaterialLibrary.emissive(Palette.CYAN, 2.2)
	var trim := MaterialLibrary.solid(Palette.KIT_HELIX.darkened(0.25), 0.4)
	var fade: Array = [glass, fin, trim]
	var y := 0.0
	var board_depth := d
	for i in TOWER_SETBACKS.size():
		var h: float = float(TOWER_SETBACKS[i]) * height
		var sw := w - 2.0 * i
		var sd := d - 2.0 * i
		var base := -height * 0.5 + y
		PrimitiveKit.box(Vector3(0, base + h * 0.5, 0), Vector3(sw, h, sd), glass, body).name = "Setback%d" % i
		# A pale ledge where each setback steps in.
		PrimitiveKit.box(Vector3(0, base + h - 0.06, 0), Vector3(sw + 0.16, 0.12, sd + 0.16), trim, body).name = "Ledge%d" % i
		if y <= TOWER_BOARD_UP and TOWER_BOARD_UP < y + h:
			board_depth = sd
		y += h
	var top_w := w - 2.0 * (TOWER_SETBACKS.size() - 1)
	var top_d := d - 2.0 * (TOWER_SETBACKS.size() - 1)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			PrimitiveKit.box(Vector3(sx * (top_w * 0.5 - 0.4), height * 0.5 + 1.2, sz * (top_d * 0.5 - 0.4)), Vector3(0.25, 2.4, 2.0), fin, body).name = "Fin"
	var board := sign_board(String(SignNames.FIXED["tower"]), Palette.CYAN, 8.0, 1.8)
	board.position = Vector3(0, -height * 0.5 + TOWER_BOARD_UP, board_depth * 0.5 + 0.08)
	body.add_child(board)
	fade.append_array(board.get_meta("fade_materials"))
	var light := OmniLight3D.new()
	light.light_color = Palette.CYAN
	light.light_energy = 2.6
	light.omni_range = 6.5
	light.position = Vector3(body.position.x, 1.8, body.position.z + d * 0.5 + 0.9)
	parent.add_child(light)
	lights.append(light)
	body.set_meta("fade_materials", fade)
	return body


## A security fence: posts every 2 tiles and two cyan rails. Low: no occluder.
static func _fence(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := _low_root(parent, b, "Fence")
	var along_x := w >= d
	var length := w if along_x else d
	var posts: Array = []
	var t := 0.5
	while t < length:
		var off := -length * 0.5 + t
		posts.append(_unit_box(Vector3(off, height * 0.5, 0) if along_x else Vector3(0, height * 0.5, off), Vector3(0.12, height, 0.12)))
		t += 2.0
	_boxes(posts, MaterialLibrary.shared("pole"), root, "Posts")
	var rail := MaterialLibrary.emissive(Palette.CYAN.darkened(0.3), 1.2)
	for ry in [height * 0.45, height - 0.04]:
		PrimitiveKit.box(Vector3(0, ry, 0), Vector3(length, 0.06, 0.06) if along_x else Vector3(0.06, 0.06, length), rail, root).name = "Rail"
	return root


## A security post: a low base, a mast and a cyan beacon (no light).
static func _post(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := _low_root(parent, b, "Post")
	PrimitiveKit.box(Vector3(0, 0.25, 0), Vector3(w - 0.3, 0.5, d - 0.3), MaterialLibrary.shared("curb"), root)
	PrimitiveKit.box(Vector3(0, 0.5 + height * 0.5, 0), Vector3(0.16, height, 0.16), MaterialLibrary.shared("pole"), root)
	PrimitiveKit.box(Vector3(0, 0.5 + height + 0.15, 0), Vector3(0.3, 0.3, 0.3), MaterialLibrary.emissive(Palette.CYAN, 3.0), root).name = "Beacon"
	return root


## The Overline: a solid wall to OVERLINE_BASE (what the grid says is there) with
## a hazard stripe, pylons every 6 tiles, and the elevated deck with a cyan rail
## light. The deck may run on over a gate east of the row (opts "deck_east"),
## carrying that street's board; its collider is part of the same occluder, so
## wall, pylons and deck fade together.
static func _overline(parent: Node3D, b: Array, opts: Dictionary) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := _body(parent, b)
	var half := height * 0.5
	var along_x := w >= d
	var length := w if along_x else d
	var ext := float(opts.get("deck_east", 0.0))
	var wall := MaterialLibrary.grimy(Palette.FACADE_ROOF, 0.9, 0.6, "panel")
	var stripe := MaterialLibrary.emissive(Palette.YELLOW, 0.2)
	var pylon := MaterialLibrary.unique("pole")
	var deck := MaterialLibrary.unique("curb")
	var rail := MaterialLibrary.emissive(Palette.CYAN, 1.6)
	var fade: Array = [wall, stripe, pylon, deck, rail]
	PrimitiveKit.box(Vector3(0, -half + OVERLINE_BASE * 0.5, 0), Vector3(w, OVERLINE_BASE, d), wall, body).name = "Wall"
	PrimitiveKit.box(Vector3(0, -half + 1.0, 0), Vector3(w + 0.04, 0.14, d + 0.04), stripe, body).name = "Stripe"
	var py_h := height - OVERLINE_BASE - OVERLINE_DECK_T
	var t := OVERLINE_PYLON_STEP * 0.5
	var n := 0
	while t < length:
		var off := -length * 0.5 + t
		var pos := Vector3(off, -half + OVERLINE_BASE + py_h * 0.5, 0) if along_x else Vector3(0, -half + OVERLINE_BASE + py_h * 0.5, off)
		PrimitiveKit.box(pos, Vector3(0.9, py_h, 0.9), pylon, body).name = "Pylon%d" % n
		n += 1
		t += OVERLINE_PYLON_STEP
	var deck_len := length + ext
	var shift := ext * 0.5
	var deck_y := half - OVERLINE_DECK_T * 0.5
	if along_x:
		PrimitiveKit.box(Vector3(shift, deck_y, 0), Vector3(deck_len, OVERLINE_DECK_T, OVERLINE_DECK_W), deck, body).name = "Deck"
		PrimitiveKit.box(Vector3(shift, deck_y - 0.12, OVERLINE_DECK_W * 0.5 + 0.03), Vector3(deck_len, 0.08, 0.06), rail, body).name = "Rail"
	else:
		PrimitiveKit.box(Vector3(0, deck_y, shift), Vector3(OVERLINE_DECK_W, OVERLINE_DECK_T, deck_len), deck, body).name = "Deck"
		PrimitiveKit.box(Vector3(OVERLINE_DECK_W * 0.5 + 0.03, deck_y - 0.12, shift), Vector3(0.06, 0.08, deck_len), rail, body).name = "Rail"
	if ext > 0.0:
		# The deck over the gate is part of this occluder.
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(ext, OVERLINE_DECK_T, OVERLINE_DECK_W) if along_x else Vector3(OVERLINE_DECK_W, OVERLINE_DECK_T, ext)
		shape.shape = box
		var mid := length * 0.5 + ext * 0.5
		shape.position = Vector3(mid, deck_y, 0) if along_x else Vector3(0, deck_y, mid)
		body.add_child(shape)
		var text := String(opts.get("board", ""))
		if text != "" and along_x:
			var board := sign_board(text, Palette.CYAN, minf(ext - 0.4, 3.2))
			board.position = Vector3(mid, deck_y - 0.05, OVERLINE_DECK_W * 0.5 + 0.1)
			body.add_child(board)
			fade.append_array(board.get_meta("fade_materials"))
	body.set_meta("fade_materials", fade)
	return body


## The Helix tower's side wall along the canal: white like the tower, one cyan strip.
static func _tower_wall(parent: Node3D, b: Array) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := _body(parent, b)
	var glass := tower_glass(false)
	var strip := MaterialLibrary.emissive(Palette.CYAN.darkened(0.2), 1.2)
	PrimitiveKit.box(Vector3.ZERO, Vector3(w, height, d), glass, body).name = "Wall"
	PrimitiveKit.box(Vector3(0, height * 0.5 - 1.0, 0), Vector3(w + 0.06, 0.12, d + 0.06), strip, body).name = "Strip"
	body.set_meta("fade_materials", [glass, strip])
	return body


## The backs of Arcade buildings: a facade with small unlit windows and one pipe run.
static func _arcade_wall(parent: Node3D, b: Array) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := _body(parent, b)
	var along_x := w >= d
	var length := w if along_x else d
	var face := (d if along_x else w) * 0.5 + 0.02  # the face toward +X (or +Z): the Arcade side
	var facade := MaterialLibrary.grimy(Palette.FACADE.lightened(0.12), 0.85, 0.5, "brick")
	var dark := MaterialLibrary.unique("facade_roof")
	var pipe := MaterialLibrary.unique("pole")
	PrimitiveKit.box(Vector3.ZERO, Vector3(w, height, d), facade, body).name = "Wall"
	var wins: Array = []
	var t := 1.5
	while t < length - 0.5:
		var off := -length * 0.5 + t
		for wy in [-height * 0.5 + 1.6, -height * 0.5 + 3.2]:
			if wy > height * 0.5 - 0.5:
				continue
			wins.append(_unit_box(Vector3(face, wy, off) if not along_x else Vector3(off, wy, face), Vector3(0.04, 0.5, 0.7) if not along_x else Vector3(0.7, 0.5, 0.04)))
		t += 3.0
	_boxes(wins, dark, body, "Windows")
	var py := height * 0.5 - 0.9
	var pf := face + 0.12
	if along_x:
		PrimitiveKit.box(Vector3(0, py, pf), Vector3(length - 0.6, 0.14, 0.14), pipe, body).name = "Pipe"
		for sx in [-0.3, 0.3]:
			PrimitiveKit.box(Vector3(length * sx, py - height * 0.4, pf), Vector3(0.14, height * 0.8, 0.14), pipe, body).name = "Pipe"
	else:
		PrimitiveKit.box(Vector3(pf, py, 0), Vector3(0.14, 0.14, length - 0.6), pipe, body).name = "Pipe"
		for sz in [-0.3, 0.3]:
			PrimitiveKit.box(Vector3(pf, py - height * 0.4, length * sz), Vector3(0.14, height * 0.8, 0.14), pipe, body).name = "Pipe"
	body.set_meta("fade_materials", [facade, dark, pipe])
	return body


## The Stacks' corrugated fence: vertical ribs every tile and amber strip lights
## every 8 tiles (emissive, not lights).
static func _stacks_wall(parent: Node3D, b: Array) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := _body(parent, b)
	var along_x := w >= d
	var length := w if along_x else d
	var face := (d if along_x else w) * 0.5 + 0.06
	var slab := MaterialLibrary.grimy(Palette.FACADE_ROOF, 0.8, 0.7, "corrugated")
	var rib := MaterialLibrary.unique("pole")
	var amber := MaterialLibrary.emissive(Palette.MOOD_STACKS_LAMP, 1.8)
	PrimitiveKit.box(Vector3.ZERO, Vector3(w, height, d), slab, body).name = "Wall"
	var ribs: Array = []
	for i in int(length):
		var off := -length * 0.5 + i + 0.5
		ribs.append(_unit_box(Vector3(off, 0, face) if along_x else Vector3(face, 0, off), Vector3(0.12, height, 0.12)))
	_boxes(ribs, rib, body, "Ribs")
	var t := 4.0
	while t < length:
		var off := -length * 0.5 + t
		var pos := Vector3(off, height * 0.5 - 0.6, face + 0.08) if along_x else Vector3(face + 0.08, height * 0.5 - 0.6, off)
		PrimitiveKit.box(pos, Vector3(1.2, 0.15, 0.06) if along_x else Vector3(0.06, 0.15, 1.2), amber, body).name = "Amber"
		t += 8.0
	body.set_meta("fade_materials", [slab, rib, amber])
	return body


## A fitted vehicle on the street (the examiner's van, the yard trucks). Low: no occluder.
static func _vehicle(parent: Node3D, b: Array, role: String, name: String) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var root := _low_root(parent, b, name)
	var v := fit(role, w - 0.3, d - 0.3, float(b[4]))
	if v != null:
		root.add_child(v)
	else:
		PrimitiveKit.box(Vector3(0, float(b[4]) * 0.5, 0), Vector3(w - 0.3, float(b[4]), d - 0.3), MaterialLibrary.shared("pole"), root)
	return root


## The Helix shuttle at its dock: the large truck, a cyan strip and a SHUTTLE board.
static func _shuttle(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := _vehicle(parent, b, "vehicle.truck_large", "Shuttle")
	var col: Color = Palette.SIGNS.get(String(b[5]), Palette.CYAN)
	PrimitiveKit.box(Vector3(0, height * 0.55, 0), Vector3(w - 0.24, 0.08, d - 0.24), MaterialLibrary.emissive(col, 1.8), root).name = "Strip"
	var board := sign_board(String(SignNames.FIXED["shuttle"]), col, minf(d - 1.0, 2.4))
	board.position = Vector3(w * 0.5 - 0.1, height + 0.45, 0)
	board.rotation_degrees.y = 90.0
	root.add_child(board)
	return root


static func _crates(parent: Node3D, b: Array) -> Node3D:
	return _vehicle(parent, b, "industrial.cargo_a_stack", "Crates")


## Old Tam's hut by the ferry stage: a small box, a yellow lamp and his board.
static func _ferry_hut(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := _low_root(parent, b, "FerryHut")
	PrimitiveKit.box(Vector3(0, height * 0.5, 0), Vector3(w - 0.2, height, d - 0.1), MaterialLibrary.shared("facade"), root)
	PrimitiveKit.box(Vector3(0, height + 0.05, 0), Vector3(w, 0.1, d + 0.1), MaterialLibrary.shared("facade_roof"), root)
	var col: Color = Palette.SIGNS.get(String(b[5]), Palette.YELLOW)
	PrimitiveKit.box(Vector3(w * 0.5 - 0.3, height - 0.3, d * 0.5 + 0.05), Vector3(0.2, 0.2, 0.12), MaterialLibrary.emissive(col, 3.0), root).name = "Lamp"
	var board := sign_board(String(SignNames.FIXED["ferry_hut"]), col, w - 0.3)
	board.position = Vector3(-0.1, height - 0.45, d * 0.5 + 0.02)
	root.add_child(board)
	return root


# --- interiors (M1-9) ---------------------------------------------------------------

## An interior wall: a plain slab with a dark skirting strip. An occluder; fades.
static func _interior_wall(parent: Node3D, b: Array) -> StaticBody3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var body := _body(parent, b)
	var wall := MaterialLibrary.unique("office_wall")
	var trim := MaterialLibrary.unique("office_trim")
	PrimitiveKit.box(Vector3.ZERO, Vector3(w, height, d), wall, body).name = "Wall"
	PrimitiveKit.box(Vector3(0, -height * 0.5 + 0.08, 0), Vector3(w + 0.04, 0.16, d + 0.04), trim, body).name = "Skirting"
	PrimitiveKit.box(Vector3(0, height * 0.5 - 0.04, 0), Vector3(w + 0.04, 0.08, d + 0.04), trim, body).name = "Cap"
	body.set_meta("fade_materials", [wall, trim])
	return body


## Sublevel Seven's cover (M3-9): a wall slab with a cold emissive strip at its
## foot, so the pillars read against the dark floor. An occluder; it fades.
static func _pillar(parent: Node3D, b: Array) -> StaticBody3D:
	var body := _interior_wall(parent, b)
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var strip := MaterialLibrary.emissive(Palette.WARDEN_RING.darkened(0.55), 1.4)
	var m := PrimitiveKit.box(Vector3(0, -height * 0.5 + 0.22, 0), Vector3(w + 0.06, 0.08, d + 0.06), strip, body)
	m.name = "Strip"
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade: Array = body.get_meta("fade_materials", [])
	fade.append(strip)
	body.set_meta("fade_materials", fade)
	return body


## The Lantern's stage (M3-10): one low slab of dark wood and a thin warm strip
## along its south edge, the side the room faces. Low: a plain node, no body.
static func _stage(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := _low_root(parent, b, "Stage")
	var wood := MaterialLibrary.solid(Palette.OFFICE_WOOD.darkened(0.45), 0.7)
	PrimitiveKit.box(Vector3(0, height * 0.5, 0), Vector3(w - 0.04, height, d - 0.04), wood, root).name = "Slab"
	var strip := MaterialLibrary.neon(Palette.MOOD_LANTERN_LAMP, 1.6, 0.0)  # M3-15: steady; the room's one sign
	var m := PrimitiveKit.box(Vector3(0, height - 0.06, d * 0.5 - 0.01), Vector3(w - 0.1, 0.05, 0.04), strip, root)
	m.name = "Strip"
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## A booth (M3-10): a table slab at 0.75 between two bench backs of the row's
## height on its north and south sides. Low: a plain node, no body.
static func _booth(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := _low_root(parent, b, "Booth")
	var wood := MaterialLibrary.shared("office_wood")
	var top := MaterialLibrary.shared("office_top")
	var seat := MaterialLibrary.solid(Palette.MOOD_LANTERN_AMBIENT.lightened(0.25), 0.85)
	var bench_d := 0.32
	for side in [-1.0, 1.0]:
		var z: float = side * (d * 0.5 - bench_d * 0.5)
		PrimitiveKit.box(Vector3(0, 0.22, z), Vector3(w - 0.1, 0.44, bench_d), seat, root).name = "Seat"
		PrimitiveKit.box(Vector3(0, height * 0.5, z + side * (bench_d * 0.5 - 0.05)), Vector3(w - 0.1, height, 0.1), seat, root).name = "Back"
	PrimitiveKit.box(Vector3(0, 0.36, 0), Vector3(0.18, 0.72, 0.18), wood, root).name = "Leg"
	PrimitiveKit.box(Vector3(0, 0.75, 0), Vector3(w - 0.5, 0.06, d - bench_d * 2.0 - 0.15), top, root).name = "Top"
	return root


## A round bar table (M3-10) on one leg. The row blocks its whole footprint in
## the grid; the drawn top is smaller. Low: a plain node, no body.
static func _table(parent: Node3D, b: Array) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var root := _low_root(parent, b, "Table")
	var top := MaterialLibrary.shared("office_top")
	var leg := MaterialLibrary.shared("pole")
	var r := minf(w, d) * 0.4
	PrimitiveKit.cylinder(root, Vector3(0, height * 0.5, 0), 0.06, height, leg)
	PrimitiveKit.cylinder(root, Vector3(0, 0.02, 0), r * 0.45, 0.04, leg)
	PrimitiveKit.cylinder(root, Vector3(0, height - 0.03, 0), r, 0.06, top)
	return root


## Desks, cabinets, the counter and shelves: a box of the row's height with a
## darker top edge, plus a few code-built details chosen by kind and hash(key)
## (presentation only). Below OCCLUDER_MIN it is a plain node with no body.
static func _furniture(parent: Node3D, b: Array, key: int, kind: String) -> Node3D:
	var w := float(b[2])
	var d := float(b[3])
	var height := float(b[4])
	var tall := height >= OCCLUDER_MIN
	var root: Node3D
	var base_y := 0.0
	if tall:
		root = _body(parent, b)
		base_y = -height * 0.5
	else:
		root = _low_root(parent, b, kind.capitalize())
	var main := MaterialLibrary.unique("office_metal" if kind in ["cabinet", "shelf"] else "office_wood")
	var top := MaterialLibrary.unique("office_top" if kind != "shelf" else "office_trim")
	var inset := 0.08
	PrimitiveKit.box(Vector3(0, base_y + height * 0.5 - 0.03, 0), Vector3(w - inset, height - 0.06, d - inset), main, root).name = "Box"
	PrimitiveKit.box(Vector3(0, base_y + height - 0.03, 0), Vector3(w - inset * 0.5, 0.06, d - inset * 0.5), top, root).name = "Top"
	var fade: Array = [main, top]
	match kind:
		"desk":
			# A monitor with a lit screen and a paper stack.
			var screen := MaterialLibrary.emissive(Palette.CYAN.darkened(0.35), 1.4)
			fade.append(screen)
			var mx := -w * 0.2 if absi(hash(key)) % 2 == 0 else w * 0.2
			PrimitiveKit.box(Vector3(mx, base_y + height + 0.22, -d * 0.15), Vector3(0.55, 0.36, 0.06), MaterialLibrary.shared("pole"), root).name = "Monitor"
			PrimitiveKit.box(Vector3(mx, base_y + height + 0.22, -d * 0.15 + 0.035), Vector3(0.48, 0.29, 0.01), screen, root).name = "Screen"
			PrimitiveKit.box(Vector3(-mx, base_y + height + 0.05, d * 0.1), Vector3(0.32, 0.1, 0.24), MaterialLibrary.shared("curb"), root).name = "Papers"
		"counter":
			# Greaves's desk: a raised front rail and a desk lamp.
			var lamp := MaterialLibrary.emissive(Palette.WINDOW_WARM, 2.0)
			fade.append(lamp)
			PrimitiveKit.box(Vector3(0, base_y + height + 0.12, d * 0.4), Vector3(w - 0.1, 0.24, 0.08), top, root).name = "Rail"
			PrimitiveKit.box(Vector3(w * 0.35, base_y + height + 0.3, -d * 0.1), Vector3(0.18, 0.1, 0.18), lamp, root).name = "Lamp"
		"cabinet":
			# Drawer lines on the camera-facing side.
			var rows := maxi(2, int(height / 0.4))
			for i in range(1, rows):
				PrimitiveKit.box(Vector3(0, base_y + height * float(i) / rows, d * 0.5 - 0.02), Vector3(w - 0.3, 0.03, 0.02), top, root)
		"shelf":
			# Evidence boxes on three boards, colours by hash.
			var cols := ["CONTAINER_OCHRE", "CURB", "CONTAINER_SLATE"]
			for level in 3:
				var y := base_y + 0.35 + level * 0.65
				PrimitiveKit.box(Vector3(0, y - 0.18, 0), Vector3(w - 0.05, 0.04, d - 0.05), top, root)
				var n := int(d / 0.7)
				for i in n:
					var h := absi(hash("%d:%d:%d" % [key, level, i]))
					if h % 4 == 0:
						continue
					var box_mat := MaterialLibrary.solid(Palette.get_color(cols[h % cols.size()]), 0.8)
					fade.append(box_mat)
					PrimitiveKit.box(Vector3(0, y, -d * 0.5 + 0.35 + i * 0.7), Vector3(w * 0.7, 0.3, 0.5), box_mat, root)
	if tall:
		root.set_meta("fade_materials", fade)
	return root

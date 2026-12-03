class_name WorldView3D
extends Node3D
## Draws the simulation in 3D. Reads CombatSystem / StoryDirector state each
## frame and never writes it. Actors and props come from AssetTable (falling
## back to PrimitiveKit stand-ins); materials come from MaterialLibrary.

var combat: CombatSystem
var story: StoryDirector
var district: Dictionary
var camera_rig: CameraRig

var player_view: Node3D
var enemy_views := {}  # enemy id -> Node3D
var projectile_views := {}  # projectile id -> MeshInstance3D
var evidence_views := {}  # evidence id -> Node3D
var katana_arc: MeshInstance3D
var _time := 0.0

func build(p_district: Dictionary, p_combat: CombatSystem, p_story: StoryDirector, rig: CameraRig) -> void:
	district = p_district
	combat = p_combat
	story = p_story
	camera_rig = rig
	_build_environment()
	_build_ground()
	_build_bounds()
	var i := 0
	for b in district["buildings"]:
		_build_building(b, i)
		i += 1
	for cell in district["street_lights"]:
		_build_street_light(cell)
	for e in story.evidence:
		_build_evidence(e)
	player_view = AssetTable.spawn("char.clay")
	add_child(player_view)
	katana_arc = PrimitiveKit.flat_disc(0.85, Palette.MAGENTA, 0.45)
	add_child(katana_arc)
	for e in combat.enemies:
		var v := AssetTable.spawn("char." + String(e["role"]))
		add_child(v)
		enemy_views[e["id"]] = v
	sync(0.0)


# --- per-frame sync ------------------------------------------------------------

func sync(delta: float) -> void:
	_time += delta
	var p: Dictionary = combat.player
	_place_actor(player_view, p["pos"], p["facing"])
	var katana: bool = p["weapon"] == "katana"
	player_view.get_node("Body/Gun").visible = not katana
	player_view.get_node("Body/Blade").visible = katana
	_flash(player_view, p["flash"] > 0, p["dash_frames"] > 0)
	katana_arc.visible = combat.is_katana_active()
	if katana_arc.visible:
		var dir: Vector2 = p["action"]["dir"]
		katana_arc.position = Iso.to_world(p["pos"] + dir * 0.75, 0.03)

	var cam_basis := camera_rig.camera.global_transform.basis if camera_rig and camera_rig.camera else Basis()
	for e in combat.enemies:
		var v: Node3D = enemy_views[e["id"]]
		_sync_enemy(v, e, cam_basis)

	_sync_projectiles()
	for ev in story.evidence:
		var n: Node3D = evidence_views[ev["id"]]
		n.visible = not ev["collected"]
		var gem: Node3D = n.get_node("Gem")
		gem.rotation.y = _time * 1.8
		gem.position.y = 0.7 + sin(_time * 2.5) * 0.08


func _sync_enemy(v: Node3D, e: Dictionary, cam_basis: Basis) -> void:
	var R: Dictionary = CombatData.ROLES[e["role"]]
	if not e["alive"]:
		v.get_node("Telegraph").visible = false
		v.get_node("Bar").visible = false
		v.get_node("Ring").visible = false
		v.get_node("Body").rotation.x = -1.35  # knocked flat; cleared stays cleared
		v.get_node("Body").position.y = 0.15
		_place_actor(v, e["pos"], e["facing"])
		return
	var hover := 0.0
	if e["role"] in ["swarm", "drifter"]:
		hover = sin(_time * 3.0 + e["index"]) * 0.08
	_place_actor(v, e["pos"], e["facing"], hover)
	_flash(v, e["flash"] > 0, false)

	var tele: MeshInstance3D = v.get_node("Telegraph")
	var showing: bool = e["state"] == "windup" or (e["state"] == "attack" and R["kind"] == "melee")
	tele.visible = showing
	if showing:
		var progress := 1.0 if e["state"] == "attack" else float(e["state_frame"]) / float(R["windup"])
		var mat: StandardMaterial3D = tele.material_override
		mat.albedo_color.a = 0.12 + 0.55 * progress
		var dir: Vector2 = e["attack_dir"]
		# Ground marker in world space, independent of the body's facing.
		tele.global_rotation = Vector3(0.0, atan2(dir.x, dir.y), 0.0)
		if R["kind"] == "ranged":
			tele.global_position = Iso.to_world(e["pos"] + dir * (R["range"] * 0.5), 0.04)
		else:
			tele.global_position = Iso.to_world(e["pos"] + dir * (R["range"] * 0.55), 0.04)

	var bar: Node3D = v.get_node("Bar")
	var frac: float = e["hp"] / e["max_hp"]
	bar.visible = frac < 0.999
	if bar.visible:
		bar.global_transform.basis = cam_basis
		var fill: MeshInstance3D = bar.get_node("Fill")
		fill.scale.x = maxf(0.001, frac)
		fill.position.x = -0.4 * (1.0 - frac)


func _sync_projectiles() -> void:
	var live := {}
	for pr in combat.projectiles:
		live[pr["id"]] = true
		if not projectile_views.has(pr["id"]):
			var col := Palette.CYAN if pr["owner"] == "player" else Palette.YELLOW
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.1
			s.height = 0.2
			m.mesh = s
			m.material_override = MaterialLibrary.emissive(col, 6.0)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			projectile_views[pr["id"]] = m
		projectile_views[pr["id"]].position = Iso.to_world(pr["pos"], 1.0)
	for id in projectile_views.keys():
		if not live.has(id):
			projectile_views[id].queue_free()
			projectile_views.erase(id)


func _place_actor(v: Node3D, pos: Vector2, facing: Vector2, lift: float = 0.0) -> void:
	v.position = Iso.to_world(pos, lift)
	if facing.length_squared() > 0.0001:
		v.get_node("Body").rotation.y = atan2(facing.x, facing.y)


func _flash(v: Node3D, on: bool, dash: bool) -> void:
	for m in v.get_meta("flash_materials", []):
		var mat: StandardMaterial3D = m
		mat.emission_enabled = on or dash
		mat.emission = Color.WHITE if on else Palette.CYAN
		mat.emission_energy_multiplier = 1.6 if on else 0.6


# --- environment and city ---------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.AMBIENT
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Palette.FOG
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Palette.MOON
	moon.light_energy = 0.45
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-58.0, -25.0, 0.0)
	add_child(moon)


func _build_ground() -> void:
	var size: Vector2i = district["size"]
	var mat := MaterialLibrary.shared("asphalt")  # wet: neon and street lights streak across it
	# 4x4-tile chunks, not one big plane: lights are assigned per mesh, and the
	# Compatibility renderer caps lights per mesh, so one plane goes dark.
	const CHUNK := 4
	for cx in range(-CHUNK, size.x + CHUNK, CHUNK):
		for cz in range(-CHUNK, size.y + CHUNK, CHUNK):
			var m := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(CHUNK, CHUNK)
			m.mesh = plane
			m.position = Vector3(cx + CHUNK * 0.5, 0.0, cz + CHUNK * 0.5)
			m.material_override = mat
			add_child(m)
	# Lane dashes down the two main avenues.
	for x in range(1, size.x, 3):
		PrimitiveKit.box(Vector3(x + 0.5, 0.01, 7.5), Vector3(1.2, 0.02, 0.08), MaterialLibrary.emissive(Palette.YELLOW, 0.4), self)
		PrimitiveKit.box(Vector3(x + 0.5, 0.01, 14.5), Vector3(1.2, 0.02, 0.08), MaterialLibrary.emissive(Palette.YELLOW, 0.4), self)


func _build_bounds() -> void:
	var size: Vector2i = district["size"]
	var mat := MaterialLibrary.solid(Palette.CURB, 0.7)
	var edge := MaterialLibrary.solid(Palette.CYAN.darkened(0.55), 0.4)
	var w := float(size.x)
	var h := float(size.y)
	for spec in [
		[Vector3(w * 0.5, 0.25, -0.15), Vector3(w + 0.6, 0.5, 0.3)],
		[Vector3(w * 0.5, 0.25, h + 0.15), Vector3(w + 0.6, 0.5, 0.3)],
		[Vector3(-0.15, 0.25, h * 0.5), Vector3(0.3, 0.5, h)],
		[Vector3(w + 0.15, 0.25, h * 0.5), Vector3(0.3, 0.5, h)],
	]:
		PrimitiveKit.box(spec[0], spec[1], mat, self)
		PrimitiveKit.box(spec[0] + Vector3(0, 0.27, 0), Vector3(spec[1].x, 0.04, spec[1].z), edge, self)


func _build_building(b: Array, idx: int) -> void:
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
	add_child(body)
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
	PrimitiveKit.box(Vector3(center.x, 0.04, center.z), Vector3(w + 0.5, 0.08, d + 0.5), MaterialLibrary.shared("curb"), self)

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
		add_child(light)
	body.set_meta("fade_materials", fade)


func _build_street_light(cell: Vector2i) -> void:
	var lamp := AssetTable.spawn("prop.street_light")
	lamp.position = Iso.to_world(Iso.cell_center(cell))
	add_child(lamp)


func _build_evidence(e: Dictionary) -> void:
	var root := AssetTable.spawn("prop.evidence_marker")
	root.position = Iso.to_world(Iso.cell_center(Vector2i(int(e["cell"][0]), int(e["cell"][1]))))
	add_child(root)
	evidence_views[e["id"]] = root

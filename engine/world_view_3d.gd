class_name WorldView3D
extends Node3D
## Draws the simulation in 3D. Reads CombatSystem / StoryDirector state each
## frame and never writes it. Actors and props come from AssetTable (falling
## back to PrimitiveKit stand-ins); materials come from MaterialLibrary.

var combat: CombatSystem
var story: StoryDirector
var district: Dictionary
var camera_rig: CameraRig

var player_view: ActorView
## enemy id -> ActorView. On the slice every enemy has one; in the region
## (M1-8) it is a cache: a view is made the first time its enemy is within
## Region.LOAD_MARGIN of Clay and freed beyond UNLOAD_MARGIN (56 rigs at once
## would be the first thing to hurt the Deck). Enemies with no view are skipped.
var enemy_views := {}
## Clay's drawn position last frame, for the move/idle pick (view state only).
var _last_player_pos := Vector2.INF
var projectile_views := {}  # projectile id -> MeshInstance3D
var evidence_views := {}  # evidence id -> Node3D
var quest_views := {}  # M3-5: "<quest>|<step>" -> the fetch point's marker
var vend_views := {}  # M4-12: seller id -> its gold marker (only in the space on screen)
var _vend_marks: Array = []  # M4-12: what main handed in; [{"id", "space", "cell"}]
var people_view: PeopleView = null  # region with a case (M2-4): the people Clay talks to
var _evidence_built := 0  # Story.evidence.size() when the markers were built
## Pickups on the ground (M1-15): pickup id -> Node3D. Reconciled with
## combat.pickups by polling in sync(); streamed by distance in the region.
var pickup_views := {}
## Katana trail (M1-7): 8 fan segments revealed over the active frames.
var katana_trail: Node3D
var _trail_mat: StandardMaterial3D
var _trail_linger := 0
## Effects (M1-7): fed by CombatSystem signals; view state only.
var fx: FxPool
var weather: Weather
var reduced_motion := false
var _last_dash_frames := 0
var _dash_fx: CPUParticles3D
var _hold_after := -1  # fixtures: rendered frames until effects freeze
var _held := false
var env: Environment
var moon: DirectionalLight3D
## Sign and street lights in build order; the quality preset's light budget hides
## from the end. Clay's key light and evidence lights are not in it.
var budget_lights: Array[OmniLight3D] = []
## Set when the world is a region (generation 2): zones stream through this
## and each zone keeps its own light budget, so budget_lights stays empty.
var region: Region
var region_view: RegionView
var _time := 0.0
const PICKUP_HEIGHT := 0.55  # the cell's centre above the ground
const PICKUP_SWAY := 0.5  # radians either side of facing the camera
var _mood_zone := ""
# City looks (M3-15): main hands over the moods people_more() already holds; the
# view never reads City. The air follows Clay's zone or room; each zone's signs,
# windows, mist and lamps follow its own look (ZoneView.sync_look).
const LOOK_AMBIENT_TINT := 0.4        # ambient colour toward the tint
const LOOK_FOG_TINT := 0.25           # fog colour toward the tint
const LOOK_FOG_DENSITY_MAX := 0.016   # the thickest the air gets, whatever the zone and look
var _moods := {}
var _failed: Array = []
var _look_snap := false
var _air_look := ""                   # the look id of the air last frame
## Interiors (M1-9): the simulation's spaces (null on the slice). The view
## follows spaces.current: inside, the region is hidden and taken out of the
## physics space, and the matching InteriorView (built on first entry, kept)
## is shown. Views of the other space are hidden, not freed.
var spaces: WorldSpaces
var interior_views := {}  # interior id -> InteriorView
var _view_space := ""
var _bounds: Node3D
var _preset := {}
const MOON_ENERGY := 0.45
const MOON_INSIDE := 0.12

func build(p_district: Dictionary, p_combat: CombatSystem, p_story: StoryDirector, rig: CameraRig,
		p_region: Region = null, p_spaces: WorldSpaces = null) -> void:
	district = p_district
	spaces = p_spaces
	combat = p_combat
	story = p_story
	camera_rig = rig
	region = p_region
	_build_environment()
	if region != null:
		_build_bounds()
		region_view = RegionView.new()
		add_child(region_view)
		region_view.setup(region, story.seed_text)
		region_view.load_now(combat.player["pos"])
	else:
		_build_ground()
		_build_bounds()
		var i := 0
		for b in district["buildings"]:
			BuildingKit.build(self, b, i, budget_lights)
			i += 1
		for cell in district["street_lights"]:
			_build_street_light(cell)
	for e in story.evidence:
		_build_evidence(e)
	if region != null and story.world != null:
		people_view = PeopleView.new()
		people_view.name = "People"
		add_child(people_view)
		people_view.setup(story, story.world)
	player_view = ActorView.create("char.clay")
	add_child(player_view)
	katana_trail = _build_trail()
	add_child(katana_trail)
	if region == null:
		for e in combat.enemies:
			_make_enemy_view(e)
	fx = FxPool.new()
	fx.name = "Fx"
	add_child(fx)
	fx.setup(1.0, false)  # apply_quality re-sizes for the preset
	weather = Weather.new()
	weather.name = "Weather"
	add_child(weather)
	weather.setup(district, 1.0)
	combat.hit_landed.connect(_on_hit_landed)
	combat.projectile_ended.connect(_on_projectile_ended)
	combat.shot_fired.connect(_on_shot_fired)
	combat.enemy_defeated.connect(_on_enemy_defeated_fx)
	combat.pickup_collected.connect(_on_pickup_collected_fx)
	combat.boss_phase_changed.connect(_on_boss_phase_changed)  # M3-9
	combat.boss_ended.connect(_on_boss_ended)
	_last_dash_frames = int(combat.player["dash_frames"])
	sync(0.0)


# --- per-frame sync ------------------------------------------------------------

func sync(delta: float) -> void:
	_time += delta
	var p: Dictionary = combat.player
	if spaces != null and spaces.current != _view_space:
		_switch_space(spaces.current)
	var inside := _view_space != ""
	if inside:
		_drift_mood(spaces.interior(_view_space).layout.get("mood", {}), "in:" + _view_space, delta)
	elif region_view != null:
		region_view.update(p["pos"])
		region_view.sync_looks(_moods, _failed, delta, reduced_motion or _look_snap)
		_look_snap = false
		_sync_mood(p["pos"], delta)
	if inside and interior_views.has(_view_space):
		(interior_views[_view_space] as InteriorView).sync_look(look_id_at(_view_space))
	_place_actor(player_view, p["pos"], p["facing"])
	var tiles_per_sec := 0.0
	if _last_player_pos != Vector2.INF and delta > 0.0:
		tiles_per_sec = p["pos"].distance_to(_last_player_pos) / delta
	_last_player_pos = p["pos"]
	player_view.apply(ActorView.pick_player(p, tiles_per_sec), delta)
	player_view.show_weapon(p["weapon"] == "katana", String(p["action"].get("verb", "")) == "cyberdeck")
	_flash(player_view, p["flash"] > 0, p["dash_frames"] > 0)
	_pose_body(player_view, p["facing"], p["flash"], 0.0, Vector3.ZERO)
	_sync_trail(p)
	_sync_dash(p)
	if not inside:
		weather.follow(Iso.to_world(p["pos"]))
	if _hold_after > 0 and delta > 0.0:
		_hold_after -= 1
		if _hold_after == 0:
			fx.hold()
			_held = true
	_sync_hack_link(delta)  # after the hold check, so a frozen fixture keeps the link

	var cam_basis := camera_rig.camera.global_transform.basis if camera_rig and camera_rig.camera else Basis()
	if region != null and not inside:
		_stream_enemy_views(p["pos"])
	for e in combat.enemies:
		var v: ActorView = enemy_views.get(e["id"])
		if v != null:
			# M3-9: a sealed add is not there yet.
			v.visible = String(e.get("space", "")) == _view_space and not bool(e.get("sealed", false))
			if v.visible:
				_sync_enemy(v, e, cam_basis, delta)
	if inside:
		_sync_tethers()
	_sync_shield_links()

	_sync_projectiles()
	if people_view != null:
		people_view.reduced_motion = reduced_motion
		people_view.sync(_view_space, p["pos"], delta)
	_sync_evidence(inside)
	_sync_quest_points()
	_sync_vend_points()
	_sync_pickups(p["pos"], cam_basis)


## Evidence markers. Generation 1: the three pickups, on the street until
## collected. Generation 2 (M2-5): one marker per clue point, shown while the
## clue is available, unfound and in the space Clay is in. The set is rebuilt
## when Story.evidence changes size (new game, load).
func _sync_evidence(inside: bool) -> void:
	if story.evidence.size() != _evidence_built:
		_rebuild_evidence()
	var case_mode := story.state != null
	for ev in story.evidence:
		var n: Node3D = evidence_views.get(ev["id"])
		if n == null:
			continue
		if case_mode:
			n.visible = bool(ev.get("available", false)) and not ev["collected"] and String(ev.get("space", "")) == _view_space
		else:
			n.visible = not ev["collected"] and not inside
		# M2-4: a person's body stands on a talk or interview point, so the
		# marker keeps its cyan ring and drops the stand-in figure.
		var ghost: Node3D = n.get_node_or_null("Outline")
		if ghost != null:
			ghost.visible = people_view == null
		var gem: Node3D = n.get_node_or_null("Gem")
		if gem != null and n.visible:
			_spin_gem(gem)


## M3-5: a marker on each fetch point of an active quest (CaseWorld.quest_points),
## the evidence marker in Palette.QUEST, in the space Clay is in. A marker whose
## step is no longer current is freed.
func _sync_quest_points() -> void:
	var want := {}
	if story.world != null and not story.quests.is_empty():
		for pt in story.world.quest_points(story.quest_slate, story.quests):
			want["%s|%s" % [pt["quest"], pt["step"]]] = pt
	for key in quest_views.keys():
		if not want.has(key):
			var old: Node3D = quest_views[key]
			if is_instance_valid(old):
				old.queue_free()
			quest_views.erase(key)
	for key in want:
		var pt: Dictionary = want[key]
		if not quest_views.has(key):
			quest_views[key] = _gold_marker(pt["cell"])
		var n: Node3D = quest_views[key]
		n.visible = String(pt["space"]) == _view_space
		var gem: Node3D = n.get_node_or_null("Gem")
		if gem != null and n.visible:
			_spin_gem(gem)


## The gold marker (M3-5's fetch point; M4-12's sellers use it too), added as a child.
func _gold_marker(cell: Vector2i) -> Node3D:
	var root := AssetTable.spawn("prop.evidence_marker")
	root.position = Iso.to_world(Iso.cell_center(cell))
	var mat := MaterialLibrary.emissive(Palette.QUEST, 0.7)
	for m in root.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = mat
	for l in root.find_children("*", "OmniLight3D", true, false):
		(l as OmniLight3D).light_color = Palette.QUEST
	add_child(root)
	return root


## M4-12: main hands the marks to draw (open sellers Clay could eat at now).
func set_vend_marks(marks: Array) -> void:
	_vend_marks = marks


## A marker only for a mark in the space on screen; every other one is freed.
func _sync_vend_points() -> void:
	var want := {}
	for pt in _vend_marks:
		if String(pt.get("space", "")) == _view_space:
			want[String(pt["id"])] = pt
	for key in vend_views.keys():
		var old: Node3D = vend_views[key]
		if not want.has(key) or not is_instance_valid(old) or old.position != Iso.to_world(Iso.cell_center(want[key]["cell"])):
			if is_instance_valid(old):
				old.queue_free()
			vend_views.erase(key)
	for key in want:
		if not vend_views.has(key):
			vend_views[key] = _gold_marker(want[key]["cell"])
		var gem: Node3D = vend_views[key].get_node_or_null("Gem")
		if gem != null:
			_spin_gem(gem)


## The evidence gem's spin and bob; M4-2: still under reduced motion.
func _spin_gem(gem: Node3D) -> void:
	if reduced_motion:
		gem.rotation.y = 0.0
		gem.position.y = 0.7
	else:
		gem.rotation.y = _time * 1.8
		gem.position.y = 0.7 + sin(_time * 2.5) * 0.08


func _rebuild_evidence() -> void:
	for id in evidence_views:
		var old: Node3D = evidence_views[id]
		if is_instance_valid(old):
			old.queue_free()
	evidence_views = {}
	for e in story.evidence:
		_build_evidence(e)


## Pickups (M1-15): free views whose cell is gone (collected, or replaced by a
## load); make one for each cell without a view (in the region only within
## LOAD_MARGIN of Clay), free one beyond UNLOAD_MARGIN. Never writes the sim.
func _sync_pickups(pos: Vector2, cam_basis: Basis = Basis()) -> void:
	var live := {}
	for pk in combat.pickups:
		live[pk["id"]] = pk
	for id in pickup_views.keys():
		var drop: bool = not live.has(id)
		if not drop and region != null and pos.distance_to(live[id]["pos"]) > Region.UNLOAD_MARGIN:
			drop = true
		if drop:
			var old: Node3D = pickup_views[id]
			pickup_views.erase(id)
			remove_child(old)
			old.queue_free()
	var face_yaw := atan2(cam_basis.z.x, cam_basis.z.z)
	var inside := _view_space != ""  # every cell lies on the street (M1-15)
	for pk in combat.pickups:
		var id: String = pk["id"]
		if inside:
			if pickup_views.has(id):
				pickup_views[id].visible = false
			continue
		if not pickup_views.has(id):
			if region != null and pos.distance_to(pk["pos"]) > Region.LOAD_MARGIN:
				continue
			var root := AssetTable.spawn("prop.pickup_" + String(pk["kind"]))
			if root == null:
				continue
			add_child(root)
			pickup_views[id] = root
		var n: Node3D = pickup_views[id]
		n.visible = true
		n.position = Iso.to_world(pk["pos"])
		var cell: Node3D = n.get_node_or_null("Cell")
		if cell == null:
			continue
		# The plus faces the camera and sways (a full spin showed it edge-on
		# half the time, where it read as a blob: M1-15 screenshot check).
		if reduced_motion:
			cell.rotation.y = face_yaw
			cell.position.y = PICKUP_HEIGHT
		else:
			var phase := float(posmod(hash(id), 628)) / 100.0
			cell.rotation.y = face_yaw + sin(_time * 1.2 + phase) * PICKUP_SWAY
			cell.position.y = PICKUP_HEIGHT + sin(_time * 2.5 + phase) * 0.06


func _on_pickup_collected_fx(_id: String, _kind: String, pos: Vector2, _healed: float) -> void:
	fx.play("pickup_heal", Iso.to_world(pos, 0.6), Vector3.UP)


func _make_enemy_view(e: Dictionary) -> ActorView:
	var v := ActorView.create("char." + String(e["role"]))
	add_child(v)
	enemy_views[e["id"]] = v
	return v


## Region only: views follow distance to Clay, with the same two margins as the
## zones so a view never flickers at a line. Reads simulation state only.
func _stream_enemy_views(pos: Vector2) -> void:
	for e in combat.enemies:
		if String(e.get("space", "")) != "":
			continue  # an interior's enemies (M3-9) are made when Clay goes in
		var d: float = pos.distance_to(e["pos"])
		var has: bool = enemy_views.has(e["id"])
		if not has and d <= Region.LOAD_MARGIN:
			_make_enemy_view(e)
		elif has and d > Region.UNLOAD_MARGIN:
			var v: Node3D = enemy_views[e["id"]]
			enemy_views.erase(e["id"])
			remove_child(v)
			v.queue_free()


func _sync_enemy(v: ActorView, e: Dictionary, cam_basis: Basis, delta: float = 0.0) -> void:
	var R: Dictionary = CombatData.ROLES[e["role"]]
	if CombatData.is_boss_role(String(e["role"])):
		_sync_boss(v, e, delta)  # M3-9: the generic pose, telegraph and bar code is skipped
		return
	v.apply(ActorView.pick_enemy(e), delta)
	if not e["alive"]:
		v.get_node("Body").transform.basis = Basis()  # drop any punch or lean
		v.get_node("Telegraph").visible = false
		v.get_node("Bar").visible = false
		v.get_node("Ring").visible = false
		v.set_status({}, reduced_motion)  # a body keeps no glitch
		if v.anim == null:
			v.get_node("Body").rotation.x = -1.35  # primitive: knocked flat
			v.get_node("Body").position.y = 0.15
		# A rig holds its death pose instead. Cleared stays cleared either way.
		_place_actor(v, e["pos"], e["facing"])
		return
	var hover := 0.0
	if v.anim == null and e["role"] in ["swarm", "drifter"] and not reduced_motion:  # M4-2: still under reduced motion
		hover = sin(_time * 3.0 + e["index"]) * 0.08
	_place_actor(v, e["pos"], e["facing"], hover)
	_flash(v, e["flash"] > 0, false)
	v.set_status(e, reduced_motion)  # Cyberdeck glitch bands (M3-7)
	var faded: bool = e["state"] == "vanish"  # M3-10: the Stalker's fade
	v.set_vanished(faded)
	v.get_node("Ring").visible = not faded
	v.set_support_shield(CombatSystem.shield_of(e) > 0.0)
	var lean: float = v.get_meta("lean", 0.0)
	if not _held:
		lean = maxf(0.0, lean - delta * LEAN_DECAY)
		v.set_meta("lean", lean)
	_pose_body(v, e["facing"], e["flash"], lean, v.get_meta("lean_dir", Vector3.ZERO))

	var tele: MeshInstance3D = v.get_node("Telegraph")
	var showing: bool = e["state"] == "windup" or (e["state"] == "attack" and R["kind"] == "melee")
	if R["kind"] == "support" and String(e.get("cast", "")) == "shield":
		showing = false  # a shield cast shows as the tether pulsing to its ally (_sync_shield_links)
	tele.visible = showing
	if showing:
		var progress := 1.0 if e["state"] == "attack" else float(e["state_frame"]) / float(CombatSystem.windup_frames_of(e))
		var mat: StandardMaterial3D = tele.material_override
		mat.albedo_color.a = 0.12 + 0.55 * progress
		var dir: Vector2 = e["attack_dir"]
		# Ground marker in world space, independent of the body's facing.
		tele.global_rotation = Vector3(0.0, atan2(dir.x, dir.y), 0.0)
		if R["kind"] == "ranged" or R["kind"] == "support":
			tele.global_position = Iso.to_world(e["pos"] + dir * (R["range"] * 0.5), 0.04)
		else:
			tele.global_position = Iso.to_world(e["pos"] + dir * (R["range"] * 0.55), 0.04)

	var bar: Node3D = v.get_node("Bar")
	var frac: float = e["hp"] / e["max_hp"]
	bar.visible = frac < 0.999 and not faded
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


# --- effects (M1-7) ------------------------------------------------------------------

const TRAIL_SEGMENTS := 8
const TRAIL_LINGER := 4  # rendered frames the fan stays, fading, after the last active frame
const TRAIL_HEIGHT := 0.9
const PUNCH := 0.12  # body scale at a fresh hit (flash 6)
const LEAN_MAX := 0.35  # radians at a fresh katana hit
const LEAN_DECAY := 5.0  # per second
const SPARK_SURFACE := 0.45  # tiles from an enemy's centre to its struck side


## Segments of the fan shown at action frame f: ceil(8 * (f - startup) / active), 0..8.
static func trail_segments(f: int, startup: int, active: int) -> int:
	return clampi(int(ceil(float(TRAIL_SEGMENTS) * float(f - startup) / float(active))), 0, TRAIL_SEGMENTS)


## The fan, built once: 8 band segments spanning the katana's arc at its reach,
## centred on local +Z, brighter toward the leading edge.
func _build_trail() -> Node3D:
	var V: Dictionary = CombatData.VERBS["katana"]
	var root := Node3D.new()
	root.name = "KatanaTrail"
	_trail_mat = MaterialLibrary.trail(Palette.MAGENTA, 3.0)
	var arc := deg_to_rad(float(V["arc_deg"]))
	var outer := float(V["reach"])
	var inner := outer * 0.45
	for i in TRAIL_SEGMENTS:
		var a0 := -arc * 0.5 + arc * i / TRAIL_SEGMENTS
		var a1 := -arc * 0.5 + arc * (i + 1) / TRAIL_SEGMENTS
		var c0 := Color(1, 1, 1, 0.45 + 0.55 * i / TRAIL_SEGMENTS)
		var c1 := Color(1, 1, 1, 0.45 + 0.55 * (i + 1) / TRAIL_SEGMENTS)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := [Vector3(sin(a0), 0, cos(a0)) * inner, Vector3(sin(a0), 0, cos(a0)) * outer,
			Vector3(sin(a1), 0, cos(a1)) * outer, Vector3(sin(a1), 0, cos(a1)) * inner]
		var cols := [Color(c0, c0.a * 0.35), c0, c1, Color(c1, c1.a * 0.35)]
		for t in [[0, 1, 2], [0, 2, 3]]:
			for k in t:
				st.set_color(cols[k])
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[k])
		var m := MeshInstance3D.new()
		m.name = "Seg%d" % i
		m.mesh = st.commit()
		m.material_override = _trail_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
	root.visible = false
	return root


func _sync_trail(p: Dictionary) -> void:
	var a: Dictionary = p.get("action", {})
	if combat.is_katana_active():
		var V: Dictionary = CombatData.VERBS["katana"]
		var n := trail_segments(int(a["frame"]), int(V["startup"]), int(V["active"]))
		for i in TRAIL_SEGMENTS:
			katana_trail.get_child(i).visible = i < n
		var dir: Vector2 = a["dir"]
		katana_trail.position = Iso.to_world(p["pos"], TRAIL_HEIGHT)
		katana_trail.rotation.y = atan2(dir.x, dir.y)
		katana_trail.visible = true
		_trail_linger = TRAIL_LINGER
		MaterialLibrary.set_trail_alpha(_trail_mat, 1.0)
	elif _trail_linger > 0:
		katana_trail.visible = true
		MaterialLibrary.set_trail_alpha(_trail_mat, float(_trail_linger) / float(TRAIL_LINGER + 1))
		if not _held:
			_trail_linger -= 1
		katana_trail.position = Iso.to_world(p["pos"], TRAIL_HEIGHT)
	else:
		katana_trail.visible = false


func _sync_dash(p: Dictionary) -> void:
	var frames := int(p["dash_frames"])
	var at := Iso.to_world(p["pos"], 0.9)
	if frames > 0 and _last_dash_frames == 0:
		var d: Vector2 = p["dash_dir"]
		_dash_fx = fx.play("dash_trail", at, Vector3(-d.x, 0.0, -d.y))
	elif frames > 0 and _dash_fx != null:
		_dash_fx.position = at
	if frames == 0:
		_dash_fx = null
	_last_dash_frames = frames


## Scale punch on a hit (flash, capped at 6) and a lean away from a katana hit,
## on the actor's Body. View state only; reduced motion turns both off.
func _pose_body(v: Node3D, facing: Vector2, flash: int, lean: float, lean_dir: Vector3) -> void:
	var body: Node3D = v.get_node("Body")
	var yaw := body.rotation.y
	if facing.length_squared() > 0.0001:
		yaw = atan2(facing.x, facing.y)
	var punch := 1.0
	var tilt := 0.0
	if not reduced_motion:
		punch = 1.0 + PUNCH * mini(flash, 6) / 6.0
		tilt = lean * LEAN_MAX
	var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * punch)
	if tilt > 0.0 and lean_dir.length_squared() > 0.0001:
		var axis := Vector3.UP.cross(lean_dir).normalized()
		b = Basis(axis, tilt) * b
	body.transform.basis = b


## The Hack's link (M3-7): one thin cyan bar from Clay's hand to the target,
## shown for HACK_LINK_FRAMES rendered frames. One mesh, built on first use.
const HACK_LINK_FRAMES := 6
const HACK_LINK_WIDTH := 0.035  # thinner than a telegraph
var hack_link: MeshInstance3D = null
var _hack_link_frames := 0


func _show_hack_link(from: Vector2, to: Vector2) -> void:
	if hack_link == null:
		hack_link = MeshInstance3D.new()
		hack_link.name = "HackLink"
		var box := BoxMesh.new()
		box.size = Vector3(HACK_LINK_WIDTH, HACK_LINK_WIDTH, 1.0)
		hack_link.mesh = box
		hack_link.material_override = MaterialLibrary.emissive(Palette.CYAN, 4.0)
		hack_link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hack_link)
	var a := Iso.to_world(from, 1.05)
	var b := Iso.to_world(to, 1.0)
	var length := a.distance_to(b)
	if length < 0.01:
		hack_link.visible = false
		return
	hack_link.position = (a + b) * 0.5
	hack_link.basis = Basis.looking_at(b - a, Vector3.UP).scaled(Vector3(1.0, 1.0, length))
	hack_link.visible = true
	_hack_link_frames = HACK_LINK_FRAMES


func _sync_hack_link(delta: float) -> void:
	if hack_link == null:
		return
	hack_link.visible = _hack_link_frames > 0
	if delta > 0.0 and not _held and _hack_link_frames > 0:
		_hack_link_frames -= 1


## M3-14: who gets a gold mark ({person: "offer" | "step"}, Quests.people_wanted
## as main works it out). Stored on the people view; a no-op without one.
func set_people_wanted(wanted: Dictionary) -> void:
	if people_view != null:
		people_view.wanted = wanted.duplicate()


func set_reduced_motion(on: bool) -> void:
	reduced_motion = on
	fx.flashes_enabled = not on
	weather.set_reduced_motion(on)


## Fixtures: effects step at a fixed 60 fps (so a slow software frame moves
## them at most 0.1 s), run this many rendered frames, then freeze.
func hold_effects_after(frames: int) -> void:
	_hold_after = frames
	fx.fixed_step(true)


func _on_hit_landed(pos: Vector2, dir: Vector2, kind: String, _lethal: bool) -> void:
	# Sparks start on the struck side of the body and spray back toward the
	# attacker; started at the centre they flew into the body and were hidden.
	var back := Vector3(-dir.x, 0.35, -dir.y)
	var face := Iso.to_world(pos - dir * SPARK_SURFACE, 1.0)
	match kind:
		"pulse":
			fx.play("spark_pulse", face, back)
		"katana":
			fx.play("spark_katana", face, back)
			for e in combat.enemies:
				if e["pos"].distance_squared_to(pos) < 0.0001 and enemy_views.has(e["id"]):
					var v: Node3D = enemy_views[e["id"]]
					v.set_meta("lean", 1.0)
					v.set_meta("lean_dir", Vector3(dir.x, 0.0, dir.y).normalized())
					break
		"enemy_melee", "enemy_shot":
			fx.play("hurt_burst", Iso.to_world(pos, 1.0), Vector3.UP)
		"hack":
			fx.play("spark_hack", Iso.to_world(pos, 1.0), Vector3.UP)
			_show_hack_link(combat.player["pos"], pos)
		"burn":
			fx.play("burn_tick", Iso.to_world(pos, 1.0), Vector3.UP)
		"turned":
			fx.play("hurt_burst", Iso.to_world(pos, 1.0), Vector3.UP)


func _on_projectile_ended(pos: Vector2, dir: Vector2, reason: String) -> void:
	if reason == "wall":
		fx.play("spark_wall", Iso.to_world(pos, 1.0), -Vector3(dir.x, -0.25, dir.y))


## shot_fired passes "player" or "enemy" (not an id); the new projectile is the
## last one in the list, so the flash sits where the shot starts.
func _on_shot_fired(owner: String) -> void:
	if combat.projectiles.is_empty():
		return
	var pr: Dictionary = combat.projectiles.back()
	var d: Vector2 = pr["dir"]
	if owner == "player":
		fx.play("muzzle_pulse", Iso.to_world(combat.player["pos"] + d * 0.5, 1.0), Vector3(d.x, 0.0, d.y))
	else:
		fx.play("muzzle_enemy", Iso.to_world(pr["pos"], 1.0), Vector3(d.x, 0.0, d.y))


func _on_enemy_defeated_fx(enemy_id: String, _xp: int, _credits: int) -> void:
	for e in combat.enemies:
		if e["id"] == enemy_id:
			fx.play("defeat_burst", Iso.to_world(e["pos"], 0.9), Vector3.UP, role_color(String(e["role"])))
			return


## The role's saturated colour: its ground ring.
static func role_color(role: String) -> Color:
	var c: Dictionary = AssetTable.CHARACTERS.get("char." + role, {})
	if c.has("ring"):
		return Palette.get_color(String(c["ring"]))
	return PrimitiveKit.ROLE_COLORS.get(role, Palette.CYAN)


func _flash(v: Node3D, on: bool, dash: bool) -> void:
	for m in v.get_meta("flash_materials", []):
		var mat: StandardMaterial3D = m
		mat.emission_enabled = on or dash
		mat.emission = Color.WHITE if on else Palette.CYAN
		mat.emission_energy_multiplier = 1.6 if on else 0.6


# --- quality ---------------------------------------------------------------------

## Reads the view keys of a quality preset (QualityPresets.apply sets the
## renderer-level ones). Sign and street lights past max_dynamic_lights are
## hidden in build order; omni_shadows switches their shadows.
func apply_quality(preset: Dictionary) -> void:
	_preset = preset
	for id in interior_views.keys():
		interior_views[id].apply_quality(preset)
	if region_view != null:
		region_view.apply_quality(preset)
	MaterialLibrary.set_backdrop_layers(int(preset.get("backdrop_layers", 2)))
	var p_scale := float(preset.get("particles_scale", 1.0))
	fx.setup(p_scale, int(preset.get("max_dynamic_lights", 32)) <= 12)
	fx.flashes_enabled = not reduced_motion
	weather.set_particles_scale(p_scale)
	var cap := int(preset.get("max_dynamic_lights", budget_lights.size()))
	var shadows := bool(preset.get("omni_shadows", false))
	for i in budget_lights.size():
		budget_lights[i].visible = i < cap
		budget_lights[i].shadow_enabled = shadows


# --- region ----------------------------------------------------------------------

## After Clay is moved by a load or a fixture: every zone wanted at his
## position is built before the next frame, and the mood snaps.
func snap_streaming() -> void:
	if region_view == null:
		return
	region_view.load_now(combat.player["pos"])
	region_view.sync_looks(_moods, _failed, 0.0, true)
	_look_snap = true
	_mood_zone = ""
	_sync_mood(combat.player["pos"], 0.0)


## M3-15: main hands over what people_more() already holds ({zone: mood} and the
## failed zone ids); kept until the next call. Read only.
func set_city(moods: Dictionary, failed: Array) -> void:
	_moods = moods
	_failed = failed


## The look of a zone id, or of a room ("in:<id>" or the bare interior id): its
## street door's zone. "" with no region.
func look_id_at(key: String) -> String:
	if region == null:
		return ""
	var id := key.trim_prefix("in:")
	if not region.has_zone(id):
		id = String(region.door(id).get("zone", ""))
	if id == "":
		return ""
	return CityData.look_id(String(_moods.get(id, "")), _failed.has(id))


## Ambient and fog drift toward the mood of the zone Clay stands in.
func _sync_mood(pos: Vector2, delta: float) -> void:
	var id := region.zone_of(pos)
	if id == "":
		return
	_drift_mood(region.zone(id).get("mood", {}), id, delta)


## The one mood blend, for zones and interiors: snaps on the first call after
## _mood_zone is cleared, then drifts.
## M3-15: the zone's (or room's street zone's) look tints the air and, outdoors
## only, thickens or thins the fog up to LOOK_FOG_DENSITY_MAX. A steady zone
## gives exactly the mood's own three targets.
func _drift_mood(mood: Dictionary, key: String, delta: float) -> void:
	if mood.is_empty():
		return
	var look := look_id_at(key)
	var row := CityData.look_of(look, look == "fallen")
	var k := 1.0 if _mood_zone == "" else 1.0 - exp(-1.5 * delta)
	if reduced_motion and key == _mood_zone and look != _air_look:
		k = 1.0
	_air_look = look
	_mood_zone = key
	var ambient := Palette.get_color(String(mood["ambient"]))
	var fog := Palette.get_color(String(mood["fog"]))
	var density := float(mood["fog_density"])
	var tint := String(row["tint"])
	if tint != "":
		var c := Palette.get_color(tint)
		ambient = ambient.lerp(c, LOOK_AMBIENT_TINT)
		fog = fog.lerp(c, LOOK_FOG_TINT)
	if not key.begins_with("in:"):
		density = minf(density * float(row["fog"]), LOOK_FOG_DENSITY_MAX)
	env.ambient_light_color = env.ambient_light_color.lerp(ambient, k)
	env.fog_light_color = env.fog_light_color.lerp(fog, k)
	env.fog_density = lerpf(env.fog_density, density, k)


# --- interiors (M1-9) ---------------------------------------------------------------

## Follows spaces.current. Inside: the region is hidden and disabled (its
## occluder bodies leave the physics space, so the camera ray only meets the
## room), weather and the region bounds are hidden, the moon dims, the room is
## shown. Outside: the reverse, and the zones around Clay load at once.
func _switch_space(to: String) -> void:
	_view_space = to
	_mood_zone = ""
	var inside := to != ""
	if inside:
		for e in combat.enemies:  # M3-9: the room's own enemies (the boss room)
			if String(e.get("space", "")) == to and not enemy_views.has(e["id"]):
				_make_enemy_view(e)
	if inside and not interior_views.has(to):
		var iv := InteriorView.new()
		add_child(iv)
		iv.setup(spaces.interior(to))
		if not _preset.is_empty():
			iv.apply_quality(_preset)
		interior_views[to] = iv
	for id in interior_views.keys():
		var iv: InteriorView = interior_views[id]
		iv.visible = id == to
		iv.process_mode = Node.PROCESS_MODE_INHERIT if id == to else Node.PROCESS_MODE_DISABLED
	if region_view != null:
		region_view.visible = not inside
		region_view.process_mode = Node.PROCESS_MODE_DISABLED if inside else Node.PROCESS_MODE_INHERIT
		if not inside:
			region_view.load_now(combat.player["pos"])
	if _bounds != null:
		_bounds.visible = not inside
	weather.visible = not inside
	moon.light_energy = MOON_INSIDE if inside else MOON_ENERGY
	for id in projectile_views.keys():
		projectile_views[id].visible = not inside


func interior_view(id: String) -> InteriorView:
	return interior_views.get(id)


# --- environment and city ---------------------------------------------------------

func _build_environment() -> void:
	env = Environment.new()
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
	moon = DirectionalLight3D.new()
	moon.light_color = Palette.MOON
	moon.light_energy = MOON_ENERGY
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-58.0, -25.0, 0.0)
	add_child(moon)


func _build_ground() -> void:
	var size: Vector2i = district["size"]
	var mat := MaterialLibrary.surface("street", Palette.LAMP_LIGHT)  # wet: puddles, rain rings, streaked lamp colour
	var deep := RegionView.make_backdrop(Vector2(size))
	add_child(deep)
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
	_bounds = Node3D.new()
	_bounds.name = "Bounds"
	add_child(_bounds)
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
		PrimitiveKit.box(spec[0], spec[1], mat, _bounds)
		PrimitiveKit.box(spec[0] + Vector3(0, 0.27, 0), Vector3(spec[1].x, 0.04, spec[1].z), edge, _bounds)


func _build_street_light(cell: Vector2i) -> void:
	var lamp := AssetTable.spawn("prop.street_light")
	lamp.position = Iso.to_world(Iso.cell_center(cell))
	add_child(lamp)
	for child in lamp.find_children("*", "OmniLight3D", true, false):
		budget_lights.append(child)


func _build_evidence(e: Dictionary) -> void:
	var talk := String(e.get("source", "")) in ["talk", "interview"]
	var root := AssetTable.spawn("prop.contact_marker" if talk else "prop.evidence_marker")
	root.position = Iso.to_world(Iso.cell_center(Vector2i(int(e["cell"][0]), int(e["cell"][1]))))
	root.visible = false
	add_child(root)
	evidence_views[e["id"]] = root
	_evidence_built = story.evidence.size()


# --- kit showcase (fixture only) ----------------------------------------------------

## Lays out every AssetTable model whose role starts with category (all if
## empty) on a dark floor: rows of 8 along the screen's horizontal, 6 units
## apart for buildings and 3 otherwise, each labelled, with a 1.8 unit
## reference capsule at the start of each row. The street is hidden, the
## moon and environment stay. Returns the node the camera should centre on;
## showcase_zoom is the camera size that frames it at 16:10.
var showcase_zoom := 26.0


func build_showcase(category: String) -> Node3D:
	for c in get_children():
		if not (c is WorldEnvironment or c is DirectionalLight3D):
			c.visible = false
	var roles: Array = []
	for r in AssetTable.roles("model"):
		if category == "" or String(r).begins_with(category + "."):
			roles.append(r)
	var shelf := Node3D.new()
	shelf.name = "Showcase"
	shelf.position = Vector3(-200.0, 0.0, -200.0)  # well away from the street
	add_child(shelf)
	var yaw := deg_to_rad(Iso.YAW_DEG)
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))  # screen right on the ground
	var down := Vector3(sin(yaw), 0.0, cos(yaw))    # screen down on the ground
	# Spacing follows the widest footprint on the shelf: 6 for buildings, at least 3.
	# Rows recede up the screen at sin(pitch) per unit while a model rises at
	# cos(pitch), so row spacing also grows with the tallest model.
	var widest := 0.0
	var tallest := 0.0
	for r in roles:
		var sc := float(AssetTable.MODEL_SCALE.get(r, 1.0))
		var ext := _kit_extent(String(r)) * sc
		widest = maxf(widest, ext.x)
		tallest = maxf(tallest, ext.y)
	var step := maxf(3.0, ceilf(widest) + 1.0)
	var pitch := deg_to_rad(-Iso.PITCH_DEG)
	var row_step := maxf(step, widest * 0.5 + (tallest * cos(pitch) + 1.0) / sin(pitch))
	const PER_ROW := 8
	var rows := int(ceil(roles.size() / float(PER_ROW)))
	var cols := mini(PER_ROW, roles.size()) + 1  # plus the reference capsule
	var fit_w := step * (cols + 0.5) / 1.6
	var fit_h := (rows - 1) * row_step * sin(pitch) + tallest * cos(pitch) + 3.0
	showcase_zoom = maxf(CameraRig.ZOOM_MIN, maxf(fit_w, fit_h))
	var origin := -right * step * (cols - 3) * 0.5 - down * row_step * (rows - 1) * 0.5
	var floor_size := maxf(step * (PER_ROW + 2), row_step * (rows + 2))
	var floor := PrimitiveKit.box(Vector3(0, -0.05, 0), Vector3(floor_size * 1.5, 0.1, floor_size * 1.5), MaterialLibrary.shared("curb"), shelf)
	floor.rotation.y = yaw
	var ref_mat := MaterialLibrary.solid(Palette.COAT.lightened(0.25), 0.55)
	for row in rows:
		var ref_pos := origin + down * row_step * row - right * step
		PrimitiveKit.capsule(shelf, ref_pos + Vector3(0, 0.9, 0), 0.25, 1.8, ref_mat)
		_showcase_label(shelf, "1.8 m", ref_pos, showcase_zoom)
	for i in roles.size():
		var pos: Vector3 = origin + right * step * (i % PER_ROW) + down * row_step * (i / PER_ROW)
		var n := AssetTable.spawn(roles[i])
		if n == null:
			continue
		n.position = pos
		shelf.add_child(n)
		_showcase_label(shelf, String(roles[i]).get_slice(".", 1) if not String(roles[i]).begins_with("char.model.") else String(roles[i]).trim_prefix("char.model."), pos, showcase_zoom)
	# Two cool fill lights so the shelf reads like a lit street, not just moonlight.
	for row in rows:
		for side in [-1.0, 1.0]:
			var fill := OmniLight3D.new()
			fill.light_color = Palette.KEY_LIGHT if side < 0.0 else Palette.LAMP_LIGHT
			fill.light_energy = 2.0
			fill.omni_range = step * 5.0
			fill.shadow_enabled = false
			fill.position = origin + down * (row_step * row + step * 0.4) + right * step * ((cols - 3) * 0.5 + side * cols * 0.25) + Vector3(0, step * 1.2, 0)
			shelf.add_child(fill)
	return shelf


## Cast fixture (M1-6): Clay, the five roles and a Drifter in one row across
## the screen on an open floor, turned three-quarters to the camera, each frozen at its attack's
## hit pose, with a 1.8 unit reference capsule at the end. primitives = true
## spawns the PrimitiveKit stand-ins instead (the "before" shot; roles with no
## stand-in are left out). Returns the node to centre on.
const CAST_ROLES := ["char.clay", "char.bruiser", "char.sniper", "char.swarm", "char.hacker",
	"char.stalker", "char.drifter"]


func build_cast(primitives: bool) -> Node3D:
	for c in get_children():
		if not (c is WorldEnvironment or c is DirectionalLight3D):
			c.visible = false
	var shelf := Node3D.new()
	shelf.name = "Cast"
	shelf.position = Vector3(-200.0, 0.0, -200.0)
	add_child(shelf)
	var yaw := deg_to_rad(Iso.YAW_DEG)
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	const STEP := 1.9
	showcase_zoom = 9.0
	var floor := PrimitiveKit.box(Vector3(0, -0.05, 0), Vector3(30, 0.1, 30), MaterialLibrary.shared("asphalt"), shelf)
	floor.rotation.y = yaw
	var count := CAST_ROLES.size() + 1
	var origin := -right * STEP * (count - 1) * 0.5
	for i in CAST_ROLES.size():
		var role: String = CAST_ROLES[i]
		var pos := origin + right * STEP * i
		var n: Node3D = PrimitiveKit.build(role) if primitives else ActorView.create(role)
		if n == null:
			continue
		shelf.add_child(n)
		n.position = pos
		# Three-quarter view toward screen right: square to the camera, every
		# barrel and punch points at the lens and foreshortens to a dot.
		n.get_node("Body").rotation.y = yaw + PI / 4.0
		if n is ActorView:
			var av: ActorView = n
			av.show_weapon(false)
			var key := "pulse" if role == "char.clay" else "attack"
			var clip := ActorView.clip_for(role, key)
			av.apply({"logical": key, "mode": "seek", "t": ActorView.hit_fraction(clip), "speed": 1.0}, 0.0)
		elif n.get_node_or_null("Body/Blade"):
			n.get_node("Body/Blade").visible = false
		_showcase_label(shelf, role.trim_prefix("char."), pos, showcase_zoom * 1.6)
	var ref_pos := origin + right * STEP * CAST_ROLES.size()
	PrimitiveKit.capsule(shelf, ref_pos + Vector3(0, 0.9, 0), 0.25, 1.8, MaterialLibrary.solid(Palette.COAT.lightened(0.25), 0.55))
	_showcase_label(shelf, "1.8 m", ref_pos, showcase_zoom * 1.6)
	for side in [-1.0, 1.0]:
		var fill := OmniLight3D.new()
		fill.light_color = Palette.KEY_LIGHT if side < 0.0 else Palette.LAMP_LIGHT
		fill.light_energy = 2.0
		fill.omni_range = 14.0
		fill.position = right * side * 5.0 + Vector3(4.0, 5.0, 4.0)
		shelf.add_child(fill)
	return shelf


## (widest x or z extent, height) of a model file at scale 1, ignoring meshes
## under bone attachments (not posed outside the tree).
func _kit_extent(role: String) -> Vector2:
	var scene = load(AssetTable.path("model", role))
	if not scene is PackedScene:
		return Vector2.ONE
	var inst: Node = scene.instantiate()
	var box := BuildingKit.aabb_of(inst)
	inst.free()
	var widest := maxf(box.size.x, box.size.z)
	var top := box.end.y
	return Vector2(widest, top)


func _showcase_label(parent: Node3D, text: String, pos: Vector3, zoom: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = zoom * 0.0005  # about 16 px tall at 800 px whatever the zoom
	l.font_size = 40
	l.outline_size = 8
	l.modulate = Palette.CYAN
	l.position = pos + Vector3(0, 0.05, 0) + Vector3(sin(deg_to_rad(Iso.YAW_DEG)), 0, cos(deg_to_rad(Iso.YAW_DEG))) * (zoom * 0.045)
	l.no_depth_test = true
	parent.add_child(l)


# --- the Aperture Warden (M3-9) -------------------------------------------------------

const BOSS_FALL_FRAMES := 40.0  # rendered frames for the fallen ring to sink into the well
var _tethers: Array = []  # three thin emissive boxes, pylon top to the aperture


## The Warden and its pylons. Reads the enemy dictionary; writes only nodes.
func _sync_boss(v: ActorView, e: Dictionary, delta: float) -> void:
	var body: Node3D = v.get_node("Body")
	v.position = Iso.to_world(e["pos"])
	v.get_node("Bar").visible = false
	var tele: Node3D = v.get_node("Telegraph")
	if e["role"] == "pylon":
		tele.visible = false
		var alive: bool = e["alive"]
		body.get_node("Top").visible = alive
		var band: StandardMaterial3D = v.get_meta("band_material")
		band.emission_energy_multiplier = (0.4 + 2.6 * float(e["hp"]) / float(e["max_hp"])) if alive else 0.0
		var sh := int(e.get("shield", 0)) if alive else 0
		body.get_node("Shield1").visible = sh >= 1
		body.get_node("Shield2").visible = sh >= 2
		v.get_node("Ring").visible = alive
		_flash(v, alive and e["flash"] > 0, false)
		return
	# The Warden.
	var aperture: Node3D = body.get_node("Aperture")
	var ring_mat: StandardMaterial3D = v.get_meta("aperture_material")
	if not e["alive"]:
		tele.visible = false
		v.get_node("Ring").visible = false
		var fall: float = minf(1.0, float(v.get_meta("fall", 0.0)) + (delta * 60.0 / BOSS_FALL_FRAMES if not _held else 0.0))
		if delta == 0.0 and not v.has_meta("fall"):
			fall = 1.0  # a load or a frozen shot: already down
		v.set_meta("fall", fall)
		aperture.position.y = lerpf(BossKit.RING_HEIGHT, -1.0, fall)
		ring_mat.emission_energy_multiplier = lerpf(2.4, 0.0, fall)
		aperture.get_node("Shimmer").visible = false
		return
	v.remove_meta("fall")
	aperture.position.y = BossKit.RING_HEIGHT
	ring_mat.emission_energy_multiplier = 2.4
	_flash(v, e["flash"] > 0, false)
	aperture.get_node("Shimmer").visible = int(e.get("deflect", 0)) > 0
	# The locking bars swing outward as hp falls.
	var open := 1.0 - float(e["hp"]) / float(e["max_hp"])
	var bars: Node3D = aperture.get_node("Bars")
	for i in bars.get_child_count():
		(bars.get_child(i) as Node3D).get_child(0).position.y = BossKit.RING_DIAMETER * 0.5 - 0.05 + 0.45 * open
	_sync_boss_telegraph(tele, e)
	# The nova's burst, once per attack, on its first active frame.
	if e["state"] == "attack" and String(e.get("attack", "")) == "nova":
		var key := int(e.get("cycle", 0))
		if int(v.get_meta("nova_cycle", -1)) != key and int(e["state_frame"]) >= 1:
			v.set_meta("nova_cycle", key)
			fx.play("nova_burst", Iso.to_world(e["pos"], 0.3), Vector3.UP)


## Line0 for a bolt, Line0..2 for a fan, Disc for a nova, during the windup;
## the disc stays at full strength through the nova's active frames.
func _sync_boss_telegraph(tele: Node3D, e: Dictionary) -> void:
	var attack := String(e.get("attack", ""))
	var winding: bool = e["state"] == "windup"
	var nova_live: bool = e["state"] == "attack" and attack == "nova"
	tele.visible = (winding and attack != "") or nova_live
	for n in ["Line0", "Line1", "Line2", "Disc"]:
		tele.get_node(n).visible = false
	if not tele.visible:
		return
	var progress := 1.0 if nova_live else float(e["state_frame"]) / maxf(1.0, float(CombatSystem.windup_frames_of(e)))
	var a := 0.12 + 0.55 * clampf(progress, 0.0, 1.0)
	if attack == "nova":
		var disc: MeshInstance3D = tele.get_node("Disc")
		disc.visible = true
		var dm: StandardMaterial3D = disc.material_override
		dm.albedo_color.a = a
		disc.position = Vector3(0.0, 0.04, 0.0)  # the view stands at the Warden's point, unrotated
		return
	var dir: Vector2 = e["attack_dir"]
	var spread := float(CombatData.BOSS["attacks"][attack].get("spread_deg", 0.0)) if CombatData.BOSS["attacks"].has(attack) else 0.0
	var count := 3 if attack == "fan" else 1
	for i in count:
		var line: MeshInstance3D = tele.get_node("Line%d" % i)
		var k := 0.0 if i == 0 else (-1.0 if i == 1 else 1.0)
		var d := dir.rotated(deg_to_rad(spread * k))
		line.visible = true
		var lm: StandardMaterial3D = line.material_override
		lm.albedo_color.a = a
		# Local to the view, which stands at the Warden's point and never turns.
		line.rotation = Vector3(0.0, atan2(d.x, d.y), 0.0)
		line.position = Iso.to_world(d * (BossKit.LINE_LENGTH * 0.5), 0.04)


## Three tethers from each standing pylon's top to the aperture, shown only
## while the fight runs: how the player reads "the pylons protect it".
func _sync_tethers() -> void:
	var w = combat.warden()
	var running: bool = combat.boss_active and w != null and _view_space == String(CombatData.BOSS["interior"])
	if _tethers.is_empty():
		if not running:
			return
		var mat := MaterialLibrary.emissive(Palette.PYLON_GLOW, 2.2)
		for i in 3:
			var t := PrimitiveKit.box(Vector3.ZERO, Vector3(0.05, 0.05, 1.0), mat, self)
			t.name = "Tether%d" % i
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_tethers.append(t)
	var i := 0
	for e in combat.enemies:
		if e["role"] != "pylon" or not CombatSystem.is_room_enemy(e):
			continue
		if i >= _tethers.size():
			break
		var t: MeshInstance3D = _tethers[i]
		i += 1
		t.visible = running and bool(e["alive"])
		if not t.visible:
			continue
		var a := Iso.to_world(e["pos"], BossKit.PYLON_HEIGHT)
		var b := Iso.to_world(w["pos"], BossKit.RING_HEIGHT)
		t.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
		t.scale = Vector3(1.0, 1.0, maxf(0.01, a.distance_to(b)))


func _on_boss_phase_changed(_phase: int, _standing: int) -> void:
	# The pylon that just broke: the one dead pylon not yet marked.
	for e in combat.enemies:
		if e["role"] == "pylon" and CombatSystem.is_room_enemy(e) and not e["alive"] and enemy_views.has(e["id"]):
			var v: Node3D = enemy_views[e["id"]]
			if not v.has_meta("broken"):
				v.set_meta("broken", true)
				fx.play("pylon_break", Iso.to_world(e["pos"], 1.4), Vector3.UP)


func _on_boss_ended(id: String, won: bool) -> void:
	if not won:
		for e in combat.enemies:
			if CombatSystem.is_room_enemy(e) and enemy_views.has(e["id"]):
				enemy_views[e["id"]].remove_meta("broken")
		return
	for e in combat.enemies:
		if e["id"] == id:
			for k in 3:
				var off := Vector2(1.2, 0).rotated(TAU * k / 3.0)
				fx.play("defeat_burst", Iso.to_world(e["pos"] + off, BossKit.RING_HEIGHT), Vector3.UP, Palette.WARDEN_RING)
			return


# --- the Hacker's links (M3-10) -----------------------------------------------------

var _shield_links := {}  # ally id (or "cast:<hacker id>") -> MeshInstance3D


## A straight cyan line from the nearest living Hacker to each shielded enemy
## in this space, and a pulsing one from a Hacker to the ally it is shielding
## during the cast (steady with reduced motion). Reads simulation state only.
func _sync_shield_links() -> void:
	var want := {}
	var hackers: Array = []
	for e in combat.enemies:
		if e["alive"] and String(e.get("space", "")) == _view_space and String(CombatData.ROLES[e["role"]]["kind"]) == "support":
			hackers.append(e)
	if hackers.is_empty() and _shield_links.is_empty():
		return
	for e in combat.enemies:
		if not e["alive"] or String(e.get("space", "")) != _view_space:
			continue
		if CombatSystem.shield_of(e) > 0.0:
			var near = null
			var best := INF
			for h in hackers:
				var d: float = h["pos"].distance_to(e["pos"])
				if d < best:
					best = d
					near = h
			if near != null:
				want[String(e["id"])] = [near["pos"], e["pos"], 1.0]
	for h in hackers:
		if h["state"] == "windup" and String(h.get("cast", "")) == "shield":
			for o in combat.enemies:
				if String(o["id"]) == String(h.get("cast_on", "")) and o["alive"]:
					var k := float(h["state_frame"]) / maxf(1.0, float(CombatSystem.windup_frames_of(h)))
					var pulse := 1.0 if reduced_motion else 0.55 + 0.45 * absf(sin(float(h["state_frame"]) * 0.35))
					want["cast:" + String(h["id"])] = [h["pos"], o["pos"], pulse * (0.4 + 0.6 * k)]
	for key in _shield_links.keys():
		if not want.has(key):
			_shield_links[key].queue_free()
			_shield_links.erase(key)
	for key in want:
		var link: MeshInstance3D = _shield_links.get(key)
		if link == null:
			link = PrimitiveKit.box(Vector3.ZERO, Vector3(0.05, 0.05, 1.0), MaterialLibrary.emissive(Palette.CYAN_DIM, 2.4), self)
			link.name = "ShieldLink"
			link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_shield_links[key] = link
		var a := Iso.to_world(want[key][0], 1.15)
		var b := Iso.to_world(want[key][1], 1.0)
		var length := a.distance_to(b)
		link.visible = length > 0.05
		if not link.visible:
			continue
		link.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
		var w := float(want[key][2])
		link.scale = Vector3(w, w, length)


func shield_link_count() -> int:
	return _shield_links.size()


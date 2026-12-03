extends Node3D
## Orchestrator: owns the fixed-tick loop, wires simulation to the 3D view and
## HUD, and handles save/load/restart. Simulation advances only here, in
## _physics_process; the view and HUD read state in _process.
##
## Command-line (after `--`):
##   --seed=TEXT          world seed (default HELIX-ALPHA-2049)
##   --load               continue from the save file
##   --fixture=NAME       jump to a test state: combat | evidence | lowhp | occlusion | demo
##                        | kits[:<category>] (kit showcase: building, prop, industrial, ...)
##   --screenshot=PATH    freeze the sim, render 90 frames, save a PNG, quit
##   --capture=DIR        scripted demo (tools/demo_pilot.gd): steps the sim
##                        2 ticks per rendered frame and saves PNG frames to DIR
##                        (--frames=N, --zoom=SIZE)

const DEFAULT_SEED := "HELIX-ALPHA-2049"
const DT := 1.0 / 60.0

var district: Dictionary = DistrictData.DOWNTOWN
var grid := WorldGrid.new()
var combat := CombatSystem.new()
var view: WorldView3D
var rig: CameraRig
var hud: Hud
var seed_text := DEFAULT_SEED
var paused := false
var downed := false
var _args := {}
var _shot_path := ""
var _shot_frames := 0
var _capture_dir := ""
var _capture_index := 0
var _capture_total := 240
var _pilot: DemoPilot


func _ready() -> void:
	InputSetup.register()
	_args = _parse_args()
	seed_text = String(_args.get("seed", DEFAULT_SEED))
	rig = CameraRig.new()
	add_child(rig)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	Story.evidence_collected.connect(_on_evidence)
	Story.case_file_complete.connect(_on_case_complete)
	City.city_event.connect(func(text): hud.toast(text))
	new_game(seed_text)
	if _args.has("load"):
		load_game()
	_apply_fixture(String(_args.get("fixture", "")))
	if _args.has("screenshot"):
		_shot_path = String(_args["screenshot"])
		_shot_frames = 90
	if _args.has("capture"):
		_capture_dir = String(_args["capture"])
		_capture_total = int(_args.get("frames", 240))
		DirAccess.make_dir_recursive_absolute(_capture_dir)
		_pilot = DemoPilot.new(combat, grid)
		rig.set_process(false)  # driven at a fixed step below
		rig.zoom = float(_args.get("zoom", rig.zoom))
		rig.camera.size = rig.zoom


func get_story() -> StoryDirector:
	return Story


func new_game(seed: String) -> void:
	seed_text = seed
	grid.build(district)
	Story.generate(seed, district)
	City.setup(seed)
	combat = CombatSystem.new()
	combat.setup(grid, Iso.cell_center(district["player_spawn"]))
	combat.spawn_roster(Story.rng, district["enemy_candidates"])
	combat.impact.connect(func(s): rig.shake(s))
	combat.player_hurt.connect(func(_a): hud.hurt())
	combat.player_died.connect(_on_player_died)
	combat.enemy_defeated.connect(_on_enemy_defeated)
	if view:
		view.queue_free()
	view = WorldView3D.new()
	add_child(view)
	view.build(district, combat, Story, rig)
	rig.target = view.player_view
	rig.snap_to_target()
	downed = false
	paused = false
	hud.show_center("")
	hud.toast("Downtown, 02:40. Dr. Elara Voss is dead. Three leads glow green in the rain.")


func save_game() -> void:
	var ok := SaveSystem.write({
		"seed": seed_text,
		"generation_version": StoryDirector.GENERATION_VERSION,
		"combat": combat.to_save(),
		"story": Story.to_save(),
		"city": City.to_save(),
	})
	hud.toast("Case file saved." if ok else "Save failed.")


func load_game() -> void:
	var data := SaveSystem.read()
	if data.is_empty():
		hud.toast("No save on file.")
		return
	# Seeded world first, then the save overlays it (ledger, snapshot, story).
	new_game(String(data.get("seed", DEFAULT_SEED)))
	combat.apply_save(data.get("combat", {}))
	Story.apply_save(data.get("story", {}))
	City.apply_save(data.get("city", {}))
	rig.snap_to_target()
	hud.toast("Case file loaded.")


func _physics_process(_delta: float) -> void:
	# Screenshot runs freeze the simulation: software rendering is slow and
	# physics catch-up would otherwise fast-forward the fight.
	if paused or downed or _shot_path != "" or _capture_dir != "":
		return
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	combat.step({
		"move": Iso.screen_to_tile_dir(stick, rig.yaw_deg),
		"attack": Input.is_action_just_pressed("attack"),
		"dash": Input.is_action_just_pressed("dash"),
		"swap": Input.is_action_just_pressed("swap_weapon"),
	})
	City.advance(DT)
	_check_evidence()


func _process(delta: float) -> void:
	if _capture_dir != "":
		_capture_step()
		return
	if view:
		view.sync(delta)
	if _shot_frames > 0:
		_shot_frames -= 1
		if _shot_frames == 0:
			var img := get_viewport().get_texture().get_image()
			img.save_png(_shot_path)
			print("screenshot saved: ", _shot_path)
			get_tree().quit()


## Fixed-step capture: identical output however slow the renderer is.
func _capture_step() -> void:
	if _capture_index > 0:
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/frame_%04d.png" % [_capture_dir, _capture_index])
	if _capture_index >= _capture_total:
		print("captured %d frames to %s" % [_capture_total, _capture_dir])
		get_tree().quit()
		return
	_capture_index += 1
	for i in 2:
		if not downed:
			combat.step(_pilot.next_input())
			_check_evidence()
	view.sync(1.0 / 30.0)
	rig._process(1.0 / 30.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not downed:
		paused = not paused
		hud.show_center("PAUSED\nBack / R  load last save" if paused else "")
	elif event.is_action_pressed("zoom_in"):
		rig.zoom_by(-1.5)
	elif event.is_action_pressed("zoom_out"):
		rig.zoom_by(1.5)
	else:
		for action in ["restart", "quick_save", "quick_load"]:
			if not event.is_action_pressed(action):
				continue
			var cmd := InputSetup.system_command(action, paused, downed)
			if cmd == "save":
				save_game()
				return
			if cmd == "load":
				if SaveSystem.has_save():
					load_game()
				elif action == "restart":
					new_game(seed_text)
				else:
					hud.toast("No save on file.")
				return


func _check_evidence() -> void:
	for e in Story.evidence:
		if e["collected"]:
			continue
		var c := Vector2i(int(e["cell"][0]), int(e["cell"][1]))
		if combat.player["pos"].distance_to(Iso.cell_center(c)) < 0.8:
			Story.collect(e["id"])


func _on_evidence(evidence_id: String) -> void:
	for e in Story.evidence:
		if e["id"] == evidence_id:
			var text := Narrative.describe_evidence(e["kind"], Story.suspect_name(e["points_to"]), e["id"])
			hud.toast("%s evidence: %s" % [String(e["kind"]).capitalize(), text])


func _on_case_complete() -> void:
	hud.show_center("Case file complete.\nThe Investigation Board opens in the next slice.")


func _on_enemy_defeated(_id: String, xp: int, credits: int) -> void:
	City.on_enemy_cleared(district["id"])
	hud.toast("+%d XP   +%d cr" % [xp, credits])


func _on_player_died() -> void:
	downed = true
	hud.show_center("Clay is down.\nR / Back to retry from the last save.")


func _apply_fixture(name: String) -> void:
	if name == "kits" or name.begins_with("kits:"):
		_apply_kit_showcase(name.trim_prefix("kits").trim_prefix(":"))
		return
	match name:
		"combat":
			combat.player["pos"] = Vector2(22.5, 14.5)
			for e in combat.enemies:
				if e["role"] != "drifter":
					e["pos"] = combat.player["pos"] + Vector2(2.5, 0).rotated(e["index"] * 0.8)
					if not grid.is_walkable_point(e["pos"]):
						e["pos"] = e["home"]
		"evidence":
			Story.collect("ev_0")
			Story.collect("ev_1")
		"lowhp":
			combat.player["hp"] = 15.0
		"demo":
			# Clay at the west avenue; a mixed pack spread down the street.
			combat.player["pos"] = Vector2(8.5, 14.5)
			var spots := [Vector2(13.5, 14.5), Vector2(15.5, 13.5), Vector2(16.5, 15.5),
				Vector2(19.5, 14.5), Vector2(21.5, 15.0), Vector2(23.5, 14.0)]
			var i := 0
			for e in combat.enemies:
				if e["role"] in ["sniper", "drifter"] or i >= spots.size():
					continue
				e["pos"] = spots[i]
				e["home"] = spots[i]
				i += 1
		"occlusion":
			combat.player["pos"] = Vector2(12.5, 14.4)  # just behind building J
	if name != "":
		view.sync(0.0)
		rig.snap_to_target()


## Hides the street, parks every enemy dead off to the side and frames the
## kit shelf. Presentation only: the simulation is untouched apart from that.
func _apply_kit_showcase(category: String) -> void:
	for e in combat.enemies:
		e["alive"] = false
		e["pos"] = e["home"]
	hud.visible = false
	var shelf := view.build_showcase(category)
	rig.zoom = view.showcase_zoom  # may exceed ZOOM_MAX: fixture framing only
	rig.camera.size = rig.zoom
	rig.target = shelf
	view.sync(0.0)
	rig.snap_to_target()


func _parse_args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--")
		var parts := s.split("=", true, 1)
		out[parts[0]] = parts[1] if parts.size() > 1 else true
	return out

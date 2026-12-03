extends Node3D
## Orchestrator: owns the fixed-tick loop, wires simulation to the 3D view and
## HUD, and handles save/load/restart. Simulation advances only here, in
## _physics_process; the view and HUD read state in _process.
##
## Command-line (after `--`):
##   --seed=TEXT          world seed (default HELIX-ALPHA-2049)
##   --load               continue from the save file
##   --fixture=NAME       jump to a test state: combat | evidence | lowhp | occlusion
##   --screenshot=PATH    freeze the sim, render 90 frames, save a PNG, quit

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
	if paused or downed or _shot_path != "":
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
	if view:
		view.sync(delta)
	if _shot_frames > 0:
		_shot_frames -= 1
		if _shot_frames == 0:
			var img := get_viewport().get_texture().get_image()
			img.save_png(_shot_path)
			print("screenshot saved: ", _shot_path)
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not downed:
		paused = not paused
		hud.show_center("PAUSED" if paused else "")
	elif event.is_action_pressed("zoom_in"):
		rig.zoom_by(-1.5)
	elif event.is_action_pressed("zoom_out"):
		rig.zoom_by(1.5)
	elif event.is_action_pressed("quick_save") and not downed:
		save_game()
	elif event.is_action_pressed("quick_load"):
		load_game()
	elif event.is_action_pressed("restart") and (downed or paused):
		if SaveSystem.has_save():
			load_game()
		else:
			new_game(seed_text)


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
		"occlusion":
			combat.player["pos"] = Vector2(12.5, 14.4)  # just behind building J
	if name != "":
		view.sync(0.0)
		rig.snap_to_target()


func _parse_args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--")
		var parts := s.split("=", true, 1)
		out[parts[0]] = parts[1] if parts.size() > 1 else true
	return out

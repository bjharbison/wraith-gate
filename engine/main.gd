extends Node3D
## Orchestrator: owns the fixed-tick loop, wires simulation to the 3D view and
## HUD, and handles save/load/restart. Simulation advances only here, in
## _physics_process; the view and HUD read state in _process.
##
## Command-line (after `--`):
##   --seed=TEXT          world seed (default HELIX-ALPHA-2049)
##   --load               continue from the save file
##   --gen=N              generation version for a new game: 2 (default since M1-8) is
##                        the Downtown region (five streamed zones), 1 the slice street.
##                        Slice fixtures and --capture default to 1 (LaunchArgs).
##   --beat=N|all         region only: open and close zone gates as at story beat N, story
##                        untouched (debug and screenshots). Since M2-8 a plain launch follows
##                        the story's beat instead; --beat, --fixture, --replay, --perf and
##                        --bot turn that off (LaunchArgs.story_gated)
##   --fixture=NAME       jump to a test state (M2-11: hints:board|pillar|interview): combat | evidence | lowhp | occlusion | demo
##                        (slice street) | at:<landmark> or at:X,Y (region: stand there,
##                        enemies where the seed put them)
##                        | kits[:<category>] (kit showcase: building, prop, industrial, ...)
##                        | cast (every character at its hit pose; cast:primitives for the stand-ins)
##                        | fx (slice street: a katana hit mid-swing, sparks and trail in flight)
##                        | sprint | sprint:spent (slice street: Clay mid-sprint, or run dry)
##                        | pickups (slice street: Clay hurt beside a small, a large and a far health cell)
##                        | in:<interior id>[:<landmark>] (region: Clay inside that interior at its
##                        spawn, or at one of its landmarks, M1-9)
##                        | clue:<clue id> (region, M2-5: the case played forward until that clue
##                        is available, Clay one tile south of its point, enemies parked)
##                        | examine:<clue id> (the same, with the examine view open)
##                        | talk:<person>[:<beat>] (region, M2-4: the conversation open;
##                        --fixture-step=choices|template|closed|met|ask|kept)
##                        | interview:<person>[:<beat>] (region, M2-7: as talk, interview clues
##                        left unfound, the evidence list open; --fixture-step=deflect|caught)
##                        | board[:<beat>[:<page>[:checked]]] (region, M2-6: the case played to
##                        <beat> (default 10), Clay at his desk, the Investigation Board open on
##                        <page> (default theory, suspect set); checked runs the theory check)
##                        | beatcard:<beat> (M2-8: the case played to <beat>, its card shown)
##                        | settings[:controls|:tutorial] (slice, M4-2: the Settings page from pause)
##                        | tutorial:<lesson id> (region, M4-2: beat 1, card dismissed, the strip set)
##                        | down[:both|:none] (region, M4-15: Clay down on the first street, the
##                        downed screen open with the rows given; no file under user:// is touched)
##                        | accuse[:links|:confirm] (M2-8: Canon Case at the Finale, Clay at the
##                        outflow door, the accusation screen open on step 0, 2 or the confirm)
##                        | epilogue:proven|unproven|wrong (M2-8: accused, the epilogue open)
##                        | finale:aperture|open (M4-14: accused, the Warden standing; the aperture page open, or read and closed)
##                        | casefile:proven|unproven|wrong (M4-11: the epilogue closed, the case file open;
##                        proven keeps every promise, wrong breaks them all, four gone, every zone lost)
##                        | notebook:file (M4-11: the case closed and both pages read, the Notebook on File)
##   --text-scale=S       text size for this run only (not saved), like --quality
##   --tutorial=off|fresh M4-2: no lessons this run, or every lesson from the start without saving
##   --zoom=SIZE          camera size for --screenshot and --capture
##   --screenshot=PATH    freeze the sim, render 90 frames, save a PNG, quit
##   --window=WxH         M4-18: the window's size in pixels for this run only (not saved;
##                        still a plain launch). For checking other window shapes.
##   --screenshot-title=PATH  a plain launch; photograph the title after 90 frames, quit (M4-4)
##   --perf=PATH          region (M1-10): freeze the sim, stand Clay at each PerfProbe.SPOTS
##                        landmark, read the renderer's draw counts, write JSON to PATH, quit
##   --capture=DIR        scripted demo (tools/demo_pilot.gd): steps the sim
##                        2 ticks per rendered frame and saves PNG frames to DIR
##                        (--frames=N, --zoom=SIZE)
##   --bot                bot player (tools/bot_player.gd). Headless: plays to the end,
##                        prints one BOT line and exits (0 done, 2 stall/blocked, 3 died,
##                        4 timeout, 5 diverged or unreadable replay). With a window: watch it.
##                        6 dead end: the case offers nothing more, M2-9)
##   --bot-case           with --bot (M2-9): play the case, gated, to "case closed": walk,
##                        take doors, talk, present, pin a theory, accuse; the BOT line
##                        adds beat, clues, accused and outcome
##   --bot-quests         with --bot --bot-case or --bot-sweep (M3-13): the bot keeps every
##                        promise on the slate; BOT lines end " kept=K broken=B", one
##                        "QUEST <seed> <id> broken at beat <n>" line per promise it could
##                        not keep, and the SWEEP line ends " kept_all=X of N"
##   --bot-sweep=N        headless (M2-9): the canon seed, then WG-SWEEP-1..N, each in case
##                        mode on Normal; one BOT line each, then "SWEEP done=<n> of <N+1>
##                        worst_ticks=<t>"; exit 0 only if every run is done
##   --replay=FILE        play a recorded run back, same two modes
##   --record=FILE        write the run's replay (headless --bot)
##   --bot-ticks=N        tick limit; --bot-clear also hunts every hostile enemy. With
##                        --screenshot (M2-9) the N ticks are played first, unrendered
##   --quality=deck|pc    quality preset for this run only (not saved); default is the
##                        stored setting, or auto-detect. --fixture=pause opens the menu.
##                        M3-8: --fixture=levelup (the offer), --fixture=sheet (the Character Sheet).
##                        M3-5: --fixture=notebook[:promises] (the Notebook at beat 9 of the Canon Case;
##                        promises from the fixture slate: one open, one kept, one broken),
##                        --fixture=quest_fetch (the fixture slate's fetch step current, Clay at
##                        Arcade Court); --quests=PATH reads another quest slate for one run.
##                        M3-10: --fixture=roles2 --fixture-step=shield|jam|vanish (the Hacker and the Stalker).
##                        M3-4: --fixture=people:<beat>[:afraid|:hopeful] (the Canon Case at that beat, every
##                        earlier clue found, every zone's mood forced; Clay at Mama Seo's cart;
##                        --fixture-at=<landmark> puts him at another landmark instead).
##                        M3-15: people:<beat>:fallen (every zone failed: the fallen look);
##                        --fixture-step=banner holds the zone banner with its mood line.
##                        M3-14: --fixture=promise:offer|last|step|notebook (live slate: Mama Seo's
##                        offer toast and mark at beat 7; at beat 9 q_street on its last beat and
##                        q_licence running short: the HUD line and warning, Greaves's step mark in
##                        the precinct, the Notebook's urgency words).
##                        M4-10: --fixture=map (beat 6, Normal, Clay at the precinct), map:story
##                        (the same on Story: rings where a required clue can be found), map:late
##                        (beat 11, Auberon's supplies promise on its talk step).
##                        M4-12: --fixture=vend:seo|shut|lantern (beat 9, Clay hurt with 115 credits on
##                        a seller's point: Mama Seo's cart, the cart with Seo gone, the Lantern's
##                        bar); vend:seo --fixture-step=bought buys one meal.
##   --difficulty=story|normal|hard  difficulty for this run only (not saved); default
##                        is the stored setting. Recorded in replay headers.
##   --health=N           Clay's health steps for this run only (0..4, +50% each)
##
## A plain launch (none of fixture, screenshot, capture, perf, bot, bot-sweep, replay,
## seed, load, gen, beat) opens the title screen over the default seed's world,
## held still (M3-6). --fixture=title[:new|:seed|:confirm|:settings|:credits[:N]]
## shows it on purpose.

const DEFAULT_SEED := "HELIX-ALPHA-2049"
const NEW_GAME_VERSION := LaunchArgs.NEW_GAME_VERSION
const DT := 1.0 / 60.0

var district: Dictionary = DistrictData.DOWNTOWN
var grid := WorldGrid.new()
var region: Region  # null on the slice street (generation 1)
var zone_id := ""  # the zone Clay stands in (the interior id while inside); "" on the slice street
var spaces: WorldSpaces  # region only (M1-9): street and interiors; null on the slice
var _space_seen := ""  # spaces.current as main last handled it
var combat := CombatSystem.new()
var view: WorldView3D
var rig: CameraRig
## --fixture=hidden_bruiser (M1-12): Clay south of an Arcade block, a Bruiser in the alley behind it.
const HIDDEN_FIXTURE_CLAY := Vector2(86.5, 72.5)
const HIDDEN_FIXTURE_BRUISER := Vector2(80.5, 66.5)
var hud: Hud
var pause_menu: PauseMenu
var case_world: CaseWorld  # region only (M2-5): where the case's clues are; null on the slice
var case_panel: CasePanel  # every story screen's panel (M2-5)
var dialogue_screen: DialogueScreen  # conversations (M2-4), the same panel look
var story_screen := ""  # "", "examine", "dialogue", "board", "accuse", "epilogue" (M2-8), "aperture" (M4-14), "map" (M4-10) or "casefile" (M4-11)
var _case_file_content := {}  # M4-11: what the closing page shows (file_choice reads it)
var board_panel: CasePanel  # the Investigation Board's own panel (M2-6)
var board_screen: BoardScreen
var accusation_screen: AccusationScreen  # M2-8
var beat_card: BeatCard  # M2-8: not a story screen; the game keeps running under it
var title_screen: TitleScreen  # M3-6
var level_menu: LevelUpMenu  # M3-8: the level-up choice; the world holds while it is open
var character_sheet: CharacterSheet  # M3-8: opened from the pause menu
var notebook: NotebookScreen  # M3-5: opened from the pause menu
var map_screen: MapScreen  # M4-10: M / RB, or the pause menu's Map row
var _map_from_menu := false  # opened from the pause row: closing returns to the menu
var _map_region: Region = null  # the region the base picture was made for
var choosing := false  # M3-8: the level-up offer is up
var _pick := 0  # M3-8: the slot chosen, passed as the "pick" input on the next tick
var sprint_toggle := SprintToggle.new()  # M4-2: Sprint Hold or Toggle, resolved where input is read
var settings_menu: SettingsMenu  # M4-2: the Settings page, from the pause menu and the title
var controls_screen: ControlsScreen  # M4-8: remapping, behind Settings > Controls
var tutorial := Tutorial.new()  # M4-2: the lessons; never written to the simulation
var credits_screen: CreditsScreen  # M4-16: in the title's place
var _settings_from := ""  # M4-2: "pause" or "title", who opened the Settings page
var _tutorial_fresh := false  # M4-2: --tutorial=fresh: nothing seen, nothing written
var _lesson_fixture := ""  # M4-2: --fixture=tutorial:<id> holds the strip
var at_title := false  # M3-6: the title is up; the simulation holds as when paused
var _cast := {}  # the cast file, read once (M3-6: case labels, the canon seed, the seed check)
## M2-8: the story's beat runs the region's gates (BeatGate) in plain play only.
var gated := false
var _named_after := ""  # M2-8: the suspect whose named answer is showing; the epilogue follows
var _epilogue_hold := 0            # M4-14: ticks left between the Warden's fall and the epilogue
var _final_card_owed := false      # M4-14: beat 15's card was held back at the accusation; shown after the epilogue
var _forced_warden_down := false   # M4-14: --fixture=epilogue:* shows the page as if the Warden were down
var _swallow_interact := false  # the press that closed a panel does not also reach the world
var seed_text := DEFAULT_SEED
var paused := false
var downed := false
var _args := {}
var _shot_path := ""
var _shot_frames := 0
var _capture_dir := ""
var _perf_path := ""  # --perf (M1-10)
var _perf_i := -1
var _perf_frame := 0
var _perf_rows: Array = []
var _perf_peak := {}
var _capture_index := 0
var _capture_total := 240
var _pilot: DemoPilot
var _bot: BotRunner
var playtime_ticks := 0
var _last_save := {}  # the payload last loaded or saved; pack() keeps what it does not own
var _cast_side: Array = []  # M3-4: cast.json "side", handed to CaseWorld.people_rows
var _rows_cache: Array = []  # M3-4: people_rows of this frame (the view, the prompt and Interact share it)
var _rows_key: Array = []
var _forced_mood := ""  # M3-4: --fixture=people:<beat>:<mood>
var _forced_failed := false  # M3-15: --fixture=people:<beat>:fallen (every zone failed)
var _more_cache := {}  # M3-15: the people_more() _people_rows_now last computed (one city question a frame)
## M3-14: promises on screen. Presentation only: never saved or recorded.
var _promise_seen := {"offered": [], "beat": 0}
var _promise_queue: Array = []    # lines waiting for the toast to be free: promises, and the checkpoint line
var downed_screen: DownedScreen       # M4-15: on the menu layer, not a story screen
var audio: AudioDirector              # M4-3: every sound; listens, never writes
var _checkpoint := Checkpoint.new()   # M4-15: when the checkpoint file is written
var _down_wait := 0                   # M4-15: ticks until the downed screen opens
var _people_wanted := {}


func _ready() -> void:
	InputSetup.register()
	_apply_bindings()  # M4-8: the stored bindings over the code defaults
	_args = _parse_args()
	if _args.has("window"):  # M4-18: this run's window size, never saved
		var win := LaunchArgs.window_size(_args)
		if win != Vector2i.ZERO:
			get_window().size = win
		else:
			push_warning("Wraith Gate: --window wants WxH, for example --window=1280x720.")
	seed_text = String(_args.get("seed", DEFAULT_SEED))
	_cast = StoryDirector.load_cast()
	_cast_side = _cast.get("side", [])
	rig = CameraRig.new()
	add_child(rig)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	hud.set_text_scale(text_scale())  # M4-2: the HUD follows the text size
	hud.reduced_motion = bool(Settings.get_value("reduced_motion"))
	_tutorial_fresh = String(_args.get("tutorial", "")) == "fresh"
	tutorial.setup([] if _tutorial_fresh else Array(Settings.get_value("tutorial_seen")), bool(Settings.get_value("tutorial")) or _tutorial_fresh)
	_setup_pause_menu()
	_setup_audio()
	Story.evidence_collected.connect(_on_evidence)
	Story.case_file_complete.connect(_on_case_complete)
	Story.beat_changed.connect(_on_beat_changed)
	Story.accusation_made.connect(_on_accusation_made)
	City.city_event.connect(func(text): hud.toast(text))
	new_game(seed_text, LaunchArgs.version_for(_args))
	if _args.has("load"):
		load_game()
	_apply_fixture(String(_args.get("fixture", "")))
	if String(_args.get("fixture", "")) != "fx":
		audio.snap()  # M4-3: a fixture's state is not news; fx keeps its hits audible
	if _args.has("screenshot"):
		_shot_path = String(_args["screenshot"])
		_shot_frames = 90
		if _args.has("zoom"):
			rig.zoom = float(_args["zoom"])  # may exceed ZOOM_MAX: overview shots only
			rig.camera.size = rig.zoom
	if _args.has("perf") and region != null:
		_perf_path = String(_args["perf"])
	if _args.has("capture"):
		_capture_dir = String(_args["capture"])
		_capture_total = int(_args.get("frames", 240))
		DirAccess.make_dir_recursive_absolute(_capture_dir)
		_pilot = DemoPilot.new(combat, grid)
		rig.set_process(false)  # driven at a fixed step below
		rig.zoom = float(_args.get("zoom", rig.zoom))
		rig.camera.size = rig.zoom
	if (_args.has("bot-sweep") or _args.has("bot")) and LaunchArgs.bot_quests_error(_args) != "":
		print("BOT " + LaunchArgs.bot_quests_error(_args))  # M3-13
		if DisplayServer.get_name() == "headless":
			get_tree().quit(5)
			return
		_args.erase("bot-quests")  # with a window the run goes on without it
	if _args.has("bot-sweep") and DisplayServer.get_name() == "headless":
		_bot_sweep(int(_args["bot-sweep"]))
	elif _args.has("bot") or _args.has("replay"):
		_start_bot()
	if LaunchArgs.wants_title(_args):
		_show_title()
	if _args.has("screenshot-title"):
		if LaunchArgs.title_shot_error(_args) != "":
			print("SHOT " + LaunchArgs.title_shot_error(_args))
			get_tree().quit(5)
			return
		_shot_path = LaunchArgs.title_shot(_args)
		_shot_frames = LaunchArgs.TITLE_SHOT_FRAMES


func get_story() -> StoryDirector:
	return Story


func new_game(seed: String, version: int = StoryDirector.GENERATION_VERSION_STABLE) -> void:
	if audio != null:
		audio.snap()  # M4-3: the new case's first beat and a load's story are not news
	seed_text = seed
	playtime_ticks = 0
	_last_save = {}
	sprint_toggle.reset()  # M4-2
	if not StoryDirector.is_known_version(version):
		version = StoryDirector.GENERATION_VERSION_STABLE
	# The generation version picks the map: 1 the slice street, 2 Downtown.
	var world := Region.world_for(version)
	district = world["district"]
	grid = world["grid"]
	region = world["region"]
	if region != null and _args.has("beat"):
		region.apply_beat(LaunchArgs.beat_arg(_args))
	zone_id = region.zone_at(district["player_spawn"]) if region != null else ""
	spaces = null
	_space_seen = ""
	case_world = null
	_close_story_screen()
	if region != null:
		spaces = WorldSpaces.new()
		spaces.setup(region, DowntownRegion.interiors())
		case_world = CaseWorld.new()
		case_world.setup(region, spaces.interiors)
		case_world.rows_source = _people_rows_now  # M3-4: routines, moods and stand cells
	Story.bind_world(case_world)  # before generate: the case's clues become points (M2-5)
	Story.quests_path = quests_path()  # M3-5: --quests=PATH for one run
	Story.generate(seed, district, version)
	if region != null:
		var zone_names := {}
		for id in region.zone_ids():
			zone_names[id] = region.zone_name(id)
		City.setup(seed, region.zone_ids(), zone_names, 2)  # M3-4: model 2 in the region
	else:
		City.setup(seed)
	# M2-8: gates follow the beat in plain play; --beat (applied above) wins
	# because it turns gating off. The beat-1 effect runs here (it is empty).
	gated = region != null and version == 2 and bool(Story.case.get("ok", false)) and LaunchArgs.story_gated(_args)
	_sync_gates()
	BeatGate.run_pending(Story, City)
	combat = CombatSystem.new()
	combat.set_tuning(active_difficulty(), active_health_steps())  # before setup: Clay starts at the tuned max
	combat.setup(grid, Iso.cell_center(district["player_spawn"]), seed)
	Region.spawn_world(world, combat, Story.rng)
	_rows_key = []
	_forced_mood = ""
	_forced_failed = false
	_epilogue_hold = 0
	_final_card_owed = false
	_forced_warden_down = false
	_more_cache = {}
	_feed_city()
	combat.impact.connect(func(s): rig.shake(s))
	combat.player_hurt.connect(func(_a): hud.hurt())
	combat.player_died.connect(_on_player_died)
	combat.enemy_defeated.connect(_on_enemy_defeated)
	combat.pickup_collected.connect(_on_pickup_collected)
	# M3-9: the Warden's fight; M4-14: the lines are in story/text/finale.json.
	combat.boss_started.connect(func(_id): hud.toast(CaseText.finale_line("lock_toast")))
	combat.boss_ended.connect(_on_boss_ended)
	if audio != null:
		audio.bind(combat)  # M4-3
	if _args.has("boss-shields") and String(_args["boss-shields"]).is_valid_int():
		combat.set_boss_shields(int(_args["boss-shields"]))  # until the story says otherwise (wrong accusation)
	if view:
		view.queue_free()
	view = WorldView3D.new()
	add_child(view)
	view.build(district, combat, Story, rig, region, spaces)
	rig.target = view.player_view
	rig.combat = combat
	rig.watch_enemies = true
	rig.snap_to_target()
	_apply_quality()
	MaterialLibrary.set_motion(not bool(Settings.get_value("reduced_motion")))
	view.set_reduced_motion(bool(Settings.get_value("reduced_motion")))
	hud.reduced_motion = bool(Settings.get_value("reduced_motion"))
	downed = false
	_close_downed()  # M4-15
	if level_menu != null:
		level_menu.close()
	choosing = false
	_pick = 0
	_set_paused(false)
	hud.show_center("")
	_apply_accusation_state()
	if beat_card != null:
		beat_card.dismiss()
	if region != null:
		# M4-2: on a gated start the beat 1 card alone speaks; the toast only when not gated.
		if gated:
			_show_beat_card(Story.state.beat)
		else:
			hud.toast("Precinct Row, 02:40. The phone, then the rain.")
	else:
		hud.toast("Downtown, 02:40. Dr. Elara Voss is dead. Three leads glow green in the rain.")
	_promises_seed()
	_checkpoint.reset(true)  # M4-15: the start checkpoint, at the first calm tick (a bot or fixture never writes it)


## slot "save" (the player's own file) or "auto" (the checkpoint, M4-15). A
## quiet save shows nothing, success or failure.
func save_game(slot: String = "save", quiet: bool = false) -> bool:
	var payload: Dictionary
	if region != null:
		payload = SaveStore.pack_region(seed_text, Story.generation_version, NewGame.mode_for(seed_text, _cast), playtime_ticks,
			zone_id, _player_save(), combat.zones_to_save(),
			Story.to_save(), City.to_save(), _last_save)
	else:
		payload = SaveStore.pack(seed_text, Story.generation_version, NewGame.mode_for(seed_text, _cast), playtime_ticks,
			SaveStore.DEFAULT_ZONE, combat.to_save(), Story.to_save(), City.to_save(), _last_save)
	var ok := SaveSystem.write(payload, slot)
	if ok:
		_last_save = payload  # the running game's payload, whichever file it went to (M4-15)
	if not quiet:
		hud.toast("Case file saved." if ok else "Save failed.")
	return ok


## M4-15: {"slot", "data"}. slot "save" or "auto": that file. "": the newest
## file; when it reads as {} and the other slot has a file, the other one.
## {"slot": "", "data": {}} when there is nothing to read.
func _read_slot(slot: String) -> Dictionary:
	if slot != "":
		return {"slot": slot, "data": SaveSystem.read(slot)}
	var first := SaveSystem.newest_slot()
	if first == "":
		return {"slot": "", "data": {}}
	var data := SaveSystem.read(first)
	if data.is_empty():
		var other := "save" if first == "auto" else "auto"
		if SaveSystem.has_save(other):
			var alt := SaveSystem.read(other)
			if not alt.is_empty():
				return {"slot": other, "data": alt}
			SaveSystem.read(first)  # so last_error() names the newest file's trouble
	return {"slot": first, "data": data}


## slot "": the newest of the manual save and the checkpoint (M4-15). Returns
## whether a game was loaded.
func load_game(slot: String = "") -> bool:
	var got := _read_slot(slot)
	var data: Dictionary = got["data"]
	if data.is_empty():
		var newer := SaveSystem.last_error() == "newer_save"
		hud.toast("Save is from a newer build." if newer else "No save on file.")
		return false
	var gen := int(data.get("generation_version", StoryDirector.GENERATION_VERSION_STABLE))
	if not StoryDirector.is_known_version(gen):
		# Regenerating another world under this ledger would clear the wrong enemies.
		hud.toast("Save is from a newer build.")
		return false
	# Seeded world first, then the save overlays it (ledger, snapshot, story).
	_close_story_screen()
	new_game(String(data.get("seed", DEFAULT_SEED)), gen)
	if region != null:
		# Same helper as the bot's death retry, so the two cannot drift.
		BotRunner.apply_checkpoint(combat, {"player": data.get("player", {}), "zones": SaveStore.region_zones(data)})
		BotRunner.apply_spaces(spaces, combat, data.get("player", {}))
		_space_changed(false)
	else:
		combat.apply_save(SaveStore.combat_view(data, SaveStore.DEFAULT_ZONE))
	Story.apply_save(data.get("story", {}))
	# M2-8: a save from before gating stays open for good; beat effects are not
	# re-run (flags.beats_applied came with the save). M4-22: this comes before
	# the city adopts the gates, because a file from before 2026-12-21 carries
	# no flags and after_load rebuilds its gate facts from the beats reached.
	BeatGate.after_load(Story, data.get("story", {}))
	_promises_seed()  # M3-14: nothing in the loaded state is news
	City.apply_save(data.get("city", {}))
	if region != null:
		CityData.adopt_gates(City, Story.flags.get("gates", []))  # a save whose city has no gates of its own
	_feed_city()
	# Then the gates, the accusation's consequences, and Clay out of any zone
	# that is shut.
	_sync_gates()
	_apply_accusation_state()
	if beat_card != null:
		beat_card.dismiss()
	if region != null and spaces != null and spaces.current == "":
		combat.player["pos"] = BeatGate.eject(region, combat.player["pos"])
	playtime_ticks = int(data.get("playtime_ticks", 0))
	_last_save = data
	_checkpoint.reset(false)  # M4-15: a load writes no checkpoint by itself
	_enter_zone(false)
	view.snap_streaming()
	view.sync(0.0)
	rig.snap_to_target()
	hud.toast("Case file loaded.")
	return true


func _physics_process(_delta: float) -> void:
	# Screenshot runs freeze the simulation: software rendering is slow and
	# physics catch-up would otherwise fast-forward the fight.
	# M4-2: every early return before the input line ends a toggled sprint.
	# M4-15: the downed screen opens DOWN_HOLD_TICKS after Clay falls.
	if downed and _down_wait > 0 and not at_title and _shot_path == "" and _capture_dir == "" and _perf_path == "":
		_down_wait -= 1
		if _down_wait == 0:
			_open_downed()
	if paused or downed or at_title or _shot_path != "" or _capture_dir != "" or _perf_path != "":
		sprint_toggle.reset()
		return
	if _bot:
		sprint_toggle.reset()
		_bot_step()
		return
	if story_screen != "":
		sprint_toggle.reset()
		return  # a story screen holds the world still (M2-5)
	# M3-8: a pending level-up choice stops the action until one is taken. This
	# also covers a load with a choice pending. The pick reaches combat only as input.
	if _pick == 0 and combat.pending_choices() > 0:
		sprint_toggle.reset()
		_open_level_up()
		return
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	playtime_ticks += 1
	var move_dir := Iso.screen_to_tile_dir(stick, rig.yaw_deg)
	var dash_now := Input.is_action_just_pressed("dash")
	var input := {
		"move": move_dir,
		"attack": Input.is_action_just_pressed("attack"),
		"dash": dash_now,
		"swap": Input.is_action_just_pressed("swap_weapon"),
		# Held, not just-pressed (M1-14); M4-2: Hold or Toggle is resolved here, so
		# the simulation still gets one bool and replays and hashes are untouched.
		"sprint": sprint_toggle.resolve(String(Settings.get_value("sprint_mode")), Input.is_action_pressed("sprint"),
			Input.is_action_just_pressed("sprint"), move_dir.length_squared() > 0.01, dash_now, combat.player),
		"interact": Input.is_action_just_pressed("interact"),  # doors (M1-9), clues (M2-5)
		"hack": Input.is_action_just_pressed("hack"),  # the Cyberdeck (M3-7)
		"pick": _pick,  # M3-8: 0, or the slot just chosen
	}
	_pick = 0
	# M4-2: what the player did this tick, for the lessons (never the simulation).
	if move_dir.length_squared() > 0.01:
		_note("move")
	if bool(input["attack"]) and String(combat.player["weapon"]) == "pulse":
		_note("pulse")
	if dash_now:
		_note("dash")
	if bool(input["swap"]):
		_note("swap")
	if bool(input["hack"]):
		_note("hack")
	if bool(input["interact"]):
		_note("interact")
	if _swallow_interact:
		input["interact"] = false
		_swallow_interact = false
	# A clue point beats a person and a person beats a door: the press that
	# opens one cannot also take the next (M2-5, M2-4). Talk clues are found by
	# talking, so the examine branch leaves them out.
	var here := spaces.current if spaces != null else ""
	if bool(input["interact"]) and CaseWorld.accuse_open(case_world, Story, combat, here, combat.player["pos"]):
		input["interact"] = false
		_open_accusation()
		return
	# M4-14: the ending in order (the aperture page, the hold after the Warden, the epilogue).
	if story_screen == "" and _bot == null:
		match CaseFlow.finale_due(_finale_stage(), Story.flags, _epilogue_hold):
			"aperture":
				_open_aperture_page()
				return
			"epilogue":
				_open_epilogue()
				return
			"hold":
				_epilogue_hold -= 1  # the fight's last frames play out; no return
			_:
				# M4-11: the case file once after the epilogue (also for a save
				# written past its epilogue by a build without this page).
				if CaseFile.closing_screen(Story.flags, Story.is_case_closed()) == "casefile":
					_open_case_file()
					return
	var pt := CaseWorld.interact_point(case_world, Story, combat, here, input, CaseWorld.EXAMINE_SOURCES)
	if not pt.is_empty():
		input["interact"] = false
		_open_point(pt)
		if story_screen != "":
			return
	# M3-5: a fetch point before people (spec said after; corrected: a fetch
	# place where someone stands could never be taken), before doors.
	var fetch := _fetch_point_here()
	if bool(input["interact"]) and not fetch.is_empty():
		input["interact"] = false
		story_command("quest_take", String(fetch["quest"]))
	# M4-12: a seller's point after the fetch point and before people, unless
	# the person in reach has something for Clay (CaseWorld.interact_choice).
	var vend := _vend_here()
	if bool(input["interact"]) and not vend.is_empty() and CaseWorld.interact_choice(
			case_world.person_in_reach(Story.case, Story.state, here, combat.player["pos"]), _people_wanted, vend) == "vend":
		input["interact"] = false
		_buy_here(String(vend["id"]))
	var row := CaseWorld.talk_row(case_world, Story, combat, here, input)
	if not row.is_empty():
		input["interact"] = false
		_open_dialogue(String(row["person"]))
		if story_screen != "":
			return
	combat.step(input)
	if combat.is_sprinting():
		_note("sprint")
	if spaces != null:
		spaces.step(combat, input)  # the only door logic; the bot runner calls the same
		_space_changed(true)
	City.advance(DT)
	_check_evidence()
	_quests_tick()
	_enter_zone(true)
	_checkpoint_tick()


## Region only (M1-9): after Clay went through a door (or a load or fixture put
## him somewhere else), the grid main hands out follows the space, zone_id is
## the interior id while inside, and the camera snaps.
func _space_changed(announce: bool) -> void:
	if spaces == null or spaces.current == _space_seen:
		return
	_space_seen = spaces.current
	if announce:
		_checkpoint_note("door", spaces.current == String(CombatData.BOSS["interior"]))  # M4-15: the sublevel door is held
	grid = spaces.grid()
	if spaces.current != "":
		zone_id = spaces.current
		if announce:
			hud.banner(spaces.interior(spaces.current).display_name().capitalize())  # M3-15: a room shows its name alone
	else:
		zone_id = region.zone_of(combat.player["pos"])
		if announce:
			hud.banner(region.zone_name(zone_id), CaseText.city_line(zone_id, zone_look(zone_id)))
	view.sync(0.0)
	rig.snap_to_target()


## The player part of a save: combat's, plus where Clay is (M1-9).
func _player_save() -> Dictionary:
	var out: Dictionary = combat.to_save()["player"]
	if spaces != null:
		out.merge(spaces.to_save(), true)
	return out


## Region only: notices Clay crossing into another zone and names it.
func _enter_zone(announce: bool) -> void:
	if region == null or (spaces != null and spaces.current != ""):
		return
	var id := region.zone_of(combat.player["pos"])
	if id == "" or id == zone_id:
		return
	zone_id = id
	if announce:
		_checkpoint_note("zone")  # M4-15
		hud.banner(region.zone_name(id), CaseText.city_line(id, zone_look(id)))  # M3-15: the zone banner


## --bot / --replay. Headless: a private world, one line, exit code. With a
## window: a runner drives the live world so a person can watch.
func _start_bot() -> void:
	var opts := {"clear_all": _args.has("bot-clear"), "generation_version": Story.generation_version,
		"difficulty": active_difficulty(), "health_steps": active_health_steps(), "boss_shields": combat.boss_shields}
	if _args.has("bot-ticks"):
		opts["max_ticks"] = int(_args["bot-ticks"])
	if _args.has("bot-case") and not _args.has("replay"):
		opts["case"] = true  # M2-9: generation 2, gated, the bot names a suspect
	if LaunchArgs.bot_quests(_args):
		opts["quests"] = true  # M3-13: keep every promise
	var replay := {}
	if _args.has("replay"):
		replay = ReplayCodec.load(String(_args["replay"]))
		if replay.is_empty():
			print("BOT replay unreadable: ", _args["replay"])
			if DisplayServer.get_name() == "headless":
				get_tree().quit(5)
			return
		var refused := BotRunner.refusal(replay)
		if refused != "":
			print("BOT replay refused: ", _args["replay"], ": ", refused)
			if DisplayServer.get_name() == "headless":
				get_tree().quit(5)
			return
		opts["replay"] = replay
		# A replay's tuning is part of its inputs: the header wins over settings and flags.
		opts["difficulty"] = String(replay.get("difficulty", CombatData.DIFFICULTY_DEFAULT))
		opts["health_steps"] = int(replay.get("health_steps", 0))
		opts["boss_shields"] = int(replay.get("boss_shields", 0))
		new_game(String(replay.get("seed", seed_text)), int(replay.get("generation_version", StoryDirector.GENERATION_VERSION_STABLE)))
		combat.set_tuning(opts["difficulty"], opts["health_steps"])
		combat.set_boss_shields(opts["boss_shields"])
	if DisplayServer.get_name() == "headless":
		var res := BotRunner.run_headless(seed_text, opts)
		print(_bot_line(res))
		for line in BotRunner.quest_lines(res):
			print(line)
		if _args.has("record"):
			ReplayCodec.save(String(_args["record"]), res["replay"])
		get_tree().quit(bot_exit_code(String(res["result"])))
		return
	var source
	if replay.is_empty():
		source = BotPlayer.new(combat, grid, Story, opts)
	else:
		source = BotRunner.ReplaySource.new(ReplayCodec.decode(replay["inputs"]))
	_bot = BotRunner.new()
	_bot.attach(seed_text, district, grid, combat, Story, source, opts, spaces)
	hud.toast("Bot at the wheel." if replay.is_empty() else "Replaying a recorded run.")
	if _shot_path != "" and opts.has("max_ticks"):
		# --bot --bot-ticks=N --screenshot (M2-9): play the N ticks now, unrendered,
		# then the frozen frame shows where the bot got. Without --bot-ticks the
		# screenshot keeps the first frame, as before.
		while _bot != null:
			_bot_step()
		hud.show_center("")


## The BOT line's exit code and the line itself live in BotRunner (M2-9), so
## the headless tests can check them without this scene's autoloads.
static func bot_exit_code(result: String) -> int:
	return BotRunner.exit_code(result)


static func _bot_line(r: Dictionary) -> String:
	return BotRunner.bot_line(r)


## One tick of a windowed bot or replay run.
func _bot_step() -> void:
	playtime_ticks += 1
	var r := _bot.tick()
	City.advance(DT)
	_space_changed(true)
	if r != "":
		var res := _bot.result()
		print(_bot_line(res))
		for line in BotRunner.quest_lines(res):
			print(line)
		hud.show_center("Bot: %s\n%d ticks, %d deaths, evidence %d/%d" % [r, res["ticks"],
			res["deaths"], res["collected"], res["evidence_total"]])
		_bot = null
		paused = true


## --bot-sweep=N (M2-9, headless only): the canon seed and WG-SWEEP-1..N, each a
## case run on Normal, no recording. Exits 0 only when every run is done.
func _bot_sweep(n: int) -> void:
	var seeds: Array = [DEFAULT_SEED]
	for i in range(1, maxi(0, n) + 1):
		seeds.append("WG-SWEEP-%d" % i)
	var quests := LaunchArgs.bot_quests(_args)  # M3-13
	var done := 0
	var results: Array = []
	for s in seeds:
		var res := BotRunner.run_headless(String(s), {"case": true, "record": false, "quests": quests,
			"difficulty": CombatData.DIFFICULTY_DEFAULT, "health_steps": 0})
		print(_bot_line(res))
		for line in BotRunner.quest_lines(res):
			print(line)
		if String(res["result"]) == "done":
			done += 1
		res.erase("replay")
		results.append(res)
	print(BotRunner.sweep_line(results, quests))
	get_tree().quit(0 if done == seeds.size() else 1)  # a broken promise never changes it


func _process(delta: float) -> void:
	if _capture_dir != "":
		_capture_step()
		return
	if view:
		_push_city_look()
		view.set_vend_marks(_vend_marks())  # M4-12
		view.sync(delta)
		_sync_audio(delta)
	# Door and clue prompt (M1-9, M2-5): a read-only query, set per rendered
	# frame so frozen screenshot runs show it too.
	hud.set_prompt(_prompt(), _prompt_note())
	if combat != null:
		hud.set_boss(combat.boss_view())  # M3-9: {} hides the bar
		_tutorial_tick(delta)  # M4-2: the lesson strip and the hint line's context
	if _perf_path != "":
		_perf_step()
		return
	if _shot_frames > 0:
		_shot_frames -= 1
		if _shot_frames == 0:
			var img := get_viewport().get_texture().get_image()
			if _shot_path.get_extension().to_lower() in ["jpg", "jpeg"]:
				img.save_jpg(_shot_path, 0.85)  # M4-9: a .jpg path saves a JPEG (was always PNG)
			else:
				img.save_png(_shot_path)
			print("screenshot saved: ", _shot_path)
			print("screen: ", get_viewport().get_visible_rect().size)  # M4-18: the logical screen
			print("audio: ", audio.report())
			get_tree().quit()


## --perf (M1-10): one PerfProbe.SPOTS landmark at a time; let the view settle,
## keep the highest renderer counts over a few frames, then move on. Writes
## every row as JSON and prints one PERF line each. View reads only.
func _perf_step() -> void:
	_perf_frame += 1
	if _perf_i >= 0 and _perf_frame > PerfProbe.SETTLE_FRAMES:
		var info := PerfProbe.frame_info()
		for k in info.keys():
			_perf_peak[k] = maxi(int(_perf_peak.get(k, 0)), int(info[k]))
	if _perf_i >= 0 and _perf_frame < PerfProbe.SETTLE_FRAMES + PerfProbe.SAMPLE_FRAMES:
		return
	if _perf_i >= 0:
		var row := {"spot": PerfProbe.SPOTS[_perf_i], "zone": region.zone_of(combat.player["pos"]),
			"quality": active_quality(), "loaded": view.region_view.loaded_ids().size()}
		row.merge(_perf_peak)
		row.merge(PerfProbe.count(view))
		_perf_rows.append(row)
		print("PERF ", JSON.stringify(row))
	_perf_i += 1
	_perf_frame = 0
	_perf_peak = {}
	if _perf_i >= PerfProbe.SPOTS.size():
		var f := FileAccess.open(_perf_path, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(_perf_rows, "\t"))
		print("perf saved: ", _perf_path)
		get_tree().quit()
		return
	var mark := region.landmark(String(PerfProbe.SPOTS[_perf_i]))
	combat.player["pos"] = Iso.cell_center(mark["cell"])
	_enter_zone(false)
	view.snap_streaming()
	view.sync(0.0)
	rig.snap_to_target()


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


var _stick_zoom := ""  # the zoom action the right stick is holding (M3-7)


func _unhandled_input(event: InputEvent) -> void:
	if at_title:
		return  # the title screen owns input (pause refused)
	if story_screen != "":
		return  # the panel owns input while a story screen is open (pause refused)
	if event.is_action_pressed("pause") and not downed:
		_set_paused(not paused)
	elif event.is_action_pressed("board"):
		_try_open_board()
	elif event.is_action_pressed("map"):
		_try_open_map()
	elif event is InputEventJoypadMotion and (event.is_action("zoom_in") or event.is_action("zoom_out")):
		# Zoom on a stick or trigger (M3-7; M4-8: wherever it is bound): one push
		# past the deadzone is one step.
		var a := "zoom_in" if event.is_action_pressed("zoom_in") else ("zoom_out" if event.is_action_pressed("zoom_out") else "")
		if a == "":
			_stick_zoom = ""
		elif _stick_zoom != a:
			_stick_zoom = a
			rig.zoom_by(-1.5 if a == "zoom_in" else 1.5)
			_note("zoom")
	elif event.is_action_pressed("zoom_in"):
		rig.zoom_by(-1.5)
		_note("zoom")
	elif event.is_action_pressed("zoom_out"):
		rig.zoom_by(1.5)
		_note("zoom")
	else:
		for action in ["restart", "quick_save", "quick_load"]:
			if not event.is_action_pressed(action):
				continue
			var cmd := InputSetup.system_command(action, paused, downed)
			if cmd == "save":
				save_game()
				return
			if cmd == "load":
				# M4-15: while down the old button is the downed screen's first row.
				if downed:
					_on_downed_chosen(DownedScreen.default_id(downed_screen.shown_ids() if downed_screen.is_open() else _downed_ids()))
				elif SaveSystem.newest_slot() != "":
					load_game()
				elif action == "restart":
					new_game(seed_text, Story.generation_version)
				else:
					hud.toast("No save on file.")
				return


# --- title screen (M3-6) ----------------------------------------------------------

## The canon seed from the cast file (DEFAULT_SEED if the file has none).
func _canon_seed() -> String:
	var c := NewGame.canon_seed(_cast)
	return c if c != "" else DEFAULT_SEED


## The title over the world already built, held still. save_info and offer
## default to the newest save on file (M4-15) and a seed from the clock; fixtures pass both.
func _show_title(save_info = null, offer: String = "") -> void:
	at_title = true
	hud.visible = false
	if save_info == null:
		save_info = {}
		var data: Dictionary = _read_slot("")["data"]  # the newest file (M4-15); {} when empty or from a newer build
		if not data.is_empty():
			save_info = {"label": NewGame.case_label(String(data.get("seed", DEFAULT_SEED)), _cast)}
	if offer == "":
		# The clock only picks which seed to offer; the case is the seed's.
		offer = NewGame.seed_from(int(Time.get_unix_time_from_system()) + Time.get_ticks_usec())
	var counts: Dictionary = district.get("site_counts", {})
	title_screen.open(save_info, offer, Callable(NewGame, "playable").bind(_cast, counts), text_scale())


func _hide_title() -> void:
	at_title = false
	if title_screen != null:
		title_screen.hide_panel()
	if credits_screen != null:
		credits_screen.hide_panel()
	hud.visible = true


## Canon Case or a New Case from the title: a fresh game on that seed, gated as
## any plain new game is. The save on file is left alone until the player saves.
func start_case(seed: String) -> void:
	_hide_title()
	_last_save = {}
	playtime_ticks = 0
	new_game(seed, LaunchArgs.NEW_GAME_VERSION)


func _on_title_continue() -> void:
	_hide_title()
	load_game()


## Pause menu, "Quit to title" pressed twice: nothing is saved or deleted.
func quit_to_title() -> void:
	_set_paused(false)
	_close_story_screen()
	if beat_card != null:
		beat_card.dismiss()
	_show_title()


## --fixture=title[:new|:seed|:confirm|:settings|:credits[:N]]: a save on file faked as the Canon Case,
## a fixed offer so the shots repeat.
func _apply_title_fixture(step: String, arg: String = "") -> void:
	var faked := {"label": "Canon Case"}
	_show_title(faked, "EMBER-QUAY-41")
	if step in ["new", "seed", "confirm"]:
		title_screen.select_row(TitleScreen.row_ids("root", faked).find("new"))
		title_screen.handle_action("accept")
	if step == "seed":
		title_screen.select_row(TitleScreen.row_ids("new", faked).find("set"))
		title_screen.handle_action("accept")
	elif step == "confirm":
		title_screen.select_row(TitleScreen.row_ids("new", faked).find("start"))
		title_screen.handle_action("accept")
	elif step == "settings":
		title_screen.select_row(TitleScreen.row_ids("root", faked).find("settings"))  # M4-2: the new root row
	elif step == "credits":  # M4-16: :N is the page number the tag shows
		_open_credits(maxi(1, int(arg)) - 1 if arg.is_valid_int() else 0)


# --- pause menu and quality (M0-8) ------------------------------------------------

func _setup_pause_menu() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10  # above the HUD
	add_child(layer)
	pause_menu = PauseMenu.new()
	layer.add_child(pause_menu)
	case_panel = CasePanel.new()
	layer.add_child(case_panel)
	case_panel.accepted.connect(_on_case_panel_accepted)
	case_panel.cancelled.connect(_on_panel_done)
	dialogue_screen = DialogueScreen.new()
	layer.add_child(dialogue_screen)
	dialogue_screen.closed.connect(_on_panel_done)
	board_panel = CasePanel.new()
	layer.add_child(board_panel)
	board_screen = BoardScreen.new()
	board_screen.setup(board_panel)
	board_screen.closed.connect(_on_panel_done)
	board_screen.command.connect(_on_board_command)
	accusation_screen = AccusationScreen.new()
	layer.add_child(accusation_screen)
	accusation_screen.confirmed.connect(_on_accusation_confirmed)
	accusation_screen.cancelled.connect(_on_panel_done)
	beat_card = BeatCard.new()
	hud.add_child(beat_card)  # under the pause menu and the story screens
	title_screen = TitleScreen.new()  # M3-6: on the same layer as the story panels
	layer.add_child(title_screen)
	title_screen.continue_requested.connect(_on_title_continue)
	title_screen.canon_requested.connect(func(): start_case(_canon_seed()))
	title_screen.new_case_requested.connect(start_case)
	title_screen.quit_requested.connect(func(): get_tree().quit())
	downed_screen = DownedScreen.new()  # M4-15: on the menu layer, not a story screen
	layer.add_child(downed_screen)
	downed_screen.hide_panel()
	downed_screen.chosen.connect(_on_downed_chosen)
	pause_menu.title_requested.connect(quit_to_title)
	pause_menu.resume_requested.connect(func(): _set_paused(false))
	pause_menu.board_requested.connect(_on_menu_board)
	pause_menu.load_requested.connect(_on_menu_load)
	pause_menu.quit_requested.connect(func(): get_tree().quit())
	pause_menu.settings_requested.connect(func(): _open_settings("pause"))
	pause_menu.save_requested.connect(_on_menu_save)
	title_screen.settings_requested.connect(func(): _open_settings("title"))
	title_screen.credits_requested.connect(func(): _open_credits())
	# M3-8: the level-up offer under the pause menu's input (suspended while
	# paused), the sheet in the menu's place.
	level_menu = LevelUpMenu.new()
	layer.add_child(level_menu)
	layer.move_child(level_menu, pause_menu.get_index())  # drawn under the pause menu
	level_menu.chosen.connect(_on_level_chosen)
	character_sheet = CharacterSheet.new()
	layer.add_child(character_sheet)
	character_sheet.closed.connect(_on_sheet_closed)
	pause_menu.sheet_requested.connect(_open_sheet)
	notebook = NotebookScreen.new()  # M3-5: in the menu's place, like the sheet
	layer.add_child(notebook)
	notebook.closed.connect(_on_sheet_closed)
	pause_menu.notebook_requested.connect(_open_notebook)
	map_screen = MapScreen.new()  # M4-10: a story screen; from the menu it takes the menu's place
	layer.add_child(map_screen)
	map_screen.closed.connect(_on_map_closed)
	pause_menu.map_requested.connect(_on_menu_map)
	settings_menu = SettingsMenu.new()  # M4-2: in the menu's (or the title's) place
	layer.add_child(settings_menu)
	settings_menu.hide_panel()
	settings_menu.setting_changed.connect(_on_setting_changed)
	settings_menu.controls_requested.connect(_open_controls)
	settings_menu.closed.connect(_on_settings_closed)
	credits_screen = CreditsScreen.new()  # M4-16
	layer.add_child(credits_screen)
	credits_screen.hide_panel()
	credits_screen.closed.connect(_on_credits_closed)
	controls_screen = ControlsScreen.new()  # M4-8: in the Settings page's place
	layer.add_child(controls_screen)
	controls_screen.hide_panel()
	controls_screen.bindings_changed.connect(func(o: Dictionary): _on_setting_changed("bindings", o))
	controls_screen.move_stick_changed.connect(func(v: String): _on_setting_changed("move_stick", v))
	controls_screen.closed.connect(_on_controls_closed)
	_push_bindings()


## M4-3: the audio seam. Headless runs (tests, the bot) set it up silent:
## no stream is built and no player is made, so a run takes no longer.
func _setup_audio() -> void:
	audio = AudioDirector.new()
	audio.name = "Audio"
	add_child(audio)
	audio.setup(DisplayServer.get_name() == "headless")
	_apply_volumes()
	audio.watch_story(Story)
	for p in [pause_menu, case_panel, dialogue_screen, board_panel, accusation_screen, title_screen,
			settings_menu, controls_screen, downed_screen, map_screen, credits_screen]:
		audio.watch_panel(p)


func _apply_volumes() -> void:
	audio.set_volumes(int(Settings.get_value("volume_master")), int(Settings.get_value("volume_sfx")), int(Settings.get_value("volume_ambience")))


## M4-3: what the director needs this frame; it reads, never writes.
func _sync_audio(delta: float) -> void:
	if audio == null or combat == null:
		return
	var screen := story_screen
	if at_title:
		screen = "title"
	elif paused:
		screen = "pause"
	audio.sync(delta, {"listener": combat.player["pos"], "yaw": rig.yaw_deg, "zone": zone_id,
		"inside": spaces != null and spaces.current != "", "wet": MaterialLibrary.wet,
		"katana": String(combat.player.get("weapon", "")) == "katana", "screen": screen, "drones": _gate_points()})


## M4-3: the open Gates that drone, as tile points ([] off the region).
func _gate_points() -> Array:
	var out: Array = []
	if region == null:
		return out
	for fact in Story.flags.get("gates", []):
		if SoundData.GATE_LANDMARKS.has(String(fact)):
			var mark := region.landmark(String(SoundData.GATE_LANDMARKS[fact]))
			if mark.has("cell"):
				out.append(Iso.cell_center(mark["cell"]))
	return out


## M4-8: the stored bindings onto the InputMap (code defaults underneath).
func _apply_bindings() -> void:
	InputBindings.apply(Settings.get_value("bindings"), String(Settings.get_value("move_stick")))


## M4-8: what every prompt names: the stored bindings and the move stick.
func bindings() -> Dictionary:
	var o: Dictionary = InputBindings.cleaned(Settings.get_value("bindings"))
	o["move_stick"] = String(Settings.get_value("move_stick"))
	return o


## M4-8: the HUD and the pause menu name the player's buttons.
func _push_bindings() -> void:
	var o := bindings()
	if hud != null:
		hud.set_bindings(o)
	if pause_menu != null:
		pause_menu.bindings = o


## M4-8: Settings > Controls opens the remapping page in the Settings page's place.
func _open_controls() -> void:
	settings_menu.hide_panel()
	controls_screen.open(Settings.get_value("bindings"), not Input.get_connected_joypads().is_empty(),
		String(Settings.get_value("move_stick")), text_scale())
	_note("controls")


## B from Controls goes back to Settings on its Controls row.
func _on_controls_closed() -> void:
	controls_screen.hide_panel()
	settings_menu.open(_menu_settings(), text_scale(), "controls")


## M4-2: the Settings page, from the pause menu or the title (at_title stays true).
func _open_settings(from: String, row: String = "difficulty") -> void:
	_settings_from = from
	if from == "title":
		title_screen.hide_panel()
	else:
		pause_menu.close()
	settings_menu.open(_menu_settings(), text_scale(), row)
	_note("settings")


## B (Esc) from the page goes back exactly one level.
func _on_settings_closed() -> void:
	settings_menu.hide_panel()
	if _settings_from == "title" and at_title:
		title_screen.reopen("settings", text_scale())
	elif paused:
		pause_menu.open(_menu_settings(), text_scale())
		pause_menu.select(PauseMenu.ITEMS.find("settings"))
	_settings_from = ""


## M4-16: the credits from the title (at_title stays true). Nothing when the
## table is empty: the title stays up.
func _open_credits(at: int = 0) -> void:
	var pages := CaseText.credits()
	if pages.is_empty():
		return
	title_screen.hide_panel()
	credits_screen.open(pages, GameVersion.label(), text_scale(), at)
	_note("credits")


## B, or A on the last page: back to the title on its Credits row.
func _on_credits_closed() -> void:
	credits_screen.hide_panel()
	if at_title:
		title_screen.reopen("credits", text_scale())


## M4-2: the Save row keeps the menu open and says how it went.
func _on_menu_save() -> void:
	var ok := save_game()
	pause_menu.set_note(PauseMenu.SAVED_NOTE if ok else PauseMenu.SAVE_FAILED_NOTE)


## M4-2: --fixture=tutorial:<id>: the strip set directly for that lesson (it
## does not run the tutorial); the card dismissed. Unknown id: a warning and move.
func _apply_tutorial_fixture(id: String) -> void:
	if TutorialData.lesson(id).is_empty():
		push_warning("Wraith Gate: no lesson '%s'; showing move." % id)
		id = "move"
	if beat_card != null:
		beat_card.dismiss()
	if id in ["pulse", "dash", "katana", "hack"]:
		# The fight lessons over a fight: the nearest enemy awake.
		var best = null
		for e in combat.enemies:
			if bool(e.get("alive", false)) and (best == null or combat.player["pos"].distance_to(e["pos"]) < combat.player["pos"].distance_to(best["pos"])):
				best = e
		if best != null:
			best["aggro"] = true
	_lesson_fixture = id
	hud.set_lesson(Tutorial.render(String(TutorialData.lesson(id)["text"]), not Input.get_connected_joypads().is_empty(),
		String(Settings.get_value("sprint_mode")), bindings()))


## M4-2: which screen covers the world now ("" for none). A lesson waits for "".
func _ui_screen() -> String:
	if at_title:
		return "title"
	if downed:
		return "down"
	if (settings_menu != null and settings_menu.is_open()) or (controls_screen != null and controls_screen.is_open()):
		return "settings"
	if character_sheet != null and character_sheet.visible:
		return "sheet"
	if paused:
		return "pause"
	if choosing:
		return "levelup"
	return story_screen


## M4-2: lessons only for a person playing: never a bot, replay, screenshot,
## capture, perf or fixture run, nor with --tutorial=off.
func _tutorial_on() -> bool:
	var arg := String(_args.get("tutorial", "")) if typeof(_args.get("tutorial", "")) == TYPE_STRING else ""
	if arg == "off":
		return false
	if not (bool(Settings.get_value("tutorial")) or _tutorial_fresh):
		return false
	return _bot == null and _shot_path == "" and _capture_dir == "" and _perf_path == "" and not _args.has("fixture") \
		and not _args.has("replay")


## M4-2: once per rendered frame: the lesson strip and the hint line's context.
func _tutorial_tick(delta: float) -> void:
	var card := beat_card != null and beat_card.is_open()
	if not _tutorial_on():
		_did.clear()
		if _lesson_fixture == "":
			hud.set_lesson("")
		var aggro := false
		for e in combat.enemies:
			if bool(e.get("alive", false)) and bool(e.get("aggro", false)):
				aggro = true
				break
		var quiet := card or downed or at_title or _lesson_fixture != ""
		hud.set_hint_context(Hud.hint_context(aggro, quiet), Story.state != null)
		return
	var snap := TutorialProbe.snapshot(combat, Story, case_world, spaces)
	snap["screen"] = _ui_screen()
	snap["card"] = card
	tutorial.enabled = true
	var id := tutorial.tick(snap, _did, delta)
	_did.clear()
	var text := ""
	if id != "":
		text = Tutorial.render(String(TutorialData.lesson(id)["text"]), not Input.get_connected_joypads().is_empty(),
			String(Settings.get_value("sprint_mode")), bindings())
	hud.set_lesson(text)
	if not tutorial.take_new().is_empty() and not _tutorial_fresh:
		Settings.set_value("tutorial_seen", tutorial.seen)
	hud.set_hint_context(Hud.hint_context(bool(snap["aggro"]), id != "" or card or downed or at_title), Story.state != null)


## M4-2: an event a lesson can complete on (TutorialData.DONE_EVENTS), noted once a tick.
var _did: Array = []
func _note(event: String) -> void:
	if not _did.has(event):
		_did.append(event)


## M3-8: shows the offer for the next pending choice (once).
func _open_level_up() -> void:
	if level_menu.visible:
		return
	choosing = true
	level_menu.health_steps = combat.health_steps
	level_menu.open(combat.player["level_choices"].size() + 2, combat.current_offer(), combat.player["level_choices"], text_scale())


func _on_level_chosen(slot: int) -> void:
	_pick = slot
	choosing = false
	level_menu.close()


func _open_sheet() -> void:
	_note("sheet")
	pause_menu.close()
	character_sheet.open(combat.player, combat.stats, text_scale())


## M3-5: the Notebook (case pages and promises), read-only.
func _open_notebook(page: String = "case") -> void:
	pause_menu.close()
	notebook.open(Story.case, Story.state.beat if Story.state != null else 0, Story.quest_slate, Story.quests,
		_cast, text_scale(), page, _case_file_rows() if Story.is_case_closed() else [])


func _on_sheet_closed() -> void:
	if paused:
		pause_menu.open(_menu_settings(), text_scale())


func _set_paused(on: bool) -> void:
	paused = on
	if pause_menu == null:
		return
	level_menu.suspended = on
	if not on:
		character_sheet.close()
		if settings_menu != null and _settings_from != "title":
			settings_menu.hide_panel()
			controls_screen.hide_panel()
	if on:
		hud.show_center("")
		pause_menu.open(_menu_settings(), text_scale())
	else:
		pause_menu.close()


## What the menu shows: the stored settings, with one-run overrides on top.
func _menu_settings() -> Dictionary:
	var shown: Dictionary = Settings.values.duplicate()
	if _args.has("quality"):
		shown["quality"] = active_quality()
	shown["difficulty"] = active_difficulty()
	shown["health_steps"] = active_health_steps()
	shown["text_scale"] = text_scale()  # M4-2: --text-scale shows as the value it is
	shown["has_case"] = Story.state != null  # the board row (M2-6)
	shown["case_label"] = NewGame.case_label(seed_text, _cast)  # the case line (M3-6)
	return shown


## --difficulty=ID for this run only, else the stored setting.
func active_difficulty() -> String:
	var forced := String(_args.get("difficulty", ""))
	if CombatData.is_difficulty(forced):
		return forced
	var stored := String(Settings.get_value("difficulty"))
	return stored if CombatData.is_difficulty(stored) else CombatData.DIFFICULTY_DEFAULT


## M2-11: Story-mode detection hints, by the difficulty's hints flag. Passed to
## the board and dialogue screens; the story classes never read Settings.
func hints_on() -> bool:
	return CaseHints.enabled(active_difficulty())


## --health=N for this run only, else the stored setting. Clamped 0..HEALTH_STEPS_MAX.
func active_health_steps() -> int:
	var forced := String(_args.get("health", ""))
	if forced.is_valid_int():
		return clampi(forced.to_int(), 0, CombatData.HEALTH_STEPS_MAX)
	return clampi(int(Settings.get_value("health_steps")), 0, CombatData.HEALTH_STEPS_MAX)


## The simulation never reads Settings: difficulty and health enter here.
func _apply_tuning() -> void:
	combat.set_tuning(active_difficulty(), active_health_steps())


## --quality=ID for this run only, else the stored choice, else auto-detect.
func active_quality() -> String:
	var forced := String(_args.get("quality", ""))
	if QualityPresets.is_valid(forced):
		return forced
	return Settings.quality()


func _apply_quality() -> void:
	if view == null:
		return
	var id := active_quality()
	QualityPresets.apply(id, get_viewport(), view.env, view.moon)
	view.apply_quality(QualityPresets.get_preset(id))


func _on_setting_changed(key: String, value) -> void:
	if key == "text_scale":
		_args.erase("text-scale")  # M4-2: a menu choice replaces the one-run override
	if key == "quality":
		_args.erase("quality")  # a menu choice replaces the one-run override
	elif key == "difficulty":
		_args.erase("difficulty")
	elif key == "health_steps":
		_args.erase("health")
	Settings.set_value(key, value)
	if key == "quality":
		_apply_quality()
	elif key == "difficulty" or key == "health_steps":
		if _bot == null:  # a watched bot run must match its header
			_apply_tuning()
		if key == "difficulty":  # M2-11: an open board or conversation follows at once
			board_screen.set_hints(hints_on())
			dialogue_screen.set_hints(hints_on())
	elif key == "reduced_motion":
		rig.reduced_motion = bool(Settings.get_value("reduced_motion"))
		MaterialLibrary.set_motion(not rig.reduced_motion)
		view.set_reduced_motion(rig.reduced_motion)
		hud.reduced_motion = rig.reduced_motion
	elif key == "text_scale":
		hud.set_text_scale(text_scale())
	elif key == "tutorial":
		tutorial.enabled = bool(Settings.get_value("tutorial"))
	elif key == "tutorial_seen":
		tutorial.reset()  # Show again
	elif key == "sprint_mode":
		sprint_toggle.reset()
	elif key.begins_with("volume_"):
		_apply_volumes()  # M4-3
	elif key == "bindings" or key == "move_stick":
		_apply_bindings()  # M4-8
		_push_bindings()
		controls_screen.update_bindings(Settings.get_value("bindings"), String(Settings.get_value("move_stick")), text_scale())
	if key == "text_scale" and controls_screen.is_open():
		controls_screen.update_bindings(Settings.get_value("bindings"), String(Settings.get_value("move_stick")), text_scale())
	settings_menu.update_settings(_menu_settings(), text_scale())


func _on_menu_load() -> void:
	if SaveSystem.newest_slot() != "":
		load_game()
	else:
		hud.toast("No save on file.")


func _check_evidence() -> void:
	if Story.state == null:
		BotRunner.collect_nearby(combat, Story)  # generation 1: walk over a pickup


# --- the case in the world (M2-5) ------------------------------------------------------

## The one door for everything that changes Story's saved state from the UI.
## M2-5 knows "find" (arg: clue id). With a bot attached the command goes
## through the runner so it is recorded; human play is not recorded.
func story_command(command: String, arg: String) -> bool:
	if _bot != null:
		return _bot.story_command(command, arg)
	match command:
		"find":
			if case_world == null:
				return false
			return case_world.try_find(Story, arg, spaces.current if spaces != null else "", combat.player["pos"])
		"trust", "quest", "mark":
			return Story.apply_command(command, arg)  # M2-4, M3-2; BotRunner applies replays the same way
		"quest_take":
			# M3-5: a fetch point, with Clay's space and position.
			return Story.quest_take(arg, spaces.current if spaces != null else "", combat.player["pos"])
		"buy":
			# M4-12: a meal at a seller's point; reach, calm and the keeper are checked in CaseWorld.buy.
			return case_world != null and bool(CaseWorld.buy(case_world, combat, _people_rows_now(),
				spaces.current if spaces != null else "", arg)["ok"])
		"present":
			# M2-7: "<person>|<clue id>", with Clay's space and position.
			_note("present")
			var parts := arg.split("|")
			if parts.size() != 2:
				return false
			return bool(Story.present(parts[0], parts[1], spaces.current if spaces != null else "",
				combat.player["pos"])["changed"])
		"link", "theory":
			var done := Story.board_command(command, arg)  # M2-6; BotRunner applies replays the same way
			if done:
				_note(command)  # M4-2
			return done
		"accuse":
			# M2-8: CaseFlow.pack_accusation(...). The consequences follow from
			# Story.accusation_made (_on_accusation_made), once.
			var a := CaseFlow.unpack_accusation(arg)
			return not Story.accuse(String(a["suspect"]), a["links"]).is_empty()
	return false


## The orchestrator as DialogueScreen's game: "Lie caught: <name>" (M2-7).
func toast(text: String) -> void:
	hud.toast(text)


## The orchestrator as DialogueScreen's game (M2-4). --text-scale=S overrides
## it for one run (M2-6 screenshots), like --quality.
func text_scale() -> float:
	var forced := String(_args.get("text-scale", ""))
	if forced.is_valid_float():
		return clampf(forced.to_float(), SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)
	return float(Settings.get_value("text_scale"))


## Opens a conversation with a person in reach (M2-4). Nothing to say: no screen.
func _open_dialogue(person: String) -> void:
	story_screen = "dialogue"
	dialogue_screen.set_hints(hints_on())
	if not dialogue_screen.open(person, self):
		story_screen = ""
	elif not dialogue_screen.is_open():
		_on_panel_done()  # the whole conversation fired on open (no line held)


## Interact on a clue point: the examine view, where the clue is found when the
## view opens; a board point (M2-6) opens the Investigation Board instead. Talk
## and interview clues are not examine points (M2-4, M2-7).
func _open_point(pt: Dictionary) -> void:
	match String(pt["source"]):
		"board":
			# M2-6: the point at Clay's desk opens the board; a check run there finds it.
			_open_board()
		_:
			if not story_command("find", String(pt["clue"])):
				return
			var c := CaseState.clue(Story.case, String(pt["clue"]))
			var text := CaseText.clue(Story.case, c, StoryDirector.load_cast())
			story_screen = "examine"
			_note("examine")
			case_panel.show_panel({"tag": "%s evidence" % CaseText.KIND_LABEL.get(String(c["kind"]), "Case"),
				"title": text["title"], "body": text["body"], "rows": [], "hints": [["accept", "Close"]]},
				text_scale())


func _on_panel_done() -> void:
	if story_screen == "casefile":
		_close_case_file("walk")  # M4-11: B and Esc keep walking
		return
	var was := story_screen
	if was == "epilogue":
		Story.flags["epilogue_seen"] = true  # once per save (M2-8)
		# The card was held back only if the aperture page was read on the way here.
		_final_card_owed = bool(Story.flags.get(CaseFlow.APERTURE_FLAG, false))
		_checkpoint_note("closed")  # M4-15
	elif was == "aperture":
		Story.flags[CaseFlow.APERTURE_FLAG] = true  # once per save (M4-14)
		_checkpoint_note("closed")  # M4-15: the page is a story screen closing too
	var named := _named_after
	_named_after = ""
	_close_story_screen()
	_swallow_interact = true
	if named != "" and Story.is_case_closed():
		_open_finale()  # the named suspect has answered (M2-8); M4-14: the aperture first
	elif was == "epilogue":
		_open_case_file()  # M4-11: the case file right after the epilogue
	_pay_final_card()


## M4-11: case_panel.accepted. On the case file, the choice under the cursor;
## on every other screen, closing it as before.
func _on_case_panel_accepted(i: int) -> void:
	if story_screen == "casefile":
		_close_case_file(NotebookScreen.file_choice(_case_file_content, i))
		return
	_on_panel_done()


## M4-11: what the case file needs beyond the story: the roster's tally, the
## level, the zones that fell (display names) and the difficulty as shown.
func _case_file_more() -> Dictionary:
	var out := combat.roster_tally()
	out["level"] = int(combat.player.get("level", 1))
	var lost: Array = []
	for id in people_more()["failed"]:
		lost.append(City.display_name(String(id)))
	out["zones_lost"] = lost
	out["difficulty"] = String(CombatData.DIFFICULTY_LABELS.get(active_difficulty(), ""))
	return out


func _case_file_rows() -> Array:
	return CaseFile.rows(Story.case, Story.to_save(), Story.quest_slate, _cast, _case_file_more())


## M4-11: the closing page, once, after the epilogue. Never for the bot.
func _open_case_file() -> void:
	if _bot != null or CaseFile.closing_screen(Story.flags, Story.is_case_closed()) != "casefile":
		return
	var rows := _case_file_rows()
	if rows.is_empty():
		return
	_case_file_content = NotebookScreen.file_content(rows, true)
	story_screen = "casefile"
	case_panel.show_panel(_case_file_content, text_scale())


## M4-11: "walk" or "title". The one flag, then the street or (saved first) the title.
func _close_case_file(choice: String) -> void:
	if choice == "":
		return
	Story.flags[CaseFile.SEEN_FLAG] = true
	_close_story_screen()
	_swallow_interact = true
	if choice == "walk":
		_pay_final_card()
		return
	_final_card_owed = false
	save_game()
	quit_to_title()


func _close_story_screen() -> void:
	story_screen = ""
	if case_panel != null:
		case_panel.hide_panel()
	if dialogue_screen != null:
		dialogue_screen.hide_panel()
		dialogue_screen.session = null
	if board_panel != null:
		board_panel.hide_panel()
	if accusation_screen != null:
		accusation_screen.hide_panel()
	if map_screen != null:
		map_screen.close()


## What Interact would do here, for the HUD: a clue point first, then a door.
func _prompt() -> String:
	if spaces == null or downed or _bot != null or story_screen != "":
		return ""
	if case_world != null and Story.state != null and CaseWorld.is_calm(combat):
		if CaseWorld.accuse_open(case_world, Story, combat, spaces.current, combat.player["pos"]):
			return "name the killer"
		var pt := case_world.point_in_reach(Story.case, Story.state, spaces.current, combat.player["pos"], CaseWorld.EXAMINE_SOURCES)
		if not pt.is_empty():
			return "review the case" if String(pt["source"]) == "board" else "examine"
		if not _fetch_point_here().is_empty():
			return "pick up"  # M3-5: before people, as Interact does
		var row := case_world.person_in_reach(Story.case, Story.state, spaces.current, combat.player["pos"])
		var vend := _vend_here()
		if CaseWorld.interact_choice(row, _people_wanted, vend) == "vend":
			return Hud.vend_text(String(vend["id"]), int(combat.player["credits"]))  # M4-12
		if not row.is_empty():
			var said := "answer the phone" if bool(row["phone"]) else "talk to " + _first_name(String(row["person"]))
			var kind := String(_people_wanted.get(String(row["person"]), ""))
			if kind != "":
				said += "  [%s]" % CaseText.promise_word(kind + "_tag")  # M3-14
			return said
	return spaces.prompt(combat.player["pos"])


# --- sellers (M4-12) -------------------------------------------------------------

## The seller's point Clay could use now: {"id", "space", "cell", "open": bool}.
## {} with no case world or no case, when not calm, or with no point in reach.
func _vend_here() -> Dictionary:
	if case_world == null or Story.state == null or not CaseWorld.is_calm(combat):
		return {}
	var pt := case_world.vendor_in_reach(spaces.current if spaces != null else "", combat.player["pos"])
	if pt.is_empty():
		return {}
	var out := pt.duplicate()
	out["open"] = CaseWorld.vendor_open(String(pt["id"]), _people_rows_now())
	return out


## One press at an open point: a refusal says why in a toast; a meal goes
## through story_command("buy", ...) and toasts the bought line.
func _buy_here(vendor_id: String) -> void:
	var check := combat.meal_check(vendor_id, true)
	if not bool(check["ok"]):
		if String(check["why"]) in ["credits", "full"]:
			hud.toast(CaseText.vendor_line(vendor_id, String(check["why"])))
		return
	if story_command("buy", vendor_id):
		hud.toast(CaseText.vendor_line(vendor_id, "bought", {"price": check["price"]}))


## The shut line when Clay is in reach of a shut point, else "".
func _prompt_note() -> String:
	if spaces == null or downed or _bot != null or story_screen != "":
		return ""
	var vend := _vend_here()
	if vend.is_empty() or bool(vend["open"]):
		return ""
	return CaseText.vendor_line(String(vend["id"]), "shut")


## The marks the view draws: open sellers where Clay could eat now.
func _vend_marks() -> Array:
	if case_world == null or Story.state == null:
		return []
	return case_world.vend_marks(combat, _people_rows_now())


# --- the Investigation Board (M2-6) --------------------------------------------------

## Tab / R3: the board, when CaseWorld.can_open_board allows it; with a case
## but not calm, a toast and nothing else.
func _try_open_board() -> void:
	if CaseWorld.can_open_board(Story, combat, paused, downed, _bot != null, story_screen):
		_open_board()
	elif Story.state != null and not paused and not downed and _bot == null and story_screen == "":
		hud.toast("Not now.")


# --- the city map (M4-10) -----------------------------------------------------------

## M / RB. Refused exactly as the board is.
func _try_open_map() -> void:
	if CaseWorld.can_open_board(Story, combat, paused, downed, _bot != null, story_screen):
		_open_map(false)
	elif Story.state != null and not paused and not downed and _bot == null and story_screen == "":
		hud.toast("Not now.")


## The pause row: not refused under aggro (the game is already paused, as it is
## under the Notebook).
func _on_menu_map() -> void:
	_open_map(true)


## Shows the map of the region; a no-op off the region or with no case.
func _open_map(from_menu: bool = false) -> void:
	if region == null or Story.state == null or map_screen == null:
		return
	_map_from_menu = from_menu
	if from_menu:
		pause_menu.close()  # paused stays true
	if _map_region != region:
		map_screen.set_base(CityMap.base_image(region))
		_map_region = region
	story_screen = "map"
	map_screen.open(CityMap.view(region, _map_info()), text_scale())


## What the map is handed (CityMap.view's info). Points are the clues that can
## be found now, never every clue of the case.
func _map_info() -> Dictionary:
	var looks := {}
	for z in region.zone_ids():
		looks[z] = zone_look(z)
	return {"beat": int(Story.state.beat), "looks": looks, "rooms": spaces.interiors.keys() if spaces != null else [],
		"space": spaces.current if spaces != null else "", "pos": combat.player["pos"], "rows": _people_rows_now(),
		"wanted": _people_wanted, "points": case_world.points(Story.case, Story.state) if case_world != null else [],
		"clues": Story.case.get("clues", []), "hints": hints_on()}


## B, Esc or the map button closed it: that press is not also Interact; from
## the menu, back to the menu with the cursor on the row.
func _on_map_closed() -> void:
	story_screen = ""
	_swallow_interact = true
	if _map_from_menu and paused:
		pause_menu.open(_menu_settings(), text_scale())
	_map_from_menu = false


## The pause menu row: close the menu, then open the board (refused like Tab).
func _on_menu_board() -> void:
	_set_paused(false)
	_try_open_board()


func _open_board(page_id: String = "") -> void:
	if Story.state == null:
		return
	story_screen = "board"
	_note("board_open")
	board_screen.set_hints(hints_on())
	board_screen.open(Story.case, Story.state, Story.board, StoryDirector.load_cast(), text_scale(), page_id)


## A command from the board. A theory runs the desk rule (CaseWorld.run_theory):
## at Clay's desk at beat 12 the check finds the board clue, whose text then
## replaces the result.
func _on_board_command(command: String, arg: String) -> void:
	if command == "theory":
		var r := CaseWorld.run_theory(story_command, Story, arg)
		if String(r["found"]) != "":
			board_screen.show_found(String(r["found"]))
			return
	else:
		story_command(command, arg)
	board_screen.refresh(Story.board, Story.last_check)


## "Marcus" for "Marcus Kade"; titles kept off ("Detective Ines Varga" -> "Ines",
## "Dr. Imogen Lin" -> "Imogen", "Mama Jun Seo" -> "Jun").
func _first_name(person: String) -> String:
	var words := CaseText.person_name(StoryDirector.load_cast(), person).split(" ")
	var titles := ["Detective", "Dr.", "Captain", "Sergeant", "Officer", "Mama", "Mr.", "Ms.", "Mrs.", "Sister", "Old", "Corporal"]
	for w in words:
		if not titles.has(w):
			return w
	return words[0] if not words.is_empty() else person


# --- beats and the accusation (M2-8) ----------------------------------------------

## Gates as the story's beat says (BeatGate), unless --beat pinned them.
func _sync_gates() -> Array:
	if region == null or _args.has("beat"):
		return []
	return BeatGate.sync(region, Story, gated)


## A new beat: the gates, the effects not run yet (once each, remembered in the
## save), Clay and any enemy out of a cell that just shut, and the card.
func _on_beat_changed(beat: int) -> void:
	_checkpoint_note("beat")  # M4-15
	var changed := _sync_gates()
	for n in BeatGate.run_pending(Story, City):
		_start_quests(BeatSheet.beat(int(n))["quests"])
	if region != null and not changed.is_empty():
		if spaces != null and spaces.current == "":
			combat.player["pos"] = BeatGate.eject(region, combat.player["pos"])
		for e in combat.enemies:
			if e["alive"] and not region.grid.is_walkable_point(e["pos"], CombatData.ENEMY_RADIUS):
				# Same fallback as a saved position inside a wall: the seeded spot.
				if region.grid.is_walkable_point(e["home"], CombatData.ENEMY_RADIUS):
					e["pos"] = e["home"]
				e["aggro"] = false
	# M4-14: the last card waits for the Warden (it shows when the epilogue closes).
	if not (_bot == null and beat == BeatSheet.COUNT and _finale_stage() == "aperture"):
		_show_beat_card(beat)


## Beats name no quests (BeatSheet "quests" is empty everywhere); M3-5 offers
## quests through dialogue and Quests.offered instead, so this stays empty.
func _start_quests(_quests: Array) -> void:
	pass


func _show_beat_card(beat: int) -> void:
	if beat_card == null or Story.state == null:
		return
	var def := BeatSheet.beat(beat)
	var text := CaseText.beat(String(def["id"]))
	var title := String(text["title"]) if String(text["title"]) != "" else String(def["name"])
	beat_card.reduced_motion = bool(Settings.get_value("reduced_motion"))
	beat_card.show_beat(title, String(text["card"]), text_scale())


func _open_accusation() -> void:
	if Story.state == null:
		return
	var cast := StoryDirector.load_cast()
	var names := {}
	for id in CaseData.SUSPECTS:
		names[id] = CaseText.person_name(cast, id)
	story_screen = "accuse"
	accusation_screen.open(Story.case, Story.state, names, text_scale())


func _on_accusation_confirmed(suspect: String, links: Dictionary) -> void:
	_close_story_screen()
	_swallow_interact = true
	if not story_command("accuse", CaseFlow.pack_accusation(suspect, links)):
		return
	# The named suspect answers from their file's `named` node, then the epilogue.
	story_screen = "dialogue"
	_named_after = suspect
	if not dialogue_screen.open_node(suspect, self, "named"):
		_named_after = ""
		story_screen = ""
		_open_finale()
	elif not dialogue_screen.is_open():
		_on_panel_done()


## Once, after a successful accusation (main or a watched bot): a wrong name
## lifts the panic floor for good, then the standing consequences.
func _on_accusation_made(result: Dictionary) -> void:
	if String(result.get("outcome", "")) == "wrong":
		City.raise_panic_floor(CaseFlow.WRONG_PANIC_STEP)
	_apply_accusation_state()


## New game, load and after accusing: a wrong accusation shields the Warden's
## pylons (M3-9's hook; skipped until it exists).
func _apply_accusation_state() -> void:
	var acc = Story.flags.get("accusation", {})
	if not (acc is Dictionary) or String(acc.get("outcome", "")) != "wrong":
		return
	if combat != null and combat.has_method("set_boss_shields"):
		var boss: Dictionary = (CombatData as Script).get_script_constant_map().get("BOSS", {})
		combat.call("set_boss_shields", boss.get("wrong_accusation_shields", 0))


## True when this world has no Warden (the slice: combat.warden() == null), when
## it is in the ledger (combat.boss_defeated()), or when a fixture says so (M4-14).
func _warden_down() -> bool:
	return _forced_warden_down or combat == null or combat.warden() == null or combat.boss_defeated()


## Where the ending stands (M4-14): CaseFlow.finale_stage of the story and the room.
func _finale_stage() -> String:
	return CaseFlow.finale_stage(Story.is_case_closed(), bool(Story.flags.get("epilogue_seen", false)), _warden_down())


## The HUD's case line while the aperture is open (Hud asks through has_method;
## M4-14): the way on for a person; "" for a bot or any other stage.
func finale_objective() -> String:
	if _bot == null and _finale_stage() == "aperture":
		return CaseText.finale_line("objective_open")
	return ""


## The page "The Aperture Answers" (M4-14): the epilogue's shape and input rules.
func _open_aperture_page() -> void:
	var page := CaseText.finale("aperture")
	story_screen = "aperture"
	case_panel.show_panel({"tag": page["tag"], "title": page["title"], "body": page["body"], "rows": [],
		"hints": [["accept", "Close"]]}, text_scale())


## After the accusation's answer: the aperture page or the epilogue (M4-14).
func _open_finale() -> void:
	match CaseFlow.finale_due(_finale_stage(), Story.flags, 0):
		"aperture":
			_open_aperture_page()
		"epilogue":
			_open_epilogue()


## Shows beat 15's card if it is owed and no story screen is open; clears the debt (M4-14).
func _pay_final_card() -> void:
	if _final_card_owed and story_screen == "" and Story.state != null:
		_final_card_owed = false
		_show_beat_card(Story.state.beat)


## The epilogue page the accusation earned (CaseText picks it).
func _open_epilogue() -> void:
	var acc = Story.flags.get("accusation", {})
	if not (acc is Dictionary) or acc.is_empty():
		return
	var page := CaseText.epilogue(String(acc["outcome"]), Story.case, String(acc["suspect"]))
	story_screen = "epilogue"
	case_panel.show_panel({"tag": "Epilogue", "title": page["title"], "body": page["body"], "rows": [],
		"hints": [["accept", "Close"]]}, text_scale())


func _on_evidence(evidence_id: String) -> void:
	if Story.state != null:
		var c := CaseState.clue(Story.case, evidence_id)
		if not c.is_empty():
			hud.toast("Logged: %s" % CaseText.clue(Story.case, c, StoryDirector.load_cast())["title"])
		return
	for e in Story.evidence:
		if e["id"] == evidence_id:
			var text := Narrative.describe_evidence(e["kind"], Story.suspect_name(e["points_to"]), e["id"])
			hud.toast("%s evidence: %s" % [String(e["kind"]).capitalize(), text])


func _on_case_complete() -> void:
	hud.show_center("Case file complete.\nThe Investigation Board opens in the next slice.")


func _on_enemy_defeated(id: String, xp: int, credits: int) -> void:
	# Region: the enemy's zone is the id's prefix; slice: the one district.
	City.on_enemy_cleared(id.get_slice("/", 0) if region != null else String(district["id"]))
	_feed_city()
	hud.toast("+%d XP   +%d cr" % [xp, credits])


## M1-15: a drop has no toast (the kill's toast stands and the cell is visible).
func _on_pickup_collected(_id: String, _kind: String, _pos: Vector2, healed: float) -> void:
	hud.toast("+%d HP" % roundi(healed))
	_note("pickup")


func _on_player_died() -> void:
	if _bot:
		return  # the bot runner owns death and retry
	downed = true
	_down_wait = Checkpoint.DOWN_HOLD_TICKS  # M4-15: the downed screen opens after a beat
	hud.show_center("")


# --- checkpoints and the downed screen (M4-15) --------------------------------------

## Checkpoints only for a person playing: never a bot, replay, fixture,
## screenshot, capture or perf run.
func _checkpoints_on() -> bool:
	return _bot == null and LaunchArgs.checkpoints(_args)


## Nothing hunts Clay and nothing covers the world.
func _calm() -> bool:
	return Checkpoint.calm(downed, combat.boss_active, not CaseWorld.is_calm(combat), story_screen, at_title)


## An event for the checkpoint rule; nothing when checkpoints are off.
func _checkpoint_note(reason: String, must: bool = false) -> void:
	if _checkpoints_on():
		_checkpoint.note(reason, must)


## Last line of _physics_process: asks the rule and writes the checkpoint file.
## Only a beat checkpoint says so, and it waits for the toast line.
func _checkpoint_tick() -> void:
	if not _checkpoints_on():
		return
	var reason := _checkpoint.tick(_calm())
	if reason != "" and save_game(Checkpoint.SLOT, true) and reason == "beat":
		_promise_queue.append(CaseText.system("checkpoint"))


func _downed_ids() -> Array:
	return DownedScreen.rows(SaveSystem.has_save("auto"), SaveSystem.has_save("save"), SaveSystem.newest_slot() == "save")


## Shows the screen: ids as given (fixtures), else what is on file.
func _open_downed(ids: Array = []) -> void:
	downed_screen.open(ids if not ids.is_empty() else _downed_ids(), text_scale())


func _close_downed() -> void:
	if downed_screen != null:
		downed_screen.hide_panel()
	_down_wait = 0


func _on_downed_chosen(id: String) -> void:
	_close_downed()
	match id:
		"retry":
			if load_game(""):
				combat.raise_hp_floor(CombatData.retry_hp_floor())
			else:
				_open_downed()
		"load":
			if load_game("save"):
				combat.raise_hp_floor(CombatData.retry_hp_floor())
			else:
				_open_downed()
		"restart":
			new_game(seed_text, Story.generation_version)
		"title":
			quit_to_title()


## --fixture=down[:both|:none] (M4-15): Clay down on the region's first street,
## the screen open. The rows are given, so no file under user:// is read or written.
func _apply_down_fixture(which: String) -> void:
	if beat_card != null:
		beat_card.dismiss()
	combat.player["hp"] = 0.0
	downed = true
	_down_wait = 0
	hud.show_center("")
	var ids: Array = DownedScreen.rows(true, false, false)
	if which == "both":
		ids = DownedScreen.rows(true, true, false)
	elif which == "none":
		ids = DownedScreen.rows(false, false, false)
	_open_downed(ids)
	view.sync(0.0)
	rig.snap_to_target()


func _apply_fixture(name: String) -> void:
	if name == "down" or name.begins_with("down:"):
		_apply_down_fixture(name.get_slice(":", 1) if name.contains(":") else "")
		return
	if name == "title" or name.begins_with("title:"):
		_apply_title_fixture(name.get_slice(":", 1) if name.contains(":") else "",
			name.get_slice(":", 2) if name.get_slice_count(":") > 2 else "")
		return
	if name == "kits" or name.begins_with("kits:"):
		_apply_kit_showcase(name.trim_prefix("kits").trim_prefix(":"))
		return
	if name == "cast" or name == "cast:primitives":
		for e in combat.enemies:
			e["alive"] = false
		hud.visible = false
		var cast := view.build_cast(name == "cast:primitives")
		rig.zoom = view.showcase_zoom
		rig.camera.size = rig.zoom
		rig.target = cast
		view.sync(0.0)
		rig.snap_to_target()
		return
	if name == "map" or name.begins_with("map:"):
		_apply_map_fixture(name.get_slice(":", 1) if name.contains(":") else "")
		return
	if name == "notebook" or name.begins_with("notebook:") or name == "quest_fetch":
		_apply_notebook_fixture(name)
		return
	if name.begins_with("promise:"):
		_apply_promise_fixture(name.get_slice(":", 1))
		return
	if name.begins_with("vend:"):
		_apply_vend_fixture(name.get_slice(":", 1))
		return
	if name.begins_with("people:"):
		_apply_people_fixture(int(name.get_slice(":", 1)) if name.get_slice(":", 1).is_valid_int() else 7,
			name.get_slice(":", 2) if name.count(":") > 1 else "", String(_args.get("fixture-at", "seo_cart")))
		return
	if name.begins_with("talk:"):
		_apply_talk_fixture(name.get_slice(":", 1), int(name.get_slice(":", 2)) if name.get_slice(":", 2).is_valid_int() else 1,
			String(_args.get("fixture-step", "")))
		return
	if name.begins_with("interview:"):
		_apply_interview_fixture(name.get_slice(":", 1), int(name.get_slice(":", 2)) if name.get_slice(":", 2).is_valid_int() else 8,
			String(_args.get("fixture-step", "")))
		return
	if name.begins_with("clue:") or name.begins_with("examine:"):
		_apply_clue_fixture(name.get_slice(":", 1), name.begins_with("examine:"))
		return
	if name == "board" or name.begins_with("board:"):
		_apply_board_fixture(name.split(":").slice(1))
		return
	if name.begins_with("hints:"):
		_apply_hints_fixture(name.get_slice(":", 1))
		return
	if name.begins_with("beatcard:"):
		_apply_beat_card_fixture(int(name.get_slice(":", 1)))
		return
	if name.begins_with("tutorial:"):
		_apply_tutorial_fixture(name.get_slice(":", 1))
		return
	if name == "accuse" or name.begins_with("accuse:"):
		_apply_accuse_fixture(name.get_slice(":", 1) if name.contains(":") else "")
		return
	if name.begins_with("finale:"):
		_apply_finale_fixture(name.get_slice(":", 1))
		return
	if name.begins_with("casefile:"):
		_apply_case_file_fixture(name.get_slice(":", 1))
		return
	if name.begins_with("epilogue:"):
		_apply_epilogue_fixture(name.get_slice(":", 1))
		return
	if name == "boss" or name.begins_with("boss:"):
		_apply_boss_fixture(name.get_slice(":", 1) if name.contains(":") else "")
		return
	if name.begins_with("in:"):
		# Region fixture (M1-9): Clay inside an interior, at its spawn.
		var room_id := name.trim_prefix("in:").get_slice(":", 0)
		var spot := name.trim_prefix("in:").get_slice(":", 1) if name.count(":") > 1 else ""
		if spaces == null or spaces.interior(room_id) == null:
			push_warning("Wraith Gate: --fixture=%s needs --gen=2 and a known interior." % name)
			return
		spaces.enter(combat, room_id)
		var room: Interior = spaces.interior(room_id)
		var mark := room.landmark(spot)
		combat.player["pos"] = Iso.cell_center(mark["cell"] if not mark.is_empty() else room.spawn())
		combat.player["facing"] = Vector2(0, 1)
		_space_changed(false)
		view.sync(0.0)
		rig.snap_to_target()
		return
	if name == "hidden_bruiser" or name == "hidden_bruiser:off":
		# Region fixture (M1-12): an aggro Bruiser in the Arcade alley behind a
		# 6 m block, Clay in the open south of it. The block fades for the
		# Bruiser; ":off" turns the enemy rays off for the before shot.
		if region == null:
			push_warning("Wraith Gate: --fixture=%s needs --gen=2." % name)
			return
		combat.player["pos"] = HIDDEN_FIXTURE_CLAY
		combat.player["facing"] = (HIDDEN_FIXTURE_BRUISER - HIDDEN_FIXTURE_CLAY).normalized()
		for e in combat.enemies:
			if e["role"] == "bruiser" and e["alive"] and e["zone"] == "neon_arcade":
				var to_p: Vector2 = (HIDDEN_FIXTURE_CLAY - HIDDEN_FIXTURE_BRUISER).normalized()
				e["pos"] = HIDDEN_FIXTURE_BRUISER
				e["aggro"] = true
				e["state"] = "pursue"
				e["facing"] = to_p
				break
		if not grid.is_walkable_point(HIDDEN_FIXTURE_CLAY) or not grid.is_walkable_point(HIDDEN_FIXTURE_BRUISER):
			push_warning("Wraith Gate: hidden_bruiser fixture points are not walkable.")
		rig.watch_enemies = not name.ends_with(":off")
		_enter_zone(false)
		view.snap_streaming()
		view.sync(0.0)
		rig.snap_to_target()
		return
	if name.begins_with("at:"):
		# Region fixture: Clay at a named landmark; enemies stay where the seed put them.
		# Also "at:X,Y" for a bare tile (M1-3 fade check: a building between camera and Clay).
		var where := name.trim_prefix("at:")
		var mark := region.landmark(where) if region != null else {}
		if region != null and mark.is_empty() and where.split(",").size() == 2:
			mark = {"cell": Vector2i(int(where.get_slice(",", 0)), int(where.get_slice(",", 1)))}
		if mark.is_empty():
			push_warning("Wraith Gate: --fixture=%s needs --gen=2 and a known landmark." % name)
			return
		combat.player["pos"] = Iso.cell_center(mark["cell"])
		_enter_zone(false)
		view.snap_streaming()
		view.sync(0.0)
		rig.snap_to_target()
		return
	match name:
		"combat":
			combat.player["pos"] = Vector2(22.5, 14.5)
			for e in combat.enemies:
				if e["role"] != "drifter":
					e["pos"] = combat.player["pos"] + Vector2(2.5, 0).rotated(e["index"] * 0.8)
					if not grid.is_walkable_point(e["pos"]):
						e["pos"] = e["home"]
			# One Bruiser three quarters into its windup, so the shot shows a
			# windup pose under its telegraph (M1-6).
			for e in combat.enemies:
				if e["role"] == "bruiser" and e["pos"].distance_to(combat.player["pos"]) < 3.0:
					var to_p: Vector2 = (combat.player["pos"] - e["pos"]).normalized()
					e["aggro"] = true
					e["state"] = "windup"
					e["windup_frames"] = int(CombatData.ROLES["bruiser"]["windup"])
					e["state_frame"] = int(CombatData.ROLES["bruiser"]["windup"] * 0.75)
					e["attack_dir"] = to_p
					e["facing"] = to_p
					break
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
		"fx":
			_apply_fx_fixture()
		"sprint":
			_apply_sprint_fixture(false)
		"sprint:spent":
			_apply_sprint_fixture(true)
		"pickups":
			_apply_pickups_fixture()
		"hack":
			_apply_hack_fixture(false)
		"hack:still":
			_apply_hack_fixture(true)
		"pause:sound":
			# M4-3: the Settings page with the cursor on the first volume row.
			_set_paused(true)
			pause_menu.select(PauseMenu.ITEMS.find("settings"))
			_open_settings("pause", "volume_master")
		"pause":
			_set_paused(true)
			pause_menu.select(PauseMenu.ITEMS.find("settings"))  # M4-2: the value rows are on the Settings page
		"settings", "settings:tutorial":
			_set_paused(true)
			pause_menu.select(PauseMenu.ITEMS.find("settings"))
			_open_settings("pause", "tutorial" if name == "settings:tutorial" else "difficulty")
			if name == "settings:tutorial":
				# The third state, displayed only: Off, then Show again. Nothing is stored.
				var st := _menu_settings()
				st["tutorial"] = false
				settings_menu.update_settings(st, text_scale())
				settings_menu.handle_action("right")
		"controls", "controls:capture", "controls:swapped":
			_apply_controls_fixture(name)
		"levelup":
			_apply_levelup_fixture()
		"sheet":
			_apply_sheet_fixture()
		"roles2":
			_apply_roles2_fixture(String(_args.get("fixture-step", "shield")))
	if name != "":
		view.sync(0.0)
		rig.snap_to_target()


## M4-8: --fixture=controls[:capture|:swapped]: the Controls page over the
## paused game. capture waits on Dash; swapped binds Dash to X for this run
## only (Attack takes A; nothing is written to the settings file) and leaves the
## cursor on Dash, with the HUD's fight hint line behind the panel.
func _apply_controls_fixture(name: String) -> void:
	_set_paused(true)
	pause_menu.select(PauseMenu.ITEMS.find("settings"))
	_open_settings("pause", "controls")
	var o: Dictionary = InputBindings.cleaned(Settings.get_value("bindings"))
	var note := ""
	if name == "controls:swapped":
		var r := InputBindings.rebind(o, "dash", "joy:x")
		o = r["overrides"]
		note = "Dash: X. Attack is now A."
		InputBindings.apply(o, String(Settings.get_value("move_stick")))
		var shown := o.duplicate(true)
		shown["move_stick"] = String(Settings.get_value("move_stick"))
		hud.set_bindings(shown)
		pause_menu.bindings = shown
		# The fight hint line behind the panel: the nearest enemy awake.
		var best = null
		for e in combat.enemies:
			if bool(e.get("alive", false)) and (best == null or combat.player["pos"].distance_to(e["pos"]) < combat.player["pos"].distance_to(best["pos"])):
				best = e
		if best != null:
			best["aggro"] = true
		hud.set_hint_context("fight", Story.state != null)
	settings_menu.hide_panel()
	controls_screen.open(o, true, String(Settings.get_value("move_stick")), text_scale())
	controls_screen.select_row(ControlsScreen.row_ids().find("dash"))
	if name == "controls:capture":
		controls_screen.capture_hold = _args.has("screenshot")
		controls_screen.handle_action("accept")
	elif note != "":
		controls_screen.set_note(note)


## M2-5: --fixture=clue:<id> / examine:<id>. Plays the case forward with
## find_clue on every available clue until <id> is available (or beat 14),
## parks every enemy, and stands Clay one walkable tile from its point
## (south first), entering its interior if it has one.
func _apply_clue_fixture(clue_id: String, examine: bool) -> void:
	if region == null or Story.state == null or case_world == null:
		push_warning("Wraith Gate: --fixture=clue: needs --gen=2.")
		return
	var target := CaseState.clue(Story.case, clue_id)
	if target.is_empty():
		push_warning("Wraith Gate: no clue '%s' in this case." % clue_id)
		return
	var moved := true
	while moved and not Story.state.is_available(Story.case, target) and not Story.state.found.has(clue_id):
		moved = false
		for c in Story.state.available(Story.case):
			if c["id"] == clue_id:
				continue
			if Story.find_clue(c["id"]):
				moved = true
				if Story.state.is_available(Story.case, target):
					break
	for e in combat.enemies:
		e["alive"] = false
		e["aggro"] = false
		e["pos"] = e["home"]
	var pt := case_world.point(target)
	if pt.is_empty():
		push_warning("Wraith Gate: clue '%s' has no point." % clue_id)
		return
	if String(pt["space"]) != "":
		spaces.enter(combat, String(pt["space"]))
	var g := spaces.grid()
	var cell: Vector2i = pt["cell"]
	var stand := Iso.cell_center(cell)
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		if g.is_walkable(cell + d):
			stand = Iso.cell_center(cell + d)
			break
	combat.player["pos"] = stand
	combat.player["facing"] = (Iso.cell_center(cell) - stand).normalized() if stand != Iso.cell_center(cell) else Vector2(0, 1)
	_space_changed(false)
	_enter_zone(false)
	if spaces.current == "":
		view.snap_streaming()
	view.sync(0.0)
	rig.snap_to_target()
	if examine and Story.state.is_available(Story.case, target):
		_open_point(pt)


## M2-4: --fixture=talk:<person>[:<beat>] [--fixture-step=choices|template|closed].
## Brings the Canon Case to that beat finding only clues of earlier beats (so
## what the person holds at that beat is still theirs to give), parks every
## enemy, stands Clay one walkable tile from the person (south first), and
## opens the conversation unless the step is "closed". "choices" accepts until
## the choices show; "template" opens with a directory that has no files and
## steps to the giving line.
const TALK_FIXTURE_NO_FILES := "res://tests/fixtures/no_dialogue/"


## M2-6: --fixture=board[:<beat>][:<page>][:checked], parts in any order. The
## case played forward with find_clue (every clue up to <beat>, default 10, but
## a board clue of that beat), Clay at his desk, enemies parked, the board open on <page>
## (default theory, with the first suspect whose page has clues); checked runs
## a check of that suspect with the first clue of each pillar's group.
func _apply_board_fixture(parts: Array) -> void:
	if region == null or Story.state == null or case_world == null:
		push_warning("Wraith Gate: --fixture=board needs --gen=2.")
		return
	var beat := 10
	var page := BoardLogic.THEORY_PAGE
	var checked := false
	for p in parts:
		if String(p).is_valid_int():
			beat = int(p)
		elif p == "checked":
			checked = true
		elif BoardLogic.pages().has(p):
			page = String(p)
	var moved := true
	while moved:
		moved = false
		for c in Story.state.available(Story.case):
			# A board clue of this beat stays for the check at the desk; earlier ones are found.
			var desk_now := CaseData.source_kind(String(c["source"])) == "board" and int(c["beat"]) >= beat
			if int(c["beat"]) <= beat and not desk_now and Story.find_clue(c["id"]):
				moved = true
				break
	for e in combat.enemies:
		e["alive"] = false
		e["aggro"] = false
		e["pos"] = e["home"]
	var at := case_world.place_cell("clay_office", "clay_desk")
	spaces.enter(combat, "clay_office")
	var g := spaces.grid()
	var cell: Vector2i = at["cell"]
	var stand := Iso.cell_center(cell + Vector2i(0, 1))
	for d in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		if g.is_walkable(cell + d):
			stand = Iso.cell_center(cell + d)
			break
	combat.player["pos"] = stand
	combat.player["facing"] = (Iso.cell_center(cell) - stand).normalized()
	_space_changed(false)
	view.sync(0.0)
	rig.snap_to_target()
	_open_board(page)
	if page != BoardLogic.THEORY_PAGE:
		return
	for i in CaseData.SUSPECTS.size():
		board_panel.handle_action("accept")  # the suspect row cycles
		var who := String(board_screen.selection()["suspect"])
		if not BoardLogic.page_clues(Story.case, Story.state, who).is_empty():
			break
	if not checked:
		return
	var theory := board_screen.selection()
	for g2 in BoardLogic.page(Story.case, Story.state, String(theory["suspect"])):
		if BoardLogic.PILLARS.has(g2["group"]) and String(theory[g2["group"]]) == "":
			theory[g2["group"]] = String(g2["clues"][0]["id"])
	board_screen.run_check(theory)


## M2-8 fixtures: the case played forward eagerly with find_clue until beat
## `until` (all of it for the Finale: every clue up to beat 14), enemies parked.
func _play_case_to(until: int, stop_on_beat: bool = false) -> void:
	var moved := true
	while moved and not (stop_on_beat and Story.state.beat >= until):
		moved = false
		for c in Story.state.available(Story.case):
			if int(c["beat"]) <= until and Story.find_clue(c["id"]):
				moved = true
				break
	for e in combat.enemies:
		e["alive"] = false
		e["aggro"] = false
		e["pos"] = e["home"]


## Clay on the nearest walkable street cell to `cell`, camera and streaming snapped.
func _stand_near(cell: Vector2i) -> void:
	combat.player["pos"] = BeatGate.eject(region, Iso.cell_center(cell))
	combat.player["facing"] = (Iso.cell_center(cell) - combat.player["pos"]).normalized() \
		if Iso.cell_center(cell) != combat.player["pos"] else Vector2(0, -1)
	_space_changed(false)
	_enter_zone(false)
	_push_city_look()
	view.snap_streaming()
	view.sync(0.0)
	rig.snap_to_target()


## --fixture=beatcard:<beat>: the case played to that beat, Clay in the zone
## the beat opens (or where he is), the beat's card on screen.
func _apply_beat_card_fixture(beat: int) -> void:
	if region == null or Story.state == null:
		push_warning("Wraith Gate: --fixture=beatcard needs --gen=2.")
		return
	_play_case_to(clampi(beat, 1, CaseData.BEAT_FINALE), true)
	for z in BeatSheet.beat(beat)["opens"]:
		if region.has_zone(String(z)):
			var r := region.zone_rect(String(z))
			_stand_near(r.position + r.size / 2)
			break
	_show_beat_card(beat)
	beat_card.hold = true  # the frozen screenshot keeps it whole


## Finale state for the accusation fixtures: every clue up to beat 14 found,
## Clay one step from the accusation point.
func _finale_fixture() -> bool:
	if region == null or Story.state == null or case_world == null:
		push_warning("Wraith Gate: the accusation fixtures need --gen=2.")
		return false
	_play_case_to(CaseData.BEAT_FINALE)
	var pt := case_world.accusation_point(Story.case)
	if pt.is_empty() or not Story.state.can_accuse(Story.case):
		push_warning("Wraith Gate: the accusation is not open (beat %d)." % Story.state.beat)
		return false
	if String(pt["space"]) != "":
		# M3-9: the accusation point is the override console in Sublevel Seven.
		spaces.enter(combat, String(pt["space"]))
		combat.player["pos"] = Iso.cell_center(Vector2i(pt["cell"]) + Vector2i(0, 1))
		combat.player["facing"] = Vector2(0, -1)
		_space_changed(false)
		view.sync(0.0)
		rig.snap_to_target()
		return true
	_stand_near(Vector2i(pt["cell"]) + Vector2i(0, 1))
	return true


## --fixture=accuse[:links|:confirm]: step 0, step 2 (opportunity) or the
## confirm, always taking the first row so no suspect is singled out.
func _apply_accuse_fixture(step: String) -> void:
	if not _finale_fixture():
		return
	_open_accusation()
	var presses: int = {"links": 2, "confirm": 4}.get(step, 0)
	for i in presses:
		accusation_screen.handle_action("ui_accept")


## The Finale state, then the accusation the outcome asks for: proven and
## unproven name the suspect the known facts support (with and without links);
## wrong, the first other. False when the Finale could not be reached or the
## accusation was refused (M4-14: split from _apply_epilogue_fixture).
func _finale_accused_fixture(outcome: String) -> bool:
	if not _finale_fixture():
		return false
	var viable := Story.state.viable(Story.case)
	var who := String(viable[0]) if not viable.is_empty() else String(CaseData.SUSPECTS[0])
	var links := CaseFlow.best_links(Story.case, Story.state, who) if outcome == "proven" else {}
	if outcome == "wrong":
		for id in CaseData.SUSPECTS:
			if not viable.has(id):
				who = String(id)
				break
	return story_command("accuse", CaseFlow.pack_accusation(who, links))


## --fixture=epilogue:<outcome>: accused straight from the Finale state, the
## epilogue open (no named answer); as before M4-14, the page as it reads once
## the Warden is down.
func _apply_epilogue_fixture(outcome: String) -> void:
	_forced_warden_down = true   # before the accusation: the card and the case line as today
	if _finale_accused_fixture(outcome):
		_open_epilogue()


## --fixture=casefile:<outcome> (M4-11): the epilogue fixture, then the shape
## of the page: proven keeps every promise of the live slate, unproven makes
## none, wrong breaks them all, sends four away and fails every zone. Then the
## epilogue is closed, which opens the case file.
func _apply_case_file_fixture(outcome: String) -> void:
	_apply_epilogue_fixture(outcome)
	if story_screen != "epilogue":
		return
	match outcome:
		"proven":
			for id in Quests.ids(Story.quest_slate):
				var steps: Array = Quests.quest(Story.quest_slate, id).get("steps", [])
				Story.quests[id] = {"state": "kept", "step": steps.size(), "targets": [], "at": ""}
		"wrong":
			for id in Quests.ids(Story.quest_slate):
				Story.quests[id] = {"state": "broken", "step": 0, "targets": [], "at": ""}
			for id in ["seo", "dragan", "moreau", "ruk"]:
				Story.fates[id] = "gone"
			_forced_failed = true
	_on_panel_done()


## --fixture=finale:aperture | finale:open (M4-14): accused (proven) from the
## Finale state, the Warden standing. aperture: the page open. open: the page
## read and closed, Clay at the console, the case line showing the way on.
func _apply_finale_fixture(step: String) -> void:
	if not _finale_accused_fixture("proven"):
		return
	_open_aperture_page()
	if step == "open":
		_on_panel_done()


## M2-11: --fixture=hints:board|pillar|interview (with --difficulty=story to
## see them; another level shows the same state without). board: beat 10, the
## first suspect page the link nudge marks, no links. pillar: beat 13, three
## failed checks on Lin (the first clue of each pillar group offered), the
## result open. interview: Okafor's evidence list at beat 8.
func _apply_hints_fixture(which: String) -> void:
	match which:
		"board":
			_apply_board_fixture(["10", "case"])
			if story_screen != "board":
				return
			for s in CaseData.SUSPECTS:
				board_screen.open(Story.case, Story.state, Story.board, StoryDirector.load_cast(), text_scale(), s)
				if not CaseHints.link_nudge(Story.case, Story.state,
						_page_ids(String(s)), Story.board.get("links", [])).is_empty():
					break
		"pillar":
			_apply_board_fixture(["13", "theory"])
			if story_screen != "board":
				return
			var theory := {"suspect": "lin", "means": "", "opportunity": "", "motive": ""}
			for g2 in BoardLogic.page(Story.case, Story.state, "lin"):
				if BoardLogic.PILLARS.has(g2["group"]) and String(theory[g2["group"]]) == "":
					theory[g2["group"]] = String(g2["clues"][0]["id"])
			for i in CaseHints.FAILED_CHECKS_FOR_HINT:
				board_screen.run_check(theory)
		"interview":
			_apply_interview_fixture("okafor", 8, "")
		_:
			push_warning("Wraith Gate: --fixture=hints:%s is not board, pillar or interview." % which)


## Clue ids on one board page, in the order shown (M2-11's fixture).
func _page_ids(page_id: String) -> Array:
	var out: Array = []
	for g in BoardLogic.page(Story.case, Story.state, page_id):
		for c in g["clues"]:
			if not out.has(String(c["id"])):
				out.append(String(c["id"]))
	return out


## M3-4: --fixture=people:<beat>[:<mood>] (region). The case at that beat with
## every clue of earlier beats found, every zone's mood forced when given
## (afraid or hopeful), the street quiet, Clay beside a landmark (Mama Seo's
## cart, or --fixture-at=<landmark>).
func _apply_people_fixture(beat: int, mood: String, at: String) -> void:
	if region == null or Story.state == null or case_world == null:
		push_warning("Wraith Gate: --fixture=people: needs --gen=2.")
		return
	var moved := true
	while moved and Story.state.beat < beat:
		moved = false
		for c in Story.state.available(Story.case):
			if int(c["beat"]) < beat and Story.find_clue(c["id"]):
				moved = true
				break
	_forced_mood = mood if mood in ["afraid", "hopeful"] else ""
	_forced_failed = mood == "fallen"  # M3-15: every zone failed (fallen outranks afraid)
	if _forced_failed:
		_forced_mood = "afraid"
	_rows_key = []
	_more_cache = {}
	for e in combat.enemies:
		e["alive"] = false
		e["aggro"] = false
		e["pos"] = e["home"]
	var mark := region.landmark(at)
	if mark.is_empty():
		push_warning("Wraith Gate: no landmark %s." % at)
		return
	var cell: Vector2i = mark["cell"]
	var stand := Iso.cell_center(cell)
	for d in [Vector2i(0, 2), Vector2i(1, 2), Vector2i(-1, 2), Vector2i(0, 1), Vector2i(2, 0), Vector2i(-2, 0)]:
		if region.grid.is_walkable(cell + d):
			stand = Iso.cell_center(cell + d)
			break
	combat.player["pos"] = stand
	combat.player["facing"] = Vector2(0, -1)
	_space_changed(false)
	_enter_zone(false)
	_push_city_look()
	view.snap_streaming()
	if String(_args.get("fixture-step", "")) == "banner":
		hud.banner(region.zone_name(zone_id), CaseText.city_line(zone_id, zone_look(zone_id)), true)
	view.sync(0.0)
	rig.snap_to_target()


func _apply_talk_fixture(person: String, beat: int, step: String, interview: bool = false) -> void:
	if region == null or Story.state == null or case_world == null:
		push_warning("Wraith Gate: --fixture=talk: needs --gen=2.")
		return
	var moved := true
	while moved and (Story.state.beat < beat or interview):
		moved = false
		for c in Story.state.available(Story.case):
			if interview:
				# M2-7: every clue up to the beat but the interviews of that beat or later.
				var later_lie := String(c["source"]).begins_with("interview:") and int(c["beat"]) >= beat
				if int(c["beat"]) <= beat and not later_lie and Story.find_clue(c["id"]):
					moved = true
					break
			elif int(c["beat"]) < beat and Story.find_clue(c["id"]):
				moved = true
				break
	for e in combat.enemies:
		e["alive"] = false
		e["aggro"] = false
		e["pos"] = e["home"]
	var row := {}
	for r in _people_rows_now():
		if r["person"] == person:
			row = r
	if row.is_empty():
		push_warning("Wraith Gate: %s stands nowhere at beat %d." % [person, Story.state.beat])
		return
	if String(row["space"]) != "":
		spaces.enter(combat, String(row["space"]))
	var g := spaces.grid()
	var cell: Vector2i = row["cell"]
	var stand := Iso.cell_center(cell + Vector2i(0, 1))
	for d in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		if g.is_walkable(cell + d):
			stand = Iso.cell_center(cell + d)
			break
	combat.player["pos"] = stand
	combat.player["facing"] = (Iso.cell_center(cell) - stand).normalized()
	_space_changed(false)
	_enter_zone(false)
	if spaces.current == "":
		view.snap_streaming()
	view.sync(0.0)
	rig.snap_to_target()
	if step == "closed":
		return
	if interview:
		return
	if step == "template":
		dialogue_screen.dir = TALK_FIXTURE_NO_FILES
	if step == "met":
		story_command("mark", "met_" + person)  # M3-4: past the first meeting, to the routine's line
	if step == "ask":
		# M3-3: the want has been heard, so the conversation opens at the promise asked.
		story_command("mark", "met_" + person)
		story_command("mark", "want_" + person)
	if step == "kept":
		# M4-23: the promise this person asked for is kept; the talk runs to the hub and asks the want.
		story_command("mark", "met_" + person)
		story_command("mark", "want_" + person)
		for id in Quests.ids(Story.quest_slate):
			var q := Quests.quest(Story.quest_slate, id)
			if String(q.get("giver", "")) == person:
				Story.quests[id] = {"state": "kept", "step": (q.get("steps", []) as Array).size(), "targets": [], "at": ""}
	_open_dialogue(person)
	if step == "template" and story_screen == "dialogue":
		dialogue_screen.handle_action("ui_accept")  # to the giving line
	if step == "choices" or step == "ask" or step == "kept":
		var guard := 0
		while story_screen == "dialogue" and dialogue_screen.shown()["choices"].is_empty() and guard < 20:
			dialogue_screen.handle_action("ui_accept")
			guard += 1
	if step == "kept" and story_screen == "dialogue":
		dialogue_screen.index = 0  # the want
		dialogue_screen.handle_action("ui_accept")


## M2-7: --fixture=interview:<person>[:<beat>] [--fixture-step=deflect|caught].
## The case played to that beat finding every clue but the interviews of that
## beat or later, Clay
## beside the person, the conversation open on the evidence list. "deflect"
## presents the oldest held clue that does not contradict; "caught" presents
## Interview.contradicting(...)[0].
func _apply_interview_fixture(person: String, beat: int, step: String) -> void:
	_apply_talk_fixture(person, beat, "", true)
	if Story.state == null:
		return
	_open_dialogue(person)
	if story_screen != "dialogue":
		push_warning("Wraith Gate: %s has nothing to say at beat %d." % [person, Story.state.beat])
		return
	dialogue_screen.open_evidence()
	var held := Interview.holdings(Story.case, Story.state)
	var pick := ""
	if step == "caught":
		var good := Interview.contradicting(Story.case, Story.state, person)
		pick = String(good[0]) if not good.is_empty() else ""
	elif step == "deflect":
		for i in range(held.size() - 1, -1, -1):
			if Interview.judge(Story.case, Story.state, person, String(held[i]))["result"] == "deflect":
				pick = String(held[i])
				break
	if pick == "":
		if step != "":
			push_warning("Wraith Gate: no clue for the %s step." % step)
		return
	dialogue_screen.index = held.find(pick)
	dialogue_screen.handle_action("ui_accept")


## M1-7: Clay with the katana on the open south street (14.5, 22.5; nothing
## between it and the camera), a Bruiser 1.2 tiles east, a Sniper 6 tiles west
## aiming down the street and a second melee enemy winding up to the west (so
## the red telegraph is in frame). The simulation is stepped from a swing on
## tick 0 to the katana's second active frame; the effects then run on a fixed
## 60 fps step (at most 0.1 s per slow software frame) for 2 rendered frames
## and freeze for the screenshot.
func _apply_fx_fixture() -> void:
	view.hold_effects_after(2)
	var p := combat.player
	p["pos"] = Vector2(14.5, 22.5)
	p["weapon"] = "katana"
	p["facing"] = Vector2(1, 0)
	var picks := {}
	for e in combat.enemies:
		for want in ["bruiser", "sniper", "melee2"]:
			if picks.has(want):
				continue
			var ok: bool = e["role"] == want or (want == "melee2" and CombatData.ROLES[e["role"]]["kind"] == "melee" and not CombatData.ROLES[e["role"]]["passive"])
			if ok:
				picks[want] = e
				break
	var spots := {"bruiser": Vector2(15.7, 22.5), "sniper": Vector2(8.5, 22.5), "melee2": Vector2(12.8, 21.4)}
	for e in combat.enemies:
		var role_of := ""
		for k in picks:
			if picks[k] == e:
				role_of = k
		if role_of == "":
			e["alive"] = false
			e["pos"] = Vector2(-40, -40)  # parked out of frame
			continue
		e["pos"] = spots[role_of]
		e["home"] = e["pos"]
		e["aggro"] = true
		var to_p: Vector2 = (p["pos"] - e["pos"]).normalized()
		e["attack_dir"] = to_p
		e["facing"] = to_p
		if role_of != "bruiser":
			e["state"] = "windup"
			e["windup_frames"] = CombatSystem.windup_frames_of(e)
			e["state_frame"] = int(e["windup_frames"] * 0.5)
	var startup := int(CombatData.VERBS["katana"]["startup"])
	combat.step({"attack": true})
	for i in 30:
		if p["action"].is_empty() or int(p["action"]["frame"]) >= startup + 2:
			break
		combat.step({})


## M1-14: Clay with the pulse gun on the open south street, sprinting east for
## 90 ticks (stamina 70, yellow bar), or with "spent" from a sprint that runs
## dry on its first tick and 59 more held ticks (locked, about 12 stamina back
## after the regen delay, dim bar).
## Enemies near the path are sent home idle, or parked out of frame if home is
## closer than 14 tiles, so none aggro while the fixture steps.
func _apply_sprint_fixture(spent: bool) -> void:
	var p := combat.player
	p["pos"] = Vector2(14.5, 22.5)
	p["weapon"] = "pulse"
	p["facing"] = Vector2(1, 0)
	var far := 14.0
	for e in combat.enemies:
		var home: Vector2 = e["home"]
		e["aggro"] = false
		e["state"] = "idle"
		if _dist_to_street(home) >= far:
			e["pos"] = home
		else:
			e["alive"] = false
			e["pos"] = Vector2(-40, -40)  # parked out of frame
	var ticks := 90
	if spent:
		p["stamina"] = 1.0
		p["sprinting"] = true  # already running when the bar empties
		ticks = 60  # 30 frames of regen_delay, then ~12 stamina back: a dim sliver
	for i in ticks:
		combat.step({"move": Vector2(1, 0), "sprint": true})


## M1-15: Clay hurt (45%) on the open south street with a small, a large and a
## farther small health cell around him, and the nearest Bruiser 2.5 tiles
## north three quarters into its windup, so a telegraph and a cell share the
## frame. Nothing is stepped, so nothing is collected.
func _apply_pickups_fixture() -> void:
	var p := combat.player
	p["pos"] = Vector2(14.5, 22.5)
	p["facing"] = Vector2(1, 0)
	p["hp"] = 0.45 * float(p["max_hp"])
	for c in [["fixture/small", "health_small", Vector2(16.5, 22.5)],
			["fixture/large", "health_large", Vector2(12.5, 23.0)],
			["fixture/far", "health_small", Vector2(11.0, 21.5)]]:
		var at: Vector2 = c[2]
		if not grid.is_walkable_point(at, CombatData.PLAYER["radius"]):
			var moved := at
			for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
					Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				if grid.is_walkable_point(at + d, CombatData.PLAYER["radius"]):
					moved = at + d
					break
			push_warning("Wraith Gate: pickups fixture moved %s from %s to %s." % [c[0], at, moved])
			at = moved
		combat.drop_pickup(c[0], c[1], at)
	var best = null
	for e in combat.enemies:
		if e["role"] == "bruiser" and e["alive"] and (best == null
				or e["pos"].distance_to(p["pos"]) < best["pos"].distance_to(p["pos"])):
			best = e
	if best != null:
		# 2.5 tiles north, else 2.5 tiles north-north-east (north of the fixture
		# spot is a building, and east and west hold cells: M1-15 screenshot check).
		var spot: Vector2 = p["pos"] + Vector2(1.5, -2.0)
		for off in [Vector2(0, -2.5), Vector2(1.5, -2.0)]:
			if grid.is_walkable_point(p["pos"] + off, CombatData.ENEMY_RADIUS):
				spot = p["pos"] + off
				break
		best["pos"] = spot
		best["home"] = best["pos"]
		var to_p: Vector2 = (p["pos"] - best["pos"]).normalized()
		best["aggro"] = true
		best["state"] = "windup"
		best["windup_frames"] = int(CombatData.ROLES["bruiser"]["windup"])
		best["state_frame"] = int(CombatData.ROLES["bruiser"]["windup"] * 0.75)
		best["attack_dir"] = to_p
		best["facing"] = to_p


## Distance from a point to the sprint fixture's path (y 22.5, x 14.5 to 29.5).
static func _dist_to_street(pt: Vector2) -> float:
	return pt.distance_to(Vector2(clampf(pt.x, 14.5, 29.5), 22.5))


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
	return LaunchArgs.parse(OS.get_cmdline_user_args())


## M3-7: --fixture=hack (":still" with reduced motion, for this view only; the
## settings file is untouched). Generation 1 street: Clay at (14.5, 12.5), a
## Sniper 6 tiles west in windup, a Swarm at (+2, -3) and a Bruiser 2 tiles
## north of the Swarm. The first Hack lands on the Sniper (the nearest windup);
## 20 ticks on, the cooldown is zeroed and a second Hack turns the Swarm; then
## the world steps until the Swarm winds up at the Bruiser. 6 view frames, then
## the effects freeze.
## M3-10: --fixture=roles2 [--fixture-step=shield|jam|vanish]. The slice street
## with one Hacker, one Bruiser and one Stalker added next to Clay (the slice
## roster has neither new role); every other enemy is parked. Each step sets the
## simulation state directly and the screenshot freezes it; no AI runs.
func _apply_roles2_fixture(step: String) -> void:
	var p := combat.player
	p["pos"] = Vector2(14.5, 12.5)
	p["facing"] = Vector2(0, 1)
	for e in combat.enemies:
		e["alive"] = false
		e["pos"] = Vector2(-40, -40)  # parked out of frame
		e["home"] = e["pos"]
	var spots := [["hacker", Vector2(-5, 0)], ["bruiser", Vector2(2, -3)], ["stalker", Vector2(3, 1)]]
	var added := {}
	for i in spots.size():
		var at: Vector2 = p["pos"] + spots[i][1]
		for tries in 8:
			if grid.is_walkable_point(at, 0.4):
				break
			at += Vector2(0, 1)
		var e := CombatSystem._new_enemy("fixture/e%02d_%s" % [i, spots[i][0]], String(spots[i][0]), combat.enemies.size(), at, "")
		e["aggro"] = true
		e["state"] = "pursue"
		var to_p: Vector2 = (p["pos"] - at).normalized()
		e["facing"] = to_p
		e["attack_dir"] = to_p
		combat.enemies.append(e)
		view._make_enemy_view(e)
		added[spots[i][0]] = e
	var h: Dictionary = added["hacker"]
	var b: Dictionary = added["bruiser"]
	var s: Dictionary = added["stalker"]
	b["support_shield"] = float(CombatData.SUPPORT["shield_hp"])
	b["support_shield_until"] = combat.frame + int(CombatData.SUPPORT["shield_frames"])
	match step:
		"jam":
			p["jam_until"] = combat.frame + int(CombatData.SUPPORT["jam_frames"])
			p["stamina"] = p["max_stamina"] * 0.55
			h["state"] = "windup"
			h["cast"] = "jam"
			h["windup_frames"] = CombatSystem.windup_frames_of(h)
			h["state_frame"] = int(h["windup_frames"] * 0.6)
		"vanish":
			s["state"] = "vanish"
			s["state_frame"] = 30
			s["pos"] = s["pos"] + Vector2(1.2, 0.6)
			if not grid.is_walkable_point(s["pos"], 0.4):
				s["pos"] = s["home"]
			s["facing"] = (s["pos"] - p["pos"]).normalized()
			s["hp"] = 20.0  # a bar would show if the fade did not hide it
		_:
			# shield: the cast that put it up, still in its windup for the pulse.
			h["state"] = "windup"
			h["cast"] = "shield"
			h["cast_on"] = String(b["id"])
			h["windup_frames"] = CombatSystem.windup_frames_of(h)
			h["state_frame"] = int(h["windup_frames"] * 0.5)
			b["hp"] = 70.0


func _apply_hack_fixture(still: bool) -> void:
	if still:
		MaterialLibrary.set_motion(false)
		view.set_reduced_motion(true)
		hud.reduced_motion = true
	view.hold_effects_after(6)
	var p := combat.player
	p["pos"] = Vector2(14.5, 12.5)
	# The spec put the Swarm 3 tiles due north; that tile is inside a building on
	# the slice street, so it stands 2 east of that (in sight), and the Bruiser 2
	# north of it, behind it from the camera (2 east hid the Swarm behind the Bruiser).
	var spots := {"sniper": p["pos"] + Vector2(-6, 0), "swarm": p["pos"] + Vector2(2, -3), "bruiser": p["pos"] + Vector2(2, -5)}
	var picked := {}
	for e in combat.enemies:
		var r := String(e["role"])
		if spots.has(r) and not picked.has(r):
			picked[r] = e
			e["pos"] = spots[r]
			e["home"] = e["pos"]
			e["aggro"] = true
			var to_p: Vector2 = (p["pos"] - e["pos"]).normalized()
			e["attack_dir"] = to_p
			e["facing"] = to_p
			if r == "sniper":
				e["state"] = "windup"
				e["windup_frames"] = CombatSystem.windup_frames_of(e)
				e["state_frame"] = int(e["windup_frames"] * 0.4)
			else:
				e["state"] = "pursue"
				e["state_frame"] = 0
		else:
			e["alive"] = false
			e["pos"] = Vector2(-40, -40)  # parked out of frame
	p["facing"] = Vector2(-1, 0)
	combat.step({"hack": true})
	for i in 40:
		if p["action"].is_empty():
			break
		combat.step({})
	for i in 20:
		combat.step({})
	# The Swarm and the Bruiser go back to their marks, so the second Hack's
	# target is the Swarm (the nearest, with nothing winding up) on every run.
	for r in ["swarm", "bruiser"]:
		if picked.has(r):
			var e: Dictionary = picked[r]
			e["pos"] = spots[r]
			e["has_token"] = false
			e["path"] = []
			e["state"] = "pursue"
			e["state_frame"] = 0
	p["pos"] = Vector2(14.5, 12.5)
	p["cooldowns"]["cyberdeck"] = 0
	p["stamina"] = p["max_stamina"]
	combat.step({"hack": true})
	var swarm: Dictionary = picked.get("swarm", {})
	for i in 120:
		combat.step({})
		if not p["action"].is_empty():
			continue
		if swarm.is_empty() or not swarm["alive"] or (CombatSystem.is_turned(swarm) and swarm["state"] == "windup"):
			break
	p["hp"] = p["max_hp"]  # the shot is about the Hack, not Clay's bar


## M3-8: --fixture=levelup: the slice street, 100 XP granted, the offer open
## with the middle card selected.
func _apply_levelup_fixture() -> void:
	combat.grant_xp(100)
	_open_level_up()
	level_menu.select(1)


## M3-8: --fixture=sheet: 260 XP, slot 1 picked twice through step, the pause
## menu open on the sheet.
func _apply_sheet_fixture() -> void:
	combat.grant_xp(260)
	for i in 2:
		combat.step({"pick": 1})
	_set_paused(true)
	pause_menu.select(PauseMenu.ITEMS.find("sheet"))
	_open_sheet()
	# M4-2 note: the sheet over the scaled pause menu (--text-scale=1.5) is a regression shot.


func _on_boss_ended(_id: String, won: bool) -> void:
	if won:
		hud.toast(CaseText.finale_line("sealed_toast"))
		if region != null:
			City.set_gate("helix_plaza", "sealed")  # M3-4: the open Gate stops raising the Plaza's threat
		if _bot == null and _finale_stage() == "epilogue":
			_epilogue_hold = CaseFlow.EPILOGUE_HOLD_TICKS  # M4-14: not on the killing frame


# --- the living city (M3-4) ------------------------------------------------------

## The region's rosters into the city (CityData.feed; the runner does the same).
func _feed_city() -> void:
	if region != null and combat != null:
		CityData.feed(City, combat, region.zone_ids())


## What CasePeople.where needs to know beyond the case: who is gone, each
## zone's mood, the zones that fell and the rooms that exist.
func people_more() -> Dictionary:
	var moods := {}
	var failed: Array = []
	if region != null:
		for z in region.zone_ids():
			moods[z] = _forced_mood if _forced_mood != "" else City.mood_of(z)
		failed = region.zone_ids() if _forced_failed else City.failed_zones()
	return {"gone": Story.gone_people(), "moods": moods, "failed": failed,
		"rooms": spaces.interiors.keys() if spaces != null else []}


## Who is where now, computed once a frame (and again when the story moved):
## PeopleView, the prompt and Interact all read these rows.
func _people_rows_now() -> Array:
	if case_world == null or Story.state == null:
		return []
	var key := [Engine.get_process_frames(), Engine.get_physics_frames(), Story.state.beat, Story.state.found.size(),
		Story.state.accused, City.turn]
	if key != _rows_key:
		_rows_key = key
		_more_cache = people_more()
		_rows_cache = case_world.people_rows(Story.case, Story.state, _cast_side, _more_cache)
	return _rows_cache


## M3-15: hands the view each zone's mood and the failed zones, from the same
## people_more() the rows used this frame (no second question to City). Nothing
## on the slice street.
func _push_city_look() -> void:
	if region == null or view == null:
		return
	var more := _city_more()
	view.set_city(more["moods"], more["failed"])


func _city_more() -> Dictionary:
	_people_rows_now()
	return _more_cache if not _more_cache.is_empty() else people_more()


## The look a zone shows now (CityData.look_id): "", "afraid", "hopeful" or "fallen".
func zone_look(zone: String) -> String:
	if region == null:
		return ""
	var more := _city_more()
	return CityData.look_id(String(more["moods"].get(zone, "")), (more["failed"] as Array).has(zone))


func _row_of(person: String) -> Dictionary:
	for r in _people_rows_now():
		if String(r["person"]) == person:
			return r
	return {}


## The routine slot this person is met in ("home", "work", "haunt" or "").
## DialogueScreen asks for it (the `at:` lines).
func person_slot(person: String) -> String:
	return CasePeople.slot_of(_row_of(person))


## The mood of the zone this person stands in (a room's mood is its street
## door's zone). DialogueScreen asks for it (the `mood:` lines).
func person_mood(person: String) -> String:
	var r := _row_of(person)
	if r.is_empty() or region == null:
		return ""
	var zone := String(r["zone"])
	if not region.has_zone(zone):
		zone = String(region.door(zone).get("zone", ""))
	if zone == "":
		return ""
	return _forced_mood if _forced_mood != "" else City.mood_of(zone)


## M3-9: --fixture=boss[:nova|:fan|:wrong|:won] (region). Clay in Sublevel
## Seven, the fight started, then frozen (screenshot runs hold the simulation)
## part-way into the attack each shot is about.
func _apply_boss_fixture(which: String) -> void:
	var room_id := String(CombatData.BOSS["interior"])
	if spaces == null or spaces.interior(room_id) == null:
		push_warning("Wraith Gate: --fixture=boss needs --gen=2.")
		return
	spaces.enter(combat, room_id)
	_space_changed(false)
	var p := combat.player
	if which == "wrong":
		combat.set_boss_shields(int(CombatData.BOSS["wrong_accusation_shields"]))
	p["pos"] = Vector2(14.5, 12.0)
	p["facing"] = Vector2(0, -1)
	combat.start_boss_fight()
	var w: Dictionary = combat.warden()
	var attack := "bolt"
	var phase := 0
	var into := 45
	match which:
		"nova":
			attack = "nova"
			phase = 1
			p["pos"] = Vector2(15.5, 8.5)
		"fan":
			attack = "fan"
			phase = 2
			into = 40
			p["pos"] = Vector2(11.5, 12.5)
	for i in phase:
		for e in combat.enemies:
			if e["id"] == "%s/e%02d_pylon" % [room_id, i + 1]:
				combat._damage_enemy(e, 1000.0)
	for e in combat.enemies:
		if CombatSystem.is_room_enemy(e) and int(e.get("wave", -1)) >= 0:
			e["sealed"] = true  # the adds are left out of the shot
			e["aggro"] = false
			e["state"] = "idle"
	if which == "won":
		combat._damage_enemy(w, 0.0)
		for i in 3:
			for e in combat.enemies:
				if e["id"] == "%s/e%02d_pylon" % [room_id, i + 1] and e["alive"]:
					combat._damage_enemy(e, 1000.0)
		combat._damage_enemy(w, 10000.0)
		p["pos"] = Vector2(14.5, 16.0)
		p["facing"] = Vector2(0, 1)
		view.hold_effects_after(20)
	else:
		var to_p: Vector2 = (p["pos"] - w["pos"]).normalized()
		w["attack"] = attack
		w["attack_dir"] = to_p
		w["facing"] = to_p
		w["windup_frames"] = CombatData.boss_windup(attack, combat.difficulty)
		w["state"] = "windup"
		w["state_frame"] = into
		w["wait"] = 0
	view.sync(0.0)
	rig.snap_to_target()


# --- quests (M3-5) -------------------------------------------------------------------

## --quests=PATH loads another slate for one run (fixtures and tests).
func quests_path() -> String:
	var p := String(_args.get("quests", ""))
	if p == "":
		return CaseText.QUESTS_PATH
	return p if p.begins_with("res://") or p.begins_with("/") else "res://" + p


## The nearest fetch point in reach while calm, {} if none.
func _fetch_point_here() -> Dictionary:
	if case_world == null or Story.state == null or Story.quests.is_empty() or not CaseWorld.is_calm(combat):
		return {}
	return case_world.quest_point_in_reach(Story.quest_slate, Story.quests, spaces.current if spaces != null else "",
		combat.player["pos"])


## After the story work of a tick: StoryDirector.quests_tick, then the city and
## reward effects (BotRunner.apply_quest_effects, as the runner does) and a toast
## per change.
func _quests_tick() -> void:
	if Story.state == null:
		return
	for change in Story.quests_tick(BotRunner.quest_world(combat, case_world, Story)):
		BotRunner.apply_quest_effects(change["effects"], City, combat)
		var text := quest_toast(Story.quest_slate, Story.quests, String(change["id"]), String(change["what"]))
		if text != "":
			hud.toast(text)
	_promises_tick()


## M3-14: after the quest changes of a tick. New offers and the beat's warning
## are queued as toasts (shown when the toast is free, so they never wipe a
## "Promise broken" line); the marks follow Quests.people_wanted. Reads Story,
## writes nothing in it.
func _promises_tick() -> void:
	if Story.state == null:
		return
	var offered := Story.quests_offered()
	for n in Quests.notices(Story.quest_slate, Story.quests, offered, int(Story.state.beat), _promise_seen):
		var line := Quests.notice_text(Story.quest_slate, n)
		if line != "":
			_promise_queue.append(line)
	_people_wanted = Quests.people_wanted(Story.quest_slate, Story.quests, offered)
	if view != null:
		view.set_people_wanted(_people_wanted)
	if not _promise_queue.is_empty() and hud.toast_left() <= 0.0:
		hud.toast(String(_promise_queue.pop_front()))


## M3-14: after a new game or a load nothing is news; the queue is emptied and
## the marks set. A no-op with no case.
func _promises_seed() -> void:
	_promise_queue.clear()
	_people_wanted = {}
	if Story.state == null:
		if view != null:
			view.set_people_wanted({})
		return
	var offered := Story.quests_offered()
	_promise_seen = Quests.seen_now(offered, int(Story.state.beat))
	_people_wanted = Quests.people_wanted(Story.quest_slate, Story.quests, offered)
	if view != null:
		view.set_people_wanted(_people_wanted)


## The toast for one change: "Promise made: <title>", "<title>: <step text>"
## (one line, cut), "Promise kept: <title>", "Promise broken: <title>".
static func quest_toast(slate: Dictionary, quests: Dictionary, id: String, what: String) -> String:
	var q := Quests.quest(slate, id)
	if q.is_empty():
		return ""
	var title := String(q.get("title", id))
	match what:
		"made":
			return "Promise made: %s" % title
		"kept":
			return "Promise kept: %s" % title
		"broken":
			return "Promise broken: %s" % title
		"step":
			var step := Quests.current_step(q, quests.get(id, {}))
			var line := "%s: %s" % [title, String(step.get("text", ""))]
			return line if line.length() <= 72 else line.substr(0, 71) + "…"
	return ""


## M3-14 fixtures (region, live slate): promise:offer|last|step|notebook.
## M4-12 fixtures (region): --fixture=vend:seo|shut|lantern. The Canon Case at
## beat 9, Clay at 45% health with 115 credits on a seller's point.
func _apply_vend_fixture(which: String) -> void:
	hud.toast_hold = _args.has("screenshot")
	if case_world == null or Story.state == null or region == null:
		push_warning("Wraith Gate: --fixture=vend:%s needs --gen=2." % which)
		return
	if not which in ["seo", "shut", "lantern"]:
		push_warning("Wraith Gate: --fixture=vend: unknown %s." % which)
		return
	_apply_people_fixture(9, "", "seo_cart")
	combat.player["hp"] = 0.45 * float(combat.player["max_hp"])
	combat.player["credits"] = 115
	var vendor := "lantern_bar" if which == "lantern" else "seo_cart"
	if which == "lantern":
		spaces.enter(combat, "paper_lantern")
	var pt := case_world.vendor_point(vendor)
	if not pt.is_empty():
		combat.player["pos"] = Iso.cell_center(pt["cell"])
	combat.player["facing"] = Vector2(0, -1)
	if which == "lantern":
		_space_changed(false)
	if which == "shut":
		Story.fates["seo"] = "gone"
		_rows_key = []
	if which == "seo" and String(_args.get("fixture-step", "")) == "bought":
		_buy_here("seo_cart")
	view.sync(0.0)
	rig.snap_to_target()


func _apply_promise_fixture(which: String) -> void:
	hud.toast_hold = _args.has("screenshot")  # a frozen screenshot keeps the toast (rendering is slow)
	if case_world == null or Story.state == null or Quests.quest(Story.quest_slate, "q_licence").is_empty():
		push_warning("Wraith Gate: --fixture=promise:%s needs --gen=2 and the live quest slate." % which)
		return
	if which == "offer":
		_apply_people_fixture(7, "", String(_args.get("fixture-at", "seo_cart")))
		_promises_seed()
		story_command("mark", "want_seo")
		_quests_tick()
		if not _promise_queue.is_empty():
			hud.toast(String(_promise_queue.pop_front()))
		view.sync(0.0)
		return
	_promise_fixture_state()
	match which:
		"last":
			if not _promise_queue.is_empty():
				hud.toast(String(_promise_queue.pop_front()))
			view.sync(0.0)
		"step":
			var room: Interior = spaces.interior("clay_office")
			spaces.enter(combat, "clay_office")
			var mark := room.landmark("greaves_desk")
			# One tile south of the desk (in talk reach), so Greaves is not hidden behind Clay.
			combat.player["pos"] = Iso.cell_center(mark["cell"] if not mark.is_empty() else room.spawn()) + Vector2(0, 1)
			combat.player["facing"] = Vector2(0, -1)
			_space_changed(false)
			view.sync(0.0)
			rig.snap_to_target()
		"notebook":
			_set_paused(true)
			pause_menu.select(PauseMenu.ITEMS.find("notebook"))
			_open_notebook("promises")
		_:
			push_warning("Wraith Gate: unknown --fixture=promise:%s." % which)


## Beat 9 of the Canon Case: q_street (deadline 10) on its last beat, q_licence
## (deadline 11) running short at its s_ask step (a step mark on Greaves), q_room kept.
func _promise_fixture_state() -> void:
	_apply_people_fixture(9, "", "seo_cart")
	for m in ["want_greaves", "want_seo", "want_dragan"]:
		story_command("mark", m)
	story_command("quest", "q_street")
	story_command("quest", "q_licence")
	Story.quests["q_room"] = {"state": "kept", "step": 2, "targets": [], "at": ""}
	_promise_seen = Quests.seen_now(Story.quests_offered(), 8)
	_quests_tick()


const QUEST_FIXTURE_SLATE := "res://tests/fixtures/quests/quests.json"

## M3-5 fixtures (region): --fixture=notebook[:promises] and --fixture=quest_fetch.
## Both use the fixture slate when --quests gave none with any quest in it.
func _apply_notebook_fixture(name: String) -> void:
	if case_world == null or Story.state == null:
		push_warning("Wraith Gate: --fixture=%s needs --gen=2." % name)
		return
	if name == "notebook:file":  # M4-11: the case closed, both pages read, the File page
		_apply_epilogue_fixture("proven")
		if story_screen != "epilogue":
			return
		_on_panel_done()          # the epilogue read: the case file opens
		_close_case_file("walk")  # and is closed, as a player would
		_set_paused(true)
		pause_menu.select(PauseMenu.ITEMS.find("notebook"))
		_open_notebook("file")
		return
	# M3-3: the live slate is written, so the fixtures show the real promises.
	# An empty slate (a --quests file with none) still falls to the test slate.
	var live: bool = not (Story.quest_slate.get("quests", []) as Array).is_empty()
	if not live:
		Story.quest_slate = Quests.load_slate(QUEST_FIXTURE_SLATE)
	_play_case_to(9, true)
	if name == "quest_fetch":
		story_command("mark", "want_amparo")
		if live:
			story_command("quest", "q_supplies")
			story_command("quest", "q_supplies:s_morgue")
			_quests_tick()
			_stand_near(Vector2i(region.landmark("car_pool")["cell"]) + Vector2i(0, 1))
			return
		story_command("quest", "q_test_supplies")
		_quests_tick()
		_stand_near(Vector2i(region.landmark("arcade_court")["cell"]) + Vector2i(0, 1))
		return
	if name == "notebook:promises":
		if live:
			Story.quests = {
				"q_room": {"state": "kept", "step": 2, "targets": [], "at": ""},
				"q_licence": {"state": "active", "step": 1, "targets": [], "at": "s_drawer"},
				"q_street": {"state": "broken", "step": 0, "targets": [], "at": ""},
				"q_supplies": {"state": "active", "step": 0, "targets": [], "at": "s_morgue"},
			}
		else:
			Story.quests = {
				"q_test_alley": {"state": "active", "step": 1, "targets": [], "at": "s_tell"},
				"q_test_supplies": {"state": "kept", "step": 2, "targets": [], "at": ""},
				"q_test_believed": {"state": "broken", "step": 0, "targets": [], "at": ""},
			}
	_set_paused(true)
	pause_menu.select(PauseMenu.ITEMS.find("notebook"))
	_open_notebook("promises" if name == "notebook:promises" else "case")


## M4-10 fixtures (region): --fixture=map[:story|:late]. The Canon Case at beat 6
## (or 11) with every earlier clue found, Clay at the precinct (--fixture-at=), the map open.
func _apply_map_fixture(kind: String) -> void:
	if region == null or Story.state == null:
		push_warning("Wraith Gate: --fixture=map needs --gen=2.")
		return
	_args["difficulty"] = "story" if kind == "story" else "normal"
	var at := String(_args.get("fixture-at", "precinct"))
	if kind == "late":
		_apply_people_fixture(11, "", at)
		story_command("mark", "want_amparo")
		story_command("quest", "q_supplies")
		_quests_tick()
	else:
		_apply_people_fixture(6, "", at)
		_promises_seed()
	_open_map(false)

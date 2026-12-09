class_name BotRunner
extends RefCounted
## Drives a world with a bot or a replay, one tick at a time. Owns death and
## retry (restore from an in-memory checkpoint through the real to_save /
## apply_save path), stall detection and the replay recording.
## run_headless() builds a private world with no autoloads, so tests and the
## seed sweep call it directly.

const STALL_TICKS := 1800  # 30 s with no progress
const MAX_TICKS := 60 * 60 * 10  # 10 minutes of game time
const MAX_DEATHS := 5
const EVIDENCE_RADIUS := 0.8  # the pickup rule; main calls collect_nearby too
const STALL_ESCAPE := 3.0  # tiles from the last reset point that count as progress

## Plays a recorded input list back.
class ReplaySource:
	extends RefCounted
	var _inputs: Array
	var _i := 0

	func _init(inputs: Array) -> void:
		_inputs = inputs

	func next_input() -> Dictionary:
		if _i >= _inputs.size():
			return {}
		_i += 1
		return _inputs[_i - 1]

	func exhausted() -> bool:
		return _i >= _inputs.size()


var seed_text := ""
var district: Dictionary
var grid: WorldGrid
var combat: CombatSystem
var story: StoryDirector
var source
var spaces: WorldSpaces = null  # region only (M1-9): doors and interiors
var world: CaseWorld = null  # region only (M2-5): where the case's clues are
var clear_all := false
var max_ticks := MAX_TICKS
var record := true
var replay_expect := {}
## M2-8: the story's beat runs the region's gates (BeatGate). Off by default, so
## every existing bot run and replay keeps the whole map; a replay recorded
## gated says so in its header ("gated": true) and plays back gated.
var gated := false

var ticks := 0
var deaths := 0
var _inputs: Array = []
var _story: Array = []  # recorded story commands [tick, command, arg] (M2-5)
var _story_rows: Array = []  # a replay's story commands still to apply
var _checkpoint := {}
var _cp_counts := [0, 0, 0]  # collected, defeated, pickups on the ground at the last checkpoint
var _progress: Array = []
var _stall_clock := 0
var _stall_anchor := Vector2.ZERO
var _final := ""
var _hash := 0


## Builds a private world (no autoloads) and runs to the end.
static func run_headless(seed: String, opts: Dictionary = {}) -> Dictionary:
	var o := opts.duplicate()
	var replay: Dictionary = o.get("replay", {})
	if not replay.is_empty():
		seed = String(replay.get("seed", seed))
	var gen := int(replay.get("generation_version", o.get("generation_version", StoryDirector.GENERATION_VERSION_STABLE)))
	if not StoryDirector.is_known_version(gen):
		gen = StoryDirector.GENERATION_VERSION_STABLE
	# Same seam as main.gd: the generation version picks the map.
	var world := Region.world_for(gen)
	var district: Dictionary = world["district"]
	var grid: WorldGrid = world["grid"]
	var spaces: WorldSpaces = null
	var case_world: CaseWorld = null
	if world.get("region") != null:
		spaces = WorldSpaces.new()
		spaces.setup(world["region"], DowntownRegion.interiors())
		case_world = CaseWorld.new()
		case_world.setup(world["region"], spaces.interiors)
	var story := StoryDirector.new()
	story.bind_world(case_world)  # before generate: the case's clues become evidence (M2-5)
	story.generate(seed, district, gen)
	var combat := CombatSystem.new()
	# Tuning is an input: the replay's header, else the options, else normal / 0. Never Settings.
	var tune: Dictionary = replay if not replay.is_empty() else o
	combat.set_tuning(String(tune.get("difficulty", CombatData.DIFFICULTY_DEFAULT)), int(tune.get("health_steps", 0)))
	combat.setup(grid, Iso.cell_center(district["player_spawn"]))
	Region.spawn_world(world, combat, story.rng)
	var src
	if replay.is_empty():
		src = BotPlayer.new(combat, grid, story, o)
	else:
		src = ReplaySource.new(ReplayCodec.decode(replay.get("inputs", [])))
	var runner := BotRunner.new()
	runner.attach(seed, district, grid, combat, story, src, o, spaces)
	while runner.tick() == "":
		pass
	var r := runner.result()
	story.free()
	return r


## Drives a world that already exists (main.gd uses this for visible runs).
func attach(p_seed: String, p_district: Dictionary, p_grid: WorldGrid, p_combat: CombatSystem,
		p_story: StoryDirector, p_source, opts: Dictionary = {}, p_spaces: WorldSpaces = null) -> void:
	seed_text = p_seed
	spaces = p_spaces
	district = p_district
	grid = p_grid
	combat = p_combat
	story = p_story
	source = p_source
	clear_all = bool(opts.get("clear_all", false))
	max_ticks = int(opts.get("max_ticks", MAX_TICKS))
	record = bool(opts.get("record", true))
	replay_expect = opts.get("replay", {})
	gated = bool(replay_expect.get("gated", false)) if not replay_expect.is_empty() else bool(opts.get("gated", false))
	world = null
	if spaces != null:
		world = story.world
		if world == null:
			world = CaseWorld.new()
			world.setup(spaces.region, spaces.interiors)
	ticks = 0
	deaths = 0
	_inputs = []
	_story = []
	_story_rows = ReplayCodec.story_rows(replay_expect.get("story", [])) if source is ReplaySource else []
	_final = ""
	_follow_beat()
	_take_checkpoint()
	_progress = _progress_now()
	_stall_clock = 0
	_stall_anchor = combat.player["pos"]


## The single pickup rule: every uncollected evidence within EVIDENCE_RADIUS
## of Clay's position is collected. Evidence lies on the street, so nothing is
## collected while Clay is inside (M1-9; M2-5 gives evidence a space).
static func collect_nearby(p_combat: CombatSystem, p_story: StoryDirector) -> void:
	if p_combat.space != "":
		return
	for e in p_story.evidence:
		if e["collected"]:
			continue
		var c := Vector2i(int(e["cell"][0]), int(e["cell"][1]))
		if p_combat.player["pos"].distance_to(Iso.cell_center(c)) < EVIDENCE_RADIUS:
			p_story.collect(e["id"])


## "" while running; otherwise the final result string.
func tick() -> String:
	if _final != "":
		return _final
	var input := ReplayCodec.quantize(source.next_input())
	if record:
		_inputs.append(input)
	combat.step(input)
	if spaces != null:
		spaces.step(combat, input)
	ticks += 1
	if story.state == null:
		collect_nearby(combat, story)  # generation 1: walk over a pickup
	else:
		_story_tick()  # generation 2: the case's clues (M2-5)

	if story.collected_count() > _cp_counts[0] or combat.defeated.size() > _cp_counts[1] \
			or combat.pickups.size() != _cp_counts[2]:
		_take_checkpoint()

	if combat.player["hp"] <= 0.0:
		deaths += 1
		if deaths >= MAX_DEATHS:
			return _finish("died")
		_restore()

	var now := _progress_now()
	if now != _progress or combat.player["pos"].distance_to(_stall_anchor) >= STALL_ESCAPE:
		_progress = now
		_stall_clock = 0
		_stall_anchor = combat.player["pos"]
	else:
		_stall_clock += 1

	if source is ReplaySource:
		if source.exhausted():
			if state_hash() == int(replay_expect.get("state_hash", -1)):
				return _finish("done")
			return _finish("diverged")
	elif source.has_method("goal"):
		if source.goal()["kind"] == "blocked":
			return _finish("blocked")
		if source.is_done():
			return _finish("done")
	if _stall_clock >= STALL_TICKS:
		return _finish("stall")
	if ticks >= max_ticks:
		return _finish("timeout")
	return ""


## Generation 2, once per tick after the spaces step. A replay applies its
## story rows for this tick; the bot, only while Clay is calm, takes every
## available clue that is off the street, then finds at most one street clue
## in reach. Both end in story_command, the same door the UI uses.
func _story_tick() -> void:
	if world == null:
		return
	if source is ReplaySource:
		while not _story_rows.is_empty() and int(_story_rows[0][0]) <= ticks:
			var row: Array = _story_rows.pop_front()
			if int(row[0]) == ticks:
				story_command(String(row[1]), String(row[2]))
		return
	if not CaseWorld.is_calm(combat):
		return
	for pt in world.points(story.case, story.state):
		if pt["space"] != "":
			# Stand-in for doors and conversations the bot cannot do yet: M2-9
			# deletes "grant" and the bot walks in and talks.
			story_command("grant", pt["clue"])
	var space := spaces.current if spaces != null else ""
	var near := world.point_in_reach(story.case, story.state, space, combat.player["pos"])
	if not near.is_empty():
		story_command("find", near["clue"])


## Applies one story command now and records it when it took effect. The UI
## (through main.story_command) and the bot both end here.
##   find <clue id>: CaseWorld.try_find, reach and availability checked.
##   grant <clue id>: bot only, temporary (M2-9 deletes it): find_clue with no reach check.
##   trust <person|signed int>, quest <id> (M2-4): StoryDirector.apply_command.
##   present <person|clue id> (M2-7): StoryDirector.present with Clay's space and position.
##   link <clue a|clue b>, theory <suspect|means|opportunity|motive> (M2-6):
##     StoryDirector.board_command. The bot issues neither until M2-9.
##   accuse CaseFlow.pack_accusation(...) (M2-8): StoryDirector.accuse.
func story_command(command: String, arg: String) -> bool:
	var ok := false
	match command:
		"find":
			if world != null:
				ok = world.try_find(story, arg, spaces.current if spaces != null else "", combat.player["pos"])
		"grant":
			ok = story.find_clue(arg)
		"trust", "quest":
			ok = story.apply_command(command, arg)  # M2-4: the same function main uses
		"present":
			var parts := arg.split("|")
			if parts.size() == 2:
				ok = bool(story.present(parts[0], parts[1], spaces.current if spaces != null else "",
					combat.player["pos"])["changed"])
		"link", "theory":
			ok = story.board_command(command, arg)
		"accuse":
			var a := CaseFlow.unpack_accusation(arg)
			ok = not story.accuse(String(a["suspect"]), a["links"]).is_empty()
	if ok and record:
		_story.append([ticks, command, arg])
	if ok:
		_follow_beat()
	return ok


## Gated runs only (M2-8): the gates follow the beat, the beat effects not run
## yet are run (no city in a bot world), and Clay is moved out of a zone that
## closed on him. main.gd does the same through BeatGate.
func _follow_beat() -> void:
	if not gated or combat == null or combat.region == null:
		return
	BeatGate.sync(combat.region, story, true)
	BeatGate.run_pending(story, null)
	if combat.space == "":
		combat.player["pos"] = BeatGate.eject(combat.region, combat.player["pos"])


## Clues available and not yet found (generation 2).
func open_clues() -> int:
	return story.state.available(story.case).size() if story.state != null else 0


func result() -> Dictionary:
	var h := _hash if _final != "" else state_hash()
	var out := {
		"ok": _final == "done",
		"result": _final,
		"seed": seed_text,
		"ticks": ticks,
		"deaths": deaths,
		"collected": story.collected_count(),
		"evidence_total": story.evidence.size(),
		"defeated": combat.defeated.size(),
		"pickups": combat.pickups.size(),  # cells still on the ground (M1-15)
		"drops": drops_in_ledger(combat),
		"state_hash": h,
		"difficulty": combat.difficulty,
		"health_steps": combat.health_steps,
		"beat": story.state.beat if story.state != null else 0,
		"open_clues": open_clues(),
		"replay": {
			"replay_version": ReplayCodec.REPLAY_VERSION,
			"seed": seed_text,
			"generation_version": story.generation_version,
			"ticks": ticks,
			"deaths": deaths,
			"result": _final,
			"state_hash": h,
			"difficulty": combat.difficulty,
			"health_steps": combat.health_steps,
			"inputs": ReplayCodec.encode(_inputs),
			"story": _story.duplicate(true),
		},
	}
	if gated:
		out["replay"]["gated"] = true  # M2-8: only gated runs carry it, so old replays are unchanged
	return out


## Cells the ledger's kills dropped (M1-15): a pure function of the salt and
## the ledger, so collected = drops - pickups for a bot run.
static func drops_in_ledger(p_combat: CombatSystem) -> int:
	var roles := {}
	for e in p_combat.enemies:
		roles[e["id"]] = e["role"]
	var n := 0
	for id in p_combat.defeated:
		if roles.has(id) and CombatData.drop_for(p_combat.drop_salt, id, roles[id]) != "":
			n += 1
	return n


## The space joins the hash only while Clay is inside (M1-9), so every run that
## never takes a door keeps the hash it had before interiors existed.
func state_hash() -> int:
	var parts: Array = [combat.to_save(), story.to_save()]
	if spaces != null and spaces.current != "":
		parts.append(spaces.current)
	return hash(JSON.stringify(parts))


func _finish(r: String) -> String:
	_final = r
	_hash = state_hash()
	return r


func _take_checkpoint() -> void:
	_checkpoint = {"combat": combat.to_save(), "story": story.to_save()}
	if spaces != null:
		_checkpoint["combat"]["player"].merge(spaces.to_save(), true)
	_cp_counts = [story.collected_count(), combat.defeated.size(), combat.pickups.size()]


## Exactly like loading a save: regenerate the seeded world, overlay the
## checkpoint, then a retry starts at full hp. The ledger comes back through
## the checkpoint, so cleared stays cleared.
func _restore() -> void:
	var region: Region = combat.region
	story.generate(seed_text, district, story.generation_version)
	combat.setup(grid, Iso.cell_center(district["player_spawn"]))
	Region.spawn_world({"district": district, "grid": grid, "region": region}, combat, story.rng)
	apply_checkpoint(combat, _checkpoint["combat"])
	if spaces != null:
		apply_spaces(spaces, combat, _checkpoint["combat"].get("player", {}))
	story.apply_save(_checkpoint["story"])
	if gated:
		BeatGate.sync(combat.region, story, true)
	combat.player["hp"] = combat.player["max_hp"]
	if source.has_method("reset"):
		source.reset()


## The one way a combat save comes back over a freshly spawned world, for the
## bot's death retry and for main.gd's load_game. Region (M1-8): the player
## through apply_save, then every zone's ledger and snapshot through
## apply_zones. Slice: apply_save with the flat ledger, as before.
static func apply_checkpoint(p_combat: CombatSystem, checkpoint: Dictionary) -> void:
	if p_combat.region != null:
		p_combat.apply_save({"player": checkpoint.get("player", {})})
		p_combat.apply_zones(checkpoint.get("zones", {}))
	else:
		p_combat.apply_save(checkpoint)


## After apply_checkpoint on a world set up on the street (M1-9): back into
## the saved interior, then the saved position if it is walkable there. Same
## helper for main.gd's load_game and the bot's death retry.
static func apply_spaces(p_spaces: WorldSpaces, p_combat: CombatSystem, player: Dictionary) -> void:
	p_spaces.apply_save(player, p_combat)
	if p_spaces.current == "":
		return
	var pos := CombatSystem._vec(player.get("pos", null), p_combat.player["pos"])
	if p_spaces.grid().is_walkable_point(pos):
		p_combat.player["pos"] = pos
	p_combat.player["facing"] = CombatSystem._vec(player.get("facing", null), p_combat.player["facing"])


func _progress_now() -> Array:
	var hp := 0.0
	for e in combat.enemies:
		if e["alive"]:
			hp += e["hp"]
	return [story.collected_count(), combat.defeated.size(), roundi(hp), deaths, combat.pickups.size()]

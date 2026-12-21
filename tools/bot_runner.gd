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
## Case mode (M2-9, opts["case"]): the bot plays a gated case to "case closed".
const CASE_MAX_TICKS := 60 * 60 * 30  # 30 minutes of game time for a full case
const DEAD_END_TICKS := 120  # the case offers nothing for this long
const COMMAND_COOLDOWN := 30  # ticks between two story commands (a person reads)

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
## M2-9: opts["case"]. Gated, the bot names a suspect, CASE_MAX_TICKS.
var case_mode := false
## M2-9: opts["reload_each_beat"]. On every beat change the run goes through a
## checkpoint as JSON text and back, as a save file would.
var reload_each_beat := false
## M3-9: opts["start_space"]: the run began inside this interior (recorded in the replay).
var start_space := ""
var reloads := 0
var reload_mismatches := 0
var on_beat: Callable  # opts["on_beat"]: called with the new beat (tests)
var on_beat_row: Callable  # opts["on_beat_row"] (M4-4): called with (beat, beat_row(...)) on every beat change (tests)
## M3-4: gated region runs keep their own LivingCity (model 2), fed exactly as
## main.gd feeds the autoload (CityData), so a replay's city agrees with play.
## Not in the state hash: the city decides nothing the bot does.
var city: LivingCity = null
var _city_defeated := 0
## M3-13: opts["quests"] (with opts["case"]), or a replay whose header has "quests": true.
var keep_promises := false
var _cast_side: Array = []        # cast.json "side", read once in attach when keep_promises
var _vendor_side: Array = []      # cast.json "side", read on the first buy (M4-12)
var _quest_breaks: Array = []     # [[quest id, beat]] in the order they broke; one row per quest
var _quest_unreached := 0         # bot commands the audit stopped (must stay 0)
var _rows_key: Array = []
var _rows_cache: Array = []
## M3-14: the promise notices main would show, kept here for tests only. Not in
## result(), the replay or state_hash(); the bot never reads them.
var promise_notes_on := true
var promise_notices: Array = []   # [ticks, kind, id]
var _promise_seen := {"offered": [], "beat": 0}
const TICK_SECONDS := 1.0 / 60.0

var ticks := 0
var deaths := 0
var _inputs: Array = []
var _story: Array = []  # recorded story commands [tick, command, arg] (M2-5)
var _story_rows: Array = []  # a replay's story commands still to apply
var _checkpoint := {}
var _cp_counts := [0, 0, 0, 0]  # collected, defeated, pickups on the ground, beat at the last checkpoint
var _progress: Array = []
var _stall_clock := 0
var _stall_anchor := Vector2.ZERO
var _final := ""
var _hash := 0
var _command_clock := 0
var _dead_clock := 0
var _beat_seen := 0
var _spaces_seen: Array = []


## Builds a private world (no autoloads) and runs to the end.
static func run_headless(seed: String, opts: Dictionary = {}) -> Dictionary:
	var o := opts.duplicate()
	var replay: Dictionary = o.get("replay", {})
	if not replay.is_empty():
		seed = String(replay.get("seed", seed))
		var refused := refusal(replay)
		if refused != "":
			return {"ok": false, "result": "refused", "reason": refused, "seed": seed, "ticks": 0, "deaths": 0,
				"collected": 0, "evidence_total": 0, "defeated": 0, "state_hash": 0, "replay": replay}
	var runner := build(seed, o)
	while runner.tick() == "":
		pass
	var r := runner.result()
	runner.story.free()
	return r


## Builds the private world run_headless plays and returns the attached runner,
## not yet ticked (M4-4). The caller frees runner.story when done. opts["load"]:
## a v2 payload (already through SaveStore.migrate) laid over the fresh world the
## way main.load_game does; region only.
static func build(seed: String, opts: Dictionary = {}) -> BotRunner:
	var o := opts.duplicate()
	var replay: Dictionary = o.get("replay", {})
	var load_data: Dictionary = o.get("load", {})
	o.erase("load")
	if bool(o.get("case", false)):
		# M2-9: a case run is generation 2 and follows the story's gates.
		o["generation_version"] = 2
		o["gated"] = true
		if not o.has("max_ticks"):
			o["max_ticks"] = CASE_MAX_TICKS
	o["quests"] = bool(o.get("quests", false)) and bool(o.get("case", false))  # M3-13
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
	combat.setup(grid, Iso.cell_center(district["player_spawn"]), seed)
	Region.spawn_world(world, combat, story.rng)
	# M3-9: pylon shields are an input like tuning; a start inside a room (the
	# boss room) is part of the run, so a replay carries both.
	combat.set_boss_shields(int(tune.get("boss_shields", 0)))
	var start_space := String(tune.get("start_space", ""))
	if start_space != "" and spaces != null and spaces.interior(start_space) != null:
		spaces.enter(combat, start_space)
		combat.player["pos"] = Iso.cell_center(spaces.interior(start_space).spawn())
	var loading := not load_data.is_empty() and spaces != null
	if loading:
		var saved_story: Dictionary = load_data.get("story", {})
		apply_checkpoint(combat, {"player": load_data.get("player", {}), "zones": SaveStore.region_zones(load_data)})
		apply_spaces(spaces, combat, load_data.get("player", {}))
		story.apply_save(saved_story)
		BeatGate.after_load(story, saved_story)  # before the city adopts the gates, as main.load_game (M4-22)
	var src
	if replay.is_empty():
		src = BotPlayer.new(combat, grid, story, o)
	else:
		src = ReplaySource.new(ReplayCodec.decode(replay.get("inputs", [])))
	var runner := BotRunner.new()
	runner.attach(seed, district, grid, combat, story, src, o, spaces)
	if loading and runner.city != null:
		runner.city.apply_save(load_data.get("city", {}))
		CityData.adopt_gates(runner.city, story.flags.get("gates", []))
		CityData.feed(runner.city, combat, combat.region.zone_ids())
	return runner


## What main.save_game writes for this run (M4-4): SaveStore.pack_region
## (SaveStore.pack on the slice) from the player save merged with where he is,
## every zone, the story and the run's city ({} without one). previous is main's
## _last_save: the payload last written or read.
func save_payload(previous: Dictionary = {}) -> Dictionary:
	var mode := NewGame.mode_for(seed_text, StoryDirector.load_cast())
	var played := int(previous.get("playtime_ticks", 0)) + ticks
	var city_save: Dictionary = city.to_save() if city != null else {}
	if combat.region == null or spaces == null:
		return SaveStore.pack(seed_text, story.generation_version, mode, played, SaveStore.DEFAULT_ZONE,
			combat.to_save(), story.to_save(), city_save, previous)
	var player: Dictionary = combat.to_save()["player"]
	player.merge(spaces.to_save(), true)
	var zone: String = spaces.current if spaces.current != "" else combat.region.zone_of(combat.player["pos"])
	return SaveStore.pack_region(seed_text, story.generation_version, mode, played, zone, player,
		combat.zones_to_save(), story.to_save(), city_save, previous)


## The facts a save must not lose, at one moment (M4-4). Sorted, JSON-stable.
static func beat_row(p_story: StoryDirector, p_combat: CombatSystem) -> Dictionary:
	var found: Array = []
	var facts: Array = []
	var promised := {}
	var fates: Array = []
	if p_story.state != null:
		found = p_story.state.found.keys()
		facts = p_story.to_save()["facts"].duplicate()
	var ids: Array = p_story.quests.keys()
	ids.sort()
	for id in ids:
		promised[id] = "%s:%d" % [String(p_story.quests[id].get("state", "")), int(p_story.quests[id].get("step", 0))]
	for id in p_story.fates.keys():
		fates.append("%s:%s" % [id, p_story.fates[id]])
	var marks: Array = p_story.marks.duplicate()
	var open: Array = p_combat.region.open_zones() if p_combat.region != null else []
	var ledger: Array = p_combat.defeated.duplicate()
	for list in [found, facts, fates, marks, open, ledger]:
		list.sort()
	return {
		"beat": p_story.state.beat if p_story.state != null else 0,
		"found": found, "facts": facts,
		"accused": p_story.state.accused if p_story.state != null else "",
		"quests": promised, "fates": fates, "marks": marks, "open": open, "ledger": ledger,
		"credits": int(p_combat.player["credits"]), "xp": int(p_combat.player["xp"]), "level": int(p_combat.player["level"]),
	}


## "" when a replay can be played back; otherwise why not. M2-9 deleted the
## bot's "grant" command (a clue found with no reach check): a replay that
## carries one cannot be reproduced honestly, so it is refused.
static func refusal(replay: Dictionary) -> String:
	for row in replay.get("story", []):
		if row is Array and row.size() > 1 and String(row[1]) == "grant":
			return "recorded before M2-9 with the retired \"grant\" command; record it again"
	return ""


## Process exit code for a BOT result (main.gd --bot): 0 done, 2 stall or
## blocked, 3 died, 4 timeout, 6 dead end (M2-9), 5 anything else (diverged,
## refused, unreadable).
static func exit_code(result: String) -> int:
	match result:
		"done":
			return 0
		"stall", "blocked":
			return 2
		"died":
			return 3
		"timeout":
			return 4
		"dead_end":
			return 6
	return 5


## The one BOT line main.gd prints for a result.
static func bot_line(r: Dictionary) -> String:
	var line := "BOT seed=%s result=%s ticks=%d deaths=%d evidence=%d/%d defeated=%d hash=%d" % [r["seed"],
		r["result"], r["ticks"], r["deaths"], r["collected"], r["evidence_total"], r["defeated"], r["state_hash"]]
	if String(r.get("difficulty", CombatData.DIFFICULTY_DEFAULT)) != CombatData.DIFFICULTY_DEFAULT:
		line += " difficulty=" + String(r["difficulty"])
	if int(r.get("pickups", 0)) != 0:
		line += " pickups=%d" % int(r["pickups"])
	if int(r.get("drops", 0)) != 0:
		line += " drops=%d" % int(r["drops"])
	if int(r.get("beat", 0)) > 0:
		line += " beat=%d open=%d" % [int(r["beat"]), int(r.get("open_clues", 0))]
	if bool(r.get("case", false)):
		# M2-9: the case fields, after every older one (beat is already there), so
		# anything that parses the old line still does.
		line += " clues=%d accused=%s outcome=%s" % [int(r.get("clues", 0)),
			String(r.get("accused", "")), String(r.get("outcome", ""))]
	if int(r.get("reloads", 0)) != 0:
		line += " reloads=%d" % int(r["reloads"])
	if bool(r.get("bot_quests", false)):
		# M3-13: after every older field, and only for a promise-keeping run.
		var qs: Dictionary = r.get("quests", {})
		line += " kept=%d broken=%d" % [(qs.get("kept", []) as Array).size(), (qs.get("broken", []) as Array).size()]
	return line


## M3-13: one line per promise that broke in a promise-keeping run:
## "QUEST <seed> <id> broken at beat <n>". [] unless r["bot_quests"].
static func quest_lines(r: Dictionary) -> Array:
	var out: Array = []
	if not bool(r.get("bot_quests", false)):
		return out
	for row in r.get("quest_breaks", []):
		out.append("QUEST %s %s broken at beat %d" % [String(r.get("seed", "")), String(row[0]), int(row[1])])
	return out


## "SWEEP done=<d> of <n> worst_ticks=<t>", and with quests " kept_all=<x> of <n>"
## (x: results whose quests["kept"] holds every slate id).
static func sweep_line(results: Array, quests: bool) -> String:
	var done := 0
	var worst := 0
	var kept_all := 0
	var all_ids := Quests.ids(Quests.load_slate()) if quests else []
	for r in results:
		if String(r.get("result", "")) == "done":
			done += 1
		worst = maxi(worst, int(r.get("ticks", 0)))
		if quests:
			var kept: Array = r.get("quests", {}).get("kept", [])
			if all_ids.all(func(id) -> bool: return kept.has(id)):
				kept_all += 1
	var line := "SWEEP done=%d of %d worst_ticks=%d" % [done, results.size(), worst]
	if quests:
		line += " kept_all=%d of %d" % [kept_all, results.size()]
	return line


## {"kept", "broken", "open"}: every slate id once, slate order inside each list.
static func quest_summary(p_story: StoryDirector) -> Dictionary:
	var out := {"kept": [], "broken": [], "open": []}
	for id in Quests.ids(p_story.quest_slate):
		var st := String(p_story.quests.get(id, {}).get("state", ""))
		if st == "kept" or st == "broken":
			out[st].append(id)
		else:
			out["open"].append(id)
	return out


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
	case_mode = bool(opts.get("case", false))
	start_space = String(replay_expect.get("start_space", "")) if not replay_expect.is_empty() else String(opts.get("start_space", ""))
	reload_each_beat = bool(opts.get("reload_each_beat", false))
	on_beat = opts.get("on_beat", Callable())
	on_beat_row = opts.get("on_beat_row", Callable())
	if not replay_expect.is_empty():
		# A playback may need as long as the run it reproduces (a case runs long).
		max_ticks = maxi(max_ticks, int(replay_expect.get("ticks", 0)) + 1)
	keep_promises = bool(replay_expect.get("quests", false)) if not replay_expect.is_empty() \
		else (bool(opts.get("quests", false)) and case_mode)
	_cast_side = StoryDirector.load_cast().get("side", []) if keep_promises else []
	_quest_breaks = []
	_quest_unreached = 0
	_rows_key = []
	_setup_city()
	world = null
	if spaces != null:
		world = story.world
		if world == null:
			world = CaseWorld.new()
			world.setup(spaces.region, spaces.interiors)
	ticks = 0
	deaths = 0
	reloads = 0
	reload_mismatches = 0
	_inputs = []
	_story = []
	_story_rows = ReplayCodec.story_rows(replay_expect.get("story", [])) if source is ReplaySource else []
	_final = ""
	_command_clock = 0
	_dead_clock = 0
	_follow_beat()
	if source != null and source.has_method("bind_case") and spaces != null and world != null:
		source.bind_case(spaces, world)  # M2-9: generation 2, the bot plays the case
		if keep_promises and source.has_method("bind_people"):
			source.bind_people(people_rows_now)  # M3-13: the run's own people
	_beat_seen = story.state.beat if story.state != null else 0
	_spaces_seen = [spaces.current] if spaces != null else []
	_take_checkpoint()
	_progress = _progress_now()
	_stall_clock = 0
	_stall_anchor = combat.player["pos"]
	promise_notices = []
	_promises_seed()


## M3-14: nothing in the state as it is now is news (main does the same after
## a new game or a load).
func _promises_seed() -> void:
	if story != null and story.state != null:
		_promise_seen = Quests.seen_now(story.quests_offered(), story.state.beat)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and city != null and is_instance_valid(city):
		city.free()


## M3-4: a city for gated region runs, as main.gd sets one up for a new game.
func _setup_city() -> void:
	if city != null and is_instance_valid(city):
		city.free()
	city = null
	if not gated or spaces == null or combat == null or combat.region == null:
		return
	city = LivingCity.new()
	var names := {}
	for id in combat.region.zone_ids():
		names[id] = combat.region.zone_name(id)
	city.setup(seed_text, combat.region.zone_ids(), names, 2)
	CityData.adopt_gates(city, story.flags.get("gates", []))
	_city_defeated = combat.defeated.size()
	CityData.feed(city, combat, combat.region.zone_ids())
	combat.boss_ended.connect(_on_boss_ended)


func _on_boss_ended(_id: String, won: bool) -> void:
	if won and city != null:
		city.set_gate("helix_plaza", "sealed")


## One tick of the city, after the world's: defeats clear and feed, then a turn.
func _city_tick() -> void:
	if city == null:
		return
	var ledger: Array = combat.defeated
	if ledger.size() != _city_defeated:
		for i in range(mini(_city_defeated, ledger.size()), ledger.size()):
			city.on_enemy_cleared(String(ledger[i]).get_slice("/", 0))
		_city_defeated = ledger.size()
		CityData.feed(city, combat, combat.region.zone_ids())
	city.advance(TICK_SECONDS)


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
	if spaces != null and not _spaces_seen.has(spaces.current):
		_spaces_seen.append(spaces.current)
	if story.state == null:
		collect_nearby(combat, story)  # generation 1: walk over a pickup
	else:
		_story_tick()  # generation 2: the case's clues (M2-5, M2-9)
		for change in story.quests_tick(quest_world(combat, world, story)):  # M3-5, as main does
			apply_quest_effects(change["effects"], city, combat)
			if String(change["what"]) == "broken" and not _quest_breaks.any(func(b): return b[0] == change["id"]):
				_quest_breaks.append([String(change["id"]), story.state.beat])
		if promise_notes_on:  # M3-14: the same notices main shows; nothing reads them
			for n in Quests.notices(story.quest_slate, story.quests, story.quests_offered(), story.state.beat, _promise_seen):
				promise_notices.append([ticks, String(n["kind"]), String(n["id"])])
	_city_tick()

	var beat_now := story.state.beat if story.state != null else 0
	if story.collected_count() > _cp_counts[0] or combat.defeated.size() > _cp_counts[1] \
			or combat.pickups.size() != _cp_counts[2] or beat_now > _cp_counts[3]:
		_take_checkpoint()
	if beat_now != _beat_seen:
		_beat_seen = beat_now
		_dead_clock = 0
		if on_beat.is_valid():
			on_beat.call(beat_now)
		if on_beat_row.is_valid():
			on_beat_row.call(beat_now, beat_row(story, combat))
		if reload_each_beat:
			_reload_through_text()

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
	elif source is BotPlayer and source.waiting_on_vanish():
		pass  # M3-10: waiting out a faded Stalker (90 ticks at most) is not a stall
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
		if _dead_end_tick():
			return _finish("dead_end")
	if _stall_clock >= STALL_TICKS:
		return _finish("stall")
	if ticks >= max_ticks:
		return _finish("timeout")
	return ""


## Generation 2, once per tick after the spaces step. A replay applies its
## story rows for this tick, in the order recorded. The bot (M2-9) is asked for
## one command when the cooldown allows; it ends in story_command, the same door
## the UI uses. A theory runs through CaseWorld.run_theory, as the board does.
func _story_tick() -> void:
	if world == null:
		return
	if source is ReplaySource:
		while not _story_rows.is_empty() and int(_story_rows[0][0]) <= ticks:
			var row: Array = _story_rows.pop_front()
			if int(row[0]) == ticks:
				story_command(String(row[1]), String(row[2]))
		return
	if _command_clock > 0:
		_command_clock -= 1
		return
	if not source.has_method("next_command"):
		return
	var cmd: Array = source.next_command()
	if cmd.size() != 2:
		return
	var ok := false
	if keep_promises and not quest_reach_ok(String(cmd[0]), String(cmd[1])):
		_quest_unreached += 1  # M3-13: a player would not have that button here
	elif String(cmd[0]) == "theory":
		ok = bool(CaseWorld.run_theory(story_command, story, String(cmd[1]))["ok"])
	else:
		ok = story_command(String(cmd[0]), String(cmd[1]))
	if source.has_method("command_result"):
		source.command_result(cmd, ok)
	if ok:
		_command_clock = COMMAND_COOLDOWN


## M2-9: true when the case has offered nothing for DEAD_END_TICKS: not closed,
## no required clue available, no beat to advance to, and the bot has no
## accusation to make. A found clue or a beat change resets the clock.
func _dead_end_tick() -> bool:
	if story.state == null or not source.has_method("accusation_ready") or not source.case_mode:
		return false
	if story.is_case_closed() or source.accusation_ready() or story.state.can_advance(story.case):
		_dead_clock = 0
		return false
	for c in story.state.available(story.case):
		if bool(c.get("required", false)):
			_dead_clock = 0
			return false
	_dead_clock += 1
	return _dead_clock >= DEAD_END_TICKS


## Applies one story command now and records it when it took effect. The UI
## (through main.story_command) and the bot both end here.
##   find <clue id>: CaseWorld.try_find, reach and availability checked.
##   trust <person|signed int>, quest <id> (M2-4), mark <id> (M3-2): StoryDirector.apply_command.
##   quest <id>:<step id> (M3-5, a talk step): the same. quest_take <id> (M3-5): StoryDirector.quest_take.
##   present <person|clue id> (M2-7): StoryDirector.present with Clay's space and position.
##   link <clue a|clue b>, theory <suspect|means|opportunity|motive> (M2-6):
##     StoryDirector.board_command. The bot issues theory (M2-9), never link.
##   accuse CaseFlow.pack_accusation(...) (M2-8): StoryDirector.accuse.
##   buy <vendor id> (M4-12): CaseWorld.buy with vendor_rows(); reach, calm and
##     the keeper checked there. The bot never issues it; a replay may.
func story_command(command: String, arg: String) -> bool:
	var ok := false
	match command:
		"find":
			if world != null:
				ok = world.try_find(story, arg, spaces.current if spaces != null else "", combat.player["pos"])
		"trust", "quest", "mark":
			ok = story.apply_command(command, arg)  # M2-4, M3-2: the same function main uses
		"quest_take":
			# M3-5: a fetch point, with Clay's space and position.
			ok = story.quest_take(arg, spaces.current if spaces != null else "", combat.player["pos"])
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
		"buy":
			if world != null:
				ok = bool(CaseWorld.buy(world, combat, vendor_rows(), spaces.current if spaces != null else "", arg)["ok"])
	if ok and record:
		_story.append([ticks, command, arg])
	if ok:
		_follow_beat()
		_dead_clock = 0
		if keep_promises and ["mark", "quest", "quest_take"].has(command):
			_take_checkpoint()  # M3-13: a promise made stays made across a death retry
	return ok


# --- promises (M3-13) -------------------------------------------------------------

## Who stands where now, by the rule main uses for the player (main.people_more /
## _people_rows_now), from this run's own city. [] with no case or no CaseWorld.
## Cached until the story or the people's world changes (the rows depend on
## nothing else), so asking every tick costs a comparison.
func people_rows_now() -> Array:
	if world == null or story == null or story.state == null:
		return []
	var more := people_more()
	var key := [story.state.beat, story.state.found.size(), story.state.accused, more]
	if key != _rows_key:
		_rows_key = key
		_rows_cache = world.people_rows(story.case, story.state, _cast_side, more)
	return _rows_cache


## The rows a buy is judged by (M4-12): people_rows with the side cast always
## (people_rows_now has it only on promise-keeping runs). Not cached.
func vendor_rows() -> Array:
	if world == null or story == null or story.state == null:
		return []
	if _vendor_side.is_empty():
		_vendor_side = StoryDirector.load_cast().get("side", [])
	return world.people_rows(story.case, story.state, _vendor_side, people_more())


func people_more() -> Dictionary:
	var moods := {}
	var failed: Array = []
	if combat != null and combat.region != null:
		for z in combat.region.zone_ids():
			moods[z] = city.mood_of(z) if city != null else ""
	if city != null:
		failed = city.failed_zones()
	return {"gone": story.gone_people(), "moods": moods, "failed": failed,
		"rooms": spaces.interiors.keys() if spaces != null else []}


## The audit: would a player standing here have this button? mark "want_<p>" and
## quest "<id>": the giver's row is in reach. quest "<id>:<step>": the row of
## that step's goal person is in reach. quest_take and every other command: true
## (they carry their own reach check). A mark that is not a giver's want: false.
func quest_reach_ok(command: String, arg: String) -> bool:
	var person := ""
	match command:
		"mark":
			for id in Quests.ids(story.quest_slate):
				var giver := String(Quests.quest(story.quest_slate, id).get("giver", ""))
				if arg == "want_" + giver:
					person = giver
			if person == "":
				return false
		"quest":
			var id := arg.get_slice(":", 0)
			var q := Quests.quest(story.quest_slate, id)
			if q.is_empty():
				return false
			if not arg.contains(":"):
				person = String(q.get("giver", ""))
			else:
				var step_id := arg.substr(arg.find(":") + 1)
				for st in q.get("steps", []):
					if String(st.get("id", "")) == step_id and String(st.get("goal", {}).get("kind", "")) == "talk":
						person = String(st["goal"].get("person", ""))
				if person == "":
					return false
		_:
			return true
	for r in people_rows_now():
		if String(r["person"]) == person:
			return world.in_reach(r, spaces.current if spaces != null else "", combat.player["pos"])
	return false


## Gated runs only (M2-8): the gates follow the beat, the beat effects not run
## yet are run (no city in a bot world), and Clay is moved out of a zone that
## closed on him. main.gd does the same through BeatGate.
func _follow_beat() -> void:
	if not gated or combat == null or combat.region == null:
		return
	BeatGate.sync(combat.region, story, true)
	BeatGate.run_pending(story, city)
	if combat.space == "":
		combat.player["pos"] = BeatGate.eject(combat.region, combat.player["pos"])


## M3-5: what StoryDirector.quests_tick reads, built the same way by main and
## the runner. {} when the slate is empty (nothing to judge). The roster (every
## region enemy: id, zone (the id's prefix), home cell as two ints) is built
## only while the director has none.
static func quest_world(p_combat: CombatSystem, p_world: CaseWorld, p_story: StoryDirector) -> Dictionary:
	if p_story == null or p_story.quest_slate.is_empty() or p_combat == null:
		return {}
	var out := {"defeated": p_combat.defeated}
	if p_story.wants_roster():
		var roster: Array = []
		for e in p_combat.enemies:
			var cell := Iso.cell_of(e["home"])
			roster.append({"id": String(e["id"]), "zone": String(e["id"]).get_slice("/", 0), "cell": [cell.x, cell.y]})
		out["roster"] = roster
	if p_world != null:
		out["place"] = func(zone: String, place: String) -> Array:
			var at := p_world.place_cell(zone, place)
			return [] if at.is_empty() else [int(at["cell"].x), int(at["cell"].y)]
	return out


## M3-5: a kept or broken quest's city and reward effects (StoryDirector applies
## the rest). city: LivingCity.nudge (clamped there); reward:xp through
## grant_xp; reward:credits to the credits field. Main and the runner share it.
## Either collaborator may be null (no city in an ungated run).
static func apply_quest_effects(effects: Array, p_city: LivingCity, p_combat: CombatSystem) -> void:
	for e in effects:
		var p := Quests.parse_effect(String(e))
		match String(p.get("kind", "")):
			"city":
				if p_city != null:
					p_city.nudge(String(p["a"]), String(p["b"]), float(p["n"]))
			"reward":
				if p_combat == null:
					continue
				var n := mini(int(p["n"]), Quests.MAX_REWARD)
				if String(p["a"]) == "xp":
					p_combat.grant_xp(n)
				else:
					p_combat.player["credits"] = int(p_combat.player["credits"]) + n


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
		"level": int(combat.player["level"]),  # M3-8
		"level_choices": combat.player["level_choices"].duplicate(),
		"pending_choices": combat.pending_choices(),
		"beat": story.state.beat if story.state != null else 0,
		"open_clues": open_clues(),
		"case": case_mode or (gated and source is ReplaySource),  # a gated playback is a case run
		"clues": story.state.found.size() if story.state != null else 0,
		"found_ids": _found_ids(),
		"accused": story.state.accused if story.state != null else "",
		"outcome": String(story.flags.get("accusation", {}).get("outcome", "")) if story.state != null else "",
		"reloads": reloads,
		"reload_mismatches": reload_mismatches,
		"spaces_seen": _spaces_seen.duplicate(),
		"city": city.to_save() if city != null else {},  # M3-4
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
	out["quests"] = quest_summary(story)  # M3-13
	out["quest_breaks"] = _quest_breaks.duplicate(true)
	out["quest_unreached"] = _quest_unreached
	out["bot_quests"] = keep_promises
	if keep_promises:
		out["replay"]["quests"] = true  # only promise-keeping runs carry it
	if gated:
		out["replay"]["gated"] = true  # M2-8: only gated runs carry it, so old replays are unchanged
	# M3-9: written only when used, so every older replay's header is unchanged.
	if combat.boss_shields > 0:
		out["replay"]["boss_shields"] = combat.boss_shields
	if start_space != "":
		out["replay"]["start_space"] = start_space
	out["boss_defeated"] = combat.boss_defeated()
	return out


## The clues found, sorted (generation 2).
func _found_ids() -> Array:
	if story.state == null:
		return []
	var out: Array = story.state.found.keys()
	out.sort()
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
	if city != null:
		_checkpoint["city"] = city.to_save()
	if spaces != null:
		_checkpoint["combat"]["player"].merge(spaces.to_save(), true)
	_cp_counts = [story.collected_count(), combat.defeated.size(), combat.pickups.size(),
		story.state.beat if story.state != null else 0]


## Exactly like loading a save: regenerate the seeded world, overlay the
## checkpoint, then a retry starts at full hp. The ledger comes back through
## the checkpoint, so cleared stays cleared.
func _restore() -> void:
	var region: Region = combat.region
	story.generate(seed_text, district, story.generation_version)
	combat.setup(grid, Iso.cell_center(district["player_spawn"]), seed_text)
	Region.spawn_world({"district": district, "grid": grid, "region": region}, combat, story.rng)
	apply_checkpoint(combat, _checkpoint["combat"])
	if spaces != null:
		apply_spaces(spaces, combat, _checkpoint["combat"].get("player", {}))
	story.apply_save(_checkpoint["story"])
	if gated:
		BeatGate.sync(combat.region, story, true)
	if city != null and _checkpoint.has("city"):
		city.apply_save(_checkpoint["city"])  # a load: the city comes back with the save, then is fed
		_city_defeated = combat.defeated.size()
		CityData.feed(city, combat, combat.region.zone_ids())
	combat.player["hp"] = combat.player["max_hp"]
	if source.has_method("reset"):
		source.reset()
	_promises_seed()


## M2-9, reload at every beat: the checkpoint taken now goes through JSON text
## and back, the same bytes a save file holds, then through _restore's load
## path. HP is the saved HP (a load, not a death retry). A reload whose state
## hash differs from the one before it is counted in reload_mismatches: the
## save lost or changed something.
func _reload_through_text() -> void:
	_take_checkpoint()
	var before := state_hash()
	var hp: float = combat.player["hp"]
	var back = JSON.parse_string(JSON.stringify(_checkpoint, "\t"))
	if not back is Dictionary:
		reload_mismatches += 1
		return
	_checkpoint = back
	_restore()
	combat.player["hp"] = minf(hp, combat.player["max_hp"])
	if state_hash() != before:
		reload_mismatches += 1
	_take_checkpoint()
	reloads += 1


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
	p_spaces.keep_out_of_arena(p_combat)  # M3-9: never back into a fight half-fought


func _progress_now() -> Array:
	var hp := 0.0
	for e in combat.enemies:
		if e["alive"]:
			hp += e["hp"]
	var out := [story.collected_count(), combat.defeated.size(), roundi(hp), deaths, combat.pickups.size()]
	if case_mode and story.state != null:
		out.append_array([story.state.beat, story.state.found.size()])  # M2-9
	if keep_promises:
		var steps := 0
		for id in story.quests:
			steps += int(story.quests[id].get("step", 0))
		out.append_array([story.marks.size(), story.quests.size(), steps])  # M3-13
	return out

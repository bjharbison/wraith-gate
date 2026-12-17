class_name AudioDirector
extends Node
## M4-3: the one audio seam. Listens to the simulation, the story and the
## panels, and plays sounds. Never writes to any of them. Owned by main; it
## outlives a world. Reads no autoload: everything is handed to it.
## The ledger (SoundMix) decides whether a voice is free from the director's
## own clock, so the Dummy driver and a headless test behave like a real one.

var log: Array = []               # the last LOG_MAX starts: [event, voice, lane bus, db, pitch]
var ledger := SoundMix.new()
var loops := {}                   # loop role -> {"gain": float, "target": float, "slot": int} for layers that are sounding

var _silent := true
var _clock_ms := 0.0
var _combat: Object = null
var _bound := []                  # [signal name, Callable] connected on _combat
var _snap := false
var _voices: Array = []           # AudioStreamPlayer, VOICES of them (none when silent)
var _loop_players: Array = []     # AudioStreamPlayer, LOOP_LAYERS of them (none when silent)
var _loop_slots: Array = []       # slot -> loop role or ""
var _counts := {}                 # event -> plays so far (the variation counter)
var _warned := {}
var _built := {}                  # recipe role -> true once SoundSynth.build ran here
var _queue: Array = []            # recipe roles still to build, in order
var _targets := {}                # the last sync's loop targets
var _bed := ""
var _yaw := Iso.YAW_DEG
var _listener := Vector2.ZERO
var _volumes := [SoundData.VOLUME_DEFAULT, SoundData.VOLUME_DEFAULT, SoundData.VOLUME_DEFAULT]
# What the last sync saw (the diff rules).
var _seen := {}                   # "dash", "weapon", "verb", "frame", "screen", "drones"
var _seen_states := {}            # enemy id -> state


## Adds what is missing from SoundData.BUSES (send, one panner per side lane). Safe to call twice.
static func ensure_buses() -> void:
	for pair in SoundData.BUSES:
		var bus_name := String(pair[0])
		var idx := AudioServer.get_bus_index(bus_name)
		if idx < 0:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, String(pair[1]))
	for lane in SoundData.LANES:
		var bus := String(lane[0])
		if bus == "SFX":
			continue
		var idx := AudioServer.get_bus_index(bus)
		if AudioServer.get_bus_effect_count(idx) == 0:
			var p := AudioEffectPanner.new()
			p.pan = float(lane[1])
			AudioServer.add_bus_effect(idx, p)


## silent: no stream is built or loaded and no player is made; ledger, loops and log still run.
func setup(silent: bool = false) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_silent = silent
	ensure_buses()
	_loop_slots = []
	for i in SoundData.LOOP_LAYERS:
		_loop_slots.append("")
	if silent:
		return
	for i in SoundData.VOICES:
		var p := AudioStreamPlayer.new()
		p.name = "Voice%d" % i
		add_child(p)
		_voices.append(p)
	for i in SoundData.LOOP_LAYERS:
		var p := AudioStreamPlayer.new()
		p.name = "Loop%d" % i
		add_child(p)
		_loop_players.append(p)
	# UI family first, then the loops, then the rest (one per sync).
	var ui: Array = []
	var lp: Array = []
	var rest: Array = []
	for role in SoundSynth.RECIPES:
		if String(role).begins_with("sfx.ui_"):
			ui.append(role)
		elif SoundSynth.is_loop(role):
			lp.append(role)
		else:
			rest.append(role)
	_queue = ui + lp + rest


## New game or load: drops the old combat's connections, connects, forgets diff state; the next sync snaps.
func bind(p_combat: Object) -> void:
	_unbind()
	_combat = p_combat
	_seen = {}
	_seen_states = {}
	_snap = true
	if _combat == null:
		return
	_connect("hit_landed", _on_hit_landed)
	_connect("shot_fired", _on_shot_fired)
	_connect("projectile_ended", _on_projectile_ended)
	_connect("enemy_defeated", _on_enemy_defeated)
	_connect("pickup_dropped", _on_pickup_dropped)
	_connect("pickup_collected", _on_pickup_collected)
	_connect("player_died", _on_player_died)
	for sig in SoundData.OPTIONAL_SIGNALS:
		_connect(String(sig), Callable(self, String(SoundData.OPTIONAL_SIGNALS[sig])))


func watch_story(story: Object) -> void:
	_watch(story, "evidence_collected", func(_id): _emit("story.clue"))
	_watch(story, "lie_caught", func(_p, _c): _emit("story.lie"))
	_watch(story, "beat_changed", func(_b): _emit("story.beat"))
	_watch(story, "theory_checked", func(r): _emit("story.theory_holds" if bool(r.get("holds", false)) else "story.theory_fails"))
	_watch(story, "accusation_made", func(_r): _emit("story.accuse"))


func watch_panel(panel: Object) -> void:
	if panel != null and panel.has_signal("feedback") and not panel.is_connected("feedback", ui):
		panel.connect("feedback", ui)


## Steps 0..10, clamped; UI gets the sfx step; step 0 also mutes the bus.
func set_volumes(master: int, sfx: int, ambience: int) -> void:
	_volumes = [clampi(master, 0, SoundData.VOLUME_MAX), clampi(sfx, 0, SoundData.VOLUME_MAX), clampi(ambience, 0, SoundData.VOLUME_MAX)]
	ensure_buses()
	for pair in [["Master", _volumes[0]], ["SFX", _volumes[1]], ["UI", _volumes[1]], ["Ambience", _volumes[2]]]:
		var idx := AudioServer.get_bus_index(String(pair[0]))
		if idx < 0:
			continue
		AudioServer.set_bus_volume_db(idx, SoundData.step_db(int(pair[1])))
		AudioServer.set_bus_mute(idx, int(pair[1]) == 0)


func sync(delta: float, ctx: Dictionary) -> void:
	_clock_ms += maxf(delta, 0.0) * 1000.0
	_yaw = float(ctx.get("yaw", Iso.YAW_DEG))
	_listener = ctx.get("listener", _listener)
	var snapping := _snap
	_snap = false
	if not _silent and not _queue.is_empty():
		var role := String(_queue.pop_front())
		if not _built.has(role):
			SoundSynth.build(role)
			_built[role] = true
	_diff_combat(snapping)
	var screen := String(ctx.get("screen", ""))
	var drones := (ctx.get("drones", []) as Array).size()
	if not snapping and _seen.has("screen"):
		var was := String(_seen["screen"])
		if was == "" and screen != "":
			play("ui.open")
		elif was != "" and screen == "":
			play("ui.close")
		if drones > int(_seen.get("drones", 0)):
			play("story.gate")
	_seen["screen"] = screen
	_seen["drones"] = drones
	_targets = SoundMix.loop_targets(ctx)
	_bed = SoundData.bed_for(String(ctx.get("zone", "")), bool(ctx.get("inside", false)))
	_sync_loops(delta, snapping)


## Unplaced; the voice or -1.
func play(event: String) -> int:
	return _start(event, null)


## Placed rows use SoundMix.place(pos - listener); unplaced rows ignore pos.
func play_at(event: String, pos: Vector2) -> int:
	return _start(event, pos)


func ui(kind: String) -> void:
	if SoundData.UI_EVENTS.has(kind):
		play(String(SoundData.UI_EVENTS[kind]))


## The next sync jumps loops to their targets and plays no diff or screen
## event; until then a story signal plays nothing (a load or a new case is
## not news).
func snap() -> void:
	_snap = true


func report() -> String:
	var rain := 0.0
	if _targets.has("amb.rain"):
		rain = float(_targets["amb.rain"])
	elif _targets.has("amb.rain_in"):
		rain = float(_targets["amb.rain_in"])
	var played := {}
	for entry in log:
		played[String(entry[0])] = true
	var names: Array = played.keys()
	names.sort()
	return "bed=%s rain=%.2f voices=%d played=%s" % [_bed if _targets.has(_bed) else "", rain, ledger.busy(now_ms()), ",".join(names)]


func now_ms() -> int:
	return int(_clock_ms)


# --- internals ---------------------------------------------------------------

func _start(event: String, pos = null) -> int:
	if not SoundData.EVENTS.has(event):
		if not _warned.has(event):
			_warned[event] = true
			push_warning("AudioDirector: unknown event %s" % event)
		return -1
	var row: Dictionary = SoundData.EVENTS[event]
	var bus := String(row["bus"])
	var db := float(row["db"])
	if bool(row["placed"]) and pos != null:
		var listener: Vector2 = _listener
		if _combat != null:
			listener = _combat.get("player")["pos"]
		var at := SoundMix.place((pos as Vector2) - listener, _yaw)
		if not bool(at["audible"]):
			return -1
		db += float(at["db"])
		if bus == "SFX":
			bus = String(SoundData.LANES[int(at["lane"])][0])
	var n := int(_counts.get(event, 0))
	var v := SoundMix.variation(event, row, n)
	var role := String(row["streams"][int(v["variant"])])
	var pitch := float(v["pitch"])
	var stream: AudioStream = null if _silent else _stream(role)
	var length := _length(role, stream)
	var voice := ledger.claim(event, row, now_ms(), roundi(length * 1000.0 / maxf(pitch, 0.01)))
	if voice < 0:
		return -1
	_counts[event] = n + 1
	if not _silent and is_inside_tree() and stream != null and voice < _voices.size():
		var p: AudioStreamPlayer = _voices[voice]
		p.stop()
		p.stream = stream
		p.bus = bus
		p.volume_db = db
		p.pitch_scale = pitch
		p.play()
	log.append([event, voice, bus, db, pitch])
	while log.size() > SoundData.LOG_MAX:
		log.pop_front()
	return voice


## A story sting: held while a snap is pending (a new case's first beat and a
## load's story are not news). Combat signals always play.
func _emit(event: String, pos = null) -> void:
	if _snap:
		return
	_start(event, pos)


func _stream(role: String) -> AudioStream:
	if AssetTable.has("audio", role):
		return AssetTable.stream(role)
	if SoundSynth.has(role):
		_built[role] = true
		return SoundSynth.build(role)
	return null


## Seconds; a silent director never loads a file, so a file role counts as half a second.
func _length(role: String, stream: AudioStream) -> float:
	if stream != null:
		return stream.get_length()
	if SoundSynth.has(role):
		return float(SoundSynth.RECIPES[role]["seconds"])
	return 0.5


func _connect(sig: String, c: Callable) -> void:
	if _combat == null or not _combat.has_signal(sig):
		return
	_combat.connect(sig, c)
	_bound.append([sig, c])


func _unbind() -> void:
	if _combat != null and is_instance_valid(_combat):
		for pair in _bound:
			if _combat.is_connected(String(pair[0]), pair[1]):
				_combat.disconnect(String(pair[0]), pair[1])
	_bound = []
	_combat = null


func _watch(obj: Object, sig: String, c: Callable) -> void:
	if obj != null and obj.has_signal(sig):
		obj.connect(sig, c)


func _enemy_pos(id: String):
	if _combat == null:
		return null
	for e in _combat.get("enemies"):
		if String(e.get("id", "")) == id:
			return e["pos"]
	return null


func _diff_combat(snapping: bool) -> void:
	if _combat == null:
		return
	var p: Dictionary = _combat.get("player")
	var dash := int(p.get("dash_frames", 0))
	var weapon := String(p.get("weapon", ""))
	var action: Dictionary = p.get("action", {})
	var verb := String(action.get("verb", "")) if not action.is_empty() else ""
	var frame := int(action.get("frame", 0)) if not action.is_empty() else -1
	if not snapping and _seen.has("dash"):
		if int(_seen["dash"]) == 0 and dash > 0:
			play("clay.dash")
		if String(_seen["weapon"]) != weapon:
			play("clay.swap")
		if verb != "" and (int(_seen["frame"]) < 0 or frame < int(_seen["frame"]) or verb != String(_seen["verb"])):
			if SoundData.EVENTS.has("verb." + verb):
				play("verb." + verb)
	_seen["dash"] = dash
	_seen["weapon"] = weapon
	_seen["verb"] = verb
	_seen["frame"] = frame
	var now := {}
	for e in _combat.get("enemies"):
		var id := String(e.get("id", ""))
		var st := String(e.get("state", ""))
		now[id] = st
		if snapping or not _seen_states.has(id) or String(_seen_states[id]) == st:
			continue
		var role := String(e.get("role", ""))
		var kind := String(CombatData.ROLES.get(role, {}).get("kind", ""))
		for ev in ["state.%s.%s" % [st, role], "state.%s.%s" % [st, kind], "state.%s" % st]:
			if SoundData.EVENTS.has(ev):
				play_at(ev, e["pos"])
				break
	_seen_states = now


func _sync_loops(delta: float, snapping: bool) -> void:
	# New roles take a slot (none free: the quietest layer without a target gives its up).
	for role in _targets:
		if loops.has(role) or not SoundData.LOOPS.has(role):
			continue
		var slot := _loop_slots.find("")
		if slot < 0:
			var quiet := ""
			for r in loops:
				if _targets.has(r):
					continue
				if quiet == "" or float(loops[r]["gain"]) < float(loops[quiet]["gain"]):
					quiet = r
			if quiet == "":
				continue
			slot = int(loops[quiet]["slot"])
			_stop_loop(quiet)
		_loop_slots[slot] = role
		loops[role] = {"gain": 0.0, "target": 0.0, "slot": slot}
		if not _silent and slot < _loop_players.size():
			var pl: AudioStreamPlayer = _loop_players[slot]
			pl.stream = _stream(role)
			pl.bus = String(SoundData.LOOPS[role]["bus"])
			pl.volume_db = -80.0
			if is_inside_tree() and pl.stream != null:
				pl.play()
	for role in loops.keys():
		var l: Dictionary = loops[role]
		var target := float(_targets.get(role, 0.0))
		l["target"] = target
		if snapping:
			l["gain"] = target
		else:
			l["gain"] = SoundMix.fade(float(l["gain"]), target, delta, float(SoundData.LOOPS[role]["fade"]))
		if float(l["gain"]) <= 0.0 and target <= 0.0:
			_stop_loop(role)
			continue
		var slot := int(l["slot"])
		if not _silent and slot < _loop_players.size():
			(_loop_players[slot] as AudioStreamPlayer).volume_db = float(SoundData.LOOPS[role]["db"]) + linear_to_db(maxf(float(l["gain"]), 0.0001))


func _stop_loop(role: String) -> void:
	if not loops.has(role):
		return
	var slot := int(loops[role]["slot"])
	if slot >= 0 and slot < _loop_slots.size():
		_loop_slots[slot] = ""
	if not _silent and slot < _loop_players.size():
		var pl: AudioStreamPlayer = _loop_players[slot]
		pl.stop()
		pl.stream = null
	loops.erase(role)


# --- signal handlers: they only play -----------------------------------------

func _on_hit_landed(pos: Vector2, _dir: Vector2, kind: String, _lethal: bool) -> void:
	if SoundData.HIT_EVENTS.has(kind):
		_start(String(SoundData.HIT_EVENTS[kind]), pos)


func _on_shot_fired(who: String) -> void:
	if not SoundData.SHOT_EVENTS.has(who):
		return
	var pos = null
	var shots: Array = _combat.get("projectiles") if _combat != null else []
	if who == "enemy" and not shots.is_empty():
		pos = shots.back()["pos"]
	_start(String(SoundData.SHOT_EVENTS[who]), pos)


func _on_projectile_ended(pos: Vector2, _dir: Vector2, reason: String) -> void:
	if SoundData.PROJECTILE_EVENTS.has(reason):
		_start(String(SoundData.PROJECTILE_EVENTS[reason]), pos)


func _on_enemy_defeated(enemy_id: String, _xp: int, _credits: int) -> void:
	_start("enemy.down", _enemy_pos(enemy_id))


func _on_pickup_dropped(_id: String, _kind: String, pos: Vector2) -> void:
	_start("pickup.drop", pos)


func _on_pickup_collected(_id: String, _kind: String, _pos: Vector2, _healed: float) -> void:
	_start("pickup.collect")


func _on_player_died() -> void:
	_start("clay.down")


func _on_boss_started(_id: String) -> void:
	_start("boss.start")


func _on_boss_phase(_phase: int, _standing: int) -> void:
	_start("boss.phase")


func _on_boss_ended(_id: String, won: bool) -> void:
	if won:
		_start("boss.end")


func _on_shield_changed(enemy_id: String, on: bool) -> void:
	_start("shield.on" if on else "shield.off", _enemy_pos(enemy_id))

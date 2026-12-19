class_name CombatSystem
extends RefCounted
## Authoritative combat simulation in tile space. One call to step() is one
## 60 Hz physics frame. The 3D view reads player/enemies/projectiles and the
## signals below; it never decides an outcome.

signal impact(strength: float)
signal player_hurt(amount: float)
signal player_died
signal enemy_defeated(enemy_id: String, xp: int, credits: int)
signal shot_fired(owner: String)
## Positional events for effects and, later, audio (M1-7). Emitted once per
## damage application; never when i-frames absorb a hit.
## kind: "pulse" | "katana" (pos = the enemy) | "enemy_melee" | "enemy_shot" (pos = Clay).
## M3-7: "hack" (the Hack lands; pos = the target), "burn" (a burn tick; pos =
## the burning enemy), "turned" (a turned enemy's strike or shot; pos = the enemy struck).
signal hit_landed(pos: Vector2, dir: Vector2, kind: String, lethal: bool)
## reason: "wall" | "expired" | "hit".
signal projectile_ended(pos: Vector2, dir: Vector2, reason: String)
## A cell appeared (an enemy fell, or a fixture or quest placed one) (M1-15).
signal pickup_dropped(id: String, kind: String, pos: Vector2)
## Clay took it. healed is the hp actually gained (after the clamp to max hp).
signal pickup_collected(id: String, kind: String, pos: Vector2, healed: float)
## Clay ate (M4-12). healed is the hp actually gained, after the clamp to max hp.
signal meal_bought(vendor_id: String, price: int, healed: float)
## A level-up choice is waiting (M3-8): level is the level being chosen for,
## offer the perk ids. Emitted when pending_choices() goes from 0 to above 0,
## and again after a pick while another choice is still pending.
signal level_up_ready(level: int, offer: Array)
## The Aperture Warden's fight (M3-9): it started (the lock shut behind Clay).
signal boss_started(enemy_id: String)
## A pylon broke: phase = pylons destroyed (1..3), pylons_standing = 3 - phase.
signal boss_phase_changed(phase: int, pylons_standing: int)
## won = false when the fight was reset (death, load, leaving).
signal boss_ended(enemy_id: String, won: bool)
## A Hacker's shield went up on an ally, or came down (broken, timed out, its
## carrier gone) (M3-10). View only: the ring and the tether.
signal shield_changed(enemy_id: String, on: bool)

const DT := 1.0 / CombatData.FPS

var grid: WorldGrid
var player := {}
var enemies: Array = []
var projectiles: Array = []
var defeated: Array = []  # ledger of enemy ids, never cleared
var hitstop := 0
var frame := 0
var _next_projectile := 0
## Tuning (M1-13). Inputs like the stick: set only through set_tuning, kept
## across setup(), never saved.
var difficulty := CombatData.DIFFICULTY_DEFAULT
var health_steps := 0
## The region (M1-8): set by spawn_region, null on the slice street. Read for
## zone lookups and tiering only; the grid is still `grid`.
var region: Region = null
## Far idle enemies are skipped (see _dormant). Tests switch it off to prove it
## changes nothing.
var tiering := true
## Enemies stepped on the last tick (tests and timing only; never saved).
var last_stepped := 0
var _active_zones: Array = []
## Pickups on the ground (M1-15): [{"id", "kind", "pos": Vector2, "zone"}], in
## drop order. The id is the id of the enemy that dropped it.
var pickups: Array = []
## Drawn from the seeded stream as the last draw of a spawn; never saved.
var drop_salt := 0
## The space being simulated (M1-9): "" is the street (the region grid),
## anything else an interior id. Only WorldSpaces changes it, through enter_space.
var space := ""
## The run's seed (M3-8), read only by CombatData.perk_offer.
var seed_text := ""
## CombatData.player_stats(level_choices, health_steps) (M3-8). Read-only
## outside _recompute_stats; every derived number Clay has comes from here.
var stats := CombatData.player_stats([])
## The boss room (M3-9). boss_active: the fight is running (the lock is shut).
## boss_shields: pylon shield charges for the next start or reset; an input
## like tuning (the story's wrong accusation sets it), never saved.
var boss_active := false
var boss_shields := 0
var _lock_grid: WorldGrid = null  # the room grid whose lock this fight shut


func setup(world_grid: WorldGrid, spawn: Vector2, p_seed: String = "") -> void:
	grid = world_grid
	seed_text = p_seed
	player = new_player(spawn)
	_recompute_stats()
	player["hp"] = player["max_hp"]
	enemies.clear()
	projectiles.clear()
	defeated.clear()
	pickups = []
	drop_salt = 0
	hitstop = 0
	frame = 0
	space = ""
	if boss_active and _lock_grid != null:
		_lock_grid.set_rect_blocked(CombatData.BOSS["lock_rect"], false)
	boss_active = false


## The one way difficulty and the health option enter the simulation. Takes
## effect on the next step(). Unknown id -> default; steps clamp. A max-hp change
## keeps Clay's hp fraction (never below 1 unless he is already down).
func set_tuning(p_difficulty: String, p_health_steps: int) -> void:
	difficulty = p_difficulty if CombatData.is_difficulty(p_difficulty) else CombatData.DIFFICULTY_DEFAULT
	health_steps = clampi(p_health_steps, 0, CombatData.HEALTH_STEPS_MAX)
	if player.is_empty():
		return
	_recompute_stats()


## Sets stats, max hp and damage_taken_mult from the pick list and the health
## option (M3-8). When max hp moves, hp keeps its fraction (at least 1 unless
## Clay is already down), so neither a pick nor the setting is a free heal.
func _recompute_stats() -> void:
	stats = CombatData.player_stats(player.get("level_choices", []), health_steps)
	if player.is_empty():
		return
	player["damage_taken_mult"] = stats["damage_taken_mult"]
	var new_max: float = stats["max_hp"]
	var old_max := float(player.get("max_hp", new_max))
	if is_equal_approx(new_max, old_max):
		player["max_hp"] = new_max
		return
	player["max_hp"] = new_max
	if player["hp"] <= 0.0:
		player["hp"] = 0.0
	else:
		player["hp"] = clampf(float(player["hp"]) * new_max / old_max, 1.0, new_max)


## M4-15: getting back up from the downed screen. Raises hp to at least
## clampf(frac, 0.0, 1.0) * max_hp and never above max_hp; never lowers it.
## Nothing when there is no player. Called by main after a load made from the
## downed screen and by nothing else: never by step(), a load, or the bot.
func raise_hp_floor(frac: float) -> void:
	if player.is_empty():
		return
	player["hp"] = minf(float(player["max_hp"]), maxf(float(player["hp"]), clampf(frac, 0.0, 1.0) * float(player["max_hp"])))


# --- Levels and perks (M3-8) ---------------------------------------------------

## The one place xp and level change. Emits level_up_ready when a choice
## becomes pending.
func grant_xp(amount: int) -> void:
	var before := pending_choices()
	player["xp"] = int(player["xp"]) + amount
	player["level"] = CombatData.level_for_xp(player["xp"])
	if before == 0 and pending_choices() > 0:
		level_up_ready.emit(_choices().size() + 2, current_offer())


## Choices owed: one per level above 1, minus the picks made. 0 when nothing
## is left to offer.
func pending_choices() -> int:
	var n := maxi(0, int(player.get("level", 1)) - 1 - _choices().size())
	if n == 0 or CombatData.perk_offer(seed_text, _choices().size() + 2, _choices()).is_empty():
		return 0
	return n


## The perk ids on offer for the next pick, or [] when none is pending.
func current_offer() -> Array:
	if pending_choices() == 0:
		return []
	return CombatData.perk_offer(seed_text, _choices().size() + 2, _choices())


func _choices() -> Array:
	return player.get("level_choices", [])


## The pick input: 1..OFFER_SIZE takes that slot of current_offer(); anything
## else, or nothing pending, changes nothing.
func _apply_pick(slot: int) -> void:
	if slot <= 0 or pending_choices() == 0:
		return
	var offer := current_offer()
	if slot > offer.size():
		return
	_choices().append(String(offer[slot - 1]))
	_recompute_stats()
	if pending_choices() > 0:
		level_up_ready.emit(_choices().size() + 2, current_offer())


func attack_tokens() -> int:
	return int(CombatData.difficulty(difficulty)["attack_tokens"])


## The telegraph an enemy started with; the role's number if none was set.
static func windup_frames_of(e: Dictionary) -> int:
	if e.has("windup_frames"):
		return int(e["windup_frames"])
	return int(CombatData.ROLES.get(e.get("role", ""), {}).get("windup", 1))


static func new_player(spawn: Vector2) -> Dictionary:
	var P := CombatData.PLAYER
	return {
		"pos": spawn, "facing": Vector2(0, 1),
		"hp": P["max_hp"], "max_hp": P["max_hp"],
		"stamina": P["max_stamina"], "max_stamina": P["max_stamina"],
		"xp": 0, "credits": 0, "level": 1, "level_choices": [],  # M3-8: the only stored perk state
		"weapon": "pulse", "action": {}, "cooldowns": {},
		"dash_frames": 0, "dash_dir": Vector2.ZERO, "dash_cd": 0,
		"iframes": 0, "flash": 0, "damage_taken_mult": 1.0,
		# Sprint (M1-14), never saved.
		"sprinting": false,  # true on a tick Clay moved at sprint speed; the view reads this
		"sprint_wait": 0,  # frames left before stamina may refill
		"sprint_lock": false,  # ran dry: sprint stays off until the button is released
		"jam_until": 0,  # M3-10: a Hacker's bolt; no stamina refill and no sprint before this frame. Never saved.
	}


## The slice street (generation 1). Consumes rng in a fixed order: positions
## are identical for the same seed.
func spawn_roster(rng: RandomNumberGenerator, candidates: Array) -> void:
	var spots := _shuffled(rng, candidates)
	region = null
	enemies.clear()
	for i in CombatData.ROSTER.size():
		var role: String = CombatData.ROSTER[i]
		var cell: Vector2i = spots[i % spots.size()]
		enemies.append(_new_enemy("e%02d_%s" % [i, role], role, i, Iso.cell_center(cell), ""))
	drop_salt = int(rng.randi())  # the last draw: no position above moves (M1-15)


## Downtown (generation 2, M1-8): places every zone's roster. Consumes rng in a
## fixed order: zones in region order; per zone one Fisher-Yates shuffle of that
## zone's encounter sites, then roster entries take sites in order. Same seed,
## same region. Ids are "<zone>/e<NN>_<role>", NN counting inside the zone.
func spawn_region(rng: RandomNumberGenerator, p_region: Region) -> void:
	region = p_region
	enemies.clear()
	for zone_id in region.zone_ids():
		var spots := _shuffled(rng, region.sites("encounter_sites", zone_id))
		var n := 0
		var roster: Array = CombatData.ZONE_ROSTERS.get(zone_id, [])
		for s in roster.size():
			var site := Iso.cell_center(spots[s % spots.size()])
			var token: String = roster[s]
			if token == "swarm_pack":
				for off in _pack_offsets(site):
					enemies.append(_new_enemy("%s/e%02d_swarm" % [zone_id, n], "swarm", enemies.size(), site + off, zone_id))
					n += 1
			else:
				enemies.append(_new_enemy("%s/e%02d_%s" % [zone_id, n, token], token, enemies.size(), site, zone_id))
				n += 1
	drop_salt = int(rng.randi())  # the last draw: no position above moves (M1-15)


## A pack's offsets, mirrored if the plain shape would put a Swarm on a
## blocked point or inside the spawn clearance. No rng: same site, same shape.
func _pack_offsets(site: Vector2) -> Array:
	var spawn := Iso.cell_center(region.player_spawn())
	for m in CombatData.SWARM_PACK_MIRRORS:
		var offs: Array = []
		var fits := true
		for off in CombatData.SWARM_PACK_OFFSETS:
			var o: Vector2 = off * m
			var p := site + o
			if not region.grid.is_walkable_point(p, CombatData.ENEMY_RADIUS) or p.distance_to(spawn) < CombatData.SPAWN_CLEARANCE:
				fits = false
			offs.append(o)
		if fits:
			return offs
	return CombatData.SWARM_PACK_OFFSETS.duplicate()


static func _shuffled(rng: RandomNumberGenerator, items: Array) -> Array:
	var spots: Array = items.duplicate()
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = spots[i]
		spots[i] = spots[j]
		spots[j] = t
	return spots


## One enemy, the same shape on the slice and in the region. zone is "" on the slice.
static func _new_enemy(id: String, role: String, index: int, home: Vector2, zone: String) -> Dictionary:
	var R: Dictionary = CombatData.ROLES[role]
	return {
		"id": id, "role": role, "index": index, "zone": zone,
		"pos": home, "home": home, "facing": Vector2(0, 1),
		"hp": R["hp"], "max_hp": R["hp"], "alive": true, "rewarded": false,
		"aggro": false, "state": "idle", "state_frame": 0,
		"path": [], "repath_at": (index * 4) % CombatData.REPATH_FRAMES,
		"has_token": false, "attack_dir": Vector2(0, 1),
		"hit_this_attack": false, "leash": 0, "stagger_frames": 0, "flash": 0,
		"windup_frames": R["windup"],
		# Cyberdeck statuses (M3-7), countdowns in frames; saved only when non-zero.
		"stun": 0, "burn_ticks": 0, "burn_wait": 0, "turned": 0,
		# M3-10. A Hacker's shield on any enemy (never saved; "support_shield",
		# not "shield": the boss room's pylons count their shield charges there),
		# a support's casting, and the Stalker's one fade per attack.
		"support_shield": 0.0, "support_shield_until": 0,
		"cast_at": 0, "cast": "", "cast_on": "", "vanished_since_attack": true,
		"space": "",  # every roster enemy is on the street (M1-9); never saved, derived from the spawn
	}


# --- Frame step --------------------------------------------------------------

## input: {move: Vector2 (tile-space, length <= 1), attack: bool, dash: bool, swap: bool,
## sprint: bool (held), interact: bool, hack: bool (M3-7), pick: int (M3-8; 0 none, 1..3 a slot)}
func step(input: Dictionary) -> void:
	# A pick comes first (M3-8): before hit-stop and the dead check, so a
	# choice made on this tick shapes this tick.
	_apply_pick(int(input.get("pick", 0)))
	frame += 1
	if hitstop > 0:
		hitstop -= 1
		return
	if player["hp"] <= 0.0:
		return
	_step_player(input)
	_collect_pickups()
	_active_zones = region.active_zones(player["pos"]) if region != null and tiering and space == "" else []
	last_stepped = 0
	_step_boss_room()
	for e in enemies:
		_step_enemy(e)
	_step_projectiles()


## True when e is in the space being simulated (M1-9). An enemy elsewhere is
## not stepped, cannot be hit and is never auto-aimed at.
func _here(e: Dictionary) -> bool:
	return String(e.get("space", "")) == space


## Alive, here and in play (M3-9): a sealed add, and anything in the boss room
## while the fight is not running, cannot be hit, targeted or auto-aimed. For
## every street enemy this is alive and _here, as before.
func _hittable(e: Dictionary) -> bool:
	if not e["alive"] or not _here(e) or bool(e.get("sealed", false)):
		return false
	return boss_active or not is_room_enemy(e)


## Switches the simulated space (M1-9): the grid, and Clay to pos. Clears
## projectiles, ends his action, dash and sprint, keeps hp, stamina and xp.
## Walking through a door ends a chase: enemies of the space being left drop
## aggro, go back home and give up their attack token. Nothing heals and
## nothing respawns, so a door cannot be used to farm.
func enter_space(space_id: String, p_grid: WorldGrid, pos: Vector2) -> void:
	for e in enemies:
		if e["alive"] and _here(e):
			_release_token(e)
			e["aggro"] = false
			e["pos"] = e["home"]
			e["path"] = []
			e["leash"] = 0
			e["stagger_frames"] = 0
			_clear_statuses(e)
			_drop_support_shield(e)
			e["cast"] = ""
			_set_state(e, "idle")
	var room := String(CombatData.BOSS["interior"])
	if space == room:
		reset_boss()  # leaving the room (M3-9): the fight resets whole
	space = space_id
	grid = p_grid
	projectiles.clear()
	if space == room:
		reset_boss()  # entering it: a fresh fight, the lock open
	hitstop = 0
	var p := player
	p["pos"] = pos
	p["action"] = {}
	p["dash_frames"] = 0
	p["sprinting"] = false
	p["sprint_wait"] = 0


## Tiering (M1-8): an enemy whose home zone is not active and that is idle and
## calm is not stepped. Its idle branch only tests perception, which needs Clay
## within its aggro radius (11 tiles at most, inside the 18-tile active
## margin), so skipping it changes no outcome. Pursuing and returning enemies
## are always stepped, whatever zone they have reached.
func is_dormant(e: Dictionary) -> bool:
	return region != null and tiering and e["state"] == "idle" and not e["aggro"] \
		and not _active_zones.has(e["zone"])


func _step_player(input: Dictionary) -> void:
	var p := player
	var P := CombatData.PLAYER
	var D := CombatData.DASH
	var move: Vector2 = input.get("move", Vector2.ZERO)
	p["iframes"] = maxi(0, p["iframes"] - 1)
	p["dash_cd"] = maxi(0, p["dash_cd"] - 1)
	p["flash"] = maxi(0, p["flash"] - 1)
	for k in p["cooldowns"].keys():
		p["cooldowns"][k] = maxi(0, p["cooldowns"][k] - 1)
	p["sprint_wait"] = maxi(0, p["sprint_wait"] - 1)
	var held := bool(input.get("sprint", false))
	if not held:
		p["sprint_lock"] = false
	var was := bool(p["sprinting"])
	p["sprinting"] = false

	if input.get("swap", false) and p["action"].is_empty():
		p["weapon"] = "katana" if p["weapon"] == "pulse" else "pulse"

	if p["dash_frames"] > 0:
		p["pos"] = grid.move_and_slide(p["pos"], p["dash_dir"] * D["speed"] * DT, P["radius"])
		p["dash_frames"] -= 1
		if was:
			p["sprint_wait"] = CombatData.SPRINT["regen_delay"]
		return

	if input.get("dash", false) and p["dash_cd"] == 0 and p["stamina"] >= D["cost"] and p["action"].is_empty():
		var dir: Vector2 = move if move.length_squared() > 0.01 else p["facing"]
		p["dash_dir"] = dir.normalized()
		p["dash_frames"] = D["frames"]
		p["iframes"] = D["iframes"]
		p["dash_cd"] = int(stats["dash_cooldown"])
		p["stamina"] -= D["cost"]
		if was:
			p["sprint_wait"] = CombatData.SPRINT["regen_delay"]
		return

	# The Hack (M3-7): its own button, with either weapon out. No target, no cost.
	if input.get("hack", false) and hack_ready():
		var target = hack_target()
		if target != null:
			_start_action("cyberdeck", target)

	if input.get("attack", false) and p["action"].is_empty():
		_start_action(p["weapon"])

	var S := CombatData.SPRINT
	var speed: float = stats["speed"]
	var moving := move.length_squared() > 0.01
	if not p["action"].is_empty():
		speed *= P["action_move_factor"]
	else:
		if moving:
			p["facing"] = move.normalized()
		if held and moving and not p["sprint_lock"] and not is_jammed() and (was or p["stamina"] >= S["min_start"]):
			p["sprinting"] = true
			speed *= CombatData.sprint_mult()
			p["stamina"] = maxf(0.0, p["stamina"] - CombatData.sprint_drain() * DT)
			if p["stamina"] <= 0.0:
				p["sprint_lock"] = true
	if was and not p["sprinting"]:
		p["sprint_wait"] = S["regen_delay"]
	p["pos"] = grid.move_and_slide(p["pos"], move * speed * DT, P["radius"])

	if not p["action"].is_empty():
		_advance_action()
	if not p["sprinting"] and p["sprint_wait"] == 0 and not is_jammed():
		p["stamina"] = minf(p["max_stamina"], p["stamina"] + float(stats["stamina_regen"]) * DT)


## Input: {move, attack, dash, swap, sprint: bool (held, not just-pressed)}.
func is_sprinting() -> bool:
	return bool(player.get("sprinting", false))


func can_sprint() -> bool:
	return not bool(player.get("sprint_lock", false)) and not is_jammed() \
		and (bool(player.get("sprinting", false)) or float(player.get("stamina", 0.0)) >= CombatData.SPRINT["min_start"])


## True while a Hacker's bolt holds Clay (M3-10): no stamina refill, no sprint.
## Dash and the weapons still work on what stamina is left.
func is_jammed() -> bool:
	return frame < int(player.get("jam_until", 0))


## hack_at: the Hack's target (M3-7); the cast faces it and remembers its id.
func _start_action(verb: String, hack_at = null) -> bool:
	var p := player
	var V: Dictionary = CombatData.VERBS[verb]
	if int(p["cooldowns"].get(verb, 0)) > 0 or p["stamina"] < V["cost"]:
		return false
	p["stamina"] -= V["cost"]
	var dir: Vector2 = p["facing"]
	if verb == "pulse":
		var target = nearest_visible_enemy(V["auto_aim_range"])
		if target != null:
			dir = (target["pos"] - p["pos"]).normalized()
	elif verb == "cyberdeck" and hack_at != null:
		var d: Vector2 = hack_at["pos"] - p["pos"]
		if d.length_squared() > 0.0001:
			dir = d.normalized()
	p["facing"] = dir
	p["action"] = {"verb": verb, "frame": 0, "dir": dir, "hit_ids": []}
	if hack_at != null:
		p["action"]["target"] = String(hack_at["id"])
	return true


func _advance_action() -> void:
	var p := player
	var a: Dictionary = p["action"]
	var V: Dictionary = CombatData.VERBS[a["verb"]]
	a["frame"] += 1
	var f: int = a["frame"]
	var startup: int = V["startup"]
	var active_end: int = startup + int(V["active"])
	if a["verb"] == "pulse" and f == startup + 1:
		_spawn_projectile("player", p["pos"] + a["dir"] * 0.4, a["dir"],
			V["projectile_speed"], float(V["damage"]) * float(stats["pulse_damage_mult"]), V["projectile_frames"], V["projectile_radius"])
	elif a["verb"] == "katana" and f > startup and f <= active_end:
		_katana_contact(a, V)
	elif a["verb"] == "cyberdeck" and f == startup + 1:
		_land_hack(a, V)
	if f >= active_end + int(V["recovery"]):
		p["cooldowns"][a["verb"]] = V["cooldown"]
		p["action"] = {}


func is_katana_active() -> bool:
	var a: Dictionary = player.get("action", {})
	if a.is_empty() or a["verb"] != "katana":
		return false
	var V: Dictionary = CombatData.VERBS["katana"]
	return a["frame"] > V["startup"] and a["frame"] <= V["startup"] + V["active"]


func _katana_contact(a: Dictionary, V: Dictionary) -> void:
	var p := player
	for e in enemies:
		if not _hittable(e) or a["hit_ids"].has(e["id"]):
			continue
		var d: Vector2 = e["pos"] - p["pos"]
		if d.length() - (radius_of(e) - CombatData.ENEMY_RADIUS) > V["reach"]:
			continue
		if d.length() > 0.4 and rad_to_deg(absf(a["dir"].angle_to(d))) > V["arc_deg"] * 0.5:
			continue
		a["hit_ids"].append(e["id"])  # each swing hits each target once
		var soaked := _damage_enemy(e, float(V["damage"]) * float(stats["katana_damage_mult"]))
		hit_landed.emit(e["pos"], a["dir"], "katana", not e["alive"])
		if e["alive"] and not soaked and not bool(CombatData.ROLES[e["role"]].get("immovable", false)):
			e["pos"] = grid.move_and_slide(e["pos"], d.normalized() * V["knockback"], CombatData.ENEMY_RADIUS)
			_stagger(e, V["stagger"])
		hitstop = mini(CombatData.HITSTOP_MAX, V["hitstop"])
		impact.emit(0.6)


## Pulse auto-aim. Prefers an enemy that is not turned (M3-7) and can be hurt
## (M3-9: the guarded Warden); those only when nothing else is in range.
func nearest_visible_enemy(max_range: float):
	var best = null
	var best_d := max_range
	var fallback = null
	var fallback_d := max_range
	for e in enemies:
		if not _hittable(e) or e["state"] == "vanish":  # M3-10: the aim loses a faded Stalker
			continue
		var d: float = player["pos"].distance_to(e["pos"])
		if is_turned(e) or guard_mult(e) == 0.0:
			if d <= fallback_d and grid.line_of_sight(player["pos"], e["pos"]):
				fallback = e
				fallback_d = d
		elif d <= best_d and grid.line_of_sight(player["pos"], e["pos"]):
			best = e
			best_d = d
	return best if best != null else fallback


# --- The Cyberdeck (M3-7) -------------------------------------------------------

## True when a Hack press would start a cast (given a target): no action, not
## dashing, off cooldown, enough stamina.
func hack_ready() -> bool:
	var p := player
	if p.is_empty() or p["hp"] <= 0.0:
		return false
	var V: Dictionary = CombatData.VERBS["cyberdeck"]
	return p["action"].is_empty() and int(p["dash_frames"]) == 0 \
		and int(p["cooldowns"].get("cyberdeck", 0)) == 0 and float(p["stamina"]) >= float(V["cost"])


## The enemy a Hack pressed now would hit, or null. Among living, not-turned
## enemies here within range and line of sight: the nearest one in "windup";
## if none is winding up, the nearest. Ties go to the lower index. The bot and
## the HUD ask this same function.
func hack_target():
	var reach: float = CombatData.VERBS["cyberdeck"]["range"]
	var near = null
	var near_d := INF
	var wind = null
	var wind_d := INF
	for e in enemies:
		if not _hittable(e) or is_turned(e):
			continue
		var d: float = player["pos"].distance_to(e["pos"])
		if d > reach or not grid.line_of_sight(player["pos"], e["pos"]):
			continue
		if d < near_d:
			near = e
			near_d = d
		if e["state"] == "windup" and d < wind_d:
			wind = e
			wind_d = d
	return wind if wind != null else near


static func is_turned(e: Dictionary) -> bool:
	return int(e.get("turned", 0)) > 0


## The cast's hit frame: the target, looked up by id, must still be alive, here,
## within range x 1.2 and in sight, or the cast fizzles.
func _land_hack(a: Dictionary, V: Dictionary) -> void:
	var id := String(a.get("target", ""))
	for e in enemies:
		if e["id"] != id:
			continue
		if _hittable(e) and player["pos"].distance_to(e["pos"]) <= float(V["range"]) * 1.2 \
				and grid.line_of_sight(player["pos"], e["pos"]):
			_apply_hack(e)
		return


## Damage, then stun and burn; a weak enemy (or a Swarm) is turned instead of
## stunned. Whether it turns is decided from its state before this hit.
func _apply_hack(e: Dictionary) -> void:
	if not e["alive"]:
		return
	var R: Dictionary = CombatData.ROLES[e["role"]]
	var S := CombatData.STATUS
	var will_turn := CombatData.hack_turns(R, String(e["role"]), float(e["hp"]), float(e["max_hp"]))
	var dir: Vector2 = e["pos"] - player["pos"]
	dir = dir.normalized() if dir.length_squared() > 0.0001 else player["facing"]
	_damage_enemy(e, float(CombatData.VERBS["cyberdeck"]["damage"]))
	hit_landed.emit(e["pos"], dir, "hack", not e["alive"])
	if not e["alive"]:
		return
	e["aggro"] = true  # any strike wakes it
	# M3-9: a pylon ignores stun; the Warden ignores it while its stun_guard runs.
	if R["kind"] != "static" and int(e.get("stun_guard", 0)) == 0:
		e["stun"] = maxi(int(e.get("stun", 0)), CombatData.hack_stun_frames(R))
		_stagger(e, int(e["stun"]))
	e["burn_ticks"] = int(S["burn"]["ticks"])  # refresh, never add
	e["burn_wait"] = int(S["burn"]["interval"])
	if will_turn:
		e["turned"] = int(S["turn"]["frames"])  # refresh, never add
		e["stun"] = 0
		e["stagger_frames"] = 0
		e["path"] = []
		_set_state(e, "pursue")


## Counts the statuses down; called first in _step_enemy. Burn damage does not
## stagger. When turning ends the enemy hunts Clay again.
func _step_statuses(e: Dictionary) -> void:
	if int(e.get("stun", 0)) > 0:
		e["stun"] -= 1
	if int(e.get("turned", 0)) > 0:
		e["turned"] -= 1
		if e["turned"] == 0:
			e["aggro"] = true
			e["path"] = []
			_set_state(e, "pursue")
	if int(e.get("burn_ticks", 0)) > 0:
		e["burn_wait"] -= 1
		if e["burn_wait"] <= 0:
			var B: Dictionary = CombatData.STATUS["burn"]
			e["burn_ticks"] -= 1
			e["burn_wait"] = int(B["interval"]) if e["burn_ticks"] > 0 else 0
			var flash: int = e["flash"]
			_damage_enemy(e, float(B["damage"]))
			e["flash"] = flash  # a burn tick does not flash white: the glitch bands show it
			hit_landed.emit(e["pos"], e["facing"], "burn", not e["alive"])


func _clear_statuses(e: Dictionary) -> void:
	e["stun"] = 0
	e["burn_ticks"] = 0
	e["burn_wait"] = 0
	e["turned"] = 0


## A turned enemy's target: the nearest living enemy here that is not e, not
## turned and not a calm passive role, within seek_range and in its sight.
## Ties to the lower index. No RNG.
func _turned_target(e: Dictionary):
	var seek: float = CombatData.STATUS["turn"]["seek_range"]
	var best = null
	var best_d := INF
	for o in enemies:
		if is_same(o, e) or not _hittable(o) or is_turned(o):
			continue
		if bool(CombatData.ROLES[o["role"]]["passive"]) and not o["aggro"]:
			continue
		var d: float = e["pos"].distance_to(o["pos"])
		if d <= seek and d < best_d and grid.line_of_sight(e["pos"], o["pos"]):
			best = o
			best_d = d
	return best


# --- Enemies ------------------------------------------------------------------

func _step_enemy(e: Dictionary) -> void:
	if not e["alive"] or not _here(e) or bool(e.get("sealed", false)):
		return
	_step_statuses(e)
	if not e["alive"]:
		return  # burned out (M3-7)
	e["state_frame"] += 1
	e["flash"] = maxi(0, e["flash"] - 1)
	match String(CombatData.ROLES[e["role"]]["kind"]):
		"static":
			return  # a pylon only stands (M3-9)
		"boss":
			last_stepped += 1
			_step_boss(e)
			return
	if float(e.get("support_shield", 0.0)) > 0.0 and frame >= int(e.get("support_shield_until", 0)):
		_drop_support_shield(e)  # M3-10: a shield drops by itself
	if is_dormant(e):
		return  # the counters above still run, so a dormant tick equals an idle one
	last_stepped += 1
	var R: Dictionary = CombatData.ROLES[e["role"]]
	# A turned enemy (M3-7) aims at another enemy; with none in sight it holds.
	var turned := is_turned(e)
	var foe = _turned_target(e) if turned else null
	var aim: Vector2 = player["pos"]
	if turned:
		aim = foe["pos"] if foe != null else e["pos"]
	var to_p: Vector2 = aim - e["pos"]
	var dist := to_p.length()
	var los := grid.line_of_sight(e["pos"], aim)

	match e["state"]:
		"idle":
			if turned:
				_set_state(e, "pursue")
			elif _perceives(e, R, dist, los):
				e["aggro"] = true
				_set_state(e, "pursue")
		"pursue":
			if turned and foe == null:
				return  # stands still, facing where it faced
			_pursue(e, R, to_p, dist, los, aim)
		"windup":
			# Fair telegraph: the aim can only drift slowly during windup.
			if not turned or foe != null:
				var max_turn: float = R["turn_rate"] * DT * 0.25
				var ang: float = e["attack_dir"].angle_to(to_p)
				e["attack_dir"] = e["attack_dir"].rotated(clampf(ang, -max_turn, max_turn))
			e["facing"] = e["attack_dir"]
			if e["state_frame"] >= windup_frames_of(e):
				_set_state(e, "attack")
				e["hit_this_attack"] = false
				if R["kind"] == "ranged" or (R["kind"] == "support" and e["cast"] == "jam"):
					_spawn_projectile("turned" if turned else "enemy", e["pos"] + e["attack_dir"] * 0.4, e["attack_dir"],
						R["projectile_speed"], R["damage"], R["projectile_frames"], 0.25, String(e["id"]) if turned else "")
					if R["kind"] == "support" and not turned:
						projectiles.back()["effect"] = "jam"  # M3-10
				elif R["kind"] == "support" and e["cast"] == "shield":
					_land_shield(e)
		"attack":
			if turned:
				if R["kind"] == "melee" and foe != null and not e["hit_this_attack"] and _in_melee_arc(e, R, to_p, dist):
					_damage_enemy(foe, R["damage"])
					hit_landed.emit(foe["pos"], e["attack_dir"], "turned", not foe["alive"])
					e["hit_this_attack"] = true
			elif R["kind"] == "melee" and not e["hit_this_attack"] and _in_melee_arc(e, R, to_p, dist):
				if _hurt_player(R["damage"]):
					hit_landed.emit(player["pos"], e["attack_dir"], "enemy_melee", player["hp"] <= 0.0)
					e["hit_this_attack"] = true
			if e["state_frame"] >= R["active"]:
				_set_state(e, "recover")
		"recover":
			if e["state_frame"] >= R["recover"]:
				_release_token(e)
				if R["kind"] == "support":
					e["cast_at"] = frame + int(CombatData.SUPPORT["cast_cooldown"])  # M3-10
					e["cast"] = ""
				if bool(R.get("stalks", false)) and not e["vanished_since_attack"]:
					e["vanished_since_attack"] = true  # M3-10: once per attack
					_set_state(e, "vanish")
				else:
					_set_state(e, "pursue")
		"vanish":
			# M3-10: faded, it backs off and cannot attack; then it hunts again.
			if dist < float(CombatData.STALK["vanish_retreat"]) and dist > 0.01:
				_move_enemy(e, R, -to_p.normalized() * float(CombatData.STALK["vanish_speed_mult"]))
			if e["state_frame"] >= int(CombatData.STALK["vanish_frames"]):
				e["path"] = []
				_set_state(e, "pursue")
		"stagger":
			if e["state_frame"] >= e["stagger_frames"]:
				_set_state(e, "pursue")
		"return":
			if turned:
				_set_state(e, "pursue")  # no leash while turned
				return
			_move_along_path(e, R, e["home"])
			if e["pos"].distance_to(e["home"]) < 0.3:
				e["aggro"] = false
				_set_state(e, "idle")


func _perceives(e: Dictionary, R: Dictionary, dist: float, los: bool) -> bool:
	if R["passive"]:
		return e["aggro"]  # only once struck
	return dist <= R["aggro"] and los  # radius AND line of sight, no x-ray


## aim: where it is heading (Clay, or a turned enemy's target).
func _pursue(e: Dictionary, R: Dictionary, to_p: Vector2, dist: float, los: bool, aim: Vector2) -> void:
	var leash_range: float = maxf(R["aggro"], 6.0) * 2.0
	e["leash"] = e["leash"] + 1 if (dist > leash_range and not los and not is_turned(e)) else 0
	if e["leash"] > CombatData.LEASH_FRAMES:
		e["leash"] = 0
		_set_state(e, "return")
		return
	var in_range: bool = dist <= R["range"] and los
	var support: bool = R["kind"] == "support"
	if support:
		# M3-10: a shield costs no token (it is not an attack on Clay); a jam does.
		if frame >= int(e["cast_at"]) and e["state_frame"] >= CombatData.MIN_DWELL:
			var ally = shield_target(e)
			if ally != null:
				_start_windup(e, (ally["pos"] - e["pos"]).normalized() if ally["pos"] != e["pos"] else e["facing"])
				e["cast"] = "shield"
				e["cast_on"] = String(ally["id"])
				return
			if in_range and _take_token(e):
				_start_windup(e, to_p.normalized())
				e["cast"] = "jam"
				return
	elif in_range and e["state_frame"] >= CombatData.MIN_DWELL and _take_token(e):
		_start_windup(e, to_p.normalized())
		return
	var dir := Vector2.ZERO
	var flank = _flank_dir(e, R, to_p, dist, los)
	if (R["kind"] == "ranged" or support) and los and dist < float(R["preferred"]) - 1.5:
		dir = -to_p.normalized()
	elif in_range:
		dir = Vector2.ZERO  # in range but no token: hold, don't crowd
	elif flank != null:
		dir = flank
	elif dist <= CombatData.DIRECT_STEER_RANGE and los:
		dir = to_p.normalized()
	else:
		_move_along_path(e, R, aim)
		e["facing"] = to_p.normalized() if dist > 0.01 else e["facing"]
		return
	_move_enemy(e, R, dir)
	if dist > 0.01:
		e["facing"] = to_p.normalized()


func _start_windup(e: Dictionary, dir: Vector2) -> void:
	e["attack_dir"] = dir
	e["facing"] = dir
	e["windup_frames"] = CombatData.windup_for(e["role"], difficulty)
	e["vanished_since_attack"] = false  # M3-10: a Stalker may fade again after this attack
	_set_state(e, "windup")


## The Stalker's flank (M3-10), or null to steer as any melee enemy. While it
## sees Clay from in front of him and within STALK.flank_from, it circles him
## at about flank_until, the short way round toward his back, until it is
## behind him; then it closes. It closes at once when the point flank_back
## behind him is not walkable (a wall at his back), and after flank_frames of
## one approach (so a player who keeps turning still gets a fight).
func _flank_dir(e: Dictionary, R: Dictionary, to_p: Vector2, dist: float, los: bool):
	if not bool(R.get("stalks", false)) or not los or is_turned(e) or dist < 0.01:
		return null
	var S := CombatData.STALK
	if dist > float(S["flank_from"]) or e["state_frame"] > int(S["flank_frames"]):
		return null
	var facing: Vector2 = player["facing"]
	if facing.length_squared() < 0.0001:
		return null
	facing = facing.normalized()
	var back: Vector2 = player["pos"] - facing * float(S["flank_back"])
	if not grid.is_walkable_point(back, CombatData.ENEMY_RADIUS):
		return null
	var rel: Vector2 = -to_p / dist  # from Clay to the Stalker, unit
	if rel.dot(facing) < -0.3:
		return null  # behind him: close in
	var perp := Vector2(-rel.y, rel.x)
	var side := 1.0 if perp.dot(facing) <= 0.0 else -1.0
	var radial := clampf(float(S["flank_until"]) + 0.4 - dist, -1.0, 1.0)
	return (perp * side + rel * radial).normalized()


func _move_along_path(e: Dictionary, R: Dictionary, goal: Vector2) -> void:
	if frame >= e["repath_at"] or e["path"].is_empty():
		e["path"] = grid.find_path(e["pos"], goal)
		e["repath_at"] = frame + CombatData.REPATH_FRAMES
	if e["path"].is_empty():
		return
	var target: Vector2 = e["path"][0]
	if e["pos"].distance_to(target) < 0.15:
		e["path"].pop_front()
		if e["path"].is_empty():
			return
		target = e["path"][0]
	_move_enemy(e, R, (target - e["pos"]).normalized())


func _move_enemy(e: Dictionary, R: Dictionary, dir: Vector2) -> void:
	# Light separation so swarms don't stack on one tile.
	var sep := Vector2.ZERO
	for o in enemies:
		if is_same(o, e) or not o["alive"] or not _here(o) or bool(o.get("sealed", false)):
			continue
		var d: Vector2 = e["pos"] - o["pos"]
		if d.length() < 0.6 and d.length() > 0.001:
			sep += d.normalized() * (0.6 - d.length())
	var v: Vector2 = dir * R["speed"] * DT + sep * 0.1
	if v.length_squared() < 0.000001:
		return
	var before: Vector2 = e["pos"]
	e["pos"] = grid.move_and_slide(before, v, CombatData.ENEMY_RADIUS)
	if e["pos"] == before and dir != Vector2.ZERO:
		e["repath_at"] = frame + 1  # blocked: repath immediately


func _in_melee_arc(e: Dictionary, R: Dictionary, to_p: Vector2, dist: float) -> bool:
	if dist > R["range"] + 0.3:
		return false
	return dist < 0.4 or rad_to_deg(absf(e["attack_dir"].angle_to(to_p))) <= R["arc_deg"] * 0.5


func _set_state(e: Dictionary, s: String) -> void:
	e["state"] = s
	e["state_frame"] = 0


func _take_token(e: Dictionary) -> bool:
	if is_turned(e):
		return true  # tokens ration pressure on Clay; a turned enemy is not pressing him (M3-7)
	if e["has_token"]:
		return true
	if tokens_in_use() >= attack_tokens():
		return false
	e["has_token"] = true
	return true


func _release_token(e: Dictionary) -> void:
	e["has_token"] = false


func tokens_in_use() -> int:
	var n := 0
	for o in enemies:
		if o["alive"] and o["has_token"]:
			n += 1
	return n


## A shorter stagger never cuts a longer one short (M3-7).
func _stagger(e: Dictionary, frames: int) -> void:
	_release_token(e)  # interrupts a windup or attack
	var remaining := 0
	if e["state"] == "stagger":
		remaining = maxi(0, int(e["stagger_frames"]) - int(e["state_frame"]))
	e["stagger_frames"] = maxi(frames, remaining)
	_set_state(e, "stagger")


# --- The Hacker's shield (M3-10) ------------------------------------------------

## The ally a Hacker would shield now, or null: alive, aggro, here, not a
## support, not the boss or a pylon, no shield, within SUPPORT.shield_range
## with line of sight. The nearest; ties to the lower index. None while the
## Hacker is turned.
func shield_target(e: Dictionary):
	if is_turned(e):
		return null
	var reach: float = CombatData.SUPPORT["shield_range"]
	var best = null
	var best_d := INF
	for o in enemies:
		if is_same(o, e) or not _hittable(o) or not o["aggro"] or is_turned(o):
			continue
		var kind := String(CombatData.ROLES[o["role"]]["kind"])
		if kind in ["support", "boss", "static"] or float(o["support_shield"]) > 0.0:
			continue
		var d: float = e["pos"].distance_to(o["pos"])
		if d <= reach and d < best_d and grid.line_of_sight(e["pos"], o["pos"]):
			best = o
			best_d = d
	return best


## The end of a shield cast: the ally, if still alive and bare, is shielded.
func _land_shield(e: Dictionary) -> void:
	for o in enemies:
		if String(o["id"]) != String(e["cast_on"]):
			continue
		if o["alive"] and _here(o) and float(o["support_shield"]) <= 0.0:
			o["support_shield"] = float(CombatData.SUPPORT["shield_hp"])  # set, never added to
			o["support_shield_until"] = frame + int(CombatData.SUPPORT["shield_frames"])
			shield_changed.emit(String(o["id"]), true)
		return


func _drop_support_shield(e: Dictionary) -> void:
	if float(e.get("support_shield", 0.0)) <= 0.0:
		return
	e["support_shield"] = 0.0
	e["support_shield_until"] = 0
	shield_changed.emit(String(e["id"]), false)


## The current support shield of e (0 when none). Tests, view and bot read this.
static func shield_of(e: Dictionary) -> float:
	return float(e.get("support_shield", 0.0))


## Returns true when a Hacker's shield (M3-10) took the whole hit: the caller
## then does not stagger or push it back. Every other hit returns false.
func _damage_enemy(e: Dictionary, amount: float) -> bool:
	if not e["alive"]:
		return false
	var R: Dictionary = CombatData.ROLES[e["role"]]
	var in_room := is_room_enemy(e)
	if in_room:
		# M3-9: sealed adds and a room whose fight is not running take nothing;
		# a shield charge is a layer, not a pool; the Warden's guard scales.
		if bool(e.get("sealed", false)) or not boss_active:
			return false
		if int(e.get("shield", 0)) > 0:
			e["shield_hp"] = float(e["shield_hp"]) - amount
			if e["shield_hp"] <= 0.0:
				e["shield"] = int(e["shield"]) - 1
				e["shield_hp"] = float(CombatData.BOSS["shield_hp"])
			e["flash"] = 6
			return false
		if bool(R.get("boss", false)):
			amount *= guard_mult(e)
			if amount <= 0.0:
				e["deflect"] = 8
				return false
	var shield := float(e.get("support_shield", 0.0))
	if shield > 0.0:
		var soak := minf(shield, amount)
		e["support_shield"] = shield - soak
		amount -= soak
		if e["support_shield"] <= 0.0:
			e["support_shield"] = 0.0
			e["support_shield_until"] = 0
			shield_changed.emit(String(e["id"]), false)
		if amount <= 0.0:
			e["flash"] = 6
			if R["passive"] and not e["aggro"]:
				e["aggro"] = true
				_set_state(e, "pursue")
			return true
	if R["passive"] and not e["aggro"]:
		e["aggro"] = true
		if R["kind"] != "static":
			_set_state(e, "pursue")
	e["hp"] = maxf(0.0, e["hp"] - amount)
	e["flash"] = 6
	if e["hp"] <= 0.0:
		if not in_room:
			_defeat(e)
		elif bool(R.get("boss", false)):
			_finish_boss(e)
		else:
			# Provisional (M3-9): dead, no reward, no ledger until the Warden falls.
			e["alive"] = false
			_set_state(e, "defeated")
			_release_token(e)
			if R["kind"] == "static":
				_on_pylon_broken(e)
	return false


func _defeat(e: Dictionary) -> void:
	_drop_support_shield(e)
	e["alive"] = false
	e["state"] = "defeated"
	_release_token(e)
	if not defeated.has(e["id"]):
		defeated.append(e["id"])
	if e["rewarded"]:
		return
	e["rewarded"] = true  # rewards apply exactly once
	var R: Dictionary = CombatData.ROLES[e["role"]]
	var credits := roundi(float(R["credits"]) * float(stats["credits_mult"]))
	player["credits"] += credits
	grant_xp(int(R["xp"]))
	enemy_defeated.emit(e["id"], int(R["xp"]), credits)
	var kind := CombatData.drop_for(drop_salt, e["id"], e["role"])
	if kind != "":
		drop_pickup(e["id"], kind, _drop_pos(e))


# --- The boss room (M3-9) --------------------------------------------------------

## True for the room's eight enemies (their zone is the interior's id).
static func is_room_enemy(e: Dictionary) -> bool:
	return String(e.get("zone", "")) == String(CombatData.BOSS["interior"])


## The enemy's body radius for hit tests: the role's "radius", else ENEMY_RADIUS.
static func radius_of(e: Dictionary) -> float:
	return float(CombatData.ROLES.get(e.get("role", ""), {}).get("radius", CombatData.ENEMY_RADIUS))


## Appends the room's eight enemies after spawn_region (Region.spawn_world).
## Consumes no rng: the street of every seed is unchanged.
func spawn_boss_room() -> void:
	var B := CombatData.BOSS
	var room := String(B["interior"])
	var rows: Array = [["warden", B["warden_pos"], -1]]
	for pos in B["pylon_pos"]:
		rows.append(["pylon", pos, -1])
	for wave in B["adds"].size():
		for add in B["adds"][wave]:
			rows.append([String(add[0]), add[1], wave])
	for i in rows.size():
		var row: Array = rows[i]
		var e := _new_enemy("%s/e%02d_%s" % [room, i, row[0]], String(row[0]), enemies.size(), row[1], room)
		e["space"] = room
		e["wave"] = int(row[2])  # -1: the Warden and the pylons; else the pylon break that releases it
		_reset_room_enemy(e)
		enemies.append(e)


## Spawn state of one room enemy (also the reset).
func _reset_room_enemy(e: Dictionary) -> void:
	var R: Dictionary = CombatData.ROLES[e["role"]]
	e["hp"] = R["hp"]
	e["alive"] = true
	e["rewarded"] = false
	e["pos"] = e["home"]
	e["facing"] = Vector2(0, 1)
	e["aggro"] = false
	e["path"] = []
	e["has_token"] = false
	e["attack_dir"] = Vector2(0, 1)
	e["hit_this_attack"] = false
	e["leash"] = 0
	e["stagger_frames"] = 0
	e["flash"] = 0
	e["windup_frames"] = R["windup"]
	_clear_statuses(e)
	_set_state(e, "idle")
	e["sealed"] = int(e.get("wave", -1)) >= 0
	if e["role"] == "pylon":
		e["shield"] = 0
		e["shield_hp"] = 0.0
	if e["role"] == "warden":
		e["attack"] = ""
		e["cycle"] = 0
		e["wait"] = 0
		e["deflect"] = 0
		e["stun_guard"] = 0


func _room_enemies() -> Array:
	var out: Array = []
	for e in enemies:
		if is_room_enemy(e):
			out.append(e)
	return out


func warden() -> Variant:
	for e in enemies:
		if e["id"] == CombatData.BOSS_WARDEN_ID:
			return e
	return null


func set_boss_shields(n: int) -> void:
	boss_shields = clampi(n, 0, 3)


func boss_defeated() -> bool:
	return defeated.has(CombatData.BOSS_WARDEN_ID)


func pylons_standing() -> int:
	var n := 0
	for e in enemies:
		if e["role"] == "pylon" and e["alive"] and is_room_enemy(e):
			n += 1
	return n


## Pylons destroyed, 0..3.
func boss_phase() -> int:
	return clampi(3 - pylons_standing(), 0, 3)


## The Warden's damage multiplier from the pylons standing; 1.0 for anything else.
func guard_mult(e: Dictionary) -> float:
	if not bool(CombatData.ROLES.get(e.get("role", ""), {}).get("boss", false)):
		return 1.0
	var G: Array = CombatData.BOSS["guard"]
	return float(G[clampi(pylons_standing(), 0, G.size() - 1)])


## The start trigger: in the room, Warden alive, Clay north of the lock.
func _step_boss_room() -> void:
	if boss_active or space != String(CombatData.BOSS["interior"]):
		return
	var w = warden()
	if w == null or not w["alive"] or boss_defeated():
		return
	if float(player["pos"].y) < float(CombatData.BOSS["trigger_y"]):
		start_boss_fight()


func start_boss_fight() -> void:
	var w = warden()
	if boss_active or w == null or not w["alive"]:
		return
	var B := CombatData.BOSS
	boss_active = true
	if space == String(B["interior"]):
		_lock_grid = grid
	if _lock_grid != null:
		_lock_grid.set_rect_blocked(B["lock_rect"], true)
	for e in _room_enemies():
		if e["role"] == "pylon":
			e["shield"] = boss_shields
			e["shield_hp"] = float(B["shield_hp"]) if boss_shields > 0 else 0.0
	w["aggro"] = true
	w["wait"] = int(B["opening_frames"])
	_set_state(w, "pursue")
	boss_started.emit(String(w["id"]))


## Full reset unless the Warden is in the ledger: every room enemy back to its
## spawn state, the lock open, room projectiles gone. Emits boss_ended(false)
## when a fight was running.
func reset_boss() -> void:
	var was := boss_active
	boss_active = false
	if _lock_grid != null:
		_lock_grid.set_rect_blocked(CombatData.BOSS["lock_rect"], false)
	if space == String(CombatData.BOSS["interior"]) and grid != null:
		grid.set_rect_blocked(CombatData.BOSS["lock_rect"], false)
	if boss_defeated():
		return
	for e in _room_enemies():
		_reset_room_enemy(e)
	if space == String(CombatData.BOSS["interior"]):
		projectiles.clear()
	if was:
		boss_ended.emit(CombatData.BOSS_WARDEN_ID, false)


## The Warden's loop. Reuses the enemy state names so the view's rules hold;
## never takes an attack token; a fixed cycle, no RNG.
func _step_boss(e: Dictionary) -> void:
	var B := CombatData.BOSS
	e["deflect"] = maxi(0, int(e.get("deflect", 0)) - 1)
	e["stun_guard"] = maxi(0, int(e.get("stun_guard", 0)) - 1)
	var R: Dictionary = CombatData.ROLES[e["role"]]
	var to_p: Vector2 = player["pos"] - e["pos"]
	match String(e["state"]):
		"idle":
			return
		"pursue":
			if int(e["wait"]) > 0:
				e["wait"] = int(e["wait"]) - 1
				return
			var pattern: Array = B["patterns"][boss_phase()]
			var attack := String(pattern[int(e["cycle"]) % pattern.size()])
			e["cycle"] = int(e["cycle"]) + 1
			if attack == "nova" and to_p.length() > float(B["nova_skip_range"]):
				attack = "bolt"  # a wasted nova would be free damage time and teaches nothing
			e["attack"] = attack
			if to_p.length_squared() > 0.0001:
				e["attack_dir"] = to_p.normalized()
			e["facing"] = e["attack_dir"]
			e["windup_frames"] = CombatData.boss_windup(attack, difficulty)
			_set_state(e, "windup")
		"windup":
			if String(e["attack"]) != "nova":
				var max_turn: float = R["turn_rate"] * DT * 0.25
				var ang: float = e["attack_dir"].angle_to(to_p)
				e["attack_dir"] = e["attack_dir"].rotated(clampf(ang, -max_turn, max_turn))
				e["facing"] = e["attack_dir"]
			if e["state_frame"] >= int(e["windup_frames"]):
				_set_state(e, "attack")
				e["hit_this_attack"] = false
				_boss_fire(e, String(e["attack"]))
		"attack":
			var A: Dictionary = B["attacks"][e["attack"]]
			if String(e["attack"]) == "nova" and not e["hit_this_attack"] \
					and to_p.length() <= float(A["radius"]) + float(CombatData.PLAYER["radius"]):
				if _hurt_player(float(A["damage"])):
					e["hit_this_attack"] = true
					var away := to_p.normalized() if to_p.length_squared() > 0.0001 else Vector2(0, 1)
					hit_landed.emit(player["pos"], away, "enemy_melee", player["hp"] <= 0.0)
			if e["state_frame"] >= int(A["active"]):
				_set_state(e, "recover")
		"recover":
			var A2: Dictionary = B["attacks"][e["attack"]]
			if e["state_frame"] >= int(A2["recover"]):
				e["wait"] = int(B["gap"][boss_phase()])
				_set_state(e, "pursue")
		"stagger":
			# Only a Cyberdeck stun gets here (the Warden is immovable).
			if e["state_frame"] >= e["stagger_frames"]:
				e["stun_guard"] = int(B["stun_immunity"])
				e["wait"] = int(B["gap"][boss_phase()])
				e["attack"] = ""
				_set_state(e, "pursue")


func _boss_fire(e: Dictionary, attack: String) -> void:
	var A: Dictionary = CombatData.BOSS["attacks"][attack]
	if attack == "nova":
		impact.emit(0.5)
		return
	var dir: Vector2 = e["attack_dir"]
	var n := int(A["shots"])
	var from: Vector2 = e["pos"] + dir * (radius_of(e) + 0.2)
	for i in n:
		var k := float(i) - float(n - 1) * 0.5
		var d := dir.rotated(deg_to_rad(float(A["spread_deg"]) * k))
		_spawn_projectile("enemy", from, d, float(A["projectile_speed"]), float(A["damage"]),
			int(A["projectile_frames"]), float(A["projectile_radius"]))


## A pylon fell: release the adds of this break and announce the phase.
func _on_pylon_broken(_e: Dictionary) -> void:
	var phase := boss_phase()
	var wave := phase - 1  # pylons down before this one
	for o in _room_enemies():
		if int(o.get("wave", -1)) == wave and o["alive"]:
			o["sealed"] = false
			o["aggro"] = true
			o["path"] = []
			_set_state(o, "pursue")
	boss_phase_changed.emit(phase, pylons_standing())


## The Warden fell: it pays once (300 xp, 150 credits), every room id enters the
## ledger at once, the lock opens.
func _finish_boss(e: Dictionary) -> void:
	_defeat(e)
	for o in _room_enemies():
		if is_same(o, e):
			continue
		o["alive"] = false
		o["rewarded"] = true
		_release_token(o)
		_set_state(o, "defeated")
		if not defeated.has(o["id"]):
			defeated.append(o["id"])
	projectiles.clear()
	boss_active = false
	if _lock_grid != null:
		_lock_grid.set_rect_blocked(CombatData.BOSS["lock_rect"], false)
	boss_ended.emit(String(e["id"]), true)


## For the HUD. {} when no fight is running.
func boss_view() -> Dictionary:
	if not boss_active:
		return {}
	var w = warden()
	if w == null:
		return {}
	var pylons: Array = []
	for e in _room_enemies():
		if e["role"] == "pylon":
			pylons.append({"alive": bool(e["alive"]), "shield": int(e.get("shield", 0))})
	return {"name": "APERTURE WARDEN", "hp": float(w["hp"]), "max_hp": float(w["max_hp"]),
		"guard": guard_mult(w), "phase": boss_phase(), "pylons": pylons}


# --- Pickups (M1-15) -------------------------------------------------------------

## Places a cell. False (and no change) for an unknown kind or an id already on
## the ground. Public for fixtures, tests and later quests; does not check the ledger.
func drop_pickup(id: String, kind: String, pos: Vector2) -> bool:
	if not CombatData.PICKUPS.has(kind) or pickup_by_id(id) != null:
		return false
	var zone := String(id).get_slice("/", 0) if region != null else ""
	pickups.append({"id": id, "kind": kind, "pos": pos, "zone": zone})
	pickup_dropped.emit(id, kind, pos)
	return true


func pickup_by_id(id: String):
	for pk in pickups:
		if pk["id"] == id:
			return pk
	return null


## [{"id", "kind", "pos": [x, y]}] for one zone, or all with "*".
func pickups_to_save(zone: String = "*") -> Array:
	var out: Array = []
	for pk in pickups:
		if zone == "*" or pk["zone"] == zone:
			out.append({"id": pk["id"], "kind": pk["kind"], "pos": [pk["pos"].x, pk["pos"].y]})
	return out


func _drop_pos(e: Dictionary) -> Vector2:
	if grid.is_walkable_point(e["pos"], CombatData.PLAYER["radius"]):
		return e["pos"]
	return e["home"]


func _collect_pickups() -> void:
	if pickups.is_empty() or space != "":
		return  # every cell lies on the street grid (M1-9)
	var keep: Array = []
	var taken: Array = []
	for pk in pickups:
		if pk["pos"].distance_to(player["pos"]) <= CombatData.PICKUP_RADIUS:
			var gained := _apply_pickup(pk)
			if gained >= 0.0:
				taken.append([pk, gained])
				continue
		keep.append(pk)
	pickups = keep
	for t in taken:
		pickup_collected.emit(t[0]["id"], t[0]["kind"], t[0]["pos"], t[1])


## Hp gained, or -1.0 when the cell is not taken (and stays on the ground).
func _apply_pickup(pk: Dictionary) -> float:
	var row: Dictionary = CombatData.PICKUPS.get(pk["kind"], {})
	match String(row.get("effect", "")):
		"heal":
			if player["hp"] >= player["max_hp"]:
				return -1.0
			var before: float = player["hp"]
			player["hp"] = minf(player["max_hp"], before + CombatData.heal_amount(pk["kind"], player["max_hp"]))
			return player["hp"] - before
	return -1.0


## What buy_meal would return now (M4-12). Changes nothing. open: whether the
## seller serves (the caller decides; this reads no world and no story).
func meal_check(vendor_id: String, open: bool, vendors: Dictionary = CombatData.VENDORS) -> Dictionary:
	if not vendors.has(vendor_id):
		return {"ok": false, "why": "unknown", "price": 0, "healed": 0.0}
	var price := CombatData.vendor_price(vendor_id, vendors)
	var hp := float(player["hp"])
	var max_hp := float(player["max_hp"])
	if not open or hp <= 0.0:
		return {"ok": false, "why": "closed", "price": price, "healed": 0.0}
	if hp >= max_hp:
		return {"ok": false, "why": "full", "price": price, "healed": 0.0}
	if int(player["credits"]) < price:
		return {"ok": false, "why": "credits", "price": price, "healed": 0.0}
	var healed := minf(max_hp, hp + CombatData.meal_heal(vendor_id, max_hp, vendors)) - hp
	return {"ok": true, "why": "", "price": price, "healed": healed}


## meal_check, and when it is ok: credits down by the price, hp up, the signal.
func buy_meal(vendor_id: String, open: bool, vendors: Dictionary = CombatData.VENDORS) -> Dictionary:
	var out := meal_check(vendor_id, open, vendors)
	if not bool(out["ok"]):
		return out
	player["credits"] = maxi(0, int(player["credits"]) - int(out["price"]))
	player["hp"] = float(player["hp"]) + float(out["healed"])
	meal_bought.emit(vendor_id, int(out["price"]), float(out["healed"]))
	return out


## Loads cells from a save list; a bad entry is skipped, never a crash. Emits nothing.
func _restore_pickups(list, prefix: String, by_id: Dictionary) -> void:
	if typeof(list) != TYPE_ARRAY:
		return
	for raw in list:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var idv = raw.get("id", "")
		if typeof(idv) != TYPE_STRING or idv == "" or not String(idv).begins_with(prefix):
			continue
		var id := resolve_id(String(idv), by_id)
		var kind := String(raw.get("kind", ""))
		if not CombatData.PICKUPS.has(kind) or not defeated.has(id) or pickup_by_id(id) != null:
			continue
		var pv = raw.get("pos", null)
		if typeof(pv) != TYPE_ARRAY or pv.size() != 2 or not _is_number(pv[0]) or not _is_number(pv[1]):
			continue
		var pos := Vector2(float(pv[0]), float(pv[1]))
		if not grid.is_walkable_point(pos, CombatData.PLAYER["radius"]):
			if not by_id.has(id):
				continue
			pos = by_id[id]["home"]
		var zone := id.get_slice("/", 0) if region != null else ""
		pickups.append({"id": id, "kind": kind, "pos": pos, "zone": zone})


static func _is_number(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


func _hurt_player(amount: float) -> bool:
	var p := player
	if p["iframes"] > 0 or p["hp"] <= 0.0:
		return false
	# The only place the difficulty multiplier applies; one clamp on the product.
	var mult := clampf(float(p["damage_taken_mult"]) * float(CombatData.difficulty(difficulty)["damage_taken_mult"]),
		CombatData.DAMAGE_TAKEN_MULT_MIN, CombatData.DAMAGE_TAKEN_MULT_MAX)
	var dealt := amount * mult
	p["hp"] = maxf(0.0, p["hp"] - dealt)
	p["flash"] = 8
	player_hurt.emit(dealt)
	impact.emit(0.4)
	if p["hp"] <= 0.0:
		player_died.emit()
	return true


# --- Projectiles ---------------------------------------------------------------

## owner "turned" (M3-7): a turned enemy's shot; source is its id.
func _spawn_projectile(owner: String, pos: Vector2, dir: Vector2, speed: float, damage: float, frames: int, radius: float, source := "") -> void:
	_next_projectile += 1
	var pr := {
		"id": _next_projectile, "owner": owner, "pos": pos, "dir": dir.normalized(),
		"speed": speed, "damage": damage, "frames": frames, "radius": radius,
	}
	if owner == "turned":
		pr["source"] = source
	projectiles.append(pr)
	shot_fired.emit(owner)


func _step_projectiles() -> void:
	var keep: Array = []
	for pr in projectiles:
		pr["pos"] += pr["dir"] * pr["speed"] * DT
		pr["frames"] -= 1
		if pr["frames"] <= 0 or grid.blocks_sight(Iso.cell_of(pr["pos"])):  # shots cross water
			projectile_ended.emit(pr["pos"], pr["dir"], "expired" if pr["frames"] <= 0 else "wall")
			continue
		var hit := false
		if pr["owner"] == "player":
			for e in enemies:
				if _hittable(e) and e["pos"].distance_to(pr["pos"]) <= pr["radius"] + radius_of(e):
					_damage_enemy(e, pr["damage"])
					hit_landed.emit(e["pos"], pr["dir"], "pulse", not e["alive"])
					impact.emit(0.25)
					hit = true
					break
		elif pr["owner"] == "turned":
			# A turned enemy's shot hits the first enemy other than its source, never Clay.
			for e in enemies:
				if _hittable(e) and e["id"] != pr.get("source", "") \
						and e["pos"].distance_to(pr["pos"]) <= pr["radius"] + radius_of(e):
					_damage_enemy(e, pr["damage"])
					hit_landed.emit(e["pos"], pr["dir"], "turned", not e["alive"])
					hit = true
					break
		elif player["pos"].distance_to(pr["pos"]) <= pr["radius"] + CombatData.PLAYER["radius"]:
			hit = _hurt_player(pr["damage"])  # dodged shots pass through
			if hit and String(pr.get("effect", "")) == "jam":
				# M3-10: refresh, never extend past the clamp.
				var S := CombatData.SUPPORT
				player["jam_until"] = mini(frame + int(S["jam_frames"]), frame + int(S["jam_frames_max"]))
			if hit:
				hit_landed.emit(player["pos"], pr["dir"], "enemy_shot", player["hp"] <= 0.0)
		if hit:
			projectile_ended.emit(pr["pos"], pr["dir"], "hit")
		else:
			keep.append(pr)
	projectiles = keep


## M4-11: how much of the finite roster is on the ledger. {"defeated": the
## enemies whose id is in `defeated`, "enemies": enemies.size()}. Read-only.
func roster_tally() -> Dictionary:
	var n := 0
	for e in enemies:
		if defeated.has(e["id"]):
			n += 1
	return {"defeated": n, "enemies": enemies.size()}


# --- Persistence ---------------------------------------------------------------

func to_save() -> Dictionary:
	var p := player
	var snap: Array = []
	for e in enemies:
		if e["alive"] and not is_room_enemy(e):  # M3-9: no half-fight is ever on disk
			snap.append(_snapshot(e))
	# Region: the ledger is a set kept per zone, and a load rebuilds it zone by
	# zone, so the flat list is written sorted; a load then writes what it read (M2-9).
	var ledger: Array = defeated.duplicate()
	if region != null:
		ledger.sort()
	var out := {
		"player": {
			"pos": [p["pos"].x, p["pos"].y], "facing": [p["facing"].x, p["facing"].y],
			"hp": p["hp"], "hp_frac": p["hp"] / p["max_hp"], "stamina": p["stamina"], "xp": p["xp"], "credits": p["credits"],
			"weapon": p["weapon"], "damage_taken_mult": p["damage_taken_mult"],
		},
		"defeated": ledger,
		"enemies": snap,
		"pickups": pickups_to_save(),
	}
	if not _choices().is_empty():
		out["player"]["level_choices"] = _choices().duplicate()  # M3-8 (written only when set, like hack_cd)
	var hack_cd := int(p["cooldowns"].get("cyberdeck", 0))
	if hack_cd > 0:
		out["player"]["hack_cd"] = hack_cd  # M3-7: a load is not a free recharge (written only when set)
	if region != null:
		out["zones"] = zones_to_save()
	return out


## Cyberdeck statuses (M3-7) are written only when non-zero.
const STATUS_KEYS := ["stun", "burn_ticks", "burn_wait", "turned"]


static func _snapshot(e: Dictionary) -> Dictionary:
	var s := {"id": e["id"], "pos": [e["pos"].x, e["pos"].y], "hp": e["hp"], "aggro": e["aggro"]}
	for k in STATUS_KEYS:
		if int(e.get(k, 0)) != 0:
			s[k] = int(e[k])
	return s


## The most a status countdown can hold (M3-7); a load clamps to it.
static func status_max(key: String) -> int:
	var S := CombatData.STATUS
	match key:
		"stun":
			return int(S["stun"]["frames"])
		"burn_ticks":
			return int(S["burn"]["ticks"])
		"burn_wait":
			return int(S["burn"]["interval"])
		"turned":
			return int(S["turn"]["frames"])
	return 0


## Region (M1-8): {"<zone id>": {"defeated": [ids], "enemies": [live snapshots]}}
## for every zone in the region. The flat ledger is split by the id's zone
## prefix; snapshots go to the enemy's home zone.
func zones_to_save() -> Dictionary:
	var out := {}
	if region == null:
		return out
	for id in region.zone_ids():
		out[id] = {"defeated": [], "enemies": [], "pickups": pickups_to_save(id)}
	# M3-9: the boss room is not a zone; its ledger is written only once the
	# Warden has fallen (all eight ids at once), so no run that never won the
	# fight writes a different save. Its enemies are never snapshotted.
	var room := String(CombatData.BOSS["interior"])
	if boss_defeated():
		out[room] = {"defeated": [], "enemies": []}
	for id in defeated:
		var z := String(id).get_slice("/", 0)
		if out.has(z):
			out[z]["defeated"].append(id)
	for e in enemies:
		if e["alive"] and out.has(e["zone"]) and e["zone"] != room:
			out[e["zone"]]["enemies"].append(_snapshot(e))
	return out


## Overlays ledgers and snapshots for every zone present in data, after
## spawn_region() and the player's apply_save(). Zones missing from data stay
## fresh; an id is applied only from its own zone's entry.
func apply_zones(zones: Dictionary) -> void:
	var by_id := {}
	for e in enemies:
		by_id[e["id"]] = e
	_add_slots(by_id)
	for z in zones.keys():
		var entry = zones[z]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var prefix := String(z) + "/"
		for raw in entry.get("defeated", []):
			var id := resolve_id(String(raw), by_id)
			if not id.begins_with(prefix):
				continue
			if not defeated.has(id):
				defeated.append(id)  # kept even if this build has no such enemy
			if by_id.has(id):
				_mark_defeated(by_id[id])
		for s in entry.get("enemies", []):
			var id := resolve_id(String(s.get("id", "")), by_id)
			if id.begins_with(prefix) and by_id.has(id) and by_id[id]["alive"]:
				_apply_snapshot(by_id[id], s)
		_restore_pickups(entry.get("pickups", []), prefix, by_id)


## Ids read "<zone>/eNN_<role>" (M1-8). M3-10 changed four roster slots' role
## in place, so a save may name a slot by its old role. by_id (from
## _add_slots) also maps each slot "<zone>/eNN" to its enemy: an id this build
## does not know, whose slot it does, is that slot's enemy. Cleared stays
## cleared. Any other id comes back unchanged.
static func resolve_id(id: String, by_id: Dictionary) -> String:
	if by_id.has(id) and by_id[id] is Dictionary and String(by_id[id]["id"]) == id:
		return id
	var slot := slot_of(id)
	if slot != id and by_id.has(slot):
		return String(by_id[slot]["id"])
	return id


## "<zone>/eNN" of "<zone>/eNN_<role>"; the id itself if it has no role part.
static func slot_of(id: String) -> String:
	var cut := id.rfind("_")
	var slash := id.find("/")
	return id.substr(0, cut) if cut > slash and slash >= 0 else id


func _add_slots(by_id: Dictionary) -> void:
	for e in enemies:
		var slot := slot_of(String(e["id"]))
		if slot != String(e["id"]):
			by_id[slot] = e


func _mark_defeated(e: Dictionary) -> void:
	e["alive"] = false
	e["rewarded"] = true  # no posthumous XP
	e["hp"] = 0.0
	e["state"] = "defeated"


func _apply_snapshot(e: Dictionary, s: Dictionary) -> void:
	var pos := _vec(s.get("pos", null), e["pos"])
	if grid.is_walkable_point(pos, CombatData.ENEMY_RADIUS):
		e["pos"] = pos
	e["hp"] = clampf(float(s.get("hp", e["max_hp"])), 1.0, e["max_hp"])
	e["aggro"] = bool(s.get("aggro", false))
	if e["aggro"]:
		_set_state(e, "pursue")
	for k in STATUS_KEYS:
		var v = s.get(k, 0)
		e[k] = clampi(int(v) if _is_number(v) else 0, 0, status_max(k))
	if e["burn_ticks"] > 0 and e["burn_wait"] == 0:
		e["burn_wait"] = int(CombatData.STATUS["burn"]["interval"])
	if e["stun"] > 0:
		_stagger(e, e["stun"])


## Call after spawn_roster(): the ledger and snapshot overlay the seeded roster.
func apply_save(data: Dictionary) -> void:
	var sp: Dictionary = data.get("player", {})
	if not sp.is_empty():
		var pos := _vec(sp.get("pos", null), player["pos"])
		player["pos"] = pos if grid.is_walkable_point(pos) else player["pos"]
		player["facing"] = _vec(sp.get("facing", null), Vector2(0, 1))
		player["xp"] = int(sp.get("xp", 0))
		player["level"] = CombatData.level_for_xp(player["xp"])
		# M3-8: strings only, unknown ids dropped, cut to level - 1; stats are
		# derived (the saved damage_taken_mult is no longer read).
		var picks: Array = []
		var raw = sp.get("level_choices", [])
		if typeof(raw) == TYPE_ARRAY:
			for v in raw:
				if typeof(v) == TYPE_STRING and CombatData.PERKS.has(v) and picks.size() < int(player["level"]) - 1:
					picks.append(String(v))
		player["level_choices"] = picks
		_recompute_stats()
		if sp.has("hp_frac"):  # keeps the fraction across a different health step
			player["hp"] = maxf(1.0, clampf(float(sp["hp_frac"]), 0.0, 1.0) * player["max_hp"])
		else:
			player["hp"] = clampf(float(sp.get("hp", player["max_hp"])), 1.0, player["max_hp"])
		player["stamina"] = clampf(float(sp.get("stamina", player["max_stamina"])), 0.0, player["max_stamina"])
		player["credits"] = int(sp.get("credits", 0))
		player["weapon"] = String(sp.get("weapon", "pulse"))
		var cd = sp.get("hack_cd", 0)
		var hack_cd := clampi(int(cd) if _is_number(cd) else 0, 0, int(CombatData.VERBS["cyberdeck"]["cooldown"]))
		if hack_cd > 0:
			player["cooldowns"]["cyberdeck"] = hack_cd
		# Sprint state is transient (M1-14): a load starts from "not sprinting".
		player["sprinting"] = false
		player["sprint_wait"] = 0
		player["sprint_lock"] = false
	defeated = []
	pickups = []
	var by_id := {}
	for e in enemies:
		by_id[e["id"]] = e
	_add_slots(by_id)
	for id in data.get("defeated", []):
		var rid := resolve_id(String(id), by_id)  # M3-10: a slot saved under its old role
		if not defeated.has(rid):
			defeated.append(rid)
	for e in enemies:
		if defeated.has(e["id"]):
			_mark_defeated(e)
	for s in data.get("enemies", []):
		var sid := resolve_id(String(s.get("id", "")), by_id)
		for e in enemies:
			if e["id"] == sid and e["alive"]:
				_apply_snapshot(e, s)
	_restore_pickups(data.get("pickups", []), "", by_id)


static func _vec(v, fallback: Vector2) -> Vector2:
	if typeof(v) == TYPE_ARRAY and v.size() == 2:
		return Vector2(float(v[0]), float(v[1]))
	return fallback

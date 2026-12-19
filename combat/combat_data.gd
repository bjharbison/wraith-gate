class_name CombatData
extends RefCounted
## Single source for combat numbers. Timing is in physics frames at 60 Hz.
## Animations are authored to match these; if they disagree, these win.

const FPS := 60

const PLAYER := {
	"max_hp": 100.0,
	"max_stamina": 100.0,
	"stamina_regen": 25.0,  # per second
	"speed": 6.25,  # tiles per second (playtest 2026-12-05: +25%)
	"radius": 0.3,
	"action_move_factor": 0.4,  # movement while an action plays
	"retry_hp_floor": 0.5,  # M4-15: the least of his max HP Clay gets back up with (read through retry_hp_floor())
}
const RETRY_HP_FLOOR_MIN := 0.1
const RETRY_HP_FLOOR_MAX := 1.0


## M4-15: PLAYER["retry_hp_floor"], clamped.
static func retry_hp_floor() -> float:
	return clampf(float(PLAYER["retry_hp_floor"]), RETRY_HP_FLOOR_MIN, RETRY_HP_FLOOR_MAX)

const DASH := {"frames": 10, "speed": 18.0, "cost": 25.0, "iframes": 12, "cooldown": 30}

## Sprint (M1-14): hold to run, paid from the same stamina as dash and katana.
## Read speed_mult and drain only through the helpers below (they clamp).
const SPRINT := {
	"speed_mult": 1.6,  # x PLAYER["speed"]: 10.0 tiles/s
	"drain": 20.0,  # stamina per second while sprinting: a full bar is 5 s, 50 tiles
	"min_start": 15.0,  # stamina needed to begin (not to continue)
	"regen_delay": 30,  # frames after sprint ends before stamina refills
}
const SPRINT_MULT_MIN := 1.0
const SPRINT_MULT_MAX := 1.6  # Brian's ceiling: "up to 60% faster"
const SPRINT_DRAIN_MIN := 8.0  # per second; nothing may make sprint free
const SPRINT_DRAIN_MAX := 40.0

## Player verbs. startup -> active -> recovery, all in frames.
const VERBS := {
	"pulse": {
		"startup": 3, "active": 1, "recovery": 8, "cooldown": 12, "cost": 0.0,
		"damage": 12.0, "projectile_speed": 16.0, "projectile_frames": 45,
		"projectile_radius": 0.35, "auto_aim_range": 10.0,
	},
	"katana": {
		"startup": 5, "active": 4, "recovery": 14, "cooldown": 0, "cost": 20.0,
		"damage": 34.0, "reach": 1.5, "arc_deg": 110.0, "hitstop": 5,
		"knockback": 0.55, "stagger": 20,
	},
	# The Cyberdeck's Hack (M3-7): its own button, an instant hit at one target
	# (CombatSystem.hack_target) with line of sight. No projectile.
	"cyberdeck": {
		"startup": 12, "active": 1, "recovery": 14, "cooldown": 300, "cost": 15.0,
		"damage": 6.0, "range": 9.0,
	},
}

## Statuses the Cyberdeck applies (M3-7). Frames at 60 Hz. Durations refresh,
## never add; a load clamps each countdown to the maximum here. One Hack on a
## full-health Bruiser: 6 + 6 x 4 = 30 damage over 3 s and 1.25 s of stun,
## once every 5 s (a katana swing does 34).
const STATUS := {
	"stun": {"frames": 75, "boss_mult": 0.5},
	"burn": {"interval": 30, "ticks": 6, "damage": 4.0},
	"turn": {"frames": 300, "hp_fraction": 0.5, "always_roles": ["swarm"], "seek_range": 10.0},
}

## Enemy archetypes. windup is the telegraph; nothing lands before it ends.
const ROLES := {
	"bruiser": {
		"hp": 90.0, "speed": 2.8, "aggro": 7.0, "range": 1.3, "kind": "melee",
		"windup": 36, "active": 4, "recover": 30, "damage": 18.0, "arc_deg": 80.0,
		"xp": 30, "credits": 15, "passive": false, "turn_rate": 3.0,
	},
	"sniper": {
		"hp": 45.0, "speed": 2.2, "aggro": 11.0, "range": 9.0, "kind": "ranged",
		"preferred": 6.0, "windup": 45, "active": 1, "recover": 40, "damage": 14.0,
		"projectile_speed": 10.0, "projectile_frames": 90, "xp": 25, "credits": 20,
		"passive": false, "turn_rate": 2.0,
	},
	"swarm": {
		"hp": 25.0, "speed": 4.2, "aggro": 6.0, "range": 0.9, "kind": "melee",
		"windup": 18, "active": 3, "recover": 24, "damage": 7.0, "arc_deg": 90.0,
		"xp": 8, "credits": 4, "passive": false, "turn_rate": 6.0,
	},
	"drifter": {
		"hp": 40.0, "speed": 1.6, "aggro": 0.0, "range": 1.1, "kind": "melee",
		"windup": 30, "active": 4, "recover": 36, "damage": 10.0, "arc_deg": 80.0,
		"xp": 12, "credits": 6, "passive": true, "turn_rate": 2.0,
	},
	# The Hacker and the Stalker (M3-10; bible section 3). The Hacker is a
	# "support": it keeps its distance as a Sniper does, shields an ally
	# (SUPPORT) and fires a jamming bolt. The Stalker comes at Clay's back and
	# fades out after it swings (STALK); it never attacks out of the fade.
	"hacker": {
		"hp": 40.0, "speed": 2.4, "aggro": 10.0, "range": 8.0, "kind": "support",
		"preferred": 6.5, "windup": 40, "active": 1, "recover": 50, "damage": 4.0,
		"projectile_speed": 6.0, "projectile_frames": 110, "xp": 28, "credits": 22,
		"passive": false, "turn_rate": 2.0,
	},
	"stalker": {
		"hp": 35.0, "speed": 4.6, "aggro": 8.0, "range": 1.0, "kind": "melee",
		"windup": 22, "active": 3, "recover": 30, "damage": 12.0, "arc_deg": 90.0,
		"xp": 22, "credits": 14, "passive": false, "turn_rate": 5.0, "stalks": true,
	},
	# The Aperture Warden and its pylons (M3-9): the one boss, in Sublevel Seven
	# only (BOSS). Kinds "boss" and "static" have their own step and their own
	# look (BossKit); loops over ROLES that mean the street's fighters skip them.
	"warden": {
		"hp": 420.0, "speed": 0.0, "aggro": 0.0, "range": 22.0, "kind": "boss", "radius": 1.2,
		"windup": 40, "active": 1, "recover": 30, "damage": 14.0,
		"xp": 300, "credits": 150, "passive": false, "turn_rate": 2.0,
		"boss": true, "immovable": true,
	},
	"pylon": {
		"hp": 70.0, "speed": 0.0, "aggro": 0.0, "range": 0.0, "kind": "static", "radius": 0.5,
		"windup": 1, "active": 1, "recover": 1, "damage": 0.0,
		"xp": 0, "credits": 0, "passive": true, "turn_rate": 0.0, "immovable": true,
	},
}

## The Aperture Warden's room (M3-9). Positions are tile points in the
## interior's own grid. Nothing here is rolled: the fight is the same on every
## seed. HP, guard, pattern and adds never change with difficulty; difficulty
## reaches the fight only through boss_windup and CombatSystem._hurt_player.
const BOSS := {
	"interior": "sublevel_seven",
	"warden_pos": Vector2(15.0, 5.0),                       # centre of the well
	"pylon_pos": [Vector2(15.5, 13.5), Vector2(5.5, 6.5), Vector2(24.5, 6.5)],   # south, west, east
	"lock_rect": Rect2i(12, 17, 6, 1),
	"trigger_y": 16.6,                                      # Clay's y below this (north of the lock) starts the fight
	"opening_frames": 90,                                   # grace before the first windup
	"guard": [1.0, 0.7, 0.35, 0.0],                         # Warden damage multiplier; index = pylons standing
	"shield_hp": 35.0,                                      # one pylon shield charge
	"wrong_accusation_shields": 2,
	"stun_immunity": 600,                                   # frames a stunned Warden ignores the next stun (M3-7)
	"gap": [50, 40, 30, 20],                                # idle frames between attacks; index = phase
	"patterns": [                                           # the attack cycle; index = phase
		["bolt"],
		["bolt", "bolt", "nova"],
		["fan", "bolt", "nova"],
		["fan", "nova", "fan", "bolt"],
	],
	"attacks": {
		"bolt": {"windup": 40, "active": 1, "recover": 30, "damage": 14.0, "shots": 1, "spread_deg": 0.0,
			"projectile_speed": 11.0, "projectile_frames": 120, "projectile_radius": 0.3, "shape": "line"},
		"fan": {"windup": 50, "active": 1, "recover": 36, "damage": 12.0, "shots": 3, "spread_deg": 18.0,
			"projectile_speed": 10.0, "projectile_frames": 120, "projectile_radius": 0.3, "shape": "fan"},
		"nova": {"windup": 60, "active": 4, "recover": 44, "damage": 22.0, "radius": 4.5, "shape": "ring"},
	},
	"nova_skip_range": 6.5,                                 # Clay farther than this from the Warden: a nova turn fires a bolt instead
	"adds": [                                               # released when the 1st, 2nd, 3rd pylon breaks
		[["swarm", Vector2(12.5, 2.5)], ["swarm", Vector2(17.5, 2.5)], ["swarm", Vector2(15.5, 8.5)]],
		[["bruiser", Vector2(15.5, 8.5)]],
		[],
	],
}
## The ids the room's eight enemies get, in spawn order (CombatSystem.spawn_boss_room).
## The Hacker (M3-10). It never hurts Clay much: it makes the others last longer
## and makes Clay slower to answer. Frames at 60 Hz. Nothing here stacks: a
## shield is set, never added to; a jam refreshes, never extends.
const SUPPORT := {
	"shield_hp": 30.0,        # absorbed before the ally's own hp
	"shield_frames": 360,     # then it drops by itself
	"shield_range": 8.0,      # hacker to ally, with line of sight
	"cast_cooldown": 240,     # frames between two casts (shield or jam) of one hacker
	"jam_frames": 180,        # Clay: no stamina regeneration, no sprint
	"jam_frames_max": 180,    # the clamp: a second bolt refreshes to this, never past it
}

## The Stalker (M3-10): comes at Clay's back, and is gone after it swings.
const STALK := {
	"flank_back": 1.6,        # tiles behind Clay it steers for while it has line of sight
	"flank_until": 2.2,       # inside this distance it stops flanking and closes
	"vanish_frames": 90,      # after every recover, and never twice without an attack between
	"vanish_speed_mult": 1.3,
	"vanish_retreat": 5.0,    # tiles from Clay it tries to reach while vanished
	# Added in the build (the spec's flank only ran inside DIRECT_STEER_RANGE,
	# where the point behind Clay lies straight through him): it circles Clay
	# from flank_from tiles, and gives the flank up after flank_frames.
	"flank_from": 4.0,
	"flank_frames": 150,
}

const BOSS_WARDEN_ID := "sublevel_seven/e00_warden"


## A Warden attack's telegraph on a level; same floor rule as windup_for.
static func boss_windup(attack: String, difficulty_id: String) -> int:
	var base: int = BOSS["attacks"][attack]["windup"]
	return maxi(mini(base, WINDUP_FLOOR), roundi(base * float(difficulty(difficulty_id)["windup_mult"])))


## True for a role the street's loops leave out: the boss and its pylons (M3-9).
static func is_boss_role(role: String) -> bool:
	return String(ROLES.get(role, {}).get("kind", "")) in ["boss", "static"]

## Fixed composition; positions come from the seeded story stream.
const ROSTER := ["bruiser", "bruiser", "sniper", "sniper", "swarm", "swarm", "swarm", "drifter"]

## Downtown (generation 2, M1-8): a finite roster per zone, in spawn order.
## "swarm_pack" is three Swarm on one site. 6 + 8 + 14 + 16 + 12 = 56 enemies.
## The Row is gentlest (the tutorial), the Stacks densest (the Midpoint), the
## canal sniper country (shots cross water). The seed moves enemies between a
## zone's encounter sites; it never changes how many there are. Tune counts
## only from the bot's death numbers and Brian's CP1 notes.
const ZONE_ROSTERS := {
	"precinct_row": ["drifter", "swarm_pack", "bruiser", "sniper"],
	"helix_plaza": ["drifter", "sniper", "sniper", "bruiser", "swarm_pack", "bruiser"],
	# M3-10: four tokens changed in place (a Stalker in the Arcade and the Stacks,
	# a Hacker in the Stacks and on the canal); counts and positions per seed are
	# unchanged. The Row and the Plaza teach the three plain roles.
	"neon_arcade": ["drifter", "swarm_pack", "swarm_pack", "bruiser", "sniper", "stalker", "sniper", "swarm_pack"],
	"the_stacks": ["drifter", "bruiser", "stalker", "sniper", "swarm_pack", "swarm_pack", "bruiser", "hacker", "sniper", "swarm_pack"],
	"canal_edge": ["drifter", "sniper", "hacker", "sniper", "bruiser", "swarm_pack", "bruiser", "swarm_pack"],
}
## Tile offsets of the three Swarm in a pack (every encounter site has a clear tile on all sides).
const SWARM_PACK_OFFSETS := [Vector2(0.0, 0.0), Vector2(0.7, 0.45), Vector2(-0.55, 0.6)]
## Mirrorings tried in order when a pack's offsets would put a Swarm on a
## blocked point or inside SPAWN_CLEARANCE: the first that fits is used.
const SWARM_PACK_MIRRORS := [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
const SPAWN_CLEARANCE := 12.0  # tiles: no region enemy starts closer to Clay's opening spawn

const ATTACK_TOKENS := 2  # max enemies committed to an attack at once
const REPATH_FRAMES := 30
const DIRECT_STEER_RANGE := 3.0
const LEASH_FRAMES := 180
const MIN_DWELL := 10
const ENEMY_RADIUS := 0.3

const DAMAGE_TAKEN_MULT_MIN := 0.25
const DAMAGE_TAKEN_MULT_MAX := 2.0
const HITSTOP_MAX := 6  # 0.1 s cap so no input window is lost

const LEVEL_XP := [0, 100, 250, 450, 700, 1000]

## Level-up perks (M3-8). Picks are stored; every stat is derived from the
## ordered pick list by player_stats, which clamps last. stat is a key of
## player_stats() (max_hp_base feeds max_hp); amount is added per pick, up to max.
const OFFER_SIZE := 3
const PERK_ORDER := ["vital", "thick_coat", "second_wind", "quick_step", "hot_cell", "keen_edge", "long_stride", "finders_fee"]
const PERKS := {
	"vital": {"label": "Stubborn", "text": "Doctors keep saying I should be dead. I keep missing the appointment.", "stat": "max_hp_base", "amount": 15.0, "max": 3},
	"thick_coat": {"label": "Lined Coat", "text": "Ballistic weave in the lining. Ruins the drape. Worth it.", "stat": "damage_taken_mult", "amount": -0.08, "max": 3},
	"second_wind": {"label": "Second Wind", "text": "Quit smoking. Mostly.", "stat": "stamina_regen", "amount": 5.0, "max": 3},
	"quick_step": {"label": "Quick Step", "text": "The phase coil cools faster if you stop babying it.", "stat": "dash_cooldown", "amount": -4.0, "max": 3},
	"hot_cell": {"label": "Hot Cell", "text": "Overcharged pulse cells. The warranty was never real anyway.", "stat": "pulse_damage_mult", "amount": 0.12, "max": 3},
	"keen_edge": {"label": "Keen Edge", "text": "Retuned the plasma edge. It hums a half-step sharp now.", "stat": "katana_damage_mult", "amount": 0.10, "max": 3},
	"long_stride": {"label": "Long Stride", "text": "Twenty years walking this beat. I know where the puddles are.", "stat": "speed", "amount": 0.25, "max": 2},
	"finders_fee": {"label": "Finder's Fee", "text": "Everybody down here is carrying. I just check more pockets.", "stat": "credits_mult", "amount": 0.15, "max": 3},
}

## [min, max] for every derived stat. player_stats clamps to these last.
const STAT_CLAMPS := {
	"max_hp": [50.0, 450.0],
	"stamina_regen": [10.0, 45.0],
	"dash_cooldown": [14.0, 30.0],  # must stay above DASH.iframes (12): no permanent i-frames
	"pulse_damage_mult": [0.5, 1.5],
	"katana_damage_mult": [0.5, 1.4],
	"damage_taken_mult": [DAMAGE_TAKEN_MULT_MIN, DAMAGE_TAKEN_MULT_MAX],
	"speed": [3.5, 7.5],  # spec said 6.0 (written for base 5.0); base is 6.25 since the 2026-12-05 playtest, so 6.0 x 1.25
	"credits_mult": [1.0, 1.6],
}
## Character Sheet order and names (M3-8).
const STAT_ORDER := ["max_hp", "damage_taken_mult", "stamina_regen", "dash_cooldown", "pulse_damage_mult", "katana_damage_mult", "speed", "credits_mult"]
const STAT_NAMES := {
	"max_hp": "Max HP", "damage_taken_mult": "Damage taken", "stamina_regen": "Stamina regen",
	"dash_cooldown": "Dash cooldown", "pulse_damage_mult": "Pulse damage", "katana_damage_mult": "Katana damage",
	"speed": "Speed", "credits_mult": "Credits found",
}


## The stat key a perk's stat feeds (max_hp_base -> max_hp).
static func perk_stat_key(perk_id: String) -> String:
	var s := String(PERKS.get(perk_id, {}).get("stat", ""))
	return "max_hp" if s == "max_hp_base" else s


## How many of id are in choices, capped at the perk's max. perks: a test may
## pass another table (see player_stats).
static func perk_count(choices: Array, id: String, perks: Dictionary = PERKS) -> int:
	if not perks.has(id):
		return 0
	var n := 0
	for c in choices:
		if typeof(c) == TYPE_STRING and c == id:
			n += 1
	return mini(n, int(perks[id]["max"]))


## Pure. Unknown ids and picks beyond a perk's max are ignored. Returns every
## key of STAT_CLAMPS, each clamped last. max_hp = (PLAYER.max_hp + vital *
## 15) * (1 + 0.5 * health_steps). No picks and 0 steps: today's numbers.
## perks is PERKS in play; a test passes an absurd table to prove the clamps hold
## (PERKS at its own max never reaches them).
static func player_stats(level_choices: Array, health_steps: int = 0, perks: Dictionary = PERKS) -> Dictionary:
	var hp_base := float(PLAYER["max_hp"])
	var out := {
		"stamina_regen": float(PLAYER["stamina_regen"]),
		"dash_cooldown": float(DASH["cooldown"]),
		"pulse_damage_mult": 1.0,
		"katana_damage_mult": 1.0,
		"damage_taken_mult": 1.0,
		"speed": float(PLAYER["speed"]),
		"credits_mult": 1.0,
	}
	for id in perks:
		var n := perk_count(level_choices, id, perks)
		if n == 0:
			continue
		var P: Dictionary = perks[id]
		var add := float(P["amount"]) * n
		if P["stat"] == "max_hp_base":
			hp_base += add
		else:
			out[P["stat"]] = float(out[P["stat"]]) + add
	out["max_hp"] = hp_base * (1.0 + HEALTH_STEP * clampi(health_steps, 0, HEALTH_STEPS_MAX))
	for k in STAT_CLAMPS:
		out[k] = clampf(float(out[k]), float(STAT_CLAMPS[k][0]), float(STAT_CLAMPS[k][1]))
	return out


## Pure. Up to OFFER_SIZE perk ids for the pick that follows choices: PERK_ORDER
## minus perks already at max, sorted by hash of seed, level, earlier picks and
## id, ties by PERK_ORDER index. No RNG stream is consumed.
static func perk_offer(seed: String, level: int, choices: Array) -> Array:
	var joined: Array = []
	for c in choices:
		joined.append(String(c))
	var key := ",".join(PackedStringArray(joined))
	var cands: Array = []
	for i in PERK_ORDER.size():
		var id: String = PERK_ORDER[i]
		if perk_count(choices, id) >= int(PERKS[id]["max"]):
			continue
		cands.append([hash("%s|perk|%d|%s|%s" % [seed, level, key, id]), i, id])
	cands.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var out: Array = []
	for i in mini(OFFER_SIZE, cands.size()):
		out.append(cands[i][2])
	return out


## XP still needed for the next level; 0 at the level cap.
static func xp_to_next(xp: int) -> int:
	var lvl := level_for_xp(xp)
	if lvl >= LEVEL_XP.size():
		return 0
	return int(LEVEL_XP[lvl]) - xp

## Difficulty (M1-13): how hard the fight presses, never the world. Enemy hp,
## enemy damage numbers, rewards, rosters and positions are the same on every
## level. damage_taken_mult multiplies any other source and the product is
## clamped once, in CombatSystem._hurt_player. hints is read by M2-11.
const DIFFICULTY_ORDER := ["story", "normal", "hard"]  # menu order
const DIFFICULTY_LABELS := {"story": "Story", "normal": "Normal", "hard": "Hard"}
const DIFFICULTY_DEFAULT := "normal"
const DIFFICULTY := {
	"story": {"damage_taken_mult": 0.6, "attack_tokens": 1, "windup_mult": 1.25, "hints": true},
	"normal": {"damage_taken_mult": 1.0, "attack_tokens": 2, "windup_mult": 1.0, "hints": false},
	"hard": {"damage_taken_mult": 1.4, "attack_tokens": 3, "windup_mult": 0.85, "hints": false},
}
const WINDUP_FLOOR := 12  # frames; no difficulty makes a telegraph shorter than this

## Clay's health option, independent of difficulty: +50% max hp per step.
const HEALTH_STEP := 0.5
const HEALTH_STEPS_MAX := 4  # 100, 150, 200, 250, 300


static func level_for_xp(xp: int) -> int:
	var lvl := 1
	for i in LEVEL_XP.size():
		if xp >= LEVEL_XP[i]:
			lvl = i + 1
	return lvl


static func is_difficulty(id: String) -> bool:
	return DIFFICULTY.has(id)


## Unknown id -> the default row.
static func difficulty(id: String) -> Dictionary:
	return DIFFICULTY.get(id, DIFFICULTY[DIFFICULTY_DEFAULT])


## Next level in menu order; wraps. An unknown id starts from the default.
static func cycle_difficulty(id: String, dir: int) -> String:
	var i := DIFFICULTY_ORDER.find(id if is_difficulty(id) else DIFFICULTY_DEFAULT)
	return DIFFICULTY_ORDER[posmod(i + dir, DIFFICULTY_ORDER.size())]


static func max_hp_for(health_steps: int) -> float:
	return float(PLAYER["max_hp"]) * (1.0 + HEALTH_STEP * clampi(health_steps, 0, HEALTH_STEPS_MAX))


## The role's telegraph on a level, never under WINDUP_FLOOR (or the base, if shorter).
static func windup_for(role: String, difficulty_id: String) -> int:
	var base: int = ROLES[role]["windup"]
	return maxi(mini(base, WINDUP_FLOOR), roundi(base * float(difficulty(difficulty_id)["windup_mult"])))


static func sprint_mult() -> float:
	return clampf(float(SPRINT["speed_mult"]), SPRINT_MULT_MIN, SPRINT_MULT_MAX)


static func sprint_drain() -> float:
	return clampf(float(SPRINT["drain"]), SPRINT_DRAIN_MIN, SPRINT_DRAIN_MAX)


static func sprint_speed() -> float:
	return float(PLAYER["speed"]) * sprint_mult()


## Pickups (M1-15). effect is what collecting does; "heal" is the only one in
## v0.1. amount for "heal" is a fraction of Clay's max hp. A later kind (for
## example a Cyberdeck charge) is a new row with a new effect and one new
## branch in CombatSystem._apply_pickup.
const PICKUPS := {
	"health_small": {"effect": "heal", "amount": 0.20},
	"health_large": {"effect": "heal", "amount": 0.40},
}
const PICKUP_HEAL_MIN := 0.05  # clamp on a heal fraction
const PICKUP_HEAL_MAX := 0.5
const PICKUP_RADIUS := 0.8  # tiles; the same reach as evidence
## What a role leaves behind and how often. The world is the same on every
## difficulty: nothing here reads the level.
const DROPS := {
	"bruiser": {"chance": 0.50, "kind": "health_large"},
	"sniper": {"chance": 0.35, "kind": "health_small"},
	"swarm": {"chance": 0.15, "kind": "health_small"},
	"drifter": {"chance": 0.0, "kind": "health_small"},
	"hacker": {"chance": 0.50, "kind": "health_small"},
	"stalker": {"chance": 0.35, "kind": "health_small"},
	"warden": {"chance": 0.0, "kind": "health_small"},  # M3-9: the room pays once, in xp and credits
	"pylon": {"chance": 0.0, "kind": "health_small"},
}
const DROP_CHANCE_MAX := 0.75  # "not every time" is a clamp, not a habit


## A role's drop chance, clamped. A role with no row drops nothing.
static func drop_chance(role: String) -> float:
	return clampf(float(DROPS.get(role, {}).get("chance", 0.0)), 0.0, DROP_CHANCE_MAX)


## A value in [0, 1) from the spawn's salt and the enemy id: a pure function.
static func drop_roll(salt: int, enemy_id: String) -> float:
	return posmod(hash("%d::drop::%s" % [salt, enemy_id]), 10000) / 10000.0


## The pickup kind this enemy leaves, or "".
static func drop_for(salt: int, enemy_id: String, role: String) -> String:
	var kind := String(DROPS.get(role, {}).get("kind", ""))
	if kind == "" or not PICKUPS.has(kind):
		return ""
	return kind if drop_roll(salt, enemy_id) < drop_chance(role) else ""


## Hp a pickup restores at this max hp; 0 for an unknown kind or another effect.
static func heal_amount(kind: String, max_hp: float) -> float:
	var row: Dictionary = PICKUPS.get(kind, {})
	if String(row.get("effect", "")) != "heal":
		return 0.0
	return clampf(float(row["amount"]), PICKUP_HEAL_MIN, PICKUP_HEAL_MAX) * max_hp


## Sellers (M4-12). Credits buy health and nothing else. keeper: a side cast id;
## space: the zone or interior id CaseWorld.place_cell takes; place: a landmark
## there (the keeper's own tile); offset: tiles from that landmark's cell to the
## point Clay buys at; item: an id, never shown (the word is in vendors.json).
## Read price and heal_frac only through the helpers below (they clamp).
const VENDORS := {
	"seo_cart": {"keeper": "seo", "space": "neon_arcade", "place": "seo_cart", "offset": [0, 2], "price": 40, "heal_frac": 0.5, "item": "broth"},
	"lantern_bar": {"keeper": "pim", "space": "paper_lantern", "place": "lantern_bar", "offset": [0, 2], "price": 40, "heal_frac": 0.5, "item": "plate"},
}
const VENDOR_PRICE_MIN := 1
const VENDOR_PRICE_MAX := 999
const VENDOR_HEAL_MIN := 0.1
const VENDOR_HEAL_MAX := 1.0


## A seller's price, clamped to 1..999; 0 for an unknown id.
static func vendor_price(id: String, vendors: Dictionary = VENDORS) -> int:
	if not vendors.has(id):
		return 0
	return clampi(int(vendors[id].get("price", 0)), VENDOR_PRICE_MIN, VENDOR_PRICE_MAX)


## A seller's heal as a fraction of max hp, clamped to 0.1..1.0; 0.0 for an unknown id.
static func vendor_heal_frac(id: String, vendors: Dictionary = VENDORS) -> float:
	if not vendors.has(id):
		return 0.0
	return clampf(float(vendors[id].get("heal_frac", 0.0)), VENDOR_HEAL_MIN, VENDOR_HEAL_MAX)


## Hp one meal restores at this max hp (before the clamp to max hp).
static func meal_heal(id: String, max_hp: float, vendors: Dictionary = VENDORS) -> float:
	return vendor_heal_frac(id, vendors) * max_hp


## Stun frames a Hack gives a role (M3-7): half for a role with "boss": true.
## Takes the role row so a test can pass a role that is not in ROLES.
static func hack_stun_frames(R: Dictionary) -> int:
	var f := int(STATUS["stun"]["frames"])
	if bool(R.get("boss", false)):
		f = int(f * float(STATUS["stun"]["boss_mult"]))
	return f


## Whether a Hack turns this enemy (M3-7), from its state before the hit: never
## a passive role or a boss; always an "always_roles" role; otherwise at or
## below hp_fraction of its max hp.
static func hack_turns(R: Dictionary, role: String, hp: float, max_hp: float) -> bool:
	if bool(R.get("passive", false)) or bool(R.get("boss", false)):
		return false
	var T: Dictionary = STATUS["turn"]
	return role in T["always_roles"] or hp <= max_hp * float(T["hp_fraction"])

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
}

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
}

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
	"neon_arcade": ["drifter", "swarm_pack", "swarm_pack", "bruiser", "sniper", "bruiser", "sniper", "swarm_pack"],
	"the_stacks": ["drifter", "bruiser", "bruiser", "sniper", "swarm_pack", "swarm_pack", "bruiser", "sniper", "sniper", "swarm_pack"],
	"canal_edge": ["drifter", "sniper", "sniper", "sniper", "bruiser", "swarm_pack", "bruiser", "swarm_pack"],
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

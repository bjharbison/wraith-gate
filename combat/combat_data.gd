class_name CombatData
extends RefCounted
## Single source for combat numbers. Timing is in physics frames at 60 Hz.
## Animations are authored to match these; if they disagree, these win.

const FPS := 60

const PLAYER := {
	"max_hp": 100.0,
	"max_stamina": 100.0,
	"stamina_regen": 25.0,  # per second
	"speed": 5.0,  # tiles per second
	"radius": 0.3,
	"action_move_factor": 0.4,  # movement while an action plays
}

const DASH := {"frames": 10, "speed": 18.0, "cost": 25.0, "iframes": 12, "cooldown": 30}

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


static func level_for_xp(xp: int) -> int:
	var lvl := 1
	for i in LEVEL_XP.size():
		if xp >= LEVEL_XP[i]:
			lvl = i + 1
	return lvl

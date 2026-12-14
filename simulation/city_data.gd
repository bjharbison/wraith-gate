class_name CityData
extends RefCounted
## Every number of LivingCity's model 2 (M3-4; spec docs/specs/M3-4.md).
## Change numbers here only. The numbers are guesses to tune from CP3.

const START := {"stability": 80.0, "threat": 20.0, "panic": 25.0, "hope": 60.0}   # as model 1
const THREAT_BASE := 10.0
const THREAT_ROSTER := 50.0     # times the share of the zone's echoes still standing
const THREAT_GATE := 30.0       # while a Gate is open over the zone
const THREAT_STEP := 2.0        # most a record's threat moves in one turn
const PANIC_PER_THREAT := 0.8   # panic's target is threat times this (never below the panic floor)
const PANIC_STEP := 1.5
const HOPE_STEP := 1.0          # hope's target is 100 - threat
const PANIC_HURTS := 60.0       # at or above: stability falls
const PANIC_HEALS := 35.0       # at or below: stability recovers
const STABILITY_LOSS := 0.5     # per turn
const STABILITY_GAIN := 0.25    # per turn, never above STABILITY_CAP
const STABILITY_CAP := 80.0
const CLEAR_HOPE := 3.0         # on_enemy_cleared: hope up, at once
const CLEAR_PANIC := 1.0        # on_enemy_cleared: panic down, at once (not below the floor)
const MOOD_AFRAID_PANIC := 65.0
const MOOD_HOPEFUL_PANIC := 45.0   # hopeful needs panic below this,
const MOOD_HOPEFUL_HOPE := 55.0    # hope at or above this,
const MOOD_HOPEFUL_CLEARED := 0.5  # and at least this share of the zone's echoes gone

## How a zone looks for a mood (M3-15). Read by the view; decides nothing.
## sign_dim: 0..1 times a sign's energy. window_lit: 0..1 share of windows lit for the
## city style (0.38 today); other bases scale by the same ratio. fog: times the zone's
## fog density. tint: a Palette name ("" = none). flicker: 0..1 extra sign flicker.
const LOOK_FOG_MIN := 0.5
const LOOK_FOG_MAX := 2.0
const LOOKS := {
	"":        {"sign_dim": 1.0,  "window_lit": 0.38, "fog": 1.0, "tint": "",             "flicker": 0.0},
	"afraid":  {"sign_dim": 0.55, "window_lit": 0.20, "fog": 1.5, "tint": "LOOK_AFRAID",  "flicker": 0.7},
	"hopeful": {"sign_dim": 1.0,  "window_lit": 0.62, "fog": 0.7, "tint": "LOOK_HOPEFUL", "flicker": 0.0},
	"fallen":  {"sign_dim": 0.0,  "window_lit": 0.03, "fog": 2.0, "tint": "LOOK_FALLEN",  "flicker": 0.0},
}


## "fallen" when failed, else the mood when LOOKS has it, else "".
static func look_id(mood: String, failed: bool) -> String:
	if failed:
		return "fallen"
	return mood if LOOKS.has(mood) else ""


## A copy of the LOOKS row for look_id(mood, failed), clamped: sign_dim, window_lit and
## flicker to [0, 1], fog to [LOOK_FOG_MIN, LOOK_FOG_MAX]. Exactly the five keys.
static func look_of(mood: String, failed: bool) -> Dictionary:
	var row: Dictionary = LOOKS[look_id(mood, failed)]
	return {
		"sign_dim": clampf(float(row["sign_dim"]), 0.0, 1.0),
		"window_lit": clampf(float(row["window_lit"]), 0.0, 1.0),
		"fog": clampf(float(row["fog"]), LOOK_FOG_MIN, LOOK_FOG_MAX),
		"tint": String(row["tint"]),
		"flicker": clampf(float(row["flicker"]), 0.0, 1.0),
	}

## How many of each zone's echoes stand, from a combat roster: {zone id:
## {"alive", "total"}}. Enemies inside interiors (a "space"), the Warden and its
## pylons (CombatData.is_boss_role) do not count; the zone is the id's prefix before "/".
static func roster_counts(combat: CombatSystem, zone_ids: Array) -> Dictionary:
	var out := {}
	for z in zone_ids:
		out[String(z)] = {"alive": 0, "total": 0}
	if combat == null:
		return out
	for e in combat.enemies:
		if String(e.get("space", "")) != "" or CombatSystem.is_room_enemy(e):
			continue
		if CombatData.is_boss_role(String(e.get("role", ""))):
			continue
		var zone := String(e["id"]).get_slice("/", 0)
		if not out.has(zone):
			continue
		out[zone]["total"] += 1
		if bool(e["alive"]):
			out[zone]["alive"] += 1
	return out


## Feeds a city what it may not ask for itself (M3-4: "rosters are fed, not
## read"): each zone's standing echoes. main.gd and BotRunner both call this
## after a new game, a load and a defeat, so a replay's city agrees with play.
static func feed(city: LivingCity, combat: CombatSystem, zone_ids: Array) -> void:
	if city == null:
		return
	var counts := roster_counts(combat, zone_ids)
	for z in counts:
		city.set_roster(z, int(counts[z]["alive"]), int(counts[z]["total"]))


## The story's gate facts (flags "gates": gate:<zone>:<state>, in the order
## the beats set them) for a city that does not know a zone's gate yet: a
## save from before M3-4 has no gates in its city. A city that already names
## the zone keeps its own (it is newer: the Warden's fall seals the Plaza).
## Beat effects reach the city directly through apply_beat_effect.
static func adopt_gates(city: LivingCity, gate_facts: Array) -> void:
	if city == null:
		return
	var known := city.gates.duplicate()
	for g in gate_facts:
		var parts := String(g).split(":")
		if parts.size() == 3 and parts[0] == "gate" and not known.has(parts[1]):
			city.set_gate(parts[1], parts[2])

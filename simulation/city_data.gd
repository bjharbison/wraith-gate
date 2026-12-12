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
		if String(e.get("space", "")) != "":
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
## read"): each zone's standing echoes, and the gates the story has set
## (story flags "gates", strings gate:<zone>:<state>). main.gd and BotRunner
## both call this, so a replay's city agrees with play.
static func feed(city: LivingCity, combat: CombatSystem, zone_ids: Array, gates: Array = []) -> void:
	if city == null:
		return
	var counts := roster_counts(combat, zone_ids)
	for z in counts:
		city.set_roster(z, int(counts[z]["alive"]), int(counts[z]["total"]))
	for g in gates:
		var parts := String(g).split(":")
		if parts.size() == 3 and parts[0] == "gate":
			city.set_gate(parts[1], parts[2])

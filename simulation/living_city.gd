class_name LivingCity
extends Node
## District pressure simulation. Advances one turn per 30 s of active play,
## on its own RNG stream so it can never desync combat or story.
## Autoload name: City.

const TURN_SECONDS := 30.0
const PANIC_FLOOR_MAX := 60.0  # M2-8
const RATES := {"stability": -1.5, "threat": 1.2, "panic": 0.8, "hope": -0.4}

signal city_event(text: String)

var rng := RandomNumberGenerator.new()
var turn := 0
var districts := {}
var panic_floor := 0.0  # M2-8: a wrong accusation raises it for good; saved
var names := {}  # record id -> the name a toast uses (the region's zone names, M1-18)
var model := 1   # 1: the slice street's constant rates (unchanged). 2: the region (M3-4, CityData).
var rosters := {}  # zone id -> {"alive": int, "total": int}; fed by the caller, never saved (M3-4)
var gates := {}    # zone id -> "open" | "sealed" | "marked"; saved in model 2 (M3-4)
var _accum := 0.0


## One pressure record per id with the starting values: "downtown" on the
## slice street, one per zone in the region (M1-8).
## p_names: id -> display name for toasts (main passes the region's zone
## names); an id without one falls back to id.capitalize(). p_model 2 only
## when the caller says so (the region, M3-4).
func setup(seed: String, zone_ids: Array = ["downtown"], p_names: Dictionary = {}, p_model: int = 1) -> void:
	names = p_names.duplicate()
	model = 2 if p_model == 2 else 1
	rosters = {}
	gates = {}
	rng = RandomNumberGenerator.new()
	rng.seed = hash("%s::city" % seed)
	turn = 0
	_accum = 0.0
	panic_floor = 0.0
	districts = {}
	for id in zone_ids:
		districts[String(id)] = {"stability": 80.0, "threat": 20.0, "panic": 25.0, "hope": 60.0, "failed": false}


## Called from the fixed simulation tick, only while gameplay is active.
func advance(dt: float) -> void:
	_accum += dt
	while _accum >= TURN_SECONDS:
		_accum -= TURN_SECONDS
		_turn()


## Every record moves; at most one toast per turn (M1-18), about the worst
## record: one that fell this turn before one losing civilians, then the
## lowest stability, then record order. Five zones falling in step would
## otherwise raise five toasts at once.
func _turn() -> void:
	if model == 2:
		_turn_v2()
		return
	turn += 1
	var worst := ""
	var worst_rank := 0
	var worst_stab := INF
	for id in districts.keys():
		var d: Dictionary = districts[id]
		if d["failed"]:
			continue
		for k in RATES.keys():
			d[k] = clampf(float(d[k]) + RATES[k], panic_floor if k == "panic" else 0.0, 100.0)
		var rank := 0
		if d["stability"] <= 0.0:
			d["failed"] = true
			rank = 2
		elif d["stability"] < 35.0:
			rank = 1
		if rank > worst_rank or (rank == worst_rank and rank > 0 and float(d["stability"]) < worst_stab):
			worst = String(id)
			worst_rank = rank
			worst_stab = float(d["stability"])
	if worst_rank == 2:
		city_event.emit("%s has fallen to the Gates." % display_name(worst))
	elif worst_rank == 1:
		city_event.emit("Civilian losses reported in %s." % display_name(worst))


## Model 2 (M3-4): threat follows the echoes standing and an open Gate; panic
## and hope follow threat; stability falls only while panic is high. The same
## toast rule as model 1, but a zone below 35 is announced once.
func _turn_v2() -> void:
	turn += 1
	var worst := ""
	var worst_rank := 0
	var worst_stab := INF
	for id in districts.keys():
		var d: Dictionary = districts[id]
		if d["failed"]:
			continue
		var threat_target := clampf(CityData.THREAT_BASE + CityData.THREAT_ROSTER * alive_share(String(id))
			+ (CityData.THREAT_GATE if String(gates.get(id, "")) == "open" else 0.0), 0.0, 100.0)
		d["threat"] = move_toward(float(d["threat"]), threat_target, CityData.THREAT_STEP)
		var panic_target := clampf(maxf(float(d["threat"]) * CityData.PANIC_PER_THREAT, panic_floor), 0.0, 100.0)
		d["panic"] = maxf(move_toward(float(d["panic"]), panic_target, CityData.PANIC_STEP), panic_floor)
		d["hope"] = move_toward(float(d["hope"]), clampf(100.0 - float(d["threat"]), 0.0, 100.0), CityData.HOPE_STEP)
		var stab := float(d["stability"])
		if float(d["panic"]) >= CityData.PANIC_HURTS:
			stab -= CityData.STABILITY_LOSS
		elif float(d["panic"]) <= CityData.PANIC_HEALS and stab < CityData.STABILITY_CAP:
			stab = minf(stab + CityData.STABILITY_GAIN, CityData.STABILITY_CAP)
		d["stability"] = clampf(stab, 0.0, 100.0)
		var rank := 0
		if float(d["stability"]) <= 0.0:
			d["failed"] = true
			rank = 2
		elif float(d["stability"]) < 35.0 and not bool(d.get("warned", false)):
			d["warned"] = true
			rank = 1
		if rank > worst_rank or (rank == worst_rank and rank > 0 and float(d["stability"]) < worst_stab):
			worst = String(id)
			worst_rank = rank
			worst_stab = float(d["stability"])
	if worst_rank == 2:
		city_event.emit("%s has fallen to the Gates." % display_name(worst))
	elif worst_rank == 1:
		city_event.emit("Civilian losses reported in %s." % display_name(worst))


## How many of a zone's echoes still stand (M3-4). total 0 counts as all standing.
func set_roster(zone_id: String, alive: int, total: int) -> void:
	rosters[zone_id] = {"alive": maxi(alive, 0), "total": maxi(total, 0)}


## "open" raises the zone's threat in model 2; any other state does not.
## Unknown zone ids are kept and ignored by the turn (M3-4).
func set_gate(zone_id: String, state: String) -> void:
	gates[zone_id] = state


## Share of the zone's echoes still standing, 0.0 to 1.0 (1.0 when never fed).
func alive_share(zone_id: String) -> float:
	var r: Dictionary = rosters.get(zone_id, {})
	if r.is_empty() or int(r.get("total", 0)) <= 0:
		return 1.0
	return clampf(float(r["alive"]) / float(r["total"]), 0.0, 1.0)


## "afraid", "hopeful" or "" (steady). Model 1 and unknown zones: always "".
func mood_of(zone_id: String) -> String:
	if model != 2 or not districts.has(zone_id):
		return ""
	var d: Dictionary = districts[zone_id]
	if bool(d["failed"]) or float(d["panic"]) >= CityData.MOOD_AFRAID_PANIC:
		return "afraid"
	if float(d["panic"]) < CityData.MOOD_HOPEFUL_PANIC and float(d["hope"]) >= CityData.MOOD_HOPEFUL_HOPE \
			and alive_share(zone_id) <= 1.0 - CityData.MOOD_HOPEFUL_CLEARED:
		return "hopeful"
	return ""


## Zone ids whose record has failed, in record order (M3-4).
func failed_zones() -> Array:
	var out: Array = []
	for id in districts:
		if bool(districts[id]["failed"]):
			out.append(String(id))
	return out


func display_name(id: String) -> String:
	return String(names.get(id, id.capitalize()))


func on_enemy_cleared(district_id: String) -> void:
	if model == 2:
		if districts.has(district_id):
			var r: Dictionary = districts[district_id]
			r["hope"] = clampf(float(r["hope"]) + CityData.CLEAR_HOPE, 0.0, 100.0)
			r["panic"] = clampf(maxf(float(r["panic"]) - CityData.CLEAR_PANIC, panic_floor), 0.0, 100.0)
		return
	if districts.has(district_id):
		var d: Dictionary = districts[district_id]
		d["threat"] = clampf(float(d["threat"]) - 2.0, 0.0, 100.0)
		d["hope"] = clampf(float(d["hope"]) + 1.0, 0.0, 100.0)


## A beat's "city" dictionary (M2-8): adds effect.stability (default 0) to the
## records listed in effect.zones, or to all records when there is no list.
## Unknown zone ids are skipped. Clamped to [0, 100]. No toast. M3-4: a
## "gate" string gate:<zone>:<state> calls set_gate (both models).
func apply_beat_effect(effect: Dictionary) -> void:
	var g := String(effect.get("gate", ""))
	if g != "":
		var parts := g.split(":")
		if parts.size() == 3 and parts[0] == "gate":
			set_gate(parts[1], parts[2])
	var delta := float(effect.get("stability", 0.0))
	if delta == 0.0:
		return
	var ids: Array = effect["zones"] if effect.get("zones") is Array else districts.keys()
	for id in ids:
		if districts.has(String(id)):
			var d: Dictionary = districts[String(id)]
			d["stability"] = clampf(float(d["stability"]) + delta, 0.0, 100.0)


## M3-5: a quest outcome's "city:<zone>:<key>:<delta>". key is stability,
## panic or hope; delta is clamped to [-NUDGE_MAX, NUDGE_MAX] and the value to
## [0, 100] (panic never below the floor). False for an unknown zone or key.
const NUDGE_KEYS := ["stability", "panic", "hope"]
const NUDGE_MAX := 20.0

func nudge(zone_id: String, key: String, delta: float) -> bool:
	if not districts.has(zone_id) or not NUDGE_KEYS.has(key):
		return false
	var d: Dictionary = districts[zone_id]
	var v := clampf(float(d.get(key, 0.0)) + clampf(delta, -NUDGE_MAX, NUDGE_MAX), 0.0, 100.0)
	if key == "panic":
		v = maxf(v, panic_floor)
	d[key] = v
	return true


## Raises the floor (clamped to [0, PANIC_FLOOR_MAX]) and lifts every record's panic to it.
func raise_panic_floor(step: float) -> void:
	panic_floor = clampf(panic_floor + step, 0.0, PANIC_FLOOR_MAX)
	for id in districts:
		var d: Dictionary = districts[id]
		d["panic"] = clampf(maxf(float(d["panic"]), panic_floor), 0.0, 100.0)


## Model 1's dictionary is byte-identical to before M3-4; model 2 adds
## "model" and "gates". rosters are never saved: the caller feeds them again.
func to_save() -> Dictionary:
	var out := {"turn": turn, "accum": _accum, "districts": districts.duplicate(true), "panic_floor": panic_floor}
	if model == 2:
		out["model"] = 2
		out["gates"] = gates.duplicate()
	return out


func apply_save(data: Dictionary) -> void:
	turn = int(data.get("turn", 0))
	_accum = float(data.get("accum", 0.0))
	panic_floor = clampf(float(data.get("panic_floor", 0.0)), 0.0, PANIC_FLOOR_MAX)
	var saved: Dictionary = data.get("districts", {})
	for id in saved.keys():
		districts[id] = saved[id]
	# The model stays as setup() set it (the caller knows the generation).
	var g = data.get("gates", {})
	if g is Dictionary:
		for z in g:
			if g[z] is String:
				gates[String(z)] = String(g[z])

class_name LivingCity
extends Node
## District pressure simulation. Advances one turn per 30 s of active play,
## on its own RNG stream so it can never desync combat or story.
## Autoload name: City.

const TURN_SECONDS := 30.0
const RATES := {"stability": -1.5, "threat": 1.2, "panic": 0.8, "hope": -0.4}

signal city_event(text: String)

var rng := RandomNumberGenerator.new()
var turn := 0
var districts := {}
var _accum := 0.0


## One pressure record per id with the starting values: "downtown" on the
## slice street, one per zone in the region (M1-8). M3-4 owns the rest.
func setup(seed: String, zone_ids: Array = ["downtown"]) -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = hash("%s::city" % seed)
	turn = 0
	_accum = 0.0
	districts = {}
	for id in zone_ids:
		districts[String(id)] = {"stability": 80.0, "threat": 20.0, "panic": 25.0, "hope": 60.0, "failed": false}


## Called from the fixed simulation tick, only while gameplay is active.
func advance(dt: float) -> void:
	_accum += dt
	while _accum >= TURN_SECONDS:
		_accum -= TURN_SECONDS
		_turn()


func _turn() -> void:
	turn += 1
	for id in districts.keys():
		var d: Dictionary = districts[id]
		if d["failed"]:
			continue
		for k in RATES.keys():
			d[k] = clampf(float(d[k]) + RATES[k], 0.0, 100.0)
		if d["stability"] <= 0.0:
			d["failed"] = true
			city_event.emit("%s has fallen to the Gates." % id.capitalize())
		elif d["stability"] < 35.0:
			city_event.emit("Civilian losses reported in %s." % id.capitalize())


func on_enemy_cleared(district_id: String) -> void:
	if districts.has(district_id):
		var d: Dictionary = districts[district_id]
		d["threat"] = clampf(float(d["threat"]) - 2.0, 0.0, 100.0)
		d["hope"] = clampf(float(d["hope"]) + 1.0, 0.0, 100.0)


func to_save() -> Dictionary:
	return {"turn": turn, "accum": _accum, "districts": districts.duplicate(true)}


func apply_save(data: Dictionary) -> void:
	turn = int(data.get("turn", 0))
	_accum = float(data.get("accum", 0.0))
	var saved: Dictionary = data.get("districts", {})
	for id in saved.keys():
		districts[id] = saved[id]

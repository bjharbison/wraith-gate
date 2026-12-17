class_name SoundMix
extends RefCounted
## M4-3: pure placement, variation and ambience targets, and the voice ledger.
## No node, no AudioServer, no RNG; the clock is always an argument.

## Who holds each voice: [{event, prio, start, end}] or {} when never used.
var _voices: Array = []
## event -> the ms of its last start.
var _last_start := {}


func _init() -> void:
	reset()


## offset: tile-space, source minus Clay. Screen-right in tile space is (cos yaw, -sin yaw), as in Iso.screen_to_tile_dir.
## {"audible": bool, "pan": -1.0..1.0, "db": float <= 0.0, "lane": int 0..4}.
static func place(offset: Vector2, yaw_deg: float = Iso.YAW_DEG) -> Dictionary:
	var yaw := deg_to_rad(yaw_deg)
	var right := Vector2(cos(yaw), -sin(yaw))
	var pan := clampf(offset.dot(right) / SoundData.PAN_TILES, -1.0, 1.0)
	var lane := clampi(roundi((pan + 1.0) * 2.0), 0, SoundData.LANES.size() - 1)
	var d := offset.length()
	var db := 0.0
	if d > SoundData.NEAR:
		var f := clampf((d - SoundData.NEAR) / (SoundData.EARSHOT - SoundData.NEAR), 0.0, 1.0)
		db = SoundData.FAR_DB * f
	return {"audible": d <= SoundData.EARSHOT, "pan": pan, "db": db, "lane": lane}


## n is the event's own play counter. h = hash("%s:%d" % [event, n]).
static func variation(event: String, row: Dictionary, n: int) -> Dictionary:
	var h: int = hash("%s:%d" % [event, n])
	var streams: Array = row.get("streams", [])
	var count := maxi(1, streams.size())
	var pitch := float(row.get("pitch", 1.0))
	var jitter := float(row.get("jitter", 0.0))
	return {"variant": posmod(h, count), "pitch": pitch * (1.0 + jitter * (float(posmod(h >> 8, 1001)) / 500.0 - 1.0))}


## Loop role -> wanted gain 0..1 for this context. Gains of 0 are left out.
## ctx keys: zone, inside, wet, katana, drones (Array of Vector2), listener (Vector2).
static func loop_targets(ctx: Dictionary) -> Dictionary:
	var out := {}
	var inside := bool(ctx.get("inside", false))
	var wet := clampf(float(ctx.get("wet", 0.0)), 0.0, 1.0)
	out[SoundData.bed_for(String(ctx.get("zone", "")), inside)] = 1.0
	if inside:
		if wet * SoundData.RAIN_INSIDE > 0.0:
			out["amb.rain_in"] = wet * SoundData.RAIN_INSIDE
	else:
		if wet > 0.0:
			out["amb.rain"] = wet
		var listener: Vector2 = ctx.get("listener", Vector2.ZERO)
		var g := 0.0
		for p in ctx.get("drones", []):
			g = maxf(g, 1.0 - listener.distance_to(p) / SoundData.DRONE_RADIUS)
		if g > 0.0:
			out["amb.gate"] = maxf(float(out.get("amb.gate", 0.0)), g)
	if bool(ctx.get("katana", false)):
		out["loop.katana_hum"] = 1.0
	return out


static func fade(gain: float, target: float, delta: float, fade_seconds: float) -> float:
	if fade_seconds <= 0.0:
		return target
	return move_toward(gain, target, delta / fade_seconds)


## A voice index or -1; see docs/specs/M4-3.md for the order of the rules.
func claim(event: String, row: Dictionary, now_ms: int, length_ms: int) -> int:
	if _last_start.has(event) and now_ms - int(_last_start[event]) < int(row.get("cooldown_ms", 0)):
		return -1
	if holders(event, now_ms) >= int(row.get("poly", 1)):
		return -1
	var prio := int(row.get("prio", 0))
	var pick := -1
	for i in _voices.size():
		if _free(i, now_ms):
			pick = i
			break
	if pick < 0:
		var best := -1
		for i in _voices.size():
			var v: Dictionary = _voices[i]
			if int(v["prio"]) >= prio:
				continue
			if best < 0 or int(v["prio"]) < int(_voices[best]["prio"]) \
					or (int(v["prio"]) == int(_voices[best]["prio"]) and int(v["start"]) < int(_voices[best]["start"])):
				best = i
		pick = best
	if pick < 0:
		return -1
	_voices[pick] = {"event": event, "prio": prio, "start": now_ms, "end": now_ms + maxi(0, length_ms)}
	_last_start[event] = now_ms
	return pick


func busy(now_ms: int) -> int:
	var n := 0
	for i in _voices.size():
		if not _free(i, now_ms):
			n += 1
	return n


func holders(event: String, now_ms: int) -> int:
	var n := 0
	for i in _voices.size():
		if not _free(i, now_ms) and String(_voices[i]["event"]) == event:
			n += 1
	return n


func reset() -> void:
	_voices = []
	for i in SoundData.VOICES:
		_voices.append({})
	_last_start = {}


func _free(i: int, now_ms: int) -> bool:
	var v: Dictionary = _voices[i]
	return v.is_empty() or int(v["end"]) <= now_ms

class_name SoundSynth
extends RefCounted
## M4-3: the generated sounds. Pure and static: a recipe becomes samples from
## fixed math, its only noise an RNG seeded from hash(role) and local to one
## samples() call, so the same role always gives the same floats. The only
## file in engine/audio/ that names an RNG.

const RATE_SFX := 22050
const RATE_BED := 11025
const PEAK := 0.8
const XFADE := 0.25               # seconds of a noise loop's tail folded into its head
const EDGE := 0.005               # seconds: a one-shot's first and last samples ramp from and to zero

const RECIPES := {
	"sfx.ui_tick": {"seconds": 0.05, "rate": RATE_SFX, "loop": false, "env": [0.002, 0.012], "layers": [{"t": "sine", "hz": 1320.0, "gain": 1.0}]},
	"sfx.ui_accept": {"seconds": 0.12, "rate": RATE_SFX, "loop": false, "env": [0.003, 0.04], "layers": [{"t": "sine", "hz": 660.0, "to": 990.0, "gain": 1.0}, {"t": "square", "hz": 1320.0, "gain": 0.15}]},
	"sfx.ui_cancel": {"seconds": 0.12, "rate": RATE_SFX, "loop": false, "env": [0.003, 0.04], "layers": [{"t": "sine", "hz": 660.0, "to": 440.0, "gain": 1.0}]},
	"sfx.clue": {"seconds": 0.45, "rate": RATE_SFX, "loop": false, "env": [0.005, 0.16], "layers": [{"t": "sine", "hz": 880.0, "gain": 0.8}, {"t": "sine", "hz": 1318.5, "gain": 0.5}, {"t": "sine", "hz": 1760.0, "gain": 0.25}]},
	"sfx.lie": {"seconds": 0.6, "rate": RATE_SFX, "loop": false, "env": [0.01, 0.2], "layers": [{"t": "saw", "hz": 196.0, "to": 147.0, "gain": 0.6}, {"t": "sine", "hz": 98.0, "gain": 0.8}]},
	"sfx.story_beat": {"seconds": 1.4, "rate": RATE_SFX, "loop": false, "env": [0.25, 0.45], "layers": [{"t": "sine", "hz": 55.0, "gain": 1.0}, {"t": "saw", "hz": 110.0, "gain": 0.25, "trem": [6.0, 0.5]}, {"t": "noise", "lp": 400.0, "hp": 60.0, "gain": 0.3}]},
	"sfx.gate_tear": {"seconds": 1.5, "rate": RATE_SFX, "loop": false, "env": [0.05, 0.5], "layers": [{"t": "noise", "lp": 3000.0, "hp": 300.0, "gain": 0.8, "trem": [23.0, 0.8]}, {"t": "saw", "hz": 220.0, "to": 41.0, "gain": 0.7}, {"t": "sine", "hz": 41.0, "gain": 0.8}]},
	"sfx.katana_swing": {"seconds": 0.32, "rate": RATE_SFX, "loop": false, "env": [0.04, 0.09], "layers": [{"t": "noise", "lp": 4000.0, "hp": 900.0, "gain": 0.8}, {"t": "saw", "hz": 180.0, "to": 320.0, "gain": 0.35, "trem": [55.0, 0.6]}]},
	"sfx.katana_hit": {"seconds": 0.3, "rate": RATE_SFX, "loop": false, "env": [0.002, 0.07], "layers": [{"t": "noise", "lp": 6000.0, "hp": 1500.0, "gain": 0.9}, {"t": "square", "hz": 740.0, "gain": 0.3}, {"t": "sine", "hz": 1480.0, "gain": 0.3}]},
	"sfx.clay_hurt": {"seconds": 0.28, "rate": RATE_SFX, "loop": false, "env": [0.003, 0.08], "layers": [{"t": "noise", "lp": 500.0, "hp": 60.0, "gain": 0.8}, {"t": "sine", "hz": 110.0, "to": 70.0, "gain": 1.0}]},
	"sfx.clay_down": {"seconds": 1.2, "rate": RATE_SFX, "loop": false, "env": [0.01, 0.4], "layers": [{"t": "sine", "hz": 110.0, "to": 36.0, "gain": 1.0}, {"t": "noise", "lp": 300.0, "hp": 40.0, "gain": 0.5}]},
	"sfx.aim_rise": {"seconds": 0.5, "rate": RATE_SFX, "loop": false, "env": [0.3, 0.08], "layers": [{"t": "sine", "hz": 520.0, "to": 1040.0, "gain": 0.8}, {"t": "square", "hz": 260.0, "to": 520.0, "gain": 0.15}]},
	"amb.rain": {"seconds": 3.0, "rate": RATE_SFX, "loop": true, "layers": [{"t": "noise", "lp": 5000.0, "hp": 1200.0, "gain": 1.0}, {"t": "noise", "lp": 700.0, "hp": 150.0, "gain": 0.35}]},
	"amb.rain_in": {"seconds": 3.0, "rate": RATE_BED, "loop": true, "layers": [{"t": "noise", "lp": 450.0, "hp": 80.0, "gain": 1.0}]},
	"amb.row": {"seconds": 4.0, "rate": RATE_BED, "loop": true, "layers": [{"t": "noise", "lp": 220.0, "hp": 40.0, "gain": 1.0}, {"t": "sine", "hz": 55.0, "gain": 0.35}, {"t": "sine", "hz": 82.5, "gain": 0.15, "trem": [0.25, 0.5]}]},
	"amb.helix": {"seconds": 4.0, "rate": RATE_BED, "loop": true, "layers": [{"t": "noise", "lp": 1800.0, "hp": 600.0, "gain": 0.25}, {"t": "sine", "hz": 100.0, "gain": 0.8}, {"t": "sine", "hz": 200.0, "gain": 0.25}, {"t": "sine", "hz": 300.0, "gain": 0.08}]},
	"amb.arcade": {"seconds": 4.0, "rate": RATE_BED, "loop": true, "layers": [{"t": "saw", "hz": 120.0, "gain": 0.35, "trem": [0.5, 0.3]}, {"t": "noise", "lp": 900.0, "hp": 200.0, "gain": 0.7, "trem": [0.25, 0.4]}, {"t": "sine", "hz": 60.0, "gain": 0.5}]},
	"amb.stacks": {"seconds": 4.0, "rate": RATE_BED, "loop": true, "layers": [{"t": "noise", "lp": 320.0, "hp": 50.0, "gain": 1.0, "trem": [0.25, 0.6]}, {"t": "sine", "hz": 82.5, "gain": 0.3}, {"t": "sine", "hz": 41.25, "gain": 0.4}]},
	"amb.canal": {"seconds": 4.0, "rate": RATE_BED, "loop": true, "layers": [{"t": "noise", "lp": 650.0, "hp": 120.0, "gain": 0.9, "trem": [0.5, 0.7]}, {"t": "sine", "hz": 49.0, "gain": 0.5}]},
	"amb.room": {"seconds": 4.0, "rate": RATE_BED, "loop": true, "layers": [{"t": "noise", "lp": 160.0, "hp": 40.0, "gain": 0.8}, {"t": "sine", "hz": 60.0, "gain": 0.3}]},
	"amb.gate": {"seconds": 4.0, "rate": RATE_BED, "loop": true, "layers": [{"t": "sine", "hz": 41.25, "gain": 1.0}, {"t": "sine", "hz": 43.5, "gain": 0.9}, {"t": "saw", "hz": 82.5, "gain": 0.2, "trem": [0.75, 0.8]}, {"t": "noise", "lp": 250.0, "hp": 30.0, "gain": 0.4, "trem": [0.25, 0.9]}]},
	"loop.katana_hum": {"seconds": 2.0, "rate": RATE_SFX, "loop": true, "layers": [{"t": "saw", "hz": 110.0, "gain": 0.5, "trem": [10.0, 0.3]}, {"t": "sine", "hz": 220.0, "gain": 0.5}, {"t": "sine", "hz": 330.0, "gain": 0.2}]},
}

static var _cache := {}


static func has(role: String) -> bool:
	return RECIPES.has(role)


static func is_loop(role: String) -> bool:
	return RECIPES.has(role) and bool(RECIPES[role].get("loop", false))


## Mono samples in -1..1, built from the recipe alone. Not cached. Same role, same floats.
static func samples(role: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if not RECIPES.has(role):
		return out
	var r: Dictionary = RECIPES[role]
	var seconds := float(r["seconds"])
	var rate := int(r["rate"])
	var loop := bool(r.get("loop", false))
	var n := roundi(seconds * rate)
	out.resize(n)
	out.fill(0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(role)
	var x := roundi(XFADE * rate) if loop else 0
	for layer in r["layers"]:
		var gain := float(layer.get("gain", 1.0))
		var part := PackedFloat32Array()
		part.resize(n)
		if String(layer["t"]) == "noise":
			var raw := _noise(rng, n + x, rate, float(layer["lp"]), float(layer["hp"]))
			for i in n:
				part[i] = raw[i]
			if loop:
				for i in x:
					var w := float(i) / float(x)
					part[i] = raw[i] * w + raw[n + i] * (1.0 - w)
		else:
			_tone(part, n, rate, seconds, loop, layer)
		var trem = layer.get("trem", null)
		var t_hz := 0.0
		var depth := 0.0
		if trem is Array and trem.size() == 2:
			t_hz = float(trem[0])
			depth = float(trem[1])
			if loop:
				t_hz = _snap(t_hz, seconds)
		for i in n:
			var amp := 1.0
			if depth > 0.0:
				var t := float(i) / rate
				amp = 1.0 - depth * (0.5 - 0.5 * cos(TAU * t_hz * t))
			out[i] += part[i] * amp * gain
	if not loop:
		var env: Array = r.get("env", [0.001, seconds])
		var attack := maxf(float(env[0]), 0.000001)
		var decay := maxf(float(env[1]), 0.000001)
		for i in n:
			var t := float(i) / rate
			out[i] *= minf(t / attack, 1.0) * exp(-maxf(t - attack, 0.0) / decay)
	var mean := 0.0
	for i in n:
		mean += out[i]
	mean /= maxf(float(n), 1.0)
	var peak := 0.0
	for i in n:
		out[i] -= mean
		peak = maxf(peak, absf(out[i]))
	if peak > 0.0:
		var k := PEAK / peak
		for i in n:
			out[i] *= k
	if not loop:
		var e := maxi(1, roundi(EDGE * rate))
		for i in mini(e, n):
			var w := float(i) / float(e)
			out[i] *= w
			out[n - 1 - i] *= w
	return out


## 16-bit mono AudioStreamWAV at the recipe's rate (loops: LOOP_FORWARD, loop_begin 0,
## loop_end = sample count). Cached per role.
static func build(role: String) -> AudioStreamWAV:
	if _cache.has(role):
		return _cache[role]
	if not RECIPES.has(role):
		return null
	var r: Dictionary = RECIPES[role]
	var w := to_wav(samples(role), int(r["rate"]), bool(r.get("loop", false)))
	_cache[role] = w
	return w


static func to_wav(s: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, clampi(roundi(s[i] * 32767.0), -32768, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.stereo = false
	w.mix_rate = rate
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w


## Sum of every recipe's length in seconds (docs/PERF.md).
static func seconds_total() -> float:
	var t := 0.0
	for role in RECIPES:
		t += float(RECIPES[role]["seconds"])
	return t


## A whole number of cycles over the loop.
static func _snap(hz: float, seconds: float) -> float:
	return roundf(hz * seconds) / seconds


static func _noise(rng: RandomNumberGenerator, count: int, rate: int, lp: float, hp: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(count)
	var a_lp := 1.0 - exp(-TAU * lp / rate)
	var a_hp := 1.0 - exp(-TAU * hp / rate)
	var y_lp := 0.0
	var y_hp := 0.0
	for i in count:
		var v := rng.randf() * 2.0 - 1.0
		y_lp += a_lp * (v - y_lp)
		y_hp += a_hp * (v - y_hp)
		out[i] = y_lp - y_hp
	return out


static func _tone(part: PackedFloat32Array, n: int, rate: int, seconds: float, loop: bool, layer: Dictionary) -> void:
	var kind := String(layer["t"])
	var hz := float(layer["hz"])
	var to := float(layer.get("to", hz))
	if loop:
		hz = _snap(hz, seconds)
		to = hz
	var phase := 0.0
	for i in n:
		var f := hz + (to - hz) * (float(i) / maxf(float(n - 1), 1.0))
		var p := fposmod(phase, TAU)
		var v := 0.0
		match kind:
			"sine":
				v = sin(p)
			"saw":
				v = p / PI - 1.0
			"square":
				v = 1.0 if p < PI else -1.0
		part[i] = v
		phase += TAU * f / rate

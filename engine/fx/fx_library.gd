class_name FxLibrary
extends RefCounted
## Effect definitions as data, and the factory that builds one emitter from a
## definition (M1-7). Presentation only: particle spread is the renderer's own
## randomness and no script here calls an RNG.
##
## "color" names a Palette constant; "ROLE" means the caller passes the role
## colour to FxPool.play. "light" above 0 adds an OmniLight3D child "Flash".
## "speed" is [min, max] in units per second; "gravity" is along world Y.

const EFFECTS := {
	"spark_pulse":   {"pool": 12, "amount": 10, "lifetime": 0.25, "speed": [2.0, 5.0], "spread": 55.0,
		"gravity": -6.0, "size": 0.05, "color": "CYAN", "energy": 3.0, "light": 0.8},
	"spark_katana":  {"pool": 8, "amount": 14, "lifetime": 0.3, "speed": [3.0, 7.0], "spread": 70.0,
		"gravity": -6.0, "size": 0.06, "color": "MAGENTA", "energy": 3.5, "light": 1.0},
	"spark_wall":    {"pool": 8, "amount": 6, "lifetime": 0.2, "speed": [1.5, 3.5], "spread": 80.0,
		"gravity": -8.0, "size": 0.04, "color": "YELLOW", "energy": 2.0, "light": 0.0},
	"hurt_burst":    {"pool": 4, "amount": 8, "lifetime": 0.3, "speed": [1.5, 4.0], "spread": 180.0,
		"gravity": -3.0, "size": 0.06, "color": "RED", "energy": 2.5, "light": 0.6},
	"defeat_burst":  {"pool": 6, "amount": 24, "lifetime": 0.6, "speed": [1.0, 4.5], "spread": 180.0,
		"gravity": 1.5, "size": 0.07, "color": "ROLE", "energy": 2.5, "light": 1.2},
	"muzzle_pulse":  {"pool": 4, "amount": 1, "lifetime": 0.05, "speed": [0.0, 0.0], "spread": 0.0,
		"gravity": 0.0, "size": 0.35, "color": "CYAN", "energy": 5.0, "light": 2.0},
	"muzzle_enemy":  {"pool": 4, "amount": 1, "lifetime": 0.06, "speed": [0.0, 0.0], "spread": 0.0,
		"gravity": 0.0, "size": 0.3, "color": "YELLOW", "energy": 4.0, "light": 1.5},
	"dash_trail":    {"pool": 3, "amount": 12, "lifetime": 0.25, "speed": [0.0, 0.3], "spread": 20.0,
		"gravity": 0.0, "size": 0.12, "color": "CYAN", "energy": 1.5, "light": 0.0},
	"pickup_heal":   {"pool": 2, "amount": 12, "lifetime": 0.5, "speed": [0.8, 2.2], "spread": 40.0,
		"gravity": 2.0, "size": 0.06, "color": "HEALTH", "energy": 2.5, "light": 0.0},
	# The Cyberdeck (M3-7): the Hack landing, and each burn tick.
	"spark_hack":    {"pool": 4, "amount": 12, "lifetime": 0.3, "speed": [1.0, 3.0], "spread": 180.0,
		"gravity": 0.0, "size": 0.05, "color": "CYAN", "energy": 3.0, "light": 0.8},
	"burn_tick":     {"pool": 8, "amount": 4, "lifetime": 0.25, "speed": [0.5, 1.5], "spread": 60.0,
		"gravity": 2.0, "size": 0.04, "color": "GREEN", "energy": 2.0, "light": 0.0},
	# The Aperture Warden (M3-9): the nova's ring of sparks, a pylon breaking.
	"nova_burst":    {"pool": 2, "amount": 40, "lifetime": 0.45, "speed": [6.0, 9.0], "spread": 90.0,
		"gravity": 0.0, "size": 0.07, "color": "RED", "energy": 3.0, "light": 1.5},
	"pylon_break":   {"pool": 3, "amount": 28, "lifetime": 0.6, "speed": [1.5, 5.0], "spread": 180.0,
		"gravity": -4.0, "size": 0.07, "color": "PYLON_GLOW", "energy": 3.0, "light": 1.2},
}

## Effects that emit over their lifetime instead of in one burst, so an emitter
## the view moves along with Clay leaves a trail.
const TRAILING := {"dash_trail": true}
## On a low light budget (Deck) only these keep their Flash light.
const LOW_BUDGET_FLASHES := ["muzzle_pulse", "spark_katana"]
const FLASH_RANGE := 3.0

const RAIN := {"amount": 900, "lifetime": 0.9, "direction": Vector3(-0.15, -1.0, 0.1), "speed": [16.0, 20.0],
	"box": Vector3(17.0, 0.5, 17.0), "streak": Vector2(0.02, 0.5), "alpha": 0.35, "preprocess": 1.0}
const STEAM := {"amount": 14, "lifetime": 2.2, "speed": [0.5, 0.9], "spread": 18.0, "grow": [0.3, 1.4],
	"size": 0.9, "alpha": 0.22, "preprocess": 2.0}


static func scaled_amount(amount: int, scale: float) -> int:
	return maxi(1, int(round(amount * scale)))


## One idle one-shot emitter for effect (null for an unknown name). with_light
## false leaves out the Flash light (the pool decides by the light budget).
static func build(effect: String, scale: float, with_light := true) -> CPUParticles3D:
	if not EFFECTS.has(effect):
		return null
	var d: Dictionary = EFFECTS[effect]
	var p := CPUParticles3D.new()
	p.name = effect
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.0 if TRAILING.has(effect) else 1.0
	p.local_coords = false
	p.amount = scaled_amount(int(d["amount"]), scale)
	p.lifetime = float(d["lifetime"])
	p.direction = Vector3.UP
	p.spread = float(d["spread"])
	p.gravity = Vector3(0.0, float(d["gravity"]), 0.0)
	p.initial_velocity_min = float(d["speed"][0])
	p.initial_velocity_max = float(d["speed"][1])
	p.damping_min = 1.0
	p.damping_max = 2.0
	var quad := QuadMesh.new()
	quad.size = Vector2(float(d["size"]), float(d["size"])) * 2.0  # the soft dot's bright core is half its width
	p.mesh = quad
	var col := Color.WHITE if d["color"] == "ROLE" else Palette.get_color(String(d["color"]))
	p.material_override = MaterialLibrary.particle(col, float(d["energy"]))
	p.color_ramp = _fade_ramp()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if with_light and float(d["light"]) > 0.0:
		var l := OmniLight3D.new()
		l.name = "Flash"
		l.light_color = col
		l.light_energy = float(d["light"])
		l.omni_range = FLASH_RANGE
		l.shadow_enabled = false
		l.visible = false
		p.add_child(l)
	return p


static func build_steam(scale := 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "steam"
	p.amount = scaled_amount(int(STEAM["amount"]), scale)
	p.lifetime = float(STEAM["lifetime"])
	p.preprocess = float(STEAM["preprocess"])
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = float(STEAM["spread"])
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = float(STEAM["speed"][0])
	p.initial_velocity_max = float(STEAM["speed"][1])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, float(STEAM["grow"][0])))
	grow.add_point(Vector2(1.0, float(STEAM["grow"][1])))
	grow.max_value = 2.0
	p.scale_amount_curve = grow
	var quad := QuadMesh.new()
	quad.size = Vector2(float(STEAM["size"]), float(STEAM["size"]))
	p.mesh = quad
	p.material_override = MaterialLibrary.steam(Palette.STEAM, float(STEAM["alpha"]))
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color(1, 1, 1, 1))
	ramp.add_point(0.6, Color(1, 1, 1, 0.7))
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	return p


static func build_rain(scale: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "rain"
	p.amount = scaled_amount(int(RAIN["amount"]), scale)
	p.lifetime = float(RAIN["lifetime"])
	p.preprocess = float(RAIN["preprocess"])
	p.local_coords = false
	p.direction = (RAIN["direction"] as Vector3).normalized()
	p.spread = 0.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = float(RAIN["speed"][0])
	p.initial_velocity_max = float(RAIN["speed"][1])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = RAIN["box"]
	var quad := QuadMesh.new()
	quad.size = RAIN["streak"]
	p.mesh = quad
	p.material_override = MaterialLibrary.rain(Palette.RAIN, float(RAIN["alpha"]))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	return p


static var _ramp: Gradient


static func _fade_ramp() -> Gradient:
	if _ramp == null:
		_ramp = Gradient.new()
		_ramp.set_color(0, Color(1, 1, 1, 1))
		_ramp.set_color(1, Color(1, 1, 1, 0))
	return _ramp

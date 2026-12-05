class_name Weather
extends Node3D
## Rain over the view and steam at the street vents (M1-7). It always rains in
## v0.1; setup also makes the street wet through MaterialLibrary.set_wet, the
## seam for a dry interior or a later beat. Rain splashes are the wet-street
## shader's rings, so there is no splash emitter.

## Units above the camera focus where the rain box sits.
const RAIN_HEIGHT := 12.0

var rain: CPUParticles3D
var steam: Array = []  # CPUParticles3D, one per district["steam_vents"] cell
var particles_scale := 1.0
var _reduced := false


func setup(district: Dictionary, p_scale: float) -> void:
	particles_scale = p_scale
	rain = FxLibrary.build_rain(particles_scale)
	add_child(rain)
	for cell in district.get("steam_vents", []):
		var s := FxLibrary.build_steam(particles_scale)
		s.position = Iso.to_world(Iso.cell_center(cell), 0.05)
		add_child(s)
		steam.append(s)
	_apply_amounts()
	MaterialLibrary.set_wet(1.0)


## Call each frame: the rain box stays over the view, so its cost is the same
## anywhere on a 160x120 region.
func follow(camera_focus: Vector3) -> void:
	if rain != null:
		rain.position = camera_focus + Vector3(0.0, RAIN_HEIGHT, 0.0)


## The quality preset's particles_scale.
func set_particles_scale(p_scale: float) -> void:
	particles_scale = p_scale
	_apply_amounts()


## Reduced motion halves the rain; steam stays.
func set_reduced_motion(on: bool) -> void:
	_reduced = on
	_apply_amounts()


func _apply_amounts() -> void:
	if rain == null:
		return
	var want := FxLibrary.scaled_amount(int(FxLibrary.RAIN["amount"]), particles_scale * (0.5 if _reduced else 1.0))
	if rain.amount != want:
		rain.amount = want  # restarts the emitter, so only on a change
	for s in steam:
		var n := FxLibrary.scaled_amount(int(FxLibrary.STEAM["amount"]), particles_scale)
		if s.amount != n:
			s.amount = n

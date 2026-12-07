class_name CameraRig
extends Node3D
## Orthographic isometric camera. The pivot follows the target smoothly; the
## camera child holds the fixed angle. Zoom changes Camera3D.size. Shake is a
## screen-space offset (h/v_offset), deterministic, and off in reduced motion.
## Buildings between camera and Clay fade (collision layer 2 only), and so do
## buildings that hide a nearby enemy that is after him (M1-12).

const ZOOM_MIN := 10.0
const ZOOM_MAX := 26.0
const OCCLUDER_LAYER := 2
const FADED_ALPHA := 0.22
## Points the occlusion rays aim at, as (right, up) offsets in metres along the
## camera's own axes from Clay's feet: middle, head, feet, both shoulders a bit
## wide. A building fades as soon as it hides any of them, so it is already
## see-through when he steps behind it (playtest 2026-12-05).
const OCCLUSION_PROBES := [
	Vector2(0.0, 0.9), Vector2(0.0, 2.0), Vector2(0.0, 0.15),
	Vector2(-1.1, 0.9), Vector2(1.1, 0.9),
]
## Seconds of Clay's movement to look ahead with one more ray, so a building he
## is walking toward fades before he reaches it.
const OCCLUSION_LEAD := 0.35
## A ray that first meets a building this close to its aim point has run into
## the wall Clay is standing against (a side probe ends inside it), not into a
## building in front of him. Any real occluder is at least 2 tiles thick, so the
## ray enters it well over this far from the aim. (Design run 2026-12-06: the
## Paper Lantern faded whenever Clay stood at its door.)
const PROBE_INSIDE := 1.0
## Enemies the camera keeps in sight (M1-12): an aggro enemy, or one showing a
## telegraph, within this many tiles of Clay. One ray each, nearest first, at
## most WATCH_MAX a frame, so nothing winds up unseen in a 2-tile alley.
const WATCH_RADIUS := 14.0
const WATCH_MAX := 6
## Height of an enemy ray's aim above its feet (its middle).
const ENEMY_AIM_UP := 0.9
## A ray that passes through several buildings fades them all, up to this many.
const MAX_LAYERS := 4

var target: Node3D
## The simulation the enemy rays read (M1-12). Read-only; null in fixtures and
## tests that have no fight, which then fade for Clay alone.
var combat: CombatSystem
## Off only for the before shot of --fixture=hidden_bruiser:off.
var watch_enemies := true
var camera: Camera3D
var yaw_deg := Iso.YAW_DEG
var zoom := 18.0
var follow_rate := 8.0
var reduced_motion := false

var _shake_time := 0.0
var _shake_dur := 0.0
var _shake_amp := 0.0
var _faded := {}  # StaticBody3D -> true
var _last_target_pos := Vector3.ZERO
var _target_vel := Vector3.ZERO


func _ready() -> void:
	# Player setting (M0-8); read by path so the rig still works without the autoload.
	var settings := get_node_or_null("/root/Settings")
	if settings:
		reduced_motion = bool(settings.get_value("reduced_motion"))
	rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom
	camera.near = 0.5
	camera.far = 200.0
	camera.rotation_degrees = Vector3(Iso.PITCH_DEG, 0.0, 0.0)
	camera.position = Basis.from_euler(Vector3(deg_to_rad(Iso.PITCH_DEG), 0.0, 0.0)) * Vector3(0.0, 0.0, 50.0)
	add_child(camera)
	camera.current = true


func snap_to_target() -> void:
	if target:
		global_position = target.global_position


func zoom_by(step: float) -> void:
	zoom = clampf(zoom + step, ZOOM_MIN, ZOOM_MAX)


func shake(strength: float) -> void:
	if reduced_motion:
		return
	_shake_amp = maxf(_shake_amp if _shake_time > 0.0 else 0.0, 0.12 * strength)
	_shake_dur = 0.18
	_shake_time = _shake_dur


func _process(delta: float) -> void:
	if target:
		global_position = global_position.lerp(target.global_position, 1.0 - exp(-follow_rate * delta))
	camera.size = lerpf(camera.size, zoom, 1.0 - exp(-10.0 * delta))
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var k := _shake_time / _shake_dur
		var t := _shake_dur - _shake_time
		camera.h_offset = sin(t * 67.0) * _shake_amp * k
		camera.v_offset = cos(t * 53.0) * _shake_amp * k
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
	_update_occlusion()


## Whether a ray hit on the way to an aim point is a building in front of it.
static func is_occluding(hit: Vector3, aim: Vector3) -> bool:
	return hit.distance_to(aim) >= PROBE_INSIDE


## Tile positions of the enemies whose buildings should fade: alive, in the
## space being simulated, aggro or showing a telegraph (windup, or a melee
## attack, as WorldView3D draws it), within WATCH_RADIUS of Clay; nearest
## first (ties by list order), at most WATCH_MAX. Pure: reads, never writes.
static func watch_targets(clay: Vector2, enemies: Array, space: String) -> Array:
	var near: Array = []
	for i in enemies.size():
		var e: Dictionary = enemies[i]
		if not e["alive"] or String(e.get("space", "")) != space:
			continue
		var state := String(e["state"])
		if not (e["aggro"] or state == "windup" or state == "attack"):
			continue
		var d: float = clay.distance_to(e["pos"])
		if d <= WATCH_RADIUS:
			near.append([d, i, e["pos"]])
	near.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = []
	for n in near.slice(0, WATCH_MAX):
		out.append(n[2])
	return out


## One aim point per watched enemy, at its middle.
static func enemy_aims(tiles: Array) -> Array[Vector3]:
	var aims: Array[Vector3] = []
	for t in tiles:
		aims.append(Iso.to_world(t, ENEMY_AIM_UP))
	return aims


## The occluders hiding any aim point: a ray from aim + back to aim, through up
## to MAX_LAYERS buildings, each hit passed through is_occluding so a ray that
## ends inside a wall does not fade it. cast(from, to, exclude) returns an
## intersect_ray result; a callable so the rule is testable without physics.
static func occluders_for(aims: Array, back: Vector3, cast: Callable) -> Dictionary:
	var hits := {}
	for to in aims:
		var exclude: Array = []
		for i in MAX_LAYERS:
			var r: Dictionary = cast.call(to + back, to, exclude)
			if r.is_empty() or not is_occluding(r["position"], to):
				break
			hits[r["collider"]] = true
			exclude.append(r["rid"])
	return hits


func _update_occlusion() -> void:
	if target == null or not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	var base := target.global_position
	var dt := get_process_delta_time()
	if dt > 0.0:
		var v := (base - _last_target_pos) / dt
		_target_vel = Vector3.ZERO if v.length() > 40.0 else v  # a teleport or load is not movement
	_last_target_pos = base
	var right := camera.global_transform.basis.x
	var back := camera.global_transform.basis.z * 60.0
	var aims: Array[Vector3] = []
	for o in OCCLUSION_PROBES:
		aims.append(base + right * o.x + Vector3.UP * o.y)
	var flat_vel := Vector3(_target_vel.x, 0.0, _target_vel.z)
	if flat_vel.length() > 0.5:
		aims.append(base + flat_vel * OCCLUSION_LEAD + Vector3.UP * 0.9)
	if watch_enemies and combat != null and not combat.player.is_empty():
		aims.append_array(enemy_aims(watch_targets(combat.player["pos"], combat.enemies, combat.space)))
	var cast := func(from: Vector3, to: Vector3, exclude: Array) -> Dictionary:
		var q := PhysicsRayQueryParameters3D.create(from, to, OCCLUDER_LAYER)
		var ex: Array[RID] = []
		ex.assign(exclude)
		q.exclude = ex
		return space.intersect_ray(q)
	var hits := occluders_for(aims, back, cast)
	for body in _faded.keys():
		if not is_instance_valid(body):
			_faded.erase(body)  # its zone was streamed out while faded
			continue
		if not hits.has(body):
			_set_fade(body, false)
			_faded.erase(body)
	for body in hits.keys():
		if not _faded.has(body):
			_set_fade(body, true)
			_faded[body] = true


## Code-built parts fade by editing their own (unique) materials. Kit meshes
## share their materials with the whole game, so they fade by putting a cached
## transparent twin in material_override and restore by clearing it (every city
## kit mesh has one surface; restyle's surface overrides sit underneath).
func _set_fade(body: Object, faded: bool) -> void:
	if not is_instance_valid(body):
		return
	for m in body.get_meta("fade_materials", []):
		MaterialLibrary.set_fade(m, faded, FADED_ALPHA)
	for mesh in body.get_meta("fade_meshes", []):
		if not is_instance_valid(mesh):
			continue
		var mi: MeshInstance3D = mesh
		if faded:
			mi.material_override = null
			mi.material_override = MaterialLibrary.faded(mi.get_active_material(0), FADED_ALPHA)
		else:
			mi.material_override = null

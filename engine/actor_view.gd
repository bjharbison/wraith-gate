class_name ActorView
extends Node3D
## One drawn character (M1-6). Wraps a CharacterKit body, or the PrimitiveKit
## stand-in when the role has no model, and exposes the actor contract's child
## names (Body, Ring, Telegraph, Bar) directly under itself.
##
## The simulation is the clock. pick_player / pick_enemy turn simulation state
## into a pick {logical, mode, t, speed}; apply() poses the clip. Anything with
## frame data is *seeked* to the fraction its frame counter gives, so windup,
## active and recovery in CombatData always match the pose, at any frame rate,
## in hit-stop and while paused. Only looping movement clips (idle, walk, run)
## advance on their own, on a clock kept here (the kit's clips are not marked
## as loops and the imported resources are shared, so they are never edited).
## The picks are static and read plain dictionaries: the view never writes the sim.

## Fraction of each logical clip where its contact pose is. Measured by stepping
## each clip in 5% steps and taking the frame where the right hand slot is
## furthest forward (slash, smash, punch, shoot, cast) or the arm is raised
## (shoot_heavy); aim holds its raised pose from 0.35 to the end, so its windup
## runs the whole clip. The spec's first guesses were slash 0.4, shoot 0.15,
## shoot_heavy 0.2 and cast 0.5.
const HIT_FRACTION := {
	"slash": 0.2, "shoot": 0.25, "smash": 0.5, "punch": 0.35,
	"aim": 1.0, "shoot_heavy": 0.25, "cast": 0.3,
}
const DEFAULT_HIT := 0.5
## How much of the clip after the hit pose the active frames cover: an enemy's
## attack state and a player verb's active window.
const ENEMY_ACTIVE_SPAN := 0.3
const PLAYER_ACTIVE_SPAN := 0.15
## Tiles per second a movement clip shows at speed 1.
const CLIP_PACE := {"walk": 2.5, "run": 5.0}
## Below this Clay counts as standing (0.01 tiles per 60 Hz frame).
const MOVE_MIN_SPEED := 0.6
## Clay's run clip plays at most this fast: sprint speed (M1-14).
const MOVE_CLIP_MAX := CombatData.SPRINT_MULT_MAX
## The flash frames CombatSystem gives a hurt Clay.
const PLAYER_FLASH_FRAMES := 8.0

var role := ""
var model_role := ""
var anim: AnimationPlayer  # null when the fallback primitive is in use
var accessories := {}  # accessory name -> BoneAttachment3D
var _loop_clip := ""
var _loop_time := 0.0


## CharacterKit body, else the PrimitiveKit stand-in, else null.
static func create(p_role: String) -> ActorView:
	var inner := BossKit.build(p_role) if CombatData.is_boss_role(p_role.trim_prefix("char.")) else null  # M3-9
	if inner == null:
		inner = CharacterKit.build(p_role)
	if inner == null:
		inner = PrimitiveKit.build(p_role)
	if inner == null:
		return null
	var v := ActorView.new()
	v.name = p_role.trim_prefix("char.").capitalize()
	v.role = p_role
	for c in inner.get_children():
		inner.remove_child(c)
		v.add_child(c)
	for key in inner.get_meta_list():
		v.set_meta(key, inner.get_meta(key))
	inner.free()
	v.accessories = v.get_meta("accessories", {})
	if v.has_meta("accessories"):  # a kit body (CharacterKit), even with no accessories (M2-4 people)
		v.model_role = String(AssetTable.CHARACTERS[p_role]["model"])
		var players := v.get_node("Body").find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty():
			v.anim = players[0]
	return v


## The logical clip (ANIMATIONS key) a role uses for a view key; the key itself
## when the role has no entry.
static func clip_for(p_role: String, key: String) -> String:
	var C: Dictionary = AssetTable.CHARACTERS.get(p_role, {})
	return String(C.get("anims", {}).get(key, key))


static func hit_fraction(clip: String) -> float:
	return float(HIT_FRACTION.get(clip, DEFAULT_HIT))


static func _pick(logical: String, mode: String, t: float = 0.0, speed: float = 1.0) -> Dictionary:
	return {"logical": logical, "mode": mode, "t": clampf(t, 0.0, 1.0), "speed": speed}


## tiles_per_sec: how fast Clay's drawn position moved this frame (view state,
## kept by WorldView3D).
static func pick_player(p: Dictionary, tiles_per_sec: float = 0.0) -> Dictionary:
	if float(p["hp"]) <= 0.0:
		return _pick("down", "hold", 1.0)
	if int(p["dash_frames"]) > 0:
		return _pick("dash", "seek", 1.0 - float(p["dash_frames"]) / float(CombatData.DASH["frames"]))
	var a: Dictionary = p["action"]
	if not a.is_empty():
		var verb := String(a["verb"])
		var V: Dictionary = CombatData.VERBS[verb]
		var h := hit_fraction(clip_for("char.clay", verb))
		return _pick(verb, "seek", action_fraction(int(a["frame"]), V["startup"], V["active"], V["recovery"], h))
	if int(p["flash"]) > 0:
		return _pick("hurt", "seek", 1.0 - float(p["flash"]) / PLAYER_FLASH_FRAMES)
	if tiles_per_sec > MOVE_MIN_SPEED:
		return _pick("move", "loop", 0.0, clampf(tiles_per_sec / float(CombatData.PLAYER["speed"]), 0.5, MOVE_CLIP_MAX))
	return _pick("idle", "loop")


static func pick_enemy(e: Dictionary) -> Dictionary:
	if not e["alive"]:
		return _pick("down", "hold", 1.0)
	if CombatData.is_boss_role(String(e["role"])):
		return _pick("idle", "loop")  # M3-9: BossKit bodies have no clips; WorldView3D poses them

	var char_role := "char." + String(e["role"])
	var R: Dictionary = CombatData.ROLES.get(e["role"], {})
	var f := float(e["state_frame"])
	match String(e["state"]):
		"stagger":
			return _pick("stagger", "seek", f / maxf(1.0, float(e["stagger_frames"])))
		"windup":
			var hw := hit_fraction(clip_for(char_role, "windup"))
			return _pick("windup", "seek", hw * f / maxf(1.0, float(CombatSystem.windup_frames_of(e))))
		"attack":
			var ha := hit_fraction(clip_for(char_role, "attack"))
			return _pick("attack", "seek", ha + (1.0 - ha) * ENEMY_ACTIVE_SPAN * f / maxf(1.0, float(R.get("active", 1))))
		"recover":
			var hr := hit_fraction(clip_for(char_role, "attack"))
			var end := hr + (1.0 - hr) * ENEMY_ACTIVE_SPAN
			return _pick("attack", "seek", end + (1.0 - end) * f / maxf(1.0, float(R.get("recover", 1))))
		"pursue", "return", "vanish":  # M3-10: a faded Stalker still runs
			var pace := float(CLIP_PACE.get(clip_for(char_role, "move"), R.get("speed", 1.0)))
			return _pick("move", "loop", 0.0, clampf(float(R.get("speed", pace)) / pace, 0.5, 1.5))
	return _pick("idle", "loop")


## Startup runs the clip 0 -> clip_hit_fraction, so the hit pose lands exactly on
## the last startup frame; the active frames advance a further 15% of the rest;
## recovery runs to the end of the clip.
static func action_fraction(frame: int, startup: int, active: int, recovery: int,
		clip_hit_fraction: float) -> float:
	var h := clip_hit_fraction
	if frame <= startup:
		return h if startup <= 0 else h * float(frame) / float(startup)
	var after_active := h + (1.0 - h) * PLAYER_ACTIVE_SPAN
	if frame <= startup + active:
		return h + (after_active - h) * float(frame - startup) / float(maxi(1, active))
	var r := float(frame - startup - active) / float(maxi(1, recovery))
	return minf(1.0, after_active + (1.0 - after_active) * r)


## The only place that touches the AnimationPlayer. Does nothing for the
## fallback primitive.
func apply(pick: Dictionary, delta: float) -> void:
	if anim == null:
		return
	var clip := AssetTable.animation(model_role, clip_for(role, String(pick["logical"])))
	if clip == "" or not anim.has_animation(clip):
		return
	var length := anim.get_animation(clip).length
	match String(pick["mode"]):
		"loop":
			if _loop_clip != clip:
				_loop_clip = clip
				_loop_time = 0.0
			else:
				_loop_time = fposmod(_loop_time + delta * float(pick["speed"]), length)
			_pose(clip, _loop_time)
		"hold":
			_loop_clip = ""
			_pose(clip, length)
		_:
			_loop_clip = ""
			_pose(clip, clampf(float(pick["t"]), 0.0, 1.0) * length)


func _pose(clip: String, time: float) -> void:
	if anim.assigned_animation != clip or anim.is_playing():
		anim.play(clip)
		anim.pause()
	anim.seek(time, true)


## Clay: the katana or the pulse gun, never both. deck (M3-7): during a Hack
## cast only the Cyberdeck shows, and neither weapon.
func show_weapon(katana: bool, deck := false) -> void:
	for proxy in ["Body/Gun", "Body/Blade"]:
		var n := get_node_or_null(proxy)
		if n:
			n.visible = not deck and katana == (proxy == "Body/Blade")
	if accessories.has("pulse_gun"):
		accessories["pulse_gun"].visible = not katana and not deck
	if accessories.has("katana"):
		accessories["katana"].visible = katana and not deck
	if accessories.has("deck_cyan"):
		accessories["deck_cyan"].visible = deck


func weapon_visible(verb: String) -> bool:
	if verb == "cyberdeck":
		return accessories.has("deck_cyan") and accessories["deck_cyan"].visible
	var acc := "katana" if verb == "katana" else "pulse_gun"
	if accessories.has(acc):
		return accessories[acc].visible
	var n := get_node_or_null("Body/Blade" if verb == "katana" else "Body/Gun")
	return n != null and n.visible



# --- Cyberdeck statuses (M3-7) ---------------------------------------------------

static var _ring_turned: StandardMaterial3D = null
var _status_key := ""
var _status_meshes: Array = []
var _ring_base: Material = null


## The body's meshes: every mesh under Body that wears a flash material.
func status_meshes() -> Array:
	if _status_meshes.is_empty():
		var flash: Array = get_meta("flash_materials", [])
		var body := get_node_or_null("Body")
		if body != null:
			for mi in body.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				var mat: Material = m.material_override
				if mat == null and m.mesh != null and m.mesh.get_surface_count() > 0:
					mat = m.get_surface_override_material(0)
				if mat != null and flash.has(mat):
					_status_meshes.append(m)
	return _status_meshes


## Glitch bands for an enemy's statuses: cyan while stunned or burning, green
## while turned (turned wins), none otherwise; a turned enemy's ring is green.
## Reads the enemy dictionary, writes only nodes; changes nothing when the
## wanted look is the one showing.
func set_status(e: Dictionary, reduced_motion: bool) -> void:
	var want := ""
	if int(e.get("turned", 0)) > 0:
		want = "GREEN"
	elif int(e.get("stun", 0)) > 0 or int(e.get("burn_ticks", 0)) > 0:
		want = "CYAN"
	var key := "" if want == "" else "%s|%s" % [want, reduced_motion]
	if key == _status_key:
		return
	_status_key = key
	var overlay: Material = null if want == "" else MaterialLibrary.glitch_overlay(want, reduced_motion)
	for m in status_meshes():
		(m as MeshInstance3D).material_overlay = overlay
	var ring := get_node_or_null("Ring") as MeshInstance3D
	if ring == null:
		return
	if _ring_base == null:
		_ring_base = ring.material_override
	if want == "GREEN":
		if _ring_turned == null:
			_ring_turned = MaterialLibrary.emissive(Palette.GREEN, 1.2)
		ring.material_override = _ring_turned
	else:
		ring.material_override = _ring_base


## The ring's colour as drawn (tests).
func ring_color() -> Color:
	var ring := get_node_or_null("Ring") as MeshInstance3D
	if ring == null or not (ring.material_override is BaseMaterial3D):
		return Color.BLACK
	return (ring.material_override as BaseMaterial3D).albedo_color


## M3-10: a Hacker's shield on this enemy shows as a thin cyan ring one size up
## from its role ring. View only.
func set_support_shield(on: bool) -> void:
	var sr := get_node_or_null("ShieldRing") as MeshInstance3D
	if sr == null:
		if not on:
			return
		var base := 0.5
		var ring := get_node_or_null("Ring") as MeshInstance3D
		if ring != null and ring.mesh is TorusMesh:
			base = (ring.mesh as TorusMesh).outer_radius
		sr = MeshInstance3D.new()
		sr.name = "ShieldRing"
		var t := TorusMesh.new()
		t.inner_radius = base + 0.12
		t.outer_radius = base + 0.2
		sr.mesh = t
		sr.material_override = MaterialLibrary.emissive(Palette.CYAN_DIM, 1.6)
		sr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sr.position.y = 0.04
		sr.scale.y = 0.2
		add_child(sr)
		# A faint bubble over the body, so a shielded enemy reads at a glance.
		var bubble := PrimitiveKit.sphere(sr, Vector3(0, 0.9 / sr.scale.y, 0), base + 0.25, MaterialLibrary.alpha(Palette.CYAN_DIM, 0.16))
		bubble.name = "Bubble"
		bubble.scale = Vector3(1.0, 1.35 / sr.scale.y, 1.0)
		bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sr.visible = on


## M3-10: a faded Stalker. Its own materials fade to VANISH_ALPHA (0.3; the spec said 0.15, which hid it on the night street) through
## MaterialLibrary.set_fade; ring and bar are hidden by the caller.
const VANISH_ALPHA := 0.3
var _vanished := false


func set_vanished(on: bool) -> void:
	if on == _vanished:
		return
	_vanished = on
	for m in get_meta("flash_materials", []):
		MaterialLibrary.set_fade(m, on, VANISH_ALPHA)


func is_vanished() -> bool:
	return _vanished


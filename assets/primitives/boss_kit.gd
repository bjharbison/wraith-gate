class_name BossKit
extends RefCounted
## The Aperture Warden and its pylons, built in code (M3-9). No asset pack: a
## ring is unlike every kit character, which is the point. Materials only from
## MaterialLibrary, colours from Palette. Each result meets the actor contract
## (Body, Ring, Telegraph, Bar under the root) so ActorView and WorldView3D need
## no special case for a missing node. Bar stays hidden for both: the HUD shows
## the Warden's health, a pylon shows damage by its band dimming.
## WorldView3D._sync_boss poses them; nothing here reads the simulation.

const RING_DIAMETER := 3.2
const RING_HEIGHT := 2.2  # the aperture ring's centre above the well
const PYLON_HEIGHT := 2.4
const LINE_LENGTH := 22.0  # the Warden's range: bolt and fan telegraphs
const BAR_COUNT := 4


## null for any role but warden and pylon ("char." prefix allowed).
static func build(role: String) -> Node3D:
	match role.trim_prefix("char."):
		"warden":
			return _warden()
		"pylon":
			return _pylon()
	return null


static func _warden() -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	# The aperture: an upright ring facing the camera's side (south).
	var aperture := Node3D.new()
	aperture.name = "Aperture"
	aperture.position = Vector3(0, RING_HEIGHT, 0)
	body.add_child(aperture)
	var ring_mat := MaterialLibrary.emissive(Palette.WARDEN_RING, 2.4)
	var r := RING_DIAMETER * 0.5
	var torus := _torus(r - 0.16, r, ring_mat)
	torus.name = "ApertureRing"
	torus.rotation.x = PI * 0.5
	aperture.add_child(torus)
	# The dark iris and its thin violet rim.
	var iris := PrimitiveKit.cylinder(aperture, Vector3.ZERO, r - 0.18, 0.06, MaterialLibrary.solid(Palette.BG, 0.3))
	iris.name = "Iris"
	iris.rotation.x = PI * 0.5
	var core := _torus(r * 0.42, r * 0.42 + 0.06, MaterialLibrary.emissive(Palette.WARDEN_CORE, 3.0))
	core.name = "Core"
	core.rotation.x = PI * 0.5
	core.position.z = 0.05
	aperture.add_child(core)
	# Deflect shimmer: shown while the guarded Warden turns a hit away.
	var shimmer := _torus(r + 0.04, r + 0.14, MaterialLibrary.emissive(Palette.PYLON_SHIELD, 3.0))
	shimmer.name = "Shimmer"
	shimmer.rotation.x = PI * 0.5
	shimmer.visible = false
	aperture.add_child(shimmer)
	# Four locking bars around the rim; they swing outward as hp falls (view only).
	var bar_mat := MaterialLibrary.solid(Palette.METAL_PALE, 0.45)
	var flash: Array = [bar_mat]
	var bars := Node3D.new()
	bars.name = "Bars"
	aperture.add_child(bars)
	for i in BAR_COUNT:
		var pivot := Node3D.new()
		pivot.name = "Bar%d" % i
		pivot.rotation.z = PI * 0.25 + PI * 0.5 * i
		bars.add_child(pivot)
		var b := PrimitiveKit.box(Vector3(0, r - 0.05, 0.12), Vector3(0.34, 0.7, 0.22), bar_mat, pivot)
		b.name = "Slab"
	root.set_meta("flash_materials", flash)
	root.set_meta("aperture_material", ring_mat)
	# A wide cold ring on the floor round the well, as every enemy has a ring.
	PrimitiveKit.ring(root, Palette.WARDEN_RING, 1.3)
	_warden_telegraph(root)
	PrimitiveKit.health_bar(root, RING_HEIGHT + r + 0.4)
	root.get_node("Bar").visible = false
	root.set_meta("boss", true)
	return root


## Line0..Line2 (bolt, fan) and Disc (nova), all hidden; WorldView3D shows them.
static func _warden_telegraph(root: Node3D) -> void:
	var tele := Node3D.new()
	tele.name = "Telegraph"
	tele.visible = false
	root.add_child(tele)
	for i in 3:
		var line := PrimitiveKit.box(Vector3.ZERO, Vector3(0.1, 0.02, LINE_LENGTH), MaterialLibrary.alpha(Palette.YELLOW, 0.3), tele)
		line.name = "Line%d" % i
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line.visible = false
	var radius := float(CombatData.BOSS["attacks"]["nova"]["radius"])
	var disc := PrimitiveKit.flat_disc(radius, Palette.RED, 0.3)
	disc.name = "Disc"
	tele.add_child(disc)


static func _pylon() -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var hull := MaterialLibrary.solid(Palette.METAL_DARK, 0.5)
	var flash: Array = [hull]
	# A tapered four-sided prism: the lower half, and the top half that a break hides.
	var low := PrimitiveKit.cylinder(body, Vector3(0, PYLON_HEIGHT * 0.25, 0), 0.4, PYLON_HEIGHT * 0.5, hull, 0.32, 0.45)
	(low.mesh as CylinderMesh).radial_segments = 4
	low.name = "Base"
	var top := PrimitiveKit.cylinder(body, Vector3(0, PYLON_HEIGHT * 0.75, 0), 0.3, PYLON_HEIGHT * 0.5, hull, 0.12, 0.32)
	(top.mesh as CylinderMesh).radial_segments = 4
	top.name = "Top"
	var band_mat := MaterialLibrary.emissive(Palette.PYLON_GLOW, 3.0)
	var band := PrimitiveKit.cylinder(body, Vector3(0, PYLON_HEIGHT * 0.5, 0), 0.34, 0.16, band_mat)
	(band.mesh as CylinderMesh).radial_segments = 4
	band.name = "Band"
	root.set_meta("band_material", band_mat)
	# Shield charges (a wrong accusation): one or two thin rings.
	for i in 2:
		var sh := _torus(0.62 + 0.12 * i, 0.66 + 0.12 * i, MaterialLibrary.emissive(Palette.PYLON_SHIELD, 2.5))
		sh.name = "Shield%d" % (i + 1)
		sh.position.y = 0.9 + 0.5 * i
		sh.visible = false
		body.add_child(sh)
	root.set_meta("flash_materials", flash)
	PrimitiveKit.ring(root, Palette.PYLON_GLOW, 0.55)
	var tele := Node3D.new()
	tele.name = "Telegraph"
	tele.visible = false
	root.add_child(tele)
	PrimitiveKit.health_bar(root, PYLON_HEIGHT + 0.3)
	root.get_node("Bar").visible = false
	root.set_meta("boss", true)
	return root


static func _torus(inner: float, outer: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 48
	t.ring_segments = 8
	m.mesh = t
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

class_name PrimitiveKit
extends RefCounted
## Code-built stand-ins. Used whenever AssetTable has no model for a role.
##
## Actor contract (what WorldView3D.sync, _sync_enemy and _flash rely on).
## Any node returned for a "char.*" role, primitive or rigged (CharacterKit, M1-6), has:
##   - a root Node3D with a child "Body" (Node3D), the part that rotates to face;
##   - meta "flash_materials": Array of StandardMaterial3D owned by this instance only;
##   - Clay only: "Body/Gun" and "Body/Blade" (on a rigged Clay these are empty
##     proxies; ActorView.show_weapon toggles them and the bone-attached weapons);
##   - enemies only: "Telegraph" (MeshInstance3D with its own material_override),
##     "Bar" (with child "Fill") and "Ring".
## Props return a root Node3D placed at the origin; the caller sets position.

const ROLES := ["char.clay", "char.bruiser", "char.sniper", "char.swarm", "char.drifter",
	"prop.street_light", "prop.evidence_marker", "prop.contact_marker", "prop.phone_marker", "prop.promise_mark", "prop.pickup_health_small", "prop.pickup_health_large"]

const ROLE_COLORS := {
	"bruiser": Palette.RED, "sniper": Palette.YELLOW,
	"swarm": Palette.MAGENTA, "drifter": Palette.GREEN,
}


## null for an unknown role.
static func build(role: String) -> Node3D:
	match role:
		"char.clay":
			return _clay()
		"char.bruiser", "char.sniper", "char.swarm", "char.drifter":
			return _enemy(role.trim_prefix("char."))
		"prop.street_light":
			return _street_light()
		"prop.evidence_marker":
			return _evidence_marker()
		"prop.contact_marker":
			return _contact_marker()
		"prop.phone_marker":
			return _phone_marker()
		"prop.promise_mark":
			return _promise_mark()
		"prop.pickup_health_small":
			return _pickup_health(false)
		"prop.pickup_health_large":
			return _pickup_health(true)
	return null


# --- actors ------------------------------------------------------------------

static func _clay() -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var coat := MaterialLibrary.solid(Palette.COAT.lightened(0.25), 0.55)
	var flash: Array = [coat]
	ring(root, Palette.CYAN, 0.42)
	key_light(root)
	capsule(body, Vector3(0, 0.75, 0), 0.27, 1.3, coat)
	box(Vector3(0, 0.45, 0), Vector3(0.62, 0.5, 0.42), coat, body)  # coat flare
	box(Vector3(0, 0.45, 0.22), Vector3(0.04, 0.5, 0.02), MaterialLibrary.emissive(Palette.CYAN, 2.0), body)  # coat seam
	sphere(body, Vector3(0, 1.55, 0), 0.16, MaterialLibrary.shared("skin"))
	var hat := MaterialLibrary.shared("hat")
	cylinder(body, Vector3(0, 1.67, 0), 0.3, 0.04, hat)
	cylinder(body, Vector3(0, 1.76, 0), 0.17, 0.16, hat)
	box(Vector3(0, 1.57, 0.15), Vector3(0.22, 0.04, 0.03), MaterialLibrary.emissive(Palette.CYAN, 3.0), body)
	var gun := box(Vector3(0.3, 0.95, 0.25), Vector3(0.09, 0.12, 0.4), MaterialLibrary.emissive(Palette.CYAN, 1.5), body)
	gun.name = "Gun"
	var blade := box(Vector3(0.32, 0.95, 0.55), Vector3(0.05, 0.05, 1.0), MaterialLibrary.emissive(Palette.MAGENTA, 4.0), body)
	blade.name = "Blade"
	root.set_meta("flash_materials", flash)
	blob_shadow(root)
	return root


static func _enemy(role: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var flash: Array = []
	match role:
		"bruiser":
			var hull := MaterialLibrary.solid(Palette.BRUISER_HULL, 0.6)
			flash.append(hull)
			box(Vector3(0, 0.8, 0), Vector3(0.95, 1.1, 0.62), hull, body)
			box(Vector3(0, 1.45, 0), Vector3(1.25, 0.3, 0.7), hull, body)
			box(Vector3(0, 1.2, 0.32), Vector3(0.5, 0.08, 0.03), MaterialLibrary.emissive(Palette.RED, 4.0), body)
		"sniper":
			var hull := MaterialLibrary.solid(Palette.SNIPER_HULL, 0.6)
			flash.append(hull)
			capsule(body, Vector3(0, 0.95, 0), 0.17, 1.7, hull)
			box(Vector3(0.15, 1.25, 0.45), Vector3(0.06, 0.06, 1.0), hull, body)
			sphere(body, Vector3(0, 1.62, 0.12), 0.07, MaterialLibrary.emissive(Palette.YELLOW, 5.0))
		"swarm":
			var shell := MaterialLibrary.solid(Palette.SWARM_SHELL, 0.4)
			flash.append(shell)
			sphere(body, Vector3(0, 0.55, 0), 0.24, shell)
			sphere(body, Vector3(0, 0.55, 0.17), 0.1, MaterialLibrary.emissive(Palette.MAGENTA, 5.0))
		"drifter":
			var veil := MaterialLibrary.emissive(Palette.GREEN.darkened(0.3), 0.8)
			veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			veil.albedo_color = Color(Palette.GREEN, 0.35)
			flash.append(veil)
			capsule(body, Vector3(0, 0.9, 0), 0.3, 1.3, veil)
	root.set_meta("flash_materials", flash)
	blob_shadow(root)
	ring(root, ROLE_COLORS[role], 0.4)
	telegraph(root, role)
	health_bar(root, 2.0)
	return root


# --- overlays (shared with CharacterKit, M1-6) -----------------------------------

## The ground telegraph for a CombatData role: a yellow line for ranged, a red
## disc for melee. Hidden; WorldView3D shows and brightens it during windup.
## Roles without combat data yet (hacker, stalker until M3-10) get a melee disc.
static func telegraph(root: Node3D, role: String) -> MeshInstance3D:
	var R: Dictionary = CombatData.ROLES.get(role, {"kind": "melee", "range": 1.2})
	var tele: MeshInstance3D
	if R["kind"] == "ranged" or R["kind"] == "support":
		# M3-10: a Hacker's jam shows the Sniper's aim line, in its own cyan.
		var col := Palette.CYAN_DIM if R["kind"] == "support" else Palette.YELLOW
		tele = box(Vector3.ZERO, Vector3(0.08, 0.02, R["range"]), MaterialLibrary.alpha(col, 0.3), root)
		tele.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		tele = flat_disc(R["range"] * 0.6, Palette.RED, 0.3)
		root.add_child(tele)
	tele.name = "Telegraph"
	tele.visible = false
	return tele


## "Bar" with child "Fill", hidden until the enemy is hurt.
static func health_bar(root: Node3D, height: float) -> Node3D:
	var bar := Node3D.new()
	bar.name = "Bar"
	bar.position.y = height
	root.add_child(bar)
	var back := box(Vector3.ZERO, Vector3(0.8, 0.08, 0.01), MaterialLibrary.solid(Palette.BAR_BACK, 1.0), bar)
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill := box(Vector3(0, 0, 0.01), Vector3(0.8, 0.08, 0.01), MaterialLibrary.emissive(Palette.RED, 2.0), bar)
	fill.name = "Fill"
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.visible = false
	return bar


## Clay's soft key light, so he reads in dark alleys.
static func key_light(root: Node3D) -> OmniLight3D:
	var key := OmniLight3D.new()
	key.name = "KeyLight"
	key.light_color = Palette.KEY_LIGHT
	key.light_energy = 1.1
	key.omni_range = 3.5
	key.position = Vector3(0.6, 2.4, 0.6)
	root.add_child(key)
	return key


# --- props -------------------------------------------------------------------

static func _street_light() -> Node3D:
	var root := Node3D.new()
	cylinder(root, Vector3(0, 1.5, 0), 0.06, 3.0, MaterialLibrary.shared("pole"), 0.05, 0.07)
	box(Vector3(0, 3.0, 0), Vector3(0.3, 0.1, 0.3), MaterialLibrary.emissive(Palette.LAMP, 3.0), root)
	var light := OmniLight3D.new()
	light.light_color = Palette.LAMP_LIGHT
	light.light_energy = 2.2
	light.omni_range = 6.0
	light.position = Vector3(0, 2.8, 0)
	root.add_child(light)
	return root


static func _evidence_marker() -> Node3D:
	var root := Node3D.new()
	var gem := MeshInstance3D.new()
	gem.name = "Gem"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.26, 0.26, 0.26)
	gem.mesh = bm
	gem.material_override = MaterialLibrary.emissive(Palette.GREEN, 3.0)
	gem.rotation = Vector3(PI / 4.0, 0, PI / 4.0)
	root.add_child(gem)
	var r := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.38
	torus.outer_radius = 0.46
	r.mesh = torus
	r.material_override = MaterialLibrary.emissive(Palette.GREEN, 1.5)
	r.position.y = 0.02
	root.add_child(r)
	var light := OmniLight3D.new()
	light.light_color = Palette.GREEN
	light.light_energy = 1.2
	light.omni_range = 2.5
	light.position.y = 0.8
	root.add_child(light)
	return root


## Where Clay talks to someone (M2-5): a cyan ground ring and a faint
## standing capsule, the size of a person, at 35% alpha. No light, no
## collider, no "Gem". Meta "contact" marks it for the view. M2-4 replaces it
## with the person.
static func _contact_marker() -> Node3D:
	var root := Node3D.new()
	root.set_meta("contact", true)
	ring(root, Palette.CYAN, 0.55)
	var body := MeshInstance3D.new()
	body.name = "Outline"
	var cap := CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.9
	body.mesh = cap
	body.material_override = MaterialLibrary.alpha(Palette.CYAN, 0.35)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.position.y = 0.95
	root.add_child(body)
	return root


## A call, not a meeting (M2-4): a small handset on a low post with a yellow
## glow, where a person reaches Clay by phone. No light, no collider.
## M3-14: the gold mark over a person who has something to ask (no band) or
## who is the person of a promise's current talk step (band). No light (up to
## three people can be wanted in one place), no collider, shadows off.
static func _promise_mark() -> Node3D:
	var root := Node3D.new()
	var mark := MeshInstance3D.new()
	mark.name = "Mark"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.26, 0.26, 0.26)
	mark.mesh = bm
	mark.material_override = MaterialLibrary.emissive(Palette.QUEST, MaterialLibrary.PROMISE_MARK_ENERGY)
	mark.rotation = Vector3(PI / 4.0, 0, PI / 4.0)
	root.add_child(mark)
	var band := MeshInstance3D.new()
	band.name = "Band"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.26
	torus.outer_radius = 0.31
	band.mesh = torus
	band.material_override = MaterialLibrary.emissive(Palette.QUEST, MaterialLibrary.PROMISE_MARK_ENERGY)
	root.add_child(band)
	for m in [mark, band]:
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func _phone_marker() -> Node3D:
	var root := Node3D.new()
	root.set_meta("phone", true)
	var post := MaterialLibrary.solid(Palette.POLE, 0.6)
	var glow := MaterialLibrary.emissive(Palette.YELLOW, 1.6)
	box(Vector3(0, 0.45, 0), Vector3(0.12, 0.9, 0.12), post, root)
	box(Vector3(0, 0.98, 0), Vector3(0.34, 0.22, 0.16), post, root)
	var handset := box(Vector3(0, 1.14, 0.02), Vector3(0.36, 0.08, 0.1), glow, root)
	handset.name = "Handset"
	for m in root.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## A health cell (M1-15): an upright glowing plus sign ("Cell", which the view
## spins and bobs) over a soft disc. No light (a dozen may lie in one zone) and
## no collider: collection is decided in CombatSystem.
static func _pickup_health(large: bool) -> Node3D:
	var root := Node3D.new()
	var cell := Node3D.new()
	cell.name = "Cell"
	cell.position.y = 0.55
	root.add_child(cell)
	var long := 0.5 if large else 0.34
	var thick := 0.16 if large else 0.11
	var glow := MaterialLibrary.emissive(Palette.HEALTH, 1.8)  # 3.0 bloomed to a white blob
	box(Vector3.ZERO, Vector3(long, thick, thick), glow, cell)
	box(Vector3.ZERO, Vector3(thick, long, thick), glow, cell)
	var disc := flat_disc(0.42 if large else 0.3, Palette.HEALTH, 0.35)
	disc.name = "Disc"
	disc.position.y = 0.012
	disc.visible = true
	root.add_child(disc)
	return root


# --- primitive helpers --------------------------------------------------------

## Returned unparented when parent is null; the caller adds it.
static func box(pos: Vector3, size: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	if parent:
		parent.add_child(m)
	return m


static func capsule(parent: Node, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	m.mesh = c
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


static func sphere(parent: Node, pos: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	m.mesh = s
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


## top and bottom default to radius (a straight cylinder); pass both to taper.
static func cylinder(parent: Node, pos: Vector3, radius: float, height: float, mat: Material, top: float = -1.0, bottom: float = -1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top if top >= 0.0 else radius
	c.bottom_radius = bottom if bottom >= 0.0 else radius
	c.height = height
	m.mesh = c
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


static func flat_disc(radius: float, col: Color, alpha: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = 0.02
	c.radial_segments = 32
	m.mesh = c
	m.material_override = MaterialLibrary.alpha(col, alpha)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	return m


static func ring(root: Node3D, col: Color, radius: float) -> void:
	var m := MeshInstance3D.new()
	m.name = "Ring"
	var t := TorusMesh.new()
	t.inner_radius = radius
	t.outer_radius = radius + 0.05
	m.mesh = t
	m.material_override = MaterialLibrary.emissive(col, 1.2)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = 0.02
	m.scale.y = 0.2
	root.add_child(m)


static func blob_shadow(root: Node3D) -> void:
	var m := flat_disc(0.36, Color.BLACK, 0.45)
	m.position.y = 0.012
	m.visible = true
	root.add_child(m)

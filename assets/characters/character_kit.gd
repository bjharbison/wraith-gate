class_name CharacterKit
extends RefCounted
## Builds a role's character from a kit body plus code-built accessories (M1-6).
##
## The result meets the actor contract at the top of primitive_kit.gd: a root
## with "Body" (holding the rigged model), meta "flash_materials" (one
## per-instance body material), "Ring", and for enemies "Telegraph" and "Bar".
## Extra meta "accessories": accessory name -> its BoneAttachment3D.
##
## Kit-supplied fantasy weapons are hidden, never deleted, so the files stay
## byte-identical to upstream. Every MeshInstance3D whose parent is a
## BoneAttachment3D in the kit file is hidden. Per model (printed once, M1-6):
##   Rogue, Rogue_Hooded: Knife_Offhand, 1H_Crossbow, 2H_Crossbow, Knife, Throwable, Rogue_Cape
##   Barbarian: 1H_Axe_Offhand, Barbarian_Round_Shield, 1H_Axe, 2H_Axe, Mug, Barbarian_Hat, Barbarian_Cape
##   Mage: Spellbook, Spellbook_open, 1H_Wand, 2H_Staff, Mage_Hat, Mage_Cape
##
## Accessories are built in the model's own units (a KayKit body is 2.19 tall
## at scale 1), so they scale with the body. Bone frames, measured in the rest
## pose: "head", "hips" and "chest" are close to the model's axes (+Y up, +Z
## forward), with the head bone at the neck (the head mesh spans y -0.06 to 0.96
## and the face is at z 0.52 to 0.58). In "handslot.r" the grip runs along +Y
## (a held blade points +Y: forward at rest, sideways in the slash) and +X is
## the aim (forward in every shooting pose, down with the arm at rest), so
## blades are built along +Y and barrels and claws along +X.

const ACCESSORIES := {
	"hat_fedora":      {"bone": "head"},
	"visor_cyan":      {"bone": "head"},
	"eyes_magenta":    {"bone": "head"},
	"scope_yellow":    {"bone": "head"},
	"antenna":         {"bone": "head"},
	"coat_tails":      {"bone": "hips"},
	"shoulder_plates": {"bone": "chest"},
	"deck_cyan":       {"bone": "handslot.l"},
	"gauntlets_red":   {"bone": "handslot.r"},
	"claws_magenta":   {"bone": "handslot.r"},
	"pulse_gun":       {"bone": "handslot.r"},
	"katana":          {"bone": "handslot.r"},
	"long_rifle":      {"bone": "handslot.r"},
	"twin_blades":     {"bone": "handslot.r"},
}

## A KayKit body's height at scale 1 (top of the head).
const KIT_HEIGHT := 2.19

## Meta on an accessory mesh that should wear the body's (flashing) material.
const TINTED := "tinted"


## A person Clay talks to (M2-4): drawn with no combat overlays.
static func is_person(role: String) -> bool:
	return role.begins_with("char.npc_")


## null if the role or its model is missing (the caller falls back to PrimitiveKit).
static func build(role: String) -> Node3D:
	if not AssetTable.CHARACTERS.has(role):
		return null
	var C: Dictionary = AssetTable.CHARACTERS[role]
	var model_role := String(C["model"])
	if not AssetTable.MODELS.has(model_role):
		return null
	var root := AssetTable.spawn(model_role)
	if root == null or root.get_node_or_null("Body") == null or root.get_node("Body").get_child_count() == 0:
		if root:
			root.free()
		return null
	var body: Node3D = root.get_node("Body")
	var model := body.get_child(0) as Node3D
	var found := model.find_children("*", "Skeleton3D", true, false) if model else []
	if found.is_empty():
		root.free()
		return null
	var sk: Skeleton3D = found[0]
	var s := float(C["scale"])
	model.scale = Vector3(s, s, s)  # replaces MODEL_SCALE: one scale, not both

	# Hide the kit's own weapons, hats and capes.
	for ba in sk.get_children():
		if ba is BoneAttachment3D:
			for m in ba.get_children():
				if m is MeshInstance3D:
					m.visible = false

	# One per-instance body material, the atlas times the role's tint.
	var tex: Texture2D = null
	var meshes: Array = []
	for m in sk.get_children():
		if m is MeshInstance3D and m.mesh != null:
			meshes.append(m)
			if tex == null:
				var src := (m as MeshInstance3D).get_active_material(0)
				if src is BaseMaterial3D:
					tex = (src as BaseMaterial3D).albedo_texture
	var mat := MaterialLibrary.character(tex, Palette.get_color(String(C["tint"])))
	for m in meshes:
		for i in (m as MeshInstance3D).mesh.get_surface_count():
			(m as MeshInstance3D).set_surface_override_material(i, mat)

	var acc_nodes := {}
	for acc in C["accessories"]:
		var ba := BoneAttachment3D.new()
		ba.name = "Acc_" + String(acc)
		ba.bone_name = String(ACCESSORIES[acc]["bone"])
		sk.add_child(ba)
		var part := build_accessory(String(acc))
		ba.add_child(part)
		for mi in part.find_children("*", "MeshInstance3D", true, false):
			if mi.has_meta(TINTED):
				(mi as MeshInstance3D).material_override = mat
		acc_nodes[acc] = ba
	root.set_meta("flash_materials", [mat])
	root.set_meta("accessories", acc_nodes)

	# Overlays, sized by the role's footprint.
	var height := KIT_HEIGHT * s
	PrimitiveKit.blob_shadow(root)
	if is_person(role):
		return root  # M2-4: people get no ring, no bar and no telegraph
	PrimitiveKit.ring(root, Palette.get_color(String(C["ring"])), clampf(0.42 * s / 0.82, 0.3, 0.55))
	if role == "char.clay":
		PrimitiveKit.key_light(root)
		# Contract proxies; ActorView.show_weapon toggles them with the real weapons.
		for proxy_name in ["Gun", "Blade"]:
			var proxy := Node3D.new()
			proxy.name = proxy_name
			body.add_child(proxy)
	else:
		PrimitiveKit.telegraph(root, role.trim_prefix("char."))
		PrimitiveKit.health_bar(root, height + 0.25)
	return root


static func build_accessory(acc_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = acc_name
	var dark := MaterialLibrary.shared("hat")
	match acc_name:
		"hat_fedora":
			PrimitiveKit.cylinder(n, Vector3(0, 0.88, 0), 0.68, 0.05, dark)
			PrimitiveKit.cylinder(n, Vector3(0, 1.06, 0), 0.4, 0.34, dark, 0.34, 0.42)
		"visor_cyan":
			PrimitiveKit.box(Vector3(0, 0.42, 0.54), Vector3(0.8, 0.1, 0.06), MaterialLibrary.emissive(Palette.CYAN, 3.0), n)
		"eyes_magenta":
			var eye := MaterialLibrary.emissive(Palette.MAGENTA, 4.0)
			PrimitiveKit.box(Vector3(-0.2, 0.4, 0.58), Vector3(0.17, 0.07, 0.04), eye, n)
			PrimitiveKit.box(Vector3(0.2, 0.4, 0.58), Vector3(0.17, 0.07, 0.04), eye, n)
		"scope_yellow":
			var scope := PrimitiveKit.cylinder(n, Vector3(-0.22, 0.44, 0.6), 0.1, 0.22, MaterialLibrary.emissive(Palette.YELLOW, 4.0))
			scope.rotation.x = PI / 2.0
		"antenna":
			PrimitiveKit.cylinder(n, Vector3(0.4, 1.2, -0.15), 0.03, 0.9, dark)
			PrimitiveKit.sphere(n, Vector3(0.4, 1.68, -0.15), 0.08, MaterialLibrary.emissive(Palette.CYAN, 4.0))
		"coat_tails":
			var coat := PrimitiveKit.cylinder(n, Vector3(0, -0.02, -0.02), 0.5, 0.52, dark, 0.44, 0.58)
			coat.set_meta(TINTED, true)
			PrimitiveKit.box(Vector3(0, -0.02, 0.53), Vector3(0.05, 0.5, 0.03), MaterialLibrary.emissive(Palette.CYAN, 2.0), n)
		"shoulder_plates":
			var plate := MaterialLibrary.solid(Palette.BRUISER_HULL, 0.5)
			var edge := MaterialLibrary.emissive(Palette.RED, 3.0)
			for side in [-1.0, 1.0]:
				PrimitiveKit.box(Vector3(0.55 * side, 0.14, 0), Vector3(0.5, 0.24, 0.62), plate, n)
				PrimitiveKit.box(Vector3(0.55 * side, 0.04, 0.32), Vector3(0.5, 0.05, 0.04), edge, n)
		"gauntlets_red":
			PrimitiveKit.box(Vector3(-0.02, 0.04, 0), Vector3(0.4, 0.46, 0.4), MaterialLibrary.solid(Palette.BRUISER_HULL, 0.5), n)
			PrimitiveKit.box(Vector3(-0.02, 0.28, 0), Vector3(0.42, 0.05, 0.42), MaterialLibrary.emissive(Palette.RED, 3.0), n)
		"claws_magenta":
			var claw := MaterialLibrary.emissive(Palette.MAGENTA, 4.0)
			for z in [-0.09, 0.0, 0.09]:
				PrimitiveKit.box(Vector3(0.38, 0.0, z), Vector3(0.6, 0.04, 0.035), claw, n)
		"pulse_gun":
			PrimitiveKit.box(Vector3(0.2, 0.1, 0), Vector3(0.5, 0.15, 0.13), MaterialLibrary.emissive(Palette.CYAN, 1.5), n)
			PrimitiveKit.box(Vector3(0.0, 0.0, 0), Vector3(0.12, 0.22, 0.1), dark, n)  # grip
		"katana":
			PrimitiveKit.box(Vector3(0, 0.78, 0), Vector3(0.05, 1.3, 0.03), MaterialLibrary.emissive(Palette.MAGENTA, 4.0), n)
			PrimitiveKit.box(Vector3(0, 0.1, 0), Vector3(0.2, 0.04, 0.2), dark, n)
		"long_rifle":
			var barrel := PrimitiveKit.cylinder(n, Vector3(0.55, 0.08, 0), 0.05, 1.7, dark)
			barrel.rotation.z = -PI / 2.0  # cylinder axis +Y -> the aim, +X
			PrimitiveKit.sphere(n, Vector3(1.41, 0.08, 0), 0.08, MaterialLibrary.emissive(Palette.YELLOW, 5.0))
			PrimitiveKit.box(Vector3(-0.22, 0.02, 0), Vector3(0.45, 0.16, 0.1), dark, n)  # stock
		"deck_cyan":
			PrimitiveKit.box(Vector3(0.06, 0.2, 0), Vector3(0.06, 0.42, 0.56), dark, n)
			PrimitiveKit.box(Vector3(0.1, 0.2, 0), Vector3(0.02, 0.36, 0.48), MaterialLibrary.emissive(Palette.CYAN, 2.5), n)
		"twin_blades":
			var blade := MaterialLibrary.emissive(Palette.MAGENTA, 4.0)
			PrimitiveKit.box(Vector3(0, 0.52, 0.0), Vector3(0.04, 0.9, 0.03), blade, n)
			PrimitiveKit.box(Vector3(0, -0.42, 0.0), Vector3(0.04, 0.7, 0.03), blade, n)
		_:
			push_warning("CharacterKit: unknown accessory '%s'" % acc_name)
	return n

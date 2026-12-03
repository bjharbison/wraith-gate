class_name AssetTable
extends RefCounted
## role -> file. The only script allowed to contain asset file paths.
##
## Role names are lower case "category.name"; categories: char, building, road,
## prop, fx, tex, sfx, music, ui. Swapping a model is a one-line edit here.
## A role with no model (or a model that fails to load) falls back to a
## PrimitiveKit stand-in, so a missing file never crashes the game.

const MODELS := {}          # "char.clay" -> a .glb under assets/kits/<pack>/
const MODEL_SCALE := {}     # role -> float, default 1.0
const MODEL_YAW_DEG := {}   # role -> float, default 0.0 (kits that face -Z need 180)
const TEXTURES := {}        # "tex.puddle_mask" -> path
const ANIMATIONS := {}      # role -> {logical_name -> animation name in the file}
const AUDIO := {}           # "sfx.pulse" -> path

static var _warned := {}


static func _table(kind: String) -> Dictionary:
	match kind:
		"model":
			return MODELS
		"texture":
			return TEXTURES
		"animation":
			return ANIMATIONS
		"audio":
			return AUDIO
	return {}


static func has(kind: String, role: String) -> bool:
	return _table(kind).has(role)


## "" if absent, no error. For "animation" there is no single path: returns "".
static func path(kind: String, role: String) -> String:
	if kind == "animation":
		return ""
	return String(_table(kind).get(role, ""))


## Sorted role names for a kind; empty for an unknown kind.
static func roles(kind: String) -> Array:
	var r: Array = _table(kind).keys()
	r.sort()
	return r


## The node for a role: the table's model wrapped to the actor contract, else
## the PrimitiveKit stand-in, else null (warned once per role).
static func spawn(role: String) -> Node3D:
	if MODELS.has(role):
		var scene = load(String(MODELS[role]))
		if scene is PackedScene:
			return _wrap(role, scene.instantiate())
		_warn(role, "model failed to load, using the primitive stand-in")
	var prim := PrimitiveKit.build(role)
	if prim == null:
		_warn(role, "no model and no primitive for this role")
	return prim


## "" if absent.
static func animation(role: String, logical: String) -> String:
	return String(ANIMATIONS.get(role, {}).get(logical, ""))


## root Node3D -> Body Node3D -> model (scaled and turned). Character roles get
## an empty flash_materials list; M1-6 fills the rest of the actor contract.
static func _wrap(role: String, model: Node) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	if model is Node3D:
		var s := float(MODEL_SCALE.get(role, 1.0))
		model.scale = Vector3(s, s, s)
		model.rotation_degrees.y = float(MODEL_YAW_DEG.get(role, 0.0))
	body.add_child(model)
	root.set_meta("flash_materials", [])
	return root


static func _warn(role: String, msg: String) -> void:
	if _warned.has(role):
		return
	_warned[role] = true
	push_warning("AssetTable: %s: %s" % [role, msg])

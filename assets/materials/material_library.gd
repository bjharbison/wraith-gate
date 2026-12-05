class_name MaterialLibrary
extends RefCounted
## The only script allowed to construct materials or load shaders.
##
## Named materials come from DEFS; colours are Palette constant names.
## shared() hands out one cached instance per name: never mutate it.
## Anything that fades (camera occlusion) or flashes (hits, dash) must come
## from unique(), solid(), emissive() or alpha(), which return fresh copies.

## Optional keys: "lighten" / "darken" (Color.lightened / darkened amount), "metal" (metallic).
const DEFS := {
	"asphalt":     {"kind": "solid", "color": "ASPHALT", "rough": 0.16, "lighten": 0.1, "metal": 0.35},
	"curb":        {"kind": "solid", "color": "CURB", "rough": 0.6},
	"facade":      {"kind": "solid", "color": "FACADE", "rough": 0.85},
	"facade_roof": {"kind": "solid", "color": "FACADE_ROOF", "rough": 0.9},
	"pole":        {"kind": "solid", "color": "POLE", "rough": 0.5},
	"hat":         {"kind": "solid", "color": "HAT", "rough": 0.6},
	"skin":        {"kind": "solid", "color": "SKIN", "rough": 0.8},
	"water":       {"kind": "solid", "color": "WATER", "rough": 0.05, "metal": 0.7},
	"helix_glass": {"kind": "solid", "color": "KIT_HELIX", "rough": 0.25, "darken": 0.55, "metal": 0.5},
}

## Palette styles for kit models: the atlas stays as albedo, multiplied by the tint.
const STYLES := {
	"city_night": {"tint": "KIT_CITY", "rough": 0.75, "metallic": 0.0},
	"industrial": {"tint": "KIT_INDUSTRIAL", "rough": 0.6, "metallic": 0.25},
	"interior":   {"tint": "KIT_INTERIOR", "rough": 0.8, "metallic": 0.0},
	"character":  {"tint": "KIT_CHARACTER", "rough": 0.7, "metallic": 0.0},
	"helix_white": {"tint": "KIT_HELIX", "rough": 0.35, "metallic": 0.3},  # Helix Plaza's buildings only
}

static var _cache := {}
static var _styled := {}  # [texture, style] key -> StandardMaterial3D
static var _faded := {}  # [source material, alpha] key -> transparent twin
static var _warned := {}


static func solid(col: Color, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	return mat


static func emissive(col: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	return mat


static func alpha(col: Color, a: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col, a)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


## Cached per name. Never mutate the result.
static func shared(name: String) -> StandardMaterial3D:
	if not _cache.has(name):
		_cache[name] = _make(name)
	return _cache[name]


## A fresh copy, safe to fade or flash.
static func unique(name: String) -> StandardMaterial3D:
	return _make(name)


static func _make(name: String) -> StandardMaterial3D:
	if not DEFS.has(name):
		if not _warned.has(name):
			_warned[name] = true
			push_warning("MaterialLibrary: unknown material '%s'" % name)
		return solid(Color.MAGENTA, 0.5)
	var d: Dictionary = DEFS[name]
	var col := Palette.get_color(String(d["color"]))
	if d.has("lighten"):
		col = col.lightened(float(d["lighten"]))
	if d.has("darken"):
		col = col.darkened(float(d["darken"]))
	var mat: StandardMaterial3D
	match String(d["kind"]):
		"emissive":
			mat = emissive(col, float(d.get("energy", 1.0)))
		"alpha":
			mat = alpha(col, float(d.get("alpha", 1.0)))
		_:
			mat = solid(col, float(d.get("rough", 0.5)))
	if d.has("metal"):
		mat.metallic = float(d["metal"])
	return mat


## Applies a palette style to every MeshInstance3D surface under root.
## Keeps the kit's atlas as albedo and multiplies it by the style tint.
## One material per (texture, style) for the whole game, so draw calls batch;
## the results are shared and must never go into a fade or flash set.
static func restyle(root: Node3D, style: String) -> void:
	if not STYLES.has(style):
		push_warning("MaterialLibrary: unknown style '%s'" % style)
		return
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if not (n is MeshInstance3D) or n.mesh == null:
			continue
		var mi: MeshInstance3D = n
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			var tex: Texture2D = src.albedo_texture if src is BaseMaterial3D else null
			mi.set_surface_override_material(i, _styled_material(tex, style))


static func _styled_material(tex: Texture2D, style: String) -> StandardMaterial3D:
	var key := "%s|%s" % [tex.get_instance_id() if tex else 0, style]
	if not _styled.has(key):
		var d: Dictionary = STYLES[style]
		var mat := solid(Palette.get_color(String(d["tint"])), float(d["rough"]))
		mat.metallic = float(d["metallic"])
		mat.albedo_texture = tex
		_styled[key] = mat
	return _styled[key]


## A character's body material (M1-6): the kit atlas multiplied by the role's
## tint. Always a fresh copy: it goes into the actor's flash_materials, which
## the hit flash and dash glow mutate.
static func character(tex: Texture2D, tint: Color) -> StandardMaterial3D:
	var d: Dictionary = STYLES["character"]
	var mat := solid(tint, float(d["rough"]))
	mat.metallic = float(d["metallic"])
	mat.albedo_texture = tex
	return mat


## One transparent twin per (source material, alpha), cached for the whole game.
## The camera puts it in a kit mesh's material_override to fade a building, so
## the shared kit materials themselves are never touched. Never mutate it.
static func faded(src: Material, a: float) -> Material:
	var key := "%s|%.3f" % [src.get_instance_id() if src else 0, a]
	if not _faded.has(key):
		var mat: StandardMaterial3D
		if src is StandardMaterial3D:
			mat = (src as StandardMaterial3D).duplicate()
		else:
			mat = solid(Palette.FACADE, 0.85)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = a
		_faded[key] = mat
	return _faded[key]


## Unshaded, coloured per instance (MultiMesh colours): strings of bulbs and
## other small lights that are one draw call for many colours. Fresh copy.
static func bulbs() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	return mat

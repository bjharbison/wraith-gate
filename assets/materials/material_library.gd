class_name MaterialLibrary
extends RefCounted
## The only script allowed to construct materials or load shaders.
##
## Named materials come from DEFS; colours are Palette constant names.
## shared() hands out one cached instance per name: never mutate it.
## Anything that fades (camera occlusion) or flashes (hits, dash) must come
## from unique(), solid(), emissive() or alpha(), which return fresh copies.

## Optional keys: "lighten" (Color.lightened amount), "metal" (metallic).
const DEFS := {
	"asphalt":     {"kind": "solid", "color": "ASPHALT", "rough": 0.16, "lighten": 0.1, "metal": 0.35},
	"curb":        {"kind": "solid", "color": "CURB", "rough": 0.6},
	"facade":      {"kind": "solid", "color": "FACADE", "rough": 0.85},
	"facade_roof": {"kind": "solid", "color": "FACADE_ROOF", "rough": 0.9},
	"pole":        {"kind": "solid", "color": "POLE", "rough": 0.5},
	"hat":         {"kind": "solid", "color": "HAT", "rough": 0.6},
	"skin":        {"kind": "solid", "color": "SKIN", "rough": 0.8},
}

static var _cache := {}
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

class_name MaterialLibrary
extends RefCounted
## The only script allowed to construct materials or load shaders.
##
## Named materials come from DEFS; colours are Palette constant names.
## shared() hands out one cached instance per name: never mutate it.
## Anything that fades (camera occlusion) or flashes (hits, dash) must come
## from unique(), solid(), emissive() or alpha(), which return fresh copies.
##
## Shaders (M1-5) live in assets/materials/shaders/ and are listed in SHADERS.
## SURFACES, STYLES and the builders below are the only code that names a
## uniform. A material from here is opaque to the rest of the game: ask
## set_fade / is_faded / atlas_of / tint_of instead of reading its properties,
## because some are StandardMaterial3D and some are ShaderMaterial.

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
	# Interiors (M1-9).
	"floor_office": {"kind": "solid", "color": "KIT_INTERIOR", "rough": 0.7, "darken": 0.5},
	"office_wall":  {"kind": "solid", "color": "KIT_INTERIOR", "rough": 0.85, "darken": 0.2},
	"office_trim":  {"kind": "solid", "color": "KIT_INTERIOR", "rough": 0.6, "darken": 0.65},
	"office_wood":  {"kind": "solid", "color": "OFFICE_WOOD", "rough": 0.6},
	"office_top":   {"kind": "solid", "color": "OFFICE_WOOD", "rough": 0.45, "darken": 0.45},
	"office_metal": {"kind": "solid", "color": "METAL_DARK", "rough": 0.5, "metal": 0.4},
}

## Palette styles for kit models: the atlas stays as albedo, multiplied by the tint.
## A style with "grime" above 0 uses the grime shader (outdoor pieces: dirt
## pooling toward the street, streaks, roof stains); the others stay plain.
##
## M1-16: an outdoor style may list "variants" (wall looks: a tint and a
## WALL_PATTERNS name; variant 0 keeps the style's own tint), "roof" (gravel and
## tar seams on tops, 0..1) and "windows" (how kit glass is lit: "glow" is the
## emission, "lit" the share of windows that are on).
const STYLES := {
	"city_night": {"tint": "KIT_CITY", "rough": 0.75, "metallic": 0.0, "grime": 0.55, "streaks": 0.35,
		"roof": 0.8, "windows": {"mode": "kit", "glow": 1.3, "lit": 0.38},
		"variants": [
			{"tint": "KIT_CITY", "pattern": "brick"},
			{"tint": "WALL_RUST", "pattern": "brick"},
			{"tint": "WALL_OCHRE", "pattern": "plaster"},
			{"tint": "WALL_SLATE", "pattern": "panel"},
			{"tint": "WALL_PLUM", "pattern": "plaster"},
			{"tint": "WALL_TEAL", "pattern": "brick"},
		]},
	"industrial": {"tint": "KIT_INDUSTRIAL", "rough": 0.6, "metallic": 0.25, "grime": 0.7, "streaks": 0.5,
		"roof": 0.6,
		"variants": [
			{"tint": "KIT_INDUSTRIAL", "pattern": "corrugated"},
			{"tint": "WALL_RUST", "pattern": "corrugated"},
			{"tint": "WALL_OLIVE", "pattern": "panel"},
			{"tint": "WALL_TEAL", "pattern": "corrugated"},
		]},
	"interior":   {"tint": "KIT_INTERIOR", "rough": 0.8, "metallic": 0.0},
	"character":  {"tint": "KIT_CHARACTER", "rough": 0.7, "metallic": 0.0},
	"helix_white": {"tint": "KIT_HELIX", "rough": 0.35, "metallic": 0.3, "grime": 0.18, "streaks": 0.1,  # Helix Plaza's buildings only
		"roof": 0.3,
		"variants": [
			{"tint": "KIT_HELIX", "pattern": "panel"},
			{"tint": "WALL_HELIX_BLUE", "pattern": "panel"},
		]},
}

## Wall patterns the grime shader can draw (its "pattern" uniform) and how
## strongly each shows.
const WALL_PATTERNS := {
	"": [0, 0.0], "brick": [1, 0.75], "panel": [2, 0.7], "plaster": [3, 0.8], "corrugated": [4, 0.7], "glass": [5, 0.8],
}
const WINDOW_MODES := {"": 0, "kit": 1, "grid": 2}

const SHADER_DIR := "res://assets/materials/shaders/"
## Every shader file the game loads (name -> SHADER_DIR/name.gdshader). A name
## with a "_fade" twin can be faded by the camera (set_fade, faded).
const SHADERS := [
	"wet_street", "grime", "grime_fade", "neon_sign", "neon_sign_fade",
	"fog_card", "light_shaft", "backdrop", "glitch", "person_disc",
]
const SHADER_INCLUDES := ["noise", "grime", "neon_sign"]  # SHADER_DIR/name.gdshaderinc
const GRIME_COLOR := "BG"  # dirt is the night's own colour, darkened

## Ground and water. "base" is a Palette name; the rest are wet_street uniforms.
## The reflect colour is the zone's lamp colour, passed to surface().
const SURFACES := {
	"street": {"base": "ASPHALT", "lighten": 0.16, "params": {
		"pave_size": Vector2(0.0, 0.0), "crack_amount": 0.55,
		"puddle_amount": 0.46, "rough_dry": 0.5, "rough_wet": 0.12, "metal_wet": 0.45,
		"reflect_strength": 0.3, "ripple_strength": 0.3}},
	"plaza": {"base": "PLAZA_STONE", "lighten": 0.0, "params": {
		"pave_size": Vector2(2.0, 2.0), "pave_strength": 0.85, "crack_amount": 0.1,
		"puddle_amount": 0.3, "puddle_scale": 0.13, "rough_dry": 0.32, "rough_wet": 0.1, "metal_wet": 0.5,
		"reflect_strength": 0.2, "ripple_strength": 0.25}},
	"yard": {"base": "ASPHALT", "lighten": 0.2, "params": {
		"pave_size": Vector2(4.0, 4.0), "pave_strength": 0.4, "crack_amount": 0.7,
		"puddle_amount": 0.6, "puddle_scale": 0.3, "rough_dry": 0.62, "rough_wet": 0.14, "metal_wet": 0.4,
		"reflect_strength": 0.24, "ripple_strength": 0.3}},
	"water": {"base": "WATER", "lighten": 0.0, "params": {
		"puddle_amount": 1.0, "rough_dry": 0.1, "rough_wet": 0.08, "metal_wet": 0.7,
		"reflect_strength": 0.4, "ripple_strength": 0.22, "ripple_scale": 0.8, "swell_strength": 0.5}},
}
## Camera yaw is fixed at 45 degrees, so "away from the camera" on the ground is (-1, -1).
const STREAK_DIR := Vector2(-0.7071, -0.7071)
const SHAFT_STRENGTH := {"cards": 0.3, "volumetric": 0.15}  # by QualityPresets "light_shafts"
## The gold promise mark's emission energy (PrimitiveKit._promise_mark). M4-20 named it
## so the person disc can be held under it.
const PROMISE_MARK_ENERGY := 2.0
## The ground disc under a person Clay can talk to (M4-20). color: a Palette name.
## energy: times the colour (unshaded). alpha: opacity at the centre; it falls to 0 at the rim.
const PERSON_DISC := {"color": "KEY_LIGHT", "energy": 0.6, "alpha": 0.4}
const PERSON_DISC_ENERGY_SHARE := 0.4  # the most the disc's energy may be, as a share of the mark's

static var _cache := {}
static var _styled := {}  # [texture, style] key -> StandardMaterial3D
static var _faded := {}  # [source material, alpha] key -> transparent twin
static var _warned := {}
static var _shaders := {}  # name -> Shader
static var _shader_mats := {}  # key -> shared ShaderMaterial
# City looks (M3-15; docs/SHADERS.md "Look groups"): while a group is open (a zone id or
# "in:<interior id>") the builders below register what they make under it, and
# set_look later moves those materials and nothing else.
const LOOK_KINDS := ["sign", "lit", "window", "pane", "fog"]
const LOOK_WINDOW_NEUTRAL := 0.38   # = STYLES.city_night.windows.lit and CityData.LOOKS[""].window_lit (tested)
static var look_group := ""         # the open group; "" = nothing registers
static var _look_mats := {}         # group -> {kind: Array of Material}
static var _twins := {}             # source material instance id -> Array of faded() twins
static var motion := 1.0  # mirror of the wg_motion global (for tests and the menu)
static var wet := 1.0  # mirror of the wg_wet global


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
## variant picks one of the style's wall looks for a building (wrapped; 0 keeps
## the style's own tint). -1, the default, is the plain style with no wall
## pattern, roof detail or lit windows: props, vehicles and anything not a building.
static func restyle(root: Node3D, style: String, variant := -1) -> void:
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
			var tex: Texture2D = atlas_of(src)
			mi.set_surface_override_material(i, _styled_material(tex, style, variant))


## How many wall looks a style has (at least 1).
static func variant_count(style: String) -> int:
	return maxi(1, (STYLES.get(style, {}).get("variants", []) as Array).size())


static func _styled_material(tex: Texture2D, style: String, variant := -1) -> Material:
	var d: Dictionary = STYLES[style]
	var variants: Array = d.get("variants", [])
	if variant >= 0:
		variant = posmod(variant, variants.size()) if not variants.is_empty() else -1
	var key := "%s|%s|%d" % [tex.get_instance_id() if tex else 0, style, variant]
	if look_group != "" and variant >= 0 and d.has("windows"):
		key += "|" + look_group  # M3-15: each zone owns its window materials
	if not _styled.has(key):
		var look: Dictionary = variants[variant] if variant >= 0 else {}
		var tint := Palette.get_color(String(look.get("tint", d["tint"])))
		if float(d.get("grime", 0.0)) > 0.0:
			var mat := _grime_material(tex, tint, float(d["rough"]), float(d["metallic"]), float(d["grime"]), float(d.get("streaks", 0.3)))
			if variant >= 0:
				_set_surface_detail(mat, String(look.get("pattern", "")), float(d.get("roof", 0.0)), d.get("windows", {}))
			_styled[key] = mat
		else:
			var mat := solid(tint, float(d["rough"]))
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
		var mat: Material
		if src is StandardMaterial3D or _can_fade(src):
			mat = src.duplicate()
		else:
			mat = solid(Palette.FACADE, 0.85)
		set_fade(mat, true, a)
		_faded[key] = mat
		if src != null:
			var sid := src.get_instance_id()
			if not _twins.has(sid):
				_twins[sid] = []
			(_twins[sid] as Array).append(mat)
	return _faded[key]


## Unshaded, coloured per instance (MultiMesh colours): strings of bulbs and
## other small lights that are one draw call for many colours. Fresh copy.
static func bulbs() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	return mat


# --- particles (M1-7) ---------------------------------------------------------------

static var _particle_mats := {}  # [kind, colour, energy] key -> shared material
static var _soft_dot: GradientTexture2D


## A round dot that fades to nothing at the rim, generated here (no file).
static func _soft() -> GradientTexture2D:
	if _soft_dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.8))
		_soft_dot = GradientTexture2D.new()
		_soft_dot.gradient = g
		_soft_dot.fill = GradientTexture2D.FILL_RADIAL
		_soft_dot.fill_from = Vector2(0.5, 0.5)
		_soft_dot.fill_to = Vector2(1.0, 0.5)
		_soft_dot.width = 64
		_soft_dot.height = 64
	return _soft_dot


## Sparks, flashes and trails: unshaded, additive, facing the camera, a soft
## round dot brightened by energy so glow picks it up. Particle colour (the
## emitter's colour ramp) multiplies it. Cached per colour and energy: never mutate.
static func particle(col: Color, energy: float) -> StandardMaterial3D:
	var key := ["spark", col.to_html(), snappedf(energy, 0.01)]
	if not _particle_mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color(col.r * energy, col.g * energy, col.b * energy, 1.0)
		mat.albedo_texture = _soft()
		mat.disable_receive_shadows = true
		_particle_mats[key] = mat
	return _particle_mats[key]


## Rain streaks: thin quads kept upright (rain falls almost straight down) and
## turned to the camera. Alpha-mixed so rain never brightens a telegraph.
static func rain(col: Color, a: float) -> StandardMaterial3D:
	var key := ["rain", col.to_html(), snappedf(a, 0.01)]
	if not _particle_mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.billboard_keep_scale = true
		mat.albedo_color = Color(col, a)
		mat.disable_receive_shadows = true
		_particle_mats[key] = mat
	return _particle_mats[key]


## Steam: soft camera-facing puffs, alpha-mixed, colour ramp from the emitter.
static func steam(col: Color, a: float) -> StandardMaterial3D:
	var key := ["steam", col.to_html(), snappedf(a, 0.01)]
	if not _particle_mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color(col, a)
		mat.albedo_texture = _soft()
		mat.disable_receive_shadows = true
		_particle_mats[key] = mat
	return _particle_mats[key]


## The katana trail fan: additive, unshaded, two-sided; alpha comes from the
## mesh's vertex colours (fading along the fan) times fade. Fresh copy: the
## view changes its alpha as the trail fades.
static func trail(col: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(col.r * energy, col.g * energy, col.b * energy, 1.0)
	mat.disable_receive_shadows = true
	return mat


## Fade a trail() material: 0 gone .. 1 full.
static func set_trail_alpha(mat: Material, a: float) -> void:
	if mat is StandardMaterial3D:
		var c: Color = mat.albedo_color
		mat.albedo_color = Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0))


# --- shaders (M1-5) -----------------------------------------------------------------

## The loaded shader, cached. An unknown name warns once and gives null.
static func shader(name: String) -> Shader:
	if not _shaders.has(name):
		if not SHADERS.has(name):
			if not _warned.has("shader:" + name):
				_warned["shader:" + name] = true
				push_warning("MaterialLibrary: unknown shader '%s'" % name)
			return null
		_shaders[name] = load(SHADER_DIR + name + ".gdshader")
	return _shaders[name]


## Every shader file and include the game needs, as res:// paths (the export
## smoke test checks a pack carries them all).
static func shader_files() -> Array:
	var out: Array = []
	for name in SHADERS:
		out.append(SHADER_DIR + name + ".gdshader")
	for name in SHADER_INCLUDES:
		out.append(SHADER_DIR + name + ".gdshaderinc")
	return out


## A fresh ShaderMaterial on a listed shader, with its parameters set. The
## shader's name is kept in the "wg_shader" meta (set_fade swaps to its twin).
## Prefer the named builders below; this is the seam for new shaders.
static func shader_material(name: String, params := {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader(name)
	mat.set_meta("wg_shader", name)
	mat.set_meta("wg_params", params.keys())  # for the test that every name is a real uniform
	for k in params.keys():
		mat.set_shader_parameter(String(k), params[k])
	return mat


static func _grime_material(tex: Texture2D, tint: Color, rough: float, metallic: float, grime: float, streaks: float) -> ShaderMaterial:
	return shader_material("grime", {
		"albedo_tex": tex, "tint": tint, "rough": rough, "metal": metallic,
		"grime_color": Palette.get_color(GRIME_COLOR).darkened(0.35), "grime_amount": grime, "streak_amount": streaks,
	})


## Wall pattern, roof detail and lit windows on a grime material (M1-16).
## windows: {"mode": WINDOW_MODES name, "glow", "lit", optional "size": Vector2
## (grid cell) and "warm" (a Palette name replacing the warm window colour)}.
static func _set_surface_detail(mat: ShaderMaterial, pattern: String, roof: float, windows: Dictionary) -> void:
	var pat: Array = WALL_PATTERNS.get(pattern, WALL_PATTERNS[""])
	var params := {"pattern": int(pat[0]), "pattern_strength": float(pat[1]), "roof_detail": clampf(roof, 0.0, 1.0)}
	if not windows.is_empty():
		params["window_mode"] = int(WINDOW_MODES.get(String(windows.get("mode", "")), 0))
		params["window_glow"] = float(windows.get("glow", 1.0))
		params["window_lit"] = clampf(float(windows.get("lit", 0.4)), 0.0, 1.0)
		params["window_warm"] = Palette.get_color(String(windows.get("warm", "WINDOW_WARM")))
		params["window_cool"] = Palette.WINDOW_COOL
		if windows.has("size"):
			params["window_size"] = windows["size"]
		mat.set_meta("wg_window_lit", float(params["window_lit"]))
		_register("window", mat)
	var keys: Array = mat.get_meta("wg_params", [])
	for k in params.keys():
		mat.set_shader_parameter(String(k), params[k])
		if not keys.has(k):
			keys.append(k)
	mat.set_meta("wg_params", keys)


## A fresh grimy material for a code-built piece that stands in the weather
## (containers, walls, the tower). Safe to fade. pattern is a WALL_PATTERNS
## name; windows as in _set_surface_detail (the tower's lit panes).
static func grimy(col: Color, rough: float, grime := 0.6, pattern := "", windows := {}, metallic := 0.0) -> ShaderMaterial:
	var mat := _grime_material(null, col, rough, metallic, grime, 0.5)
	if pattern != "" or not windows.is_empty():
		_set_surface_detail(mat, pattern, 0.5, windows)
	return mat


## Facade and roof clutter (FacadeKit): one shaded material for a multimesh
## whose instances carry their own colours. Fresh copy, safe to fade.
static func detail() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.7
	return mat


## The lit parts of that clutter (skylights, beacons, blade signs, door lamps):
## unshaded, instance colours, brightened so glow picks them up. Fresh copy.
static func detail_lit(energy := 1.6) -> StandardMaterial3D:
	var mat := bulbs()
	mat.albedo_color = Color(energy, energy, energy, 1.0)
	if look_group != "":
		mat.set_meta("wg_energy", energy)
		_register("lit", mat)
	return mat


## Shared wet ground or water for a zone: one material per (surface, lamp colour).
## Never mutate it.
static func surface(name: String, reflect: Color) -> ShaderMaterial:
	if not SURFACES.has(name):
		if not _warned.has("surface:" + name):
			_warned["surface:" + name] = true
			push_warning("MaterialLibrary: unknown surface '%s'" % name)
		name = "street"
	var key := "surface|%s|%s" % [name, reflect.to_html(false)]
	if not _shader_mats.has(key):
		var d: Dictionary = SURFACES[name]
		var params: Dictionary = (d["params"] as Dictionary).duplicate()
		params["base_color"] = Palette.get_color(String(d["base"])).lightened(float(d.get("lighten", 0.0)))
		params["reflect_color"] = reflect
		params["streak_dir"] = STREAK_DIR
		_shader_mats[key] = shader_material("wet_street", params)
	return _shader_mats[key]


## A fresh sign light: emissive like emissive(), plus the hum and the odd bad
## tube. Safe to fade. flicker 0 holds it steady (beacons, safety lights).
static func neon(col: Color, energy: float, flicker := 1.0) -> ShaderMaterial:
	var mat := shader_material("neon_sign", {"color": col, "energy": energy, "flicker": flicker, "unrest": 0.0})
	if look_group != "":
		mat.set_meta("wg_energy", energy)
		_register("sign", mat)
	return mat


## Shared mist sheet per (colour, density). Never mutate it.
static func fog_card(col: Color, density: float) -> ShaderMaterial:
	var key := "fog|%s|%.3f" % [col.to_html(false), density]
	if look_group != "":
		key += "|" + look_group  # M3-15: each zone owns its mist
	if not _shader_mats.has(key):
		var mat := shader_material("fog_card", {"color": col, "density": density})
		_shader_mats[key] = mat
		if look_group != "":
			mat.set_meta("wg_density", density)
			_register("fog", mat)
	return _shader_mats[key]


## Shared cone of lit air per (colour, shafts mode, height). mode is the
## preset's "light_shafts" value. Never mutate it.
static func light_shaft(col: Color, mode: String, height: float) -> ShaderMaterial:
	var key := "shaft|%s|%s|%.2f" % [col.to_html(false), mode, height]
	if not _shader_mats.has(key):
		_shader_mats[key] = shader_material("light_shaft", {
			"color": col, "strength": float(SHAFT_STRENGTH.get(mode, SHAFT_STRENGTH["cards"])), "height": height})
	return _shader_mats[key]


## The one shared ground-disc material (M4-20). Never mutate it. Clamped: energy to
## [0, PROMISE_MARK_ENERGY * PERSON_DISC_ENERGY_SHARE], alpha to [0, 1]. render_priority -1:
## it is drawn before every other see-through thing, so shadows, mist and telegraphs lie over it.
static func person_disc() -> ShaderMaterial:
	if not _shader_mats.has("person_disc"):
		var mat := shader_material("person_disc", {
			"disc_color": Palette.get_color(String(PERSON_DISC["color"])),
			"disc_energy": clampf(float(PERSON_DISC["energy"]), 0.0, PROMISE_MARK_ENERGY * PERSON_DISC_ENERGY_SHARE),
			"disc_alpha": clampf(float(PERSON_DISC["alpha"]), 0.0, 1.0)})
		mat.render_priority = -1
		_shader_mats["person_disc"] = mat
	return _shader_mats["person_disc"]


## Shared Cyberdeck status overlay (M3-7) per (Palette colour name, reduced
## motion): glitch bands, set as an actor's material_overlay. Never mutate it,
## and never put it in flash_materials.
static func glitch_overlay(color_name: String, reduced_motion: bool) -> ShaderMaterial:
	var key := "glitch|%s|%s" % [color_name, reduced_motion]
	if not _shader_mats.has(key):
		_shader_mats[key] = shader_material("glitch", {
			"tint": Palette.get_color(color_name), "motion": 0.0 if reduced_motion else 1.0, "strength": 0.8})
	return _shader_mats[key]


## The one backdrop material (the city below street level). layers comes from
## the preset's "backdrop_layers"; set_backdrop_layers changes it in place.
static func backdrop() -> ShaderMaterial:
	if not _shader_mats.has("backdrop"):
		_shader_mats["backdrop"] = shader_material("backdrop", {
			"layers": 2, "fog_color": Palette.FOG, "roof_color": Palette.FACADE_ROOF.darkened(0.3),
			"light_a": Palette.CYAN, "light_b": Palette.MAGENTA, "light_c": Palette.YELLOW,
		})
	return _shader_mats["backdrop"]


static func set_backdrop_layers(n: int) -> void:
	backdrop().set_shader_parameter("layers", clampi(n, 1, 4))


## Reduced motion: stops ripples, flicker, fog drift and dust in every shader.
static func set_motion(on: bool) -> void:
	motion = 1.0 if on else 0.0
	RenderingServer.global_shader_parameter_set("wg_motion", motion)


## Rain on the ground: 0 dry .. 1 raining. Puddles shrink and rings stop as it
## falls. M1-7's Weather calls this; the default in project.godot is 1.
static func set_wet(amount: float) -> void:
	wet = clampf(amount, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("wg_wet", wet)


static func _can_fade(mat: Material) -> bool:
	return mat is ShaderMaterial and SHADERS.has(String(mat.get_meta("wg_shader", "")).trim_suffix("_fade") + "_fade")


## The camera's occlusion fade, for any material from this library. Only call
## it on a fresh copy (unique, solid, emissive, neon, grimy) or a faded() twin.
static func set_fade(mat: Material, on: bool, a: float) -> void:
	if mat is BaseMaterial3D:
		var std: BaseMaterial3D = mat
		std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if on else BaseMaterial3D.TRANSPARENCY_DISABLED
		std.albedo_color.a = a if on else 1.0
	elif _can_fade(mat):
		var sm: ShaderMaterial = mat
		var base := String(sm.get_meta("wg_shader")).trim_suffix("_fade")
		var want := base + "_fade" if on else base
		sm.shader = shader(want)
		sm.set_meta("wg_shader", want)
		sm.set_shader_parameter("fade_alpha", a if on else 1.0)


static func is_faded(mat: Material) -> bool:
	if mat is BaseMaterial3D:
		return (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	if mat is ShaderMaterial:
		return String(mat.get_meta("wg_shader", "")).ends_with("_fade")
	return false


## The kit atlas a material draws with, whichever kind it is (null if none).
static func atlas_of(mat: Material) -> Texture2D:
	if mat is BaseMaterial3D:
		return (mat as BaseMaterial3D).albedo_texture
	if mat is ShaderMaterial:
		return (mat as ShaderMaterial).get_shader_parameter("albedo_tex") as Texture2D
	return null


## The tint a material multiplies its atlas by.
static func tint_of(mat: Material) -> Color:
	if mat is BaseMaterial3D:
		return (mat as BaseMaterial3D).albedo_color
	if mat is ShaderMaterial:
		var t = (mat as ShaderMaterial).get_shader_parameter("tint")
		return t if t is Color else Color.WHITE
	return Color.WHITE


# --- city looks (M3-15) ---------------------------------------------------------------

static func open_look_group(group: String) -> void:
	look_group = group


static func close_look_group() -> void:
	look_group = ""


static func _register(kind: String, mat: Material) -> void:
	if look_group == "" or mat == null:
		return
	if not _look_mats.has(look_group):
		var empty := {}
		for k in LOOK_KINDS:
			empty[k] = []
		_look_mats[look_group] = empty
	var list: Array = _look_mats[look_group][kind]
	if not list.has(mat):
		list.append(mat)


## A lit pane on a code-built piece (cabin windows, an open container's glow):
## emissive() plus, in an open group, a "pane" entry. roll is 0..1 from the
## building's tile; the pane goes dark when the look's window share is below it.
static func window_glow(col: Color, energy: float, roll: float) -> StandardMaterial3D:
	var mat := emissive(col, energy)
	if look_group != "":
		mat.set_meta("wg_energy", energy)
		mat.set_meta("wg_roll", clampf(roll, 0.0, 1.0))
		_register("pane", mat)
	return mat


## Moves every material of the group. Arguments are clamped as in CityData.look_of.
## set_look(group, 1.0, LOOK_WINDOW_NEUTRAL, 1.0, 0.0) restores every base value.
static func set_look(group: String, sign_dim: float, window_lit: float, fog: float, flicker: float) -> void:
	if not _look_mats.has(group):
		return
	sign_dim = clampf(sign_dim, 0.0, 1.0)
	window_lit = clampf(window_lit, 0.0, 1.0)
	fog = clampf(fog, CityData.LOOK_FOG_MIN, CityData.LOOK_FOG_MAX)
	flicker = clampf(flicker, 0.0, 1.0)
	var g: Dictionary = _look_mats[group]
	for m in g["sign"]:
		var sm: ShaderMaterial = m
		sm.set_shader_parameter("energy", float(sm.get_meta("wg_energy", 1.0)) * sign_dim)
		sm.set_shader_parameter("unrest", flicker)
	for m in g["lit"]:
		var st: StandardMaterial3D = m
		var e := float(st.get_meta("wg_energy", 1.0)) * sign_dim
		st.albedo_color = Color(e, e, e, st.albedo_color.a)
	var share := window_lit / LOOK_WINDOW_NEUTRAL
	for m in g["window"]:
		var v := clampf(float(m.get_meta("wg_window_lit", LOOK_WINDOW_NEUTRAL)) * share, 0.0, 1.0)
		(m as ShaderMaterial).set_shader_parameter("window_lit", v)
		for twin in _twins.get(m.get_instance_id(), []):
			if twin is ShaderMaterial:
				(twin as ShaderMaterial).set_shader_parameter("window_lit", v)
	var ratio := clampf(share, 0.0, 1.0)
	for m in g["pane"]:
		var st: StandardMaterial3D = m
		var on := float(st.get_meta("wg_roll", 0.0)) < ratio
		st.emission_energy_multiplier = float(st.get_meta("wg_energy", 1.0)) if on else 0.0
	for m in g["fog"]:
		var sm: ShaderMaterial = m
		sm.set_shader_parameter("density", clampf(float(sm.get_meta("wg_density", 0.0)) * fog, 0.0, 1.0))


## Drops the group's registry, its entries in _styled and _shader_mats, and their twins.
static func forget_look(group: String) -> void:
	if group == "":
		return
	var suffix := "|" + group
	var dropped := {}
	if _look_mats.has(group):
		for k in LOOK_KINDS:
			for m in _look_mats[group][k]:
				dropped[m.get_instance_id()] = true
	for cache in [_styled, _shader_mats]:
		for key in (cache as Dictionary).keys():
			if String(key).ends_with(suffix):
				dropped[(cache[key] as Material).get_instance_id()] = true
				cache.erase(key)
	for sid in dropped:
		_twins.erase(sid)
		var prefix := "%s|" % sid
		for key in _faded.keys():
			if String(key).begins_with(prefix):
				_faded.erase(key)
	_look_mats.erase(group)


## {kind: int} for every kind (tests, PerfProbe).
static func look_counts(group: String) -> Dictionary:
	var out := {}
	for k in LOOK_KINDS:
		out[k] = (_look_mats[group][k] as Array).size() if _look_mats.has(group) else 0
	return out


## Tests only.
static func look_materials(group: String, kind: String) -> Array:
	if not _look_mats.has(group):
		return []
	return (_look_mats[group].get(kind, []) as Array).duplicate()


## Tests only. key: "energy" (sign, lit, pane), "unrest" (sign), "window_lit" (window), "density" (fog).
static func look_value(mat: Material, key: String) -> float:
	if mat is ShaderMaterial:
		var v = (mat as ShaderMaterial).get_shader_parameter(key)
		return float(v) if v != null else 0.0
	if mat is StandardMaterial3D:
		var st: StandardMaterial3D = mat
		if key == "energy":
			if st.emission_enabled:
				return st.emission_energy_multiplier
			return st.albedo_color.r
	return 0.0

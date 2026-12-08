class_name QualityPresets
extends RefCounted
## Quality presets as data. PRESETS is the only place that knows what Deck and
## PC mean; systems read keys from the active preset. A new preset is a new
## dictionary appended to ORDER, LABELS and PRESETS, not new code.
## Both presets stay on Forward+; SDFGI is forbidden by the design, so there is
## no key for it on purpose.

const ORDER := ["deck", "pc"]  # menu order; add new ids at the end
const LABELS := {"deck": "Deck", "pc": "PC"}

const PRESETS := {
	"deck": {
		"msaa_3d": 1,  # Viewport.MSAA_2X
		"screen_space_aa": 0,  # off
		"scaling_3d_scale": 1.0,
		"shadows": true,
		"directional_shadow_size": 2048,
		"shadow_atlas_size": 2048,
		"omni_shadows": false,
		"max_dynamic_lights": 12,  # per loaded zone; the view's budget
		"max_shadowed_lights": 0,  # region: the nearest N lit lamps cast shadows (M1-10)
		"clutter_shadows": false,  # facade clutter in the sun's shadow pass (M1-10)
		"glow": true,
		"glow_intensity": 0.55,
		"ssr": false,
		"ssao": false,
		"volumetric_fog": false,
		"fog_density": 0.006,
		"reflections": "fake",  # "fake" = low roughness + emissive spill; "ssr"
		"particles_scale": 0.5,
		"light_shafts": "cards",  # "cards" = alpha quads; "volumetric"
		"backdrop_layers": 2,
		"fog_cards": 10,  # mist sheets per loaded zone (M1-5)
		"crowd_scale": 0.6,
	},
	"pc": {
		"msaa_3d": 2,  # Viewport.MSAA_4X
		"screen_space_aa": 1,  # FXAA
		"scaling_3d_scale": 1.0,
		"shadows": true,
		"directional_shadow_size": 4096,
		"shadow_atlas_size": 4096,
		"omni_shadows": true,
		"max_dynamic_lights": 32,
		"max_shadowed_lights": 4,
		"clutter_shadows": true,
		"glow": true,
		"glow_intensity": 0.65,
		"ssr": true,
		"ssao": true,
		"volumetric_fog": true,
		"fog_density": 0.006,
		"reflections": "ssr",
		"particles_scale": 1.0,
		"light_shafts": "volumetric",
		"backdrop_layers": 4,
		"fog_cards": 28,
		"crowd_scale": 1.0,
	},
}


static func ids() -> Array:
	return ORDER


static func is_valid(id: String) -> bool:
	return PRESETS.has(id)


## Deep copy; an unknown id gives detect_default()'s preset.
static func get_preset(id: String) -> Dictionary:
	if not is_valid(id):
		id = detect_default()
	return PRESETS[id].duplicate(true)


## "deck" on a Steam Deck, on a screen 1280x800 or smaller, or headless; else "pc".
static func detect_default() -> String:
	if OS.get_environment("SteamDeck") == "1":
		return "deck"
	if DisplayServer.get_name() == "headless":
		return "deck"
	var size := DisplayServer.screen_get_size()
	if size.x <= 0 or size.y <= 0:
		return "deck"
	if size.x <= 1280 and size.y <= 800:
		return "deck"
	return "pc"


## Steps through ORDER, wrapping. An unknown id starts from detect_default().
static func cycle(id: String, dir: int) -> String:
	var i := ORDER.find(id)
	if i < 0:
		i = ORDER.find(detect_default())
	return ORDER[posmod(i + dir, ORDER.size())]


## Sets the renderer-level switches, and nothing else. Null env or sun is
## allowed so tests can call it with a bare SubViewport.
static func apply(id: String, viewport: Viewport, env: Environment, sun: DirectionalLight3D) -> void:
	var p := get_preset(id)
	if viewport:
		viewport.msaa_3d = int(p["msaa_3d"])
		viewport.screen_space_aa = int(p["screen_space_aa"])
		viewport.scaling_3d_scale = float(p["scaling_3d_scale"])
		viewport.positional_shadow_atlas_size = int(p["shadow_atlas_size"])
	RenderingServer.directional_shadow_atlas_set_size(int(p["directional_shadow_size"]), true)
	if sun:
		sun.shadow_enabled = bool(p["shadows"])
	if env:
		env.glow_enabled = bool(p["glow"])
		env.glow_intensity = float(p["glow_intensity"])
		env.ssr_enabled = bool(p["ssr"])
		env.ssao_enabled = bool(p["ssao"])
		env.volumetric_fog_enabled = bool(p["volumetric_fog"])
		env.fog_density = float(p["fog_density"])

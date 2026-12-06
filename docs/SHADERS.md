# Shader set (M1-5)

What makes Downtown look wet, dirty and lit. Everything here is presentation: no shader, uniform or card can change an outcome, a replay or a save.

## Rules

1. **Shader files live in `assets/materials/shaders/` and are listed in `MaterialLibrary.SHADERS`.** A static check fails on a shader anywhere else, an unlisted one, an include that does not resolve, or a global that `project.godot` does not declare.
2. **Only `MaterialLibrary` names a uniform.** Game code asks for a material by purpose (`surface`, `neon`, `grimy`, `fog_card`, `light_shaft`, `backdrop`) and never calls `set_shader_parameter` itself. A headless test checks that every parameter the library sets is declared in the shader, because the headless renderer compiles nothing and a GPU ignores a misspelt name silently.
3. **Materials are opaque to the rest of the game.** Some are `StandardMaterial3D`, some `ShaderMaterial`. Use `MaterialLibrary.set_fade`, `is_faded`, `atlas_of`, `tint_of`; do not read `transparency` or `albedo_texture`.
4. **No screen-space reads.** No screen texture, depth texture or normal-roughness texture (static check). The Deck preset has no screen-space passes, and the cloud screenshots run on the Compatibility fallback, where they behave differently.
5. **No textures.** All noise is computed in `noise.gdshaderinc`. Nothing to license, nothing to stream, identical on every renderer.
6. **Reduced motion is one global.** Every shader that reads `TIME` multiplies its motion by `wg_motion` (tested). `MaterialLibrary.set_motion(false)` stops ripples, flicker, mist drift and dust at once.
7. **Quality is data.** `backdrop_layers`, `fog_cards` and `light_shafts` in `QualityPresets.PRESETS` are the only switches; `ZoneView.apply_quality` and `MaterialLibrary` read them.

## The shaders

| File | Used for | Built by | What it does |
| --- | --- | --- | --- |
| `wet_street` | all ground planes, canal water | `MaterialLibrary.surface(name, lamp_colour)` | Cracked asphalt or paving slabs (`pave_size`, `crack_amount`, M1-16), then a world-space puddle mask; puddles are smooth and slightly metallic so real lights glint in them; rain rings disturb the normal inside puddles; a streaked tint of the zone's lamp colour stands in for reflections; open water adds a slow swell |
| `grime` (+ `grime_fade`) | kit buildings and props of an outdoor style, containers, zone walls, the Helix tower | `restyle(node, style, variant)` (styles with `grime`), `grimy(colour, rough, grime, pattern, windows, metallic)` | Kit atlas times tint, then triplanar dirt in world space: soot that pools toward the street, streaks down walls, stains on roofs, a wetter band at the foot of a wall. M1-16: a wall pattern (`pattern`: brick, panel, plaster, corrugated, glass), gravel and tar seams on roofs (`roof_detail`) and lit windows (`window_mode`); see `docs/FACADES.md` |
| `neon_sign` (+ `neon_sign_fade`) | sign boards and their rims | `neon(colour, energy, flicker)` | Emissive with a few percent of hum; one sign in four has a bad tube that stutters for a moment every several seconds. Phase comes from where the sign stands |
| `fog_card` | mist sheets | `fog_card(colour, density)` | A flat quad of drifting noise, soft at its edge |
| `light_shaft` | cones under lamps | `light_shaft(colour, mode, height)` | Lit air under a lamp: bright at the head, gone at the street, soft at the silhouette, slow dust. Alpha-mixed, not additive, so it cannot push a lit wall over the glow threshold |
| `backdrop` | one plane under the whole map | `backdrop()` | The city below the city: walks down the view ray through up to four procedural layers of rooftops with skylights; lower streets show through the gaps |

`*_fade` twins define `FADE` and write `ALPHA`; the body is shared through a `.gdshaderinc`. `set_fade` swaps a fresh material to its twin; `faded(src, a)` gives the cached transparent twin of a shared kit material.

## Data

- `MaterialLibrary.SURFACES`: `street`, `plaza` (Helix: paler, smoother, fewer and larger puddles), `yard` (the Stacks: rougher, more standing water), `water`. `ZoneView.ZONE_SURFACE` maps a zone to one; the default is `street`.
- `MaterialLibrary.STYLES[style]["grime"]` and `["streaks"]`: `city_night` 0.55 / 0.35, `industrial` 0.7 / 0.5, `helix_white` 0.18 / 0.1 (Helix stays clean; that is the point of the place). Styles without `grime` (interior, character) stay plain `StandardMaterial3D`.
- `MaterialLibrary.STYLES[style]["variants"]`, `["roof"]`, `["windows"]` and `WALL_PATTERNS` (M1-16): the wall looks a zone picks from, roof detail, and how windows are lit. `restyle` with no variant is the plain style (props and vehicles).
- `MaterialLibrary.SHAFT_STRENGTH`: `cards` 0.3 (Deck), `volumetric` 0.15 (PC, where volumetric fog already lights the air).
- Globals in `project.godot` `[shader_globals]`: `wg_motion` (1, or 0 for reduced motion) and `wg_wet` (0 dry to 1 raining; `MaterialLibrary.set_wet`, for M1-7's weather and later story beats).
- Presets: `fog_cards` 10 (Deck) / 28 (PC) per loaded zone, `backdrop_layers` 2 / 4, `light_shafts` `cards` / `volumetric`.

## Where the view uses them

- `ZoneView`: ground and water surfaces; one shaft per street lamp and per yard work light (`shafts`); mist sheets along the canal first, then under every second lamp (`fog_cards`, hidden past the preset's cap in build order). Shafts are not lights: they stay on when a lamp is over the light budget, so a Deck street still looks lit.
- `RegionView.make_backdrop(size)`: one plane 64 tiles wider than the map on every side, 1.6 below the street. The slice street has one too.
- `BuildingKit`: sign boards and facade signs use `neon`; containers use `grimy`.
- `CameraRig._set_fade` calls `MaterialLibrary.set_fade` for every fade material.

## Adding a shader

1. Put `name.gdshader` in `assets/materials/shaders/`, add `name` to `SHADERS` (and a new include to `SHADER_INCLUDES`: the export smoke test checks a pack carries every file in `MaterialLibrary.shader_files()`). Includes use full `res://` paths.
2. Add a builder to `MaterialLibrary` that returns a material from `shader_material(name, params)`; add it to `_shader_materials()` in the tests so its parameters are checked against the source.
3. If it animates, declare `global uniform float wg_motion;` and multiply by it. If it must fade, write the body in a `.gdshaderinc` and add a `name_fade` twin.
4. Render a fixture under xvfb and read the log: a compile error prints `SHADER ERROR` there and nowhere else.

## Known limits

- `wet_street` assumes a flat, upward-facing mesh (it rebuilds the normal from world up). Do not put it on a box or a ramp.
- The cloud renderer is the Compatibility fallback: SSR, SSAO and volumetric fog do not run there, so PC's extra reflections and real shafts are for Brian's playtest. What the screenshots show is close to the Deck preset.
- Ground chunks are 4 tiles because the Compatibility renderer caps lights per mesh; the seams between chunks can show where many lights overlap. Forward+ does not have the cap.
- Label3D letters on a sign do not flicker with its rim; only the board and rim do.

# Style guide (3D isometric)

## Camera and scale

- Orthographic camera, yaw 45 degrees, pitch -35.26 degrees (true isometric). Zoom range 10 to 26 (`Camera3D.size`).
- 1 tile = 1 world unit. Clay is about 1.8 units tall. Buildings are 3 to 6 units tall so streets stay readable.
- The camera sits at +X/+Z, so south (+Z) and east (+X) faces are the ones players see. Put signage and detail there.

## Palette

| Role | Hex |
| --- | --- |
| Background | `#071019` |
| Cyan (player, tech, street light) | `#3ee8ff` |
| Magenta (signage, katana, swarm) | `#ff4fd8` |
| Green (evidence, drifter) | `#65ff9a` |
| Red (bruiser, danger, HP) | `#ff536f` |
| Yellow (sniper, warm windows) | `#ffd45c` |

## Readability rules

- Every actor has a ground ring in its role colour plus a distinct silhouette: wide box for Bruiser, tall and thin with a barrel for Sniper, small sphere for Swarm, translucent column for Drifter.
- Telegraphs are drawn on the ground: a red disc for melee, a yellow line for ranged. They brighten as the windup progresses.
- Clay carries a soft key light so he reads in dark alleys.
- Lights are assigned per mesh, so large surfaces (the ground) are split into 4x4 chunks.

## Replacement tracker

Art is CC0 only (public repo): no Mixamo, Synty or Sketchfab files. Every model is looked up by role through `assets/asset_table.gd`, so a replacement is a one-line change there.

| Placeholder | Replace with | Item |
| --- | --- | --- |
| Clay (capsule + hat) | KayKit Rogue body, tinted, with code-built hat, coat, visor, pulse gun and katana | M1-6 |
| Enemy primitives | KayKit bodies per role with code-built accessories; the Drifter stays a translucent column | M1-6 |
| Box buildings | KayKit City Builder and Space Base pieces, restyled to the night palette; keep footprints and the occluder collider | M1-3, M1-4 |
| Window strips | Emissive signage and window shader | M1-5 |

### How to swap a model

Put the CC0 file under `assets/kits/<pack>/` (with the pack's license file, and a line in `assets/LICENSES.md`), then add one line to `MODELS` in `assets/asset_table.gd`: `"char.bruiser": "res://assets/kits/<pack>/<file>.glb"`. Add `MODEL_SCALE` or `MODEL_YAW_DEG` entries if the kit's units or facing differ (kits that face -Z need 180). Nothing else changes: `AssetTable.spawn(role)` loads it, and if the file is missing or fails to load the game falls back to the `PrimitiveKit` stand-in and warns. Character roles must meet the actor contract written at the top of `assets/primitives/primitive_kit.gd`. Materials are never built by hand: ask `MaterialLibrary` (`assets/materials/material_library.gd`).

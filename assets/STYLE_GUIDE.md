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
| Hint amber (Story-mode hint ring and line on story panels only, M2-11; never in the world view) | `#f2a65a` |

## Readability rules

- Every actor has a ground ring in its role colour plus a distinct silhouette that reads without colour (check a greyscale copy of `docs/screenshots/cast.jpg`). Bodies are KayKit rigs tinted a muted role colour; the saturated colour is only on emissive accessories and the ring (M1-6):

| Character | Body (scale) | Reads by | Glow | Ring |
| --- | --- | --- | --- | --- |
| Clay | Rogue (0.82), coat blue | fedora, coat skirt | cyan visor and coat seam, cyan pulse gun or magenta katana | cyan |
| Bruiser | Barbarian (1.05), dusky red | widest: shoulder plates, big fist | red plate edges and knuckles | red |
| Sniper | Mage (0.9), khaki | long dark barrel | yellow scope eye and muzzle | yellow |
| Swarm | Rogue Hooded (0.55), plum | clearly smallest, hooded | magenta claws | magenta |
| Hacker | Mage (0.82), teal | antenna, deck in the off hand | cyan visor, deck screen, antenna tip | dim cyan |
| Stalker | Rogue Hooded (0.92), night purple | dark hood, twin blades | magenta eyes and blades | magenta |
| Drifter | code-built column | translucent, no limbs: a Wraith, not a person | green veil | green |
- Telegraphs are drawn on the ground: a red disc for melee, a yellow line for ranged. They brighten as the windup progresses.
- Clay carries a soft key light so he reads in dark alleys.
- People Clay can talk to have no ring; they stand in a soft warm pool (`KEY_LIGHT`, M4-20), dimmer than any gold mark, and it never moves.
- Lights are assigned per mesh, so large surfaces (the ground) are split into 4x4 chunks.

## Zones

Each zone keeps one look so you know where you are without the map (M1-3 and M1-4).

- **Precinct Row:** sodium street lights on brick and tired offices (KayKit blocks C and D, E and F). Few signs: the precinct's board, the car pool, the morgue and one shop or so. Blue and red beacons on the precinct roof. Clutter is hydrants, bins, benches and the odd crate.
- **Neon Arcade:** magenta and cyan. Shopfronts and tall tenements (blocks A, B, G, H), a lit name board on about every second lot, strings of coloured bulbs across Lantern Street every 8 tiles, the Paper Lantern's vertical board. Busier clutter: dumpsters and crates as well as bins. Mama Seo's cart is the one warm light on the street.
- **Helix Plaza:** white and cyan. Every building is white (the `helix_white` kit style, used nowhere else); the tower is four white setbacks with cyan window bands, a crown of cyan fins and the HELIX board, visible from Gantry Street over the Overline. A cyan-railed fence with security posts closes the forecourt, ringed by small white ground lights; the sealed lift is a dull red bar on the tower face. The cleanest zone: benches and service lights only.
- **The Stacks:** amber, tight, stacked. Shipping containers in four dull colours, one box per level with ribs and door rods, two or three high; a corrugated fence with amber strips along the Arcade side. Four amber work lights on poles over the container yard (first in the zone's light budget), a painted 7 on the yard floor, trucks and a crate stack. Heavy clutter: crates, barrels and pallets.
- **Canal Edge:** black water and warm mission light. The water sits below a stone quay with bollards, a dim cyan line under the lip; bridges and the pier have plank decks and railings; the ferry is moored by the pier. Warehouses and boathouses from industrial pieces, tenements on Quay Road. The mission's warm window strip and door light; a grated arch with a faint green glow over the tower outflow.
- **The Overline and the walls:** the Overline is a dark wall to 3.2 with a yellow hazard stripe, pylons, and a deck at 6.0 with a cyan rail light; the deck runs over each gate and carries the street's board (GANTRY ST, SHUTTLE LN, QUAY RD). The tower wall is white with a cyan strip; the Arcade's back wall has small dark windows and a pipe run.
- Shop boards: dark backing, bright rim, the name in light letters on the camera side (south, or east where the south is not street). Names come from the bible's list; a seed decides which lot carries which.
- Kit buildings are fitted to their lots by non-uniform scale; lots longer than 7 tiles are split into equal pieces so nothing stretches past about 1.4x.

## Replacement tracker

Art is CC0 only (public repo): no Mixamo, Synty or Sketchfab files. Every model is looked up by role through `assets/asset_table.gd`, so a replacement is a one-line change there.

| Placeholder | Replace with | Item |
| --- | --- | --- |
| Clay (capsule + hat) | KayKit Rogue body, tinted, with code-built hat, coat, visor, pulse gun and katana | M1-6 (done) |
| Enemy primitives | KayKit bodies per role with code-built accessories; the Drifter stays a translucent column | M1-6 (done) |
| Box buildings | KayKit City Builder and Space Base pieces, restyled to the night palette; keep footprints and the occluder collider | M1-3, M1-4 (done) |
| Window strips | Emissive signage and window shader | M1-5 |

### How to swap a model

Put the CC0 file under `assets/kits/<pack>/` (with the pack's license file, and a line in `assets/LICENSES.md`), then add one line to `MODELS` in `assets/asset_table.gd`: `"char.bruiser": "res://assets/kits/<pack>/<file>.glb"`. Add `MODEL_SCALE` or `MODEL_YAW_DEG` entries if the kit's units or facing differ (kits that face -Z need 180). Nothing else changes: `AssetTable.spawn(role)` loads it, and if the file is missing or fails to load the game falls back to the `PrimitiveKit` stand-in and warns. Character roles must meet the actor contract written at the top of `assets/primitives/primitive_kit.gd`. Materials are never built by hand: ask `MaterialLibrary` (`assets/materials/material_library.gd`).

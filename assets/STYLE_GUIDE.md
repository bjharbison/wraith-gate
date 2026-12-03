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

| Placeholder | Replace with |
| --- | --- |
| Clay (capsule + hat) | Rigged detective model (Mixamo animations: idle, run, dash, shoot, slash) |
| Enemy primitives | Kenney / Synty sci-fi kits, recoloured to role colours |
| Box buildings | Modular cyberpunk facade kit; keep footprints and the occluder collider |
| Window strips | Emissive window texture atlas |

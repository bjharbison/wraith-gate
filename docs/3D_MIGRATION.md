# Wraith Gate: 2D to 3D isometric migration

Decision date: 2026-12-02. Wraith Gate moves from 2D isometric (procedural 2D vector placeholders, 40x20 px diamond tiles) to **3D isometric**: real 3D geometry, real-time lighting and shadows, drawn through an orthographic camera at a fixed isometric angle.

## Why

The game's identity is neon on dark. In 2D every glow, reflection and shadow has to be painted. In 3D, light from a neon sign spills onto wet pavement, characters cast shadows, and buildings in front of Clay can fade out. District lighting personalities in the brief (Neon Heights at street level, clinical Helix Campus, daylight on the Flooded Sector) become lighting setups rather than repainted art.

## The one rule that makes this safe

**Game logic stays in tile space. 3D is a view.**

- Every gameplay position is a `Vector2` in tile units on the `WorldGrid`. Tile `(x, y)` maps to world `(x, 0, y)` in 3D. `Iso.to_world()` and `Iso.to_tile()` (engine/iso.gd) are the only conversion points.
- `WorldGrid` keeps `AStarGrid2D` + grid line of sight. Pathfinding, aggro and collision never touch the 3D physics engine, so they stay deterministic and headless-testable.
- Simulation (`CombatSystem`, `Story`, `City`) advances in `_physics_process` at 60 Hz. The 3D nodes (`WorldView3D`, `ActorView`) read state in `_process` and never decide outcomes.
- Saves contain tile-space data only, as `[x, y]` arrays. No `Vector3` is ever serialized.

Consequence: the old determinism, save and pathfinding guarantees carry over unchanged. Only the presentation layer is new.

## Camera

- `CameraRig` (engine/camera_rig.gd): a pivot `Node3D` that smoothly follows Clay, with an orthographic `Camera3D` child.
- Fixed angle: yaw 45 degrees, pitch -35.26 degrees (true isometric). Zoom changes `Camera3D.size`, clamped 10 to 26.
- Shake is a temporary offset on the camera, never on the pivot, driven by deterministic sin/cos (no RNG). Disabled by the reduced-motion setting.
- Input directions are rotated by the camera yaw so "up" on the stick moves Clay up the screen.

## Occlusion

Buildings are `StaticBody3D` on collision layer 2 (`occluders`). Each frame the rig casts rays from the camera toward Clay (head, middle, feet, both sides, and where he will be in 0.35 s) against layer 2 only; any building hit fades and restores when it no longer blocks. Since M1-12 it also casts one ray at each enemy that is aggro or showing a telegraph within 14 tiles of Clay (nearest six a frame, `CameraRig.watch_targets`), so nothing winds up unseen in an alley. Every hit passes `CameraRig.is_occluding`, so a ray that ends inside a wall does not fade it. Characters have no physics bodies, so the cast cannot hit them.

## Renderer

`forward_plus` (Vulkan). Steam Deck runs Vulkan natively. Glow, volumetric-free fog and SSR-free wet floors (low roughness plus emissive spill) keep the cost modest. Budget: 60 FPS on Deck; profile before adding SSR, SDFGI or volumetric fog. A browser demo, if ever wanted, needs the Compatibility renderer and will lose glow quality.

## Art pipeline

Placeholder geometry is built in code from primitives (boxes, cylinders, capsules) with emissive accents, following the palette in `assets/STYLE_GUIDE.md`. Replacement path: Kenney / Synty / Mixamo models dropped onto the same `ActorView` and building builders. Tile size is 1 world unit; a character is about 1.8 units tall.

## Slice 3D-1 scope (this commit)

Done means: playable, headless tests green, save/load round-trips.

1. Movement, camera, collision against the grid, pause.
2. Combat verbs: Pulse Gun (ranged), Plasma Katana (melee, hit-stop), Phase Dash. Frame data in `combat/combat_data.gd`.
3. Enemies: Bruiser, Sniper, Swarm, plus one passive Drifter. State machine idle/pursue/windup/attack/recover/defeated with telegraphs; aggro needs radius AND line of sight; attack-token cap of 2.
4. Rewards: XP and credits on kill, applied once via the defeated ledger.
5. Objective: seeded murder case; collect three evidence items in Downtown.

Deferred to the next slices: Cyberdeck, level-up choice UI, Investigation Board and accusation, Helix interior, Aperture Warden boss, Living City emergencies UI, narrative provider beyond offline templates.

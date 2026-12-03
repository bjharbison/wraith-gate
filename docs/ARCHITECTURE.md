# Architecture (slice 3D-1)

```
engine/      main.gd + main.tscn (orchestrator, fixed tick, save/load, fixtures)
             iso.gd (tile <-> world, screen -> tile direction)
             world_grid.gd (AStarGrid2D, LOS, wall sliding)
             district_data.gd (authored Downtown layout)
             camera_rig.gd (ortho iso camera, shake, occlusion fade)
             world_view_3d.gd (3D drawing of the simulation)
             input_setup.gd, palette.gd, save_system.gd
combat/      combat_data.gd (all numbers, frame data), combat_system.gd
story/       story_director.gd      (autoload Story)
simulation/  living_city.gd         (autoload City)
ai/          narrative_provider.gd  (autoload Narrative, offline templates)
ui/          hud.gd
tests/       validate_project.py (static), headless_tests.gd (behavioural)
tools/       run_tests.sh
```

## Layers

1. **Simulation** (tile space, deterministic): `WorldGrid`, `CombatSystem`, `StoryDirector`, `LivingCity`. Positions are `Vector2` in tile units. Advanced only from `main._physics_process` at 60 Hz. No node, renderer or physics-engine dependencies, so it all runs in headless tests.
2. **View** (3D, read-only): `WorldView3D` and `CameraRig` read simulation state in `_process`. They never write it. Building colliders exist only for the camera occlusion ray (layer 2).
3. **HUD** (read-only): `Hud` reads the orchestrator's state.

Signals flow one way, simulation to presentation: `impact`, `player_hurt`, `player_died`, `enemy_defeated`, `shot_fired` (combat); `evidence_collected`, `case_file_complete` (Story); `city_event` (City).

## Determinism

- `Story.generate(seed)` seeds `Story.rng` from `seed::story::v<GENERATION_VERSION>`, rolls the truth, then `CombatSystem.spawn_roster(Story.rng, ...)` consumes the same stream in fixed order. Same seed, same world.
- `City` has its own stream (`seed::city`).
- Presentation uses no RNG: window lights and narrative template choice come from `hash()`, and shake is sin/cos.
- Enemy repath times are staggered by spawn index, not by RNG.

## Combat model

- Player verbs (Pulse Gun, Plasma Katana) and enemy archetypes are frame data in `CombatData`: startup / active / recovery, cooldowns, costs, ranges.
- Enemy state machine: `idle -> pursue -> windup -> attack -> recover`, plus `stagger` and `return` (leash). Aggro needs radius AND line of sight; the passive Drifter only reacts once struck.
- At most `ATTACK_TOKENS` (2) enemies commit to an attack at once.
- Each katana swing hits each target once (per-action hit list). Hit-stop is capped at 6 frames.
- Dash grants i-frames; enemy shots pass through a dashing Clay.
- `damage_taken_mult` is clamped to [0.25, 2.0] wherever it is applied.

## Saves

`user://wraith_gate_save.json`. Written to a `.tmp` file, then renamed into place. The 3D line restarts at `save_version` 1; migrations chain one step at a time in `SaveStore.migrate()`.

Load order: regenerate the seeded world, then overlay the save. The defeated ledger marks enemies dead with `rewarded = true` (no posthumous XP), the live snapshot restores HP, position and aggro, and positions inside walls fall back to spawn.

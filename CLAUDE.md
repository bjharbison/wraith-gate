# Working on Wraith Gate

- Read `docs/3D_MIGRATION.md` and `docs/ARCHITECTURE.md` before changing code.
- The hard boundaries in the project brief still apply: LLMs decorate and never decide, offline play always works, the world derives deterministically from the seed, and cleared stays cleared.
- Gameplay logic lives in tile space (`Vector2`). Only `Iso` converts to 3D. Never decide an outcome in the view, and never serialize a Vector2 or Vector3.
- The map is one tile grid for the whole region (`docs/REGION.md`). Build a world only through `Region.world_for(version)`; open and close zones only through `Region.apply_beat`; the view streams zones and the simulation never asks what is loaded. Layout data is in `engine/zones/`; a prop that blocks is a layout row, never a view-only node.
- All combat numbers go in `combat/combat_data.gd`. Clamp anything that stacks.
- Never call the global `randi()` / `randf()`. Use the owning system's RNG, or `hash()` for presentation.
- GDScript: tabs only. Autoload names (Story, City, Narrative, SaveSystem, Settings) must not match a `class_name` (StoryDirector, LivingCity, NarrativeProvider, SaveStore, SettingsStore).
- Before calling a change done, run `GODOT_BIN=... bash tools/run_tests.sh` and keep it green. Visual changes: render with `--screenshot=PATH` (add `--fixture=...`) and look at the image.
- v0.1 is built by scheduled runs. The approved design is `docs/superpowers/specs/2026-12-02-v0.1-full-build-design.md`; run rules are `docs/RUN_RULES.md`; the work queue is `docs/BACKLOG.md`. Build specs are `docs/specs/<item-id>.md`: follow the spec's names and order, and fix the spec in the same commit if it turns out wrong.
- Story content, cast and the fact vocabulary are in `docs/story/BIBLE.md` (roster as data: `story/data/cast.json`). Text for the game is original and follows the bible's voices; new names and facts go into the bible first.
- Only `assets/materials/` constructs materials or loads shaders. Shader files live in `assets/materials/shaders/` and are listed in `MaterialLibrary.SHADERS`; only `MaterialLibrary` names a uniform; treat a material as opaque (`MaterialLibrary.set_fade` / `is_faded` / `atlas_of`), never read its properties (`docs/SHADERS.md`). Simulation code takes collaborators as arguments and never reads an autoload.
- Building looks are data (`docs/FACADES.md`): wall looks in `MaterialLibrary.STYLES`, per-zone picks in `ZoneView.ZONE_VARIANTS`, clutter rates in `FacadeKit.RECIPES`. Clutter is view-only, comes from `hash()` of the building's tile (never the seed or an RNG) and keeps inside the reach rules; anything that should block is a layout row.
- Reference every model, animation and texture through `assets/asset_table.gd`; never hard-code an asset path in a script. Art and audio must be CC0 and listed in `assets/LICENSES.md`.

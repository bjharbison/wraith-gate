# Working on Wraith Gate

- Read `docs/3D_MIGRATION.md` and `docs/ARCHITECTURE.md` before changing code.
- The hard boundaries in the project brief still apply: LLMs decorate and never decide, offline play always works, the world derives deterministically from the seed, and cleared stays cleared.
- Gameplay logic lives in tile space (`Vector2`). Only `Iso` converts to 3D. Never decide an outcome in the view, and never serialize a Vector2 or Vector3.
- All combat numbers go in `combat/combat_data.gd`. Clamp anything that stacks.
- Never call the global `randi()` / `randf()`. Use the owning system's RNG, or `hash()` for presentation.
- GDScript: tabs only. Autoload names (Story, City, Narrative, SaveSystem) must not match a `class_name` (StoryDirector, LivingCity, NarrativeProvider, SaveStore).
- Before calling a change done, run `GODOT_BIN=... bash tools/run_tests.sh` and keep it green. Visual changes: render with `--screenshot=PATH` (add `--fixture=...`) and look at the image.

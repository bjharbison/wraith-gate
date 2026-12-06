# Build specs

One file per `[O]` backlog item, named `<item-id>.md`. Written by the Design run; a Build run may only take an `[O]` item whose spec is here.

Every spec has the same sections:

1. **Goal** and what is out of scope.
2. **Files** to create or change.
3. **Data shapes** and **signatures** (exact names; do not rename).
4. **Tests first**: the checks to write before the code, with the test function names.
5. **Acceptance**: what must be true to mark the item done.
6. **Fixtures to screenshot**, with the output path under `docs/screenshots/`.
7. **Decisions already made**: do not re-decide these. If one turns out to be wrong, change it, say why in `docs/RUNLOG.md`, and fix the spec in the same commit.

Conventions shared by all specs:

- New headless tests go in `tests/headless_tests.gd` and are added to the `tests` list in `_init()`. New static checks go in `tests/validate_project.py`.
- New required files are added to `REQUIRED` in `tests/validate_project.py`.
- Simulation code takes its collaborators as arguments and never touches an autoload, so tests can build it with `.new()`.
- A spec lists the order of work. Follow it: later steps assume earlier ones.

## Dependency order inside M0

```
M0-3 asset table ──> M0-4 kits ──> M1-6 characters
        └──────────> M0-8 quality presets ──> M1-7 particles
M0-5 bot player   (independent)
M0-6 save v2      (independent; touches main.gd save/load only)
```

If two Build runs land on the same day, the later one rebases; the files each spec touches are chosen to overlap as little as possible.

## Dependency order inside M1

```
M1-1 region core ─┬─> M1-3 Row + Arcade dressing ──> M1-4 Helix, Stacks, canal ──┐
M1-2 layout ──────┤                                                              ├──> M1-10 perf ──> M1-11 CP1
                  ├─> M1-8 encounters (also makes the region the default) ───────┤
                  └─> M1-9 interiors + the precinct ─────────────────────────────┘
M1-6 characters   (independent; slice street)        M1-5 shaders [F] (after M1-3 so there is something to shade)
M1-7 particles    (independent; slice street)
```

- M1-3, M1-8 and M1-9 touch different files apart from `engine/main.gd` and `engine/world_view_3d.gd`; whoever lands second rebases. M1-4 must wait for M1-3.
- M1-6 and M1-7 were written against the slice street. After M1-8 a plain launch is the region, and the slice fixtures (`combat`, `cast`, `fx`, ...) pin generation 1, so those specs' fixtures keep working unchanged.
- M1-9 says what to do with saves both before and after M1-8.
- The map everyone works from: `docs/REGION.md` and `docs/maps/downtown.txt`.
- M1-5 (shaders) is on `main`. Anything that needs a material asks `MaterialLibrary` (`docs/SHADERS.md`); M1-7's weather calls `MaterialLibrary.set_wet(intensity)` so puddles follow the rain, and M3-7's glitch overlay is added as a new shader the way `docs/SHADERS.md` describes.
- M1-14 (sprint) and M1-15 (pickups) are independent of each other and of M1-9; all three share `combat_system.gd`, `main.gd` and `replay_codec.gd`, so whoever lands second rebases. Neither changes `REPLAY_VERSION`; M1-9 does. M4-3 (audio) can subscribe to M1-15's `pickup_dropped` / `pickup_collected`.
- M1-13 (difficulty and Clay's health) is independent of M1-7, M1-8 and M1-9; it shares `combat_system.gd` and `main.gd` with them, so whoever lands second rebases.

## Specced ahead (later milestones)

M3-7 (Cyberdeck), M3-8 (level-up choices) and M3-9 (Sublevel Seven and the Aperture Warden; needs M1-9 and M1-8) are written ahead to keep six specs ready; they are taken when M3 is reached. They share the replay bit field: attack 1, dash 2, swap 4, interact 8 (M1-9), level-up pick `<< 4` (16 and 32, M3-8), sprint 64 (M1-14), hack 128 (M3-7). Pad buttons: LT is Sprint (M1-14), so M3-7's Hack is on LB and zoom moves to the right stick when M3-7 lands. M3-8 needs M1-13's `set_tuning`; M3-7 needs M1-7's effect seams.

# Wraith Gate v0.1 backlog

Work top to bottom. Roles: `[F]` Design run (Fable), `[O]` Build run (Opus, needs a spec in `docs/specs/<id>.md`), `[O-free]` Build run, no spec needed. Mark done as `- [x] ... (YYYY-MM-DD, abc1234)`. Rules: `docs/RUN_RULES.md`. Design: `docs/superpowers/specs/2026-12-02-v0.1-full-build-design.md`.

An `[O]` item with a spec is marked `(spec: yes)`; a static test fails if the file is missing. Spec order and dependencies: `docs/specs/README.md`. M1 is finished (CP1 built 2026-12-07); Build runs start M2 with M2-5. M2's seven `[O]` items are all specced (2026-12-07) and listed in landing order: M2-5 first, because it builds what the others share. M3-7, M3-8 and M3-9 are specced ahead; they wait for their milestone. Ten specs are ready. If the top item's branch is in progress from an earlier run today, take the next one.

The Design run keeps at least six `[O]` items specced ahead at all times; writing those specs is part of every Design run and comes before its own `[F]` item when the buffer is low.

## M0 Foundations

- [x] M0-1 [F] Write specs for M0-3 to M0-8. Update `docs/ARCHITECTURE.md` and `CLAUDE.md` for the v2 design (asset table rule, run rules pointer). Update the project brief if the Projects tool is available. (2026-12-03, dab059b)
- [x] M0-2 [F] Story bible: `docs/story/BIBLE.md`. Core cast of 6 with voice, secret, lie and want; the 15 beats for the Canon Case; the fact vocabulary the generator uses; side-cast roster of 12+ with routines. (2026-12-03, dab059b; roster data in `story/data/cast.json`)
- [x] M0-3 [O] Asset table (`assets/asset_table.gd`) and material library (`assets/materials/`), plus the test that fails on asset paths outside them. Move existing primitives behind the table. (spec: yes) (2026-12-03, dfadd4a)
- [x] M0-4 [O] Import the first CC0 kits (city, sci-fi base, characters), verify licenses, fill `assets/LICENSES.md`. Screenshot a kit showcase fixture. (spec: yes) (2026-12-03, cc794f5)
- [x] M0-5 [O] Bot player v1 from `tools/demo_pilot.gd`: goal planner for move/fight/collect, replay record and `--replay=FILE`, headless `--bot` mode that exits non-zero on a stall. (spec: yes) (2026-12-03, 2f1f112)
- [x] M0-6 [O] Save v2 scaffold and migration v1 -> v2; `GENERATION_VERSION` 2 behind a flag until M2. (spec: yes) (2026-12-03, a7e0290)
- [x] M0-7 [O-free] Export presets for Windows and Linux, `docs/INSTALL.md` (PC and Steam Deck as non-Steam game), controller-first input audit at 1280x800. (2026-12-02, 73412cb)
- [x] M0-9 [O-free] Exports must carry story data: add `*.json` under `story/` to the include filter of both presets in `export_presets.cfg`, and a static check that fails if a preset would leave `story/data/cast.json` out. Smoke-test that an exported build can read it. (found 2026-12-03) (2026-12-03, d9c6d20)
- [x] M0-8 [O] Quality presets as data (Deck, PC) with a settings menu entry. (spec: yes) (2026-12-03, ddc0f36)

## M1 The region (checkpoint CP1)

- [x] M1-1 [F] Region and zone streaming design + core: `engine/region.gd`, zone data format, adjacency loading, simulation for unloaded zones. Specs for M1-3 to M1-9. (2026-12-04, ac5b7be; design in `docs/REGION.md`; `--gen=2` plays the region)
- [x] M1-2 [F] Downtown layout: 5 zones (Precinct Row, Neon Arcade, Helix Plaza, the Stacks, Canal Edge) at about 160x120 tiles total, landmarks, sightlines, beat gates, evidence and encounter candidate sites. (2026-12-04, ac5b7be; data in `engine/zones/`, map in `docs/maps/downtown.txt`)
- [x] M1-3 [O] Build Precinct Row and Neon Arcade from kit pieces with seeded dressing: kit buildings fitted to lots, sign boards with names, kerbs and paint, clutter from the seed, fading of kit buildings. (spec: yes) (2026-12-04, 73c051a)
- [x] M1-4 [O] Build Helix Plaza, the Stacks and Canal Edge; dress the Overline and the zone walls. Needs M1-3. (spec: yes) (2026-12-04, 46a812e)
- [x] M1-5 [F] Shader set: wet street with puddle mask and rain ripples, triplanar grime, emissive signage with flicker, fog cards, light shafts, city-depth backdrop. (2026-12-05, 8023ec3; reference in `docs/SHADERS.md`)
- [x] M1-6 [O] Clay and the 5 enemy roles as rigged animated characters with role silhouettes; hook animations to combat frame data. (spec: yes) (2026-12-04, ceac3db)
- [x] M1-13 [O] Difficulty (Story, Normal, Hard) and Clay's health option, combat part: levels as data in `CombatData.DIFFICULTY` (damage taken, attack tokens, telegraph length), max HP in +50% steps up to +200%, both in the settings file and the pause menu, changeable any time, carried in replay headers, never in the save and never changing the world. (playtest 2026-12-04) (spec: yes) (2026-12-05, fa30e8c)
- [x] M1-14 [O] Sprint: hold a button to run up to 60% faster than walking, draining stamina, with the stamina bar showing it; numbers in `CombatData`, clamped; bot and replay unaffected unless they sprint. Sprint is on **LT** (Brian, 2026-12-05); keyboard Left Ctrl. One stamina pool; rules and numbers in the spec. (playtest 2026-12-05) (spec: yes) (2026-12-06, ed9b36d)
- [x] M1-15 [O] Pickups from defeated enemies, not every time: what drops (mostly health; others only if something uses them), drop chance per role, rolled from the seed and the enemy id (no global RNG), shown in the world, collected by walking over, kept collected in the save (cleared stays cleared). Health cells only in v0.1. (playtest 2026-12-05) (spec: yes) (2026-12-06, e1ff6ea)
- [x] M1-16 [F] Building look pass: facades that are not plain boxes (windows, doors, shutters, awnings, pipes, vents, AC units, balconies, ledges, billboards, roof clutter) and real texture detail on walls, roofs and ground, from CC0 kits or generated; per-zone variety. Screenshot each zone before and after. (playtest 2026-12-05: "buildings looked very boring", "not a lot of textures") (2026-12-06, deea143; reference in `docs/FACADES.md`)
- [x] M1-7 [O] Particles and feedback: rain, steam, sparks, muzzle flash, katana trail, hit flash, knockback. (spec: yes) (2026-12-05, 1bfc5b9)
- [x] M1-8 [O] Encounters across the region: finite rosters per zone (56 enemies), per-zone defeated ledger and saves, idle-enemy tiering for far zones, safe-opening and reachability tests at region scale; a new game starts in the region. (spec: yes) (2026-12-05, 63277bd)
- [x] M1-9 [O] Interiors framework (rooms as their own grids, doors, Interact) and the precinct interior with Clay's office. M1-15 (pickups) is on main: also add its `space` guard in `CombatSystem._collect_pickups` and `test_pickups_wait_outside` (M1-15 spec, step 9 and test 17). (spec: yes) (2026-12-06, 622acc6)
- [x] M1-12 [O-free] Occlusion at region scale: besides the ray to Clay, the camera fades any building that hides an aggro enemy or a telegraph within 14 tiles of him (one ray per such enemy, at most 6 a frame), so nothing winds up unseen in a 2-tile alley. Pass every hit through `CameraRig.is_occluding` (2026-12-06) so a ray that ends inside a wall does not fade it. Test with a Bruiser behind an Arcade block; screenshot before and after. Do after M1-8. (found 2026-12-04) (2026-12-07, 9b5255e)
- [x] M1-17 [O-free] Steam vents in the region: a `steam_vents` list per zone layout (street cells against a building face the camera sees, checked by the same test as the slice's), built and freed with the zone inside the particle budget. Today only the slice street has vents; the region gets rain only. (found 2026-12-05) (2026-12-07, 9fd1e8a)
- [x] M1-18 [O-free] City toasts in the region: `LivingCity` now keeps one record per zone (M1-8), so once stability drops below 35 (about 15 minutes in) every city turn can raise five toasts at once, each naming a zone id through `capitalize()`. Use the zone's name from the region and at most one city toast per turn (the worst zone). Test with five records at low stability. (found 2026-12-05) (2026-12-06, db3ded8)
- [x] M1-19 [O-free] The Stacks look pass, second part: M1-16 gave containers sheet ribs and the yard slabs, but only two kit buildings stand there, so the zone changed least. In `BuildingKit._container`: door hardware and a painted code on the door end, a few open containers lit from inside (emissive, no lights), and yard-office cabins with lit windows on some top-level stacks, all from `hash()` of the row key and inside the stack's footprint. Screenshot `at:container_yard` before and after. (found 2026-12-06) (2026-12-07, d20646a)
- [x] M1-10 [O-free] Performance pass: AI tiering, pooling, draw-call and light budgets per zone; record numbers in `docs/PERF.md`. Include M1-16's facade clutter (two draw calls a building, 169 in the Arcade; switches: `FacadeKit.CAST_SHADOWS` and the rates in `FacadeKit.RECIPES`), M1-17's 20 steam columns and the enemy occlusion rays, and M1-19's container details (about 284 draw calls in the Stacks, 101 of them painted-code labels; switches `BuildingKit.CONTAINER_OPEN_EVERY` / `CONTAINER_CABIN_EVERY`). (2026-12-07, bff9e49; numbers in `docs/PERF.md`)
- [x] M1-11 [O-free] Checkpoint CP1 build and release. (2026-12-07, f850b6e on `playtest-builds`, from main bff9e49; GitHub release refused in this session, as on 2026-12-05)

## M2 The Canon Case (checkpoint CP2)

- [x] M2-1 [F] Story Director v2 core: `beat_sheet.gd`, `case_generator.gd`, `case_validator.gd` with the mystery-novel rules as tests. Specs for M2-4 to M2-9. (2026-12-07, 0157a79; specs 68924de, with M2-11; also `case_data.gd`, `case_state.gd`; design in `docs/STORY.md`)
- [ ] M2-2 [F] Write the Canon Case dialogue for the core cast (all 15 beats) as `story/dialogue/<person>.json`, against the schema fixed in `docs/specs/M2-4.md` (2026-12-07); refine the schema there if the writing needs it. Every `talk:` and `interview:` clue of the Canon Case gets authored nodes; guilty and innocent variants where the bible has them.
- [ ] M2-3 [F] Freeze `story/canon_case.json` (the output of `CaseGenerator.generate` for the canon seed, loaded instead of generated, with a test that it still validates); write the Canon text files the M2 specs read: `story/text/canon_clues.json` (a title and body for each of the 38 clues), `beats.json`, `epilogues.json` (proven, unproven, wrong), `hints.json`; journal entries.
- [ ] M2-5 [O] Evidence system v2: five evidence kinds, examine view, links to facts. Builds what the rest of M2 shares: `CaseWorld`, `CaseText`, `CasePanel`, story commands in replays, the case in the save. Do first. (spec: yes)
- [ ] M2-4 [O] Dialogue runtime and UI (controller-first), conditions and effects, variant selection from facts. Needs M2-5. Template conversations carry every `talk:` clue until M2-2's files exist. (spec: yes)
- [ ] M2-7 [O] Interviews: present evidence, catch a lie, unlock the secret. Needs M2-4. (spec: yes)
- [ ] M2-6 [O] Investigation Board: place clues, draw links, theory check. Needs M2-5. (spec: yes)
- [ ] M2-8 [O] Accusation flow and consequences; beat gating of zones and quests. Needs M2-5. A new game starts gated at beat 1. (spec: yes)
- [ ] M2-11 [O] Story-mode detection hints (reads `CombatData.DIFFICULTY[id]["hints"]`): on the Investigation Board, a nudge when two placed clues can be linked and, after three failed theory checks, which link does not hold; in interviews, a mark on a line that evidence in hand contradicts. A hint only points at what the player's own evidence already supports; the director computes it from facts and no model is involved. Needs M2-6 and M2-7 and M1-13. (playtest 2026-12-04) (spec: yes)
- [ ] M2-9 [O] Bot player v2: plays dialogue, board and accusation; Canon Case end-to-end test. Needs M2-4 to M2-8. Deletes M2-5's temporary `grant` command. (spec: yes)
- [ ] M2-10 [O-free] Checkpoint CP2 build and release.

## M3 New Case, city life, the fight (checkpoint CP3)

- [ ] M3-1 [F] New Case generation for the full beat sheet: the generator, validator and tables exist since M2-1 (15 culprit and keystone combinations, 300 seeds valid); this item reads every combination as a story, fixes or widens the tables in `story/case_data.gd` (bible first), writes the text every table row promises (`story/text/clues.json` variants; guilty/innocent dialogue variants for every core character who can be the culprit) and runs a 500-seed validation.
- [ ] M3-2 [F] Side cast: dialogue trees, routines, wants, and reactions for 12+ characters. Specs for M3-4 to M3-10.
- [ ] M3-3 [F] Quest slate: 6 to 10 quests with stakes and visible outcomes, tied to beats and side characters.
- [ ] M3-4 [O] Living City v2: schedules across 4 day-parts, panic and hope effects on characters, permanent consequences.
- [ ] M3-5 [O] Quest runtime, journal and world-state changes.
- [ ] M3-6 [O] New Game flow: Canon Case or New Case, seed entry and display.
- [ ] M3-7 [O] Cyberdeck weapon (stun, damage over time, brief turning) with glitch visuals. (spec: yes)
- [ ] M3-8 [O] Level-up choice UI and Character Sheet, clamped modifiers. (spec: yes)
- [ ] M3-9 [O] Helix Sublevel Seven interior and the Aperture Warden boss (420 HP, three 70 HP pylons). Needs M1-9 and M1-8. (spec: yes)
- [ ] M3-10 [O] One venue interior and the remaining enemy roles (Hacker, Stalker) with tests. (If M3-9 is on main: loops over `CombatData.ROLES` must skip kinds `boss` and `static`.)
- [ ] M3-11 [O-free] Bot sweep: Canon Case plus 50 New Case seeds, no dead ends. Checkpoint CP3 build and release.

## M4 Polish and release (checkpoint CP4)

- [ ] M4-1 [F] Read all playtest notes and the run log; write the polish list as new items here. Onboarding and tutorial design.
- [ ] M4-2 [O] Tutorialized opening, pause and settings menus, accessibility (reduced motion, text size).
- [ ] M4-8 [O] Button remapping: every action in `InputSetup.ACTIONS` rebindable for controller and for keyboard and mouse from the settings menu (controller-first: pick an action, press the new button), conflicts shown and resolved, saved in the settings file over the code defaults, reset to defaults, HUD and menu prompts follow the bindings. Spec comes with M4-1. (Brian, 2026-12-05)
- [ ] M4-3 [O] Audio: CC0 or code-generated ambience, weapon and UI sounds.
- [ ] M4-4 [O-free] Deck preset tuning from Brian's FPS notes; save/load at every beat test.
- [ ] M4-5 [F] Writing pass over all text for voice and consistency; art pass over each zone's lighting mood.
- [ ] M4-6 [O-free] Bug sweep until the bot and tests are clean for three runs in a row.
- [ ] M4-7 [F] Release `v0.1.0`, update the project brief, turn off the scheduled tasks, tell Brian.

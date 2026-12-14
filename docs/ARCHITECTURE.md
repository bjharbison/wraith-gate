# Architecture

Two parts: what is on `main` today (slice 3D-1), then the v0.1 target that the backlog builds toward. When an item lands, move its lines from the second part to the first.

## Today (slice 3D-1)

```
engine/      main.gd + main.tscn (orchestrator, fixed tick, save/load, fixtures)
             iso.gd (tile <-> world, screen -> tile direction)
             world_grid.gd (AStarGrid2D, LOS, wall sliding)
             district_data.gd (authored Downtown layout)
             camera_rig.gd (ortho iso camera, shake, occlusion fade for Clay and, M1-12,
             for aggro or telegraphing enemies within 14 tiles: watch_targets, occluders_for)
             world_view_3d.gd (3D drawing of the simulation; --fixture=cast)
             actor_view.gd (ActorView: one drawn character; picks a clip from sim state
             and seeks it to the frame counter, M1-6)
             people_view.gd (PeopleView, M2-4: the people Clay talks to, view only, made and
             freed by distance; CasePeople rows placed by CaseWorld)
             fx/ (M1-7) fx_library.gd (FxLibrary: effects as data, emitter factory),
             fx_pool.gd (FxPool: fixed round-robin pools, 51 emitters), weather.gd (Weather:
             rain box over the view, steam at district["steam_vents"] on the slice street, makes the street wet;
             in the region each ZoneView builds its own layout steam_vents, M1-17)
             launch_args.gd (LaunchArgs: argument parsing, NEW_GAME_VERSION, which
             fixtures pin the slice street, wants_title: only a plain launch shows the title, M3-6)
             input_setup.gd, palette.gd (named colours, get_color), save_system.gd
             quality.gd (QualityPresets: Deck and PC as data, apply), settings_store.gd
             (autoload Settings, class SettingsStore: user://settings.json, not the save;
             quality, reduced motion, text size, difficulty, health steps)
assets/      asset_table.gd (role -> file; the only place with asset paths)
             materials/material_library.gd (the only place that makes materials or names a
             shader uniform; SURFACES, STYLES, set_fade / is_faded / atlas_of / tint_of)
             materials/shaders/ (M1-5: wet_street, grime, neon_sign, fog_card, light_shaft,
             backdrop, the *_fade twins and noise.gdshaderinc; design: docs/SHADERS.md)
             primitives/primitive_kit.gd (code-built stand-ins, the actor contract, shared
             overlays: ring, telegraph, health bar, key light)
             primitives/boss_kit.gd (BossKit: the Aperture Warden and its pylons, code-built,
             meeting the actor contract; M3-9)
             characters/character_kit.gd (CharacterKit: a role's KayKit body from
             AssetTable.CHARACTERS, tinted per instance, kit weapons hidden, code-built
             accessories on bones; M1-6)
             kits/<pack>/ (four KayKit CC0 packs, each with its LICENSE.txt; restyled by
             MaterialLibrary.restyle per role category; --fixture=kits:<category> shows them)
combat/      combat_data.gd (all numbers, frame data), combat_system.gd
story/       story_director.gd      (autoload Story; generation 2 on the region also holds the
             case and the progress through it, find_clue(id) is the one way a clue is found)
             new_game.gd (NewGame, M3-6: New Case seeds as three pad-set parts, EMBER-QUAY-41;
             labels; playable(seed) runs the generator once before play; pure, no RNG)
             case_data.gd (CaseData: every table a case is rolled from), beat_sheet.gd (BeatSheet:
             the 15 beats as data, open_at(beat)), case_generator.gd (CaseGenerator: seed -> truth ->
             beats and clues), case_state.gd (CaseState: beat, known facts, found clues, accusation,
             deduce), case_validator.gd (CaseValidator: the seven mystery rules, by walking
             CaseState). M2-1, design: docs/STORY.md
             dialogue.gd (Dialogue: loads and checks story/dialogue/<person>.json, judges
             conditions against the case and the state, gives(); pure, reads guilt in one place),
             dialogue/*.json (sixteen people; every talk and interview clue of the Canon Case).
             M2-2, rules: docs/STORY.md section 9
             case_world.gd (CaseWorld, M2-5: the only place a clue becomes a tile and the only
             reach rule; point(), points(), try_find(), is_calm(); reads Region and Interior
             layouts, no autoload, no node), case_text.gd (CaseText: title and body for a clue,
             canon table -> variants table -> authored fallback lines; pure)
             board_logic.gd (BoardLogic, M2-6: pages, groups by fact kind, links, the theory
             check from deduce and the clues offered; pure, never reads the truth)
             dialogue_session.gd (DialogueSession: one conversation; returns effects, never
             changes the state), dialogue_templates.gd (DialogueTemplates: the authored floor
             when a file does not give the clue), case_people.gd (CasePeople: who stands where,
             by clue; pure). Dialogue.for_person picks file or template. M2-4
simulation/  living_city.gd         (autoload City)
ai/          narrative_provider.gd  (autoload Narrative, offline templates)
ui/          hud.gd, pause_menu.gd (the pause screen, ui_* actions), settings_menu.gd (the Settings page, M4-2),
             tutorial_data.gd, tutorial.gd, tutorial_probe.gd (the lessons, M4-2)
             case_panel.gd (CasePanel, M2-5), dialogue_screen.gd (DialogueScreen, M2-4: a
             session on the panel, docked at the foot; effects go to main.story_command),
             board_screen.gd (BoardScreen, M2-6: pages, links and the theory on its own
             CasePanel; holds no rules, sends link and theory to main.story_command)
             title_screen.gd (TitleScreen, M3-6: a CasePanel over the default seed's world, held
             still; Continue, Canon Case, New Case with a pad-set seed, Quit; emits what was
             chosen; main.start_case / quit_to_title). Pause menu: "Quit to title", case line
             region.gd (Region: five zones on one 160x120 grid, gates set from the story
             beat, wanted_zones / active_zones, world_for(version)); zones/downtown_region.gd
             and zones/zone_<id>.gd (authored layout data); region_view.gd + zone_view.gd
             (the view streams zones in and out around Clay, at most 10 items or 4 ms a frame;
             RegionView.pick_shadows gives the preset's max_shadowed_lights nearest lamps a
             shadow, M1-10); building_kit.gd (one layout
             row in, one building out: kit pieces fitted to lots, or code-built for the
             tower, containers, walls and blocking props, list in CODE_KINDS); facade_kit.gd
             (FacadeKit, M1-16: facade and roof clutter as two multimeshes per building, planned
             by a pure function from per-zone recipes; design: docs/FACADES.md); zone_dressing.gd
             (seeded clutter), zones/sign_names.gd (shop and street boards). Every zone is
             dressed (M1-3, M1-4). Design: docs/REGION.md
             interior.gd (Interior: a room set on its own grid), world_spaces.gd (WorldSpaces:
             street or interior, the only door logic, called by main and the bot runner),
             interior_view.gd (InteriorView: floor, rows, ceiling lamps, north/west walls),
             zones/interior_clay_office.gd (the precinct's ground floor), zones/interior_
             sublevel_seven.gd (the antechamber, the lock and the Warden's arena; M3-9),
             zones/interior_paper_lantern.gd (bar, stage, four booths; M3-10).
             M1-9, REGION.md s.8
tests/       validate_project.py (static), headless_tests.gd (behavioural)
tools/       run_tests.sh, demo_pilot.gd (README capture)
             bot_player.gd (goal planner: survive/fight/collect/clear; M2-9 on generation 2: the
             case, through doors, one story command at a time), bot_runner.gd (ticks a world,
             death retry through to_save/apply_save, stall/blocked/dead_end detection, story
             commands with a cooldown, reload at every beat, recording, the BOT line and exit
             codes), replay_codec.gd (quantized inputs, run-length JSON replays); main: --bot,
             --bot-case, --bot-quests, --bot-sweep=N, --replay
             perf_probe.gd (PerfProbe, M1-10: count() and zone_report() per zone, held to
             ZONE_BUDGET by a test; main --perf=PATH reads the renderer's draw counts at one
             landmark per zone; numbers in docs/PERF.md)
```

## Layers

1. **Simulation** (tile space, deterministic): `WorldGrid`, `CombatSystem`, `StoryDirector`, `LivingCity`. Positions are `Vector2` in tile units. Advanced only from `main._physics_process` at 60 Hz. No node, renderer or physics-engine dependencies, so it all runs in headless tests.
2. **View** (3D, read-only): `WorldView3D` and `CameraRig` read simulation state in `_process`. They never write it. Building colliders exist only for the camera occlusion ray (layer 2).
3. **HUD** (read-only): `Hud` reads the orchestrator's state.

Signals flow one way, simulation to presentation: `impact`, `player_hurt`, `player_died`, `enemy_defeated`, `shot_fired`, `hit_landed(pos, dir, kind, lethal)`, `projectile_ended(pos, dir, reason)`, `pickup_dropped(id, kind, pos)`, `pickup_collected(id, kind, pos, healed)` (combat); `evidence_collected`, `case_file_complete` (Story); `city_event` (City).

**Effects (M1-7).** `WorldView3D` owns an `FxPool` and a `Weather` and listens to `hit_landed`, `projectile_ended`, `shot_fired` and `enemy_defeated`; handlers only call `fx.play` and set view fields (a knockback lean, the katana trail's linger). Sparks, muzzle flashes, hurt and defeat bursts, a dash trail, the katana trail fan, a scale punch on a fresh hit and a lean away from a katana hit are all view state; reduced motion drops the punch, the lean and the flash lights and halves the rain. Particle spread is `CPUParticles3D`'s own randomness and never touches a simulation stream; no script in `engine/fx/` calls an RNG. `--fixture=fx` freezes a katana hit mid-swing. Numbers in `docs/PERF.md`.

## The region (generation 2)

Downtown is what a new game plays since M1-8 (`LaunchArgs.NEW_GAME_VERSION`; `--gen=1` or a slice fixture plays the slice street). Full design in `docs/REGION.md`. The short version:

- **The generation version picks the map.** `Region.world_for(version)` is the one place a world is built (1 = slice street, 2 = Downtown); `main.gd` and `BotRunner` both use it, and the version already travels in saves and replays.
- **The simulation never streams.** One `WorldGrid` holds the whole region, so `find_path` works across zones. `WorldGrid` knows water (stops feet, not sight or shots) and gates (`set_rect_blocked`).
- **Gates are a pure function of the story beat** (`Region.apply_beat`), so a save needs only the beat number. Since M2-8 `BeatGate` (`engine/beat_gate.gd`) decides which beat that is: the case's in plain play, `Region.OPEN_ALL` under `--beat`, fixtures, `--perf`, ungated replays and `--bot`, and for a save from before M2-8 (`docs/REGION.md` section 4).
- **The view streams.** `RegionView` keeps a `ZoneView` for every zone within `LOAD_MARGIN` of Clay (kept until `UNLOAD_MARGIN`), built a few items per frame, each with its own light budget. The simulation never asks what is loaded.
- **Far zones are simulated less, by a rule from simulation state only** (`Region.active_zones`): an idle, calm enemy whose home zone is not active is not stepped (`CombatSystem.is_dormant`, M1-8); a replay test proves it changes nothing.
- **Encounters (M1-8).** 56 enemies on fixed per-zone rosters (`CombatData.ZONE_ROSTERS`), placed on each zone's encounter sites from the seed by `Region.spawn_world`; ids `<zone>/eNN_<role>`; one ledger per zone in the save; enemy rigs are made and freed by distance to Clay.

## The case (M2-1)

Full design in `docs/STORY.md`. A case is a plain, JSON-safe dictionary: the truth, the 15 beats with their unlock facts, about 38 clues (each with a beat, a zone, a source and the facts it reveals) and what the accusation needs. `CaseGenerator` rolls it from `hash("<seed>::case::v2::<attempt>")`, a stream of its own, so it never moves a spawn. `CaseValidator` then proves it by walking `CaseState`, the same progress rules the game runs: once finding everything, once doing the least each beat allows and coming back after the Plaza has closed. A refused case is rolled again on the next attempt. The Canon Case's truth comes from the `canon` block of `story/data/cast.json`. Beats advance only inside `StoryDirector.find_clue`.

**Marks, and the side cast's trees (M3-2).** `StoryDirector.marks` is an append-only list of things said once (`met_<id>`, `want_<id>`), set by the story command `mark` (the same door as `trust` and `quest`; `main.story_command` and `BotRunner.story_command` both route it, so a replay records it) and saved in `flags["marks"]` once there is one. `Dialogue.context(case, state, person, trust, more)` takes `more["marks"]`, `more["at"]` (the routine slot the person is met in) and `more["mood"]` (their zone's mood); `DialogueScreen._more()` passes the director's own marks list and asks its game for `person_slot` / `person_mood` when the game has them (M3-4 adds both to main). Every side character's file ends in an entry with no condition, so a person with no clue to give has a conversation and not an idle line. Shape and rules: `docs/STORY.md` section 11; routines as data: `routine` and `home_at` in `story/data/cast.json`.

**Clues in the world (M2-5).** Main and `BotRunner.run_headless` build a `CaseWorld` (region and interiors) and `Story.bind_world` it before `generate`. On generation 2 the version 1 roll still draws on the story stream (so spawns do not move) and its three pickups are thrown away; `Story.evidence` lists every placeable clue `{id, kind, cell, space, source, person, available, collected}`. Clay finds one by pressing Interact in reach (1.6 tiles) while calm (up, no action, not dashing, no aggro enemy); a clue point beats a door on the same press. **People and dialogue (M2-4).** Interact asks, in order: an examine point (every source but `talk`), a person in reach (`CaseWorld.talk_row`), a door. A conversation is `Dialogue.for_person` -> `DialogueSession` -> `DialogueScreen`; effects (`find`, `trust`, `quest`) go through `main.story_command`. `PeopleView` (owned by `WorldView3D`) draws `CasePeople.where` rows. Trust and started quests are on the director and in the save, written only once used so older state hashes stand. Everything that changes Story's saved state from the UI goes through `main.story_command(command, arg)`; the bot and replays apply the same commands through `BotRunner.story_command`, recorded in the replay's `story` list (replay version 3). Since M2-9 the bot walks, takes doors, talks, presents and accuses like a player (no `grant` any more; a replay that carries one is refused). The examine view is a `CasePanel` (`ui/case_panel.gd`), the one framed panel every story screen uses; `main.story_screen` is non-empty while one is open, and the world, playtime and the city hold still. **The Investigation Board (M2-6).** Tab / R3 (or the pause menu row, or Interact at Clay's desk) opens `BoardScreen` on its own `CasePanel` while calm. `BoardLogic` decides what each page holds and whether a theory holds; `Story.board_command` (`link`, `theory`) is the one writer of `Story.board` (`links`, `theory`, `failed`), and both are story commands. A `theory` command goes through `CaseWorld.run_theory`, which after a check asks `find` for the board clue: at beat 12 at the desk that is `c_does_not_fit`. **Story-mode hints (M2-11).** `CaseHints` (`story/case_hints.gd`, pure, never the truth) computes the board's link nudge and weak pillar and the interview mark from what the player holds; main passes `hints_on()` (the difficulty's `hints` flag) to `BoardScreen.set_hints` and `DialogueScreen.set_hints` on open and on a difficulty change, and `CasePanel` draws the ring (`Palette.HINT`) and the hint line. Nothing in the world view.

## Shaders (M1-5)

Full reference in `docs/SHADERS.md`. Ground and water are one shader (`wet_street`) with per-zone data; outdoor kit pieces and containers get triplanar dirt (`grime`); sign boards hum and stutter (`neon_sign`); mist sheets, lamp shafts and the city-depth backdrop are flat meshes on their own shaders. No textures and no screen-space reads, so the Deck preset and the cloud's Compatibility fallback draw the same thing. Reduced motion is one shader global (`wg_motion`). The rest of the game treats a material as opaque and asks `MaterialLibrary` to fade it.

## Building looks (M1-16)

Full reference in `docs/FACADES.md`. A kit building gets a wall look (a tint and a procedural pattern, `MaterialLibrary.STYLES[style]["variants"]`, chosen per zone by a hash of where it stands), lit windows and roof gravel from the `grime` shader, and code-built clutter from `FacadeKit` (two draw calls a building, never blocking, fading with the building). `BuildingKit.kit_shape(role)` measures where a kit model's walls and roof really are. Looks never depend on the game seed or an RNG.

## Determinism

- `Story.generate(seed)` seeds `Story.rng` from `seed::story::v<GENERATION_VERSION>`, rolls the truth, then `CombatSystem.spawn_roster(Story.rng, ...)` consumes the same stream in fixed order. Same seed, same world.
- `City` has its own stream (`seed::city`). The case has its own (`seed::case::v2::<attempt>`, M2-1).
- Presentation uses no RNG: window lights and narrative template choice come from `hash()`, and shake is sin/cos. Shader noise is a hash of world position and `TIME`, inside the GPU; nothing reads it back.
- Enemy repath times are staggered by spawn index, not by RNG.

## Combat model

- Player verbs (Pulse Gun, Plasma Katana) and enemy archetypes are frame data in `CombatData`: startup / active / recovery, cooldowns, costs, ranges.
- Enemy state machine: `idle -> pursue -> windup -> attack -> recover`, plus `stagger`, `return` (leash) and, for the Stalker, `vanish` (M3-10). Aggro needs radius AND line of sight; the passive Drifter only reacts once struck.
- Enemy kinds (`ROLES[role]["kind"]`): `melee` (Bruiser, Swarm, Drifter, Stalker), `ranged` (Sniper), `support` (Hacker, M3-10), `boss` and `static` (the Warden and its pylons, M3-9).
- At most `attack_tokens()` enemies commit to an attack at once: 1 / 2 / 3 on Story / Normal / Hard (`ATTACK_TOKENS` 2 is the Normal default).
- **Difficulty and Clay's health (M1-13)** are data in `CombatData.DIFFICULTY` and `HEALTH_STEP` / `HEALTH_STEPS_MAX`: damage taken 0.6 / 1.0 / 1.4, attack tokens, telegraph length x1.25 / 1.0 / 0.85 (floor 12 frames), max HP 100 to 300 in +50% steps. They enter the simulation only through `CombatSystem.set_tuning` (main.gd on start, on change, never the autoload), survive `setup()`, take effect on the next tick (a running windup keeps its frames, a held token is kept), keep Clay's HP fraction, and never touch enemy HP, enemy damage, rewards, rosters or positions. They live in the settings file and replay headers, never the save (the save carries `hp_frac`).
- Each katana swing hits each target once (per-action hit list). Hit-stop is capped at 6 frames.
- Dash grants i-frames; enemy shots pass through a dashing Clay.
- **Sprint (M1-14)**: a held `sprint` input (LT past half travel, Ctrl) moves Clay at `CombatData.sprint_speed()` (x1.6, clamped to [1.0, 1.6]) while he moves and no action plays, draining the one stamina pool dash and katana share (20/s, clamped to [8, 40]); it needs 15 to start, locks when the bar runs dry until the button is released, holds regen for 30 frames after, is replay bit 64, and its three fields are never saved; the HUD bar turns yellow while sprinting and dim while locked.
- **Pickups (M1-15)**: a defeated enemy may leave a health cell where it fell. Whether, and which, is `CombatData.drop_for(drop_salt, id, role)`: a `hash()` roll against the role's chance (Bruiser 50% large, Sniper 35% small, Swarm 15% small, Drifter never; capped at 75%), where `drop_salt` is the last draw of the spawn from the seeded story stream, so kill order, difficulty and deaths never change who drops. A cell's id is its enemy's id. `CombatSystem.step` collects any cell within 0.8 tiles while Clay is hurt (20% or 40% of max HP, clamped); at full HP it stays. Cells never expire; the view polls `combat.pickups` and the bot detours for one below 60% HP when not fighting.
- `damage_taken_mult` times the difficulty's multiplier is clamped to [0.25, 2.0] once, in `_hurt_player`.
- **The Hack (M3-7)**: Clay's third verb, `VERBS["cyberdeck"]`, on its own button (LB, K, right mouse; replay bit 128) with either weapon out. A 12-frame cast at `CombatSystem.hack_target()` (the nearest windup in range and sight, else the nearest; turned enemies never), an instant hit with line of sight, 15 stamina, a 5 s cooldown (saved as `hack_cd`); no target, no cost. The bot and the HUD ask the same `hack_target()`.
- **Statuses (M3-7)**, numbers in `CombatData.STATUS`, countdowns on the enemy (`stun`, `burn_ticks`, `burn_wait`, `turned`) saved only when non-zero and clamped on load: a Hack stuns (75 frames, half on a boss), sets a 6-tick burn (4 every 30 frames; a second Hack resets it, never adds) and turns an enemy at or below half health or a Swarm (never a passive role or a boss) for 300 frames instead of stunning it. Durations refresh, never add; a shorter stagger never cuts a longer one. A turned enemy attacks the nearest other enemy, holds no attack token, never hurts Clay, and its kills reward Clay once through `_defeat`.
- **Levels and perks (M3-8)**: `player.level_choices` (an ordered list of perk ids) is the only stored state. `CombatData.player_stats(level_choices, health_steps)` derives every stat Clay has (max HP, damage taken, stamina regen, dash cooldown, pulse and katana damage, speed, credits found) and clamps each to `STAT_CLAMPS` last; `CombatSystem.stats` holds the result and `_recompute_stats()` (also called by `set_tuning`) keeps HP's fraction. `grant_xp` is the one place XP and level change; `pending_choices()` and `current_offer()` are derived (an open offer survives a save), and the offer is `CombatData.perk_offer(seed, level, picks)`, a `hash()` sort that consumes no RNG. The pick is an input (`"pick"`: 0, or slot 1 to 3; replay bits 16 and 32, replay version 4), handled first in `step()`. `main.gd` holds the world while a choice is pending and shows `LevelUpMenu`; the bot picks by `BotPlayer.PERK_PRIORITY` and never pauses. `CharacterSheet` (pause menu, "Character sheet") is read-only. `level_choices` is written only once there is a pick, so a run with none keeps its bytes.
- **The Hacker and the Stalker (M3-10)**, numbers in `CombatData.SUPPORT` and `STALK`. The Hacker (kind `support`) keeps its distance like a Sniper; once its cast cooldown (240 frames) is up it shields the nearest aggro ally in 8 tiles and sight (`shield_target`; never a support, the boss or a pylon, never one already shielded, none while turned) with no attack token, or, with nobody to shield, takes a token and fires a jamming bolt. A shield is `support_shield` (30, set never added, drops after 360 frames; not the boss room's `shield` charges) and soaks damage before hp in `_damage_enemy`, which returns true when it took the whole hit so the katana neither staggers nor pushes; `signal shield_changed(id, on)`. A jam (`player.jam_until`, never saved) stops stamina refilling and sprint for 180 frames; a second bolt refreshes, never extends; a dash's i-frames beat it (`is_jammed`). The Stalker (`stalks`) circles Clay toward his back from 4 tiles while it sees him (`_flank_dir`; it closes at once when the point behind him is a wall, and gives the flank up after 150 frames), and after each recover fades (`vanish`, 90 frames, backing away; once per attack) and cannot attack out of it; the Pulse Gun's aim skips it; a hit staggers it out. Four roster slots changed role in place (count and positions unchanged); a save naming a slot by its old role resolves to the enemy there now (`resolve_id`, `slot_of`), so cleared stays cleared. The view draws a cyan ring and bubble on a shielded enemy, a line from the nearest Hacker, a pulsing line during the cast, the jam's aim line in `CYAN_DIM` and a Stalker faded to 0.15 with no ring or bar; the HUD shows `JAMMED`. The bot targets a Hacker in sight first and a shielded enemy last, never a faded Stalker, and waiting on one is not a stall. `--fixture=roles2 --fixture-step=shield|jam|vanish`.
- **The boss (M3-9)**: the Aperture Warden (`ROLES["warden"]`, kind `boss`, 420 HP) and three pylons (kind `static`, 70 HP) live in Sublevel Seven with four authored adds; the fight is `CombatData.BOSS` and draws no RNG. `CombatSystem.spawn_boss_room()` appends the room's eight enemies after `spawn_region` (`Region.spawn_world`); their zone and space are the interior's id, so the street never steps or saves them. **Start**: Clay north of `trigger_y` in the room shuts the lock (`WorldGrid.set_rect_blocked`), gives each pylon `boss_shields` charges (an input, set from the story's wrong accusation; never saved) and wakes the Warden after a 90-frame grace. **Guard**: the Warden takes 0 / 35 / 70 / 100% with 3 / 2 / 1 / 0 pylons standing (`guard_mult`); auto-aim prefers anything that can be hurt. **Phases** = pylons destroyed: each adds to a fixed attack cycle (`BOSS.patterns`: bolt, nova, fan) and shortens the gap; a pylon break unseals its adds (3 Swarm, then a Bruiser), which take attack tokens like any enemy; the Warden never does. Difficulty reaches the fight only through `boss_windup` and `_hurt_player`. The Warden and the pylons are `immovable` (no knockback or katana stagger) and the Warden's `radius` (1.2) widens hit tests (`radius_of`). **Pays once**: nothing in the room is rewarded or enters the ledger until the Warden falls; then 300 XP and 150 credits through `_defeat`, all eight ids at once, the lock opens. **Resets**: death, load or a space change (`enter_space` in or out of the room) returns every room enemy to its spawn state (`reset_boss`); room enemies are never snapshotted, the room's ledger entry is written only once the Warden is down, and a load that would put Clay in the arena puts him at the room's spawn (`WorldSpaces.keep_out_of_arena`). Sealed adds and the room outside a running fight cannot be hit or targeted (`_hittable`). The bot fights it in `until_boss` runs (`BotPlayer._boss_input`).

## Saves

`user://wraith_gate_save.json`, `save_version` 2 (M0-6). Written to a `.tmp` file, then renamed into place. Migrations chain one step at a time in `SaveStore.migrate()`; v1 (the slice) becomes v2 through `_migrate_1_to_2`.

v2 shape: `seed`, `generation_version`, `mode` (`canon` or `new`), `playtime_ticks`, `player` (with `zone` and `level_choices`), `zones.<id>` (`visited`, its own `defeated` ledger, live `enemies` snapshot and `pickups` still on the ground, each `{id, kind, pos}` under its enemy's zone; enemy ids are unique per zone), `story` (`collected`, `beat`, `facts`, `flags`, `board`, `interviews`, `accused`; generation 2 writes `collected` as found clue ids plus `beat`, `facts`, `accused`, `board` since M2-5, and an older region save loads at beat 1), `quests`, `city` (`turn`, `accum`, `districts`, `characters`). Later items add keys with safe defaults instead of bumping the version. `SaveStore.pack()` and `pack_region()` start from the previously loaded payload, so other zones, quests and keys this build does not know survive a save. Generation 1 (the slice) saves one zone through `pack()` and loads through `combat_view()`. Generation 2 (the region, M1-8) writes every zone through `pack_region()` and loads through `region_zones()` and `BotRunner.apply_checkpoint()` (player through `apply_save`, enemies through `CombatSystem.apply_zones`), the same helper the bot's death retry uses.

- Reading an older file copies it once to `wraith_gate_save.v<old>.bak.json`; the migrated data reaches disk with the next normal save.
- A save from a newer build (`save_version` above this build's, or a generation version it does not know) is refused with a toast and the file is never touched.
- The generation version travels with the save: `--gen=2` starts a new game on generator 2 (same roll on its own stream until M2-1), and a v1 save always regenerates with generator 1.

Load order: regenerate the seeded world, then overlay the save. The defeated ledger marks enemies dead with `rewarded = true` (no posthumous XP), the live snapshot restores HP, position and aggro, and positions inside walls fall back to spawn.

## v0.1 target (design: `docs/superpowers/specs/2026-12-02-v0.1-full-build-design.md`)

Per-item detail is in `docs/specs/<item-id>.md`. Story content and the fact vocabulary are in `docs/story/BIBLE.md`; the cast roster as data is `story/data/cast.json`.

```
story/       canon_case.json           the Canon Case, frozen (CaseGenerator.frozen; done)     M2-3
             text/*.json               clue text, beat cards, epilogues, hints, journal (done) M2-3
             data/cast.json            core and side cast roster                               M0-2
ui/          board_screen.gd (done, M2-6); journal, accusation screens (on CasePanel)          M2
```

### Rules that hold across all of it

1. **Assets by role.** Scripts ask `AssetTable` for a role (`"char.clay"`, `"building.block_a"`). Only `assets/asset_table.gd` contains asset file paths; only `assets/materials/` constructs materials or loads shaders. A static test enforces both. A role with no model falls back to a `PrimitiveKit` stand-in, so a missing file never crashes the game.
2. **The simulation is the clock for animation.** Anything with frame data in `CombatData` is posed by seeking the clip to the action's frame counter. Looping movement clips are the only ones that advance on their own.
3. **Effects are fed by signals.** `CombatSystem` emits positional events (`hit_landed`, `projectile_ended`); the view and, later, audio subscribe. Handlers only start effects and set view fields. Particle randomness is renderer-internal and never touches a simulation stream.
4. **Quality is data.** `QualityPresets.PRESETS` is the only place that knows what Deck and PC mean. Systems read keys from the active preset; a new preset is a new dictionary.
5. **Settings are not saves.** `user://settings.json` belongs to the machine; `user://wraith_gate_save.json` belongs to the case.
6. **Save v2** (M0-6) is a frame for everything that follows: `player`, `zones.<id>` (each with its own defeated ledger and live snapshot), `story` (collected, beat, facts, flags, board, interviews, accused), `quests`, `city`. Later items add keys with safe defaults instead of bumping the version. A save from a newer build is refused and left untouched. The generation version travels with the save, so an old save always regenerates the world it was made in.
7. **The bot is a library.** `BotRunner.run_headless(seed)` builds a private world with no autoloads, plays it, and returns a result; tests and the seed sweep call it directly. It restores from an in-memory checkpoint through the real save path when Clay dies, so every bot death also checks that cleared stays cleared. Inputs are quantized before they reach the simulation, in recording and in playback, which is what makes a replay exact. **Bot v2 (M2-9).** On generation 2 the runner binds the world's spaces and `CaseWorld` to the bot (`BotPlayer.bind_case`), and the bot plays the case as a player must: it routes to the nearest available required clue (optional ones only when nothing required is open), across spaces through doors (an Interact press, recorded like any input), and when calm and in reach asks for one story command (`find`, `present`, `theory` through `CaseWorld.run_theory`, `accuse` with `CaseFlow.best_links` once `CaseState.viable` names one person), 30 ticks apart. It never reads the truth (static check). `opts["case"]` (`--bot --bot-case`) makes it gated, lets it accuse and ends it at "case closed"; without it a generation-2 run stops when the accusation is ready and nothing is left to find. A case that offers nothing for 120 ticks ends `dead_end` (exit code 6). `reload_each_beat` sends the checkpoint through JSON text and back at every beat; the Canon run ends in the same state with or without it. `--bot-sweep=N` runs the canon seed and N New Case seeds. **The keeper (M3-13).** `opts["quests"]` (`--bot-quests`, only with `--bot-case` or `--bot-sweep`) makes the bot keep every promise: `BotPlayer.quest_goals()` gives one goal per quest (hear, promise, talk, fetch, clear) at the row of the person, the fetch point or a living clear target, from the runner's own people rows (`BotRunner.people_rows_now`, the run's city, never `CaseWorld.rows_source`); an urgent one (deadline two beats away or nearer) comes before every clue, a ready accusation waits for every quest goal with a route, otherwise quest goals and required clues compete on route cost. A quest never blocks or dead-ends a run. `BotRunner.quest_reach_ok` audits every bot quest command (`quest_unreached` must stay 0), a promise made is checkpointed, and `result()` carries `quests` (kept, broken, open), `quest_breaks` and `bot_quests`; the BOT line gains `kept= broken=`, the SWEEP line `kept_all=`, and a replay header `"quests": true`, all only with quests on, so the default bot is unchanged byte for byte.
8. **Truth before text.** The Story Director rolls the case (culprit, motive, method, timeline, each suspect's secret and lie) from the seed, casts facts into the 15 beats, and a validator proves the case solvable before the player sees it. Dialogue files hold authored lines tagged by variant; the director selects a variant from facts. A model may rephrase a selected line and may never select one.

### Planned signals (simulation to presentation)

`CombatSystem.boss_started(enemy_id)`, `boss_phase_changed(phase, pylons_standing)` and `boss_ended(enemy_id, won)` since M3-9 (the view plays `pylon_break` and the defeat bursts, main raises the two toasts; `won = false` when a fight was reset). `CombatSystem.level_up_ready(level, offer)` since M3-8 (main opens the offer from `pending_choices()`, so a load with a choice pending shows it too). `clue_found`, `fact_revealed` and `beat_changed` exist on `Story` since M2-1 (nothing listens yet); `lie_caught(person, clue_id)` since M2-7, emitted only by `find_clue`. Still to come: `quest_changed`, `character_changed` (M3).

**Quests and the Notebook (M3-5).** `Quests` (`story/quests.gd`, pure) judges the slate (`story/text/quests.json` through `CaseText.quests`; `--quests=PATH` for one run): schema check, what is on offer, when a clear or fact step is met, clear targets, deadlines, outcome effects. `StoryDirector` owns `quests` and `fates` (saved in `flags` only once non-empty), the commands `quest <id>`, `quest <id>:<step>` and `quest_take <id>` (recorded like every story command) and `quests_tick(world)`, which main and `BotRunner` call once a tick (`BotRunner.quest_world` builds its input, `BotRunner.apply_quest_effects` applies the city (`LivingCity.nudge`) and reward effects). The `quest:` dialogue condition reads `more["quests"]` / `more["offered"]` (`DialogueScreen._more`). `CaseWorld.quest_points` / `quest_point_in_reach` place fetch points (Interact order: examine points, fetch points, people, doors; prompt "pick up"; marker: the evidence marker in `Palette.QUEST`). A gone fate is one more `is_gone` reason. `NotebookScreen` (`ui/notebook_screen.gd`, a `CasePanel`, opened from the pause menu's Notebook row after the board) shows the case pages (`CaseText.journal`) and the promises. Rules: `docs/STORY.md` section 12. **The slate (M3-3)** is nine quests; `CaseWorld.absent_source` (`StoryDirector.fated`, set in `bind_world`) turns a talk clue whose holder a broken promise took away into a `record` point at its `fallback` landmark, so `point()` stays the one place that knows where a clue is. **Promises on screen (M3-14)**: `Quests.urgency`, `people_wanted`, `most_urgent`, `seen_now`, `notices` and `notice_text` (pure) decide what the player is told; main (`_promises_tick` at the end of `_quests_tick`, `_promises_seed` after a new game or load) queues the offer and warning toasts, hands the marks to `WorldView3D.set_people_wanted` (drawn by `PeopleView`) and tags the prompt; `Hud` draws the promise line; `BotRunner` keeps the same notices in `promise_notices` for tests only. None of it is saved, recorded or hashed.

**Living City v2 (M3-4).** The city's clock is the beat: `BeatSheet.part_at(n)` gives each beat a day-part (`PARTS` = `cast.json` `day_parts`; cases carry no part, so they stay byte-identical) and `closed_at(n)` the zones shut by the story. `CasePeople.where(case, state, side, more)` places the core six as before and each side character by the routine of the day-part: a clue holder stands at the clue whatever the city says; a shut zone sends people home; an `afraid` zone empties haunts (not workplaces); a fallen zone (`more.failed`) or an unopened one hides them for good; `inside` rows stand in a room once it has a layout (`more.rooms`). `CaseWorld.people_rows(case, state, side, more)` then gives everyone after the first on one cell their own `stand_cells` tile (`"stand": true`); two clue holders on one place still share it (the view offsets them). main hands its per-frame rows to `CaseWorld.rows_source`, which `person_in_reach` (Interact, the prompt) and `PeopleView` read; `main.person_slot` / `person_mood` answer `DialogueScreen` for the `at:` and `mood:` lines. `LivingCity` runs model 2 in the region (`setup(..., 2)`; numbers in `simulation/city_data.gd`): threat follows the share of a zone's echoes standing (fed by `CityData.feed` after a new game, a load and each defeat; never read by the city) and an open Gate (`set_gate`, from beat effects; the Warden's fall seals the Plaza); panic and hope follow threat; stability falls only while panic is high; `mood_of` gives `afraid`, `hopeful` or `""`. Model 1 (the slice street) is unchanged byte for byte. Gated `BotRunner` runs own a model 2 city fed the same way (`result()["city"]`); it is not in the state hash. `Story.gone_people()` lists everyone `is_gone`. **The city shows its mood (M3-15).** `CityData.LOOKS` (data, no colours: the tint is a `Palette` name) says how a steady, afraid, hopeful or fallen zone looks; `CityData.look_id(mood, failed)` / `look_of` are the one question the view asks. main hands the view the `moods` and `failed` that `people_more()` already computed for the frame's rows (`_push_city_look`, before `view.sync`; `WorldView3D.set_city`): the view never reads `City`. `RegionView.sync_looks` gives each `ZoneView` its look id; `ZoneView.sync_look` eases over 2 s (snaps on arrival, fixtures and reduced motion) and moves only its own materials through `MaterialLibrary.set_look` (look groups: `docs/SHADERS.md`) plus its sign lights, lamp colours and sign letters; `InteriorView.sync_look` dims a room's signs with its street zone; `WorldView3D._drift_mood` tints the air and scales the fog of Clay's zone. No node, light or draw item is added; nothing is saved, recorded or hashed. Walking into a zone shows `Hud.banner(name, CaseText.city_line(zone, look))` (a room: its name alone) instead of the old place-name toast. **The accusation and the beats (M2-8).** `CaseFlow` (`story/case_flow.gd`, pure, in `CASE_FILES`) says what a beat does and what an accusation costs: `offerable` (every found clue of a pillar's fact kind, about anyone), `link_holds` and `best_links` (known facts only), `outcome` (the one function that reads the truth: proven, unproven, wrong), `pending_beats`, `pack_accusation`. `Story.accuse` judges, makes it permanent (`CaseState.accuse`), stores `flags.accusation` and moves to beat 15; `Story.flags` (saved as `story.flags`, written only once something is in it) also holds `beats_applied`, `gates`, `varga_out`, `ungated`, `epilogue_seen`. `BeatGate.run_pending(story, city)` runs each beat's city effect once (`LivingCity.apply_beat_effect`); main calls it on `beat_changed` and shows the `BeatCard` (`ui/beat_card.gd`: the beat's title and line, top of the screen, the game keeps running). At the decisive trace's point (`CaseWorld.accusation_point`: the override console in Sublevel Seven since M3-9, through the room's `clue_place`) Interact opens `AccusationScreen` (`ui/accusation_screen.gd`, `story_screen = "accuse"`); its confirm becomes the `accuse` story command (recorded like the others), the named suspect answers from their `named` node (`DialogueScreen.open_node`), then the epilogue panel (`CaseText.epilogue`). A wrong name raises `City.panic_floor` by 15 once (`Story.accusation_made`) and, from M3-9, shields the Warden's pylons. The HUD's case line is the beat's objective (`Hud.objective_text`), "Case closed." at the end.

**Tutorial and settings (M4-2).** A lesson is a row in `TutorialData.LESSONS` (one line, a `when` over a snapshot, `after`, the `done` event, a `timeout`). `TutorialProbe.snapshot` reads the world (static, read-only) and main adds `screen` (`_ui_screen()`) and `card`; `Tutorial.tick` decides the one line shown, once a rendered frame, and `Hud.set_lesson` draws it in its own strip over the prompt. A lesson never shows over a panel or the beat card, and a player who already did the thing in its moment never sees it. What was taught is the setting `tutorial_seen`, never save or replay data; a bot, replay, screenshot, capture, perf or fixture run never ticks it (`main._tutorial_on`), and `BotRunner` does not know it exists. The pause menu is nine rows; `SettingsMenu` (a `CasePanel`, opened from Pause and from the title) holds difficulty, health, quality, text size, reduced motion, tutorial hints (On, Off, Show again), sprint mode, a read-only Controls list and Back, and stores nothing (main stores through `_on_setting_changed`). `Hud.layout(s)` places every HUD element at text scale `s` (scale 1 is the pre-M4-2 HUD to the pixel) and `Hud.action_label` is the one place a button is named; the bottom hint line names at most three controls for the context (explore, fight, none). Sprint Hold or Toggle is resolved on main's input line by `SprintToggle`, so the simulation still gets one bool. `SettingsStore` keeps keys it does not know (`_extra`).

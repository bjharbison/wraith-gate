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

## Dependency order inside M2

Everything in M2 stands on `docs/STORY.md` (M2-1: the case dictionary, `CaseState`, `Story.find_clue`). Land in this order; each spec says what to do when an earlier piece is shaped differently from what it expected.

```
M2-5 evidence v2 ──┬─> M2-4 dialogue ──> M2-7 interviews ──┐
(CaseWorld, CaseText, CasePanel,                           ├──> M2-11 hints
 story_command, replay v3, save)                           │
                   ├─> M2-6 board ─────────────────────────┤
                   └─> M2-8 accusation and beat gating ────┴──> M2-9 bot v2 (needs all of them)
```

- **M2-5 is on main (2026-12-08, Build A).** What it actually built, where it differs from its spec, is in the "As built" section at the end of `docs/specs/M2-5.md`.
- **M2-5 builds what the others share**: `story/case_world.gd` (where a clue is and whether Clay can reach it), `story/case_text.gd` (a title and body for any clue, authored fallbacks), `ui/case_panel.gd` (the one framed panel), `main.story_screen`, `main.story_command(command, arg)` and the replay's `story` list (replay version 3). After M2-5 alone the Canon Case can be walked to the open accusation with placeholder text: every clue is an examine point until the item that owns its source lands.
- **Story commands** are the only thing a replay or the bot knows about story screens: `find` (M2-5), `trust` and `quest` (M2-4), `present` (M2-7), `link` and `theory` (M2-6), `accuse` (M2-8). `grant` is M2-5's bot-only stand-in and M2-9 deletes it.
- **Save keys** under `story`: `beat`, `facts`, `collected`, `accused` (M2-5), `interviews` and `flags.quests_started` (M2-4, M2-7), `board` = `{links, theory, failed}` (M2-6; M2-11 adds the resets of `failed`), the rest of `flags` (M2-8).
- **Hashes.** M2-5 changes what `Story.to_save()` returns on generation 2, so the recorded region hashes in the tests are re-recorded there, once; the slice (generation 1) numbers must not move in any M2 item.
- The dialogue file schema is fixed by M2-4's spec. M2-2 (Design, 2026-12-08) put `story/dialogue.gd` (`Dialogue`: load, check, conditions, `gives`) and sixteen dialogue files on main, covering every `talk:` and `interview:` clue of the Canon Case; M2-4 adds the session, templates, `for_person`, people and the screen, and its template conversations carry whatever an authored file does not give (New Case castings of a clue). Authoring rules: `docs/STORY.md` section 9. M2-8 plays each suspect's `named` node after the accusation.
- **M2-3 is on main (Design, 2026-12-09).** The Canon Case is read from `story/canon_case.json`; the text tables in `story/text/` (`canon_clues.json`, `beats.json`, `epilogues.json`, `hints.json`, `journal.json`) and their `CaseText` readers (`beat`, `epilogue`, `hint`, `journal`) exist, with their tests. M2-8 and M2-11 each start with a section 0 saying what they no longer create. Rules for that text: `docs/STORY.md` section 10.
- M2-8 makes a new generation 2 game start gated at beat 1. Fixtures, `--beat=`, old saves (`story.beat` 0 means "before gating": every gate open) and the M1 tests that expect the whole map are listed in its spec.

## Specced ahead (later milestones)

**2026-12-25:** no new Build spec: the backlog holds three open `[O]` items (M4-21, M4-13, M4-9) and all three have specs, so the buffer of six cannot be filled and is not short. `M4-7.md` is new and is not a Build spec: it is the release runbook for the Design run that finds everything else done (the evidence for each design goal, the one commit, the builds, tag then release then the `playtest-builds` fallback, turning the schedule off).

**2026-12-23:** four more specs, so six are ready: M4-23 (side-cast lines that are stale or out of place; data in `story/dialogue/`, one condition form in `Dialogue.holds`, one fixture step in `main.gd`), M4-21 (an old save rebuilds its accusation; `story_director.gd` and `beat_gate.gd`), M4-13 (the Warden's room pays once: tests, and a stray file deleted; no game code expected to change), M4-9 (screenshot and tree size checks; `tests/validate_project.py` and `docs/RUN_RULES.md` only). Each was drafted by a helper from a brief with the decisions in it and ends with what its writer could not check. Order: M4-18, M4-20, M4-23, M4-21, M4-13, M4-9. M4-23 and M4-21 share no file; M4-18 and M4-23 both touch `engine/main.gd` (fixtures only), whoever lands second rebases.

**2026-12-21:** five M4 items that were `[O-free]` now have specs, so six are ready (with M4-16). Each was drafted by a helper from a brief with the decisions in it and ends with what its writer could not check; none was run against a build. Order: M4-4 (save and load at every beat through a real file, a CP2-shaped old save, the title from a plain launch; its sections 3.1 and 3.2 are already on main as M4-22, start at step 2), M4-17 (the seed leaves the HUD), M4-19 (a beat card's time by its length), M4-18 (other window shapes: `ui/screen_fit.gd`, `--window=WxH`; only the banner, the boss bar and the map are off-centre), M4-20 (a ground disc under people Clay can talk to). M4-17 and M4-18 both change `Hud.layout`: whoever lands second rebases and re-records the layout numbers once. M4-4 and M4-16 share nothing.

**2026-12-16:** three M4 items from M4-1's polish list, each drafted by a helper from a brief with the decisions in it; each lists where the code bent a decision and what its writer could not check: M4-15 (checkpoints and the downed screen: slots in `SaveStore`, `engine/checkpoint.gd` pure, `ui/downed_screen.gd`, `story/text/system.json`, `CombatSystem.raise_hp_floor`), M4-14 (the Finale in order: `CaseFlow.finale_stage` / `finale_due` pure, `story/text/finale.json`, a story screen `aperture`; presentation only) and M4-16 (credits and the version: `engine/version.gd`, `ui/credits_screen.gd`, `story/text/credits.json`, `tools/build_licenses.gd`). M4-14 and M4-11 both rewrite main's epilogue block: M4-14 section 3.7 gives the merged shape for either order. M4-15 needs only "the epilogue closed" from that block. M4-16 and M4-3 meet in `assets/LICENSES.md` and the credits page (M4-16 section 3.9).

**2026-12-14:** three M4 items pulled forward from M4-1's polish list to keep six specs ready, each drafted by a helper from a brief with the decisions in it and ending with what its writer could not check: M4-10 (the city map: `engine/city_map.gd` pure, `ui/map_screen.gd`, a `map` action on RB / M, a pause row, `story/text/map.json`), M4-11 (the case file: `story/case_file.gd` pure, `story/text/casefile.json`, a third Notebook page, one flag) and M4-12 (credits buy a meal: `CombatData.VENDORS`, `CombatSystem.buy_meal`, vend points in `CaseWorld`, a `buy` story command, `story/text/vendors.json`). They are independent of each other. All three touch `main.gd`; M4-10 touches `pause_menu.gd` and `input_setup.gd` with M4-2 and M4-8 (its section 3.8 says what to do whichever lands first); M4-11 touches `notebook_screen.gd` and `case_panel.gd`; M4-12 touches `combat_data.gd`, `combat_system.gd`, `case_world.gd`, `hud.gd`. None saves a JPEG screenshot unless M4-9 has landed: each says how.

**2026-12-13:** three M3 items written with M3-3, to land before M3-11 (CP3), in this order; each was drafted by a helper from a brief with the decisions in it and ends with what its writer could not check:

```
M3-3 quest slate [F] ──┬─> M3-13 the bot keeps promises   (tools/bot_player.gd, tools/bot_runner.gd, launch_args.gd)
                       ├─> M3-14 promises on screen       (story/quests.gd, case_text.gd, hud, people_view, notebook, main)
M3-4 living city ──────┴─> M3-15 the city shows its mood  (city_data.gd, MaterialLibrary, zone_view, hud, main)
```

M3-14 and M3-15 both touch `hud.gd` and `main.gd` (M3-14 adds a promise line and moves the toast; M3-15 adds a zone banner in place of the zone-name toast): whoever lands second rebases and re-runs the HUD fit tests. M3-14's note that the M3-5 fixtures no longer load is out of date: `--fixture=notebook:promises` and `--fixture=quest_fetch` show the live slate since M3-3, and `--fixture=talk:<giver>:<beat> --fixture-step=ask` opens a conversation at the ask.

**2026-12-12:** M3-4 (Living City v2: routines by day-part, moods, a city that can be lost; needs M3-2, which is on main; touches `beat_sheet.gd`, `case_people.gd`, `case_world.gd`, `living_city.gd`, `main.gd`, `bot_runner.gd`; will move the region's recorded hashes once, on purpose), M3-5 (quest runtime, fates and the Notebook; needs M3-4; proves itself on a fixture slate, so it does not wait for M3-3's quests) and M4-2 (lessons taught by the beat, a Settings page behind a shorter pause menu, text size across the HUD, sprint hold or toggle; an M4 item, large: its order of work has six commits, and a Build run may land the first three and split the rest in the backlog). Order: M3-10 (independent), M3-4, then M3-5; M4-8, M4-3 and M4-2 share `pause_menu.gd` and `settings_store.gd`, and M4-2's section 8 says what each does whichever lands first.

```
M3-2 side cast [F] ──> M3-4 living city ──> M3-5 quest runtime <── M3-3 quest slate [F] (content only; either order)
M3-10 the Lantern  (independent; M3-4 uses the room when it exists)
```

**2026-12-11:** M4-3 (audio; an M4 item, needs nothing that is not on main: four new files in `engine/audio/`, 15 CC0 sound files from the Kenney starter kits and 22 code-generated recipes, three volume keys in `SettingsStore`, a `feedback` signal on the menus; touches no file in `combat/` or `story/`; its last section says what to add when M3-7, M3-9, M3-10, M4-2 or M4-8 are on main). M3-1b (Design) is on main: every New Case conversation and interview is authored, a New Case has journal pages and its own epilogues, and `Dialogue.for_person` uses the authored file when it gives any clue the person holds (M3-5's journal screen reads `CaseText.journal(case, beat_id)` and gets a written page in every case).

**2026-12-10:** M3-10 (the Paper Lantern interior, the Hacker and the Stalker; needs M1-9 and M1-8; shares `combat_data.gd` and `combat_system.gd` with M3-7 and M3-9, whoever lands second rebases; its last section says what changes when they are on main) and M4-8 (button remapping; an M4 item, written against `InputSetup.ACTIONS` so actions added by M3-7 fall in). `story/text/clues.json` (M3-1) is on main: a New Case reads authored clue text for every clue, and template conversations speak it.

M3-6 (New Game flow: title screen, Canon or New Case, pad-set seeds; written 2026-12-09, needs only M2-1, M2-3 and M2-5), M3-7 (Cyberdeck), M3-8 (level-up choices) and M3-9 (Sublevel Seven and the Aperture Warden; needs M1-9 and M1-8) are written ahead to keep six specs ready; they are taken when M3 is reached. M3-6 touches `main.gd`'s startup and `pause_menu.gd` (as M3-8 does: whoever lands second rebases). They share the replay bit field: attack 1, dash 2, swap 4, interact 8 (M1-9), level-up pick `<< 4` (16 and 32, M3-8), sprint 64 (M1-14), hack 128 (M3-7). Pad buttons: LT is Sprint (M1-14), so M3-7's Hack is on LB and zoom moves to the right stick when M3-7 lands. M3-8 needs M1-13's `set_tuning`; M3-7 needs M1-7's effect seams.

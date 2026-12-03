# Run log

One entry per scheduled run, appended at the bottom. Format:

```
## YYYY-MM-DD <Design|Build A|Build B>
- Item: <backlog id and title>
- Done: <what landed on main, with short commit hash; or the branch name if not merged and why>
- Decisions: <calls made and the reason>
- Tests: <checks passed / failed>, bot sweep result if run
- Next: <what the next run should pick up>
```

## 2026-12-02 Setup (interactive session)
- Done: design approved, backlog and run rules written, three scheduled tasks created.
- Next: Design run starts at M0-1.

## 2026-12-02 Build B
- Item: M0-7 Export presets, install guide, controller-first input audit at 1280x800 (no `[O]` item had a spec in `docs/specs/` yet, so the top `[O-free]` item in M0).
- Done: on main at 73412cb. `export_presets.cfg` (Windows Desktop + Linux, x86_64, PCK embedded, output under gitignored `build/`), `docs/INSTALL.md` (Windows, Linux, Steam Deck as a non-Steam game, controls, save paths), README controls updated, screenshot `docs/screenshots/hud-1280x800.png`.
- Input audit findings and fixes: D-pad did not move Clay (added); save and load had no controller path (Back now saves during play; Back while paused or down loads the last save, routed through `InputSetup.system_command`); HUD hint listed keyboard and pad together (now switches to pad names when a controller is connected, measured to fit 1280 wide).
- Decisions: Back doubles as the case-file button rather than putting saves on the D-pad, so the D-pad stays free for movement. Side effect: F5 no longer saves while paused (pause means Back loads; saving there would be ambiguous). PCK embedded in the executable so each zip holds one file. Windows `modify_resources` off (no rcedit in the workspace; icon comes later). `tools/` must stay in exports because `DemoPilot` is used by `main.gd`; the validator now checks that.
- Tests: 152 passed, 0 failed (+49 checks: controller coverage, D-pad, Back routing, HUD fit; static checks on presets and INSTALL.md). Exported both presets with the official 4.4.1 templates and smoke-tested the Linux build headless (300 frames, clean exit). Builds not committed. Screenshot at 1280x800 looked at: HUD readable, nothing clipped.
- Bot sweep: skipped, bot player (M0-5) does not exist yet.
- Note: no Design, Build A or Build C entries exist for today; the schedules were created today, so this looks like the first run to fire. `docs/specs/` does not exist yet.
- Next: Design run starts M0-1 (specs for M0-3 to M0-8). Build runs then take M0-3 once its spec lands; if still unspecced, there is no other `[O-free]` item left in M0, so a Build run would add test coverage.

## 2026-12-03 Design
- Item: M0-1 (specs for M0-3 to M0-8, architecture and CLAUDE.md for the v2 design) and M0-2 (story bible).
- Done: on main at dab059b. Seven specs in `docs/specs/` (M0-3, M0-4, M0-5, M0-6, M0-8, M1-6, M1-7) plus `docs/specs/README.md` with the spec format and dependency order. `docs/ARCHITECTURE.md` gained the v0.1 target section; `CLAUDE.md` points at specs and the bible; the style guide's replacement tracker no longer names Mixamo or Synty (not allowed in a public repo). `docs/story/BIBLE.md`: core cast of six, Canon Case on 15 beats, methods, keystone lies, fact vocabulary, validator rules, 14 side characters. `story/data/cast.json` holds the roster as data. Project doc `claude/V0.1_BUILD_ADDENDUM.md` updated.
- Playtest notes: none new.
- Decisions:
  - The `add_repo` tool named in the task prompt does not exist in this session; the repo was already checked out with push access, so the run used that checkout.
  - Seven specs, not six: three Build runs fire today, so the buffer needed headroom. M1-6 and M1-7 were chosen as the extra two because they need only M0 work, not the region design.
  - Kits were cloned and inspected before speccing M0-4: all four KayKit packs are CC0 and small (environment gltf folders under 2 MB each, five character GLBs 18 MB). KayKit only for now; Kenney kits clash in style.
  - Characters: KayKit Adventurer bodies with tint and code-built, bone-attached accessories; attack animations are seeked from the sim's frame counters, never played, so `CombatData` stays the clock.
  - Bot: a library (`BotRunner.run_headless`) with flags on top; it retries deaths through the real save path; inputs are quantized so replays are exact.
  - Save v2 is a frame with empty defaults for zones, beats, quests; later items add keys without a version bump. Newer saves are refused untouched.
  - Particles are `CPUParticles3D` in fixed pools so cloud screenshots are honest and the Deck cost is bounded.
  - Story calls (listed for Brian in bible section 10): city named Vesper Bay; enemies are Echoes, borrowed shapes and not people; partner is Det. Ines Varga (never culprit); sixth core character is Dr. Wren Castellan, the medical examiner; Canon culprit is Dr. Imogen Lin, hidden by Castellan's shifted time of death; Sublevel Seven stays shut until the Finale; a wrong accusation is permanent; hook is that someone above Lin ordered the figures changed.
  - Structure call: each suspect's secret is also their possible motive. Innocent, the lie hides only the secret; guilty, the secret is why. One innocent's "keystone" lie shields the culprit by accident, and catching it is Break into Three. This is what lets New Case re-cast the same authored material without mad-libs.
  - The project brief itself was not rewritten: the Projects tool has no patch, and the addendum (which the brief's readers are told wins) now carries the changes. Folding it into the brief is left for the CP1 brief update.
- Tests: 152 passed, 0 failed. New static checks: roster complete and consistent with the bible (6 core, 12+ side, schedules, canon truth legal, running game's suspect names unchanged); a backlog item marked `(spec: yes)` must have its file. Proven to bite by breaking `cast.json` three ways.
- Found: exports do not obviously include `.json` data; added M0-9 `[O-free]`.
- Next: Build runs take M0-3, then M0-5 or M0-6 (independent), M0-4 after M0-3, M0-8 after M0-3. Next Design run: M1-1 (region and streaming design + core) and specs for M1-3 onward; check the bot's death counts from M0-5 for balance.

## 2026-12-03 Build A
- Item: M0-3 Asset table and material library, then M0-4 Import the first CC0 kits (both specced; no unmerged run branches, main green at start with 152 checks).
- Done: both on main. M0-3 at dfadd4a: `AssetTable` (role -> file), `MaterialLibrary` (only place that makes materials), `PrimitiveKit` (code-built stand-ins plus the actor contract), `Palette` named colours with `get_color`; `WorldView3D` spawns by role and has no colour literals. M0-4 at cc794f5: four KayKit packs (City Builder, Space Base, Prototype, Adventurers) under `assets/kits/`, 88 roles in the table, `MaterialLibrary.restyle`, `--fixture=kits:<category>`, five showcase screenshots `docs/screenshots/kits-*.png`, plus `m0-3-combat-after.png`.
- Decisions:
  - M0-3: the spec's asphalt row was wrong (the ground was `ASPHALT.lightened(0.1)`, roughness 0.16, metallic 0.35). `DEFS` gained optional `lighten` and `metal` keys so `shared("asphalt")` reproduces it. `PrimitiveKit.cylinder` gained optional `top`/`bottom` radii for the tapered pole. Six more palette names than listed (lamp, lamp light, three enemy hulls, bar back). Spec corrected.
  - M0-4 scales, measured in the showcase rather than guessed: City Builder props and cars are modelled smaller than its buildings, so buildings/roads 2.5 but other props and vehicles 4.0 (streetlight 3.8, car 3.8 long); Space Base 2.5 (same kit grid); Prototype interiors 0.82 like the characters (wall 3.3, door 2.3). Kit tints kept at the spec's starting values (`KIT_CITY #7c84ad`, `KIT_INDUSTRIAL #76808f`, `KIT_INTERIOR #8a8798`, `KIT_CHARACTER #d8d8e6`): restyled buildings sit at the same night value as the primitive facades.
  - Two test corrections (explained in the M0-4 spec): the height helper skips `BoneAttachment3D` subtrees (weapons aren't posed outside the tree and pushed the rogue to 2.71; the body is 1.80), and the minimum sane height is 0.02 because `prop.trash_b` is genuinely 4 cm tall.
  - Showcase spacing follows the widest and tallest piece on the shelf (fixed 3-unit spacing overlapped walls and modules); the camera is fitted to the shelf, so it may exceed `ZOOM_MAX` in this fixture only. The HUD is hidden on the shelf.
  - Godot extracts the embedded character textures to PNGs beside the `.glb` files on import (about 15 KB each); committed with the `.import` files.
  - The `add_repo` tool named in the task prompt does not exist in this session; the repo was already checked out with push access, as in the Design run.
- Tests: 563 passed, 0 failed (was 152). New static checks were proven to bite: an asset path and a `StandardMaterial3D.new()` in `hud.gd`; a fake pack entry in the table (missing file, unlisted pack); an `.fbx` under `assets/`, a pack without a license, a 4096 px PNG. Screenshots looked at: default, combat, occlusion and evidence identical to the pre-change baseline (under 90 pixels differ per frame, occlusion fade intact); street unchanged after M0-4; all seven kit shelves upright, textured, on the floor, characters at the 1.8 m reference. First kit import prints `Parameter "t" is null` once, then imports clean (about 10 s). Repo grew about 14 MB.
- Bot sweep: not run (M0-5 not built yet).
- Next: M0-5 (bot player) or M0-6 (save v2), both specced and independent; then M0-8 (needs M0-3, done) and M0-9. M1-6 characters can start once M0 is done; the five Adventurer bodies are on the shelf in `kits-char.png`.

# The region: zones, gates and streaming

Design for backlog M1-1 (region core) and M1-2 (Downtown layout). Written by the Design run, 2026-12-04. This is the reference for everything that touches the map: M1-3, M1-4, M1-8, M1-9 and the story's beat gating (M2-8).

Map: `docs/maps/downtown.txt` (one character per tile). Place names: `docs/story/BIBLE.md` section 7.

## 1. The model in five sentences

1. Downtown is **one tile grid, 160x120**, shared by five zones. A position is a `Vector2` in that grid everywhere: simulation, saves, paths, replays.
2. A **zone** is a rectangle of that grid with its own authored layout, mood and content sites. The five rectangles tile the map exactly.
3. Zones are separated by **walls** (the Overline and three zone walls). The only openings are **gates**, and a gate is open or closed purely as a function of the story beat.
4. The **simulation never streams**. The grid for the whole region is always in memory (19,200 cells), so `find_path` stays the single pathfinding seam and works across zones.
5. The **view streams**. `RegionView` builds a `ZoneView` for each zone near Clay, a few items per frame, and frees zones that fall out of range.

```
            x 0        52       72       108      160
        y 0 +----------+--------+---------+--------+
            |   helix_plaza     |      canal_edge  |
            |   72 x 52         |      88 x 52     |
       50   |==== the Overline (2 tiles thick, 4 gates) ====|
       52   +--------+----------+-------+----------+
            | precinct_row | neon_arcade | the_stacks |
            | 52 x 68      | 56 x 68     | 52 x 68    |
      120   +--------------+-------------+------------+
```

## 2. Files

| File | What it holds |
| --- | --- |
| `engine/region.gd` (`Region`) | Simulation side. Owns the `WorldGrid`; zone lookup; gates and beats; the two distance questions (`wanted_zones`, `active_zones`); lookups for landmarks, doors and sites; `world_for(version)`. |
| `engine/zones/downtown_region.gd` (`DowntownRegion.REGION`) | Region data: size, spawn, zones (id, name, rect, mood), borders, gates, doors. |
| `engine/zones/zone_<id>.gd` (`ZonePrecinctRow.LAYOUT`, ...) | One zone's authored layout. |
| `engine/region_view.gd` (`RegionView`) | View side: which zones exist as nodes, incremental building, gate barriers. |
| `engine/zone_view.gd` (`ZoneView`) | One zone's nodes: ground, water, walls, buildings, street lights, its light budget. |
| `engine/building_kit.gd` (`BuildingKit`) | One layout row in, one building out. Stand-ins today; kit pieces from M1-3. |
| `engine/world_grid.gd` | Gained water (stops feet, not sight or shots) and `set_rect_blocked` (gates). |

## 3. Data shapes

All coordinates are region tiles. `Vector2i` and `Rect2i` are fine in authored data; they are never written to a save.

**Region** (`DowntownRegion.REGION`):

```gdscript
{
	"id": "downtown", "name": "Downtown", "size": Vector2i(160, 120),
	"start_zone": "precinct_row", "player_spawn": Vector2i(22, 82),
	"zones": [ {"id", "name", "rect": Rect2i, "mood": {"ambient", "fog", "fog_density", "lamp"}} ],  # fixed order
	"borders": [ [x, y, w, h, height, "", kind] ],          # same row shape as buildings
	"gates": [ {"id", "a", "b", "cells": Rect2i, "open_from": int, "closed_from": int} ],
	"doors": [ {"id", "zone", "landmark", "cell": Vector2i, "open_from": int} ],   # interiors, M1-9
}
```

**Zone layout** (`LAYOUT`):

```gdscript
{
	"id": "neon_arcade",
	"buildings": [ [x, y, w, h, height, sign_key_or_empty, kind] ],
	"water": [ [x, y, w, h] ],
	"landmarks": { "paper_lantern": {"name": "the Paper Lantern", "rect": Rect2i, "cell": Vector2i} },
	"evidence_sites": [Vector2i],    # 8 per zone
	"encounter_sites": [Vector2i],   # 14 per zone
	"street_lights": [Vector2i],
	"steam_vents": [Vector2i],      # M1-17: at most ZoneView.MAX_VENTS (6), view only
}
```

- A building row blocks walking, sight and shots over its whole rectangle. `kind` picks how it is drawn (`brick`, `office`, `shop`, `tenement`, `arcade`, `lab`, `tower`, `warehouse`, `boathouse`, `container`, `fence`, `post`, and one kind per landmark building such as `precinct` or `paper_lantern`). A kind `BuildingKit` does not know draws as the plain facade.
- Since M1-3, kinds listed in `AssetTable.BUILDING_KINDS` (`shop`, `arcade`, `brick`, `office`, `tenement` and the landmark kinds `precinct`, `morgue`, `booth`, `paper_lantern`, `feed_booth`) are KayKit blocks fitted to the lot, with a name board when the row has a sign key (landmarks always have one). Three **blocking prop** kinds are drawn by `BuildingKit` and are still ordinary rows in the grid: `car` (a fitted police car or sedan, the car pool), `cart` (Mama Seo's cart) and `stop_shelter` (the shuttle stop). Clutter that does not block (bins, crates, benches) is not layout data: `ZoneDressing.plan` places it from the seed, and it never enters the grid.
- Since M1-4 every tile is dressed. Kit kinds added: `lab`, `bay`, `dock`, `warehouse`, `boathouse`, `mission`, `outflow`, `cutter_shop`, `shelter` (industrial pieces; every Helix building gets the white `helix_white` style). Code-built kinds are listed in `BuildingKit.CODE_KINDS`: `container` (one box per 2.6 of height, ribs and door rods), `tower` (four white setbacks, cyan bands and fins, the HELIX board; one occluder), `fence`, `post`, the walls (`overline`: solid to 3.2 with pylons and a deck to 6.0, the deck running on over each gate east of a row with the street's board; `tower_wall`, `arcade_wall`, `stacks_wall`), and the blocking props `car`, `cart`, `stop_shelter`, `van`, `truck`, `shuttle`, `crates`, `ferry_hut` (never occluders). A test fails if a layout uses a kind that is in neither list.
- Water blocks walking only. Bridges and the pier are simply tiles that are not water. The view draws the water 0.4 below the street with a stone quay lip and bollards on dry banks, a dark skirt where a bridge or the pier meets it, decks and railings on the bridges and the pier, and the moored ferry; none of it touches the grid.
- A landmark's `cell` is where a person stands to use it; it is always a street tile. Mood values are `Palette` constant names.
- A steam vent (M1-17) is a street tile whose one wall is to its north or west, so the column stands against a south or east face, the faces the camera sees; it keeps off sites, landmarks, doors, gates and lamps, and props keep clear of it. `ZoneView` builds the columns with the zone and frees them with it; the slice street keeps its own in `Weather`.
- Mood `lamp` tints the zone's street lights; `ambient`, `fog` and `fog_density` are what the environment drifts toward while Clay is in the zone.

Rules the tests enforce (`test_region_*` in `tests/headless_tests.gd`): zones tile the map; every building, water rect, site and landmark lies inside its zone; nothing overlaps anything, gates included; every site and landmark cell is walkable; with every gate open there are no unreachable pockets; with every gate closed each zone is sealed and whole; encounter sites are 12+ tiles from the opening spawn and clear of gates; the zone list matches `story/data/cast.json`; every landmark id is in the bible.

Editing a layout by hand is expected. Run the tests; they say exactly which rule broke. Regenerate the map picture by eye or leave it: `docs/maps/downtown.txt` is a reading aid, not data.

## 4. Gates and beats

| Gate | Joins | Where | Open from beat | Closed from beat |
| --- | --- | --- | --- | --- |
| `row_plaza` | Precinct Row, Helix Plaza | Gantry Street under the Overline | 4 | 11 |
| `row_arcade` | Precinct Row, Neon Arcade | the Row becomes Lantern Street | 6 | never |
| `plaza_arcade` | Helix Plaza, Neon Arcade | Shuttle Lane under the Overline | 6 | 11 |
| `arcade_stacks` | Neon Arcade, the Stacks | Signal Street | 9 | never |
| `arcade_canal` | Neon Arcade, Canal Edge | under the Overline | 13 | never |
| `stacks_canal` | the Stacks, Canal Edge | under the Overline | 13 | never |

- `Region.gate_open_at(gate, beat)` is the whole rule: `beat >= open_from and (closed_from == 0 or beat < closed_from)`.
- `Region.apply_beat(beat)` sets every gate from the beat alone and updates the grid. A save therefore needs only the beat number (`story.beat`, already in save v2); there is no gate state to store and no history to replay.
- `Region.OPEN_ALL` (-1) opens everything. Since M2-8 a plain launch follows the story: `BeatGate.sync(region, story, gated)` applies the case's beat on new game, on load and on every `beat_changed`. `--beat=N` (or `all`), any `--fixture`, `--replay` (unless its header says `"gated": true`), `--perf` and `--bot` keep the whole map (`LaunchArgs.story_gated`), so no recorded hash or fixture moved. A save from before M2-8 (`story.beat` 0) is `flags.ungated` and stays open for good.
- A closed gate is a wall: it blocks paths, sight and shots. An enemy cannot see or chase through one.
- The matching table for the story is the "Opens" column of the bible's beat sheet. Zones reachable by beat: 1 the Row; 4 plus the Plaza; 6 plus the Arcade; 9 plus the Stacks; 11 the Plaza is sealed for good; 13 plus the canal. The Finale enters Sublevel Seven through the outflow door on the canal's north bank, which is why the Plaza can stay sealed.
- **M2-8 as built:** after a beat changes a gate (and on load), if Clay stands on the street in a zone that is not open, or on a cell that is now blocked, `BeatGate.eject` moves him to the nearest walkable cell of an open zone (ring search, 40 rings, else the player spawn). Living enemies on a cell that closed go back to their spawn. Beat 11 is triggered on the Row, so in the Canon Case this never fires; it exists so a New Case cannot trap him. Rosters never depend on the beat: enemies behind a shut gate wait there.

## 5. Streaming (the view)

`Region.wanted_zones(pos, loaded)` returns the zones that should exist as nodes: the zone Clay is in, every zone within `LOAD_MARGIN` (32 tiles), and any already loaded zone still within `UNLOAD_MARGIN` (40 tiles). The gap between the two margins is what stops a zone flickering in and out when Clay stands near a line.

- 32 tiles is the camera's reach: at maximum zoom-out (ortho size 26, 16:10) the far corners of the screen are about 31 tiles from Clay along a grid axis.
- Loading goes by distance, not by open gates: you can see across a closed gate.
- `RegionView.update(pos)` runs every rendered frame. It starts and frees `ZoneView`s to match `wanted_zones`, then gives the nearest unfinished zone `BUILD_ITEMS_PER_FRAME` (10) build items. `load_now(pos)` does the same without the budget, for new game, load, fixtures and screenshots.
- Each `ZoneView` keeps its own `budget_lights`; the quality preset's `max_dynamic_lights` is a cap **per loaded zone**.
- In the middle of the Arcade all five zones are within 40 tiles, so all can be loaded at once. That is accepted for v0.1: off-screen meshes and lights are culled by the engine, and the cost that streaming bounds is build time and memory. M1-10 measures it and may lower the margins or split zones into smaller pieces. M1-10 measured it (`docs/PERF.md`): five zones loaded at the Paper Lantern draw 853 calls on the Deck preset after the pass, so the margins stay; streaming builds at most 4 ms a frame and only the nearest lamps cast omni shadows.
- The view never tells the simulation what is loaded.

## 6. Simulation for zones that are not drawn

Nothing in the simulation depends on what is drawn. What changes with distance is **how much of a far zone is stepped**, and that is decided from simulation state alone:

- `Region.active_zones(pos)`: the zone Clay is in plus any zone within `ACTIVE_MARGIN` (18 tiles: the longest aggro radius, 11, plus room for a chase).
- **Enemies (M1-8):** an enemy is skipped for a tick only if it is idle, not aggro, and its home zone is not active. An idle enemy further than its aggro radius does nothing in a tick anyway, so skipping it cannot change an outcome; M1-8 proves that with a test that plays the same inputs with tiering on and off and compares state hashes.
- **City:** `LivingCity` turns are global and never skipped. Per-zone pressure, schedules and character movement between zones (M3-4) advance for every zone every turn, loaded or not.
- **Story:** facts, beats and gates are global.
- Because of this, a replay recorded on one machine plays back exactly on another whatever its zoom, quality preset or frame rate.

## 7. The generation version picks the map

`Region.world_for(version)` is the one place a world is built: version 1 is the slice street (`DistrictData.DOWNTOWN`), version 2 is Downtown. `main.gd` and `BotRunner.run_headless` both call it, and the version already travels in saves and replays, so a save or replay always regenerates the map it was made on. Since M1-8 a plain launch plays the region (`LaunchArgs.NEW_GAME_VERSION` 2); slice fixtures and `--capture` default to 1, and `--gen=N` wins. `StoryDirector.GENERATION_VERSION_STABLE` stays 1 for headless callers until M2-1.

**Enemies (M1-8).** `Region.spawn_world(world, combat, rng)` spawns any world: the slice roster on generation 1, `CombatSystem.spawn_region` on generation 2. Each zone has a fixed roster in `CombatData.ZONE_ROSTERS` (56 enemies: Row 6, Plaza 8, Arcade 14, Stacks 16, canal 12; a `swarm_pack` is three Swarm on one site, mirrored if needed to stay walkable and 12+ tiles from the spawn). Zones are filled in region order, each from one shuffle of its own encounter sites on the story stream. Ids read `<zone>/e<NN>_<role>`, so a save is readable and the ledger splits by prefix. Saves write every zone (`SaveStore.pack_region`: `zones.<id>.defeated` and `.enemies`, `player.zone` where Clay stands); loads go through `BotRunner.apply_checkpoint` with `SaveStore.region_zones(data)`, which drops the old development key `downtown`. Tiering is as section 6 says (`CombatSystem.is_dormant`); `test_tiering_changes_nothing` replays three 6,000-tick bot runs with tiering off and compares state hashes. The view makes an enemy's rig within `LOAD_MARGIN` of Clay and frees it beyond `UNLOAD_MARGIN`. `LivingCity` keeps one pressure record per zone.

## 8. Interiors (M1-9)

An interior is **its own small grid**, not part of the region grid: a room does not have to fit a footprint on the street, and a boss arena can be any size. How it works:

- **Spaces.** A space is a place Clay can be: `""` is the street (the region grid), anything else an interior id. `WorldSpaces` (`engine/world_spaces.gd`, simulation, no nodes) owns the region, the interiors (`Interior`, `engine/interior.gd`: an id, its layout and its `WorldGrid`) and `current`, and is the only thing that moves Clay between grids. `main.gd` and `BotRunner` both call `WorldSpaces.step(combat, input)` once per tick after `combat.step()`, so the bot can never take a door the player could not.
- **Doors.** A door is a street tile in `REGION["doors"]` paired with exit tiles inside (`exits` in the interior layout). Interact (`E` / `B`, replay bit 8) within 1.2 tiles of an open door enters; within 1.2 tiles of an exit, leaves. Not during an action or a dash, and not while down. A door is open when its interior exists in `DowntownRegion.interiors()` and the beat has reached `open_from` (always under `Region.OPEN_ALL`); a door with no interior is shut and shows no prompt.
- **One grid at a time.** Entering calls `CombatSystem.enter_space(id, grid, pos)`: the grid is swapped, Clay stands one tile inside the first exit facing north, projectiles are cleared, his action, dash and sprint end; hp, stamina and xp stay. Leaving puts him back on the door cell he came in by, facing south. `find_path`, line of sight and movement all go through the same `WorldGrid` API, so pathfinding keeps one seam.
- **A door ends a chase.** Enemies carry a `space` (all `""` today); an enemy in another space is not stepped, not hit and not auto-aimed (`CombatSystem._here`). Going through a door drops aggro in the space left: those enemies go home, idle, and give up their attack token. Nothing heals and nothing respawns, so a door cannot be used to farm.
- **Street things wait on the street.** Pickups are not collected and evidence is not picked up while Clay is inside (M2-5 gives evidence a space).
- **Saves.** `player.zone` is the interior id while inside, `player.space` and `player.entered_from` say where Clay is, and `zones.<interior id>` holds the interior's ledger. Load regenerates the world on the street, overlays the save, then `BotRunner.apply_spaces` enters the saved interior and restores the position if it is walkable there; an interior this build does not know loads on the street at `entered_from`. The bot's death retry goes through the same helper.
- **The view.** `WorldView3D` follows `spaces.current`: inside, the region view is hidden and disabled (its occluder bodies leave the physics space, so the camera ray meets only the room), rain and the map bounds are hidden, the moon dims, the mood drifts to the interior's, and the `InteriorView` is shown (built on first entry, kept). Street enemies, evidence and pickups are hidden, not freed. The room has no ceiling and no south or east walls (the camera looks from there); its north and west walls stand outside the grid. Walls and furniture of 2 units or more are occluders and fade.
- **Data.** Layouts live in `engine/zones/interior_<id>.gd` in the zone row format (`x, y, w, h, height, "", kind`, kinds `wall`, `desk`, `cabinet`, `counter`, `shelf`; later `pillar`, `rack`, `stage`, `bar_booth`, `table`), with `spawn`, `exits`, `mood`, `landmarks` (in the bible), `evidence_sites` and `street_lights` (ceiling lamps). The precinct (`clay_office`) is the whole ground floor: Clay's office, the squad room, Greaves's desk, the evidence room and the Captain's office. `--fixture=in:<id>[:<landmark>]` starts inside.
- **Sublevel Seven (`sublevel_seven`, M3-9)**: 30 x 24, in through the tower outflow door (canal, beat 14). The antechamber (rows 18 to 23: the override console, two equipment racks; kinds `counter`, `rack`), the containment lock (the six-tile gap in the y 17 wall, shut by `CombatSystem` while the fight runs) and the arena (four `pillar`s for cover; the aperture well and three pylon sockets are `water` rows, so they stop feet but not sight or shots; `InteriorView` draws them). A room may name a `clue_place`: a case clue in the room with no place of its own lies at that landmark (`CaseWorld.place_cell`), so the beat-14 records and the accusation are at the override console. The room's enemies are the boss fight (`CombatData.BOSS`), not rolled; ARCHITECTURE.md "The boss". `--fixture=boss[:nova|:fan|:wrong|:won]`.
- **The Paper Lantern (`paper_lantern`, M3-10)**: 24 x 16, 290 walkable tiles, in through the Arcade door (beat 6). Pim's bar down the west side (kinds `shelf`, `counter`; the bartender's lane behind it), Dragan's stage on the north wall (`stage`), four booths on the east side (`bar_booth`; Okafor's is the last, nearest the door) and four round tables (`table`); all low, so nothing fades. Its `clue_place` is `okafor_booth`: the Lantern's clues with no place (`c_lie_okafor`, `c_catch_first`, `c_catch_keystone`) and Okafor himself are at the booth, inside. No encounter sites: nobody fights here. `lamp_shade: "paper"` hangs a lit paper sphere at each ceiling lamp; the mood is the warm `MOOD_LANTERN_*`.

### The map (M4-10)

The player's map of Downtown is drawn from the same layout rows the grid is built from (`CityMap.base_image`: buildings and borders blocked, water rows water, every other cell ground, each tinted by its zone's ambient colour), not from the live grid, so the picture never changes with the beat; a shut gate is painted over its gap. What is open on the map follows `BeatSheet` and the story's beat, as clues and people do: in a run that is not gated (a fixture, `--beat=`, a save from before gating) Clay can stand in a zone the map calls Closed. Rooms appear only as their street doors, once open at the beat; anything inside a room (Clay, a person, a lead) is drawn at its door. Details: ARCHITECTURE.md "The city map", `docs/specs/M4-10.md`.

## 9. Downtown, zone by zone (M1-2)

| Zone | Rect (x, y, w, h) | Shape | Landmarks | Sightline it is built around |
| --- | --- | --- | --- | --- |
| `precinct_row` | 0, 52, 52, 68 | regular brick blocks, wide streets, 41 buildings | precinct (forecourt on the Row), car pool, city morgue, the Row at Gantry | east along the Row to the Arcade's glow; north up Gantry Street to the Overline and the tower beyond |
| `helix_plaza` | 0, 0, 72, 52 | few, large, clean: the tower (28x20, 16 high), two lab slabs, a fence line with one opening, an open plaza | Helix Tower, sealed lift, plaza gate, shuttle dock, examiner's bay | from either gate across the open plaza up to the tower; the fence line makes you walk to Kade |
| `neon_arcade` | 52, 52, 56, 68 | dense small lots, 2-tile alleys, 92 buildings, most signs | Paper Lantern, Mama Seo's cart, shuttle stop, Nine's feed booth, Arcade Court | along Lantern Street from the Row gate to the Lantern's sign; Arcade Court as the one open square |
| `the_stacks` | 108, 52, 52, 68 | rows of container stacks one to three high with 2-tile aisles, rows turned 90 degrees between sectors | Ruk's cutter shop, the container yard (18x18, open), the Stacks shelter | none on purpose: short sightlines everywhere, then the yard opens up |
| `canal_edge` | 72, 0, 88, 52 | a 10-tile canal east to west, two bridges, quays on both banks, warehouses behind | Tam's ferry stage and pier, Sister Amparo's mission, the tower outflow, west and east bridges | across the water: you see the north bank and the outflow long before you can reach them |

Streets and the Overline are named in the bible. Each zone has 8 evidence sites and 14 encounter sites spread by farthest-point sampling, so seeded content can land anywhere but never in a doorway, on a landmark or in a gate. Encounter sites all have a clear tile on every side (room for a Swarm pack, M1-8).

**Known weak spot: narrow aisles and a fixed camera.** The Arcade's alleys and the Stacks' aisles are 2 tiles wide between tall things, and the camera looks from the south-east, so a tall block hides the aisle behind it. The occlusion fade handles Clay; container stacks are kept to two high near the yard and the roads; backlog M1-12 extends the fade to enemies that are hunting him. If CP1 still reads badly, lower `height` values in the layout before touching street widths.

The layout was drafted with a throwaway script (street grid, lot splitting, container lattice, site sampling) and then checked in as plain data; the data files are the source of truth and are meant to be edited by hand.

## 10. Calls made here (for Brian to check)

- **One grid for the whole region; only the view streams.** 19,200 cells cost nothing, and it keeps paths, saves and replays simple.
- **Gate state is a pure function of the beat.** Nothing to save, nothing to get out of step.
- **Generation version 2 means the Downtown map.** The slice street stays playable as version 1 and old saves keep loading.
- **The Overline** as the wall across the middle, and the zone arrangement (Plaza north-west, canal north-east behind the tower, the Row south-west, the Arcade in the middle, the Stacks south-east).
- **The Plaza stays sealed after beat 11**; the Finale goes in by the canal.
- **Interiors are separate grids.**

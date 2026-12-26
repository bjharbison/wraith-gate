# Performance numbers

Recorded by the runs; M1-10 (performance pass) extends this file with draw calls and light budgets per zone.

## Deck preset as recorded (M4-4)

No value has changed since M1-10; Brian has sent no FPS notes. Change a number here and in `engine/quality.gd` together (a static check holds the two to each other). The levers to pull first when notes come, in order, are in `docs/specs/M4-4.md` section 3.5: MSAA 2x to FXAA, `scaling_3d_scale` 1.0 to 0.85, `max_dynamic_lights` 12 to 8.

| Key | Value |
| --- | --- |
| `msaa_3d` | 1 |
| `screen_space_aa` | 0 |
| `scaling_3d_scale` | 1.0 |
| `shadows` | true |
| `directional_shadow_size` | 2048 |
| `shadow_atlas_size` | 2048 |
| `omni_shadows` | false |
| `max_dynamic_lights` | 12 |
| `max_shadowed_lights` | 0 |
| `clutter_shadows` | false |
| `glow` | true |
| `glow_intensity` | 0.55 |
| `ssr` | false |
| `ssao` | false |
| `volumetric_fog` | false |
| `fog_density` | 0.006 |
| `reflections` | "fake" |
| `particles_scale` | 0.5 |
| `light_shafts` | "cards" |
| `backdrop_layers` | 2 |
| `fog_cards` | 10 |
| `crowd_scale` | 0.6 |

## Particles (M1-7)

All effects are `CPUParticles3D` (same picture on Forward+ and the cloud's software fallback; no shader compile hitch on the Deck). Pools are built once; a fight allocates nothing.

| | Deck (`particles_scale` 0.5) | PC (1.0) |
| --- | --- | --- |
| `FxPool.total_nodes()` (one-shot emitters; 51 since M1-15 added `pickup_heal`, 2 unlit) | 51 | 51 |
| Particles per burst (spark_pulse / spark_katana / defeat_burst) | 5 / 7 / 12 | 10 / 14 / 24 |
| Flash lights in the pool (on for 3 rendered frames after a play) | 12 (muzzle_pulse, spark_katana only) | 38 |
| Rain particles (one emitter over the view) | 450 (225 with reduced motion) | 900 (450) |
| Steam per vent (6 on the slice street; region: 2 to 6 per zone, at most `ZoneView.MAX_VENTS` = 6, 20 in all, only loaded zones draw theirs) | 7 | 14 |

Rain follows the camera, so its cost is the same anywhere on the 160x120 region. Revisit GPU particles only if rain shows up as the bottleneck on the Deck.

## Audio (M4-3)

Measured 2026-12-16 on the cloud CPU (one `SoundSynth.build` per recipe, `/root/scratch/synth_time.gd`, a one-off script): 22 recipes in 458.6 ms in all; the slowest is `amb.gate` at 52.1 ms (then `amb.helix` 46.1, `loop.katana_hum` 44.0), under the 100 ms bar, so no rate was dropped. `SoundSynth.seconds_total()` is 42.84 s of generated sound (16-bit mono, 22050 or 11025 Hz: about 1.3 MB in memory). A running game builds at most one recipe per frame (UI family first, then the loops, then the rest), so the worst frame pays about 52 ms once, in the first second after launch. 16 one-shot players and 7 loop players, made once. A headless run builds and plays nothing: the bot's BOT line and its time (14.1 s) are the same as before the item. The fifteen kit files are about 170 kB on disk (264 kB with the three folders' licence and readme texts).

## Pickups (M1-15)

A health cell is three meshes (two emissive bars and a ground disc), no light and no collider. Downtown drops about 13 from its 51 hostile enemies on HELIX-ALPHA-2049 (13 on every difficulty); views exist only within `Region.LOAD_MARGIN` of Clay. The `pickup_heal` burst is unlit, so light budgets are unchanged.

## Region budgets (M1-10, 2026-12-07)

How to measure: `xvfb-run "$GODOT_BIN" --path . -- --perf=out.json --quality=deck` stands Clay at one landmark per zone (`PerfProbe.SPOTS`), freezes the simulation, lets the view settle and keeps the highest renderer counts over 10 frames. The headless half, `PerfProbe.zone_report`, counts a built zone with no renderer; `test_zone_perf_budget` holds every zone to `PerfProbe.ZONE_BUDGET`.

**Caveat.** The cloud has no Vulkan, so these runs draw on the Compatibility renderer (Mesa llvmpipe). Draw calls there include the sun's shadow pass but are not Forward+'s numbers, and frame times mean nothing. Compare rows with each other, not with a Deck.

### What changed

- **Omni shadows** were on for every visible lamp on PC (`omni_shadows`, up to 32 a zone): 108 shadowed lights at the Paper Lantern with five zones loaded, six shadow-map faces each. Now `RegionView.pick_shadows` gives a shadow to the preset's `max_shadowed_lights` lamps nearest Clay (PC 4, Deck 0, cap `SHADOWED_LIGHTS_MAX` 8), re-picked after he moves 2 tiles or a zone changes. Every other lamp still lights the street.
- **Flat pieces leave the sun's shadow pass**: ground chunks (220 in the Stacks alone), kerbs and lane paint never had anything below them to shade.
- **Facade clutter shadows are preset data** (`clutter_shadows`: PC on, Deck off), replacing `FacadeKit.CAST_SHADOWS`. At Deck zoom the clutter's own shadows were a few pixels; the before/after shots are `docs/screenshots/m1-10-arcade-deck-before.jpg` / `-after.png`, and `m1-10-arcade-pc-after.jpg` shows PC with four shadowed lamps.
- **Streaming has a time budget**: a frame builds at most 10 items or 4 ms (`RegionView.BUILD_MS_PER_FRAME`), one item always. Worst single step on the cloud CPU dropped from 40.8 ms (a frame and a half) to 5 to 9 ms; a zone streams in over 9 to 30 frames.

### Rendered, Compatibility renderer, 1280x800 (draw calls / objects; shadowed lights)

| Spot (zones loaded) | Deck before | Deck after | PC before | PC after |
| --- | --- | --- | --- | --- |
| precinct (3) | 606 / 1032 | 399 / 825 | 1347 / 1574; 67 shadowed | 734 / 1024; 4 |
| helix_tower (4) | 779 / 1095 | 471 / 787 | 1571 / 1698; 88 | 755 / 940; 4 |
| paper_lantern (5) | 1373 / 1689 | 853 / 1169 | 4115 / 3774; 108 | 1780 / 1782; 4 |
| container_yard (3) | 1665 / 1981 | 1125 / 1441 | 3320 / 3094; 73 | 1906 / 1906; 4 |
| mission (3) | 569 / 885 | 383 / 699 | 1300 / 1357; 73 | 818 / 958; 4 |

Visible lights at those spots (all loaded zones, plus Clay's key light and the fx pool's flash lights): Deck 41 to 65, PC 72 to 113. Shadow casters (visible geometry that casts) at the Paper Lantern: 2892 before, 1442 on the Deck and 1615 on PC after.

### Per zone, headless, Deck preset (`PerfProbe.zone_report`)

| Zone | Draw items | of them multimeshes / labels | Shadow casters (before) | Lights (budgeted) | Build frames | Whole build |
| --- | --- | --- | --- | --- | --- | --- |
| Precinct Row | 485 | 76 / 4 | 163 (426) | 18 (18) | 16 | 58 to 78 ms |
| Helix Plaza | 430 | 15 / 7 | 153 (397) | 17 (17) | 9 to 11 | 35 to 60 ms |
| Neon Arcade | 728 | 173 / 24 | 273 (605) | 37 (36; Mama Seo's cart light is outside the budget on purpose) | 22 | 71 to 77 ms |
| the Stacks | 939 | 173 / 104 | 515 (809) | 20 (20) | 29 to 30 | 58 to 79 ms |
| Canal Edge | 580 | 63 / 8 | 203 (520) | 21 (21) | 13 | 46 to 51 ms |

The Stacks has the most draw items: 104 painted-code labels and 69 door-hardware multimeshes (M1-19). The switches if the Deck needs it: `BuildingKit.CONTAINER_OPEN_EVERY` / `CONTAINER_CABIN_EVERY`, and the labels could become one multimesh of decals. Not done: the Deck counts are now below the Arcade's PC counts before this pass.

### City looks (M3-15)

A look adds no node, light or draw item on either preset (`test_zone_perf_budget_looks` compares every count of `zone_report` for afraid, hopeful and fallen with the steady report, Deck and PC). What it costs is materials: each loaded zone owns copies of its window and mist materials (one per wall look with windows, one or two mist sheets), dropped when the zone unloads. Registered per zone (`look_mats`, headless, seed HELIX-ALPHA-2049):

| Zone | sign | lit | window | pane | fog |
| --- | --- | --- | --- | --- | --- |
| Precinct Row | 8 | 34 | 4 | 0 | 1 |
| Neon Arcade | 48 | 78 | 6 | 0 | 1 |
| Helix Plaza | 14 | 5 | 1 | 0 | 1 |
| the Stacks | 4 | 1 | 0 | 30 | 1 |
| Canal Edge | 16 | 24 | 4 | 0 | 2 |

While a look eases (2 s) a zone makes one `set_look` a frame: about 140 parameter writes in the Arcade. A settled zone costs nothing. Not measured: whether per-zone window materials let Forward+ merge fewer kit buildings across zones (the headless count cannot see instancing); compare `--perf` on the Deck at CP3.

### Simulation (AI tiering, M1-8)

`test_combat_step_timing`, 56 enemies at the spawn, 3600 ticks: 0.11 ms a tick with tiering (far, calm enemies dormant), 1.04 ms without, on the cloud CPU. A whole `--bot` region run (2346 ticks) takes about 3 s of wall time including start-up. Tiering is left as it is.

### People placed per beat (M3-4)

`CaseWorld.people_rows` is computed once a frame in main (`_people_rows_now`, cached on the frame, beat, clues found, accusation and city turn) and shared by `PeopleView`, the prompt and Interact. The most people in one zone: the Arcade at beat 7 of the Canon Case, 6 on the street (Seo, Ansah, Finch, Marsh, Moreau, Marchetti) and 5 in the Paper Lantern (Greaves, Auberon, Pim, Dragan, Okafor); 17 rows in the whole region. Bodies are still made and freed by distance (`PeopleView.SHOW_RADIUS`).

### People's ground discs (M4-20)

On in both presets; no preset key. One `MultiMeshInstance3D` (`PersonDiscs`, under `People`) for the one space on screen, so one more draw call in all however many people are drawn, with one shared material. It is refilled only on a frame where a body is made or dropped (`PeopleView.disc_rebuilds`), never per frame for standing people. No light, nothing in the shadow pass, not part of a zone, so `PerfProbe.zone_report` does not count it and no `ZONE_BUDGET` number moved.

### Pooling

Effects were pooled in M1-7 (`FxPool`, 51 fixed emitters; a fight allocates nothing). Enemy rigs are made and freed by distance (`Region.LOAD_MARGIN`); with at most about 20 in range that is a handful of instantiations as Clay crosses a zone, inside the streaming budget, so they are not pooled. Steam: 20 columns in the region, at most 6 a zone, only loaded zones draw theirs. Occlusion: at most 6 enemy rays a frame plus Clay's 6 probes (M1-12).

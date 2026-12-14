# Building look pass (M1-16)

Brian's playtest of 2026-12-05: "buildings looked very boring", "not a lot of textures". Before this pass every kit building in a zone was the same blue box with dark windows and a bare roof. This is what changed and where each part lives. All of it is presentation: nothing here can change an outcome, a replay or a save, and nothing here blocks movement.

## Four layers

| Layer | What the player sees | Where |
| --- | --- | --- |
| Wall looks | Buildings in a zone differ: slate brick, rust brick, ochre plaster, grey panel, plum plaster, teal brick; corrugated sheet in the yards | `MaterialLibrary.STYLES[style]["variants"]`, `ZoneView.ZONE_VARIANTS` / `KIND_VARIANT` |
| Surface detail | Brick courses, panel seams, plaster blotches and cracks, sheet ribs; gravel and tar seams on roofs; cracked asphalt, plaza slabs, yard slabs | `grime.gdshaderinc` (`pattern`, `roof_detail`), `wet_street.gdshader` (`pave_size`, `crack_amount`) |
| Lit windows | Kit windows glow warm or cool in patches; blank side walls get drawn windows with a centre bar and blinds; the Helix tower is a grid of panes | `grime.gdshaderinc` (`window_mode`), `BuildingKit.tower_glass` |
| Clutter | Ledges, drain pipes, conduits, AC units, balconies, awnings, blade signs, door lamps; parapets, HVAC units, vents, skylights, solar panels, stair heads, masts with a red beacon, pipe runs, billboards | `engine/facade_kit.gd` |

No texture files were added. Every pattern is computed in the shader from world position, so stretched kit pieces all get the same grain, the Deck preset and the cloud renderer draw the same picture, and there is nothing to license.

## Rules

1. **Clutter is data plus a pure function.** `FacadeKit.RECIPES[zone]` holds the rate of each piece and the colours it draws from. `FacadeKit.plan(masses, key, recipe)` returns every box; the same inputs always give the same boxes. Choices use `hash()` of the building key (its tile position), never an RNG, and never the game seed: the map looks the same in every case, so it can be learned.
2. **Two draw calls per building.** All shaded pieces are one multimesh (`FacadeDetail`, per-instance colours), all lit pieces another (`FacadeLit`, unshaded, no shadow). Caps: `MAX_DETAIL` 120 and `MAX_LIT` 32 boxes.
3. **Clutter never blocks and never looks as if it should.** Below `HEAD_CLEAR` (2.2) a piece sticks out at most `LOW_REACH` (0.15) from its wall; above, at most `HIGH_REACH` (0.6). Tested for every recipe. A prop that blocks is still a layout row.
4. **Clutter goes where the camera looks.** Only walls facing a street on the south or east get wall pieces (`open_south` / `open_east` from `ZoneView._sign_opts`); roofs always do.
5. **It fades with its building.** Both clutter materials are in the body's `fade_materials`.
6. **Kit shapes are measured, not assumed.** KayKit buildings stand on a wider base slab and some carry a tank above the roof. `BuildingKit.kit_shape(role)` finds the roof level (the largest upward-facing area in the top half) and the wall outline from the mesh once per role, so pipes sit on the wall and vents on the roof.
7. **The industrial kit's modules are octagons.** They get roof pieces only, inside the outline: no parapet, no wall pieces.
8. **A building's look is `opts`, not a new code path.** `BuildingKit.build(..., opts)` reads `variant` (wall look), `detail` (recipe id) and the open flags. Without `detail` nothing is added, so the slice street and every earlier test are unchanged.
9. **Plain stays the default.** `MaterialLibrary.restyle(node, style)` with no variant gives the plain style (no wall pattern, no lit windows): cars, benches and crates must not turn to brick.

## Windows

- `window_mode` 1 (city kit): the kit's panes are found by their blue-grey atlas colour on south-facing walls and lit in soft patches a few windows wide, so a pane is never half lit. The kit's side walls have no windows at all; there the shader draws a grid (`window_size`, default 1.2 x 1.15) with a centre bar, a blind at a hashed height and a tone per window.
- `window_mode` 2 (code-built glass): every pane on every wall comes from the grid. The Helix tower uses it with cool white only; this replaced one emissive band box per floor.
- `STYLES[style]["windows"]`: `glow` (emission) and `lit` (share of windows on). City buildings: 1.3 and 0.38. Dirt dims a lit pane.
- Known limit: drawn side windows do not know where the roof is, so a tank or a stair head on a kit roof can carry a window fragment. Small at play zoom; the fix, if Brian minds, is a per-building wall height in the material (costs the shared material).

- **City looks (M3-15).** A zone's lit clutter (`FacadeLit`) dims with its signs, and its windows follow the look's share (`CityData.LOOKS`, 0.38 steady): kit and tower windows by the shader's hash against the share, container cabins and open containers by `FacadeKit.roll(key, "look")`. Nothing is re-planned and no clutter moves; a hopeful zone lights more windows of the same buildings, an afraid one fewer. See `docs/SHADERS.md` "Look groups".

## Zones

| Zone | Wall looks | Clutter character |
| --- | --- | --- |
| Precinct Row | slate brick, rust brick, grey panel, ochre plaster; the precinct is always grey panel | civic: ledges everywhere, stair heads, few signs |
| Neon Arcade | all six, plum first; the Paper Lantern is always plum plaster | dense: AC units, conduits, awnings, blade signs, most billboards |
| Helix Plaza | white panel, pale blue panel | clean: ledges, skylights, solar panels, masts; no pipes or awnings |
| The Stacks | corrugated rust, steel and teal; containers get sheet ribs and the yard has slabs | pipes, vents, conduits (only two kit buildings stand here; the zone's variety is its containers). M1-19: every container door end has a seam, hinges, cam handles and a painted owner code; one stack in 5 has its bottom container open and lit from inside, one in 4 carries a yard-office cabin with lit windows (`BuildingKit.container_look`, from `hash()` of the row key) |
| Canal Edge | teal brick first, slate, grey panel, ochre | weathered: pipes, balconies, rusty metal |

## Numbers (headless, seed HELIX-ALPHA-2049)

| Zone | Kit buildings | Wall looks in use | Clutter multimeshes | Boxes |
| --- | --- | --- | --- | --- |
| Precinct Row | 41 | 4 | 75 | 915 |
| Neon Arcade | 92 | 6 | 169 | 1,802 |
| Helix Plaza | 7 | 3 | 11 | 177 |
| The Stacks | 2 | 2 | 2 | 11 |
| Canal Edge | 42 | 8 | 58 | 280 |

M1-19 adds to the Stacks (69 stacks, 113 containers; 12 open, 18 cabins): 69 door-hardware multimeshes, 101 painted-code labels, 5 meshes per open container and 3 per cabin, about 284 draw calls, no lights. The switches are `CONTAINER_OPEN_EVERY` and `CONTAINER_CABIN_EVERY` in `BuildingKit`; the labels are the bulk.

Mesh counts per zone did not rise (Helix fell by 10: the tower's bands are gone). The Arcade's 169 extra draw calls are the cost to watch in M1-10; the switches were `FacadeKit.CAST_SHADOWS` (shaded clutter in the shadow pass) and the rates in `RECIPES`. M1-10 made the shadow switch preset data: `clutter_shadows` (PC on, Deck off), applied by `ZoneView.apply_quality`.

## Changing things

- A new wall look: add a tint to `Palette` (and `BY_NAME`), add `{"tint", "pattern"}` to the style's `variants`, and put its index in a zone's `ZONE_VARIANTS`.
- A new pattern: add a branch to `wall_pattern` in `grime.gdshaderinc` and a row to `MaterialLibrary.WALL_PATTERNS`.
- A new clutter piece: add its rate to every recipe, build it from `_box` / `_on_wall` in `FacadeKit`, and add the rate's name to `test_facade_recipes_complete`. Keep it inside the reach rules; `test_facade_plan_bounds` will say if it is not.
- Brian can drop CC0 texture packs into `assets/inbox/`; a later item can then add an optional albedo detail texture to `grime` beside the procedural patterns.

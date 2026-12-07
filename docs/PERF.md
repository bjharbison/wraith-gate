# Performance numbers

Recorded by the runs; M1-10 (performance pass) extends this file with draw calls and light budgets per zone.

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

## Pickups (M1-15)

A health cell is three meshes (two emissive bars and a ground disc), no light and no collider. Downtown drops about 13 from its 51 hostile enemies on HELIX-ALPHA-2049 (13 on every difficulty); views exist only within `Region.LOAD_MARGIN` of Clay. The `pickup_heal` burst is unlit, so light budgets are unchanged.

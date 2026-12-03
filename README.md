# Wraith Gate

A noir cyberpunk detective action RPG, viewed in 3D isometric. Built in Godot 4 (GDScript), targeting Steam Deck first.

Homicide detective Clay Mercer investigates the murder of Dr. Elara Voss at Helix Quantum Laboratory, while rifts called Wraith Gates tear the city open.

![Downtown, slice 3D-1](docs/screenshots/downtown.png)

*Placeholder geometry, captured with the Compatibility renderer under software rendering. On a GPU, Forward+ adds real shadows and better glow.*

## Run it

Open the folder in Godot 4.4 or newer and press Play, or from a shell:

```
godot --path .                          # play
godot --path . -- --seed=MY-SEED        # another world
godot --path . -- --load                # continue from save
godot --path . -- --fixture=combat      # jump to a test state (combat | evidence | lowhp | occlusion)
```

Controls (controller first): left stick / WASD to move, X / J to attack, A / Space to dash, Y / Q to swap the Pulse Gun and Plasma Katana, bumpers / mouse wheel to zoom, Start / Esc to pause, F5 / F9 to save / load.

## Test it

```
GODOT_BIN=/path/to/godot bash tools/run_tests.sh
```

This runs a static validator, then a headless behavioural suite covering determinism, case solvability, reachability, combat timing, attack-token caps, i-frames, line-of-sight aggro, the defeated ledger and save round-trips. Any GDScript runtime error also fails the run.

## Read next

- [docs/3D_MIGRATION.md](docs/3D_MIGRATION.md): why 3D, and the rule that keeps it safe (logic in tile space, 3D only as a view)
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): modules, data flow, determinism, saves
- [assets/STYLE_GUIDE.md](assets/STYLE_GUIDE.md): palette and 3D art conventions

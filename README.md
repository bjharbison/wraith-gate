# Wraith Gate

A noir cyberpunk detective action RPG, viewed in 3D isometric. Built in Godot 4 (GDScript), targeting Steam Deck first.

Homicide detective Clay Mercer investigates the murder of Dr. Elara Voss at Helix Quantum Laboratory, while rifts called Wraith Gates tear the city open.

![Clay clears a street in Downtown: Pulse Gun, then the Plasma Katana with hit-stop](docs/media/downtown-combat.gif)

*Slice 3D-1, real gameplay driven by a scripted pilot (`tools/demo_pilot.gd`). Placeholder geometry, rendered in software with the Compatibility renderer; on a GPU, Forward+ adds real shadows and better glow.*

![Downtown at night](docs/screenshots/downtown.png)

Re-record the GIF:

```
godot --path . -- --fixture=demo --capture=/tmp/cap --frames=270 --zoom=11
ffmpeg -framerate 30 -i /tmp/cap/frame_%04d.png -t 5.5 -vf "fps=12,scale=640:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle" docs/media/downtown-combat.gif
```

## Run it

Open the folder in Godot 4.4 or newer and press Play, or from a shell:

```
godot --path .                          # play
godot --path . -- --seed=MY-SEED        # another world
godot --path . -- --load                # continue from save
godot --path . -- --fixture=combat      # jump to a test state (combat | evidence | lowhp | occlusion)
godot --path . -- --bot                 # watch the bot player solve the slice (--bot-clear: also clear every hostile)
godot --headless --path . -- --bot --record=run.json   # play to the end, print a BOT line; exit 0 done, 2 stall/blocked, 3 died, 4 timeout
godot --headless --path . -- --replay=run.json         # play a recorded run back; exit 5 if it diverges
```

Controls (controller first): left stick or D-pad / WASD to move, X or RT / J to attack, A / Space to dash, Y / Q to swap the Pulse Gun and Plasma Katana, bumpers / mouse wheel to zoom, Start / Esc to pause, Back / F5 to save, Start then Back / F9 to load.

Playing a build on PC or Steam Deck: see [docs/INSTALL.md](docs/INSTALL.md).

## Test it

```
GODOT_BIN=/path/to/godot bash tools/run_tests.sh
```

This runs a static validator, then a headless behavioural suite covering determinism, case solvability, reachability, combat timing, attack-token caps, i-frames, line-of-sight aggro, the defeated ledger and save round-trips. Any GDScript runtime error also fails the run.

## Read next

- [docs/3D_MIGRATION.md](docs/3D_MIGRATION.md): why 3D, and the rule that keeps it safe (logic in tile space, 3D only as a view)
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): modules, data flow, determinism, saves
- [assets/STYLE_GUIDE.md](assets/STYLE_GUIDE.md): palette and 3D art conventions

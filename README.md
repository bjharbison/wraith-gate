# Wraith Gate playtest builds

Playable builds, kept on this branch so `main` stays free of binaries.

Current build: **v0.1 checkpoint 1 (CP1)**, from `main` at `bff9e49`, exported 2026-12-07 with Godot 4.4.1. The Linux build was smoke-tested headless and its bot played Downtown to the end (`--bot`, 2346 ticks, same result as the editor).

CP1 is the whole Downtown region walkable with real art and combat intact: five zones (Precinct Row, Neon Arcade, Helix Plaza, the Stacks, Canal Edge), 56 enemies, the precinct interior with Clay's office, Story / Normal / Hard and the health option in the pause menu, sprint on LT, health drops, steam, enemies seen through buildings, and the performance pass (only the nearest lamps cast shadows on PC; the Deck preset draws about a third fewer calls).

What to look for: frame rate on the Deck in the Neon Arcade and the Stacks (the busiest zones), any hitch when a zone streams in, whether the city reads well in the rain at 1280x800. The case itself (dialogue, board, accusation) comes with CP2.

| Platform | Download |
| --- | --- |
| Steam Deck / Linux | [WraithGate-linux-x86_64.zip](https://github.com/bjharbison/wraith-gate/raw/playtest-builds/WraithGate-linux-x86_64.zip) |
| Windows | [WraithGate-windows-x86_64.zip](https://github.com/bjharbison/wraith-gate/raw/playtest-builds/WraithGate-windows-x86_64.zip) |

Setup steps (including Steam Deck as a non-Steam game) and controls are in [INSTALL.md](INSTALL.md).

# Wraith Gate playtest builds

Playable builds, kept on this branch so `main` stays free of binaries.

Current build: **v0.1 checkpoint 2 (CP2)**, from `main` at `355c7bc`, exported 2026-12-10 with Godot 4.4.1. The Linux build was smoke-tested headless, and its bot played the whole Canon Case to a proven accusation (`--bot --bot-case`: 10405 ticks, 27 of 38 clues, same hash as the editor).

CP2 is the Canon Case playable from the first phone call to the accusation: evidence you examine (Interact on a marker), conversations with the cast, interviews where you present evidence to catch a lie, the Investigation Board (R3 / Tab) with the theory check, zone gates that open as the beats move on, beat cards and Clay's notebook, the accusation at the tower outflow door in Canal Edge, and three epilogues (proven, unproven, wrong). Story difficulty also gives detection hints. Everything from CP1 is still there.

What to look for: whether the case reads well and can be followed without help (where did you get stuck, and what was the HUD line then); whether the conversation, board and accusation screens are easy on the Deck's controls and readable at 1280x800; whether the interviews feel fair; whether the fights between beats get in the way. A plain launch starts a fresh Canon Case (a CP1 save is not loaded unless you pass `--load`). `--seed=TEXT` rolls a New Case; its dialogue is still partly template lines until M3.

| Platform | Download |
| --- | --- |
| Steam Deck / Linux | [WraithGate-linux-x86_64.zip](https://github.com/bjharbison/wraith-gate/raw/playtest-builds/WraithGate-linux-x86_64.zip) |
| Windows | [WraithGate-windows-x86_64.zip](https://github.com/bjharbison/wraith-gate/raw/playtest-builds/WraithGate-windows-x86_64.zip) |

Setup steps (including Steam Deck as a non-Steam game), controls and how to play the case are in [INSTALL.md](INSTALL.md).

Earlier: CP1 (Downtown region, combat, performance pass) from `main` at `bff9e49`, 2026-12-07; it is in this branch's history.

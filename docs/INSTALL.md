# Installing Wraith Gate

Builds are on the [`playtest-builds` branch](https://github.com/bjharbison/wraith-gate/tree/playtest-builds) (or a GitHub release, where one exists). Each build has two zips:

- `WraithGate-windows-x86_64.zip`: one file, `WraithGate.exe`
- `WraithGate-linux-x86_64.zip`: one file, `WraithGate.x86_64` (also the one for Steam Deck)

The game data is packed inside the executable, so there is nothing else to install. It needs a GPU with Vulkan support (any Steam Deck, and most PCs from 2016 on).

## Windows PC

1. Download the Windows zip from the release page and unzip it anywhere, for example `Documents\Games\WraithGate`.
2. Double-click `WraithGate.exe`.
3. The build is not code-signed, so Windows SmartScreen may say "Windows protected your PC". Click **More info**, then **Run anyway**. This happens once.

## Linux PC

1. Download the Linux zip and unzip it.
2. Make it executable and run it:
   ```
   chmod +x WraithGate.x86_64
   ./WraithGate.x86_64
   ```

## Steam Deck (as a non-Steam game)

Use the Linux build. Proton is not needed.

1. Hold the power button and choose **Switch to Desktop**.
2. Open Firefox (or the Discover store to install it), go to the release page and download the Linux zip.
3. In the Dolphin file manager, open **Downloads**, right-click the zip, **Extract > Extract archive here**. Move the `WraithGate.x86_64` file somewhere permanent, for example `/home/deck/Games/WraithGate/`.
4. Right-click the file, **Properties > Permissions**, tick **Is executable**, OK.
5. Open Steam (desktop mode). **Games > Add a Non-Steam Game to My Library... > Browse...**, pick `WraithGate.x86_64` (set the file-type filter to *All files* if it is hidden), then **Add Selected Programs**.
6. Optional: right-click the new entry in the library, **Properties**, and rename it to `Wraith Gate`.
7. Double-click **Return to Gaming Mode** on the desktop. The game is under **Library > Non-Steam**.
8. Controller layout: the default **Gamepad** template is right. If buttons do nothing, open the game's controller settings (the controller icon on its library page) and pick **Gamepad**.

The game is laid out for the Deck's 1280x800 screen and scales up on larger displays.

## Controls

| Action | Controller | Keyboard and mouse |
| --- | --- | --- |
| Move | Left stick or D-pad | WASD or arrow keys |
| Attack | X or right trigger | J or left click |
| Dash (dodge, brief invulnerability) | A | Space or Shift |
| Sprint (drains stamina) | LT (hold) | Ctrl (hold) |
| Swap Pulse Gun / Plasma Katana | Y | Q |
| Interact (doors: enter, leave) | B | E |
| Investigation Board | R3 (press the right stick) | Tab |
| Zoom | LB / RB | Mouse wheel |
| Pause | Start | Esc |
| Save | Back (during play) | F5 |
| Load last save | Start, then Back (or Back when Clay is down) | F9, or R while paused |

Quality (Deck or PC) and reduced motion are changed in the pause menu (Start / Esc); the D-pad chooses a row and left/right changes it. The game picks Deck on a Steam Deck or a 1280x800 screen and PC otherwise until you choose. The choice is kept in `settings.json` next to the save; delete it to go back to automatic.

Difficulty (Story, Normal, Hard) and Clay's health (Standard up to +200%) are in the same pause menu and can be changed at any time; they change the fight, never the case or the save. Story also marks what your own evidence already shows: on the Investigation Board, two clues that belong together and, after three failed theory checks, which part of the theory does not hold; in a conversation, a line your evidence contradicts.

## Saves

One save file, written safely (a temporary file renamed into place):

- Windows: `%APPDATA%\Godot\app_userdata\Wraith Gate\wraith_gate_save.json`
- Linux and Steam Deck: `~/.local/share/godot/app_userdata/Wraith Gate/wraith_gate_save.json`

Delete that file to start fresh. Steam Cloud does not sync it.

## Command-line options

Add these after `--`, for example `./WraithGate.x86_64 -- --seed=MY-SEED`. On the Deck they go in the game's **Properties > Launch Options**.

- `--seed=TEXT`: a different world and case
- `--load`: continue from the save at start-up
- `--quality=deck` or `--quality=pc`: use that quality preset for this launch only

## If something goes wrong

- Black screen or instant exit: the GPU driver lacks Vulkan. Update the graphics driver.
- Report problems with the build number (the release name) and what you were doing. Brian's playtest notes go in `docs/PLAYTEST_NOTES.md`.

## For developers: making the builds

Export templates for Godot 4.4.1 come from the `Godot_v4.4.1-stable_export_templates.tpz` file on the Godot GitHub release; unzip its `templates/` folder into `~/.local/share/godot/export_templates/4.4.1.stable/`. Then:

```
godot --headless --path . --export-release "Linux" build/linux/WraithGate.x86_64
godot --headless --path . --export-release "Windows Desktop" build/windows/WraithGate.exe
./build/linux/WraithGate.x86_64 --headless --quit-after 300   # smoke test
```

To check that an export carries the story data (no templates needed), export just the pack and run the smoke script against it from outside the project:

```
godot --headless --path . --export-pack "Linux" build/smoke.pck
cd /tmp && godot --headless --main-pack "$OLDPWD/build/smoke.pck" --script "$OLDPWD/tools/export_smoke.gd"   # prints EXPORT SMOKE ok
```

`build/` is gitignored; builds go to releases, never into git.

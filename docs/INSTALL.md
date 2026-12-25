# Installing Wraith Gate

Builds are on the [`playtest-builds` branch](https://github.com/bjharbison/wraith-gate/tree/playtest-builds) (or a GitHub release, where one exists). Each build has two zips:

- `WraithGate-windows-x86_64.zip`: `WraithGate.exe` and `LICENSES.md`
- `WraithGate-linux-x86_64.zip`: `WraithGate.x86_64` and `LICENSES.md` (also the one for Steam Deck)

The game data is packed inside the executable, so there is nothing to install; `LICENSES.md` is the licence text of the engine and the art, and the game does not need it to run. The game needs a GPU with Vulkan support (any Steam Deck, and most PCs from 2016 on).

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

These are the defaults; change any of them under **Pause > Settings > Controls** (also on the title screen's Settings).

| Action | Controller | Keyboard and mouse |
| --- | --- | --- |
| Move | Left stick or D-pad | WASD or arrow keys |
| Attack | X or right trigger | J or left click |
| Dash (dodge, brief invulnerability) | A | Space or Shift |
| Sprint (drains stamina) | LT (hold) | Ctrl (hold) |
| Swap Pulse Gun / Plasma Katana | Y | Q |
| Hack (Cyberdeck: stuns and burns one enemy; a weak one, or a Swarm, fights for you for 5 s) | LB | K or right click |
| Interact (doors, people, evidence, the accusation) | B | E |
| In a conversation, the examine view, the board or the accusation: choose, pick, close | D-pad, A, B | Up / Down, Enter, Esc |
| Investigation Board | R3 (press the right stick) | Tab |
| City map | RB | M |
| Zoom | Right stick up / down | Mouse wheel |
| Pause | Start | Esc |
| Save | Back (during play) | F5 |
| Load last save or checkpoint | Start, then Back (Back when Clay is down gets him back up) | F9, or R while paused |

**Settings** is a row of the pause menu (Start / Esc) and of the title screen; B (Esc) goes back one level. Quality (Deck or PC) and reduced motion are changed there; the D-pad chooses a row and left/right changes it. Text size (Small to Largest), Tutorial hints (On, Off, Show again) and Sprint (Hold or Toggle) are there too, and three volumes (Master, Effects, Ambience; 0 to 10, 0 is off). **Controls** lists every action with its controller and keyboard button: choose one, press A (Enter), then press the new button on either device within five seconds (wait to cancel). A button another action already uses swaps the two, so nothing is ever left unbound; the on-screen prompts follow. The first row, **Move stick**, puts movement on the right stick (zoom moves to the left). **Reset to defaults** asks once. Menus always use the D-pad, A and B (arrows, Enter and Esc), whatever you remap. The game picks Deck on a Steam Deck or a 1280x800 screen and PC otherwise until you choose. The choice is kept in `settings.json` next to the save; delete it to go back to automatic.

Difficulty (Story, Normal, Hard) and Clay's health (Standard up to +200%) are on the same Settings page and can be changed at any time; they change the fight, never the case or the save. Story also marks what your own evidence already shows: on the Investigation Board, two clues that belong together and, after three failed theory checks, which part of the theory does not hold; in a conversation, a line your evidence contradicts.

## Playing the case

The game opens on a title screen: **Continue** your saved case, start the **Canon Case**, or start a **New Case** on a seed the game offers (Roll another for a different one, or Set the seed with Left and Right to type in a friend's, such as `EMBER-QUAY-41`). The pause menu shows the case and its seed, and **Quit to title** (press it twice; nothing is saved) goes back. Starting a case keeps your save on file until you save the new one.

A case starts at its first beat: Clay's office phone. The green line under your health and credits says what to do next and how much evidence has been found. Zone gates open as the case moves on.

- **Evidence:** walk up to a marker and press Interact to examine it; the clue goes into the case.
- **People:** Interact to talk. In an interview, choose **Present evidence** and pick a clue that contradicts what they told you; a wrong pick only costs a little trust, so try again.
- **Investigation Board** (R3 / Tab): place clues, link them, and check a theory.
- **Promises:** people around the city want things. A gold mark floats over anyone with something to ask or a step of a promise for Clay; talk to them to hear it and promise. The gold line under the objective names the most pressing promise, and a toast warns when one is on its last chance. Promises have deadlines in the case's beats: kept ones change the city for the better, broken ones can cost people.
- **City map** (RB / M, or Map in the pause menu): Downtown from above. Zones the case has not opened (or has shut) are dimmed and marked Closed; open ones show their landmarks, doors, and a word when the city there is Afraid, Hopeful or Lost. Clay is the cyan dot (inside a building, at its door); a gold diamond is someone with something to ask, ringed when it is a step of a promise. On Story difficulty an orange ring marks where a lead can be found now. B, Esc or the map button closes it. It will not open with an enemy on Clay.
- **Notebook** (pause menu): the case pages Clay has written so far, newest first, and every promise with `OPEN`, `KEPT` or `BROKEN`.
- **The city's mood:** a zone the case leaves afraid dims its signs and windows and turns its air cold; a hopeful one lights up. A banner names the zone and its mood as Clay arrives.
- **Levels:** defeating enemies earns experience; at a new level the action pauses for a choice of three perk cards. The **Character sheet** (pause menu) shows Clay's stats.
- **Places:** besides the precinct, the Paper Lantern bar (Neon Arcade) and Helix Sublevel Seven (late in the case, with its boss) have interiors; Interact at their doors.
- **Accusation:** once the case allows it, go to the tower outflow door in Canal Edge (the Sublevel Seven entrance; it opens late in the case); the prompt reads "name the killer". Press Interact to name the killer and the means, opportunity and motive. The epilogue follows (proven, unproven or wrong).

`--seed=TEXT` skips the title and plays a New Case rolled from any text you like.

## Saves

Two save files in the same folder, each written safely (a temporary file renamed into place):

- Windows: `%APPDATA%\Godot\app_userdata\Wraith Gate\`
- Linux and Steam Deck: `~/.local/share/godot/app_userdata/Wraith Gate/`

`wraith_gate_save.json` is yours: Back or F5, or Save in the pause menu. `wraith_gate_autosave.json` is the checkpoint: written when a case starts, when a new part of the case begins, at doors and between districts, never in a fight. Continue and "Load last save" open whichever is newer. When Clay goes down you choose: get back up from the checkpoint with at least half health, open your own save, or quit to the title. Starting a new case replaces the checkpoint as soon as the case begins; your own save of the old case stays until you save again, and it is reached from the downed screen ("Open the saved case file") or by deleting `wraith_gate_autosave.json`. Delete both files to start fresh. Steam Cloud does not sync them.

A save from a playtest build older than 21 December 2026 loads with its promises as never asked; if it was made after naming someone, the case file reads Unproven for the right name (or Wrong name) and the epilogue is not shown again.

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

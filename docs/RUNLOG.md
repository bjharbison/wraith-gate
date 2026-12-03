# Run log

One entry per scheduled run, appended at the bottom. Format:

```
## YYYY-MM-DD <Design|Build A|Build B>
- Item: <backlog id and title>
- Done: <what landed on main, with short commit hash; or the branch name if not merged and why>
- Decisions: <calls made and the reason>
- Tests: <checks passed / failed>, bot sweep result if run
- Next: <what the next run should pick up>
```

## 2026-12-02 Setup (interactive session)
- Done: design approved, backlog and run rules written, three scheduled tasks created.
- Next: Design run starts at M0-1.

## 2026-12-02 Build B
- Item: M0-7 Export presets, install guide, controller-first input audit at 1280x800 (no `[O]` item had a spec in `docs/specs/` yet, so the top `[O-free]` item in M0).
- Done: on main at 73412cb. `export_presets.cfg` (Windows Desktop + Linux, x86_64, PCK embedded, output under gitignored `build/`), `docs/INSTALL.md` (Windows, Linux, Steam Deck as a non-Steam game, controls, save paths), README controls updated, screenshot `docs/screenshots/hud-1280x800.png`.
- Input audit findings and fixes: D-pad did not move Clay (added); save and load had no controller path (Back now saves during play; Back while paused or down loads the last save, routed through `InputSetup.system_command`); HUD hint listed keyboard and pad together (now switches to pad names when a controller is connected, measured to fit 1280 wide).
- Decisions: Back doubles as the case-file button rather than putting saves on the D-pad, so the D-pad stays free for movement. Side effect: F5 no longer saves while paused (pause means Back loads; saving there would be ambiguous). PCK embedded in the executable so each zip holds one file. Windows `modify_resources` off (no rcedit in the workspace; icon comes later). `tools/` must stay in exports because `DemoPilot` is used by `main.gd`; the validator now checks that.
- Tests: 152 passed, 0 failed (+49 checks: controller coverage, D-pad, Back routing, HUD fit; static checks on presets and INSTALL.md). Exported both presets with the official 4.4.1 templates and smoke-tested the Linux build headless (300 frames, clean exit). Builds not committed. Screenshot at 1280x800 looked at: HUD readable, nothing clipped.
- Bot sweep: skipped, bot player (M0-5) does not exist yet.
- Note: no Design, Build A or Build C entries exist for today; the schedules were created today, so this looks like the first run to fire. `docs/specs/` does not exist yet.
- Next: Design run starts M0-1 (specs for M0-3 to M0-8). Build runs then take M0-3 once its spec lands; if still unspecced, there is no other `[O-free]` item left in M0, so a Build run would add test coverage.

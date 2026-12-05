# Playtest notes

Brian's notes from playing checkpoint builds. Newest first. The Design run turns each note into a backlog item, then marks it `-> BACKLOG`.

## 2026-12-04 (in chat, before CP1) -> BACKLOG (M1-13 combat part, spec `docs/specs/M1-13.md`; M2-11 hints)

Design run 2026-12-05 settled the open points: Story / Normal / Hard change damage taken (0.6 / 1.0 / 1.4), how many enemies attack at once (1 / 2 / 3) and telegraph length (+25% / 0 / -15%); enemy health, rewards and the map never change. Health steps cap at +200% (300 HP). Both live in the settings file and the pause menu. The bot runs two seeds on every level. Hints (M2-11) only point at what evidence in hand already supports.

- Difficulty setting: Story, Normal and Hard.
- A separate option to raise Clay's health, independent of difficulty.
- Context from the code today: nothing like this exists yet. Clay's damage taken already goes through `damage_taken_mult`, clamped to 0.25 to 2.0 wherever it applies; his max HP is a flat 100 in `CombatData.PLAYER`. The settings file holds only quality, reduced motion and text size.
- Brian's decisions (same day, in chat):
  - **Difficulty can be changed at any time** (pause menu), not locked at New Game.
  - **The health option goes in 50% steps** (+50%, +100%, ...). The cap is not decided.
  - **Story mode also makes detection easier, with hints** (for example on the Investigation Board and in interviews), not only combat. Those hints depend on M2 (board M2-6, interviews M2-7); the combat part can land earlier.
- Still open for the Design run: what each level changes in combat (damage taken, enemy aggression and attack tokens, telegraph length); the cap for the health steps; what a hint shows and when; where the setting is stored (changeable any time suggests the settings file, as quality is); how the bot sweep covers each level; and which milestone each part lands in (suggested: combat difficulty and health before CP1 if small, hints with M2).


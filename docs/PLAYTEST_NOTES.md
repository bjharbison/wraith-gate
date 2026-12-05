# Playtest notes

Brian's notes from playing checkpoint builds. Newest first. The Design run turns each note into a backlog item, then marks it `-> BACKLOG`.

## 2026-12-04 (in chat, before CP1)

- Difficulty setting: Story, Normal and Hard.
- A separate option to raise Clay's health, independent of difficulty.
- Context from the code today: nothing like this exists yet. Clay's damage taken already goes through `damage_taken_mult`, clamped to 0.25 to 2.0 wherever it applies; his max HP is a flat 100 in `CombatData.PLAYER`. The settings file holds only quality, reduced motion and text size.
- Open for the Design run to decide: what each level changes (damage taken, enemy aggression and attack tokens, telegraph length, checkpoints); whether difficulty belongs to the machine's settings or to the case's save; whether it can change mid-case; the health option's steps and cap; how the bot sweep covers each level; and which milestone it lands in (suggested: before CP1 if small, otherwise early M2).


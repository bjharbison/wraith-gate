# Rules for scheduled build runs

These runs are unattended. Nobody is watching. Never ask a question: take the most reasonable reading, write the call and the reason in `docs/RUNLOG.md`, and finish. The one exception is an action that cannot be undone and could reasonably go either way: prepare it, describe it in the report, and leave it for Brian.

## Start of every run

1. Clone `bjharbison/wraith-gate` (push access) and set `git config user.name "Claude"`, `user.email "noreply@anthropic.com"`.
2. Read, in order: `CLAUDE.md`, `docs/superpowers/specs/2026-12-02-v0.1-full-build-design.md`, `docs/BACKLOG.md`, the last 6 entries of `docs/RUNLOG.md`, `docs/PLAYTEST_NOTES.md`, then `docs/ARCHITECTURE.md` and `docs/3D_MIGRATION.md`.
3. Get Godot 4.4.1: download `Godot_v4.4.1-stable_linux.x86_64.zip` from `https://github.com/godotengine/godot/releases/download/4.4.1-stable/`, unzip outside the repo, export `GODOT_BIN`. Only GitHub is reachable from the shell; do not try other hosts, and do not try pip or npm installs.
4. `git fetch origin` and list remote branches. If an unmerged `run/*` branch exists, finishing or fixing it is the first job, ahead of any new item. Exception: a branch whose last commit is less than 3 hours old may belong to a run still in progress; leave it alone and pick a different item.
5. Run `bash tools/run_tests.sh`. If `main` is red, fixing `main` is the first job.

## Picking work

- Take the top item in `docs/BACKLOG.md` that is not done, not blocked, and matches the run's role: `[F]` for the Design run, `[O]` for Build runs. A Build run may only take an `[O]` item whose spec exists in `docs/specs/`. If none is ready, a Build run takes the top `[O-free]` item (needs no spec) in the earliest milestone that still has open items; if there is none, it adds test coverage for existing code and says so. It never jumps ahead to a later milestone.
- One item finished and tested beats three started. Stop starting new items when roughly two thirds of the session's budget is used.
- If an item proves much larger than written, split it in the backlog and do the first part.

## Doing work

- Branch `run/YYYYMMDD-<role>-<item-id>` from current `main`.
- Tests first for logic. Keep the hard boundaries in `CLAUDE.md` and the design's anti-goals.
- Visual work: render fixtures with `xvfb-run "$GODOT_BIN" --path . -- --screenshot=PATH [--fixture=...]` and look at the images. The cloud renderer is a software approximation: judge composition, readability and regressions, not final lighting or frame rate. Save run screenshots as `.jpg` (`--screenshot=PATH.jpg` writes quality 85); each is under 300 KB. A PNG only when transparency or exact pixels are the point: 8-bit and under 300 KB. A static check fails on any file in `docs/screenshots/` over 400 KB that is not listed in `tests/screenshots_grandfathered.txt`; that list only shrinks. The old PNGs were re-encoded as JPEGs under the same names on 2026-12-25 (Brian asked for a smaller project), so that list is empty and stays empty; where the run log names a `.png` here, look for the `.jpg`. `docs/.gdignore` keeps Godot out of `docs/`, so pictures there get no `.import` file; do not commit any. History is not rewritten.
- Assets: CC0 only, from GitHub repos reachable by `git clone` (known good: `KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0`, `KayKit-Game-Assets/KayKit-Space-Base-Bits-1.0`, `KayKit-Game-Assets/KayKit-Prototype-Bits-1.0`, `KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0`, `KenneyNL/Starter-Kit-City-Builder`, `KenneyNL/Starter-Kit-3D-Platformer`, `KenneyNL/Starter-Kit-FPS`), from `assets/inbox/`, or generated in code. Read each pack's license file before copying anything; copy only the files used; clone packs outside the repo. Record every pack in `assets/LICENSES.md`. Reference every asset through `assets/asset_table.gd`. Keep the repo under 400 MB; textures at most 2K. A new pack is added to story/text/credits.json in the same commit as assets/LICENSES.md, with its author in brackets after the pack name (a test enforces both).
- Text written for the game (dialogue, case files, quests) is original. General-audience content: stylized violence, nothing graphic.
- Do not weaken or delete a test to get green. If a test is wrong, fix it and explain in the run log.

## Finishing

- Green (`bash tools/run_tests.sh` passes, screenshots looked at): `git fetch origin main`, rebase the run branch on it, re-run tests, fast-forward `main`, push `main`, delete nothing.
- Not green: push the run branch, leave `main` alone, and write exactly what fails in the run log.
- Never force-push. Never delete or rewrite branches, tags or history. Never commit secrets, tokens or build outputs (exports go to releases, not git).
- Update `docs/BACKLOG.md` (mark done with date and commit, add newly found items in the right milestone) and append a `docs/RUNLOG.md` entry. These two files may be committed straight to `main` even when the code branch is not merged.
- An item that has failed in three runs: mark it `BLOCKED` with the reason and say so in the report.
- End commit messages with the attribution lines the session's system reminders specify.

## Checkpoint builds

When the last item of a milestone is done, the run that finishes it:
1. Downloads `Godot_v4.4.1-stable_export_templates.tpz` from the same GitHub release and installs the templates.
2. Exports Windows x86_64 and Linux x86_64 with the presets in `export_presets.cfg`, zips each, and smoke-tests the Linux build headless. Each zip holds the executable and LICENSES.md, written first with `"$GODOT_BIN" --headless --path . --script tools/build_licenses.gd -- --out=<build dir>/LICENSES.md` (one file, copied into both zips).
3. Publishes the build. Try a GitHub pre-release `v0.1-cpN` with both zips and `docs/INSTALL.md` (`gh release create`). Claude sessions are refused that (HTTP 403, seen 2026-12-05); then commit both zips, `INSTALL.md` and an updated `README.md` (build name, main commit, download links) to the `playtest-builds` branch, which never merges into main. Brian downloads from `https://github.com/bjharbison/wraith-gate/raw/playtest-builds/WraithGate-linux-x86_64.zip`. This is the one place build outputs are committed.
4. Tells Brian the checkpoint is ready and what to look for. Runs do not wait for him.

## Nightly bot sweep

Build B, once its item is done, runs the sweep twice and pastes both `SWEEP` lines in its run log entry.

1. `"$GODOT_BIN" --headless --path . -- --bot-sweep=10` (about two minutes). M2-9: the canon seed and ten New Case seeds, each a gated case run with `--bot-case`'s rules. This bot ignores every promise, so it is also the worst player: every quest deadline breaks and the case must still close.
2. `"$GODOT_BIN" --headless --path . -- --bot-sweep=10 --bot-quests` (about five to six minutes; 6:11 measured 2026-12-13 with the test suite running alongside). M3-13: the same eleven seeds with the bot keeping every promise on the slate.

A run that is not `done` is a finding: add it to the backlog with its BOT line. In the second sweep every `QUEST <seed> <id> broken at beat <n>` line is a finding too (a promise that could not be kept in play): add it to the backlog with the line. It does not fail the sweep.

## Report

SendUserMessage, under 120 words, phone-friendly: item worked, whether it reached `main`, one notable decision, what is next, and progress as "N of M backlog items done". Build B attaches one fresh screenshot with SendUserFile. Then a PushNotification with a one-line summary if that tool is available.

## Stop condition

**Held (Brian, 2026-12-25):** no release until he has played the CP4 build and his notes are dealt with (backlog M4-25, `docs/specs/M4-7.md` section 0). `[BRIAN]` items are his alone. Until his notes arrive, a run that finds no open item but M4-25 and M4-7 changes nothing: it does not invent polish or extra test coverage; it reports in one line that the release is waiting for his playtest, and ends.

When every item in `docs/BACKLOG.md` is done and section 2 of the design is fully met, the Design run publishes release `v0.1.0`, updates the project brief, calls `list_triggers`, turns off (`update_trigger` with `enabled=false`) every scheduled task whose name starts with "Wraith Gate —", and tells Brian. No run deletes a scheduled task.

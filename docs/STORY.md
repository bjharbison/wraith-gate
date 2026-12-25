# Story Director v2: how a case is built, proved and played

Written by the Design run, 2026-12-07 (backlog M2-1). Story content, voices and the fact vocabulary are in `docs/story/BIBLE.md`; this file is the machinery. Build specs for M2-4 to M2-9 and M2-11 hang from the contracts here.

## 1. The idea

**Truth before text, proof before play.** A case is a plain dictionary rolled from the seed. Before anyone sees it, a validator walks it with the same progress rules the game runs and proves it can be finished. Text is chosen afterwards, by facts. No model takes part in any of it.

```
seed ──> CaseGenerator.roll_truth ──> CaseGenerator.build ──> CaseValidator.validate ──> case (ok)
            CaseData tables              BeatSheet.cast          walks CaseState            │
                                                                                            v
                         StoryDirector.case + StoryDirector.state (CaseState) ── find_clue(id) ──> facts, beats
```

| File | Class | Job |
| --- | --- | --- |
| `story/case_data.gd` | `CaseData` | Every table the generator rolls from: suspects' records, methods and traces, first theories, keystones, places. No text. |
| `story/beat_sheet.gd` | `BeatSheet` | The 15 beats as data: unlock facts (with slots), what opens and closes, who is met, what is lost, quests, city effect. `open_at(n)`, `cast(truth)`. |
| `story/case_generator.gd` | `CaseGenerator` | `generate(seed, cast, site_counts, opts)`: rolls a truth, casts it into beats and clues, validates, re-rolls on a sub-seed if refused. |
| `story/case_state.gd` | `CaseState` | The player's progress: beat, known facts, found clues, accused. The one set of progress rules. |
| `story/case_validator.gd` | `CaseValidator` | The seven mystery rules and the shape checks, by walking `CaseState`. |
| `story/story_director.gd` | `StoryDirector` (autoload `Story`) | Holds `case` and `state` for generation 2 on the region; `find_clue(id)` is the only way a clue is found in play. |

All five story files are pure simulation: no autoload, no `Region`, no `WorldGrid`, no vectors (a static test enforces it). A case is JSON-safe, and the Canon Case is frozen as `story/canon_case.json` (M2-3, section 10) and read back; `CaseGenerator.thaw` turns the floats JSON hands back into whole numbers again, and readers still cast with `int()`.

## 2. The case dictionary

```
{
  "version": 2, "seed": "HELIX-ALPHA-2049", "mode": "canon" | "new", "attempt": 0,
  "truth": {culprit, motive, method, tod_true, tod_reported, accomplice ("" = none), keystone,
            keystone_holder, first_theory, second_theory},
  "truth_facts": ["truth:culprit:lin", ...],          # never revealed by a clue
  "beats": [15 x {n, id, name, unlock: [fact], opens, closes, meets, loses, quests, city}],
  "clues": [ {id, beat, kind, source, zone, place, site, requires: [fact], reveals: [fact],
              required, role, fallback} ],
  "facts": [every fact some clue reveals, sorted],
  "accusation": {
    "opens_on": [fact],                               # the decisive trace
    "pillars": {"means": [fact, fact], "opportunity": [fact, fact], "motive": [fact]},
    "links": {"means": clue id, "opportunity": clue id, "motive": clue id},
    "clears": {innocent id: fact}
  },
  "ok": true, "errors": []
}
```

**A clue** is the unit of discovery. Finding it reveals all its facts at once.

| Key | Meaning |
| --- | --- |
| `id` | `c_<name>`; stable across cases (`c_scene_trace`, `c_catch_keystone`), so dialogue and save data can name it |
| `beat` | the earliest beat it can be found in |
| `kind` | one of the five evidence kinds |
| `source` | how it is found: `talk:<person>` (a conversation), `interview:<person>` (a lie caught by presenting evidence), `site` (a seeded evidence site), `record` (a thing examined at a landmark), `board` (a step on the Investigation Board) |
| `zone` | the zone or interior it is found in; it must be open at the current beat |
| `place` | a landmark id in that zone, or `""` (a seeded site, or an interior with no layout yet: found at that interior's door) |
| `site` | for `site` clues, the index into the zone layout's `evidence_sites`; otherwise -1 |
| `requires` | facts that must be known first (an interview requires the fact that contradicts the lie) |
| `required` | true if the accusation or a beat unlock depends on it |
| `role` | what it is for: `means`, `opportunity`, `motive`, `clears:<id>`, `herring:<id>` or `""` |
| `fallback` | landmark where the same facts sit as a record if the side character in `source` is gone; `""` otherwise |

A requirement is met by the fact itself or by any known fact below it: `clears:kade` is met by `clears:kade:gate_camera` (`CaseState.knows`).

**The Canon Case has 38 clues** (generated, not hand-listed: `CaseGenerator.generate("HELIX-ALPHA-2049", ...)`). A New Case has 37 to 41.

## 3. How a truth is rolled

In this order, each from a list already filtered to what the tables allow, so a rolled truth is valid by construction (300 seeds in the tests, no re-rolls):

1. culprit (five), 2. motive (the culprit's two), 3. keystone (those that can shield this culprit and leave at least one pair of theories), 4. method (the culprit's, limited by the keystone if it needs an override), 5. the pair of leading theories, 6. time-of-death window (three), 7. accomplice (half the cases; never the culprit, the first theory or Varga).

Streams: `hash("<seed>::case::v2::<attempt>")`, one per attempt, used for the truth and then the evidence sites. The case never draws from the story stream (`<seed>::story::v2`), so it cannot move an enemy or a pickup.

**Canon** is not searched for: `mode == "canon"` (or the canon seed) takes the truth from the `canon` block of `story/data/cast.json`. Only its evidence sites come from the stream. In play the Canon Case is not built at all: it is read from the frozen file (section 10).

**Re-roll.** A case the validator refuses is rolled again on attempt + 1, up to `CaseData.MAX_ATTEMPTS` (32). The result carries `attempt`. After the last attempt `ok` is false and `errors` says why; the director logs an error and the caller must not start the case.

## 4. How a truth becomes fifteen beats

One sheet for every case (bible section 6 with the names taken out). What changes with the truth is who fills each part.

| Beat | Unlocks on | Clues that arrive | What it does |
| --- | --- | --- | --- |
| 1 Opening Image | nothing | the call | opens the precinct and the Row |
| 2 Theme Stated | the call | the evidence kit | |
| 3 Set-Up | the kit | the Captain's line; Castellan's reported time of death (her lie) | |
| 4 Catalyst | reported time, the Captain's line | the early trace of the method; Kade, Lin and Rhee each lie | opens the Plaza |
| 5 Debate | the trace and the three lies | Voss's calendar | |
| 6 Break into Two | the calendar | a sighting of the **first theory** | opens the Arcade and the Lantern |
| 7 B Story | the sighting | Okafor lies | |
| 8 Fun and Games | Okafor's lie | the first theory's herring and the interview that catches their lie; clearing links for the innocents who are never a theory; optional colour (shuttle camera, the 01:38 argument, the wiped camera, the method's second trace) | |
| 9 Midpoint | herring and caught lie | the **first theory is cleared**; the courier case (the culprit's motive document, read as Helix's secret); the **second theory's** herring; gate residue | opens the Stacks; the first Gate |
| 10 Bad Guys Close In | first theory cleared, motive document, second herring | the story is printed; the second theory's means and motive; if the keystone is not Castellan's, her lie breaks here and gives the true time of death | |
| 11 All Is Lost | the printed story | Varga's report | **closes the Plaza; Varga is out** |
| 12 Dark Night | Varga's secret | the board step: something does not fit | |
| 13 Break into Three | the board step | the keystone's record; the **keystone lie is caught**; the second theory is cleared; the culprit's gap | opens the canal |
| 14 Finale | keystone caught, true time, the gap, second theory cleared | the decisive trace and the culprit's means, in Sublevel Seven; the accomplice's act if there is one | opens Sublevel Seven; the accusation |
| 15 Final Image | an accusation, right or wrong | the routing code | the hook |

`BeatSheet.open_at(n)` is the list of zones and interiors Clay may be in at beat n. It is a pure function of the beat number, and a test holds it equal to the region's gates and doors at every beat.

## 5. Progress: `CaseState`

```
var beat := 1          var known := {}  # fact -> true
var found := {}        var accused := ""
signal beat_changed(beat)   signal fact_revealed(fact)

knows(requirement) / knows_all(requirements)
available(case) -> [clue]            # beat reached, zone open now, requirements known, not found
find(case, clue_id) -> bool          # learn its facts
can_advance(case) / advance(case)    # one beat per call, only when the next beat's unlock is known
can_accuse(case)                     # beat 14, decisive trace found, nobody accused yet
accuse(case, suspect) -> {suspect, correct, supported}   # permanent; {} if not open
deduce(case) -> {suspect: {means, opportunity, motive, cleared}}   # from known facts only
viable(case) -> [suspect]            # all three pillars supported
to_save() -> {beat, facts, found, accused}      apply_save(case, data)
```

- **Beats advance by themselves.** `StoryDirector.find_clue(id)` finds the clue and then advances while the next unlock is known. Nothing else moves a beat.
- **The accusation opens on a fact about the method** (the decisive trace), so opening it says nothing about who. A wrong name is allowed, recorded, and permanent; the case still reaches beat 15.
- **`deduce` never reads the truth.** Means: a trace of some method is known and so is the suspect's access to that method. Opportunity: a time of death (reported or true) and where the record puts them are known, and no clearing fact is. Motive: a motive document names them. So at beat 10 of the Canon Case `viable` is `[kade]` (the second theory, under the reported time), at 13 nobody, at 14 `[lin]`. The board's theory check and the Story-mode hints read this and nothing else.
- **Save.** `to_save()` maps onto the save's `story` keys that already exist: `beat`, `facts`, `accused`, and found clue ids in `collected`. Load order stays "regenerate from the seed, then overlay": the case is rebuilt from the seed and `apply_save` drops anything it does not recognise. M2-5 makes the director's `to_save` carry it.

## 6. Proof: `CaseValidator`

`validate(case, cast) -> {ok, errors}`. Every error starts with its rule.

| Rule | Checked by |
| --- | --- |
| shape | truth slots allowed by the cast file and the tables; 15 beats; clue ids unique; kinds and sources known; each clue's zone open at its beat and its place inside its zone; seeded clues on distinct sites; at least 4 evidence kinds; a dimensional clue reveals a `gate:` fact; no clue reveals a `truth:` fact; fallbacks open; the eager walk finds every clue |
| R1 culprit met before the Midpoint | the earliest clue whose source is the culprit is before beat 9 |
| R2 everything the Finale needs is obtainable with no optional step | an eager walk over **required clues only** reaches the accusation with all nine accusation facts and then beat 15; a required clue from a side character has a fallback |
| R3 every herring is explained | each `herring:<id>` has a reachable `herring_explained:<id>`; what clears a suspect is a different kind of evidence from what accused them; no herring points at the culprit |
| R4 the Midpoint clears the first theory | the eager walk learns the clearing fact at beat 9 exactly |
| R5 All Is Lost costs something, never the case | beat 11 names a loss that is not a suspect; the **lazy walk** still gets every accusation fact |
| R6 beats cannot unlock out of order | for each beat, the latest of the earliest beats its unlock facts can be revealed in is the beat before it |
| R7 exactly one suspect has all three pillars | with every fact known `viable` is the culprit alone; nothing clears the culprit; something clears every innocent |

**Two walks.** The eager player finds everything available and advances when possible. The lazy player finds, at each beat, only what unlocks the next beat, and goes back for the rest from the Finale. The Plaza closes at beat 11 and never reopens, so the lazy walk is what proves no clue the case needs can be stranded there. Each rule has a test that breaks a valid case one way and looks for that rule's error.

## 7. What the rest of M2 builds on this

| Item | Uses | Adds |
| --- | --- | --- |
| M2-5 evidence v2 | `case["clues"]` with source `site` and `record` | world points for them (site index -> cell, landmark -> cell, interior without a layout -> its door), examine view, `Story.to_save` / `apply_save` carrying `CaseState`, the old three pickups retired on generation 2 |
| M2-4 dialogue | clues with source `talk:<person>`; `Dialogue` and the sixteen files of section 9 (M2-2, on main) | the session, templates, `for_person`, people in the world and the screen; a line's effect `find:<clue id>` calls `find_clue`; a template conversation when the authored file does not give the clue |
| M2-7 interviews | clues with source `interview:<person>`, their `requires` | "present evidence": presenting a clue that reveals a required fact finds the interview clue; `lie_caught` |
| M2-6 board | `found`, `deduce`, `viable`, clues with source `board` | the board UI, links, the theory check, `story.board` in the save |
| M2-11 hints (done 2026-12-09) | `deduce`, `BoardLogic.can_link` / `link_holds`, `Interview.contradicting` | `CaseHints` (pure; never the truth): the link nudge, the weak pillar after three failed checks in a row, the interview mark; shown on Story only |
| M2-8 accusation and gating (done 2026-12-09) | `beat_changed`, `BeatSheet` (`opens`, `closes`, `loses`, `city`), `can_accuse`, `accuse` | `BeatGate.sync` (`Region.apply_beat`) on every beat in plain play, `BeatGate.run_pending` (city effect once per beat, `Story.flags`), the beat card, `CaseFlow` (offer lists and links from known facts; only `outcome` reads the truth), `Story.accuse` / `is_gone` / `is_case_closed`, the accusation screen, the named answer, the epilogue (since M4-14 after the Warden: see below); three outcomes (proven, unproven, wrong) |
| M2-9 bot v2 | `available`, `find_clue`, `can_accuse` | a planner that plays the whole case; the Canon Case end-to-end test |

**M2-5 is done (2026-12-08).** The three old street pickups are gone on generation 2: `StoryDirector.generate` still draws the version 1 roll on the story stream (so enemy placement per seed is what CP1 shipped) and throws its entries away. The shared pieces the rest of M2 builds on: `CaseWorld` (`story/case_world.gd`: `point`, `place_cell`, `points`, `try_find`, `is_calm`, `interact_point`), `CaseText` (`story/case_text.gd`), `CasePanel` (`ui/case_panel.gd`), `main.story_screen`, `main.story_command`, `BotRunner.story_command` and the replay's `story` list (version 3), and `Story.to_save` / `apply_save` carrying `CaseState` and `Story.board`. Every source is an examine point until its own item replaces its arm of `main._open_point`; the bot grants clues that are off the street until M2-9.

**M2-4 is done (2026-12-08).** Talk clues are found by talking. `Dialogue.for_person` picks the authored file or a `DialogueTemplates` conversation (whole authored lines, then the clue's text as a notebook line and `find:<clue id>`); `DialogueSession` plays it and returns effects; `DialogueScreen` (`ui/dialogue_screen.gd`, on `CasePanel`, docked at the foot of the screen) sends them to `main.story_command`, which now also knows `trust` and `quest` (`StoryDirector.apply_command`, the same function `BotRunner` uses on a replay). `CasePeople.where` stands each person at their first available talk or interview clue's place, else where their last found clue was while that zone is open; the lost ally and the accused have no row. `CaseWorld.people_rows` / `person_in_reach` / `talk_row` place them and answer Interact, which now asks examine points (`CaseWorld.EXAMINE_SOURCES`, every source but `talk`), then people, then doors. `PeopleView` draws them (three `char.npc_*` roles, no ring, bar or telegraph; a handset for a phone row). Trust (-3..3) and `quests_started` live on the director and in the save (`story.interviews`, `story.flags.quests_started`). The bot does not talk yet (it still finds talk clues through `find` at their point; M2-9).

**M2-7 is done (2026-12-08).** Interview clues are found by presenting evidence. `Interview` (`story/interview.gd`, pure) says which lies of a person are open (`open_clues`), what Clay can put on the table (`holdings`: found site, record and talk clues, newest beat first), which held clues break an open lie now (`contradicting`, what M2-11 calls) and what a presentation does (`judge`: `caught`, `deflect` or `nothing`). `Story.present(person, clue_id, space, pos)` applies it: a catch goes through `CaseWorld.try_find`, so it ends in `find_clue`, which sets `interviews[person].caught` and emits `lie_caught` (nothing else emits it); a wrong clue costs one trust the first time it is shown to that person. `present` is a story command in `main.story_command` and `BotRunner.story_command`, recorded in replays. `DialogueScreen` adds "Present evidence..." to every choice list while the person has an open lie, ends an otherwise choiceless conversation on "Present evidence..." / "Leave", lists holdings (eight rows, scrolling), plays the file's `caught` node (else `InterviewTemplates`) and toasts "Lie caught: <name>". Interview clues are no longer examine points (`CaseWorld.EXAMINE_SOURCES` is `site`, `record`, `board`). The bot still finds them through `find` (M2-9).

**M2-6 is done (2026-12-09).** The Investigation Board. `BoardLogic` (`story/board_logic.gd`, pure) decides everything: `subjects` (suspects, methods and `tod` a clue's facts name), `bears_on` (the groups Means, Opportunity, Motive, Clears, Other a clue sits in on a suspect's page, by fact kind only), `page` (found clues per page: the case page for clues about no suspect, one page per suspect, the theory page), links (`toggle_link`, `link_holds` = the two clues share a subject, `linkable_pairs`, `weak_links`), and the theory (`set_theory`, `check_theory` from `CaseState.deduce` and the clues offered: each pillar `holds`, `unsupported`, `wrong_clue` or `empty`; never the truth). `Story.board_command` is the board's one writer (`link`, `theory`; a check that does not hold adds one to `board.failed`; `last_check` keeps the latest result, unsaved). Both are story commands in `main.story_command` and `BotRunner.story_command`, recorded in replays. **The desk rule:** `CaseWorld.run_theory` runs the `theory` command and, when a check ran, asks `find` for the board clue, which `try_find` gives only at beat 12 within reach of Clay's desk; so any check at the desk during Dark Night finds `c_does_not_fit` and the beat turns to 13. The desk's point now opens the board ("review the case"). `BoardScreen` (`ui/board_screen.gd`) shows it on its own `CasePanel`: Tab / R3 or the pause menu row, refused while an enemy has aggro. The bot issues no board command until M2-9 (it still grants `c_does_not_fit`).

**M2-11 is done (2026-12-09).** Story-mode detection hints. `CaseHints` (`story/case_hints.gd`, pure, and by static check it never contains the word truth, an RNG or an autoload) is asked by the two screens, which are told whether hints are on (`main.hints_on()` = `CaseHints.enabled(difficulty)`, the `hints` flag in `CombatData.DIFFICULTY`, Story only): `link_nudge` marks two cards on the board page shown that share a subject and are not linked (the first pair in the order shown), with the line "Two of these belong in the same sentence."; after three failed checks in a row on one suspect, `weak_pillar` names the first of cleared, opportunity, means, motive that `deduce` does not support, as one fixed line under the verdicts; while evidence in hand contradicts an open lie of the person Clay is talking to (`contradicted_lines` = `Interview.contradicting`), their line carries the ring and "That is not what the file says." (it never says by what, so no clue row is marked). `board.failed` now counts checks in a row: a check that holds, or one on another suspect, starts it again (a theory with nobody runs no check and changes nothing). Hints touch no state, replay or bot: the Story canon walk keeps its hash.

**The Finale in order (M4-14).** The story's state is unchanged: beat 15 still unlocks on `standing:accusation_made`, and `is_case_closed()` means what it meant. Main orders the presentation with `CaseFlow.finale_stage(case_closed, epilogue_seen, boss_defeated)` (`""`, `"aperture"`, `"epilogue"`, `"done"`; a world with no Warden counts as defeated) and `CaseFlow.finale_due(stage, flags, hold_ticks)`. While the Warden stands, the named answer is followed by the page "The Aperture Answers" from `story/text/finale.json` (the same for every outcome; it names nobody), beat 15's card is held back, and the HUD's case line reads `objective_open`. Closing the page sets `Story.flags["aperture_page_seen"]`, so it is read once per save. The epilogue opens `CaseFlow.EPILOGUE_HOLD_TICKS` (150) physics ticks after `boss_ended(id, true)`, or at once when the Warden was already down at the accusation or on a load; beat 15's card follows the epilogue when it was held. The bot sees none of it (every branch holds `_bot == null`, and no file under `tools/` names the flag): only the two Warden toasts' wording reaches a watched bot.

**The case file (M4-11).** When the epilogue page closes, one more page opens: "Case file". `CaseFile` (`story/case_file.gd`, pure; by static check it never contains the word truth or an RNG) works out every row from plain dictionaries (`rows(case, story_save, quest_slate, cast, more)`): the verdict line for the outcome the accusation stored (never worked out again) and the person named; evidence found and lies caught ("N of M", interview clues are the lies); promises kept and broken on the slate, and who left (`fates`); streets put down of the whole finite roster and the zones lost (`more`, filled by main from `CombatSystem.roster_tally` and the city); level and difficulty; the case code (the seed, or "Canon Case") and a line saying who gets the same case. A wrong name shows "Wrong name" and the accused, and nothing about who did it. The page has two choices, Keep walking and Title screen (which saves first); B keeps walking. Closing it sets `flags.case_file_seen`, the only state it writes, so it shows once; a save already past its epilogue shows it once when loaded. Afterwards it is a third Notebook page, File, which exists only while the case is closed. The bot never sees it; no hash moved.

**M2-9 is done (2026-12-10).** The bot plays the case: it walks to each available required clue (nearest route, across doors), finds talk and examine clues with `find`, catches a lie with `present` (the first found clue that reveals a fact the lie requires), pins a theory at Clay's desk for the board clue (`CaseWorld.run_theory`), and once the accusation is open with nothing required left names the one suspect `CaseState.viable` supports, with `CaseFlow.best_links`. It reads `required`, `requires`, `source` and what the player knows, never the truth (static check). The Canon Case closes proven on Lin in 10405 ticks; the New Case seeds tried all close proven on their culprit. `grant` is gone. Spec: `docs/specs/M2-9.md`, "As built".

### Interviews

A lie breaks when every fact its interview clue `requires` is known and the clue Clay presents reveals one of them (prefix rule). Half the evidence gets a deflection. A wrong presentation never locks anything; trust gates optional lines only. Catching a lie gives no trust. The `interview:<person>` row of `story.interviews` is `{"trust", "presented", "caught"}`; `caught` is derived from the found clues on load, and a row that holds nothing but `caught` is not written (so a run that never talks keeps its state hash).

## 8. Rules for anyone changing the case

1. A new fact id, place or person goes into the bible first, then `CaseData`. The static test fails otherwise.
2. A new clue goes into `CaseGenerator.build` with a beat, a zone that is open at that beat and, if required and sourced from a side character, a fallback. Run the 300-seed test.
3. Never make the accusation's opening or a beat unlock depend on something only an optional clue reveals.
4. Never put a required clue in the Plaza unless a beat unlock at or before beat 11 needs it. The lazy walk will say so.
5. Changing what a seed produces is a generation change: bump `CaseData.CASE_VERSION` (it is in the stream name) and say so in the run log. The Canon Case is frozen separately (section 10): a change to the tables or to `build` does not move it, and a `CASE_VERSION` bump makes the frozen file stale until it is frozen again on purpose.
6. Slots in fact templates are for ids. Text for the player is never assembled from them (bible section 9, rule 1).

## 9. Dialogue files (M2-2)

`story/dialogue/<person>.json`, one per person, checked by `Dialogue.check` (`story/dialogue.gd`, pure like the case files). The schema, the session and the screen are specified in `docs/specs/M2-4.md`; this section is what a writer needs.

```
{ "person": "<cast id>", "version": 1,
  "entries": [ {"when": [cond], "node": "<id>"} ],            # first whose conditions all hold starts the talk
  "nodes": { "<id>": { "lines": [ {"who", "text", "when"} ],  # shown in order, one per press
                       "effects": [effect],                    # fire after the last line
                       "choices": [ {"text", "when", "effects", "goto"} ],   # at most 4
                       "goto": "<id>" } },                     # followed when no choice is listed
  "idle": [ {"when": [cond], "text": "..."} ],                # when no entry holds; the last one has no condition
  "interview": { "<interview clue id>": {"caught": "<node id>", "deflect": [1 to 6 lines], "prompt": "..."} } }
```

| Condition | Holds when |
| --- | --- |
| `fact:<requirement>` | the player knows it (prefix rule). Never `truth:` |
| `found:<clue id>` / `can_find:<clue id>` | the clue is found / can be found now |
| `clue:<clue id>:<fact>` | **this case's** clue with that id reveals that fact (prefix rule) |
| `after:<n>` / `before:<n>` | beat >= n / beat < n |
| `guilty` / `innocent` | the file's own person is, or is not, the culprit |
| `caught` | this person's lie has been caught |
| `trust:<n>` | this person's trust is at least n (-3 to 3) |
| `accused` | someone has been named |
| `mark:<id>` | that mark has been set (M3-2; section 11) |
| `at:home` / `at:work` / `at:haunt` | the person is met in that slot of their routine (M3-2; filled since M3-4 by `main.person_slot`) |
| `at:off` | the person is met away from work, in the `home` or the `haunt` slot (M4-23). A condition only: the context never carries it |
| `mood:afraid` / `mood:hopeful` | the zone the person is in is frightened, or hopeful (M3-2; filled since M3-4 by `main.person_mood` from `City.mood_of`) |

A leading `!` negates. Effects: `find:<clue id>`, `trust:+n` / `trust:-n` (1 to 3), `quest:<id>`, `mark:<id>` (M3-2). Text: whole lines of at most 240 characters; the only slots are `{name:<cast id>}` and `{time:<hhmm>}`.

**What is on main.** Nineteen files since M3-1b (2026-12-11), which added `pim`, `dragan` and `ruk` with the New Case clues they hold and gave every New Case casting of a talk or interview clue its own authored entry (below, "New Case dialogue"). From M2-2: the six core characters (`varga`, `kade`, `lin`, `okafor`, `rhee`, `castellan`) across every beat they can be talked to, and the ten side characters who hold a `talk:` clue of the Canon Case (`greaves`, `brandt`, `seo`, `ansah`, `auberon`, `finch`, `moreau`, `marchetti`, `marsh`, `tam`) with that clue, their want and a line for afterwards. All 20 `talk:` clues and both `interview:` clues of the Canon Case are authored. M3-2 (2026-12-12) grew the fourteen side files into trees and added `amparo`: section 11.

**Rules the tests hold** (`test_dialogue_files_sound`, `test_canon_case_talked_through`, `test_canon_case_talked_late`, `test_canon_lines_stay_out_of_other_cases`, `test_named_nodes_have_both_variants`):

1. **The clue is on the forced path.** The entry node for `can_find:<clue>` carries `find:<clue>` in its own `effects` (or reaches it by plain `goto` before any choice). `Dialogue.gives(file, ctx, clue_id)` is that test, and `for_person` falls to a template when it is false. Choices are for colour, trust and wants; no clue sits behind one. A person holding two clues gives them in two conversations, the required one first.
2. **A line written for one casting of a clue says so.** The same clue id reveals different facts in different cases (`c_first_sighting` is Okafor at about two, or a second person after two). The entry carries `clue:<id>:<fact>` for the fact its text states (`seo.json`: `clue:c_first_sighting:seen:okafor`). In a case where the clue says something else that entry does not hold, and the entry written for that casting does (`seo.json`: `clue:c_first_sighting:seen:lin` starts `saw_the_doctor`). A clue whose facts never change (the call, the four standing lies, the reported time of death) needs no guard. Since M3-1b every casting has its entry: across the 100 combinations of the tables no conversation that gives a clue is a template (`test_new_case_dialogue_is_authored`).
3. **Guilt is read only in `named`.** Each suspect's file has a node `named`: what they say when Clay names them, every line tagged `guilty` or `innocent`, no effects, no choices. No other node, entry or choice reads `guilty` / `innocent`, so nothing heard before the accusation depends on who did it, and a second playthrough cannot learn the culprit from a changed line. `named` is not reached from any entry: M2-8's accusation screen plays it (`DialogueSession.play_node`) when the file has one.
4. **No time of day in the present tense.** Rhee's lie is "I learned at six", so no line says what time it is now.
5. **Notes state what was said, not what it means.** A `note` line is Clay's notebook: who said what, where the record is. The deduction is the player's.
6. **Nothing strands.** Every file has an entry or an idle line at every beat (the last idle line has no condition), every node with choices lists at least one without a condition, and every node is reachable.
7. **Voices do not blur** (bible section 9, rule 2): no line longer than 40 characters is spoken by two people.

**Interviews.** `okafor.json` carries `c_catch_first`; `castellan.json` carries `c_catch_keystone` and `c_catch_castellan` (the same node: her lie breaks on the same note whichever beat it breaks at). The caught node never states the true time of death (it differs by case; the clue's own text carries it) and ends in a choice that moves trust and nothing else. M3-1b added the five a New Case can need: `lin.json` and `rhee.json` carry `c_catch_first` (the late shuttle; the 02:08 call), and `kade.json`, `rhee.json` and `okafor.json` carry `c_catch_keystone` (the wiped footage; the token that was never lost; the bought hour). Seven lies in all (eight interview clues: Castellan's breaks under two ids), each with a prompt and three deflections or more (`test_new_case_interviews_are_authored`).

### New Case dialogue (M3-1b)

Every casting of a talk clue the tables can produce is spoken from an authored entry: Seo on Lin off the late shuttle, Marchetti on the board car at the gate, Finch's shuttle log, Marsh on the call Kade made, Dragan's car on Quay Road, Ruk Tanaka's token for sale, Ansah and Pim clearing Lin and Okafor (as a second theory, and as an innocent who was never one), Auberon on the van that went without Castellan, Marchetti's calendar page and garage log, Moreau on whose envelope it was. Rules on top of 1 to 7, held by `test_new_case_dialogue_is_authored`:

8. **The conversation agrees with the clue's row in `clues.json`** (entries written for a New Case; a node the Canon Case also plays is held to the Canon text by rule 3 of section 10). Every clock time in the clue's facts is said; every suspect its facts are about is named; the last line is Clay's notebook line and names who said it. A clock time said in the conversation is one of the clue's facts, a suspect's standing claim, or in this case's text for the clue (for an interview, also in the text of the clue that reveals what it requires). So a conversation and the evidence list never disagree about an hour.
9. **Nobody is assumed to have been met.** A side character's entry introduces them unless an earlier required clue of theirs is certain; where an earlier meeting is only possible, the first line has two variants on `found:` or `clue:` (Marsh, Marchetti, Moreau).
10. **A caught lie leaves a mark on the rest of the file.** Lines that restate a lie are tagged `!caught`, with a `caught` variant beside them (Lin on the 01:38 argument, Rhee's "Thursday", Kade's stonewall). In the Canon Case none of these three is ever caught, so nothing there changed.
11. **Okafor only speaks as her courier once `secret:okafor` is known.** In a case where the bar camera clears him before anyone has caught his lie, he goes on performing.

### The second theory answers back (M3-12)

At the Midpoint a second herring puts someone at the top of the board. That person has a node of their own for it, entered on the herring fact while the theory stands:

| Herring | Person | Node | Where and when it can be heard |
| --- | --- | --- | --- |
| `herring:kade:badge_0205` | Kade | `cornered` (M2-2, the Canon Case's; no mark, repeats) | plaza gate, beats 9 and 10 |
| `herring:kade:token_custody` | Kade | `the_book` | plaza gate, beats 9 and 10 |
| `herring:lin:lattice_key_log` | Lin | `the_reader` | Helix Tower, beats 9 and 10 |
| `herring:rhee:board_token_reader` | Rhee | `the_plate` | plaza gate, beats 9 and 10 |
| `herring:rhee:car_on_quay` | Rhee | `the_car` | plaza gate, beats 9 and 10 |
| `herring:okafor:token_fenced` | Okafor | `the_token` | his booth, beats 9 to 13 |
| `herring:castellan:van_on_shuttle_lane` | Castellan | `the_van` | the morgue, beats 9 to 13 |

The Plaza shuts at beat 11, so four of them have two beats. Rules, held by `test_second_theory_answers_back`:

17. **The entry is `after:9`, the herring fact, `!fact:herring_explained:<id>` and `!mark:cornered_<id>`.** The node sets `cornered_<id>`, so it is said once and the rest of the file (the hub, the other topics) comes back; it is never said to someone the record has already cleared. In Okafor's file it sits after the promise entries, so a step with a deadline is heard first.
18. **It gives no clue, starts nothing and reads no guilt.** A herring never points at the culprit, so the speaker did not do it, but they can be the accomplice: no line says they did nothing else that night. What they offer about the herring is the explanation the clearing record proves at beat 13, said as their own unproved word (Lin: the reader keeps a key, not an hour; Rhee: a seal need not be applied by the name on the token; Okafor: a token that opened doors would not be for sale at Ruk's prices; Castellan: not her hands on the wheel; Kade: he signed for a report, and answered an alarm).
19. **No hour that is not already in the file**: every clock time said is in the text of a required clue of beat 9 or earlier.
20. **`caught` variants only where the lie can be caught while the node plays.** That is Castellan alone (her lie breaks at beat 10 when the keystone is not hers): `the_van` has a `!caught` and a `caught` line. The others can only be second theories in cases where nothing catches their lie before the Finale; the test proves it over the 100 combinations and will ask for the variant if the tables ever change that. Lin concedes the timetable in `the_reader`, so her one line elsewhere that restates it (`argument`) has a third variant on `mark:cornered_lin`.
21. Trust may move on a choice inside the node, since the mark makes it a thing said once.

**`Dialogue.for_person` asks about every clue held** (M3-1b). A person can hold an optional clue from an earlier beat and a required one from a later beat at once (Ansah: the 01:38 argument and Lin's clearing link). The file is used when it gives any clue the person holds, in the file's entry order; the template is for a person none of whose held clues the file gives. Before this the first held clue in case order decided, and an authored required clue could fall to a template behind an optional one.

## 10. The frozen Canon Case and the authored text (M2-3)

### The freeze

`story/canon_case.json` is the case dictionary `CaseGenerator.generate` built for the canon seed on 2026-12-09, written by `tools/freeze_canon.gd`. From then on `generate` does not build the Canon Case: for the canon seed in canon mode it returns `CaseGenerator.frozen(cast, site_counts)`. So the 38 clue ids the Canon text and dialogue were written against cannot move when M3-1 widens the tables for New Cases.

`frozen` returns `{}`, and `generate` then builds the case from the tables as before, when the file is missing or not JSON, is not the canon seed's or not `mode: canon`, carries another `version` than `CaseData.CASE_VERSION`, carries a truth other than the cast file's `canon` block, names an evidence site index a zone's layout no longer has, or no longer passes `CaseValidator.validate`. That fallback keeps the game playable; `test_canon_case_frozen` fails in the same situation, so a stale file is seen by the next run and never ships.

- `opts["fresh"] = true` builds the Canon Case from the tables even though it is frozen (the freeze tool; the drift note in the test). `opts["truth"]`, `opts["check"]` and any other seed are never answered from the file.
- **Re-freezing is deliberate.** Run `"$GODOT_BIN" --headless --path . --script tools/freeze_canon.gd`, read the diff of the JSON, and say why in the run log. If a clue id appears or disappears, the Canon text (`canon_clues.json`), the dialogue files and the journal change in the same commit; the tests name what is missing.
- When the generator drifts from the frozen file the suite prints a `NOTE` and stays green: that is the freeze working.
- Only `CaseGenerator` and the freeze tool name the file (static check). Everything else gets the case from `Story.case`.

### The text tables

All under `story/text/`, all read through `CaseText` (pure; cached per path; every reader takes an optional path for tests). Text is chosen by the case's mode, a clue id, a beat id or the player's own accusation. No reader looks at the truth block.

| File | Reader | Shape | Used by |
| --- | --- | --- | --- |
| `canon_clues.json` | `CaseText.clue(case, c, cast)` | `{clue id: {title, body}}`, one per clue of the Canon Case | examine view, evidence list, board, accusation rows |
| `clues.json` (M3-1, 2026-12-10) | the same, for New Cases | `{clue id: {"<fact>": {title, body}, "default": {...}}}`: 44 clue ids, 118 rows, one for every casting of a clue the tables can produce | the same |
| `beats.json` | `CaseText.beat(beat_id)` | `{beat id: {title, card, objective}}`, every case | beat card and HUD objective (M2-8) |
| `epilogues.json` | `CaseText.epilogue(outcome, case, accused)` | `{proven, unproven, wrong}` for any case; `canon: {proven, unproven, wrong, "wrong:<suspect>"}`; `new: {"<outcome>:<suspect>"}`, fifteen pages (M3-1b) | the epilogue panel (M2-8) |
| `hints.json` | `CaseText.hint(key)` | `{key: line}`, seven lines | Story-mode hints (M2-11) |
| `city.json` (M3-15) | `CaseText.city_line(zone, look)` | `{"version": 1, "lines": {zone id: {afraid, hopeful, fallen}}}`, fifteen lines; the steady look, a room and an unknown key give `""` | the zone banner under the zone's name (`Hud.banner`) |
| `finale.json` (M4-14) | `CaseText.finale(key)`, `CaseText.finale_line(key)` | `{"aperture": {tag, title, body}, "objective_open", "sealed_toast", "lock_toast"}`, the same for every case and outcome | the page after the accusation, the HUD case line while the aperture is open, the two Warden toasts |
| `map.json` (M4-10) | `CaseText.map_word(key)` | seven words (`CityMap.WORD_KEYS`), at most 12 characters, nothing substituted | the city map: Closed, the three look words (a fallen zone is "Lost"), and the legend's Clay, Door and Lead |
| `casefile.json` (M4-11) | `CaseText.casefile_line(key)` | 23 labels, lines and number formats (`CaseFile.KEYS`), at most 80 characters, second person, the formats `count`, `promises_value`, `streets_value` and `level_value` | the case file: the closing page after the epilogue and the Notebook's File page |
| `vendors.json` (M4-12) | `CaseText.vendor_line(id, key, slots)` | per seller the six keys of `CaseText.VENDOR_KEYS`, at most 60 characters filled, no digit; only `{price}` and `{credits}` are filled in | the sellers: the offer prompt, the shut note, and the bought, too-poor and not-hungry toasts |
| `system.json` (M4-15) | `CaseText.system(key)` | nine fixed lines, nothing substituted | the checkpoint toast and the downed screen |
| `credits.json` (M4-16) | `CaseText.credits()` | `{"version": 1, "pages": [{title, lines}]}`, four pages; no line wraps at any text size; the version is not in the file | the credits screen, from the title |
| `journal.json` | `CaseText.journal(case, beat_id)` | `{canon: {beat id: {title, body}}, new: {beat id: {"<fact>" or "default": {title, body}}}}` (M3-1b: 25 New Case pages) | the journal screen (M3-5) |

The credits are not case text: they name real people and packs, are held to `assets/LICENSES.md` by a test, and are not in the bible.

### Rules for this text (the tests hold them)

1. **Who is speaking.** The game narrates in the second person (clue text, beat cards, epilogues: "you photograph it"). Clay's own hand is the first person: `note` lines in dialogue and every journal page. A clue body never says "I"; a journal page never says "you".
2. **A clue's text states what the clue reveals and nothing it does not.** Every clock time in the clue's facts is in its text (`alibi_true:lin:shuttle_0210` -> "02:10"), everyone its facts are about is named, and a talk clue names who said it. The true time of death is in `c_catch_keystone`'s text because the caught dialogue node never says it.
3. **It agrees with the conversation.** A clock time in a talk or interview clue's text is one that person's dialogue file says, or one of the clue's own facts.
4. **A journal page knows only what the walk to that beat must have found.** Its clock times are in the text of required clues of earlier beats, and it names a suspect only once Clay has met them or the file names them. So a page can be shown the moment its beat starts, whatever optional clues the player skipped.
5. **Beat cards are the same in every case**, so they name no suspect and promise nothing a case can recast (the Midpoint's objective is "Run your theory to ground in the container yard.": the clearing record is in the yard in every case, the first theory in person only when it is Okafor; M3-12). They name no suspect (Okafor's booth is a standing fact and is the one exception). Titles are chapter names of our own; the sheet's terms are never shown.
6. **Canon epilogues name the Canon culprit**, and a `wrong:<suspect>` page may say Clay already held what cleared that suspect, because the Finale cannot open without that clue. There is no `wrong:` page for the culprit. General epilogues name nobody.
7. **Everything shows whole.** Every authored page fits the panel without scrolling at the largest text size (`test_canon_text_fits_the_panel`): a clue body is at most 480 characters and a title at most 40; a journal page or epilogue at most 520.
8. Hints are whole fixed lines; nothing is ever substituted into one (M2-11).

### New Case clue text (M3-1)

`story/text/clues.json` holds the text of every clue a New Case can have. The tables allow 100 combinations of culprit, motive, keystone, method and theory pair (1200 truths with the accomplice and the time-of-death window); between them a clue id appears in 118 distinct castings, where a casting is the list of facts the clue reveals. Each casting has one authored row. `CaseText.clue` picks the row whose key is a fact the clue reveals, else the row `default`; a New Case never reaches the fallback lines in `case_text.gd` (`test_new_case_reads_no_fallback`), which stay for a clue id the table has never heard of.

Rules 1, 2, 7 and 8 above hold for these rows too (`test_new_case_clue_text`, `test_new_case_text_fits_the_panel`). In addition:

9. **A row is keyed by the fact that makes it this casting**, never by a truth fact, and a clue whose facts change with the case has no `default` row. `c_first_sighting` is keyed by its `seen:` fact, `c_courier_case` by its `motive_doc:`, `c_catch_keystone` by `caught:<holder>` or, for Castellan, by the `tod_true:` window (the clue's text is the only place the true time is said), `c_clear_second` by `herring_explained:<id>`.
10. **A row says nothing its key does not settle.** The same key is read in every case that casts that fact, whoever the culprit, the keystone holder, the other theory and the window are. So `c_opportunity` says "measured against the hour Dr. Voss really died" and never the hour; `c_clear_second` clears the person and explains their herring in words that fit either herring a keystone can give them; `c_decisive_trace` says "the entry carries the credential that did it" and leaves whose to `c_access`; `c_accomplice` fits all three methods. A row that needs to know two things would need two keys, and the lookup has one.
11. **The motive document names the culprit as a detail of Helix's paperwork**, the way the Canon Case does ("prepared by Dr. I. Lin"): a signature on a waiver, a line in the ledger, a name on a cover sheet. At the Midpoint it reads as the company's secret. Three people have a motive document in every case (the two theories and the culprit), so being named in one proves nothing.
12. **Not the Canon text.** No row has the body the Canon table has for that clue id, even where the facts are the same (`c_call`, the four lies). A second playthrough reads new sentences, and `test_canon_clue_text` keeps its promise that a New Case never reads the Canon table.
13. **A clock time in something a person says** is one of the clue's own facts, one that person's dialogue file says, or the claim of a suspect the clue is about (a lie already told, quoted back). Records may carry their own times.
14. **Every row is read by some case** (no dead text), and **titles do not collide inside any one case** (checked over all 1200 truths).

**What a template conversation says.** When no authored dialogue entry gives a talk clue, `DialogueTemplates` shows the clue's body as the notebook line. Since M3-1b no casting the tables produce needs it; the template stays as the floor under a missing or broken file.

### New Case journal pages and epilogues (M3-1b)

**Journal.** A New Case reads `journal.json`'s `new` block: for each beat a `default` page or pages keyed by a fact. `CaseText.journal` shows the first page whose key is revealed (prefix rule) by a **required clue of an earlier beat** of this case (`CaseText.facts_before`), else `default`, else the beat card. So a page is chosen by what the walk to that beat must already have found, and the truth block is never read (a test changes the truth block and gets the same page).

- Beats 1 to 4, 6, 11, 12, 14 and 15: one page each, true of every case. They name nobody a case could recast and quote no hour a case could move (the Finale page says "the hour she really died").
- Beat 5 (`debate`): three pages keyed by the early trace (`trace:purge_lock`, `trace:emitter_surge`, `trace:suit_feed`), since that is the mark that ends the accident story.
- Beats 7 to 10: three pages each, keyed by the first sighting (`seen:okafor`, `seen:lin`, `seen:rhee`): who was seen, whose story is being checked, what the caught lie was hiding, and how that name came off the board in the container yard.
- Rules 1, 4 and 7 above hold for these pages over all 1200 truths (`test_new_case_journal`): Clay's own hand, no clock time that is not already in a required clue's text, no suspect named before they are met, everything fits the panel. No page is the Canon page for that beat, and no page is dead text.
- Beat 13 (`break_into_three`, M3-12): seven pages keyed by the second herring (`herring:kade:badge_0205` and the six others), no `default`. It is the page Clay writes with the case put up again, so it names who the board points at and what points at them, then says the same thing in every case: all of it hangs from one thing he was told and never tested. It names no other suspect and does not say which thing (`test_journal_names_the_second_theory`). The pages of beats 10 to 12 still say only "another has gone to the top": naming the second theory there would take seven pages a beat for no new information, and one page, at the moment the theory is about to break, is where it pays.

**Epilogues.** A New Case reads `new["<outcome>:<suspect>"]`: five pages each for `proven`, `unproven` and `wrong`. The key is the outcome the accusation screen was given and the name the player said, nothing else.

- **`proven` and `unproven` name the person accused.** The player said the name and the outcome already tells them it was right, so the page gives nothing away. They do not say how or why: the same person can have two motives and two methods.
- **`wrong` names only the person wrongly taken in**, says what cleared them (a required clue in every case, so Clay had it), and says "the one you should have named" about the other. It does not claim the person did nothing else that night: an innocent can be the accomplice, so Kade's page says "whatever he did after he found her" and Rhee's "whatever she ordered done".
- No page names a second suspect, quotes a clock time, or is a Canon page (`test_new_case_epilogues`).

**The `named` answers** were read against every motive and method each suspect can have. One line changed: Okafor's second guilty line said she "was standing right there", which fits neither a planted device nor a doctored canister; it now reads the same for both.

## 11. Side cast: trees, marks, routines (M3-2)

Fourteen side characters, twenty files in all. The core six talk when the case gives them something to say; the side cast can be walked up to at any beat, so each of their files ends in a tree that needs no clue.

### Marks

A **mark** is something said once and remembered: `mark:<id>` as an effect sets it, as a condition reads it (ids: a to z, digits, underscores, 40 at most). Marks live in `StoryDirector.marks`, are set only through the story command `mark` (`Story.apply_command`, the same door as `trust` and `quest`, so a replay records them), are saved in `flags["marks"]` once there is one, and are never unset. `Dialogue.context(case, state, person, trust, more)` takes them in `more["marks"]`; the screen passes the director's own list, so a mark set by a node is seen by the next node of the same conversation. Nothing but dialogue reads a mark. Two families exist: `met_<id>` (Clay has spoken to this person) and `want_<id>` (he has heard what they want; M3-3's quests open on these). `brandt_report` makes the Captain's easy report a thing he offers once. `cornered_<id>` (M3-12) is set when a second theory has answered for their herring (section 9).

`more` also carries `at` (`home`, `work`, `haunt` or `""`) and `mood` (`afraid`, `hopeful` or `""`), which main fills from the routine and the city since M3-4 (`person_slot`, `person_mood`). Every `at:` or `mood:` line still has a plain line beside it, for screens opened without a game (tests) and for a person met holding a clue somewhere their routine does not name.

### The shape of a side file

```
entries:  the clue entries, unchanged, first
          !mark:met_<id> -> hello        the first meeting when they hold no clue: who they are; sets met_<id>
          accused        -> after_all    once Clay has named someone
          mood:afraid    -> afraid       their zone is frightened
          at:haunt / at:home -> off_duty / at_home   where the routine has such a slot
          mood:hopeful   -> hopeful
          after:11 -> late, after:9 -> gate_open     where they have something to say about it
          (none)         -> around       the hub line
nodes:    each of the above ends in the same four choices: the want, the city, somebody else, leave
          want -> (a second question) -> want_why -> more
          night, about -> more           `more` is one short line and the four choices again
```

Rules, held by `test_side_cast_trees`, `test_side_cast_meetings` and `test_side_cast_reactions`:

12. **Nobody is introduced twice.** A node that finds a clue also sets `met_<id>`; where a clue node opens with the person's name, that line is tagged `!mark:met_<id>` and has a second line beside it for someone Clay already knows (Pim, Dragan, Ruk, Marsh, Auberon, Marchetti). Marsh's two gate nodes open three ways: the introduction on `!mark:met_marsh`, the line that looks back on the fact, and a plain line for a Marsh Clay has met who has not told him of the call.
13. **The hub never strands and never repeats itself in one breath.** Every greeting node lists the four choices; `night` has exactly one line that holds at any beat; every topic has something to say at every beat.
14. **A side character never reads guilt**, and **after the accusation nobody names a suspect** unless the line is conditioned on `fact:accused:<that id>`. What they say once a name is given is true whether the name was right or wrong.
15. **Trust does not move in the tree.** A trust step is allowed only where a clue is found (once) or behind a mark. M3-3's quests are what move trust; no file starts a quest yet.
16. **The city shows in what they say**: each has a line for a frightened zone, one for a hopeful one, and their answer about the streets changes when the Gate opens (beat 9) and when the Row is hit (beat 11).
17. **A first meeting fits where it happens.** A `hello` line that needs the workplace is tagged `!at:off` and has a line beside it tagged `at:off` that is true at the haunt and at home (Marsh, Auberon, Ansah, Pim, Amparo).
18. **The hub quotes only people Clay has met.** An `about` choice that reports what somebody said is conditioned on `mark:met_<that person>`.
19. **Nobody speaks of the gone as here** (M4-24). Four broken promises take their giver out of the city (`fate:<giver>:gone`: Seo, Dragan, Moreau, Ruk). A line in a node that can be played again and that names one of them has a twin on `quest:<their promise>:broken`, written in the past tense and from what the speaker could know, and the plain line carries `!quest:<id>:broken`. A kept promise gets a twin only where it makes the line untrue (Seo on how Pallet eats). The same goes for an ending that changes somebody without removing them (Seo on the bowl Theo Ansah carries home, once the Stacks have shut on his sister). A choice that names one of them is written to hold either way ("Tell me about Pallet."), because a hub has four choices and no room for a second wording. Held by `test_nobody_speaks_of_the_gone_as_here` (its `GONE_NAMES` lists what people call each of the four; a new nickname goes there) and by the M4-24 rows of `test_stale_lines_follow_the_promise`.

### Routines

`story/data/cast.json` gives each side character a `routine` (day-part -> `{zone, place, as, inside?}`; `place` is a landmark of the zone, `as` is `home`, `work` or `haunt`, `inside` names a room and a landmark in it for when that interior exists) and a `home_at`. The older `schedule` (day-part -> zone) stays and must agree. Day-parts follow beats, so the routine needs no clock and no saved state; the table and the three exceptions are in the bible (section 8), and the rules that place people are built by M3-4 (`CasePeople.where` with the roster and `more`; `docs/specs/M3-4.md`).


## 12. Quests (M3-5)

A quest is a promise Clay makes to someone in the city: one to four steps, a deadline in beats, and two endings, **kept** and **broken**, both permanent and both written in the Notebook. There is no "abandon". The machine is built and proved on a fixture slate (`tests/fixtures/quests/quests.json`); the real slate is `story/text/quests.json` (M3-3 writes it; until then it is `{"version": 1, "quests": []}` and the game has no quests).

- **Data and judgement**: `Quests` (`story/quests.gd`, pure, in `CASE_FILES`). `check(slate, cast, places)` is the schema (spec `docs/specs/M3-5.md`); `offered`, `current_step`, `step_met`, `clear_targets`, `overdue` and `parse_effect` decide; nothing in it changes state. Read through `CaseText.quests(path)`.
- **State**: `StoryDirector.quests` (id -> `{"state", "step", "targets", "at"}`; `at` is the current step's id, what the `quest:<id>:<step id>` condition reads) and `fates` (side id -> `"gone"`, never unset), saved in `flags["quests"]` / `flags["fates"]` only once non-empty, so a save with no quest writes the bytes it wrote before.
- **Commands** (recorded in replays; main and the runner route them the same way): `quest <id>` starts a quest on offer; `quest <id>:<step id>` completes the current talk step; `quest_take <id>` takes a fetch point in reach. Clear and fact steps, keeping and the deadline are derived once a tick by `StoryDirector.quests_tick(world)`, which both main and `BotRunner` call after the story work, so they need no record.
- **Outcomes**: `trust`, `fate:<side id>:gone` and `mark` are applied by the director; `city:<zone>:<key>:<±n>` (`LivingCity.nudge`, at most 20) and `reward:xp|credits:<n>` (at most 200) by the caller through `BotRunner.apply_quest_effects`. No outcome finds a clue, reveals a fact, opens or closes a zone, or removes a core character: the checker refuses `find:` and `quest:` outcomes, a fate for a core id and a `fact` goal on `truth:`. A side character gone by a quest leaves `CasePeople` through `Story.gone_people()`. Since M3-3 the record that covers their clues is real: `CaseWorld.point` gives a talk clue whose holder is in `Story.fated()` as a `record` at the clue's `fallback` landmark (where the holder stood when it names none), so Interact examines it and nothing is lost with them (`CaseWorld.absent_source`, set by `bind_world`; the beat's lost ally and the accused are not "absent": the case is cast around them).
- **Deadlines**: reaching the deadline beat with the quest not kept breaks it, **started or not**: the city does not wait for Clay to say yes. Deadline 0 never breaks.
- **The default bot ignores quests.** It proves the case; the case never needs a quest. With `--bot-quests` (M3-13, `opts["quests"]` with `opts["case"]`) the bot keeps every promise as a player does: it hears each want in reach of the giver (`mark want_<giver>`), promises in a later command (`quest <id>`), walks to each step's person, fetch point or clear targets, and the runner audits every quest command for reach. A promise it could not keep is a `QUEST <seed> <id> broken at beat <n>` line: a finding, never a failed run.

Rules for writers (M3-3 and later):

1. The offer is an entry in the giver's file conditioned on `quest:<id>:offered`; its node fires `quest:<id>` **only from a choice** ("I'll see what I can do."), never on the forced path, so walking up to someone never binds Clay to anything. Give the other choice a way out that starts nothing.
2. A talk step is an entry conditioned on `quest:<id>:<step id>` in that person's file whose node fires `quest:<id>:<step id>` **on the forced path**. `test_live_quest_slate_sound` checks both rules against every quest on the slate.
3. `open` uses the dialogue conditions judged for the giver, except `guilty`, `innocent`, `can_find`, `at`, `mood` and `quest` (an offer never depends on guilt, on where someone stands, or on another quest).
4. After the ending, lines conditioned on `quest:<id>:kept` / `quest:<id>:broken` tell the rest ("shut", "hurt" and the like are told in text, not modelled).
5. Quest text is authored whole (title 40, ask 200, step 160, ending 200 characters at most); nothing is assembled.

### The live slate (M3-3)

Nine promises in `story/text/quests.json`, one per giver, each opening on the giver's `want_<id>` mark and each ending by telling somebody. Details and the fiction are in the bible (section 8, "Promises").

| Id | Giver | Open from | Breaks at | Steps | Broken |
| --- | --- | --- | --- | --- | --- |
| `q_room` | Greaves | 3 | 11 | clear the car pool; tell her | trust, Row stability |
| `q_licence` | Seo | 6 | 11 | ask Greaves; the evidence room drawer; back to the cart | **Seo gone** |
| `q_street` | Dragan | 6 | 10 | clear the alley at the Lantern; tell her | **Dragan gone** |
| `q_debt` | Moreau | 7 | 11 | Okafor; the envelope at the feed booth; Okafor; tell Dex | **Moreau gone** |
| `q_tape` | Finch | 8 | 11 | Marsh signs; Greaves files; tell Finch | trust, Plaza panic |
| `q_adjoa` | Ansah | 9 | 11 | Amparo's table; clear the shelter road; tell Theo | trust, Stacks panic |
| `q_supplies` | Amparo | 9 | 13 | Auberon; the van at the car pool; back to the shelter | Stacks stability |
| `q_rig` | Ruk | 9 | 13 | clear the yard; lift the rig; back to the shop | **Ruk gone** |
| `q_marguerite` | Tam | 13 | 15 | clear the west reach; the hull; tell Tam | trust, canal hope |

How the files carry a quest (the tests hold all of it: `test_live_quest_slate_sound`, `test_live_quests_shape`, `test_live_quests_can_be_kept`, `test_live_quest_offers_through_the_screen`, `test_live_quests_break_without_stranding`, `test_gone_holder_leaves_a_record`):

6. **Entry order.** After the clue entries: the talk steps, then the offer (`quest:<id>:offered` -> `ask_<x>`). After `hello`: the one-time lines about an ending. So a clue always comes first, a person Clay has not met is introduced before they remark on anything, and a step never waits behind small talk.
7. **The ask has two answers**: the first promises (`quest:<id>`, then one closing line), the second goes to `more` and promises nothing. The ask comes up the next time Clay walks up after hearing the want; since M3-14 a toast (the quest's `hint`) and a gold mark over the giver say so.
8. **A step node may meet a stranger.** Where the step's person may not have been met (Marsh, Amparo, Auberon), the node opens with a pair of lines tagged `!mark:met_<id>` and sets the mark.
9. **Endings are said once.** `quest:<id>:kept` / `broken` with `!mark:said_<x>` enters a node that sets the mark and offers the hub. The giver speaks of both endings unless the ending takes the giver away; one other person speaks of both.
10. **Quest text is true when it is shown.** A `kept` text is read the moment the promise is kept, which may be many beats before its deadline: it does not mention what happens later. What the deadline's beat did is told by a line conditioned on the beat (`room_kept` needs `after:11`).
11. **No new line in a side file names a suspect** (Marsh says "the security office", Moreau "the man with the booth"), so rule 14 of section 11 needs no guard.
12. **The want ends with the promise.** In the giver's `want` every open line carries `!quest:<id>:kept` (and `!quest:<id>:broken` where the giver stays in the city), one line tagged `quest:<id>:kept` or `broken` says what is true now, and the second question is not offered. Any other line an ending makes untrue is paired the same way (`test_want_follows_the_promise`, `test_stale_lines_follow_the_promise`). The same holds for a want the accusation ends (`!accused` / `accused`).

### On screen (M3-14)

What the player sees of the promises is worked out from the director's state and changes nothing: no save key, no replay row, no state hash moves (`test_promises_change_nothing`).

- **A gold mark** (`prop.promise_mark`, `Palette.QUEST`, no light) over a person who has an offer for Clay, and the same mark with a band over the person of an active promise's current talk step (step wins). `Quests.people_wanted` decides; main hands it to the view (`WorldView3D.set_people_wanted`); `PeopleView` only draws it (static check). Reduced motion: no bob, no turn. The Interact prompt ends `[Asking]` or `[Promise]`.
- **One toast when an offer opens**: the quest's `hint` line in `story/text/quests.json` (at most 80 characters, whole, naming the giver as the slate does); no hint, no toast. **One warning toast per beat** ("A promise is running out.") when the beat begins with any promise on offer or active on its last beat. `Quests.notices` keeps the memory (`seen_now` after a new game or a load, so a load repeats nothing). These toasts wait until the current toast has run out.
- **One HUD line** under the objective (`Hud.promise_text`): `Promise: <step text>` for the most urgent active promise (`Quests.most_urgent`), in gold, cut on whole words to two lines (`Hud.promise_fit`), following the text scale; hidden in a story screen and in the slice.
- **Urgency in words, never numbers**: `Quests.urgency` is `soon` (two beats left: "Running short.") or `last` (one: "Now or not at all."), from `story/text/promises.json` through `CaseText.promise_word`. The HUD line and the Notebook's open rows show the word; an urgent Notebook row leaves the giver off.

A bot that promises nothing breaks all nine, loses four people and still reaches the Finale on every seed tried; that is the default bot and its recorded hashes (re-recorded with M3-3). The keeper is M3-13: on the Canon Case it keeps all nine with no death (26,369 ticks against the plain bot's 10,641).


# Wraith Gate story bible (v0.1)

Written by the Design run, 2026-12-03 (backlog M0-2). This is the source for every piece of story text and every story rule in v0.1. The roster also exists as data in `story/data/cast.json`; a static test keeps the two in step. New names, places and facts are added here first.

Calls in this document that Brian has not seen are marked **(call)** and collected in section 10.

## 1. The case in one paragraph

At 01:30 on a wet night in Vesper Bay **(call: the city's name)**, Helix Quantum Laboratory fires Run 41 of its Zero Point experiment in Sublevel Seven. The aperture opens for eleven seconds and does not quite close. Within the half hour the project's chief scientist, Dr. Elara Voss, is dead in the containment lock. By 02:40, when the call reaches Detective Clay Mercer, Helix has already tidied the scene. Everyone Clay talks to is hiding something, and almost all of it is not murder. While he sorts the cover-ups from the crime, the thing behind the aperture starts pushing back: shapes in the rain that wear the outlines of people, and then the first Gate.

**Theme:** *Everybody here is hiding something. Only one of them is hiding a body.* Secrets are not guilt; a detective's job is to tell which lie matters. Every mechanic serves that: each suspect has a secret and a lie, catching the lie reveals the secret, and only one secret leads to the lock.

**Tone:** noir with a dry sense of humour. Short sentences. People talk around things. Stylised violence, nothing graphic; the body is never shown in detail.

## 2. What is always true, and what the seed decides

The Story Director keeps one stage and re-casts the play.

**Standing facts (true in every case, Canon or New):**

- Run 41 fired at 01:30. The aperture did not fully close. Voss knew by 01:38.
- Voss intended to stop the programme and take proof out of the building. She had hired Tobi Okafor as her courier and had a meeting set at the Paper Lantern for 02:30.
- The **ledger** exists: Voss's private record of Helix's off-book payments. Several people are in it.
- The **stability figures** for Run 41 were falsified so the run would be approved.
- The **lattice patent**, the core of the experiment, is filed in Voss's name alone.
- The **board** wanted Run 41 to go ahead for an investor demonstration, and a faction is using the fallout against the chief executive.
- Helix reported the death as discovered at 02:36. The call to the precinct was logged at 02:40.
- Each core suspect has the **secret** and the **lie** listed in section 4. They hold in every case. An innocent suspect's lie hides only the secret. The culprit's secret is the motive, and the culprit tells one further lie, about where they were.

**Rolled from the seed (New Case), fixed for the Canon Case:**

| Slot | Options |
| --- | --- |
| Culprit | `kade`, `lin`, `okafor`, `rhee`, `castellan` |
| Motive | two per culprit, from `buried_test_data`, `stolen_patent`, `blackmail_ledger`, `board_coup` (section 4) |
| Method | two per culprit, from `purge_lock`, `emitter_surge`, `suit_feed` (section 5) |
| True time of death | a 10 minute window between 01:45 and 02:05 |
| Accomplice | none, or one other core suspect who helped after the fact (never Varga) |
| Keystone lie | which innocent's lie accidentally shields the culprit (section 5) |
| First leading theory | an innocent suspect the early evidence points at |
| Second leading theory | a different innocent the keystone lie points at |
| Evidence sites | which candidate site in each zone holds each clue |

**Canon Case:** culprit `lin`, motive `buried_test_data`, method `purge_lock`, time of death 01:50 to 02:00, no accomplice, keystone `tod_shift` held by `castellan`, first theory `okafor`, second theory `kade`. Seed `HELIX-ALPHA-2049` is reserved for it; it is frozen as `story/canon_case.json` (M2-3, 2026-12-09: 38 clues) and its text is in `story/text/`.

**New Case seeds (M3-6).** A New Case seed is three parts the player can set with a pad, `FIRST-SECOND-NN`, for example `EMBER-QUAY-41`. The words are invented for this game and none is a cast name or a place id; the canon seed's `HELIX` is in neither list, so a New Case can never carry the canon seed.

- First: AMBER, ASH, BRASS, BRINE, CHROME, CINDER, COBALT, DUSK, EMBER, FERRO, GLASS, HALO, INK, JADE, KILN, LUMEN, MIST, NEON, ONYX, PALE, QUARTZ, RUST, SABLE, SLATE, STATIC, TIN, UMBER, VAPOR, WIRE, XENON, YARROW, ZINC.
- Second: ALLEY, ARCADE, BASIN, BRIDGE, CANAL, CULVERT, DEPOT, DOCK, EAVES, FERRY, FLUE, GANTRY, GUTTER, HARBOR, HATCH, IRON, JETTY, KERB, LANTERN, MARKET, NICHE, ORBIT, PIER, QUAY, RELAY, SIGNAL, TOWER, UNDER, VAULT, WHARF, YARD, ZENITH.

## 3. The enemy

**Echoes** **(call)**. Since 01:30, things have been coming through the unclosed aperture and borrowing shapes from the city: the outline of a dock worker, a marksman, a pack of scavengers. They are not people and nobody is inside them. That keeps the combat stylised, explains why they stand in fixed places until disturbed and why a cleared street stays cleared (each is a single intrusion, not a population), and sets up the later-act reveal that the Wraiths are answering an intrusion, not starting one.

| Role | What it borrowed | Behaviour |
| --- | --- | --- |
| Bruiser | a loader's bulk | slow, heavy, telegraphed |
| Sniper | a marksman's patience | keeps distance, long windup |
| Swarm | a scavenger pack | small, fast, in threes |
| Hacker (M3) | a signal tech | disrupts, shields others |
| Stalker (M3) | a cutpurse | flanks, vanishes |
| Drifter | nothing; a Wraith as it is | passive, watches, answers only if struck |
| Aperture Warden | the lock itself | boss: 420 HP, three 70 HP pylons |

Civilians call them "static" or "the borrowed". Helix's internal word is "residuals". Clay calls them echoes and the name sticks.

## 4. Core cast

Six people, plus Clay and the victim. `id` is the key used in code and data.

### Clay Mercer (player)

Homicide detective, Precinct Row. Late forties. His last big case fell apart in court over a rushed accusation, which is why the Captain has him watched and why a wrong accusation in this game costs something. Dry, patient, allergic to speeches.

- *"I don't need you to tell me the truth. I need you to pick a story and stay in it."*
- *"Rain's good for one thing. Everybody remembers where they stood to get out of it."*

### Dr. Elara Voss (victim)

Chief scientist. Brilliant, proprietary, not kind. She kept the ledger as insurance and the patent as hers. In her last half hour she was, for once, doing the right thing for plain reasons. The player meets her only through notes, recordings and what people say; nobody describes her the same way twice.

- From her last note: *"It is not a leak if something on the other side is holding the door."*

### `kade` Marcus Kade, Helix security chief

- **Voice:** ex-military, clipped, procedural. Answers the question before the one you asked. Calls Clay "Detective" like a rank he outranks.
- **Secret:** he signed the safety waivers for Run 41 knowing the containment lock's interlock was faulty, and when he found Voss he wiped the sublevel footage and logged a false discovery time.
- **Lie:** "I was on the plaza gate until the alarm at 02:35." (His badge opened Sublevel Seven at 02:05.)
- **Want:** to keep his people employed and out of prison. He believes that is the same as loyalty.
- **Motives if guilty:** `buried_test_data` (Voss would expose the waivers), `blackmail_ledger` (he is in it, paid to look away).
- **Methods if guilty:** `purge_lock`, `suit_feed`.
- **Innocent explanation:** he covered up an accident he thought was his fault. Proof he did not kill her: the plaza gate camera and Corporal Marsh place him at the gate through the true time of death.
- *"You want the sublevel. I want a quiet week. One of us is going to be disappointed, and I've seen your clearance."*
- Guilty variant, cornered: *"I signed for that door eleven times. Eleven. She was going to put my name on all of it."*

### `lin` Dr. Imogen Lin, Voss's research partner

- **Voice:** precise, warm on the surface, a teacher's habit of finishing your sentence correctly. Says "we" about the work and "she" about the credit.
- **Secret:** she falsified the stability figures, and the lattice is her design, patented under Voss's name alone.
- **Lie:** "I took the 01:40 shuttle home, before any of it." (She took the 02:10.)
- **Want:** for the work to continue and to be known as hers.
- **Motives if guilty:** `buried_test_data`, `stolen_patent`.
- **Methods if guilty:** `purge_lock`, `emitter_surge`.
- **Innocent explanation:** she stayed to copy her own notes before Helix locked her out, and lied because the copying is theft on paper. Proof: her terminal session in the upper lab runs unbroken through the true time of death.
- *"Elara had a gift for standing next to things. I say that with love."*
- Guilty variant, at the lock: *"She was going to switch it off and walk away. You do not walk away from a door, Detective. Someone has to hold it."*

### `okafor` Tobi Okafor, fixer

- **Voice:** quick, funny, generous with everything except facts. Third person when nervous. Works the Neon Arcade from a booth at the Paper Lantern.
- **Secret:** he was Voss's courier. He collected a sealed case from the Helix shuttle dock at 01:15 and still has it.
- **Lie:** "Never met the lady. Tobi was at the Lantern all night, ask anyone."
- **Want:** out from under his debts, without anyone noticing he has a conscience.
- **Motives if guilty:** `blackmail_ledger` (the case holds it and it is worth more kept than delivered), `stolen_patent` (he was hired to lift the lattice files and she caught him).
- **Methods if guilty:** `emitter_surge`, `suit_feed`.
- **Innocent explanation:** he lied because a dead client's case makes him the obvious suspect. Proof: the Lantern's bar camera has him from 01:35 to 02:50.
- *"Detective! Sit. You look like a man who's been told the truth and didn't enjoy it."*
- Guilty variant: *"She hired a thief to carry her conscience across town. What did she think was going to happen?"*

### `rhee` Sela Rhee, Helix board liaison

- **Voice:** unhurried, courteous, every sentence already approved by counsel. Never asks a question she has not got the answer to.
- **Secret:** she is running the board faction's move against the chief executive and ordered Kade's clean-up to control the story.
- **Lie:** "I learned at six, from our news desk, like everyone." (She took Kade's call at 02:08.)
- **Want:** the chair, and a version of tonight in which Helix was unlucky, not reckless.
- **Motives if guilty:** `board_coup` (Voss would testify the board forced the run), `buried_test_data` (the figures were buried on her instruction).
- **Methods if guilty:** `purge_lock`, `suit_feed`.
- **Innocent explanation:** the cover-up is real and it is a crime, just not this one. Proof: the 00:50 and 02:08 calls both ran through the landline of her apartment across the bay.
- *"I'd be glad to help, Detective. Shall we say Thursday, with our counsel? No? Then we'll say Thursday."*
- Guilty variant: *"One woman's scruples against forty thousand jobs. I did the arithmetic. I always do the arithmetic."*

### `castellan` Dr. Wren Castellan, city medical examiner (the ally who may not be)

- **Voice:** tired, exact, gallows-funny. Old friend of Clay's; the one person at a scene who tells him things straight. That is what makes her lie land.
- **Secret:** the ledger shows Helix funding her lab's annex after she signed two earlier lab deaths as accidents.
- **Lie:** the time of death. She reports 02:20 to 02:40 and blames the purge chill for the uncertainty. Her own probe note says earlier.
- **Want:** for the annex, and the people it treats, to survive her.
- **Motives if guilty:** `blackmail_ledger`, `buried_test_data` (the two earlier deaths were test casualties).
- **Methods if guilty:** `suit_feed`, `purge_lock`.
- **Innocent explanation:** she shaded a time window under pressure and told herself the cold made it defensible. Proof: the county morgue intake log and her assistant have her across town until 03:00.
- *"She's been dead since before you were called and after she was last seen. I can narrow that, but not for free: coffee."*
- Guilty variant: *"I have signed four thousand certificates, Clay. Two of them were lies. You'd be amazed what you'll do to keep it at two."*

### `varga` Detective Ines Varga, Clay's partner (never the culprit, never the accomplice)

- **Voice:** younger, fast, by the book because the book has not failed her yet. Teases Clay about his paper notebook. Keeps the case board.
- **Secret:** the Captain ordered her to report on Clay after his last case.
- **Lie:** "Brandt hasn't asked me a thing about you."
- **Want:** one clean case that holds up in court.
- **Role in the structure:** the B Story. She states the theme, she is the ally the player loses at All Is Lost, and her secret, once out, is the proof that a lie is not the same as a betrayal.
- *"Everybody in that tower is hiding something, Mercer. Only one of them is hiding a body. Try to arrest that one."*
- *"I wrote it down as 'Detective Mercer pursued a line of inquiry.' You were kicking a vending machine."*

## 5. How a case is built: facts, methods, the keystone

### The three pillars

An accusation stands on **means**, **opportunity** and **motive**. The Finale needs at least one evidence link for each against the culprit (three links, the design's minimum), and at least one link that clears each innocent suspect. Clearing links are always of a different kind from the lie that made the suspect look guilty, so the player cannot clear someone by believing them.

### Methods

| Id | What happened | Means: who can do it | Trace it leaves |
| --- | --- | --- | --- |
| `purge_lock` | Voss was sealed in the containment lock while the purge cycle ran | needs an override: Lin (lattice key), Kade (security master), Rhee (board token), Castellan (a cloned key cut by Ruk in the Stacks) | console override record; frost pattern showing the inner door was dogged from the control side |
| `emitter_surge` | the test emitter was re-tuned to discharge when she opened the core housing | needs lattice knowledge or a planted device: Lin, Okafor (device supplied through the Stacks) | scorch ring on the housing; a tuning file changed after 01:30 |
| `suit_feed` | the breather mix of her containment suit was tampered with | needs locker access or the chemistry: Kade (lockers), Rhee (locker override), Okafor (bought the canister), Castellan (the chemistry) | the canister's batch stamp; a locker log; residue the first report did not test for |

General-audience rule: the method is described by its traces and its logic, never by what it did to her.

### Keystone lies

One innocent's lie happens to shield the culprit. Catching it is Break into Three: it re-sorts every alibi at once.

| Id | Held by | What it does | How it is caught |
| --- | --- | --- | --- |
| `tod_shift` | `castellan` | moves the reported time of death late, so the culprit's real alibi gap falls outside it and someone who arrived later looks guilty | her own probe note; the purge temperature against her stated window |
| `wiped_footage` | `kade` | removes the sublevel camera record, so opportunity rests on badge logs that can be borrowed | the wipe's timestamp is later than the "discovery"; a backup on the plaza gate recorder |
| `borrowed_token` | `rhee` | she reports her board token lost a week ago; it was used that night, by her or by someone she lent it to | the token's use log against her own calendar |
| `bought_witness` | `okafor` | he paid a street camera to be wiped for his own reasons, erasing the culprit's walk as well | the courier who carried the payment (Dex Moreau) |

If the rolled culprit holds the keystone, the generator picks another. A keystone holder is never also the first leading theory.

### Fact vocabulary

Facts are strings, `kind:subject[:detail]`. The generator emits them, evidence and dialogue reveal them, conditions test them. Subjects are cast ids or `voss`.

| Kind | Meaning | Example |
| --- | --- | --- |
| `truth:culprit`, `truth:motive`, `truth:method`, `truth:accomplice`, `truth:tod` | the rolled truth; never shown directly | `truth:culprit:lin` |
| `standing:<name>` | one of the standing facts | `standing:courier_meeting` |
| `secret:<id>` | the suspect's secret, once revealed | `secret:okafor` |
| `lie:<id>` | the suspect's standing lie, as told | `lie:kade` |
| `caught:<id>` | that lie has been caught in interview | `caught:castellan` |
| `alibi_claim:<id>:<detail>` | where they say they were | `alibi_claim:lin:shuttle_0140` |
| `alibi_true:<id>:<detail>` | where they were | `alibi_true:lin:shuttle_0210` |
| `seen:<id>:<place>:<time>` | a sighting | `seen:okafor:shuttle_dock:0115` |
| `access:<id>:<what>` | means | `access:lin:lattice_key` |
| `trace:<method>:<detail>` | physical or digital trace of the method | `trace:purge_lock:console_override` |
| `tod_reported:<window>`, `tod_true:<window>` | time of death | `tod_true:0150_0200` |
| `motive_doc:<motive>:<id>` | a document that ties a motive to a person | `motive_doc:buried_test_data:lin` |
| `clears:<id>:<why>` | a clearing link | `clears:kade:gate_camera` |
| `herring:<id>:<detail>` | a clue that points at an innocent | `herring:okafor:courier_case` |
| `herring_explained:<id>` | its innocent explanation, once found | `herring_explained:okafor` |
| `gate:<zone>:<state>` | world state from the aperture | `gate:the_stacks:open` |
| `keystone_doc:<keystone>:<detail>` | the record that contradicts a keystone lie (M2-1) | `keystone_doc:tod_shift:probe_note` |
| `accomplice:<id>:<act>` | what the accomplice did after the fact (M2-1) | `accomplice:kade:reset_lock_log` |
| `accused:<id>` | the name the player gave; permanent (M2-1) | `accused:lin` |

Evidence kinds (five, from the brief): `forensic`, `digital`, `witness`, `environmental`, `dimensional`. Every case uses at least four of the five, and every `dimensional` clue also says something about the aperture, so the murder and the Gate stay one story.

### Case tables (M2-1)

The generator rolls from these and nothing else; the data is `story/case_data.gd`, and a static test fails if an id there is missing here. Every row is a promise of authored text: M2-3 wrote the Canon Case's lines (`story/text/canon_clues.json`) and M3-1 the rest (`story/text/clues.json`, 2026-12-10: 118 rows, one per casting; all 100 combinations of the tables below validate).

**Where each suspect says they were, and what the record says.** The record is the same whether they are guilty or not; an innocent also has a clearing link, and a culprit has a gap instead.

| Id | Claims (`alibi_claim`) | The record (`alibi_true`) | Cleared by (`clears`) | The gap if guilty (`alibi_true`) | If the accomplice (`accomplice`) |
| --- | --- | --- | --- | --- | --- |
| `kade` | `gate_until_0235` | `sublevel_0205`: his badge opened the sublevel at 02:05 | `gate_camera`: Corporal Marsh and the gate recorder have him at the gate through the true time of death. Only means anything once the true time is known | `off_gate_0144`: the gate camera shows him leave his post at 01:44 | `reset_lock_log`: reset the lock's cycle log before he logged the discovery |
| `lin` | `shuttle_0140` | `shuttle_0210`: she rode the 02:10 | `terminal_session`: Theo Ansah saw her at her terminal in the upper lab, and the session runs unbroken | `shuttle_0210`: with the true time known, the 02:10 shuttle puts her in the tower | `retuned_console`: put the console back to its pre-run tuning |
| `okafor` | `lantern_all_night` | `shuttle_dock_0115`: he collected the case at the dock at 01:15 | `lantern_camera`: the bar camera has him from 01:35 to 02:50 | `lantern_gap_0140`: the bar camera loses him for twenty-five minutes from 01:40 | `moved_the_case`: carried something out of the tower that was not Voss's case |
| `rhee` | `learned_at_six` | `call_0208`: she took Kade's call at 02:08 | `landline`: both calls ran through her apartment's landline across the bay | `tower_garage_0140`: her car is in the tower garage log at 01:40 | `stalled_the_call`: held the call to the precinct back by half an hour |
| `castellan` | `tod_0220_0240` | `van_logged_out_0130`: the examiner's van left the county morgue at 01:30, without her | `morgue_intake`: the county intake log and Felix Auberon have her across town until 03:00 | `intake_unsigned`: the intake line that covers her is in another hand | `held_the_report`: sat on the first report until the scene was clean |

While someone is a leading theory, the motive their secret gives them is the one the evidence shows: Kade `buried_test_data`, Lin `stolen_patent`, Okafor `blackmail_ledger`, Rhee `board_coup`, Castellan `blackmail_ledger`.

**Traces of each method.** The early trace is on the plaza, at the examiner's bay, and is what makes it murder. The second is somewhere in the city. The decisive one is in Sublevel Seven and opens the accusation.

| Method | Early | In the city | Decisive | Means (`access`) |
| --- | --- | --- | --- | --- |
| `purge_lock` | `frost_burn` on the stretcher rail | `chill`: the van's cold log, colder than any fall | `console_override` | Lin `lattice_key`, Kade `security_master`, Rhee `board_token`, Castellan `cloned_key` |
| `emitter_surge` | `scorch_cuff`: a scorch on the suit cuff, bagged in the van | `device_casing`: the shell of a tuning device, dumped in the Stacks | `tuning_file`, changed after 01:30 | Lin `lattice_knowledge`, Okafor `planted_device` |
| `suit_feed` | `collar_residue` the first report did not test for | `canister_stamp`: a breather canister's batch stamp, in the Stacks | `locker_log` | Kade `lockers`, Rhee `locker_override`, Okafor `canister`, Castellan `chemistry` |

**First leading theories.** Only Okafor, Lin or Rhee: the early evidence has to be something a street witness can start. Kade cannot be first, because only the true time of death clears him, and Castellan is trusted until her lie is caught.

| Id | The sighting (beat 6) | The herring (beat 8) | Explained by |
| --- | --- | --- | --- |
| `okafor` | Mama Seo: the fixer off the Helix shuttle `around_0200` | `courier_case`: a dead woman's sealed case | he was her courier |
| `lin` | Mama Seo: a second person off the shuttle `after_0200` | `late_shuttle`: Finch's log has her on the 02:10, not the 01:40 | she stayed to copy her own notes |
| `rhee` | Ilse Marchetti: a board car at the plaza gate `before_0300` | `call_0208`: Marsh heard Kade make the call | the cover-up is real and is not the murder |

**Second leading theories, by keystone.** The keystone lie points at an innocent until it is caught.

| Keystone | Can shield | Points at | With | Broken by (`keystone_doc`) |
| --- | --- | --- | --- | --- |
| `tod_shift` | Lin, Okafor, Rhee | Kade | `badge_0205` | `probe_note`: her own first reading |
| `wiped_footage` | Lin, Okafor, Rhee, Castellan | Lin, or Rhee | `lattice_key_log`, or `board_token_reader`: whose credential the door remembers | `wipe_timestamp`: the wipe is later than the "discovery" |
| `borrowed_token` | Kade, Lin, Okafor, Castellan (a method that needs an override) | Okafor, or Kade | `token_fenced`: Ruk was offered a board token; or `token_custody`: lost tokens are signed to security | `token_calendar`: her own calendar has the token in her hand that week |
| `bought_witness` | Kade, Lin, Rhee, Castellan | Rhee, or Castellan | `car_on_quay`: Vesna Dragan saw a board car on Quay Road; or `van_on_shuttle_lane`: one frame of the examiner's van on Shuttle Lane | `courier_payment`: Dex Moreau carried the money |

Castellan's shifted time of death is told in every case. When it is not the keystone it breaks earlier, at beat 10, and the keystone is whatever still hides the culprit after that.

**Standing facts a clue can reveal** (`standing:<name>`): `call_logged`, `kit_signed`, `accident_line`, `courier_meeting`, `aperture_open`, `argument_0138`, `camera_wiped`, `ledger`, `figures_falsified`, `patent_voss_only`, `board_forced_run`, `story_printed`, `does_not_fit`, `outflow_route`, `accusation_made`, `routing_code`.

**Side characters and required clues.** When a clue the Finale needs comes from a side character, the same facts are also on a record at a named place (the clue's `fallback`), so a character who is gone costs the player a conversation and never the case.

### Rules the validator enforces (M2-1)

1. The culprit is met on screen before the Midpoint.
2. Every fact the Finale requires is obtainable before the accusation opens, by a route that needs no optional quest.
3. Each herring has a `herring_explained` fact the player can reach.
4. The Midpoint reveals a `clears:` fact for the first leading theory.
5. All Is Lost removes an ally, a zone or a clue, and never a clue the Finale requires.
6. No beat's unlock condition can be met before the previous beat's.
7. Exactly one suspect has means, opportunity and motive all supported once every fact is known.

The validator (`story/case_validator.gd`) checks these by walking the same progress rules the game runs (`story/case_state.gd`), twice: once as a player who finds everything, once as a player who does the least each beat allows and comes back for the rest after the Plaza has closed. How: `docs/STORY.md`.

## 6. The fifteen beats of the Canon Case

Zone ids: `precinct_row`, `helix_plaza`, `neon_arcade`, `the_stacks`, `canal_edge`. Interiors: `clay_office`, `paper_lantern`, `sublevel_seven`.

| # | Beat | What happens | Opens | Player learns | City effect |
| --- | --- | --- | --- | --- | --- |
| 1 | Opening Image | 02:40. Clay at his office window, rain running down the glass. The phone. Varga already has her coat on. | `clay_office`, `precinct_row` | controls, the walk to the car pool; the first Drifter, watching from across the Row | none |
| 2 | Theme Stated | On the way out Varga gives the line: everybody hiding something, one hiding a body. Sergeant Greaves signs out the evidence kit. | | the board exists; how evidence is logged | none |
| 3 | Set-Up | Precinct Row at night. The Captain wants it closed as an accident. Castellan phones in a preliminary time of death: 02:20 to 02:40. First echoes on the Row. | | combat; `tod_reported:0220_0240`; meets `castellan` by phone | panic rises slowly from here |
| 4 | Catalyst | Helix Plaza. Kade will not open Sublevel Seven: "containment". The body is already in the examiner's van. A frost burn on the stretcher rail does not fit a lab fall. It is murder. Lin is on a bench in a borrowed coat, helpful, grieving. Rhee arrives with counsel. | `helix_plaza` | meets `kade`, `lin`, `rhee`; `lie:kade`, `lie:lin`, `lie:rhee`; first `environmental` clue | Helix security posts appear |
| 5 | Debate | The Captain offers Clay the easy report. Clay can take the accident line to the board and watch it fail against the frost burn, or refuse outright. Either way he needs a thread outside the tower: Voss's calendar has "T.O. / Lantern / 02:30". | | the theory check on the board; `standing:courier_meeting` | none |
| 6 | Break into Two | Into the Neon Arcade. Mama Seo's noodle cart: she saw "the fixer" get off the Helix shuttle "around two". | `neon_arcade`, `paper_lantern` | `seen:okafor:shuttle_dock` (time vague); first leading theory forms | Arcade crowds, echoes in the side alleys |
| 7 | B Story | The Paper Lantern. Varga and Clay wait out Okafor's set-break; she almost tells him about the Captain. Okafor performs innocence at length. | | meets `okafor`; `lie:okafor`; the interview mechanic | none |
| 8 | Fun and Games | The investigation proper: shuttle log from Finch, badge fragments from Theo Ansah, Dex Moreau's story about a wiped camera, the first lies caught. Side quests open. Everything points at Okafor, who has a dead woman's sealed case. | | `herring:okafor:courier_case`; `caught:okafor` becomes possible; `secret:okafor` | first side-character consequences |
| 9 | Midpoint | Clay corners Okafor in the Stacks as the first Gate tears open over the container yard. The Lantern's camera clears him; the case he was carrying is Voss's proof: the ledger and her memo on the falsified figures. He was her courier. With the reported time of death, the only person in the room is now Kade, whose badge opened the sublevel at 02:05. | `the_stacks` | `clears:okafor:lantern_camera`; `herring_explained:okafor`; `motive_doc:buried_test_data:lin` is in the case but reads, for now, as Helix's secret, not Lin's; second leading theory | `gate:the_stacks:open`; threat jumps; the Stacks shelter fills |
| 10 | Bad Guys Close In | Echoes push into the Arcade. Kade stonewalls, then threatens. Rhee calls the Captain. Marchetti prints what she has. Castellan, asked again, holds to her window. | | `lie:castellan` restated under pressure; Kade's `secret` half out | panic high; a side character may be lost if their quest was ignored |
| 11 | All Is Lost | A surge hits Precinct Row. Varga is hurt getting Greaves out of the evidence room and is out of the case. The Captain suspends Clay's access to Helix; Kade locks down the Plaza. | closes `helix_plaza` | Varga's report to the Captain is found on her desk: `secret:varga` | Precinct Row damaged; `helix_plaza` sealed |
| 12 | Dark Night | The office, alone. Varga's report turns out to be the fairest thing anyone has written about him. The board, with one thing that will not fit: a purge that cold, and a time of death that late. | | the contradiction `trace:purge_lock:chill` against `tod_reported` | none |
| 13 | Break into Three | Clay puts it to Castellan with her assistant's probe note in his hand. She folds. True time of death: 01:50 to 02:00. Kade was on the gate. Lin's 01:40 shuttle becomes the 02:10. Old Tam knows a way in under the tower from the canal. | `canal_edge` | `caught:castellan`; `tod_true:0150_0200`; `clears:kade:gate_camera`; `alibi_true:lin:shuttle_0210` | hope ticks up; Castellan's fate now depends on the player |
| 14 | Finale | Through the outflow into Sublevel Seven. The console still holds the override record, signed with a lattice key. Lin is at the lock, trying to pull the core and hold the aperture herself. The accusation: the player names one of five and lays out three links. Then the aperture answers: the Aperture Warden. | `sublevel_seven` | `trace:purge_lock:console_override`; `access:lin:lattice_key`; the accusation; the boss | `gate:helix_plaza:open` then sealed if the Warden falls |
| 15 | Final Image | Dawn at the office window. The rain has stopped over the Row. Over the canal it is falling upward. On the last page of Voss's memo, a routing code that is not Lin's: someone told her to change the figures. | | the hook for what comes after v0.1 | a second Gate marked on the map |

**Wrong accusation.** The person named is taken in and is gone from the city for the rest of the save. Lin leaves with the lattice core, the Warden fight starts with all three pylons shielded twice, panic takes a permanent step up, and the Final Image changes: Varga, from her hospital bed, reads Clay the name he should have said. The case can still be finished; it cannot be un-accused.

## 7. Downtown as the story uses it

| Zone | Mood | Story job | Landmarks the text refers to |
| --- | --- | --- | --- |
| `precinct_row` | sodium light, wet brick, tired | home, safety that fails at beat 11 | the precinct, the car pool, Greaves's desk, the evidence room |
| `helix_plaza` | white glass, clean, watched | the tower you cannot get into | the plaza gate, the shuttle dock, the examiner's bay, the sealed lift |
| `neon_arcade` | the signature: layered signs, steam, crowds | where people talk | Mama Seo's cart, the Paper Lantern, the shuttle stop, Nine's feed booth |
| `the_stacks` | container towers, amber work lights | where things are hidden; the first Gate | Ruk's cutter shop, the container yard, the Stacks shelter |
| `canal_edge` | black water, reflections, the quiet zone | the back way in | Tam's ferry stage, Sister Amparo's mission, the tower outflow |

### Places on the map (M1-2)

The layout is data (`engine/zones/`, rules in `docs/REGION.md`, map in `docs/maps/downtown.txt`). Text refers to places by these names; a static test fails if a landmark id in the layout is missing here.

**The Overline (call).** An elevated freight and shuttle line crosses Downtown from west to east and cuts it in two: the Plaza and the canal to the north, the Row, the Arcade and the Stacks to the south. You pass under it only at a gate. People give directions by it ("north of the Line", "under the Line at Gantry"). When the city closes a district it closes the gates under the Overline, which is how a zone can be shut on Clay at beat 11.

**Streets (call).** *The Row* is both the precinct's street and the district's nickname; it runs east into the Arcade and becomes *Lantern Street*. *Gantry Street* runs north from the Row, under the Line, to the Plaza. *Shuttle Lane* runs from the Arcade under the Line to the Helix shuttle dock. *Signal Street* is the Arcade's southern street and the way into the Stacks. *Quay Road* follows the south bank of the canal.

| Id | The text calls it | Zone | What it is for |
| --- | --- | --- | --- |
| `precinct` | the precinct | `precinct_row` | Clay's office, Greaves's desk and the evidence room are all on its ground floor (door to `clay_office`) |
| `car_pool` | the car pool | `precinct_row` | the walk in beat 1; the first Drifter watches from across the Row |
| `morgue` | the city morgue | `precinct_row` | Castellan and Auberon work here |
| `row_corner` | the Row at Gantry Street | `precinct_row` | where the first echoes stand in beat 3 |
| `helix_tower` | Helix Tower | `helix_plaza` | the tower you cannot get into |
| `sealed_lift` | the sealed lift | `helix_plaza` | the way down to Sublevel Seven that Kade will not open |
| `plaza_gate` | the plaza gate | `helix_plaza` | Kade's line; Corporal Marsh's post |
| `shuttle_dock` | the shuttle dock | `helix_plaza` | Finch, the shuttle log, the camera |
| `examiners_bay` | the examiner's bay | `helix_plaza` | the van, the stretcher rail with the frost burn |
| `seo_cart` | Mama Seo's cart | `neon_arcade` | the one warm light on Lantern Street |
| `paper_lantern` | the Paper Lantern | `neon_arcade` | Okafor's booth, Pim's bar, Dragan's stage (door to the interior) |
| `shuttle_stop` | the shuttle stop | `neon_arcade` | where the Helix shuttle lets people off, on Shuttle Lane |
| `feed_booth` | Nine's feed booth | `neon_arcade` | street-camera feeds, sold by the minute |
| `arcade_court` | Arcade Court | `neon_arcade` | the open square south of Lantern Street; crowds, then echoes |
| `cutter_shop` | Ruk's cutter shop | `the_stacks` | keys and scrap |
| `container_yard` | the container yard | `the_stacks` | the Midpoint; the first Gate opens over it |
| `stacks_shelter` | the Stacks shelter | `the_stacks` | fills after the Gate opens |
| `ferry_stage` | Tam's ferry stage | `canal_edge` | the crossing to the outflow |
| `mission` | Sister Amparo's mission | `canal_edge` | on the north bank |
| `tower_outflow` | the tower outflow | `canal_edge` | the way under the tower (door to `sublevel_seven`), at the west end of the north bank |
| `west_bridge` | the west bridge | `canal_edge` | the long way round to the outflow if Tam will not cross |
| `east_bridge` | the east bridge | `canal_edge` | the quiet crossing by the Stacks gate |

Inside the precinct (`clay_office`, M1-9; layout `engine/zones/interior_clay_office.gd`). The interior is the precinct's whole ground floor:

| Id | The text calls it | What it is for |
| --- | --- | --- |
| `office_window` | the office window | Clay's office; where beat 1 starts, rain on the glass |
| `clay_desk` | Clay's desk | Clay's office |
| `varga_desk` | Varga's desk | the squad room; her report to the Captain is found here at beat 11 |
| `greaves_desk` | Greaves's desk | the front counter; evidence is signed out here at beat 2 |
| `evidence_room` | the evidence room | Greaves keeps it; she is trapped in it at beat 11 |
| `captain_office` | the Captain's office | where Clay's Helix access is suspended at beat 11 |

Inside Sublevel Seven (`sublevel_seven`, M3-9; layout `engine/zones/interior_sublevel_seven.gd`). Under Helix Tower, in through the tower outflow: an antechamber, the lock, and the round chamber where the Aperture Warden hangs over the aperture:

| Id | The text calls it | What it is for |
| --- | --- | --- |
| `override_console` | the override console | the antechamber; it still holds the override record at beat 14, and the accusation is made here |
| `containment_lock` | the containment lock | the way from the antechamber to the aperture; it seals behind Clay when the Warden wakes and opens when it falls |
| `aperture_well` | the aperture | the well the Warden hangs over; three pylons feed it |

Inside the Paper Lantern (`paper_lantern`, M3-10; layout `engine/zones/interior_paper_lantern.gd`). One warm room behind the Arcade door: the bar down the west side, the stage against the north wall, four booths along the east side. Nobody fights in here. A Lantern clue with no place of its own is found at Okafor's booth:

| Id | The text calls it | What it is for |
| --- | --- | --- |
| `okafor_booth` | Okafor's booth | booth four, nearest the door; where Okafor is found from beat 7 |
| `lantern_bar` | the Lantern's bar | Pim's |
| `lantern_stage` | the Lantern's stage | Dragan's |

**Food (M4-12).** Mama Seo sells broth from her cart and the Paper Lantern's bar puts a plate beside the drink; both take credits, and neither serves when its keeper is away.

**Gates and beats.** The Row opens to the Plaza at beat 4, the Row and the Plaza open to the Arcade at 6, the Arcade to the Stacks at 9, the Arcade and the Stacks to the canal at 13. Both Plaza gates close at beat 11 and stay closed; the Finale goes in through the outflow.

### Signs (M1-3, M1-4)

Names on boards and awnings. A seed decides which lot carries which name; the landmark boards are fixed. All invented for this game.

- **Fixed boards:** ROW PRECINCT, CITY MORGUE, CAR POOL, PAPER LANTERN, NINE FEEDS, SHUTTLE, HELIX, SHUTTLE DOCK, RUK CUTTER & KEY, STACKS SHELTER, WHITLOCK FERRY, MISSION OF THE QUAY, OUTFLOW 7 KEEP CLEAR, GANTRY ST, SHUTTLE LN, QUAY RD.
- **Precinct Row:** Bail Bonds Open Late, Row Diner, Gantry Hardware, Legal Aid, Union Hall 41, Lost Property, Night Court Annex, Dry Cleaner, Brick & Barrel, Row Pharmacy, Second Shift Coffee, Keys Cut.
- **Neon Arcade:** Seo Noodle, Ohm & Sons Repair, Lucky Volt, Blue Hour Pawn, Tin Orchid, Halcyon Baths, Kestrel Loans, Night Shift Pharmacy, Golden Relay, Static Records, Moth & Flame, Bay Signal News, Wren Tailor, Cobalt Karaoke, Third Rail Bar, Ghost Pepper, Understory Books, Vesper Cab Co, Glass Koi, Afterimage Photo, Two Moons Tea, Parallax Arcade, Low Tide Tattoo, Open All Night.
- **Helix Plaza:** Zero Point Programme, Visitors Report To Gate, Helix Quantum Laboratory, Authorised Staff Only, Lattice Wing, Run Control.
- **The Stacks:** Berth 7, Berth 9, No Stacking Above 3, Bonded Store, Weighbridge, Yard Office, Cold Chain, Customs Hold.
- **Canal Edge:** Quay Road Cold Store, Bay Rope & Chandlery, Tide Tables Here, Lock Keeper, Boat Hire, Net Loft, Salt House, Ferry Tickets.

## 8. Side cast

Fourteen people. Each has a home, a workplace and a haunt, a place in each of the four day-parts (`late_night` 00 to 06, `morning` 06 to 12, `afternoon` 12 to 18, `evening` 18 to 24), one thing they want, and a way the case can leave a mark on them. Exact schedules are in `story/data/cast.json`.

| Id | Who | Where | Wants | In the case | If the player lets it go wrong |
| --- | --- | --- | --- | --- | --- |
| `seo` | Mama Jun Seo, noodle vendor | Neon Arcade cart | her cart licence back from the Row | saw two people leave the Helix shuttle, not one; only says so when shown the log | cart shuttered; the Arcade loses its one warm light |
| `moreau` | Dex "Pallet" Moreau, courier | the Stacks | his debt to Okafor gone | carried cash to wipe a street camera | takes a job through the Gate zone and is not seen again |
| `greaves` | Sergeant Odalys Greaves, desk sergeant | Precinct Row | to retire with her pension | keeps the evidence room; trapped in it at beat 11 | retires early, bitter; evidence check-in gets slower |
| `brandt` | Captain Harlan Brandt | Precinct Row | the case closed before the mayor calls | pressure from above; had Varga report on Clay | if the accusation is wrong, he is the one who pays for it |
| `pim` | Pim Adeyemi, Lantern bartender | Neon Arcade | to keep the Lantern open through the lockdown | holds the bar camera footage | Lantern closes; Okafor has nowhere to be found |
| `dragan` | Vesna Dragan, the Lantern's owner and singer | Neon Arcade | the echoes off her street | knows what Okafor carried | leaves the city; the stage is dark |
| `ansah` | Theo Ansah, Helix junior tech | Helix Plaza | his sister out of the Stacks before the lockdown | ran the Run 41 console; heard the 01:38 argument | goes quiet for good once Kade reaches him first |
| `finch` | Barrow Finch, shuttle dock attendant | Helix Plaza | someone to believe what the shuttle camera saw | the shuttle log; a `dimensional` clue | stops talking to police entirely |
| `amparo` | Sister Amparo Reyes, runs the mission | Canal Edge; the Stacks shelter since the Gate | medical supplies for the shelter | shelters whoever the Gate displaces; knows Tam | the mission overflows and turns people away |
| `ruk` | Ruk Tanaka, scrap dealer and key cutter | the Stacks | his cutter rig back from an echo nest | cut a cloned key (cases with a cloned-key means) | sells up; no more keys, upgrades cost more |
| `marchetti` | Ilse Marchetti, reporter, the Bay Signal | Neon Arcade | the story, first | trades information; prints Clay's theory if he shares the wrong one | the wrong name in print raises panic for good |
| `tam` | Old Tam Whitlock, canal ferryman | Canal Edge | to know what took his brother's boat | the way under the tower | will not make the crossing; the Finale needs the long way round |
| `auberon` | Felix Auberon, morgue assistant | Precinct Row | to keep his job and sleep at night | saw Castellan's first probe note | resigns; the note still reaches Clay, by post, a beat later |
| `marsh` | Corporal Ysolde Marsh, Helix gate guard | Helix Plaza | a transfer away from Kade's command | Kade's gate alibi for the true time of death | transferred to the sublevel detail before the Finale |

Rule for all of them: a side character can make the case **easier, faster or kinder**, never possible. Anything the Finale requires has a route that does not depend on them (validator rule 2). The table's last column is consequence, not a dead end.

### Routines (M3-2)

**The city's clock moves with the story (call).** The case runs from 02:40 on one night to dawn on the next, and each beat has a day-part: beats 1 to 3 `late_night`, 4 and 5 `morning`, 6 `afternoon`, 7 and 8 `evening`, 9 to 14 `late_night` again, 15 `morning`. Nobody in the game says what time it is (section 9, rule 4), so the clock is only ever seen in where people are. A side character stands where their routine puts them for the beat's day-part, with three exceptions, in this order: someone who holds a clue Clay can find now stands where that clue is (the case never waits on a routine); someone whose zone has been shut by the story (the Plaza from beat 11) is at home; someone frightened leaves their haunt for home. Data: `routine` and `home_at` in `story/data/cast.json`; the rules are built by M3-4.

| Id | Late night | Morning | Afternoon | Evening | Home |
| --- | --- | --- | --- | --- | --- |
| `seo` | her cart | the Stacks shelter | her cart | her cart | the Stacks |
| `moreau` | Arcade Court | the container yard | the container yard | Arcade Court | the Stacks |
| `greaves` | her desk | her desk | her desk | the Lantern's bar | the Row |
| `brandt` | his office | his office | his office | his office | the Row |
| `pim` | the Lantern's bar | Tam's ferry stage | the bar | the bar | over the Lantern |
| `dragan` | the Lantern's stage | the stage | the stage | the stage | over the Lantern |
| `ansah` | the shuttle dock | the shuttle dock | the shuttle dock | Mama Seo's cart | his sister's yard office |
| `finch` | the shuttle dock | the shuttle dock | the shuttle dock | the shuttle stop | by the east bridge |
| `amparo` | the Stacks shelter | the mission | the Stacks shelter | the mission | the mission |
| `ruk` | his shop | his shop | his shop | Tam's ferry stage | his shop |
| `marchetti` | Arcade Court | the precinct steps | the Helix tape at the plaza gate | Arcade Court | by Nine's booth |
| `tam` | the ferry stage | the ferry stage | the ferry stage | the ferry stage | the ferry stage |
| `auberon` | the morgue | Arcade Court | the morgue | the Lantern's bar | over the Arcade |
| `marsh` | the plaza gate | the plaza gate | the plaza gate | the shuttle stop | the Row at Gantry Street |

Two changes to the first roster, both so the people are where the story needs them: Helix kept its night shift on the Plaza after the alarm, so Ansah, Finch and Marsh are still at their posts in the morning (beats 4 and 5, when Clay first walks the Plaza) and only get off in the evening; and Sister Amparo spends the nights at the Stacks shelter, which is where the displaced are, so she is met from beat 9 and not only once the canal opens.

### What each of them will tell you (M3-2)

Every side character has a tree in `story/dialogue/<id>.json`: a first meeting, a hub, their want in two steps, the city as they see it (it changes when the Gate opens and when the Row is hit), one other person they know, a line for a frightened zone and one for a hopeful one, and what they say once Clay has named someone. The details that writing fixed, none of which is a fact id or a place id:

- *Mama Seo's* licence was taken for "obstruction" by a clerk at the Night Court Annex, and the paper is in a drawer on the Row. Theo Ansah buys two bowls and carries one home.
- *Dex Moreau's* debt began with a van that went into the canal in its first week; every envelope he walks takes a little off, and Okafor decides how little.
- *Sergeant Greaves* has thirty-one years in, fourteen months to go, and wants a room over the Brick and Barrel. The pension board counts every write-up, which is why her evidence room matters.
- *Captain Brandt* has kept the precinct off the front page for nine years.
- *Pim Adeyemi's* Lantern is on a Row clerk's list of "non-essential premises". *Vesna Dragan* had forty covers a night and has nine; the till is short because she takes from it to pay the band, and Pim does not know.
- *Theo Ansah's* sister is **Adjoa Ansah**, who runs the yard office in the Stacks; forty people's wages go through her window, and he got her the job with a Helix reference. Helix's word for the echoes on its cameras is a gap the shape of a person. After the lockdown the aperture over the yard pulses about every eleven minutes.
- *Barrow Finch* has kept the log for twenty-two years; Kade's office and the shuttle company both told him, in writing, that it was the lens. Corporal Marsh brings him tea and reads the log.
- *Sister Amparo* has forty-one people in a room for twenty; she needs dressings, saline and something for a child's fever, and both pharmacies tell her their stock is "allocated". Tam ferries her worst cases to the mission and will not take the coin.
- *Ruk Tanaka's* rig is a **Kessler** bench cutter with a tracer arm, thirty years old, inherited. He ran when the sky opened and is ashamed of it.
- *Ilse Marchetti* wants the name an hour early because in an hour "the truth has had a haircut".
- *Old Tam's* brother is **Eli Whitlock** and the boat is the **Marguerite**, moored by the outflow. The rope's cut end is smooth, with no fray; Tam keeps it in a tin. The Row wrote "vessel adrift".
- *Felix Auberon* took the job because his mother thought it respectable. *Corporal Marsh's* fourth transfer request came back refused over her own signature, which she does not remember giving.

### Promises (M3-3)

Nine things Clay can promise, one per giver (`story/text/quests.json`; the machine is `docs/STORY.md` section 12). Each has a deadline in beats; a promise nobody made breaks as surely as one nobody kept. Four broken promises take the giver out of the city, as the table above always said they would.

| Promise | Asked by | What it takes | Kept | Broken |
| --- | --- | --- | --- | --- |
| Mind my room | Greaves, from the first echoes on the Row | clear the two standing at the car pool, facing her evidence door | the surge at beat 11 goes round her room; no write-up | it comes in by the car pool and the pension board opens a file |
| The cart licence | Mama Seo | Greaves names the drawer (third, left of the evidence room door; the clerk never filed his charge, so it is property and goes home on a signature); Clay brings the paper back | the licence on its nail, the lamp lit | the drawer goes with the wall at beat 11; the cart is shut and she is gone |
| An audience that doesn't breathe | Vesna Dragan | clear the alley behind her stage door | she sings with the back door open; eleven covers | she leaves the keys on the till at beat 10 |
| Pallet's paper | Dex Moreau | Okafor's price is the envelope Dex dropped behind Nine's feed booth, seal unbroken; Clay does not look inside | a line through the page; Dex carries for wages | Dex takes a job through the yard to clear the page and is not seen again |
| Eleven seconds | Barrow Finch | Corporal Marsh countersigns the log in full; Greaves runs the recording, gives it a number and does not write "lens" | on a shelf on the Row under a number | sealed in the dock at beat 11; he keeps the folder shut |
| The pay window | Theo Ansah | Sister Amparo gives the table by the stove; Clay clears the road from the yard | Adjoa pays the yard from the shelter, cash box chained to a radiator | the Stacks lock down with her at the window |
| Allocated | Sister Amparo | Felix Auberon writes the examiner's field kits out as "issued at scene"; they are in the van at the car pool | six kits; the boy's fever breaks; a receipt pinned to the cupboard | no dressings; she says "we're full" at the door |
| The Kessler | Ruk Tanaka | clear the nest in the container yard (third row, where he was cutting locks for the yard office) and lift the rig by the bed | the rig on its bench; he gives the first key away, to the shelter | SOLD AS SEEN in the window; he sells his stove to Amparo and goes |
| The Marguerite | Old Tam | a hull came up under the west bridge when the water turned; clear the reach and search it | half a nameboard, cut as smooth as the rope: she was divided, not wrecked. It goes in the tin | the hull goes out on the turn; Tam walks the banks |

Details this writing fixed: the examiner's van carries six field kits that have expired twice unopened; the yard's pay window is forty wage packets and one cash box; Tam's stage lamp was Eli's; Pim has known Tam six years and goes down to the ferry stage in the mornings. Nobody in these lines says what was in Dex's envelope, and nothing a promise does finds a clue or reveals a fact. While Clay carries the envelope to Okafor's booth, Varga remarks on it once per visit and writes it down as "lost property returned" (M4-5, 2026-12-21); the Captain says nothing, because nobody has told him. When a broken promise takes somebody away, the people who knew them say so in their own terms and never say where they went (M4-24, 2026-12-25): Mama Seo keeps a bowl back for Pallet and it goes cold; Ruk says nobody has signed for the parcel "or for him"; Dex finds he would take the scrap man's advice now the shutter is down; Marchetti means to print that the Row shut the cart "for want of one paper". Once Pallet's page is closed he sits to eat, and still looks at the door.

## 9. Writing rules for everyone who adds text

1. **Authored variants, never assembled sentences.** A line is written whole for a situation and tagged (`guilty`, `innocent`, `lying_about:<fact>`, `caught`, `after:<beat>`). The director picks a line; it never fills a blank inside one. The only substitutions allowed are proper nouns and clock times.
2. **Voices do not blur.** Kade answers before you ask. Lin corrects you gently. Okafor performs. Rhee schedules. Castellan deflects with a joke and then tells you. Varga needles. If a line could be said by two of them, rewrite it.
3. **A lie is specific.** Each lie names a time or a place that evidence can contradict.
4. **Clay never explains the theme.** Varga says it once. After that the game shows it.
5. **Short.** Two sentences a turn for most lines; four is a speech.
6. **Clock times** are 24-hour, four digits, with a colon in text (`02:10`) and without in fact ids (`0210`).
7. **Nothing graphic.** Describe traces and consequences.
8. **Offline is the product.** Every line exists as authored text. A model may rephrase a selected line and is never asked what happened.
9. **Dialogue files** (`story/dialogue/<person>.json`, M2-2) follow the rules in `docs/STORY.md` section 9: the clue is never behind a choice; a line written for one casting of a clue carries a `clue:` condition; guilt is read only in a suspect's `named` node; no line says what time it is now; a notebook line states what was said, not what it means. Side characters follow section 11 there as well (M3-2): nobody is introduced twice, nothing they say reads guilt, and after the accusation nobody names a suspect except the one Clay named.

## 10. Calls for Brian to check

- The city is named **Vesper Bay**.
- Enemies are **Echoes**: borrowed shapes, not people.
- Clay's partner is **Detective Ines Varga**; she can never be the culprit or accomplice.
- The sixth core character is **Dr. Wren Castellan**, the medical examiner, an old friend of Clay's who can be the culprit in a New Case.
- The **Canon culprit is Dr. Imogen Lin**, for the buried test data, by the purge lock, with Castellan's shifted time of death as the lie that hides her.
- The crime scene, Sublevel Seven, is **kept shut until the Finale**; the early investigation works from the plaza, the van and the people.
- A **wrong accusation is permanent**: the case still ends, with a worse fight and a different epilogue.
- The hook: **someone above Lin ordered the figures changed.**
- **The Overline** divides Downtown, and the street names are **the Row, Lantern Street, Gantry Street, Shuttle Lane, Signal Street, Quay Road** (section 7).
- **Case tables (M2-1, section 5):** who can be a first or second leading theory, which keystone can shield which culprit, the early and city traces of the emitter and suit methods (`scorch_cuff`, `device_casing`, `collar_residue`), each suspect's gap when guilty and act as accomplice, and that **Castellan's time-of-death lie is told in every case** and breaks at beat 10 when it is not the keystone.
- **Canon dialogue details (M2-2):** Castellan was never at the scene (she works the first window at County from the van crew's radioed probe reading, and Auberon keeps the carbon); the examiner's van reached the tower fast because it was already out on a river call; Okafor had the Shuttle Lane camera wiped because he had carried Voss's case past it; Voss told him that if she missed the meeting the case should go to "a detective who couldn't be bought"; Marsh logs Kade off the gate "a few minutes after two" for a sublevel door alarm; the voice that asked Castellan for a later hour is not named; Tam's brother's boat was taken the night of Run 41. Each suspect has a `named` answer in both variants, which is the first authored text for a guilty Kade, Okafor, Rhee and Castellan.
- **Canon text details (M2-3):** the fifteen chapter titles on the beat cards (The Call, Kit Seven, An Accident by Breakfast, Clean Glass, The Easy Report, South of the Line, The Paper Lantern, Everybody's Story, The Seam, Late Edition, The Row Takes a Hit, One Fact Standing, The Lie Underneath, Outflow Seven, Rain Going Up); Voss's calendar entry is written with a stylus on her handheld, in her own hand; the thing that ties Okafor to her case is half a **Helix dock tag** found in the Arcade (consignor Voss, released 01:15, collected by T. Okafor); **Nine** keeps books on what people ask and has been selling Helix's internal mail by the page since the Gate opened (Okafor's price check on a payments ledger, the door schedule with its one master badge, Kade's **eleven waivers**); the phone trace has both calls to Rhee coming **from Helix Tower**; the van crew wrote "purge?" beside the cold log; Voss's memo says the submitted figures were **prepared by Dr. I. Lin, reviewed by committee and approved**, which is how the motive document can read as Helix's secret at the Midpoint; **two lattice keys** were cut, Voss's was on her lanyard and Lin's hook is empty; the lock console was never wiped because "nobody upstairs knew how"; the routing code sits under the changed figures on the memo's last page. The wrong-accusation epilogues, one per person named, are the first text for what happens to Kade, Okafor, Rhee and Castellan when Clay gets it wrong.
- **New Case seeds (M3-6 spec):** three pad-set parts, `EMBER-QUAY-41` (section 2); the title screen's wording ("Vesper Bay, 02:40. A scientist is dead and everybody has a story."; "Same city, same night, same people. A different one of them did it.") is in `docs/specs/M3-6.md`.
- **New Case text details (M3-1, `story/text/clues.json`):** every row of the case tables now has its sentence, and writing them fixed these details, none of which is a new fact id or place id. *Nine* writes down every question that is paid for (the first theory's motive is always something they asked Nine before the run) and sells Helix's internal mail by the sheet once the Gate is open (the second theory's means and motive). A **relay cabinet for the bay telephone trunk** stands in the container yard, and **Theo Ansah posts a packet of server sheets to his sister's yard-office pigeonhole** before his login is locked: that is how Rhee or Lin, as first theory, can be cleared by a record in the Stacks. As a herring, the **board car on Quay Road** was waiting on Rhee's telephoned word and the **token mark on the lift reader** is her seal put on by Kade at her order; **Lin's lattice key in the lift reader** is from before the run, when the whole team rode down ("the reader keeps the last key, not the last person"); **Okafor's token for sale** was a blank he hoped to pass off as real. Rhee's "lost" token was never lost: she reported it missing so the board seal on the sublevel would carry no name. The **custody book** for lost credentials is kept at the plaza gatehouse. When guilty: Kade's master badge has no deputy copy; Rhee's car is in the bay kept for the board; Okafor leaves his coat on the seat so the booth looks kept, and his booth at the Lantern is **booth four**; Castellan's intake line is in a different ink and nobody at County initialled it, her cloned key has Ruk's file marks and a County specimen label, and her old journal paper on breather mix is the one Helix's safety office cites. The emitter method's device is a **hand tuner** (its gutted shell is the Stacks trace; its cradle, shimmed with a Blue Hour Pawn ticket, is Okafor's means). The suit method's locker log is **on paper, on a chain**, and shows the canister out and back in four minutes. The New Case routing-code line names nobody ("the code belongs to nobody you questioned tonight"), so the hook holds whoever did it.
- **New Case dialogue details (M3-1b, `story/dialogue/`):** none is a new fact id or place id. *Mama Seo* tells the hour by her work (the second pot, stacking bowls after two, wiping down when the last shuttle is in). *Ilse Marchetti* was turned back at the Helix tape before Clay arrived, keeps a list of Helix plates, and wants paying "in a name, an hour before the Captain has it". *Barrow Finch* keeps the shuttle log by hand because the reader counts double in the wet. *Corporal Marsh* has asked for her transfer four times through the proper channel. *Vesna Dragan* walks the canal between sets and measures distance in songs; the echoes stand in the alley behind the Lantern and listen to the set. *Ruk Tanaka* never held the token Okafor offered him ("I'd know the weight"); his cutter rig is in a yard the echoes have nested in. *Pim Adeyemi* keeps the bar camera because the till has come up short, and Okafor showed him the blank token first. *Dex Moreau* speaks of himself as Pallet; the envelope came off what he owes Okafor. *Theo Ansah* says the lift reader "keeps the last key, not the last person" because it has locked him out with his own key in his hand. When their lies are caught: *Lin* got most of her notes and not the last week's; *Rhee* says "a seal with no name is an accident, a seal with mine is a decision"; *Kade* wiped the footage to buy the company a morning. Epilogues: a proven Kade asks who will look after his people, a proven Lin asks who will watch the door under the tower, a proven Castellan asks Clay to see the annex stays open.
- **Side cast (M3-2, section 8):** the story's clock (each beat has a day-part, so the case runs one night, one day and a second night to dawn, and nobody says the time); the routine table; Ansah, Finch and Marsh kept on the Plaza through the morning; Sister Amparo at the Stacks shelter at night. New names: **Adjoa Ansah** (Theo's sister, the yard office), **Eli Whitlock** and the **Marguerite** (Tam's brother and his boat), the **Kessler** cutter. Vesna Dragan is the one taking from Pim's till.
- The **precinct holds Clay's office**; the **city morgue is on the Row**; the **outflow is on the north bank**, so the Finale needs the ferry or the west bridge.
- **Voice pass (M4-5, 2026-12-23):** every dialogue and text file was read against section 9. Calls made, none a new fact id or place id: *Okafor* says "I" nowhere before his `named` node (one "my line" became "Tobi's line"); *Kade* no longer borrows Rhee's "Thursday"; *Castellan* and *Rhee* each have their own deflection; *Castellan* told Clay "County until 03:00", never "all night"; *Auberon* was not at County with her (he had the lights on at the city morgue when she walked in) and his tic is labels, not Ansah's apologies; *Tam* has worked the cut forty years; the Gate opens over the Stacks, never "the docks"; Quay Road is north of the Line; notebook lines no longer draw the conclusion (Castellan's probe, Okafor's case, Marsh's gate log, Finch's camera and log); Clay's Dark Night page stops before naming the theme. Left for Brian: Castellan's desk, extension and labels are at County in the text while section 7 puts her work at the city morgue on the Row (both are used; which is her office?); Lin's "two floors above her" has no floor count behind it; Tam dates the Marguerite to "the night the sky went wrong", which the others use for beat 9.

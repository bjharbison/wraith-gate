class_name CaseFlow
extends RefCounted
## What a beat does and what an accusation costs (M2-8; spec docs/specs/M2-8.md).
## Pure: takes the case dictionary and CaseState as arguments, never reads an
## autoload, Region or a vector. Only outcome() may look at the truth: the offer
## lists and the link rule use known facts alone, so the accusation screen can
## never be used to read the answer.

const OUTCOMES := ["proven", "unproven", "wrong"]
const WRONG_PANIC_STEP := 15.0  # added to every zone's panic floor, once
const EPILOGUE_HOLD_TICKS := 150            # physics ticks between the Warden's fall and the epilogue (2.5 s at 60 Hz)
const APERTURE_FLAG := "aperture_page_seen" # Story.flags: the page "The Aperture Answers" has been read
const PILLARS := ["means", "opportunity", "motive"]
## The fact kind a clue must reveal to be offered for a pillar.
const PILLAR_KIND := {"means": "access", "opportunity": "alibi_true", "motive": "motive_doc"}


## Found clues the player may offer for a pillar: every found clue that reveals
## a fact of that pillar's kind about anyone (so the list never tells who).
## Clue ids, case order.
static func offerable(case: Dictionary, state: CaseState, pillar: String) -> Array:
	var out: Array = []
	if state == null or not PILLAR_KIND.has(pillar):
		return out
	var prefix := String(PILLAR_KIND[pillar]) + ":"
	for c in case.get("clues", []):
		if not state.found.has(c["id"]):
			continue
		for f in c["reveals"]:
			if String(f).begins_with(prefix):
				out.append(String(c["id"]))
				break
	return out


## Does this clue support this pillar against this suspect, by known facts only?
##   means: reveals access:<suspect>:<x> and x is that suspect's access to a method with a known trace
##   opportunity: reveals alibi_true:<suspect>:*, tod_true is known, nothing known clears them
##   motive: reveals motive_doc:*:<suspect>
static func link_holds(case: Dictionary, state: CaseState, suspect: String, pillar: String, clue_id: String) -> bool:
	if state == null or suspect == "" or clue_id == "" or not state.found.has(clue_id):
		return false
	if not offerable(case, state, pillar).has(clue_id):
		return false
	var c := CaseState.clue(case, clue_id)
	for f in c["reveals"]:
		var p := String(f).split(":")
		match pillar:
			"means":
				if p.size() > 2 and p[0] == "access" and p[1] == suspect:
					for m in CaseData.METHODS:
						var access: Dictionary = CaseData.METHODS[m].get("access", {})
						if String(access.get(suspect, "")) == p[2] and state.knows("trace:%s" % m):
							return true
			"opportunity":
				if p.size() > 2 and p[0] == "alibi_true" and p[1] == suspect:
					return state.knows("tod_true") and not state.knows("clears:%s" % suspect)
			"motive":
				if p.size() > 2 and p[0] == "motive_doc" and p[2] == suspect:
					return true
	return false


## "proven": right name and all three links hold. "unproven": right name, a link
## missing or not holding. "wrong": any other name. Called before state.accuse
## changes anything.
static func outcome(case: Dictionary, state: CaseState, suspect: String, links: Dictionary) -> String:
	if suspect != String(case["truth"]["culprit"]):
		return "wrong"
	for pillar in PILLARS:
		if not link_holds(case, state, suspect, pillar, String(links.get(pillar, ""))):
			return "unproven"
	return "proven"


## The first offerable clue per pillar that holds against the suspect ("" if
## none). The bot uses this.
static func best_links(case: Dictionary, state: CaseState, suspect: String) -> Dictionary:
	var out := {}
	for pillar in PILLARS:
		out[pillar] = ""
		for id in offerable(case, state, pillar):
			if link_holds(case, state, suspect, pillar, String(id)):
				out[pillar] = String(id)
				break
	return out


## Beats whose effects have not run yet: (flags.beats_applied, beat], in order.
static func pending_beats(flags: Dictionary, beat: int) -> Array:
	var out: Array = []
	for b in range(maxi(0, int(flags.get("beats_applied", 0))) + 1, mini(beat, BeatSheet.COUNT) + 1):
		out.append(b)
	return out


## "suspect|means_clue|opportunity_clue|motive_clue". Empty parts allowed.
static func pack_accusation(suspect: String, links: Dictionary) -> String:
	var parts: Array = [suspect]
	for pillar in PILLARS:
		parts.append(String(links.get(pillar, "")))
	return "|".join(parts)


## The reverse of pack_accusation: {"suspect", "links": {means, opportunity,
## motive}}. Missing parts read as "".
static func unpack_accusation(arg: String) -> Dictionary:
	var parts := arg.split("|")
	var links := {}
	for i in PILLARS.size():
		links[PILLARS[i]] = parts[i + 1] if parts.size() > i + 1 else ""
	return {"suspect": parts[0] if parts.size() > 0 else "", "links": links}


## Where the ending stands (M4-14). "" the case is not closed; "aperture" closed,
## the epilogue not read, the Warden standing; "epilogue" closed, not read, the
## Warden down (the epilogue is due); "done" the epilogue has been read.
## boss_defeated is true for a world with no Warden.
static func finale_stage(case_closed: bool, epilogue_seen: bool, boss_defeated: bool) -> String:
	if not case_closed:
		return ""
	if epilogue_seen:
		return "done"
	return "epilogue" if boss_defeated else "aperture"


## What main does when no story screen is open (M4-14): "aperture" open the page
## (stage "aperture" and flags has no true APERTURE_FLAG); "hold" count one tick
## (stage "epilogue" and hold_ticks > 0); "epilogue" open it (stage "epilogue"
## and hold_ticks <= 0); "" nothing. flags: Story.flags. Reads, never writes.
static func finale_due(stage: String, flags: Dictionary, hold_ticks: int) -> String:
	match stage:
		"aperture":
			return "" if bool(flags.get(APERTURE_FLAG, false)) else "aperture"
		"epilogue":
			return "hold" if hold_ticks > 0 else "epilogue"
	return ""

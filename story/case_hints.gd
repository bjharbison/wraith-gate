class_name CaseHints
extends RefCounted
## Story-mode detection hints (M2-11; spec docs/specs/M2-11.md). Pure logic
## over the case and the player's CaseState: no autoload, no node, no vectors,
## no RNG. Every input is the player's: found clues, the cards on the board, the
## links drawn and the facts known (CaseState.deduce). A hint only points at
## what that evidence already supports, never at anything the player has not
## found. The screens ask here; whether hints show is passed in, never read.

const FAILED_CHECKS_FOR_HINT := 3
const PILLAR_ORDER := ["cleared", "opportunity", "means", "motive"]


## CombatData.DIFFICULTY[difficulty]["hints"]; false for an unknown id.
static func enabled(difficulty: String) -> bool:
	if not CombatData.DIFFICULTY.has(difficulty):
		return false
	return bool(CombatData.DIFFICULTY[difficulty].get("hints", false))


## Two placed clue ids that can be linked and are not, or [] if there is no
## such pair. placed: clue ids on the board, in the order shown. links: the
## board's links as [[a, b], ...]. The pair is the first in placed order (by
## the later card, then the earlier), returned [earlier, later], so the same
## board always gives the same hint. Ids not found are never returned.
static func link_nudge(case: Dictionary, state: CaseState, placed: Array, links: Array) -> Array:
	if state == null or case.is_empty():
		return []
	var ids: Array = []
	for p in placed:
		var id := String(p)
		if state.found.has(id) and not ids.has(id):
			ids.append(id)
	var board := {"links": links}
	for j in range(1, ids.size()):
		for i in j:
			var a := String(ids[i])
			var b := String(ids[j])
			if BoardLogic.can_link(case, state, a, b) and BoardLogic.link_holds(case, a, b) \
					and not BoardLogic.has_link(board, a, b):
				return [a, b]
	return []


## Which part of a theory about this suspect does not hold, by known facts:
## "" until failed_checks >= FAILED_CHECKS_FOR_HINT; then the first of
## PILLAR_ORDER that fails in state.deduce(case)[suspect] ("cleared" means a
## clearing fact is known); "" if all three hold or the suspect is unknown.
static func weak_pillar(case: Dictionary, state: CaseState, suspect: String, failed_checks: int) -> String:
	if failed_checks < FAILED_CHECKS_FOR_HINT or state == null or not CaseData.SUSPECTS.has(suspect):
		return ""
	var d: Dictionary = state.deduce(case).get(suspect, {})
	if d.is_empty():
		return ""
	for p in PILLAR_ORDER:
		if p == "cleared":
			if bool(d["cleared"]):
				return p
		elif not bool(d[p]):
			return p
	return ""


## The text key for that pillar: "pillar_cleared", "pillar_opportunity",
## "pillar_means", "pillar_motive", or "".
static func pillar_key(pillar: String) -> String:
	return "pillar_" + pillar if PILLAR_ORDER.has(pillar) else ""


## Held clue ids that contradict an open lie of this person right now: exactly
## Interview.contradicting(case, state, person), or [] when hints are off. While
## it is not empty, what this person says is marked (the interview mark shows
## that what they say is contradicted, never by what). The one place the UI
## asks, so the on/off rule lives here.
static func contradicted_lines(case: Dictionary, state: CaseState, person: String, hints_on: bool) -> Array:
	if not hints_on or state == null or case.is_empty():
		return []
	return Interview.contradicting(case, state, person)

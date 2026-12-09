class_name BoardLogic
extends RefCounted
## Everything the Investigation Board decides (M2-6; spec docs/specs/M2-6.md).
## Pure: takes the case, the state and the board as arguments, never reads an
## autoload, a node, a vector or the truth. BoardScreen shows what this returns;
## StoryDirector.board_command is the board's one writer; M2-8 starts the
## accusation from board["theory"]; M2-11 reads linkable_pairs, weak_links,
## failed and the last check.
##
## Grouping is by fact kind only, so it says what a clue is about and never
## whether it is true of the culprit: a herring sits under Opportunity for the
## innocent it points at, exactly like real evidence.

const PILLARS := ["means", "opportunity", "motive"]
const GROUPS := ["means", "opportunity", "motive", "clears", "other"]
const CASE_PAGE := "case"       # clues about no suspect in particular
const THEORY_PAGE := "theory"


static func pages() -> Array:
	var out: Array = [CASE_PAGE]
	out.append_array(CaseData.SUSPECTS)
	out.append(THEORY_PAGE)
	return out


static func empty_theory() -> Dictionary:
	return {"suspect": "", "means": "", "opportunity": "", "motive": ""}


static func empty_board() -> Dictionary:
	return {"links": [], "theory": empty_theory(), "failed": 0}


## Who and what a clue is about, from the facts it reveals. No truth.
## Sorted ids: suspects, methods, "tod".
static func subjects(c: Dictionary) -> Array:
	var seen := {}
	for f in c.get("reveals", []):
		var p := String(f).split(":")
		var kind := p[0]
		if kind == "tod_true" or kind == "tod_reported":
			seen["tod"] = true
		elif kind == "motive_doc":
			if p.size() > 2 and CaseData.SUSPECTS.has(p[2]):
				seen[p[2]] = true
		elif p.size() > 1 and (CaseData.SUSPECTS.has(p[1]) or CaseData.METHODS.has(p[1])):
			seen[p[1]] = true
	var out: Array = seen.keys()
	out.sort()
	return out


## The groups from GROUPS this clue belongs to on suspect s's page, in GROUPS
## order. Empty when the clue bears on s in no way.
static func bears_on(c: Dictionary, suspect: String) -> Array:
	var got := {}
	var about := false  # some fact names s, so "other" can hold it
	for f in c.get("reveals", []):
		var p := String(f).split(":")
		var kind := p[0]
		var who := p[1] if p.size() > 1 else ""
		match kind:
			"access":
				if who == suspect:
					got["means"] = true
			"trace":
				var access: Dictionary = CaseData.METHODS.get(who, {}).get("access", {})
				if access.has(suspect):
					got["means"] = true
			"alibi_true", "alibi_claim", "seen", "herring":
				if who == suspect:
					got["opportunity"] = true
			"tod_true", "tod_reported":
				got["opportunity"] = true
			"motive_doc":
				if p.size() > 2 and p[2] == suspect:
					got["motive"] = true
			"secret":
				if who == suspect:
					got["motive"] = true
			"clears", "herring_explained":
				if who == suspect:
					got["clears"] = true
			"lie", "caught", "accomplice":
				if who == suspect:
					about = true
	if about and got.is_empty():
		got["other"] = true
	var out: Array = []
	for g in GROUPS:
		if got.has(g):
			out.append(g)
	return out


## Found clues, in case order.
static func found_clues(case: Dictionary, state: CaseState) -> Array:
	var out: Array = []
	if state == null:
		return out
	for c in case.get("clues", []):
		if state.found.has(c["id"]):
			out.append(c)
	return out


## Found clues for one page, grouped: [{"group", "clues": [clue, ...]}, ...] in
## GROUPS order; empty groups left out. The case page holds the found clues that
## bear on no suspect, in one group "other". The theory page has no clues.
static func page(case: Dictionary, state: CaseState, page_id: String) -> Array:
	var buckets := {}
	for g in GROUPS:
		buckets[g] = []
	for c in found_clues(case, state):
		if page_id == CASE_PAGE:
			if _on_no_suspect(c):
				buckets["other"].append(c)
		elif CaseData.SUSPECTS.has(page_id):
			for g in bears_on(c, page_id):
				buckets[g].append(c)
	var out: Array = []
	for g in GROUPS:
		if not (buckets[g] as Array).is_empty():
			out.append({"group": g, "clues": buckets[g]})
	return out


## Every found clue on a suspect's page, all groups, once each, in case order.
static func page_clues(case: Dictionary, state: CaseState, page_id: String) -> Array:
	var out: Array = []
	for c in found_clues(case, state):
		if page_id == CASE_PAGE:
			if _on_no_suspect(c):
				out.append(c)
		elif CaseData.SUSPECTS.has(page_id) and not bears_on(c, page_id).is_empty():
			out.append(c)
	return out


static func _on_no_suspect(c: Dictionary) -> bool:
	for s in CaseData.SUSPECTS:
		if not bears_on(c, s).is_empty():
			return false
	return true


static func _is_found(case: Dictionary, state: CaseState, id: String) -> bool:
	return state != null and id != "" and state.found.has(id) and not CaseState.clue(case, id).is_empty()


# --- links ---------------------------------------------------------------------------

static func can_link(case: Dictionary, state: CaseState, a: String, b: String) -> bool:
	return a != b and _is_found(case, state, a) and _is_found(case, state, b)


## The two clues share at least one subject. Computed, never stored.
static func link_holds(case: Dictionary, a: String, b: String) -> bool:
	var sa := subjects(CaseState.clue(case, a))
	for s in subjects(CaseState.clue(case, b)):
		if sa.has(s):
			return true
	return false


static func _pair(a: String, b: String) -> Array:
	return [a, b] if a < b else [b, a]


static func has_link(board: Dictionary, a: String, b: String) -> bool:
	var want := _pair(a, b)
	for l in board.get("links", []):
		if l is Array and l.size() == 2 and String(l[0]) == want[0] and String(l[1]) == want[1]:
			return true
	return false


## Adds the sorted pair, or removes it when present; keeps links sorted. False
## (and no change) when can_link is false.
static func toggle_link(case: Dictionary, state: CaseState, board: Dictionary, a: String, b: String) -> bool:
	if not can_link(case, state, a, b):
		return false
	var want := _pair(a, b)
	var links: Array = []
	var removed := false
	for l in board.get("links", []):
		if l is Array and l.size() == 2 and String(l[0]) == want[0] and String(l[1]) == want[1]:
			removed = true
			continue
		links.append(l)
	if not removed:
		links.append(want)
	links.sort_custom(_pair_less)
	board["links"] = links
	return true


static func _pair_less(x: Array, y: Array) -> bool:
	if String(x[0]) != String(y[0]):
		return String(x[0]) < String(y[0])
	return String(x[1]) < String(y[1])


## How many links touch this clue.
static func link_count(board: Dictionary, id: String) -> int:
	var n := 0
	for l in board.get("links", []):
		if l is Array and (String(l[0]) == id or String(l[1]) == id):
			n += 1
	return n


## Pairs of found clues that share a subject and are not linked yet (M2-11's
## nudge), sorted pairs in case order.
static func linkable_pairs(case: Dictionary, state: CaseState, board: Dictionary) -> Array:
	var out: Array = []
	var found := found_clues(case, state)
	for i in found.size():
		for j in range(i + 1, found.size()):
			var a := String(found[i]["id"])
			var b := String(found[j]["id"])
			if link_holds(case, a, b) and not has_link(board, a, b):
				out.append(_pair(a, b))
	return out


## Links on the board that do not hold (M2-11, after three failed checks).
static func weak_links(case: Dictionary, board: Dictionary) -> Array:
	var out: Array = []
	for l in board.get("links", []):
		if l is Array and l.size() == 2 and not link_holds(case, String(l[0]), String(l[1])):
			out.append([String(l[0]), String(l[1])])
	return out


# --- the theory ----------------------------------------------------------------------

## Accepts a suspect in CaseData.SUSPECTS or "" and, per pillar, "" or a found
## clue id. False and no change otherwise.
static func set_theory(case: Dictionary, state: CaseState, board: Dictionary, theory: Dictionary) -> bool:
	var suspect := String(theory.get("suspect", ""))
	if suspect != "" and not CaseData.SUSPECTS.has(suspect):
		return false
	var out := {"suspect": suspect}
	for p in PILLARS:
		var id := String(theory.get(p, ""))
		if id != "" and not _is_found(case, state, id):
			return false
		out[p] = id
	board["theory"] = out
	return true


## {"suspect", "holds", "cleared", "pillars": {pillar: verdict}} with verdict
## "holds", "unsupported", "wrong_clue" or "empty". {} when no suspect is chosen.
## Reads CaseState.deduce (known facts only) and the clues offered, never the truth.
static func check_theory(case: Dictionary, state: CaseState, board: Dictionary) -> Dictionary:
	var theory: Dictionary = board.get("theory", {})
	var suspect := String(theory.get("suspect", ""))
	if state == null or not CaseData.SUSPECTS.has(suspect):
		return {}
	var d: Dictionary = state.deduce(case)[suspect]
	var verdicts := {}
	var all_hold := true
	for p in PILLARS:
		var id := String(theory.get(p, ""))
		var v := "holds"
		if id == "":
			v = "empty"
		elif not bool(d[p]):
			v = "unsupported"
		elif not bears_on(CaseState.clue(case, id), suspect).has(p):
			v = "wrong_clue"
		verdicts[p] = v
		if v != "holds":
			all_hold = false
	var cleared := bool(d["cleared"])
	return {"suspect": suspect, "holds": all_hold and not cleared, "cleared": cleared, "pillars": verdicts}


## A copy with unknown or unfound clue ids, unknown suspects and malformed pairs
## removed; links sorted and unique; failed a whole number >= 0. Keys this item
## does not know are kept as they are.
static func clean(case: Dictionary, state: CaseState, board: Dictionary) -> Dictionary:
	var out := empty_board()
	for k in board.keys():
		if not out.has(k):
			var v = board[k]
			out[k] = v.duplicate(true) if typeof(v) in [TYPE_ARRAY, TYPE_DICTIONARY] else v
	var links: Array = []
	var given = board.get("links", [])
	if given is Array:
		for l in given:
			if not (l is Array) or l.size() != 2:
				continue
			var a := String(l[0])
			var b := String(l[1])
			if not can_link(case, state, a, b):
				continue
			var pair := _pair(a, b)
			var dup := false
			for have in links:
				if have[0] == pair[0] and have[1] == pair[1]:
					dup = true
			if not dup:
				links.append(pair)
	links.sort_custom(_pair_less)
	out["links"] = links
	var t = board.get("theory", {})
	if t is Dictionary:
		var suspect := String(t.get("suspect", ""))
		out["theory"]["suspect"] = suspect if CaseData.SUSPECTS.has(suspect) else ""
		for p in PILLARS:
			var id := String(t.get(p, ""))
			out["theory"][p] = id if _is_found(case, state, id) else ""
	var failed = board.get("failed", 0)
	out["failed"] = maxi(0, int(failed)) if (failed is int or failed is float) else 0
	return out


## "kade|c_access_second|c_herring_second|"
static func encode_theory(theory: Dictionary) -> String:
	var parts: Array = [String(theory.get("suspect", ""))]
	for p in PILLARS:
		parts.append(String(theory.get(p, "")))
	return "|".join(parts)


## {} when the arg does not have four parts.
static func decode_theory(arg: String) -> Dictionary:
	var parts := arg.split("|")
	if parts.size() != 4:
		return {}
	return {"suspect": parts[0], "means": parts[1], "opportunity": parts[2], "motive": parts[3]}

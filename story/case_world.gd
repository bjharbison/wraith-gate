class_name CaseWorld
extends RefCounted
## Where the case's clues are in the world (M2-5; spec docs/specs/M2-5.md).
## The only place a clue becomes a tile, and the only reach rule: the player's
## Interact (main.gd), the bot and replays (BotRunner) all find a clue from the
## world through try_find. Not one of the pure case files: it reads Region and
## Interior layouts and Iso, but no autoload and no node.

const REACH := 1.6  # tiles from a point's cell centre
## Sources whose points open the examine view (M2-4: talk clues are found by
## talking to the person; M2-7: interview clues by presenting evidence to
## them). M2-6: a board point (Clay's desk) is still asked here, but main opens
## the Investigation Board on it; its clue is found by a check run there.
const EXAMINE_SOURCES := ["site", "record", "board"]

var region: Region
var interiors := {}  # id -> Interior (pass WorldSpaces.interiors)


func setup(p_region: Region, p_interiors: Dictionary) -> void:
	region = p_region
	interiors = p_interiors


## One clue's point, whether or not it is available. {} if it cannot be placed.
## {"clue", "source", "kind", "space", "cell": Vector2i, "person"}
func point(c: Dictionary) -> Dictionary:
	if region == null or c.is_empty():
		return {}
	var zone := String(c.get("zone", ""))
	var place := String(c.get("place", ""))
	var source := CaseData.source_kind(String(c.get("source", "")))
	var at := {}
	if source == "site":
		at = _site_cell(zone, int(c.get("site", -1)))
	else:
		at = place_cell(zone, place)
	if at.is_empty():
		return {}
	return {"clue": String(c["id"]), "source": source, "kind": String(c.get("kind", "")),
		"space": at["space"], "cell": at["cell"], "person": CaseData.source_person(String(c.get("source", "")))}


## Where a landmark of a zone or interior is: {"space", "cell"}. Place "" in an
## interior with no layout gives that interior's street door (space ""); in a
## room with a "clue_place" that landmark, else one tile inside its exit. {} if
## unknown. point() is built on it; M2-4 uses it to stand people where they
## have no clue to give.
func place_cell(zone: String, place: String) -> Dictionary:
	if region == null:
		return {}
	var door := region.door(zone)
	if not door.is_empty():
		if not interiors.has(zone):
			return {"space": "", "cell": door["cell"]}
		var room: Interior = interiors[zone]
		# A room may name where its clues with no place lie (M3-9: Sublevel
		# Seven's override console; M3-10 reads the same key for the Lantern).
		if place == "":
			place = String(room.layout.get("clue_place", ""))
		if place != "":
			var mark := room.landmark(place)
			return {} if mark.is_empty() else {"space": zone, "cell": mark["cell"]}
		var exits := room.exits()
		if exits.is_empty():
			return {}
		return {"space": zone, "cell": Vector2i(exits[0]) + Vector2i(0, -1)}
	if not region.has_zone(zone) or place == "":
		return {}
	var mark := region.landmark(place)
	if mark.is_empty() or String(mark.get("zone", "")) != zone:
		return {}
	return {"space": "", "cell": mark["cell"]}


func _site_cell(zone: String, site: int) -> Dictionary:
	var door := region.door(zone)
	if not door.is_empty():
		if not interiors.has(zone):
			return {"space": "", "cell": door["cell"]}
		var room_sites: Array = interiors[zone].layout.get("evidence_sites", [])
		if site < 0 or site >= room_sites.size():
			return {}
		return {"space": zone, "cell": room_sites[site]}
	if not region.has_zone(zone):
		return {}
	var sites: Array = region.layout(zone).get("evidence_sites", [])
	if site < 0 or site >= sites.size():
		return {}
	return {"space": "", "cell": sites[site]}


## Points of every clue CaseState.available(case) returns, in case order.
func points(case: Dictionary, state: CaseState) -> Array:
	var out: Array = []
	if state == null or case.is_empty():
		return out
	for c in state.available(case):
		var pt := point(c)
		if not pt.is_empty():
			out.append(pt)
	return out


## Points of every clue in the case (tests, the bot's reachability check).
func all_points(case: Dictionary) -> Array:
	var out: Array = []
	for c in case.get("clues", []):
		var pt := point(c)
		if not pt.is_empty():
			out.append(pt)
	return out


func in_reach(pt: Dictionary, space: String, pos: Vector2) -> bool:
	if pt.is_empty() or String(pt["space"]) != space:
		return false
	return pos.distance_to(Iso.cell_center(pt["cell"])) <= REACH


## The nearest available point in reach, {} if none. sources: [] = any. On a
## tie the earlier clue in case order wins.
func point_in_reach(case: Dictionary, state: CaseState, space: String, pos: Vector2, sources: Array = []) -> Dictionary:
	var best := {}
	var best_d := INF
	for pt in points(case, state):
		if not sources.is_empty() and not sources.has(pt["source"]):
			continue
		if not in_reach(pt, space, pos):
			continue
		var d := pos.distance_to(Iso.cell_center(pt["cell"]))
		if d < best_d:
			best = pt
			best_d = d
	return best


## Availability and reach, then story.find_clue(clue_id). The one way a clue is
## found from the world. Does not check is_calm: callers do.
func try_find(story: StoryDirector, clue_id: String, space: String, pos: Vector2) -> bool:
	if story == null or story.state == null:
		return false
	var c := CaseState.clue(story.case, clue_id)
	if c.is_empty() or not story.state.is_available(story.case, c):
		return false
	if not in_reach(point(c), space, pos):
		return false
	return story.find_clue(clue_id)


## Clay may open a story screen: up, no action running, not dashing (the door
## rule in WorldSpaces.step) and no living enemy with aggro.
static func is_calm(combat: CombatSystem) -> bool:
	if combat == null:
		return false
	var p: Dictionary = combat.player
	if float(p["hp"]) <= 0.0 or not Dictionary(p["action"]).is_empty() or int(p["dash_frames"]) > 0:
		return false
	for e in combat.enemies:
		if e["alive"] and e["aggro"]:
			return false
	return true


## What one Interact press does about clues: the point it opens, or {}. Shared
## by main.gd (which then clears input["interact"] so the same press cannot
## also take a door: a clue point beats a door) and the tests.
static func interact_point(world: CaseWorld, story: StoryDirector, combat: CombatSystem, space: String,
		input: Dictionary, sources: Array = []) -> Dictionary:
	if world == null or story == null or story.state == null or not bool(input.get("interact", false)):
		return {}
	if not is_calm(combat):
		return {}
	return world.point_in_reach(story.case, story.state, space, combat.player["pos"], sources)


## CasePeople.where with each row placed: "space" and "cell" added. Rows whose
## place has no cell are dropped (M2-4).
func people_rows(case: Dictionary, state: CaseState) -> Array:
	var out: Array = []
	for r in CasePeople.where(case, state):
		var at := place_cell(String(r["zone"]), String(r["place"]))
		if at.is_empty():
			continue
		var row: Dictionary = r.duplicate()
		row["space"] = at["space"]
		row["cell"] = at["cell"]
		out.append(row)
	return out


## The nearest placed person in reach in this space, {} if none. On a tie the
## earlier row wins.
func person_in_reach(case: Dictionary, state: CaseState, space: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for r in people_rows(case, state):
		if not in_reach(r, space, pos):
			continue
		var d := pos.distance_to(Iso.cell_center(r["cell"]))
		if d < best_d:
			best = r
			best_d = d
	return best


## What one Interact press does about people (M2-4): the row of the person it
## starts a conversation with, or {}. Same calm rule as interact_point. main
## asks after the examine points and before the doors.
static func talk_row(world: CaseWorld, story: StoryDirector, combat: CombatSystem, space: String,
		input: Dictionary) -> Dictionary:
	if world == null or story == null or story.state == null or not bool(input.get("interact", false)):
		return {}
	if not is_calm(combat):
		return {}
	return world.person_in_reach(story.case, story.state, space, combat.player["pos"])


## The Investigation Board may open (M2-6): a case, not paused, not downed, no
## bot at the wheel, no other story screen, and calm (an aggro enemy refuses it).
static func can_open_board(story: StoryDirector, combat: CombatSystem, paused: bool, downed: bool,
		has_bot: bool, story_screen: String) -> bool:
	if story == null or story.state == null or paused or downed or has_bot or story_screen != "":
		return false
	return is_calm(combat)


## One "theory" command and the desk rule (M2-6), shared by main and the tests.
## command is main.story_command or BotRunner.story_command (so both are
## recorded when a bot records). When the command ran a check, whatever its
## verdict, every unfound board clue is asked for with "find": CaseWorld.try_find
## refuses it unless it is available and Clay is in reach of its point (his desk).
## {"ok": the theory command took, "found": the board clue found, or ""}.
static func run_theory(command: Callable, story: StoryDirector, arg: String) -> Dictionary:
	if story == null or story.state == null or not bool(command.call("theory", arg)):
		return {"ok": false, "found": ""}
	if story.last_check.is_empty():
		return {"ok": true, "found": ""}
	for c in story.case.get("clues", []):
		if CaseData.source_kind(String(c["source"])) != "board" or story.state.found.has(c["id"]):
			continue
		if bool(command.call("find", String(c["id"]))):
			return {"ok": true, "found": String(c["id"])}
	return {"ok": true, "found": ""}


## Where the accusation is made (M2-8): the point of the clue that reveals a
## fact the accusation opens on (the decisive trace). Since M3-9 that is the
## override console in Sublevel Seven's antechamber. {} if the case has none.
func accusation_point(case: Dictionary) -> Dictionary:
	var opens: Array = case.get("accusation", {}).get("opens_on", [])
	for c in case.get("clues", []):
		for f in c["reveals"]:
			if opens.has(String(f)):
				return point(c)
	return {}


## Interact here opens the accusation (M2-8): the accusation is open
## (CaseState.can_accuse), Clay is calm (no enemy aggro: contract rule 4) and
## in reach of the accusation point.
static func accuse_open(world: CaseWorld, story: StoryDirector, combat: CombatSystem, space: String, pos: Vector2) -> bool:
	if world == null or story == null or story.state == null or not story.state.can_accuse(story.case):
		return false
	if not is_calm(combat):
		return false
	return world.in_reach(world.accusation_point(story.case), space, pos)

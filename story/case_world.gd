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
## M3-4: who is where now. When valid, person_in_reach (and so talk_row) asks
## it for the rows instead of people_rows(case, state): main hands in its
## per-frame rows with the side roster and the city's moods. Unset (tests,
## the bot) keeps the old rule.
var rows_source: Callable
## M3-3: the side characters a quest's outcome has taken out of the city
## (StoryDirector.fated; bind_world hands it in). A talk clue whose holder is
## among them is found as a record at the clue's "fallback" landmark (or where they stood)
## (bible section 8: a side character makes the case easier, never possible),
## so a broken promise can never strand the case. Unset or empty changes nothing.
var absent_source: Callable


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
	var person := CaseData.source_person(String(c.get("source", "")))
	var at := {}
	if source == "talk" and is_absent(person):
		# The holder is gone: the same facts lie on record at the fallback
		# landmark, or where the holder used to stand when the clue names none
		# (never a required clue: validator rule 2). Nothing is lost with them.
		var fallback := String(c.get("fallback", ""))
		at = place_cell(CaseData.zone_of_place(fallback), fallback) if fallback != "" else place_cell(zone, place)
		if at.is_empty():
			return {}
		return {"clue": String(c["id"]), "source": "record", "kind": String(c.get("kind", "")),
			"space": at["space"], "cell": at["cell"], "person": ""}
	if source == "site":
		at = _site_cell(zone, int(c.get("site", -1)))
	else:
		at = place_cell(zone, place)
	if at.is_empty():
		return {}
	return {"clue": String(c["id"]), "source": source, "kind": String(c.get("kind", "")),
		"space": at["space"], "cell": at["cell"], "person": person}


## M3-3: true when a quest's outcome has taken this side character away.
func is_absent(person: String) -> bool:
	if person == "" or not absent_source.is_valid():
		return false
	return Array(absent_source.call()).has(person)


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
		# Seven's override console; M3-10: Okafor's booth in the Lantern).
		if place == "" and room.clue_place() != "":
			place = room.clue_place()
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


## M3-5: every landmark a quest goal may name, {zone or interior id:
## [landmark ids]} (what Quests.check is given).
func quest_places() -> Dictionary:
	var out := {}
	if region == null:
		return out
	for z in region.zone_ids():
		out[String(z)] = region.landmark_names(String(z))
	for id in interiors:
		var room: Interior = interiors[id]
		out[String(id)] = (room.layout.get("landmarks", {}) as Dictionary).keys()
	return out


## M3-5: the fetch points of active quests whose current step is a fetch:
## [{"quest", "step", "space", "cell"}], slate order.
func quest_points(slate: Dictionary, quests: Dictionary) -> Array:
	var out: Array = []
	for id in Quests.ids(slate):
		if not quests.has(id):
			continue
		var step := Quests.current_step(Quests.quest(slate, id), quests[id])
		var goal: Dictionary = step.get("goal", {})
		if String(goal.get("kind", "")) != "fetch":
			continue
		var at := place_cell(String(goal.get("zone", "")), String(goal.get("place", "")))
		if at.is_empty():
			continue
		out.append({"quest": id, "step": String(step["id"]), "space": at["space"], "cell": at["cell"]})
	return out


## The nearest fetch point in reach (the reach examine points use), {} if none.
func quest_point_in_reach(slate: Dictionary, quests: Dictionary, space: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for pt in quest_points(slate, quests):
		if not in_reach(pt, space, pos):
			continue
		var d := pos.distance_to(Iso.cell_center(pt["cell"]))
		if d < best_d:
			best = pt
			best_d = d
	return best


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
## place has no cell are dropped (M2-4). side and more go to CasePeople.where
## (M3-4). Then every row after the first on one space and cell gets its own
## cell from stand_cells, in row order, and gains "stand": true. A row with a
## clue is placed first on its cell and never moves (its clue is found from
## there); two clue holders on one place still share it (the view sets them
## apart, as before M3-4).
func people_rows(case: Dictionary, state: CaseState, side: Array = [], more: Dictionary = {}) -> Array:
	var placed: Array = []
	for r in CasePeople.where(case, state, side, more):
		var at := place_cell(String(r["zone"]), String(r["place"]))
		if at.is_empty():
			continue
		var row: Dictionary = r.duplicate()
		row["space"] = at["space"]
		row["cell"] = at["cell"]
		placed.append(row)
	if side.is_empty():
		return placed  # the old rule, byte for byte
	var taken := {}  # [space, cell] -> true
	var anchors := {}  # [space, cell] -> true: someone already stands on the place
	for row in placed:
		if String(row["clue"]) != "":
			taken[[row["space"], row["cell"]]] = true
			anchors[[row["space"], row["cell"]]] = true
	for row in placed:
		var key := [row["space"], row["cell"]]
		if String(row["clue"]) != "":
			continue
		if not anchors.has(key):
			anchors[key] = true
			taken[key] = true
			continue
		for c in stand_cells(String(row["space"]), row["cell"], 24):
			if not taken.has([row["space"], c]):
				row["cell"] = c
				row["stand"] = true
				taken[[row["space"], c]] = true
				break
	return placed


## n free tiles for people around a landmark cell (M3-4): walkable, in the
## same space, not the cell itself, not a door or exit tile, nearest first
## (Chebyshev rings 1, 2, 3; inside a ring the nearer tiles first, then by y,
## then x). Fewer than n when
## the rings run out.
func stand_cells(space: String, cell: Vector2i, n: int) -> Array:
	var out: Array = []
	var grid: WorldGrid = null
	var room: Interior = null
	if space == "":
		grid = region.grid if region != null else null
	elif interiors.has(space):
		room = interiors[space]
		grid = room.grid
	if grid == null or n <= 0:
		return out
	var doors := {}
	if room == null:
		for d in region.data.get("doors", []):
			doors[Vector2i(d["cell"])] = true
	for ring in range(1, 4):
		var cells: Array = []
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) == ring:
					cells.append(cell + Vector2i(dx, dy))
		# Side tiles before corners (a corner behind the place hides the person
		# from the camera), then by y, then x. M3-4 spec said y then x only.
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da := (a - cell).length_squared()
			var db := (b - cell).length_squared()
			if da != db:
				return da < db
			return a.y < b.y or (a.y == b.y and a.x < b.x))
		for c in cells:
			if not grid.is_walkable(c) or doors.has(c) or (room != null and room.is_exit(c)):
				continue
			out.append(c)
			if out.size() >= n:
				return out
	return out


## The nearest placed person in reach in this space, {} if none. On a tie the
## earlier row wins. Reads rows_source when it is set (M3-4).
func person_in_reach(case: Dictionary, state: CaseState, space: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	var rows: Array = rows_source.call() if rows_source.is_valid() else people_rows(case, state)
	for r in rows:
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


## A seller's point (M4-12): {"id", "space", "cell": Vector2i}; {} when it
## cannot be placed. The cell is the landmark's cell plus the row's offset when
## that tile is walkable in the space's grid, else the landmark's cell.
func vendor_point(vendor_id: String) -> Dictionary:
	if region == null or not CombatData.VENDORS.has(vendor_id):
		return {}
	var V: Dictionary = CombatData.VENDORS[vendor_id]
	var space_id := String(V["space"])
	var at := place_cell(space_id, String(V["place"]))
	if at.is_empty():
		return {}
	if not region.has_zone(space_id) and String(at["space"]) != space_id:
		return {}  # a world built without that room: place_cell answered with the street door
	var grid: WorldGrid = null
	if String(at["space"]) == "":
		grid = region.grid
	elif interiors.has(String(at["space"])):
		grid = (interiors[String(at["space"])] as Interior).grid
	var off: Array = V.get("offset", [0, 0])
	var cell: Vector2i = at["cell"]
	var moved := cell + Vector2i(int(off[0]), int(off[1]))
	if grid != null and grid.is_walkable(moved):
		cell = moved
	return {"id": vendor_id, "space": String(at["space"]), "cell": cell}


## Every seller's point, VENDORS order (M4-12).
func vendor_points() -> Array:
	var out: Array = []
	for id in CombatData.VENDORS:
		var pt := vendor_point(String(id))
		if not pt.is_empty():
			out.append(pt)
	return out


## The nearest seller's point in reach (REACH, in_reach), open or shut; {} if none.
func vendor_in_reach(space: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for pt in vendor_points():
		if not in_reach(pt, space, pos):
			continue
		var d := pos.distance_to(Iso.cell_center(pt["cell"]))
		if d < best_d:
			best = pt
			best_d = d
	return best


## Open (M4-12): one of rows has "person" == keeper, "zone" == the vendor's
## space and "place" == the vendor's place. rows: people_rows with the side
## cast. Pure. Compares zone and place, not the cell: a keeper moved to a stand
## cell is still at their post.
static func vendor_open(vendor_id: String, rows: Array) -> bool:
	if not CombatData.VENDORS.has(vendor_id):
		return false
	var V: Dictionary = CombatData.VENDORS[vendor_id]
	for r in rows:
		if String(r.get("person", "")) == String(V["keeper"]) and String(r.get("zone", "")) == String(V["space"]) \
				and String(r.get("place", "")) == String(V["place"]):
			return true
	return false


## A person in reach has something for Clay (M4-12): a clue to give or to be
## pressed for, or the person is a key of wanted (Quests.people_wanted).
static func has_for_clay(row: Dictionary, wanted: Dictionary) -> bool:
	if row.is_empty():
		return false
	return String(row.get("clue", "")) != "" or wanted.has(String(row.get("person", "")))


## What one Interact press means where a person and a seller's point may both
## be in reach (M4-12): "talk", "vend" or "". row: person_in_reach or {};
## vend: {} or {"id", ..., "open": bool}.
static func interact_choice(row: Dictionary, wanted: Dictionary, vend: Dictionary) -> String:
	if not row.is_empty() and has_for_clay(row, wanted):
		return "talk"
	if not vend.is_empty() and bool(vend.get("open", false)):
		return "vend"
	if not row.is_empty():
		return "talk"
	return ""


## The one way a meal is bought (M4-12): main and BotRunner both call it for
## the "buy" story command. Reach, calm and open are checked here, so a replay
## that buys out of reach is refused.
static func buy(world: CaseWorld, combat: CombatSystem, rows: Array, space: String, vendor_id: String) -> Dictionary:
	var no := {"ok": false, "why": "unknown", "price": 0, "healed": 0.0}
	if world == null or combat == null or not CombatData.VENDORS.has(vendor_id):
		return no
	var pt := world.vendor_point(vendor_id)
	if pt.is_empty():
		return no
	if not world.in_reach(pt, space, combat.player["pos"]):
		no["why"] = "reach"
		return no
	if not is_calm(combat):
		no["why"] = "busy"
		return no
	return combat.buy_meal(vendor_id, vendor_open(vendor_id, rows))


## Points to mark now (M4-12): every vendor_points() row whose seller is open
## and where combat.meal_check(id, true) is ok. [{"id", "space", "cell"}].
func vend_marks(combat: CombatSystem, rows: Array) -> Array:
	var out: Array = []
	if combat == null:
		return out
	for pt in vendor_points():
		if vendor_open(String(pt["id"]), rows) and bool(combat.meal_check(String(pt["id"]), true)["ok"]):
			out.append(pt)
	return out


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

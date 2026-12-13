class_name BotPlayer
extends RefCounted
## A player that needs no human. Produces the same input dictionary a person
## does, from a small goal planner: survive, fight, collect, clear, done.
## Reads simulation state and never writes it. Uses no RNG.
## Generation 2 (M2-9): once the runner binds the world's spaces and CaseWorld
## (bind_case), the bot plays the case as a person must: it walks to each clue's
## point, through doors, and asks for one story command at a time
## (next_command): find, present, theory, accuse. It reads a clue's "required",
## "requires" and "source" and what the player knows; never the case's truth.

const SURVIVE_HP := 0.35
const SURVIVE_ENTER := 6.0
const SURVIVE_LEAVE := 9.0
const FIGHT_MARGIN := 2.0
const FIGHT_KEEP := 4.0  # a chosen fight target is kept out to aggro + this (no LOS needed)
const REPATH := 20
const TARGET_REFRESH := 20  # ticks between collect-target re-evaluations
const UNREACHABLE_TRIES := 2
const HEAL_SEEK := 0.6  # look for a cell below this fraction of max hp (M1-15)
const HEAL_RANGE := 16.0  # tiles, straight line
const COMPASS := [
	Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1),
	Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1),
]

var combat: CombatSystem
var grid: WorldGrid
var story: StoryDirector
var clear_all := false
## opts["use_hack"] (M3-7, default true): false plays exactly as before the Cyberdeck.
var use_hack := true
## opts["use_perks"] (M3-8, default true): false never picks a perk, so the
## run plays exactly as before level-up choices existed.
var use_perks := true
## M3-8: fixed, not seeded; it favours survival.
const PERK_PRIORITY := ["thick_coat", "vital", "hot_cell", "quick_step", "second_wind", "keen_edge", "long_stride", "finders_fee"]
## opts["until_boss"] (M3-9): the run is done once the Aperture Warden is in the
## ledger, and in Sublevel Seven the bot fights it (the "boss" goal).
var until_boss := false
const BOSS_BAND := 6.5  # tiles from a pylon or the Warden: inside the pulse's reach, outside the nova
const BOSS_START_CELL := Vector2i(14, 14)  # across the trigger
const BOSS_SPOT_REFRESH := 30
var _boss_spot := Vector2(INF, INF)
var _boss_spot_for := ""
var _boss_spot_refresh := 0

var _path: Array = []
var _path_goal := Vector2(INF, INF)
var _repath := 0
var _surviving := false
var _collect_id := ""
var _collect_refresh := 0
var _empty_paths := {}  # evidence id -> consecutive empty find_path results
var _blocked_id := ""
var _goal := {}
var _fight_id := ""
var _goal_frame := -1
var _heal_id := ""
var _heal_refresh := 0

## Case mode (M2-9). Set by bind_case.
var case_mode := false
## opts["case"]: name a suspect once the accusation is ready. Without it the bot
## stops there (done) after taking whatever optional clue is still open.
var accuse := false
var spaces: WorldSpaces = null
var case_world: CaseWorld = null
var region: Region = null
var _case := {}  # the chosen point plus "command" (and "accuse" for the Finale)
var _case_refresh := 0
var _space_seen := ""

## opts["quests"] (M3-13): keep every promise on the slate. Off = the bot before this item.
var keep_promises := false
## () -> Array of CaseWorld.people_rows rows. The runner hands in its own (bind_people).
var people: Callable
const QUEST_URGENT_BEATS := 2   # a deadline this many beats away or nearer comes before every clue
const QUEST_TRIES := 3          # refusals of one quest's command in one beat before it is left alone
var _quest_refused := {}        # quest id -> [beat, count]
var _quest_enemy := {}          # quest id -> the clear target chosen (kept while it lives)
var _rows_key: Array = []
var _rows_cache: Array = []


func _init(p_combat: CombatSystem, p_grid: WorldGrid, p_story: StoryDirector, p_opts: Dictionary = {}) -> void:
	combat = p_combat
	grid = p_grid
	story = p_story
	clear_all = bool(p_opts.get("clear_all", false))
	accuse = bool(p_opts.get("case", false))
	use_hack = bool(p_opts.get("use_hack", true))
	use_perks = bool(p_opts.get("use_perks", true))
	until_boss = bool(p_opts.get("until_boss", false))
	keep_promises = bool(p_opts.get("quests", false)) and bool(p_opts.get("case", false))


## Generation 2 (M2-9): the runner hands over the world's spaces and CaseWorld.
## From then on the bot plays the case (no-op without a case).
func bind_case(p_spaces: WorldSpaces, p_world: CaseWorld) -> void:
	spaces = p_spaces
	case_world = p_world
	region = p_spaces.region if p_spaces != null else null
	case_mode = spaces != null and case_world != null and story.state != null
	if case_mode:
		_space_seen = spaces.current


## Drops cached paths and targets (the runner calls this after a restore).
func reset() -> void:
	_path = []
	_path_goal = Vector2(INF, INF)
	_repath = 0
	_surviving = false
	_collect_id = ""
	_collect_refresh = 0
	_goal = {}
	_goal_frame = -1
	_fight_id = ""
	_heal_id = ""
	_heal_refresh = 0
	_case = {}
	_case_refresh = 0
	_boss_spot_for = ""
	_boss_spot_refresh = 0
	if case_mode:
		_space_seen = spaces.current


func is_done() -> bool:
	return goal()["kind"] == "done"


## {"kind": "survive|fight|heal|collect|wait|clear|done|blocked", "target": Vector2, "id": String}
## Evaluated once per simulation frame; later calls in the same frame reuse it.
func goal() -> Dictionary:
	if _goal_frame == combat.frame and not _goal.is_empty():
		return _goal
	if case_mode:
		_follow_space()
	_goal = _choose_case() if case_mode else _choose()
	_goal_frame = combat.frame
	return _goal


func _choose() -> Dictionary:
	var p: Dictionary = combat.player
	if _all_collected() and (not clear_all or _nearest_hostile(INF) == null):
		return {"kind": "done", "target": p["pos"], "id": ""}
	if _blocked_id != "":
		return {"kind": "blocked", "target": p["pos"], "id": _blocked_id}

	var threat = _nearest_aggro(SURVIVE_LEAVE)
	var low: bool = p["hp"] < p["max_hp"] * SURVIVE_HP
	if not low or threat == null:
		_surviving = false
	elif not _surviving and p["pos"].distance_to(threat["pos"]) <= SURVIVE_ENTER:
		_surviving = true
	if _surviving:
		return {"kind": "survive", "target": threat["pos"], "id": threat["id"]}

	var foe = _fight_target()
	if foe != null:
		return {"kind": "fight", "target": foe["pos"], "id": foe["id"]}

	var pk := _heal_target()
	if not pk.is_empty():
		return {"kind": "heal", "target": pk["pos"], "id": pk["id"]}

	if not _all_collected():
		var ev := _collect_target()
		if _blocked_id != "":
			return {"kind": "blocked", "target": p["pos"], "id": _blocked_id}
		if not ev.is_empty():
			var c := Vector2i(int(ev["cell"][0]), int(ev["cell"][1]))
			return {"kind": "collect", "target": Iso.cell_center(c), "id": ev["id"]}
		if story.state != null:
			# Generation 2: only off-street clues are open; the runner takes
			# them on its next calm tick (M2-5's grant). Stand still meanwhile.
			return {"kind": "wait", "target": p["pos"], "id": ""}

	if clear_all:
		var h = _nearest_hostile(INF)
		if h != null and h["state"] == "vanish":
			return {"kind": "wait", "target": p["pos"], "id": ""}  # M3-10: never chase a fade
		if h != null:
			return {"kind": "clear", "target": h["pos"], "id": h["id"]}
	return {"kind": "done", "target": p["pos"], "id": ""}


## Raw input; the runner quantizes it. Adds the level-up pick (M3-8): the
## runner never pauses for an offer.
func next_input() -> Dictionary:
	var input := _next_move()
	input["pick"] = pick_slot()
	return input


## The slot of the offered perk that comes first in PERK_PRIORITY; 0 when
## nothing is pending (or use_perks is off).
func pick_slot() -> int:
	if not use_perks or combat.pending_choices() == 0:
		return 0
	var offer := combat.current_offer()
	for id in PERK_PRIORITY:
		var i := offer.find(id)
		if i >= 0:
			return i + 1
	return 1 if not offer.is_empty() else 0


func _next_move() -> Dictionary:
	var g := goal()
	match g["kind"]:
		"survive":
			return _survive(_enemy(g["id"]))
		"fight":
			return _fight(_enemy(g["id"]))
		"case", "quest":
			return _case_input(g)
		"boss":
			return _boss_input()
		"heal", "collect", "clear":
			return {"move": _follow(g["target"]), "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false, "hack": false}
	return {"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false, "hack": false}


# --- the case (M2-9) ------------------------------------------------------------

## Case-mode priorities: done once the case is closed; survive; fight (only
## what is aggro or near the path, as before); heal; the case; else dead_end.
func _choose_case() -> Dictionary:
	var p: Dictionary = combat.player
	if until_boss and combat.boss_defeated():
		return {"kind": "done", "target": p["pos"], "id": ""}
	if story.is_case_closed():
		return {"kind": "done", "target": p["pos"], "id": ""}
	if _blocked_id != "":
		return {"kind": "blocked", "target": p["pos"], "id": _blocked_id}
	var threat = _nearest_aggro(SURVIVE_LEAVE)
	var low: bool = p["hp"] < p["max_hp"] * SURVIVE_HP
	if not low or threat == null:
		_surviving = false
	elif not _surviving and p["pos"].distance_to(threat["pos"]) <= SURVIVE_ENTER:
		_surviving = true
	if _surviving:
		return {"kind": "survive", "target": threat["pos"], "id": threat["id"]}
	if _boss_wanted():
		return {"kind": "boss", "target": p["pos"], "id": CombatData.BOSS_WARDEN_ID}
	var foe = _fight_target()
	if foe != null:
		return {"kind": "fight", "target": foe["pos"], "id": foe["id"]}
	var pk := _heal_target()
	if not pk.is_empty():
		return {"kind": "heal", "target": pk["pos"], "id": pk["id"]}
	var g := _case_goal()
	if _blocked_id != "":
		return {"kind": "blocked", "target": p["pos"], "id": _blocked_id}
	return g


## Clay changed grids (a door, a restore): the cached path is for the old one.
func _follow_space() -> void:
	grid = combat.grid
	if spaces.current != _space_seen:
		_space_seen = spaces.current
		_path = []
		_path_goal = Vector2(INF, INF)
		_repath = 0
		_case_refresh = 0


## The accusation is open and nothing required is left to find. The runner's
## dead-end clock does not run while this holds (the bot has a move to make).
func accusation_ready() -> bool:
	if not case_mode or story.state == null or not story.state.can_accuse(story.case):
		return false
	for c in story.state.available(story.case):
		if bool(c.get("required", false)):
			return false
	return true


func _case_goal() -> Dictionary:
	var p: Dictionary = combat.player
	_case_refresh -= 1
	if _case.is_empty() or _case_refresh <= 0 or not _case_open(_case):
		_case = _pick_case()
		_case_refresh = TARGET_REFRESH
	if _case.is_empty():
		if not accuse and story.state.available(story.case).is_empty():
			return {"kind": "done", "target": p["pos"], "id": ""}
		return {"kind": "dead_end", "target": p["pos"], "id": ""}
	if _case.has("quest"):
		# M3-13: a clear step on the street is a fight with the chosen target;
		# anything else walks like a clue point (doors, exits, stand in reach).
		if String(_case["kind"]) == "clear" and spaces.current == "":
			var e := _enemy(String(_case["enemy"]))
			return {"kind": "fight", "target": e.get("pos", p["pos"]), "id": String(_case["enemy"])}
		return {"kind": "quest", "target": _move_target(_case), "id": String(_case["quest"]),
			"space": String(_case["space"]), "command": _case["command"]}
	return {"kind": "case", "target": _move_target(_case), "id": String(_case["clue"]),
		"space": String(_case["space"]), "command": _case["command"]}


## The chosen point is still worth walking to.
func _case_open(pt: Dictionary) -> bool:
	if pt.has("quest"):
		return _quest_open(pt)
	if bool(pt.get("accuse", false)):
		return accusation_ready() and not story.is_case_closed()
	var c := CaseState.clue(story.case, String(pt["clue"]))
	return not c.is_empty() and story.state.is_available(story.case, c)


## Spec 3.2: the Finale when it is ready; else the required point with the
## shortest route; else the nearest optional one. {} when nothing has a route.
func _pick_case() -> Dictionary:
	var case: Dictionary = story.case
	var st: CaseState = story.state
	# M3-13 spec 3.1 "Priority": quest goals with a route, cheapest first.
	var quest_best := {}
	var quest_cost := INF
	var urgent_best := {}
	var urgent_cost := INF
	if keep_promises:
		for g in quest_goals():
			var cost := _route_cost(g)
			var key := "quest:" + String(g["quest"])
			if cost == INF:
				_empty_paths[key] = int(_empty_paths.get(key, 0)) + 1
				continue  # a quest goal never sets _blocked_id
			_empty_paths[key] = 0
			if cost < quest_cost:
				quest_best = g
				quest_cost = cost
			if bool(g["urgent"]) and cost < urgent_cost:
				urgent_best = g
				urgent_cost = cost
	if not urgent_best.is_empty():
		return urgent_best
	if accusation_ready() and accuse and not quest_best.is_empty():
		return quest_best  # every promise with a route comes before the accusation
	if accusation_ready() and accuse:
		var viable := st.viable(case)
		var at := case_world.accusation_point(case)
		if viable.size() != 1 or at.is_empty():
			return {}  # a dead end: the player's findings do not name one person
		var pt: Dictionary = at.duplicate()
		pt["accuse"] = true
		pt["command"] = ["accuse", CaseFlow.pack_accusation(viable[0], CaseFlow.best_links(case, st, viable[0]))]
		return pt
	var best := {}
	var best_cost := INF
	var best_required := false
	var stuck_required := ""
	for pt in case_world.points(case, st):
		var c := CaseState.clue(case, String(pt["clue"]))
		var required := bool(c.get("required", false))
		if best_required and not required:
			continue
		if not required and not quest_best.is_empty():
			continue  # M3-13: optional points only when no quest goal is left
		var cost := _route_cost(pt)
		if cost == INF:
			var id := String(pt["clue"])
			_empty_paths[id] = int(_empty_paths.get(id, 0)) + 1
			if required and _empty_paths[id] >= UNREACHABLE_TRIES and stuck_required == "":
				stuck_required = id
			continue
		_empty_paths[String(pt["clue"])] = 0
		if (required and not best_required) or cost < best_cost:
			best = pt.duplicate()
			best_cost = cost
			best_required = required
	if not quest_best.is_empty() and (best.is_empty() or quest_cost <= best_cost):
		return quest_best  # on an equal cost the quest goal wins
	if best.is_empty():
		if stuck_required != "":
			_blocked_id = stuck_required  # the validator says open, tile space disagrees
		return {}
	best["command"] = _command_for(best)
	return best


## The story command a point takes, by its clue's source.
func _command_for(pt: Dictionary) -> Array:
	var case: Dictionary = story.case
	var st: CaseState = story.state
	match String(pt["source"]):
		"interview":
			var lie := CaseState.clue(case, String(pt["clue"]))
			return ["present", String(pt["person"]) + "|" + _evidence_for(lie)]
		"board":
			return ["theory", BoardLogic.encode_theory(_board_theory())]
	return ["find", String(pt["clue"])]


## The first found clue, in case order, that reveals a fact the interview clue
## requires (the same match Interview uses).
func _evidence_for(lie: Dictionary) -> String:
	for c in story.case.get("clues", []):
		if not story.state.found.has(c["id"]):
			continue
		for r in lie.get("requires", []):
			for f in c["reveals"]:
				if String(f) == String(r) or String(f).begins_with(String(r) + ":"):
					return String(c["id"])
	return ""


## The theory the bot pins at the desk: the one suspect the findings support,
## else the uncleared suspect with the most pillars (suspect order on a tie),
## with the links CaseFlow.best_links offers. Any check finds the board clue.
func _board_theory() -> Dictionary:
	var case: Dictionary = story.case
	var st: CaseState = story.state
	var viable := st.viable(case)
	var suspect := ""
	if not viable.is_empty():
		suspect = String(viable[0])
	else:
		var d := st.deduce(case)
		var most := -1
		for s in CaseData.SUSPECTS:
			if bool(d[s]["cleared"]):
				continue
			var n := int(d[s]["means"]) + int(d[s]["opportunity"]) + int(d[s]["motive"])
			if n > most:
				most = n
				suspect = String(s)
		if suspect == "":
			suspect = String(CaseData.SUSPECTS[0])
	var links := CaseFlow.best_links(case, st, suspect)
	return {"suspect": suspect, "means": links["means"], "opportunity": links["opportunity"], "motive": links["motive"]}


## Spec 3.2 "Routes across spaces". INF when there is no route.
func _route_cost(pt: Dictionary) -> float:
	var here := spaces.current
	var pos: Vector2 = combat.player["pos"]
	var target := Vector2i(pt["cell"])
	if String(pt["space"]) == here:
		return _path_len(combat.grid, pos, target)
	if here == "":
		var door := region.door(String(pt["space"]))
		if not spaces.is_door_open(door):
			return INF
		return _path_len(region.grid, pos, door["cell"]) + 1.0
	var out := _exit_cost(pos)
	if out == INF:
		return INF
	var from := Iso.cell_center(region.door(here)["cell"])
	if String(pt["space"]) == "":
		return out + 1.0 + _path_len(region.grid, from, target)
	var door2 := region.door(String(pt["space"]))
	if not spaces.is_door_open(door2):
		return INF
	return out + 2.0 + _path_len(region.grid, from, door2["cell"])


func _path_len(g: WorldGrid, from: Vector2, cell: Vector2i) -> float:
	if Iso.cell_of(from) == cell:
		return 0.0
	var path := g.find_path(from, Iso.cell_center(cell))
	return INF if path.is_empty() else float(path.size())


## Path length to the nearest exit cell of the room Clay is in.
func _exit_cost(pos: Vector2) -> float:
	return _path_len(combat.grid, pos, _nearest_exit(pos))


func _nearest_exit(pos: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_n := INF
	var room := spaces.interior(spaces.current)
	if room == null:
		return best
	for cell in room.exits():
		var n := _path_len(combat.grid, pos, Vector2i(cell))
		if n < best_n:
			best_n = n
			best = Vector2i(cell)
	return best


## Where to walk for a point: the point itself in its own space, else the door
## into it (from the street) or the nearest exit (from inside).
func _move_target(pt: Dictionary) -> Vector2:
	var here := spaces.current
	if String(pt["space"]) == here:
		return Iso.cell_center(Vector2i(pt["cell"]))
	if here == "":
		return Iso.cell_center(region.door(String(pt["space"]))["cell"])
	return Iso.cell_center(_nearest_exit(combat.player["pos"]))


## Walk to the target; at the door (or exit) it leads through, press Interact
## for one tick (an ordinary recorded input) and stand still.
func _case_input(g: Dictionary) -> Dictionary:
	var input := {"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false, "hack": false}
	var pos: Vector2 = combat.player["pos"]
	var here := spaces.current
	if String(g["space"]) != here:
		var through := false
		if here == "":
			var d := spaces.door_in_reach(pos)
			through = not d.is_empty() and String(d["id"]) == String(g["space"])
		else:
			through = spaces.exit_in_reach(pos)
		if through and Dictionary(combat.player["action"]).is_empty() and int(combat.player["dash_frames"]) == 0:
			input["interact"] = true
			return input
	elif case_world.in_reach(_case, here, pos):
		return input  # in reach: the runner issues the command; stand still
	input["move"] = _follow(g["target"])
	return input


## The story command to issue this tick, or []: the goal is the case, Clay is
## in the point's space and in reach of it, and calm (no enemy aggro on him).
## The runner asks once per tick after stepping, when its cooldown allows.
func next_command() -> Array:
	if not case_mode:
		return []
	var g := goal()
	if not ["case", "quest"].has(String(g["kind"])) or _case.is_empty():
		return []
	if String(_case["space"]) != spaces.current:
		return []
	if not case_world.in_reach(_case, spaces.current, combat.player["pos"]):
		return []
	if not CaseWorld.is_calm(combat):
		return []
	if _case.has("quest"):
		if (_case["command"] as Array).is_empty():
			return []
		if ["hear", "promise", "talk"].has(String(_case["kind"])):
			# The person is read again now: a player's button needs them in reach.
			var row := _row_of(String(_case["person"]))
			if row.is_empty() or not case_world.in_reach(row, spaces.current, combat.player["pos"]):
				return []
	return Array(_case["command"])


# --- promises (M3-13) -------------------------------------------------------------

func bind_people(p_people: Callable) -> void:
	people = p_people
	_rows_key = []


## The people rows now, computed once a frame (and again when the story moved).
func _rows() -> Array:
	if not people.is_valid():
		return []
	var key := [combat.frame, story.state.beat if story.state != null else 0,
		story.state.found.size() if story.state != null else 0, story.fates.size(), story.marks.size()]
	if key != _rows_key:
		_rows_key = key
		_rows_cache = people.call()
	return _rows_cache


func _row_of(person: String) -> Dictionary:
	for r in _rows():
		if String(r["person"]) == person:
			return r
	return {}


## Every quest goal open now, in slate order, at most one per quest. [] when
## keep_promises is off, outside case mode, or with no people Callable. Reads
## the slate, the rows, story.marks, story.quests_offered(), the people rows and
## CaseWorld. Never the case's truth.
func quest_goals() -> Array:
	var out: Array = []
	if not keep_promises or not case_mode or not people.is_valid() or story.quest_slate.is_empty():
		return out
	var offered := story.quests_offered()
	for id in Quests.ids(story.quest_slate):
		var g := _quest_goal(String(id), offered, true)
		if not g.is_empty():
			out.append(g)
	return out


## The goal of one quest now, {} for none. choose: pick a clear target by
## route cost; without it a clear goal keeps only the target already chosen.
func _quest_goal(id: String, offered: Array, choose: bool) -> Dictionary:
	var q := Quests.quest(story.quest_slate, id)
	if q.is_empty():
		return {}
	var beat := story.state.beat
	var refused: Array = _quest_refused.get(id, [])
	if refused.size() == 2 and int(refused[0]) == beat and int(refused[1]) >= QUEST_TRIES:
		return {}
	var dl := Quests.deadline_of(q)
	var giver := String(q.get("giver", ""))
	var g := {"quest": id, "kind": "", "clue": "", "source": "quest", "person": "", "space": "",
		"cell": Vector2i.ZERO, "command": [], "enemy": "", "urgent": dl > 0 and dl - beat <= QUEST_URGENT_BEATS}
	if not story.quests.has(id):
		var want := "want_" + giver
		if offered.has(id):
			g["kind"] = "promise"
			g["command"] = ["quest", id]
		else:
			if dl > 0 and beat >= dl:
				return {}
			if story.marks.has(want):
				return {}
			for cond in q.get("open", []):
				var c := String(cond)
				if c == "mark:" + want:
					continue
				if not c.begins_with("after:") or beat < int(c.substr(6)):
					return {}
			g["kind"] = "hear"
			g["command"] = ["mark", want]
		return _at_person(g, giver)
	var row: Dictionary = story.quests[id]
	var step := Quests.current_step(q, row)
	if step.is_empty():
		return {}
	var goal: Dictionary = step.get("goal", {})
	match String(goal.get("kind", "")):
		"talk":
			g["kind"] = "talk"
			g["command"] = ["quest", "%s:%s" % [id, String(step.get("id", ""))]]
			return _at_person(g, String(goal.get("person", "")))
		"fetch":
			for pt in case_world.quest_points(story.quest_slate, story.quests):
				if String(pt["quest"]) == id:
					g["kind"] = "fetch"
					g["space"] = String(pt["space"])
					g["cell"] = Vector2i(pt["cell"])
					g["command"] = ["quest_take", id]
					return g
			return {}
		"clear":
			var e := _clear_target(id, row.get("targets", []), choose)
			if e.is_empty():
				return {}
			g["kind"] = "clear"
			g["cell"] = Iso.cell_of(e["pos"])
			g["enemy"] = String(e["id"])
			return g
	return {}


func _at_person(g: Dictionary, person: String) -> Dictionary:
	var row := _row_of(person)
	if row.is_empty():
		return {}  # nobody stands there this beat: a skip, not a stall
	g["person"] = person
	g["space"] = String(row["space"])
	g["cell"] = Vector2i(row["cell"])
	return g


func _clear_wanted(e: Dictionary, targets: Array) -> bool:
	return not e.is_empty() and targets.has(String(e["id"])) and e["alive"] \
		and not combat.defeated.has(String(e["id"])) and String(e.get("space", "")) == "" and e["state"] != "vanish"


## The clear step's target: the one already chosen while it is still wanted,
## else (choose) the living street target with the shortest route (ties: the
## earlier id in targets). {} for none.
func _clear_target(id: String, targets: Array, choose: bool) -> Dictionary:
	var kept := _enemy(String(_quest_enemy.get(id, "")))
	if _clear_wanted(kept, targets):
		return kept
	if not choose:
		return {}
	_quest_enemy.erase(id)
	var best := {}
	var best_cost := INF
	for t in targets:
		var e := _enemy(String(t))
		if not _clear_wanted(e, targets):
			continue
		var cost := _route_cost({"space": "", "cell": Iso.cell_of(e["pos"])})
		if cost < best_cost:
			best = e
			best_cost = cost
	if not best.is_empty():
		_quest_enemy[id] = String(best["id"])
	return best


## The chosen quest goal is still what that quest asks now (same kind and
## place; for a clear, the same living target).
func _quest_open(pt: Dictionary) -> bool:
	var id := String(pt["quest"])
	var offered: Array = [] if story.quests.has(id) else story.quests_offered()
	var now := _quest_goal(id, offered, false)
	if now.is_empty() or String(now["kind"]) != String(pt["kind"]):
		return false
	if String(now["kind"]) == "clear":
		return String(now["enemy"]) == String(pt["enemy"])
	return String(now["space"]) == String(pt["space"]) and Vector2i(now["cell"]) == Vector2i(pt["cell"])


## The runner reports what a command it was handed did: a refused quest
## command counts against that quest for this beat and re-picks.
func command_result(cmd: Array, ok: bool) -> void:
	if ok or cmd.size() != 2 or not ["quest", "quest_take", "mark"].has(String(cmd[0])):
		return
	var id := String(_case.get("quest", ""))
	if id == "":
		return
	var beat := story.state.beat if story.state != null else 0
	var r: Array = _quest_refused.get(id, [])
	var n := int(r[1]) + 1 if r.size() == 2 and int(r[0]) == beat else 1
	_quest_refused[id] = [beat, n]
	_case_refresh = 0


# --- tactics ------------------------------------------------------------------

## Kiting: move away along the clearest compass direction, keep shooting,
## dash out of a melee windup aimed at Clay once it is past half its frames.
func _survive(threat: Dictionary) -> Dictionary:
	var p: Dictionary = combat.player
	var input := {"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false, "hack": false}
	var away: Vector2 = (p["pos"] - threat["pos"]).normalized()
	if away == Vector2.ZERO:
		away = -p["facing"]
	var best := Vector2.ZERO
	var best_dot := -INF
	for d in COMPASS:
		var dir: Vector2 = d.normalized()
		if not grid.is_walkable_point(p["pos"] + dir * 1.5):
			continue
		var dot := dir.dot(away)
		if dot > best_dot:
			best_dot = dot
			best = dir
	input["move"] = best
	input["hack"] = _want_hack()
	for e in combat.enemies:
		if not e["alive"] or e["state"] != "windup" or _ignored(e):
			continue
		var R: Dictionary = CombatData.ROLES[e["role"]]
		if R["kind"] == "melee" and e["pos"].distance_to(p["pos"]) < float(R["range"]) + 1.0 \
				and e["state_frame"] > CombatSystem.windup_frames_of(e) / 2 and p["dash_cd"] == 0:
			input["dash"] = true
			return input
	if p["weapon"] != "pulse":
		if p["action"].is_empty():
			input["swap"] = true
	elif grid.line_of_sight(p["pos"], threat["pos"]):
		input["attack"] = true
	return input


## DemoPilot's tactics and numbers.
func _fight(target: Dictionary) -> Dictionary:
	var p: Dictionary = combat.player
	var to_t: Vector2 = target["pos"] - p["pos"]
	var dist := to_t.length()
	var input := {"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false, "hack": false}

	# Dodge a melee windup aimed at Clay, sideways to the attack.
	for e in combat.enemies:
		if e["alive"] and not _ignored(e) and e["state"] == "windup" and e["pos"].distance_to(p["pos"]) < 2.0 \
				and e["state_frame"] > 20 and p["dash_cd"] == 0:
			input["dash"] = true
			input["move"] = e["attack_dir"].orthogonal()
			return input

	input["hack"] = _want_hack()
	var want := "katana" if dist < 2.0 else "pulse"
	if p["weapon"] != want and p["action"].is_empty():
		input["swap"] = true

	if p["weapon"] == "katana" and dist < 1.4:
		input["move"] = to_t.normalized() * 0.2  # face the target
		input["attack"] = true
	elif p["weapon"] == "pulse" and dist < 8.0 and grid.line_of_sight(p["pos"], target["pos"]):
		input["attack"] = true
		input["move"] = to_t.normalized() * (0.6 if dist > 3.0 else 0.0)
	else:
		input["move"] = _follow(target["pos"])
	return input


## The Hack (M3-7): when it is ready and the target it would hit is a Sniper
## winding up, or the toughest aggro enemy in reach (highest hp, ties to the
## lower index). Asks the simulation's own hack_target, as the HUD does.
func _want_hack() -> bool:
	if not use_hack or not combat.hack_ready():
		return false
	var t = combat.hack_target()
	if t == null:
		return false
	if t["role"] == "sniper" and t["state"] == "windup":
		return true
	var p: Dictionary = combat.player
	var reach: float = CombatData.VERBS["cyberdeck"]["range"]
	var best = null
	for e in combat.enemies:
		if not e["alive"] or not e["aggro"] or CombatSystem.is_turned(e) or String(e.get("space", "")) != combat.space or _ignored(e):
			continue
		if p["pos"].distance_to(e["pos"]) > reach or not grid.line_of_sight(p["pos"], e["pos"]):
			continue
		if best == null or e["hp"] > best["hp"]:
			best = e
	return best != null and best["id"] == t["id"]


## DemoPilot's path following: re-path every 20 ticks or when the path is
## empty (or the goal moved to another cell), pop a waypoint within 0.2 tiles.
func _follow(goal_pos: Vector2) -> Vector2:
	var p: Dictionary = combat.player
	_repath -= 1
	if _repath <= 0 or _path.is_empty() or Iso.cell_of(goal_pos) != Iso.cell_of(_path_goal):
		_path = grid.find_path(p["pos"], goal_pos)
		_path_goal = goal_pos
		_repath = REPATH
	if not _path.is_empty() and p["pos"].distance_to(_path[0]) < 0.2:
		_path.pop_front()
	if _path.is_empty():
		var d: Vector2 = goal_pos - p["pos"]
		return d.normalized() if d.length() > 0.05 else Vector2.ZERO
	return (_path[0] - p["pos"]).normalized()


# --- target choice ------------------------------------------------------------

## Spec rule, plus hysteresis (a run-time correction, see docs/specs/M0-5.md):
## the current target is kept while it is aggro or within its aggro radius +
## FIGHT_KEEP, so the bot does not flip between a fight at the edge of the
## radius and a collect walk that leads back out of it.
## M3-10: a faded Stalker is never a target (the bot does not chase it), and
## among eligible enemies a Hacker in sight comes first and a shielded enemy
## last (no chewing a shield while its Hacker lives); then nearest, as before.
## With no Hacker or shield every rank is 1, so older runs choose as they did.
func _fight_target():
	var p: Dictionary = combat.player
	var best = null
	var best_d := INF
	var best_rank := 3
	for e in combat.enemies:
		if not e["alive"] or _ignored(e) or e["state"] == "vanish":
			continue
		if case_mode and String(e.get("space", "")) != combat.space:
			continue  # M2-9: a street enemy while Clay is inside is somewhere else
		var R: Dictionary = CombatData.ROLES[e["role"]]
		var d: float = p["pos"].distance_to(e["pos"])
		var eligible: bool = e["aggro"] or (not R["passive"]
			and d <= float(R["aggro"]) + FIGHT_MARGIN and grid.line_of_sight(p["pos"], e["pos"]))
		if not eligible:
			continue
		var rank := _target_rank(e)
		if rank < best_rank or (rank == best_rank and d < best_d):
			best = e
			best_d = d
			best_rank = rank
	var kept := _enemy(_fight_id)
	if not kept.is_empty() and kept["alive"] and not _ignored(kept) and kept["state"] != "vanish" \
			and (best == null or _target_rank(kept) <= best_rank):
		var KR: Dictionary = CombatData.ROLES[kept["role"]]
		if kept["aggro"] or (not KR["passive"]
				and p["pos"].distance_to(kept["pos"]) <= float(KR["aggro"]) + FIGHT_KEEP):
			return kept
	_fight_id = ""
	if best != null:
		_fight_id = best["id"]
	return best


## 0: a Hacker Clay can see; 2: an enemy under a Hacker's shield; 1: the rest.
func _target_rank(e: Dictionary) -> int:
	if String(CombatData.ROLES[e["role"]]["kind"]) == "support" and grid.line_of_sight(combat.player["pos"], e["pos"]):
		return 0
	if CombatSystem.shield_of(e) > 0.0:
		return 2
	return 1


## True when the only thing keeping the bot from a fight is a faded Stalker
## (M3-10): it waits, and the runner's stall clock does not count those ticks.
func waiting_on_vanish() -> bool:
	for e in combat.enemies:
		if e["alive"] and e["aggro"] and e["state"] == "vanish" and not _ignored(e) \
				and e["pos"].distance_to(combat.player["pos"]) <= float(CombatData.STALK["vanish_retreat"]) + 3.0:
			return true
	return false


## Uncollected evidence with the shortest path. Re-evaluated every
## TARGET_REFRESH ticks; each evaluation counts empty paths per item, and two
## in a row mark that item unreachable.
func _collect_target() -> Dictionary:
	var current := _evidence(_collect_id)
	_collect_refresh -= 1
	if not current.is_empty() and _wanted(current) and _collect_refresh > 0:
		return current
	_collect_refresh = TARGET_REFRESH
	var p: Dictionary = combat.player
	var best := {}
	var best_len := INF
	for ev in story.evidence:
		if not _wanted(ev):
			continue
		var c := Vector2i(int(ev["cell"][0]), int(ev["cell"][1]))
		var n := 0.0
		if Iso.cell_of(p["pos"]) != c:
			var path := grid.find_path(p["pos"], Iso.cell_center(c))
			if path.is_empty():
				_empty_paths[ev["id"]] = int(_empty_paths.get(ev["id"], 0)) + 1
				if _empty_paths[ev["id"]] >= UNREACHABLE_TRIES:
					_blocked_id = ev["id"]
				continue
			n = path.size()
		_empty_paths[ev["id"]] = 0
		if n < best_len:
			best_len = n
			best = ev
	_collect_id = String(best.get("id", ""))
	return best


## A health cell worth a detour (M1-15): the kept one while it lies and Clay is
## hurt; otherwise, below HEAL_SEEK, the nearest by straight distance within
## HEAL_RANGE that has a path, re-picked at most every TARGET_REFRESH ticks.
## An unreachable cell is skipped, never a blocked result.
func _heal_target() -> Dictionary:
	var p: Dictionary = combat.player
	if p["hp"] >= p["max_hp"] or (case_mode and combat.space != ""):
		_heal_id = ""
		return {}
	if _heal_id != "":
		var kept = combat.pickup_by_id(_heal_id)
		if kept != null:
			return kept
		_heal_id = ""
	if p["hp"] >= p["max_hp"] * HEAL_SEEK or combat.pickups.is_empty():
		return {}
	_heal_refresh -= 1
	if _heal_refresh > 0:
		return {}
	_heal_refresh = TARGET_REFRESH
	var near: Array = []
	for c in combat.pickups:
		var d: float = p["pos"].distance_to(c["pos"])
		if d <= HEAL_RANGE:
			near.append([d, c])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for pair in near:
		var c: Dictionary = pair[1]
		if Iso.cell_of(p["pos"]) == Iso.cell_of(c["pos"]) or not grid.find_path(p["pos"], c["pos"]).is_empty():
			_heal_id = c["id"]
			return c
	return {}


## Generation 1: every pickup collected. Generation 2 (M2-5): no available
## street clue is left to walk to and no off-street clue is available (the
## runner grants those); at beat 14 that is the case open for the accusation.
func _all_collected() -> bool:
	if story.state == null:
		return story.collected_count() >= story.evidence.size()
	for ev in story.evidence:
		if ev["available"] and not ev["collected"]:
			return false
	return true


## An evidence entry worth walking to: generation 1 any uncollected pickup;
## generation 2 an available, unfound clue on the street.
func _wanted(ev: Dictionary) -> bool:
	if ev["collected"]:
		return false
	if story.state == null:
		return true
	return bool(ev.get("available", false)) and String(ev.get("space", "")) == ""


func _nearest_aggro(radius: float):
	var best = null
	var best_d := radius
	for e in combat.enemies:
		if e["alive"] and e["aggro"] and not _ignored(e):
			var d: float = combat.player["pos"].distance_to(e["pos"])
			if d <= best_d:
				best = e
				best_d = d
	return best


func _nearest_hostile(radius: float):
	var best = null
	var best_d := radius
	for e in combat.enemies:
		if e["alive"] and not CombatData.ROLES[e["role"]]["passive"] and not _ignored(e):
			var d: float = combat.player["pos"].distance_to(e["pos"])
			if d <= best_d:
				best = e
				best_d = d
	return best


func _enemy(id: String) -> Dictionary:
	for e in combat.enemies:
		if e["id"] == id:
			return e
	return {}


func _evidence(id: String) -> Dictionary:
	if id == "":
		return {}
	for ev in story.evidence:
		if ev["id"] == id:
			return ev
	return {}



# --- the Aperture Warden (M3-9) ---------------------------------------------------

## An enemy the street's tactics leave alone: a sealed add, an enemy in a room
## Clay is not in (the boss room's own, which sit in the room's coordinates),
## and the Warden and its pylons (the boss goal handles those). Every street
## enemy is false here, so no street run changes.
func _ignored(e: Dictionary) -> bool:
	if bool(e.get("sealed", false)) or CombatData.is_boss_role(String(e["role"])):
		return true
	var sp := String(e.get("space", ""))
	return sp != "" and sp != combat.space


## The boss goal applies in until_boss runs, in the room, while the Warden lives.
func _boss_wanted() -> bool:
	if not until_boss or combat.space != String(CombatData.BOSS["interior"]) or combat.boss_defeated():
		return false
	var w = combat.warden()
	return w != null and w["alive"]


func _blank() -> Dictionary:
	return {"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false, "hack": false}


## Spec tactics: walk over the trigger; dodge the telegraphs; adds within 6
## tiles first (the street's _fight), then the nearest standing pylon, then the
## Warden, with the pulse from 5.5 to 7.5 tiles and in sight.
func _boss_input() -> Dictionary:
	var p: Dictionary = combat.player
	var input := _blank()
	if not combat.boss_active:
		input["move"] = _follow(Iso.cell_center(BOSS_START_CELL))
		return input
	var w: Dictionary = combat.warden()
	var dodge := _boss_dodge(w)
	if not dodge.is_empty():
		return dodge
	var add = null
	var add_d := 6.0
	for e in combat.enemies:
		if e["alive"] and CombatSystem.is_room_enemy(e) and not CombatData.is_boss_role(String(e["role"])) \
				and not bool(e.get("sealed", false)):
			var d: float = p["pos"].distance_to(e["pos"])
			if d <= add_d:
				add = e
				add_d = d
	if add != null:
		return _fight(add)
	var target = null
	var best := INF
	for e in combat.enemies:
		if e["alive"] and e["role"] == "pylon" and CombatSystem.is_room_enemy(e):
			var d: float = p["pos"].distance_to(e["pos"])
			if d < best:
				target = e
				best = d
	if target == null:
		target = w
	if p["weapon"] != "pulse":
		if p["action"].is_empty():
			input["swap"] = true
		return input
	var dist: float = p["pos"].distance_to(target["pos"])
	var sight := grid.line_of_sight(p["pos"], target["pos"])
	if sight and dist >= BOSS_BAND - 1.0 and dist <= BOSS_BAND + 1.0:
		input["attack"] = true
		input["move"] = (target["pos"] - p["pos"]).normalized() * 0.05  # face it, stay put
	else:
		input["move"] = _follow(_boss_spot_near(target, w))
		input["attack"] = sight and dist <= 9.0
	if use_hack and combat.hack_ready():
		var t = combat.hack_target()
		if t != null and t["role"] == "pylon":
			input["hack"] = true
	return input


## Away from a nova about to land; for a shot that will reach Clay within
## BOSS_DASH_FRAMES, a dash across its line (the dash's i-frames outlast it);
## for one coming within BOSS_HOLD_FRAMES, or a bolt or fan about to fire, a
## step aside with the trigger let go, so no pulse recovery holds the dash
## back. {} when nothing threatens.
const BOSS_DASH_FRAMES := 5
const BOSS_HOLD_FRAMES := 18
func _boss_dodge(w: Dictionary) -> Dictionary:
	var p: Dictionary = combat.player
	var input := _blank()
	var can_dash: bool = p["dash_cd"] == 0 and p["action"].is_empty() and float(p["stamina"]) >= float(CombatData.DASH["cost"])
	if w["state"] == "windup" and String(w.get("attack", "")) == "nova":
		var R: float = float(CombatData.BOSS["attacks"]["nova"]["radius"])
		var away: Vector2 = p["pos"] - w["pos"]
		var left := CombatSystem.windup_frames_of(w) - int(w["state_frame"])
		if away.length() < R + 1.0:
			input["move"] = away.normalized() if away.length() > 0.01 else Vector2(0, 1)
			if away.length() < R + 0.4 and left <= 14 and can_dash:
				input["dash"] = true
			return input
	var soonest := INF
	var soonest_dir := Vector2.ZERO
	for pr in combat.projectiles:
		if pr["owner"] != "enemy":
			continue
		var to_c: Vector2 = p["pos"] - pr["pos"]
		var along: float = to_c.dot(pr["dir"])
		if along < 0.0:
			continue
		var miss: float = absf(to_c.cross(pr["dir"]))
		if miss > float(pr["radius"]) + float(CombatData.PLAYER["radius"]) + 0.25:
			continue
		var frames: float = along / float(pr["speed"]) * CombatData.FPS
		if frames < soonest:
			soonest = frames
			soonest_dir = pr["dir"]
	if soonest <= BOSS_DASH_FRAMES and can_dash:
		input["dash"] = true
		input["move"] = _side_step(soonest_dir)
		return input
	if soonest <= BOSS_HOLD_FRAMES:
		input["move"] = _side_step(soonest_dir)
		return input
	if w["state"] == "windup" and String(w.get("attack", "")) in ["bolt", "fan"]:
		var left2 := CombatSystem.windup_frames_of(w) - int(w["state_frame"])
		if left2 <= 12:
			return input  # hold still with the trigger let go: the dash comes when the shot does
	return {}


## Along dir's orthogonal: the side with a walkable point 1.5 tiles out; left if both.
func _side_step(dir: Vector2) -> Vector2:
	var p: Dictionary = combat.player
	var left: Vector2 = dir.orthogonal().normalized()
	if grid.is_walkable_point(p["pos"] + left * 1.5):
		return left
	if grid.is_walkable_point(p["pos"] - left * 1.5):
		return -left
	return left


## A walkable point BOSS_BAND from target, in the arena, in sight of it, and
## (once the nova is in the cycle) outside the nova; the nearest to Clay.
## Re-chosen every BOSS_SPOT_REFRESH ticks or when the target changes. Never
## the target's own cell: a pylon stands on a socket (water).
func _boss_spot_near(target: Dictionary, w: Dictionary) -> Vector2:
	_boss_spot_refresh -= 1
	if _boss_spot_for == String(target["id"]) and _boss_spot_refresh > 0 and _boss_spot != Vector2(INF, INF):
		return _boss_spot
	_boss_spot_for = String(target["id"])
	_boss_spot_refresh = BOSS_SPOT_REFRESH
	var p: Dictionary = combat.player
	var nova_r: float = float(CombatData.BOSS["attacks"]["nova"]["radius"]) + 1.0
	var best := Vector2(INF, INF)
	var best_score := INF
	for k in 24:
		var c: Vector2 = target["pos"] + Vector2(BOSS_BAND, 0).rotated(TAU * k / 24.0)
		if c.y >= float(CombatData.BOSS["trigger_y"]) - 0.3 or not grid.is_walkable_point(c, 0.35):
			continue
		if not grid.line_of_sight(c, target["pos"]):
			continue
		var score: float = c.distance_to(p["pos"])
		if c.distance_to(w["pos"]) < nova_r:
			score += 8.0
		if score < best_score:
			best_score = score
			best = c
	_boss_spot = best if best != Vector2(INF, INF) else Iso.cell_center(BOSS_START_CELL)
	return _boss_spot

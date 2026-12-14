class_name TutorialProbe
extends RefCounted
## M4-2: the world half of the tutorial's snapshot, read once per rendered
## frame by main (and per tick by tests). Static and read-only: it asks the
## simulation questions and never writes to it. main adds `screen` and `card`.

const PICKUP_NEAR := 8.0     # tiles


## Reads only; any argument but combat may be null (slice street, tests).
static func snapshot(combat: CombatSystem, story: StoryDirector, case_world: CaseWorld, spaces: WorldSpaces) -> Dictionary:
	var p: Dictionary = combat.player
	var pos: Vector2 = p["pos"]
	var has_case := story != null and story.state != null
	var inside := spaces != null and spaces.current != ""
	var space := spaces.current if spaces != null else ""
	var aggro := false
	for e in combat.enemies:
		if bool(e.get("alive", false)) and bool(e.get("aggro", false)):
			aggro = true
			break
	var hp := float(p["hp"])
	var near := false
	if not inside:
		for pk in combat.pickups:
			if String(pk.get("kind", "")).begins_with("health") and pos.distance_to(pk["pos"]) <= PICKUP_NEAR:
				near = true
				break
	var point := ""
	var present := false
	var person := false
	if has_case and case_world != null and CaseWorld.is_calm(combat):
		var pt := case_world.point_in_reach(story.case, story.state, space, pos, CaseWorld.EXAMINE_SOURCES)
		if not pt.is_empty():
			point = "board" if String(pt.get("source", "")) == "board" else "examine"
		var row := case_world.person_in_reach(story.case, story.state, space, pos)
		if not row.is_empty():
			person = true
			present = Interview.can_present(story.case, story.state, String(row["person"]))
	var door := spaces != null and spaces.prompt(pos) != ""
	return {
		"has_case": has_case,
		"beat": int(story.state.beat) if has_case else 0,
		"clues": story.collected_count() if story != null else 0,
		"level": int(p.get("level", 1)),
		"aggro": aggro,
		"weapon": String(p.get("weapon", "pulse")),
		"hurt": hp < float(p["max_hp"]) and hp > 0.0,
		"pickup_near": near,
		"hack_ok": combat.hack_ready() and combat.hack_target() != null,
		"inside": inside,
		"point": point,
		"present_near": present,
		"prompt": point != "" or person or door,
	}

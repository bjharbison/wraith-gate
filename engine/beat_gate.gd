class_name BeatGate
extends RefCounted
## The story beat runs the region's gates (M2-8; spec docs/specs/M2-8.md). Tile
## space only, no nodes and no autoload: main.gd and the bot runner pass their
## Region and StoryDirector in. Gates still open and close only through
## Region.apply_beat; this decides which beat that is.

const EJECT_RINGS := 40


## The beat the region's gates should be at: Region.OPEN_ALL when not gated,
## when flags.ungated is set, or when the story has no case; else the case's beat.
static func region_beat(story: StoryDirector, gated: bool) -> int:
	if not gated or story == null or story.state == null or bool(story.flags.get("ungated", false)):
		return Region.OPEN_ALL
	return story.state.beat


## Applies it. Returns the gate ids that changed (Region.apply_beat's result).
static func sync(region: Region, story: StoryDirector, gated: bool) -> Array:
	if region == null:
		return []
	return region.apply_beat(region_beat(story, gated))


## Where Clay should stand. His own position if his cell is walkable and its
## zone is open; else the centre of the nearest walkable cell in an open zone
## (rings outwards, at most EJECT_RINGS; nearest by distance, then ring order);
## else the region's player spawn.
static func eject(region: Region, pos: Vector2) -> Vector2:
	var open := region.open_zones()
	var cell := Iso.cell_of(pos)
	if _fits(region, open, cell):
		return pos
	for r in range(1, EJECT_RINGS + 1):
		var best := Vector2i(-1, -1)
		var best_d := INF
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := cell + Vector2i(dx, dy)
				if not _fits(region, open, c):
					continue
				var d := pos.distance_to(Iso.cell_center(c))
				if d < best_d:
					best_d = d
					best = c
		if best_d < INF:
			return Iso.cell_center(best)
	return Iso.cell_center(region.player_spawn())


static func _fits(region: Region, open: Array, cell: Vector2i) -> bool:
	return region.grid.is_walkable(cell) and open.has(region.zone_at(cell))


## Runs the beat effects not run yet (CaseFlow.pending_beats), in order, once
## each: the city change (when a city is given; the bot world has none), the
## beat's gate fact into flags.gates, flags.varga_out when the beat takes Varga,
## and flags.beats_applied. Returns the beats run. main.gd calls the quest hook
## for each beat returned.
static func run_pending(story: StoryDirector, city: LivingCity) -> Array:
	if story == null or story.state == null:
		return []
	var ran := CaseFlow.pending_beats(story.flags, story.state.beat)
	for n in ran:
		var def := BeatSheet.beat(int(n))
		var effect: Dictionary = def["city"]
		if city != null:
			city.apply_beat_effect(effect)
		var gate := String(effect.get("gate", ""))
		if gate != "":
			var gates: Array = story.flags.get("gates", [])
			if not gates.has(gate):
				gates.append(gate)
			story.flags["gates"] = gates
		if String(def["loses"].get("ally", "")) == "varga":
			story.flags["varga_out"] = true
		story.flags["beats_applied"] = int(n)
	return ran


## After StoryDirector.apply_save on load (M2-8). A save written before gating
## (its story.beat is 0 or missing) stays open for good (flags.ungated). A save
## with no record of the effects run counts every beat it reached as run, so a
## load never runs an effect twice. A save with the accused and no record of the
## accusation gets it rebuilt (M4-21, StoryDirector.rebuild_accusation).
static func after_load(story: StoryDirector, saved_story: Dictionary) -> void:
	if story == null or story.state == null:
		return
	if int(saved_story.get("beat", 0)) == 0:
		story.flags["ungated"] = true
	if not story.flags.has("beats_applied"):
		# M4-22: a file written before pack_region carried the flags has no
		# gate facts either. The beats reached say which were set. No city
		# call: the district numbers came with the save.
		for n in range(1, story.state.beat + 1):
			var def := BeatSheet.beat(n)
			var gate := String(def["city"].get("gate", ""))
			if gate != "":
				var gates: Array = story.flags.get("gates", [])
				if not gates.has(gate):
					gates.append(gate)
				story.flags["gates"] = gates
			if String(def["loses"].get("ally", "")) == "varga":
				story.flags["varga_out"] = true
		story.flags["beats_applied"] = story.state.beat
	# M4-21: the same old file, saved after the accusation, has no record of it.
	story.rebuild_accusation()

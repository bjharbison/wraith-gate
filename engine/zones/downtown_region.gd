class_name DowntownRegion
extends RefCounted
## Downtown, the v0.1 region: five zones on one 160x120 tile grid, the walls
## between them, the gates through those walls and the doors to the interiors.
## Zone layouts are in engine/zones/zone_<id>.gd. Rules: docs/REGION.md.
## Region.downtown() builds the simulation side from this.

const REGION := {
	"id": "downtown",
	"name": "Downtown",
	"size": Vector2i(160, 120),
	"start_zone": "precinct_row",
	"player_spawn": Vector2i(22, 82),  # the precinct forecourt
	# Order is fixed: it is the order of saves, streams and tests.
	"zones": [
		{"id": "precinct_row", "name": "Precinct Row", "rect": Rect2i(0, 52, 52, 68),
			"mood": {"ambient": "MOOD_ROW_AMBIENT", "fog": "MOOD_ROW_FOG", "fog_density": 0.006, "lamp": "MOOD_ROW_LAMP"}},
		{"id": "helix_plaza", "name": "Helix Plaza", "rect": Rect2i(0, 0, 72, 52),
			"mood": {"ambient": "MOOD_HELIX_AMBIENT", "fog": "MOOD_HELIX_FOG", "fog_density": 0.004, "lamp": "MOOD_HELIX_LAMP"}},
		{"id": "neon_arcade", "name": "Neon Arcade", "rect": Rect2i(52, 52, 56, 68),
			"mood": {"ambient": "MOOD_ARCADE_AMBIENT", "fog": "MOOD_ARCADE_FOG", "fog_density": 0.008, "lamp": "MOOD_ARCADE_LAMP"}},
		{"id": "the_stacks", "name": "The Stacks", "rect": Rect2i(108, 52, 52, 68),
			"mood": {"ambient": "MOOD_STACKS_AMBIENT", "fog": "MOOD_STACKS_FOG", "fog_density": 0.009, "lamp": "MOOD_STACKS_LAMP"}},
		{"id": "canal_edge", "name": "Canal Edge", "rect": Rect2i(72, 0, 88, 52),
			"mood": {"ambient": "MOOD_CANAL_AMBIENT", "fog": "MOOD_CANAL_FOG", "fog_density": 0.011, "lamp": "MOOD_CANAL_LAMP"}},
	],
	# Walls between zones: x, y, w, h, height, "", kind. The Overline is the elevated
	# line across the middle of the map; you pass under it only at a gate.
	"borders": [
		[0, 50, 30, 2, 6.0, "", "overline"],
		[34, 50, 26, 2, 6.0, "", "overline"],
		[64, 50, 26, 2, 6.0, "", "overline"],
		[94, 50, 30, 2, 6.0, "", "overline"],
		[128, 50, 32, 2, 6.0, "", "overline"],
		[72, 0, 2, 50, 9.0, "", "tower_wall"],
		[52, 52, 2, 32, 4.5, "", "arcade_wall"],
		[52, 88, 2, 32, 4.5, "", "arcade_wall"],
		[108, 52, 2, 44, 5.0, "", "stacks_wall"],
		[108, 100, 2, 20, 5.0, "", "stacks_wall"],
	],
	# cells is the gap in the wall, blocked while the gate is closed. A gate is open
	# from beat open_from until beat closed_from (0 = never closes again).
	"gates": [
		{"id": "row_plaza", "a": "precinct_row", "b": "helix_plaza", "cells": Rect2i(30, 50, 4, 2), "open_from": 4, "closed_from": 11},
		{"id": "row_arcade", "a": "precinct_row", "b": "neon_arcade", "cells": Rect2i(52, 84, 2, 4), "open_from": 6, "closed_from": 0},
		{"id": "plaza_arcade", "a": "helix_plaza", "b": "neon_arcade", "cells": Rect2i(60, 50, 4, 2), "open_from": 6, "closed_from": 11},
		{"id": "arcade_stacks", "a": "neon_arcade", "b": "the_stacks", "cells": Rect2i(108, 96, 2, 4), "open_from": 9, "closed_from": 0},
		{"id": "arcade_canal", "a": "neon_arcade", "b": "canal_edge", "cells": Rect2i(90, 50, 4, 2), "open_from": 13, "closed_from": 0},
		{"id": "stacks_canal", "a": "the_stacks", "b": "canal_edge", "cells": Rect2i(124, 50, 4, 2), "open_from": 13, "closed_from": 0},
	],
	# Doors to interiors (M1-9). cell is the street tile in front of the door.
	"doors": [
		{"id": "clay_office", "zone": "precinct_row", "landmark": "precinct", "cell": Vector2i(22, 80), "open_from": 1},
		{"id": "paper_lantern", "zone": "neon_arcade", "landmark": "paper_lantern", "cell": Vector2i(76, 84), "open_from": 6},
		{"id": "sublevel_seven", "zone": "canal_edge", "landmark": "tower_outflow", "cell": Vector2i(76, 6), "open_from": 14},
	],
}


## Zone id -> its authored layout.
static func layouts() -> Dictionary:
	return {
		"precinct_row": ZonePrecinctRow.LAYOUT,
		"helix_plaza": ZoneHelixPlaza.LAYOUT,
		"neon_arcade": ZoneNeonArcade.LAYOUT,
		"the_stacks": ZoneTheStacks.LAYOUT,
		"canal_edge": ZoneCanalEdge.LAYOUT,
	}


## Interior id -> its authored layout (M1-9). A door in REGION["doors"] whose
## interior is missing here is shut and shows no prompt.
static func interiors() -> Dictionary:
	return {
		"clay_office": InteriorClayOffice.LAYOUT,
		"paper_lantern": InteriorPaperLantern.LAYOUT,
		"sublevel_seven": InteriorSublevelSeven.LAYOUT,
	}

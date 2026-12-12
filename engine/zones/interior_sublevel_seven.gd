class_name InteriorSublevelSeven
extends RefCounted
## Sublevel Seven under Helix Tower (M3-9): the antechamber with the override
## console (rows y 18 to 23), the containment lock (the gap in the y 17 wall,
## x 12 to 17) and the arena where the Aperture Warden hangs over the aperture
## well. Its own grid; the street door is DowntownRegion.REGION["doors"]
## "sublevel_seven" (the tower outflow). North is up the screen, so the Warden
## is at the top of the frame and Clay comes in from the bottom. The well and
## the three pylon sockets are water rows: they stop feet, not sight or shots.
## The fight itself is CombatData.BOSS; nothing here is rolled.

const LAYOUT := {
	"id": "sublevel_seven",
	"name": "Sublevel Seven",
	"size": Vector2i(30, 24),
	"spawn": Vector2i(14, 21),
	"exits": [Vector2i(14, 23), Vector2i(15, 23)],
	"mood": {"ambient": "MOOD_SUBLEVEL_AMBIENT", "fog": "MOOD_SUBLEVEL_FOG", "fog_density": 0.006, "lamp": "MOOD_SUBLEVEL_LAMP"},
	# x, y, w, h, height, "", kind
	"buildings": [
		[0, 17, 12, 1, 3.3, "", "wall"], [18, 17, 12, 1, 3.3, "", "wall"],     # the lock is the gap, x 12-17
		[9, 9, 2, 2, 3.3, "", "pillar"], [19, 9, 2, 2, 3.3, "", "pillar"],      # cover: stops sight and shots
		[4, 12, 2, 2, 3.3, "", "pillar"], [24, 12, 2, 2, 3.3, "", "pillar"],
		[20, 20, 3, 1, 1.1, "", "counter"],                                     # the override console
		[2, 19, 1, 4, 2.2, "", "rack"], [5, 19, 1, 4, 2.2, "", "rack"],
	],
	# Stops feet, not sight or shots: the aperture well and the three pylon sockets.
	"water": [[14, 4, 2, 2], [15, 13, 1, 1], [5, 6, 1, 1], [24, 6, 1, 1]],
	"landmarks": {
		"override_console": {"name": "the override console", "rect": Rect2i(20, 20, 3, 1), "cell": Vector2i(21, 21)},
		"containment_lock": {"name": "the containment lock", "rect": Rect2i(12, 17, 6, 1), "cell": Vector2i(14, 18)},
		"aperture_well": {"name": "the aperture", "rect": Rect2i(14, 4, 2, 2), "cell": Vector2i(15, 7)},
	},
	# A clue the case puts in this room with no place of its own lies at this
	# landmark (CaseWorld.place_cell): the console holds the override record.
	"clue_place": "override_console",
	"evidence_sites": [Vector2i(21, 21)],
	"encounter_sites": [],          # the room's enemies are authored in CombatData.BOSS, not rolled
	"street_lights": [Vector2i(8, 21), Vector2i(21, 21), Vector2i(7, 3), Vector2i(22, 3), Vector2i(7, 14), Vector2i(22, 14)],
}

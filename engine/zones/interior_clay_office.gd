class_name InteriorClayOffice
extends RefCounted
## The precinct's ground floor (M1-9): Clay's office, the squad room, Greaves's
## desk, the evidence room and the Captain's office. Its own grid; the street
## door is DowntownRegion.REGION["doors"] "clay_office". Rows as in a zone:
## x, y, w, h, height, "", kind. Walls are 3.3 high; furniture is low. The
## map's south and east edges have no wall: the fixed camera looks from there.

const LAYOUT := {
	"id": "clay_office",
	"name": "the precinct",
	"size": Vector2i(26, 16),
	"spawn": Vector2i(6, 2),          # by the office window; the beat-1 start (M2-8)
	"exits": [Vector2i(11, 15), Vector2i(12, 15)],   # stand here and Interact to leave
	"mood": {"ambient": "MOOD_OFFICE_AMBIENT", "fog": "MOOD_OFFICE_FOG", "fog_density": 0.002, "lamp": "MOOD_OFFICE_LAMP"},
	# x, y, w, h, height, "", kind. Walls are 3.3 high; furniture is low.
	"buildings": [
		[0, 5, 6, 1, 3.3, "", "wall"], [8, 5, 3, 1, 3.3, "", "wall"],            # Clay's office, door at x 6-7
		[16, 0, 1, 3, 3.3, "", "wall"], [16, 5, 1, 4, 3.3, "", "wall"],           # evidence room, door at y 3-4
		[17, 8, 9, 1, 3.3, "", "wall"],
		[16, 9, 1, 2, 3.3, "", "wall"], [16, 13, 1, 3, 3.3, "", "wall"],          # Captain's office, door at y 11-12
		[2, 1, 3, 2, 0.9, "", "desk"],                                            # Clay's desk
		[8, 0, 2, 1, 1.6, "", "cabinet"], [11, 0, 4, 1, 1.6, "", "cabinet"],
		[3, 8, 3, 2, 0.9, "", "desk"], [3, 12, 3, 2, 0.9, "", "desk"], [9, 8, 3, 2, 0.9, "", "desk"],
		[8, 12, 6, 1, 1.1, "", "counter"],                                        # Greaves's desk
		[19, 1, 1, 5, 2.2, "", "shelf"], [22, 1, 1, 5, 2.2, "", "shelf"],         # evidence shelves
		[20, 11, 3, 2, 0.9, "", "desk"],                                          # the Captain's
	],
	"water": [],
	"landmarks": {
		"office_window": {"name": "the office window", "rect": Rect2i(5, 0, 3, 1), "cell": Vector2i(6, 1)},
		"clay_desk": {"name": "Clay's desk", "rect": Rect2i(2, 1, 3, 2), "cell": Vector2i(3, 3)},
		"varga_desk": {"name": "Varga's desk", "rect": Rect2i(3, 8, 3, 2), "cell": Vector2i(4, 10)},
		"greaves_desk": {"name": "Greaves's desk", "rect": Rect2i(8, 12, 6, 1), "cell": Vector2i(11, 13)},
		"evidence_room": {"name": "the evidence room", "rect": Rect2i(17, 0, 9, 8), "cell": Vector2i(18, 4)},
		"captain_office": {"name": "the Captain's office", "rect": Rect2i(17, 9, 9, 7), "cell": Vector2i(19, 13)},
	},
	"evidence_sites": [Vector2i(20, 6), Vector2i(1, 3), Vector2i(13, 10)],
	"encounter_sites": [],
	"street_lights": [Vector2i(6, 3), Vector2i(8, 10), Vector2i(13, 7), Vector2i(21, 4), Vector2i(21, 13)],  # ceiling lamps
}

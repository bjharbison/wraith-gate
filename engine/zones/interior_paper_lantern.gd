class_name InteriorPaperLantern
extends RefCounted
## The Paper Lantern (M3-10): Pim's bar down the west side with the bartender's
## lane behind it, Dragan's stage against the north wall, four booths along the
## east side; Okafor's is the last, nearest the door ("booth four"). Its own
## grid; the street door is DowntownRegion.REGION["doors"] "paper_lantern".
## South and east edges have no wall: the fixed camera looks from there. Nobody
## fights here: encounter_sites is empty on purpose.

const LAYOUT := {
	"id": "paper_lantern",
	"name": "the Paper Lantern",
	"size": Vector2i(24, 16),
	"spawn": Vector2i(11, 13),
	"exits": [Vector2i(11, 15), Vector2i(12, 15)],
	# A clue the case puts in this room with no place of its own is found at
	# this landmark (CaseWorld.place_cell, Interior.clue_place).
	"clue_place": "okafor_booth",
	"mood": {"ambient": "MOOD_LANTERN_AMBIENT", "fog": "MOOD_LANTERN_FOG", "fog_density": 0.004, "lamp": "MOOD_LANTERN_LAMP"},
	# x, y, w, h, height, "", kind
	"buildings": [
		[0, 0, 8, 1, 3.3, "", "wall"], [16, 0, 8, 1, 3.3, "", "wall"],          # north wall either side of the stage
		[0, 1, 1, 3, 3.3, "", "wall"], [0, 11, 1, 5, 3.3, "", "wall"],          # west wall above and below the back-bar
		[0, 4, 1, 7, 2.2, "", "shelf"],                                          # back-bar: bottles
		[2, 4, 1, 7, 1.1, "", "counter"],                                        # the bar; the lane behind it is x 1
		[8, 0, 8, 2, 0.4, "", "stage"],
		[20, 2, 3, 2, 1.2, "", "bar_booth"], [20, 5, 3, 2, 1.2, "", "bar_booth"],
		[20, 8, 3, 2, 1.2, "", "bar_booth"], [20, 11, 3, 2, 1.2, "", "bar_booth"],      # the last is Okafor's
		[7, 6, 2, 2, 0.9, "", "table"], [13, 6, 2, 2, 0.9, "", "table"],
		[10, 10, 2, 2, 0.9, "", "table"], [15, 10, 2, 2, 0.9, "", "table"],
	],
	"water": [],
	"landmarks": {
		"okafor_booth": {"name": "Okafor's booth", "rect": Rect2i(20, 11, 3, 2), "cell": Vector2i(19, 12)},
		"lantern_bar": {"name": "the Lantern's bar", "rect": Rect2i(2, 4, 1, 7), "cell": Vector2i(3, 7)},
		"lantern_stage": {"name": "the Lantern's stage", "rect": Rect2i(8, 0, 8, 2), "cell": Vector2i(11, 2)},
	},
	"evidence_sites": [Vector2i(18, 13)],
	"encounter_sites": [],
	"lamp_shade": "paper",  # InteriorView hangs a lit paper sphere at each lamp
	"street_lights": [Vector2i(5, 7), Vector2i(11, 4), Vector2i(12, 12), Vector2i(18, 3), Vector2i(18, 12)],  # paper lanterns
}

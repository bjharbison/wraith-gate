class_name ZonePrecinctRow
extends RefCounted
## Precinct Row (precinct_row). Sodium light, wet brick, tired. Home, and the safety that fails at beat 11.
## Authored layout in region tile coordinates (the whole of Downtown is one
## grid). Rules and the meaning of every key: docs/REGION.md. Map: docs/maps/downtown.txt.
## Edit by hand; tests/headless_tests.gd proves the result is connected and gated.

const LAYOUT := {
	"id": "precinct_row",
	# x, y, w, h, height (world units), sign colour key or "", kind
	"buildings": [
		[15, 69, 15, 11, 5.0, "cyan", "precinct"],
		[34, 69, 4, 3, 2.6, "yellow", "booth"],
		[0, 88, 12, 9, 3.6, "", "morgue"],
		[0, 54, 6, 6, 5.6, "", "office"],
		[0, 60, 6, 6, 5.6, "", "brick"],
		[6, 54, 6, 5, 4.2, "", "office"],
		[6, 59, 6, 7, 4.8, "", "brick"],
		[15, 54, 10, 5, 4.8, "", "brick"],
		[15, 59, 10, 7, 5.6, "", "brick"],
		[25, 54, 5, 5, 3.6, "", "brick"],
		[25, 59, 5, 7, 3.6, "", "brick"],
		[34, 54, 10, 5, 3.0, "", "brick"],
		[34, 59, 10, 7, 3.6, "", "office"],
		[47, 54, 5, 5, 3.0, "", "brick"],
		[47, 59, 5, 7, 4.8, "yellow", "brick"],
		[0, 69, 7, 9, 5.6, "", "office"],
		[7, 69, 5, 9, 3.6, "", "brick"],
		[0, 78, 6, 6, 5.6, "", "brick"],
		[6, 78, 6, 6, 3.0, "", "brick"],
		[47, 69, 5, 6, 4.8, "", "brick"],
		[47, 75, 5, 9, 3.6, "", "office"],
		[15, 88, 6, 7, 5.6, "", "office"],
		[15, 95, 6, 7, 4.2, "", "brick"],
		[21, 88, 9, 5, 4.2, "", "brick"],
		[21, 93, 9, 9, 4.8, "", "office"],
		[34, 88, 10, 5, 4.2, "", "office"],
		[34, 93, 10, 9, 3.0, "", "brick"],
		[47, 88, 5, 5, 3.0, "", "office"],
		[47, 93, 5, 9, 5.6, "", "brick"],
		[0, 105, 7, 8, 5.6, "", "brick"],
		[7, 105, 5, 8, 3.0, "", "brick"],
		[0, 113, 6, 7, 4.8, "", "brick"],
		[6, 113, 6, 7, 4.8, "", "brick"],
		[15, 105, 9, 6, 3.0, "", "office"],
		[15, 111, 9, 9, 3.0, "", "brick"],
		[24, 105, 6, 9, 4.8, "", "office"],
		[24, 114, 6, 6, 5.6, "", "office"],
		[34, 105, 10, 10, 3.0, "", "office"],
		[34, 115, 10, 5, 4.2, "", "brick"],
		[47, 105, 5, 5, 4.2, "", "brick"],
		[47, 110, 5, 10, 3.6, "", "brick"],
		# The car pool: parked cars (blocking props, M1-3), long axis north-south.
		[35, 74, 2, 4, 1.5, "", "car"], [35, 79, 2, 4, 1.5, "", "car"],
		[41, 74, 2, 4, 1.5, "", "car"], [41, 79, 2, 4, 1.5, "", "car"],
	],
	"water": [],
	# Named places the story and the side cast refer to. rect is the footprint,
	# cell is where a person stands to use or talk at it (always walkable).
	"landmarks": {
		"precinct": {"name": "the precinct", "rect": Rect2i(15, 69, 15, 11), "cell": Vector2i(22, 80)},
		"car_pool": {"name": "the car pool", "rect": Rect2i(34, 72, 10, 12), "cell": Vector2i(39, 78)},
		"morgue": {"name": "the city morgue", "rect": Rect2i(0, 88, 12, 9), "cell": Vector2i(6, 97)},
		"row_corner": {"name": "the Row at Gantry Street", "rect": Rect2i(30, 84, 4, 4), "cell": Vector2i(32, 86)},
	},
	# Seeded content picks from these. Evidence: 8 per zone. Encounters: 14 per
	# zone, 12+ tiles from the opening spawn and 7+ from any gate.
	"evidence_sites": [
		Vector2i(45, 115), Vector2i(13, 56), Vector2i(1, 100), Vector2i(45, 77), Vector2i(16, 81), Vector2i(25, 103),
		Vector2i(45, 56), Vector2i(45, 96),
	],
	"encounter_sites": [
		Vector2i(45, 53), Vector2i(13, 118), Vector2i(1, 67), Vector2i(45, 93), Vector2i(13, 91), Vector2i(45, 118),
		Vector2i(31, 73), Vector2i(28, 103), Vector2i(13, 53), Vector2i(1, 103), Vector2i(31, 58), Vector2i(50, 67),
		Vector2i(17, 67), Vector2i(31, 117),
	],
	"street_lights": [
		Vector2i(0, 52), Vector2i(46, 113), Vector2i(51, 53), Vector2i(3, 97), Vector2i(30, 78), Vector2i(26, 52),
		Vector2i(51, 87), Vector2i(14, 116), Vector2i(30, 99), Vector2i(12, 69), Vector2i(46, 70), Vector2i(16, 87),
		Vector2i(30, 119), Vector2i(16, 102),
	],
	# Steam vents (M1-17): street tiles with one wall, to the north or west (a face
	# the camera sees). View only; ZoneView builds a steam column on each.
	"steam_vents": [Vector2i(19, 80), Vector2i(44, 113), Vector2i(44, 58), Vector2i(12, 115)],
}

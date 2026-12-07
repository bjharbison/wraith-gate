class_name ZoneHelixPlaza
extends RefCounted
## Helix Plaza (helix_plaza). White glass, clean, watched. The tower you cannot get into.
## Authored layout in region tile coordinates (the whole of Downtown is one
## grid). Rules and the meaning of every key: docs/REGION.md. Map: docs/maps/downtown.txt.
## Edit by hand; tests/headless_tests.gd proves the result is connected and gated.

const LAYOUT := {
	"id": "helix_plaza",
	# x, y, w, h, height (world units), sign colour key or "", kind
	"buildings": [
		[0, 0, 16, 14, 6.0, "", "lab"],
		[0, 17, 16, 13, 7.5, "", "office"],
		[0, 33, 16, 13, 5.0, "", "lab"],
		[20, 2, 18, 9, 6.5, "", "lab"],
		[20, 13, 18, 9, 5.5, "cyan", "lab"],
		[40, 2, 28, 20, 16.0, "cyan", "tower"],
		[20, 30, 24, 2, 1.6, "", "fence"],
		[48, 30, 24, 2, 1.6, "", "fence"],
		[22, 34, 8, 5, 3.2, "", "bay"],
		[64, 34, 6, 3, 2.8, "cyan", "dock"],
		[36, 36, 2, 2, 2.6, "", "post"],
		[36, 41, 2, 2, 2.6, "", "post"],
		[54, 36, 2, 2, 2.6, "", "post"],
		[54, 41, 2, 2, 2.6, "", "post"],
		[24, 40, 2, 4, 1.8, "", "van"],  # the examiner's van, in front of the bay; you stand at (26, 40)
		[63, 39, 2, 5, 2.2, "cyan", "shuttle"],  # the shuttle at the dock; you stand at (66, 40)
	],
	"water": [],
	# Named places the story and the side cast refer to. rect is the footprint,
	# cell is where a person stands to use or talk at it (always walkable).
	"landmarks": {
		"helix_tower": {"name": "Helix Tower", "rect": Rect2i(40, 2, 28, 20), "cell": Vector2i(54, 23)},
		"sealed_lift": {"name": "the sealed lift", "rect": Rect2i(52, 21, 4, 1), "cell": Vector2i(54, 22)},
		"plaza_gate": {"name": "the plaza gate", "rect": Rect2i(44, 30, 4, 2), "cell": Vector2i(46, 33)},
		"shuttle_dock": {"name": "the shuttle dock", "rect": Rect2i(62, 38, 8, 6), "cell": Vector2i(66, 40)},
		"examiners_bay": {"name": "the examiner's bay", "rect": Rect2i(22, 34, 8, 5), "cell": Vector2i(26, 40)},
	},
	# Seeded content picks from these. Evidence: 8 per zone. Encounters: 14 per
	# zone, 12+ tiles from the opening spawn and 7+ from any gate.
	"evidence_sites": [
		Vector2i(70, 44), Vector2i(4, 15), Vector2i(29, 48), Vector2i(69, 4), Vector2i(46, 23), Vector2i(4, 47),
		Vector2i(24, 26), Vector2i(49, 44),
	],
	"encounter_sites": [
		Vector2i(70, 1), Vector2i(1, 48), Vector2i(52, 48), Vector2i(18, 1), Vector2i(30, 28), Vector2i(70, 28),
		Vector2i(1, 15), Vector2i(23, 48), Vector2i(50, 23), Vector2i(11, 31), Vector2i(70, 47), Vector2i(18, 17),
		Vector2i(39, 40), Vector2i(57, 35),
	],
	"street_lights": [
		Vector2i(71, 3), Vector2i(0, 46), Vector2i(50, 49), Vector2i(21, 1), Vector2i(26, 32), Vector2i(71, 32),
		Vector2i(46, 1), Vector2i(52, 22), Vector2i(6, 16), Vector2i(19, 49), Vector2i(68, 49), Vector2i(33, 12),
		Vector2i(9, 32), Vector2i(34, 49),
	],
	# Steam vents (M1-17): street tiles with one wall, to the north or west (a face
	# the camera sees). View only; ZoneView builds a steam column on each.
	"steam_vents": [Vector2i(57, 22), Vector2i(6, 46)],
}

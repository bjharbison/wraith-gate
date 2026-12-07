class_name ZoneCanalEdge
extends RefCounted
## Canal Edge (canal_edge). Black water and reflections. The quiet zone, and the back way in.
## Authored layout in region tile coordinates (the whole of Downtown is one
## grid). Rules and the meaning of every key: docs/REGION.md. Map: docs/maps/downtown.txt.
## Edit by hand; tests/headless_tests.gd proves the result is connected and gated.

const LAYOUT := {
	"id": "canal_edge",
	# x, y, w, h, height (world units), sign colour key or "", kind
	"buildings": [
		[74, 0, 6, 6, 4.0, "", "outflow"],
		[100, 2, 12, 10, 4.4, "yellow", "mission"],
		[82, 0, 7, 5, 5.0, "", "warehouse"],
		[82, 5, 7, 7, 4.0, "", "boathouse"],
		[89, 0, 7, 6, 4.0, "", "boathouse"],
		[89, 6, 7, 6, 3.2, "", "boathouse"],
		[112, 0, 7, 6, 3.2, "", "warehouse"],
		[112, 6, 7, 6, 4.0, "", "warehouse"],
		[119, 0, 9, 6, 4.0, "", "boathouse"],
		[119, 6, 9, 6, 5.0, "green", "boathouse"],
		[128, 0, 6, 7, 3.2, "", "warehouse"],
		[128, 7, 6, 5, 3.2, "", "boathouse"],
		[134, 0, 6, 6, 3.2, "", "warehouse"],
		[134, 6, 6, 6, 5.0, "", "boathouse"],
		[144, 0, 7, 6, 4.0, "", "boathouse"],
		[144, 6, 7, 6, 5.0, "", "boathouse"],
		[151, 0, 9, 7, 4.0, "", "warehouse"],
		[151, 7, 9, 5, 3.2, "", "boathouse"],
		[74, 34, 8, 7, 3.8, "", "tenement"],
		[74, 41, 8, 5, 3.8, "green", "warehouse"],
		[82, 34, 8, 5, 3.2, "", "tenement"],
		[82, 39, 8, 7, 3.8, "", "warehouse"],
		[94, 34, 5, 6, 3.2, "", "warehouse"],
		[94, 40, 5, 6, 4.6, "", "warehouse"],
		[99, 34, 7, 6, 3.8, "", "tenement"],
		[99, 40, 7, 6, 5.4, "", "warehouse"],
		[108, 34, 5, 6, 4.6, "", "warehouse"],
		[108, 40, 5, 6, 3.2, "", "warehouse"],
		[113, 34, 6, 6, 5.4, "", "warehouse"],
		[119, 34, 5, 6, 5.4, "", "tenement"],
		[113, 40, 6, 6, 3.8, "", "tenement"],
		[119, 40, 5, 6, 3.8, "green", "warehouse"],
		[128, 34, 7, 6, 4.6, "", "warehouse"],
		[128, 40, 7, 6, 3.2, "", "warehouse"],
		[135, 34, 5, 6, 5.4, "", "warehouse"],
		[135, 40, 5, 6, 3.8, "green", "warehouse"],
		[144, 34, 6, 7, 4.6, "", "warehouse"],
		[144, 41, 6, 5, 4.6, "", "warehouse"],
		[150, 34, 5, 6, 3.8, "", "warehouse"],
		[155, 34, 5, 6, 5.4, "", "warehouse"],
		[150, 40, 5, 6, 5.4, "", "tenement"],
		[155, 40, 5, 6, 3.8, "", "warehouse"],
		[114, 29, 2, 1, 1.4, "yellow", "ferry_hut"],  # Tam's hut beside the stage; you stand at (116, 28)
	],
	# x, y, w, h. Water stops feet, not eyes or shots.
	"water": [
		[74, 18, 22, 10],
		[100, 18, 40, 7],
		[144, 18, 16, 10],
		[100, 25, 16, 3],
		[118, 25, 22, 3],
	],
	# Named places the story and the side cast refer to. rect is the footprint,
	# cell is where a person stands to use or talk at it (always walkable).
	"landmarks": {
		"tower_outflow": {"name": "the tower outflow", "rect": Rect2i(74, 0, 6, 6), "cell": Vector2i(76, 6)},
		"mission": {"name": "Sister Amparo's mission", "rect": Rect2i(100, 2, 12, 10), "cell": Vector2i(106, 12)},
		"ferry_stage": {"name": "Tam's ferry stage", "rect": Rect2i(116, 25, 2, 3), "cell": Vector2i(116, 28)},
		"west_bridge": {"name": "the west bridge", "rect": Rect2i(96, 18, 4, 10), "cell": Vector2i(98, 23)},
		"east_bridge": {"name": "the east bridge", "rect": Rect2i(140, 18, 4, 10), "cell": Vector2i(142, 23)},
	},
	# Seeded content picks from these. Evidence: 8 per zone. Encounters: 14 per
	# zone, 12+ tiles from the opening spawn and 7+ from any gate.
	"evidence_sites": [
		Vector2i(155, 48), Vector2i(75, 7), Vector2i(104, 48), Vector2i(141, 4), Vector2i(107, 15), Vector2i(131, 32),
		Vector2i(83, 32), Vector2i(151, 29),
	],
	"encounter_sites": [
		Vector2i(158, 48), Vector2i(75, 10), Vector2i(108, 48), Vector2i(141, 1), Vector2i(110, 14), Vector2i(75, 47),
		Vector2i(134, 31), Vector2i(91, 29), Vector2i(158, 16), Vector2i(97, 1), Vector2i(128, 14), Vector2i(140, 48),
		Vector2i(116, 32), Vector2i(152, 32),
	],
	"street_lights": [
		Vector2i(74, 49), Vector2i(159, 12), Vector2i(104, 1), Vector2i(123, 49), Vector2i(157, 46), Vector2i(74, 15),
		Vector2i(98, 33), Vector2i(130, 12), Vector2i(139, 33), Vector2i(143, 0), Vector2i(80, 33), Vector2i(91, 12),
		Vector2i(106, 49), Vector2i(118, 33),
	],
	# Steam vents (M1-17): street tiles with one wall, to the north or west (a face
	# the camera sees). View only; ZoneView builds a steam column on each.
	"steam_vents": [Vector2i(79, 6), Vector2i(155, 46), Vector2i(105, 46), Vector2i(140, 6)],
}

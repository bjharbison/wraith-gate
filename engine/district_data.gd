class_name DistrictData
extends RefCounted
## Authored layout for Downtown. Buildings are rectangles in tile space; every
## tile not covered by a building and inside the bounds is walkable street.
## Seeded content (evidence, enemies) picks from the candidate lists below.

const DOWNTOWN := {
	"id": "downtown",
	"name": "Downtown",
	"size": Vector2i(32, 24),
	"player_spawn": Vector2i(14, 12),
	# x, y, w, h, height (world units), sign colour key or "" for none
	"buildings": [
		[2, 2, 5, 4, 3.5, "magenta"],
		[9, 2, 4, 3, 5.5, ""],
		[16, 2, 6, 4, 4.5, "cyan"],
		[25, 2, 5, 5, 6.0, ""],
		[2, 9, 4, 5, 3.0, "yellow"],
		[9, 8, 6, 3, 2.8, ""],
		[19, 9, 4, 4, 5.0, "green"],
		[26, 10, 4, 4, 4.0, ""],
		[2, 17, 6, 4, 4.5, ""],
		[11, 15, 4, 6, 5.5, "magenta"],
		[18, 17, 5, 4, 3.2, "cyan"],
		[25, 17, 5, 5, 5.0, "yellow"],
	],
	"evidence_candidates": [
		Vector2i(7, 7), Vector2i(23, 7), Vector2i(4, 15), Vector2i(16, 13),
		Vector2i(24, 15), Vector2i(9, 22), Vector2i(30, 8), Vector2i(16, 22),
	],
	# Kept at least 9 tiles from player_spawn so the opening is safe (tested).
	"enemy_candidates": [
		Vector2i(6, 6), Vector2i(14, 1), Vector2i(23, 5), Vector2i(30, 15),
		Vector2i(1, 14), Vector2i(30, 4), Vector2i(23, 14), Vector2i(9, 20),
		Vector2i(16, 21), Vector2i(23, 22), Vector2i(30, 22), Vector2i(1, 22),
	],
	# Steam vents (M1-7): street cells directly south or east of a building, the
	# faces the camera sees. Presentation only; a test keeps them on the street.
	"steam_vents": [Vector2i(4, 6), Vector2i(12, 11), Vector2i(15, 17), Vector2i(20, 13), Vector2i(23, 19), Vector2i(27, 7)],
	"street_lights": [
		Vector2i(8, 7), Vector2i(15, 7), Vector2i(24, 8), Vector2i(7, 15),
		Vector2i(17, 15), Vector2i(24, 16), Vector2i(10, 22), Vector2i(31, 15),
	],
}

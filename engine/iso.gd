class_name Iso
extends RefCounted
## The only place tile space and 3D world space meet.
## Tile (x, y) occupies world X in [x, x+1] and world Z in [y, y+1].

const YAW_DEG := 45.0
const PITCH_DEG := -35.264


static func to_world(tile_pos: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(tile_pos.x, height, tile_pos.y)


static func to_tile(world_pos: Vector3) -> Vector2:
	return Vector2(world_pos.x, world_pos.z)


static func cell_of(tile_pos: Vector2) -> Vector2i:
	return Vector2i(floori(tile_pos.x), floori(tile_pos.y))


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x + 0.5, cell.y + 0.5)


## Turns a stick/keyboard vector (x right, y down on screen) into a tile-space
## direction, so "up" moves up the screen whatever the camera yaw.
static func screen_to_tile_dir(input: Vector2, yaw_deg: float = YAW_DEG) -> Vector2:
	if input.length_squared() < 0.0001:
		return Vector2.ZERO
	var yaw := deg_to_rad(yaw_deg)
	var right := Vector2(cos(yaw), -sin(yaw))
	var forward := Vector2(-sin(yaw), -cos(yaw))
	var dir := right * input.x + forward * (-input.y)
	return dir.limit_length(1.0)

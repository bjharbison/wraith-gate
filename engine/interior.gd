class_name Interior
extends RefCounted
## One room set (M1-9): its own small tile grid, separate from the region's.
## A door on the street pairs with exit cells inside. Layout data is in
## engine/zones/interior_<id>.gd; WorldSpaces moves Clay between grids.

var id := ""
var layout := {}
var grid := WorldGrid.new()


## grid.build(p_layout): size, buildings and water work as they do for a zone.
func build(p_layout: Dictionary) -> void:
	layout = p_layout
	id = String(p_layout.get("id", ""))
	grid = WorldGrid.new()
	grid.build(p_layout)


func spawn() -> Vector2i:
	return layout.get("spawn", Vector2i.ZERO)


func exits() -> Array:
	return layout.get("exits", [])


func is_exit(cell: Vector2i) -> bool:
	return exits().has(cell)


## {} if unknown.
func landmark(name: String) -> Dictionary:
	var marks: Dictionary = layout.get("landmarks", {})
	return marks.get(name, {})


func display_name() -> String:
	return String(layout.get("name", id))


## The landmark where a clue that names this room but no landmark is found
## (the layout's "clue_place", M3-9 and M3-10); "" when the layout has none.
func clue_place() -> String:
	return String(layout.get("clue_place", ""))

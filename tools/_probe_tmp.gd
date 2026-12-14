extends SceneTree
func _init() -> void:
	var s = load("res://engine/main.gd")
	print("loaded ", s != null)
	var m = s.new()
	print("inst ", m != null, " ", m.has_method("_enter_zone"))
	print("City? ", Engine.has_singleton("City"), " ", root.get_node_or_null("City"))
	m.free()
	quit(0)

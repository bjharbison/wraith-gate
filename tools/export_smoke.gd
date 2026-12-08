extends SceneTree
## Export smoke test (M0-9): run against an exported pack, not the project:
##   godot --headless --main-pack build/<pack>.pck --script <abs path>/tools/export_smoke.gd
## Exits 0 when the pack carries the story data, the shaders and the main scene, 1 otherwise.

## path -> a key the parsed file must have. M2-4: the dialogue files ship too.
const MUST_READ := {"res://story/data/cast.json": "core", "res://story/dialogue/varga.json": "person"}


func _init() -> void:
	var ok := true
	for path in MUST_READ:
		var text := FileAccess.get_file_as_string(path)
		var data = JSON.parse_string(text) if text != "" else null
		if not (data is Dictionary) or not data.has(MUST_READ[path]):
			print("EXPORT SMOKE missing or unreadable: ", path)
			ok = false
	# Shaders and their includes (M1-5): a pack without them draws magenta streets.
	for path in MaterialLibrary.shader_files():
		if not ResourceLoader.exists(path):
			print("EXPORT SMOKE missing: ", path)
			ok = false
	if not ResourceLoader.exists("res://engine/main.tscn"):
		print("EXPORT SMOKE missing main scene")
		ok = false
	print("EXPORT SMOKE ", "ok" if ok else "FAILED")
	quit(0 if ok else 1)

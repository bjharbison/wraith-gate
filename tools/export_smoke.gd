extends SceneTree
## Export smoke test (M0-9): run against an exported pack, not the project:
##   godot --headless --main-pack build/<pack>.pck --script <abs path>/tools/export_smoke.gd
## Exits 0 when the pack carries the story data, the shaders and the main scene, 1 otherwise.

const MUST_READ := ["res://story/data/cast.json"]
## Shaders and their includes (M1-5): a pack without them draws magenta streets.
const MUST_EXIST := [
	"res://assets/materials/shaders/wet_street.gdshader",
	"res://assets/materials/shaders/grime_fade.gdshader",
	"res://assets/materials/shaders/noise.gdshaderinc",
	"res://assets/materials/shaders/grime.gdshaderinc",
	"res://assets/materials/shaders/neon_sign.gdshaderinc",
]


func _init() -> void:
	var ok := true
	for path in MUST_READ:
		var text := FileAccess.get_file_as_string(path)
		var data = JSON.parse_string(text) if text != "" else null
		if not (data is Dictionary) or not data.has("core"):
			print("EXPORT SMOKE missing or unreadable: ", path)
			ok = false
	for path in MUST_EXIST:
		if not ResourceLoader.exists(path):
			print("EXPORT SMOKE missing: ", path)
			ok = false
	if not ResourceLoader.exists("res://engine/main.tscn"):
		print("EXPORT SMOKE missing main scene")
		ok = false
	print("EXPORT SMOKE ", "ok" if ok else "FAILED")
	quit(0 if ok else 1)

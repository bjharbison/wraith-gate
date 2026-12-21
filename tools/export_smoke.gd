extends SceneTree
## Export smoke test (M0-9): run against an exported pack, not the project:
##   godot --headless --main-pack build/<pack>.pck --script <abs path>/tools/export_smoke.gd
## Exits 0 when the pack carries the story data, the shaders and the main scene, 1 otherwise.

## path -> a key the parsed file must have. M2-4: the dialogue files ship too.
## M2-3: the frozen Canon Case and the text tables.
const MUST_READ := {"res://story/data/cast.json": "core", "res://story/dialogue/varga.json": "person",
	"res://story/canon_case.json": "clues", "res://story/text/canon_clues.json": "c_call",
	"res://story/text/beats.json": "midpoint", "res://story/text/epilogues.json": "canon",
	"res://story/text/hints.json": "link", "res://story/text/promises.json": "warning",
	"res://story/text/city.json": "lines", "res://story/text/system.json": "checkpoint",
	"res://story/text/journal.json": "canon", "res://story/text/finale.json": "aperture",
	"res://story/text/clues.json": "c_call", "res://story/text/map.json": "closed",
	"res://story/text/casefile.json": "verdict_wrong", "res://story/text/vendors.json": "seo_cart",
	"res://story/text/credits.json": "pages"}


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
	# M4-3: the sound files (generated sounds have no file).
	for role in AssetTable.roles("audio"):
		var path := AssetTable.path("audio", role)
		if not ResourceLoader.exists(path):
			print("EXPORT SMOKE missing: ", path)
			ok = false
	if not ResourceLoader.exists("res://engine/main.tscn"):
		print("EXPORT SMOKE missing main scene")
		ok = false
	print("EXPORT SMOKE ", "ok" if ok else "FAILED")
	quit(0 if ok else 1)

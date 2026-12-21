extends SceneTree
## M4-16: writes the licence file that goes into each build zip:
##   godot --headless --path . --script tools/build_licenses.gd -- --out=<absolute path>/LICENSES.md
## Exits 0 when the file was written, 1 otherwise (no --out, or the write
## failed). The engine's texts come from the engine itself, so they are exact
## for the version in use. A build output: never committed to main.


func _init() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	if out == "":
		print("LICENSES needs --out=<absolute path>")
		quit(1)
		return
	var assets := FileAccess.get_file_as_string("res://assets/LICENSES.md")
	var f := FileAccess.open(out, FileAccess.WRITE) if assets != "" else null
	if f == null:
		print("LICENSES FAILED: could not read assets/LICENSES.md or write ", out)
		quit(1)
		return
	f.store_string(text(assets))
	f.close()
	print("LICENSES written: ", out)
	quit(0)


## The whole file. assets_md: the text of assets/LICENSES.md.
static func text(assets_md: String) -> String:
	var parts: Array = ["# Wraith Gate %s: licences" % GameVersion.label(),
		"## Godot Engine",
		"This game uses Godot Engine, available under the following license:",
		Engine.get_license_text().strip_edges(),
		"## Third-party parts of Godot Engine"]
	var info := Engine.get_copyright_info()
	for i in range(1, info.size()):  # the first entry is the engine itself
		var lines: Array = [String(info[i]["name"])]
		for part in info[i]["parts"]:
			for c in part["copyright"]:
				lines.append("Copyright (c) " + String(c))
			lines.append("License: " + String(part["license"]))
		parts.append("\n".join(PackedStringArray(lines)))
	parts.append("## Licence texts")
	var texts := Engine.get_license_info()
	for k in texts:
		parts.append("### %s" % k)
		parts.append(String(texts[k]).strip_edges())
	parts.append("## Art and sound")
	parts.append(assets_md)
	return "\n\n".join(PackedStringArray(parts))

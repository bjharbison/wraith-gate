class_name SaveStore
extends Node
## Atomic, versioned JSON saves. Tile-space data only: positions are [x, y]
## arrays (Vector2/Vector3 do not survive JSON). Autoload name: SaveSystem.
##
## Version line: the 3D rewrite restarts at v1. Add migrations as
## _migrate_<n>_to_<n+1>() and list them in migrate(); never jump versions.

const SAVE_VERSION := 1

signal saved
signal loaded(data: Dictionary)

var save_path := "user://wraith_gate_save.json"


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func write(data: Dictionary) -> bool:
	var payload := data.duplicate(true)
	payload["save_version"] = SAVE_VERSION
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Wraith Gate: cannot open %s for writing." % tmp)
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	var dir := DirAccess.open(save_path.get_base_dir())
	if dir == null:
		return false
	if dir.file_exists(save_path.get_file()):
		dir.remove(save_path.get_file())
	if dir.rename(tmp.get_file(), save_path.get_file()) != OK:
		push_error("Wraith Gate: atomic rename failed.")
		return false
	saved.emit()
	return true


func read() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Wraith Gate: save unreadable; ignoring it.")
		return {}
	var data: Dictionary = migrate(parsed)
	loaded.emit(data)
	return data


func delete() -> void:
	if has_save():
		DirAccess.open(save_path.get_base_dir()).remove(save_path.get_file())


func migrate(data: Dictionary) -> Dictionary:
	var v := int(data.get("save_version", 1))
	# Chain step by step as versions are added, e.g.
	# if v < 2: data = _migrate_1_to_2(data)
	if v > SAVE_VERSION:
		push_warning("Wraith Gate: save is from a newer build (v%d)." % v)
	return data

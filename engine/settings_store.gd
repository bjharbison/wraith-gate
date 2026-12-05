class_name SettingsStore
extends Node
## Player settings, separate from the save: they belong to the machine, not the
## case file, and survive New Game. Autoload name: Settings.

const SETTINGS_VERSION := 1
const DEFAULTS := {"quality": "", "reduced_motion": false, "text_scale": 1.0,
	"difficulty": "normal", "health_steps": 0}
const TEXT_SCALE_MIN := 0.8
const TEXT_SCALE_MAX := 1.5

signal changed(key: String)

var path := "user://settings.json"
var values := {}


func _ready() -> void:
	load_settings()


## Missing or corrupt file -> defaults; never errors.
func load_settings() -> void:
	values = DEFAULTS.duplicate(true)
	if not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return
	for key in DEFAULTS:
		if json.data.has(key):
			var v = _validated(key, json.data[key])
			if v != null:
				values[key] = v


## Written to a .tmp file, then renamed into place, like SaveStore.
func save_settings() -> bool:
	var out := {"settings_version": SETTINGS_VERSION}
	out.merge(values)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Wraith Gate: cannot write settings to %s." % tmp)
		return false
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return false
	if dir.file_exists(path.get_file()):
		dir.remove(path.get_file())
	return dir.rename(tmp.get_file(), path.get_file()) == OK


func get_value(key: String):
	return values.get(key, DEFAULTS.get(key))


## Validates, emits changed, saves. Invalid values and unknown keys are ignored.
func set_value(key: String, value) -> void:
	if not DEFAULTS.has(key):
		return
	var v = _validated(key, value)
	if v == null:
		push_warning("Wraith Gate: ignored setting %s = %s." % [key, str(value)])
		return
	values[key] = v
	changed.emit(key)
	save_settings()


## The stored preset id when valid; "" (auto) or anything else follows detect_default().
func quality() -> String:
	var id := String(values.get("quality", ""))
	return id if QualityPresets.is_valid(id) else QualityPresets.detect_default()


## The cleaned value, or null when it is not acceptable.
static func _validated(key: String, value):
	match key:
		"quality":
			if value is String and (value == "" or QualityPresets.is_valid(value)):
				return value
		"reduced_motion":
			if value is bool:
				return value
		"text_scale":
			if value is float or value is int:
				return clampf(float(value), TEXT_SCALE_MIN, TEXT_SCALE_MAX)
		"difficulty":
			if value is String and CombatData.is_difficulty(value):
				return value
		"health_steps":
			# JSON reads numbers back as floats; only whole numbers are steps.
			if value is int or (value is float and value == floorf(value)):
				return clampi(int(value), 0, CombatData.HEALTH_STEPS_MAX)
	return null

class_name SettingsStore
extends Node
## Player settings, separate from the save: they belong to the machine, not the
## case file, and survive New Game. Autoload name: Settings.

const SETTINGS_VERSION := 1
const DEFAULTS := {"quality": "", "reduced_motion": false, "text_scale": 1.0,
	"difficulty": "normal", "health_steps": 0,
	"tutorial": true, "tutorial_seen": [], "sprint_mode": "hold",
	"bindings": {"pad": {}, "keys": {}}, "move_stick": "left",
	"volume_master": SoundData.VOLUME_DEFAULT, "volume_sfx": SoundData.VOLUME_DEFAULT, "volume_ambience": SoundData.VOLUME_DEFAULT}
const TEXT_SCALE_MIN := 0.8
const TEXT_SCALE_MAX := 1.5
const TEXT_SCALES := [0.8, 1.0, 1.25, 1.5]      # the menu's steps (M4-2); first and last are TEXT_SCALE_MIN and TEXT_SCALE_MAX
const SPRINT_MODES := ["hold", "toggle"]        # M4-2
const MOVE_STICKS := ["left", "right"]          # M4-8: which stick moves Clay

signal changed(key: String)

var path := "user://settings.json"
var values := {}
var _extra := {}  # M4-2: keys in the file this build does not know, written back untouched


func _ready() -> void:
	load_settings()


## Missing or corrupt file -> defaults; never errors.
func load_settings() -> void:
	values = DEFAULTS.duplicate(true)
	_extra = {}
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
	for key in json.data:
		if not DEFAULTS.has(key) and key != "settings_version":
			_extra[key] = json.data[key]


## Written to a .tmp file, then renamed into place, like SaveStore.
func save_settings() -> bool:
	var out := {"settings_version": SETTINGS_VERSION}
	out.merge(_extra.duplicate(true))
	out.merge(values, true)  # a known key always wins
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
		"tutorial":
			if value is bool:
				return value
		"tutorial_seen":
			if value is Array:
				return TutorialData.clean_seen(value)  # a cleaned copy, never the caller's array
		"sprint_mode":
			if value is String and SPRINT_MODES.has(value):
				return value
		"bindings":
			# M4-8: only the changed slots; an empty value is "all defaults".
			if value is Dictionary:
				return InputBindings.cleaned(value)
		"move_stick":
			if value is String and MOVE_STICKS.has(value):
				return value
		"volume_master", "volume_sfx", "volume_ambience":
			# M4-3: steps 0..10; JSON reads numbers back as floats, only whole numbers are steps.
			if value is int or (value is float and value == floorf(value)):
				return clampi(int(value), 0, SoundData.VOLUME_MAX)
	return null

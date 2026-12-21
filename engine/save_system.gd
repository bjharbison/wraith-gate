class_name SaveStore
extends Node
## Atomic, versioned JSON saves. Tile-space data only: positions are [x, y]
## arrays (Vector2/Vector3 do not survive JSON). Autoload name: SaveSystem.
##
## Version line: the 3D rewrite restarts at v1. Add migrations as
## _migrate_<n>_to_<n+1>() and list them in migrate(); never jump versions.
##
## v2 is the frame for all of v0.1: player, zones.<id> (each with its own
## defeated ledger and live snapshot), story, quests, city. Later items add
## keys with safe defaults instead of bumping the version. A save from a newer
## build is refused and never touched. Reading an older file copies it once to
## <name>.v<old>.bak.json; the migrated data is written by the next save.
##
## Two files, one format (M4-15): slot "save" is the player's own file and slot
## "auto" the checkpoint. Both hold the same payload at the same version, migrate
## and back up the same way, and either can be copied over the other by hand.
## Every method takes the slot last and defaults to "save".

const SAVE_VERSION := 2
const DEFAULT_ZONE := "downtown"

signal saved
signal loaded(data: Dictionary)

## Player keys CombatSystem.to_save writes only while they hold something
## (M3-7's Hack cooldown). Absent means zero, so the previous payload's value
## must never come back (M4-4: a reload restarted a Hack long since ready).
const PLAYER_WHEN_SET := ["hack_cd"]

const SLOTS := ["save", "auto"]   # "save": the player's own; "auto": the checkpoint (M4-15)

var save_path := "user://wraith_gate_save.json"
var auto_path := "user://wraith_gate_autosave.json"
var _last_error := ""


## The file of a slot; "" for a slot that is not in SLOTS.
func path_of(slot: String = "save") -> String:
	match slot:
		"save":
			return save_path
		"auto":
			return auto_path
	return ""


func has_save(slot: String = "save") -> bool:
	var path := path_of(slot)
	return path != "" and FileAccess.file_exists(path)


func write(data: Dictionary, slot: String = "save") -> bool:
	var path := path_of(slot)
	if path == "":
		push_error("Wraith Gate: unknown save slot %s." % slot)
		return false
	var payload := data.duplicate(true)
	payload["save_version"] = SAVE_VERSION
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Wraith Gate: cannot open %s for writing." % tmp)
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return false
	if dir.file_exists(path.get_file()):
		dir.remove(path.get_file())
	if dir.rename(tmp.get_file(), path.get_file()) != OK:
		push_error("Wraith Gate: atomic rename failed.")
		return false
	saved.emit()
	return true


func read(slot: String = "save") -> Dictionary:
	_last_error = ""
	var path := path_of(slot)
	if not has_save(slot):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		_last_error = "unreadable"
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Wraith Gate: save unreadable; ignoring it.")
		_last_error = "unreadable"
		return {}
	var old := int(parsed.get("save_version", 1))
	var data: Dictionary = migrate(parsed)
	if data.is_empty():
		return {}  # newer build: refused, file left as it is
	if old < SAVE_VERSION:
		_write_backup(text, old, slot)
	loaded.emit(data)
	return data


## "", "newer_save" or "unreadable", for the last read() or migrate().
func last_error() -> String:
	return _last_error


func backup_path(old_version: int, slot: String = "save") -> String:
	return "%s.v%d.bak.json" % [path_of(slot).get_basename(), old_version]


func _write_backup(text: String, old_version: int, slot: String = "save") -> void:
	var path := backup_path(old_version, slot)
	if FileAccess.file_exists(path):
		return  # once: the first backup is the original
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Wraith Gate: could not write save backup %s." % path)
		return
	f.store_string(text)
	f.close()


func delete(slot: String = "save") -> void:
	if has_save(slot):
		var path := path_of(slot)
		DirAccess.open(path.get_base_dir()).remove(path.get_file())


## Seconds since the epoch the slot's file was last written; 0 when there is no
## file or the slot is unknown; at least 1 when the file exists.
func modified_time(slot: String) -> int:
	if not has_save(slot):
		return 0
	return maxi(1, int(FileAccess.get_modified_time(path_of(slot))))


## "save", "auto", or "" when neither file exists.
func newest_slot() -> String:
	return newer(modified_time("save"), modified_time("auto"))


## The rule newest_slot uses, without a file: "" when both are 0; "auto" when
## auto_time > 0 and auto_time >= save_time (a tie goes to the checkpoint); else "save".
static func newer(save_time: int, auto_time: int) -> String:
	if save_time <= 0 and auto_time <= 0:
		return ""
	if auto_time > 0 and auto_time >= save_time:
		return "auto"
	return "save"


## Chains migrations one step at a time. Returns {} (and sets last_error to
## "newer_save") for a save from a newer build. Idempotent on current data.
func migrate(data: Dictionary) -> Dictionary:
	var v := int(data.get("save_version", 1))
	if v > SAVE_VERSION:
		push_warning("Wraith Gate: save is from a newer build (v%d); not loading it." % v)
		_last_error = "newer_save"
		return {}
	if v < 2:
		data = _migrate_1_to_2(data)
	return data


static func _migrate_1_to_2(data: Dictionary) -> Dictionary:
	var gen := int(data.get("generation_version", 1))
	var out := empty_v2(String(data.get("seed", "")), gen, "new")
	var combat: Dictionary = data.get("combat", {})
	var player: Dictionary = out["player"]
	for k in combat.get("player", {}).keys():
		player[k] = combat["player"][k]
	player["zone"] = DEFAULT_ZONE
	player["level_choices"] = []
	var zone: Dictionary = out["zones"][DEFAULT_ZONE]
	zone["defeated"] = combat.get("defeated", []).duplicate()
	zone["enemies"] = combat.get("enemies", []).duplicate(true)
	var story: Dictionary = out["story"]
	for k in data.get("story", {}).keys():
		story[k] = data["story"][k]
	var city: Dictionary = out["city"]
	for k in data.get("city", {}).keys():
		city[k] = data["city"][k]
	# Keys v1 did not know about are carried, so nothing is ever dropped.
	for k in data.keys():
		if not out.has(k) and not k in ["combat", "save_version"]:
			out[k] = data[k]
	out["save_version"] = 2
	return out


static func empty_v2(seed: String, generation_version: int, mode: String) -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"seed": seed,
		"generation_version": generation_version,
		"mode": mode,
		"playtime_ticks": 0,
		"player": {"zone": DEFAULT_ZONE, "level_choices": []},
		"zones": {DEFAULT_ZONE: {"visited": true, "defeated": [], "enemies": []}},
		"story": {
			"collected": [], "beat": 0, "facts": [], "flags": {},
			"board": {"links": []}, "interviews": {}, "accused": "",
		},
		"quests": {},
		"city": {"turn": 0, "accum": 0.0, "districts": {}, "characters": {}},
	}


## Builds a v2 payload from what the systems hand out today. Starts from a
## copy of previous when it is v2, so other zones, quests and keys this build
## does not know survive a save. Generation 1 (the slice street): one zone.
static func pack(seed: String, generation_version: int, mode: String, playtime_ticks: int,
		zone_id: String, combat_save: Dictionary, story_save: Dictionary,
		city_save: Dictionary, previous: Dictionary = {}) -> Dictionary:
	var out := _pack_common(seed, generation_version, mode, playtime_ticks, zone_id,
		combat_save.get("player", {}), story_save, city_save, previous)
	var zone: Dictionary = out["zones"].get(zone_id, {}).duplicate(true)
	zone["visited"] = true
	zone["defeated"] = combat_save.get("defeated", []).duplicate()
	zone["enemies"] = combat_save.get("enemies", []).duplicate(true)
	zone["pickups"] = combat_save.get("pickups", []).duplicate(true)
	out["zones"][zone_id] = zone
	return out


## Region save (M1-8): player.zone is the zone Clay stands in; every zone in
## zones_save is written (its ledger and snapshot), keeping any keys a zone
## already had. visited becomes true for player_zone and stays as it was for
## the rest. Generation 2 never writes the pre-M1-8 "downtown" key.
static func pack_region(seed: String, generation_version: int, mode: String, playtime_ticks: int,
		player_zone: String, player_save: Dictionary, zones_save: Dictionary,
		story_save: Dictionary, city_save: Dictionary, previous: Dictionary = {}) -> Dictionary:
	var out := _pack_common(seed, generation_version, mode, playtime_ticks, player_zone,
		player_save, story_save, city_save, previous)
	if generation_version >= 2:
		out["zones"].erase(DEFAULT_ZONE)
	for id in zones_save.keys():
		var zone: Dictionary = out["zones"].get(id, {}).duplicate(true)
		zone["visited"] = id == player_zone or bool(zone.get("visited", false))
		zone["defeated"] = zones_save[id].get("defeated", []).duplicate()
		zone["enemies"] = zones_save[id].get("enemies", []).duplicate(true)
		zone["pickups"] = zones_save[id].get("pickups", []).duplicate(true)
		out["zones"][id] = zone
	if not out["zones"].has(player_zone):
		out["zones"][player_zone] = {"visited": true, "defeated": [], "enemies": []}
	return out


## The zones dictionary CombatSystem.apply_zones() reads. For generation 2 the
## key "downtown" is dropped: it can only come from a development save made
## between M1-1 and M1-8, when the region was saved as one zone under the slice's
## ids. Those ids do not exist in the region's rosters. No save version bump:
## v2 was designed for per-zone ledgers.
static func region_zones(data: Dictionary) -> Dictionary:
	var zones: Dictionary = data.get("zones", {}).duplicate(true)
	if int(data.get("generation_version", 1)) >= 2:
		zones.erase(DEFAULT_ZONE)
	return zones


## Everything pack and pack_region share: the base payload (from previous when
## it is v2), header fields, player (zone set, level choices kept), story and city.
static func _pack_common(seed: String, generation_version: int, mode: String, playtime_ticks: int,
		zone_id: String, player_save: Dictionary, story_save: Dictionary,
		city_save: Dictionary, previous: Dictionary) -> Dictionary:
	var out: Dictionary
	if int(previous.get("save_version", 0)) == SAVE_VERSION:
		out = previous.duplicate(true)
		var base := empty_v2(seed, generation_version, mode)
		for k in base.keys():
			if typeof(out.get(k)) != typeof(base[k]):
				out[k] = base[k]
		for section in ["story", "city"]:
			for k in base[section].keys():
				if not out[section].has(k):
					out[section][k] = base[section][k]
	else:
		out = empty_v2(seed, generation_version, mode)
	out["save_version"] = SAVE_VERSION
	out["seed"] = seed
	out["generation_version"] = generation_version
	out["mode"] = mode
	out["playtime_ticks"] = playtime_ticks
	var player: Dictionary = player_save.duplicate(true)
	var prev_player: Dictionary = out.get("player", {})
	player["zone"] = zone_id
	# M3-8: the combat save's picks when it has them (written only once there
	# is one), else the previous payload's.
	if typeof(player_save.get("level_choices")) == TYPE_ARRAY:
		player["level_choices"] = player_save["level_choices"].duplicate(true)
	else:
		player["level_choices"] = prev_player.get("level_choices", []).duplicate(true)
	for k in prev_player.keys():
		if not player.has(k) and not PLAYER_WHEN_SET.has(k):
			player[k] = prev_player[k]
	out["player"] = player
	out["story"]["collected"] = story_save.get("collected", []).duplicate()
	# Generation 2 (M2-5): the case's progress. interviews, flags and anything
	# else already in the story section survive untouched.
	for k in ["beat", "facts", "accused", "board"]:
		if story_save.has(k):
			var v = story_save[k]
			out["story"][k] = v.duplicate(true) if typeof(v) in [TYPE_ARRAY, TYPE_DICTIONARY] else v
	# M2-4: trust per person and the quests a dialogue started. A director
	# writes them only once used; a generation 2 save always carries both.
	if story_save.has("beat"):
		out["story"]["interviews"] = story_save.get("interviews", {}).duplicate(true)
		var flags: Dictionary = out["story"].get("flags", {}) if out["story"].get("flags") is Dictionary else {}
		# M4-22: every flag the director wrote (the accusation's record, the
		# gates, marks, promises, who is gone). A flag only previous has stays.
		var live = story_save.get("flags", {})
		if live is Dictionary:
			for k in live.keys():
				var v = live[k]
				flags[k] = v.duplicate(true) if typeof(v) in [TYPE_ARRAY, TYPE_DICTIONARY] else v
		flags["quests_started"] = story_save.get("flags", {}).get("quests_started", []).duplicate()
		out["story"]["flags"] = flags
	# M4-22: every key the city writes (panic_floor, model and gates too).
	for k in city_save.keys():
		var cv = city_save[k]
		out["city"][k] = cv.duplicate(true) if typeof(cv) in [TYPE_ARRAY, TYPE_DICTIONARY] else cv
	return out


## The inverse for one zone: the dictionary CombatSystem.apply_save() reads.
## Generation 1 only; region loads use region_zones() and apply_zones().
static func combat_view(data: Dictionary, zone_id: String) -> Dictionary:
	var zone: Dictionary = data.get("zones", {}).get(zone_id, {})
	var player: Dictionary = data.get("player", {}).duplicate(true)
	if String(player.get("zone", zone_id)) != zone_id:
		player = {}  # Clay is elsewhere; keep spawn for this zone
	return {
		"player": player,
		"defeated": zone.get("defeated", []).duplicate(),
		"enemies": zone.get("enemies", []).duplicate(true),
		"pickups": zone.get("pickups", []).duplicate(true),
	}

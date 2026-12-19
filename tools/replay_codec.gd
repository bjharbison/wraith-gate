class_name ReplayCodec
extends RefCounted
## Turns per-tick input dictionaries into small ints and back, run-length
## encodes them, and reads/writes replay files. No Vector2 is serialized: a
## move is two ints in [-MOVE_STEPS, MOVE_STEPS]. The simulation is always
## stepped with quantize(input), when recording and when playing back, which
## is what makes playback exact.

## 2 (M1-9): bit 8 is interact. Version 1 files load (their bits never set 8).
## 3 (M2-5): a "story" list of [tick, command, arg] rows, the story commands
## the run applied (find; trust, quest (M2-4); present (M2-7); link
## "a|b" and theory "suspect|means|opportunity|motive" (M2-6); M2-8 accuse;
## quest_take (M3-5), mark (M3-2); buy "<vendor id>" (M4-12)).
## Replays carry story commands, never UI input. Older files load with [].
## M2-9 retired "grant" (the bot's find with no reach check): BotRunner.refusal
## refuses a file that carries one.
## 4 (M3-8): bits 16 and 32 carry the level-up pick (0 none, 1..3 a slot).
## Older files load: their bits 16 and 32 are never set.
const REPLAY_VERSION := 4
const REPLAY_VERSIONS_READ := [1, 2, 3, 4]
const MOVE_STEPS := 127  # move components are stored as ints in [-127, 127]


static func _q(v: float) -> int:
	return clampi(roundi(v * MOVE_STEPS), -MOVE_STEPS, MOVE_STEPS)


## Same shape, move snapped to the grid. A missing key counts as zero / false.
static func quantize(input: Dictionary) -> Dictionary:
	return unpack(pack(input))


## [mx, my, bits]; bits: attack 1, dash 2, swap 4, interact 8 (M1-9),
## pick << 4 (16, 32, 48: slot 1 to 3; M3-8), sprint 64, hack 128 (M3-7). An older row has bit
## 128 clear, so it plays back with no Hack pressed.
static func pack(input: Dictionary) -> Array:
	var m = input.get("move", Vector2.ZERO)
	if typeof(m) != TYPE_VECTOR2:
		m = Vector2.ZERO
	var bits := 0
	if bool(input.get("attack", false)):
		bits |= 1
	if bool(input.get("dash", false)):
		bits |= 2
	if bool(input.get("swap", false)):
		bits |= 4
	if bool(input.get("interact", false)):
		bits |= 8
	if bool(input.get("sprint", false)):
		bits |= 64
	if bool(input.get("hack", false)):
		bits |= 128
	var pick = input.get("pick", 0)
	if typeof(pick) == TYPE_INT or typeof(pick) == TYPE_FLOAT:
		bits |= (clampi(int(pick), 0, 3) << 4)
	return [_q(m.x), _q(m.y), bits]


static func unpack(row: Array) -> Dictionary:
	var mx := clampi(int(row[0]) if row.size() > 0 else 0, -MOVE_STEPS, MOVE_STEPS)
	var my := clampi(int(row[1]) if row.size() > 1 else 0, -MOVE_STEPS, MOVE_STEPS)
	var bits := int(row[2]) if row.size() > 2 else 0
	return {
		"move": Vector2(float(mx) / MOVE_STEPS, float(my) / MOVE_STEPS),
		"attack": bits & 1 != 0, "dash": bits & 2 != 0, "swap": bits & 4 != 0,
		"interact": bits & 8 != 0, "sprint": bits & 64 != 0, "hack": bits & 128 != 0,
		"pick": (bits >> 4) & 3,
	}


## Run-length: [[count, mx, my, bits], ...].
static func encode(inputs: Array) -> Array:
	var out: Array = []
	for input in inputs:
		var row := pack(input)
		if not out.is_empty():
			var last: Array = out[out.size() - 1]
			if last[1] == row[0] and last[2] == row[1] and last[3] == row[2]:
				last[0] += 1
				continue
		out.append([1, row[0], row[1], row[2]])
	return out


## Array of input dictionaries.
static func decode(rle: Array) -> Array:
	var out: Array = []
	for r in rle:
		if typeof(r) != TYPE_ARRAY or r.size() < 4:
			continue
		var input := unpack([r[1], r[2], r[3]])
		for i in maxi(0, int(r[0])):
			out.append(input.duplicate())
	return out


static func save(path: String, replay: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(replay))
	f.close()
	return true


## {} if missing or malformed. Whole-number floats from JSON come back as ints.
static func load(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	if not REPLAY_VERSIONS_READ.has(int(parsed.get("replay_version", 0))) or typeof(parsed.get("inputs")) != TYPE_ARRAY:
		return {}
	var out: Dictionary = _ints(parsed)
	out["story"] = story_rows(out.get("story", []))
	return out


## Keeps the rows that are [int, String, String], in tick order.
static func story_rows(v) -> Array:
	var out: Array = []
	if typeof(v) != TYPE_ARRAY:
		return out
	for row in v:
		if typeof(row) != TYPE_ARRAY or row.size() != 3:
			continue
		if typeof(row[0]) != TYPE_INT or typeof(row[1]) != TYPE_STRING or typeof(row[2]) != TYPE_STRING:
			continue
		out.append([row[0], row[1], row[2], out.size()])
	# Stable by tick (M2-7): rows of one tick keep the order they were recorded
	# in, since a later command can depend on an earlier one (sort_custom is
	# not stable).
	out.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[3] < b[3])
	for row in out:
		row.resize(3)
	return out


static func _ints(v):
	match typeof(v):
		TYPE_FLOAT:
			return int(v) if v == floorf(v) and absf(v) < 9.0e15 else v
		TYPE_ARRAY:
			var a: Array = []
			for x in v:
				a.append(_ints(x))
			return a
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				d[k] = _ints(v[k])
			return d
	return v

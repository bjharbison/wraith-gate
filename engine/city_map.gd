class_name CityMap
extends RefCounted
## The city map (M4-10; docs/specs/M4-10.md, docs/REGION.md "The map"): every
## decision about what the map shows, worked out from what it is handed. Pure:
## no autoload, no node, no RNG, nothing written. MapScreen only draws the
## dictionary view() returns. Cells are Vector2i; nothing here is saved.
## Leads come only from the points the case world says can be found now, and
## never from the case's answer.

const NONE := Vector2i(-1, -1)
const WORD_KEYS := ["closed", "afraid", "hopeful", "fallen", "clay", "door", "lead"]
const GROUND_LIGHTEN := 0.12    # a zone's ambient colour, lightened: walkable ground
const BLOCK_DARKEN := 0.45      # the same colour, darkened: buildings, borders, walls
const WATER_LIGHTEN := 0.25     # Palette.WATER, lightened
const LOOK_WORDS := ["afraid", "hopeful", "fallen"]


static func _beat(beat: int) -> int:
	return clampi(beat, 1, BeatSheet.COUNT)


## "ground" | "blocked" | "water" -> the colour of one cell of that zone.
static func cell_color(region: Region, zone_id: String, kind: String) -> Color:
	if kind == "water":
		return Palette.WATER.lightened(WATER_LIGHTEN)
	var mood: Dictionary = region.zone(zone_id).get("mood", {})
	var tint := Palette.get_color(String(mood.get("ambient", ""))) if mood.has("ambient") else Palette.BG
	if kind == "blocked":
		return tint.darkened(BLOCK_DARKEN)
	return tint.lightened(GROUND_LIGHTEN)


## The base picture: one pixel per tile, from the layout rows (never the live
## grid), so the beat does not change it: a gate is always a gap here.
static func base_image(region: Region) -> Image:
	var size := region.size()
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	var kinds := PackedByteArray()
	kinds.resize(size.x * size.y)  # 0 ground, 1 blocked, 2 water
	var d := region.as_district()
	for row in d.get("water", []):
		_mark(kinds, size, row, 2)
	for row in d.get("buildings", []):
		_mark(kinds, size, row, 1)
	var colors := {}
	for id in region.zone_ids():
		colors[id] = [cell_color(region, id, "ground"), cell_color(region, id, "blocked")]
	var water := cell_color(region, "", "water")
	for y in size.y:
		for x in size.x:
			var k := kinds[y * size.x + x]
			if k == 2:
				img.set_pixel(x, y, water)
				continue
			var z := region.zone_at(Vector2i(x, y))
			var pair: Array = colors.get(z, [Palette.BG, Palette.BG])
			img.set_pixel(x, y, pair[1] if k == 1 else pair[0])
	return img


static func _mark(kinds: PackedByteArray, size: Vector2i, row: Array, k: int) -> void:
	var x0 := maxi(int(row[0]), 0)
	var y0 := maxi(int(row[1]), 0)
	var x1 := mini(int(row[0]) + int(row[2]), size.x)
	var y1 := mini(int(row[1]) + int(row[3]), size.y)
	for y in range(y0, y1):
		for x in range(x0, x1):
			kinds[y * size.x + x] = k


## One entry per zone, data order: {"id", "name", "rect", "open", "word"}.
## Closed wins over a mood word.
static func zones(region: Region, beat: int, looks: Dictionary) -> Array:
	var b := _beat(beat)
	var out: Array = []
	for id in region.zone_ids():
		var open := BeatSheet.is_open(id, b)
		var word := ""
		if not open:
			word = CaseText.map_word("closed")
		else:
			var look := String(looks.get(id, ""))
			if LOOK_WORDS.has(look):
				word = CaseText.map_word(look)
		out.append({"id": id, "name": region.zone_name(id), "rect": region.zone_rect(id), "open": open, "word": word})
	return out


## [{"id", "rect", "open"}], data order.
static func gates(region: Region, beat: int) -> Array:
	var b := _beat(beat)
	var out: Array = []
	for id in region.gate_ids():
		var g := region.gate(id)
		out.append({"id": id, "rect": g["cells"], "open": Region.gate_open_at(g, b)})
	return out


## Landmarks of open zones only, zone order then layout order.
static func landmarks(region: Region, beat: int) -> Array:
	var b := _beat(beat)
	var out: Array = []
	for zid in region.zone_ids():
		if not BeatSheet.is_open(zid, b):
			continue
		var marks: Dictionary = region.layout(zid).get("landmarks", {})
		for id in marks:
			out.append({"id": String(id), "name": CaseText.place_name(String(id), zid), "cell": marks[id]["cell"], "zone": zid})
	return out


## Doors that can be used now: a room with a layout, open at the beat, in an open zone.
static func doors(region: Region, beat: int, rooms: Array) -> Array:
	var b := _beat(beat)
	var out: Array = []
	for d in region.data.get("doors", []):
		var id := String(d["id"])
		var zid := String(d["zone"])
		if not rooms.has(id) or not BeatSheet.is_open(id, b) or not BeatSheet.is_open(zid, b):
			continue
		var name := CaseText.place_name("", id)
		var mark_name := CaseText.place_name(String(d.get("landmark", "")), zid) if String(d.get("landmark", "")) != "" else ""
		out.append({"id": id, "name": name, "cell": d["cell"], "zone": zid,
			"label": name.to_lower() != mark_name.to_lower()})
	return out


## Where something in `space` is on the street map.
static func street_cell(region: Region, space: String, cell: Vector2i) -> Vector2i:
	if space == "":
		return cell
	var d := region.door(space)
	if d.is_empty():
		return NONE
	return d["cell"]


## Clay on the street map: {"cell", "zone"}; {} when nowhere.
static func clay(region: Region, space: String, pos: Vector2) -> Dictionary:
	var cell := street_cell(region, space, Iso.cell_of(pos))
	if cell == NONE:
		return {}
	return {"cell": cell, "zone": region.zone_at(cell)}


## A gold mark for each placed person who has something to ask, row order.
static func people(region: Region, rows: Array, wanted: Dictionary) -> Array:
	var out: Array = []
	for r in rows:
		var who := String(r.get("person", ""))
		if not wanted.has(who):
			continue
		var cell := street_cell(region, String(r.get("space", "")), r.get("cell", NONE))
		if cell == NONE:
			continue
		out.append({"person": who, "kind": String(wanted[who]), "cell": cell})
	return out


## Story-mode rings: a street cell and a count for the required clues among
## `points` (the clues that can be found now). No id, title or person.
static func leads(region: Region, points: Array, clues: Array, hints_on: bool) -> Array:
	if not hints_on:
		return []
	var required := {}
	for c in clues:
		if c is Dictionary and bool(c.get("required", false)):
			required[String(c.get("id", ""))] = true
	var out: Array = []
	var at := {}  # cell -> index in out
	for pt in points:
		if not required.has(String(pt.get("clue", ""))):
			continue
		var cell := street_cell(region, String(pt.get("space", "")), pt.get("cell", NONE))
		if cell == NONE:
			continue
		if at.has(cell):
			out[at[cell]]["count"] += 1
		else:
			at[cell] = out.size()
			out.append({"cell": cell, "count": 1})
	return out


## Everything the screen draws (keys in docs/specs/M4-10.md section 3.1).
static func view(region: Region, info: Dictionary) -> Dictionary:
	var beat := int(info.get("beat", 1))
	var z := zones(region, beat, info.get("looks", {}))
	var dr := doors(region, beat, info.get("rooms", []))
	var cl := clay(region, String(info.get("space", "")), info.get("pos", Vector2(-1000, -1000)))
	if not info.has("pos"):
		cl = {}
	var ppl := people(region, info.get("rows", []), info.get("wanted", {}))
	var ld := leads(region, info.get("points", []), info.get("clues", []), bool(info.get("hints", false)))
	var legend: Array = []
	if not cl.is_empty():
		legend.append(["clay", CaseText.map_word("clay")])
	if not dr.is_empty():
		legend.append(["door", CaseText.map_word("door")])
	for kind in ["offer", "step"]:
		for p in ppl:
			if p["kind"] == kind:
				legend.append([kind, CaseText.promise_word(kind + "_tag")])
				break
	if not ld.is_empty():
		legend.append(["lead", CaseText.map_word("lead")])
	return {"title": String(region.data.get("name", "")), "size": region.size(), "zones": z,
		"gates": gates(region, beat), "landmarks": landmarks(region, beat), "doors": dr, "clay": cl,
		"people": ppl, "leads": ld, "legend": legend}

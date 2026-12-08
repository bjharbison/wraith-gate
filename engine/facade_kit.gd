class_name FacadeKit
extends RefCounted
## Facade and roof clutter for a building (M1-16): ledges, drain pipes, AC
## units, awnings, balconies, blade signs and door lamps on the walls the camera
## sees; parapets, HVAC units, vents, skylights, solar panels, stair heads,
## masts, pipe runs and billboards on the roof. Design: docs/FACADES.md.
##
## Presentation only. Everything is a box in one of two multimeshes per
## building ("FacadeDetail" shaded, "FacadeLit" unshaded), so a building costs
## two draw calls however busy it is. Choices come from hash() of the building
## key, never an RNG, so the same map always looks the same and no simulation
## stream is touched. Nothing here blocks: a prop that blocks is a layout row.
##
## A "mass" is one solid piece of the building, in lot space (origin at the
## lot's centre on the street, +Z south, +X east):
##   {"rect": Rect2 (x, z), "top": roof height, "south": bool, "east": bool, "roof_only": bool}
## south / east say whether that wall faces a street (clutter goes only there);
## roof_only (optional) leaves out the parapet too, for pieces that are not square.

const MAX_DETAIL := 120  # boxes per building, shaded
const MAX_LIT := 32  # boxes per building, lit
## Clutter below HEAD_CLEAR sticks out at most LOW_REACH from the wall, so Clay
## never walks through an awning or an AC unit; above it, at most HIGH_REACH.
const HEAD_CLEAR := 2.2
const LOW_REACH := 0.15
const HIGH_REACH := 0.6
const ROOF_MAX := 3.2  # tallest roof piece (a mast) above the roof
const SLOT := 1.3  # wall slot width for upper-wall clutter
const BAY := 2.6  # ground-floor bay width (awnings, doors)
const ROOF_CELL := 1.5
## The shaded multimesh ("FacadeDetail") casts by default; the quality preset's
## "clutter_shadows" switches it per zone (ZoneView.apply_quality, M1-10).
## The lit one ("FacadeLit") never casts.
const DETAIL_NAME := "FacadeDetail"

## Per zone: how often each piece appears (0..1 per slot, bay, roof cell or
## roof), and the colours it draws from (Palette names; "neon" are Palette.SIGNS keys).
const RECIPES := {
	"precinct_row": {
		"ledge": 1.0, "pipe": 0.45, "ac": 0.22, "balcony": 0.12, "blade": 0.06, "awning": 0.3, "door_lamp": 0.7, "conduit": 0.3,
		"parapet": 1.0, "unit": 0.16, "vent": 0.12, "skylight": 0.1, "solar": 0.0, "bulkhead": 0.6, "mast": 0.35, "roof_pipe": 0.5, "billboard": 0.08,
		"awnings": ["AWNING_RED", "AWNING_CANVAS", "AWNING_MUSTARD"], "metal": ["METAL_DARK", "METAL_PALE", "POLE"], "neon": ["cyan", "yellow"],
	},
	"neon_arcade": {
		"ledge": 0.8, "pipe": 0.6, "ac": 0.4, "balcony": 0.2, "blade": 0.38, "awning": 0.55, "door_lamp": 0.9, "conduit": 0.6,
		"parapet": 0.9, "unit": 0.22, "vent": 0.16, "skylight": 0.08, "solar": 0.0, "bulkhead": 0.5, "mast": 0.45, "roof_pipe": 0.7, "billboard": 0.3,
		"awnings": ["AWNING_RED", "AWNING_TEAL", "AWNING_MUSTARD", "AWNING_CANVAS"], "metal": ["METAL_DARK", "METAL_RUST", "POLE"], "neon": ["magenta", "cyan", "green", "yellow"],
	},
	"helix_plaza": {
		"ledge": 1.0, "pipe": 0.0, "ac": 0.0, "balcony": 0.0, "blade": 0.0, "awning": 0.0, "door_lamp": 0.6, "conduit": 0.0,
		"parapet": 1.0, "unit": 0.1, "vent": 0.06, "skylight": 0.16, "solar": 0.3, "bulkhead": 0.3, "mast": 0.5, "roof_pipe": 0.1, "billboard": 0.0,
		"awnings": ["AWNING_CANVAS"], "metal": ["METAL_PALE"], "neon": ["cyan"],
	},
	"the_stacks": {
		"ledge": 0.5, "pipe": 0.8, "ac": 0.12, "balcony": 0.0, "blade": 0.04, "awning": 0.1, "door_lamp": 0.8, "conduit": 0.8,
		"parapet": 0.5, "unit": 0.14, "vent": 0.22, "skylight": 0.14, "solar": 0.0, "bulkhead": 0.3, "mast": 0.3, "roof_pipe": 0.9, "billboard": 0.05,
		"awnings": ["AWNING_MUSTARD", "AWNING_CANVAS"], "metal": ["METAL_RUST", "METAL_DARK"], "neon": ["yellow"],
	},
	"canal_edge": {
		"ledge": 0.7, "pipe": 0.7, "ac": 0.18, "balcony": 0.3, "blade": 0.1, "awning": 0.3, "door_lamp": 0.8, "conduit": 0.4,
		"parapet": 0.7, "unit": 0.1, "vent": 0.14, "skylight": 0.1, "solar": 0.0, "bulkhead": 0.4, "mast": 0.4, "roof_pipe": 0.6, "billboard": 0.06,
		"awnings": ["AWNING_TEAL", "AWNING_CANVAS"], "metal": ["METAL_RUST", "METAL_DARK", "POLE"], "neon": ["cyan", "green"],
	},
}


## 0..1 from the building key and a salt. hash(), never an RNG.
static func roll(key: int, salt: String) -> float:
	return float(absi(hash("f:%d:%s" % [key, salt])) % 10007) / 10007.0


static func _pick(names: Array, key: int, salt: String) -> Color:
	return Palette.get_color(String(names[absi(hash("p:%d:%s" % [key, salt])) % names.size()]))


static func _neon(names: Array, key: int, salt: String) -> Color:
	return Palette.SIGNS[String(names[absi(hash("n:%d:%s" % [key, salt])) % names.size()])]


## Every box of a building's clutter, in lot space:
## {"detail": [[Transform3D, Color], ...], "lit": [[Transform3D, Color], ...]}.
## Pure: the same masses, key and recipe always give the same lists.
static func plan(masses: Array, key: int, recipe_id: String) -> Dictionary:
	var out := {"detail": [], "lit": []}
	if not RECIPES.has(recipe_id):
		return out
	var rec: Dictionary = RECIPES[recipe_id]
	for i in masses.size():
		var m: Dictionary = masses[i]
		var rect: Rect2 = m["rect"]
		var top := float(m["top"])
		if rect.size.x < 1.2 or rect.size.y < 1.2 or top < 1.6:
			continue
		var k := key * 31 + i
		_roof(out, rec, rect, top, k, not bool(m.get("roof_only", false)))
		if bool(m.get("south", false)):
			_wall(out, rec, rect, top, k, true)
		if bool(m.get("east", false)):
			_wall(out, rec, rect, top, k, false)
	if out["detail"].size() > MAX_DETAIL:
		out["detail"].resize(MAX_DETAIL)
	if out["lit"].size() > MAX_LIT:
		out["lit"].resize(MAX_LIT)
	return out


static func _box(list: Array, pos: Vector3, size: Vector3, col: Color, basis := Basis.IDENTITY) -> void:
	list.append([Transform3D(basis * Basis.from_scale(size), pos), col])


## A box on a wall. u runs along the wall from its middle, v is height above the
## street, size is (along, up, out); the box's back sits `off` out from the wall.
static func _on_wall(list: Array, rect: Rect2, south: bool, u: float, v: float, size: Vector3, col: Color, off := 0.0, tilt := 0.0) -> void:
	var c := rect.get_center()
	var o := off + size.z * 0.5
	if south:
		var basis := Basis(Vector3.RIGHT, tilt) if tilt != 0.0 else Basis.IDENTITY
		_box(list, Vector3(c.x + u, v, rect.end.y + o), Vector3(size.x, size.y, size.z), col, basis)
	else:
		var basis2 := Basis(Vector3.BACK, -tilt) if tilt != 0.0 else Basis.IDENTITY
		_box(list, Vector3(rect.end.x + o, v, c.y + u), Vector3(size.z, size.y, size.x), col, basis2)


static func _wall(out: Dictionary, rec: Dictionary, rect: Rect2, top: float, key: int, south: bool) -> void:
	var d: Array = out["detail"]
	var lit: Array = out["lit"]
	var side := "s" if south else "e"
	var length := rect.size.x if south else rect.size.y
	var metal := _pick(rec["metal"], key, side + "metal")
	# A ledge under the roof line, and one over the ground floor on tall walls.
	if roll(key, side + "ledge") < float(rec["ledge"]):
		_on_wall(d, rect, south, 0.0, top - 0.07, Vector3(length + 0.1, 0.14, 0.12), metal.lightened(0.12))
		if top > 4.4:
			_on_wall(d, rect, south, 0.0, 2.75, Vector3(length + 0.06, 0.08, 0.08), metal.lightened(0.06))
	# Ground floor, in bays: an awning (or a door lamp) per bay.
	var bays := maxi(1, int(length / BAY))
	var bay_w := length / bays
	for b in bays:
		var u := -length * 0.5 + (b + 0.5) * bay_w
		var s := "%s:bay%d" % [side, b]
		if top >= 3.0 and roll(key, s + "aw") < float(rec["awning"]):
			var col := _pick(rec["awnings"], key, s + "awc")
			var aw_w := bay_w * (0.55 + 0.3 * roll(key, s + "aww"))
			var stripes := 4
			for i in stripes:
				var su := u - aw_w * 0.5 + (i + 0.5) * aw_w / stripes
				_on_wall(d, rect, south, su, 2.42, Vector3(aw_w / stripes, 0.05, 0.52), col if i % 2 == 0 else col.darkened(0.45), 0.02, 0.32)
		elif roll(key, s + "lamp") < float(rec["door_lamp"]) * 0.5:
			var warm := roll(key, s + "lampc") < 0.7
			_on_wall(lit, rect, south, u, minf(2.3, top - 0.3), Vector3(0.22, 0.07, 0.1), Palette.WINDOW_WARM if warm else Palette.WINDOW_COOL, 0.02)
			_on_wall(d, rect, south, u, minf(2.3, top - 0.3) + 0.06, Vector3(0.3, 0.05, 0.14), metal)
	# Drain pipes: full height, close to the wall.
	for p in 2:
		if roll(key, "%s:pipe%d" % [side, p]) < float(rec["pipe"]):
			var pu := (roll(key, "%s:pipeu%d" % [side, p]) - 0.5) * (length - 0.5)
			_on_wall(d, rect, south, pu, top * 0.5, Vector3(0.08, top - 0.1, 0.08), metal.darkened(0.15), 0.01)
			_on_wall(d, rect, south, pu, top - 0.35, Vector3(0.16, 0.1, 0.12), metal, 0.0)
	if top < 3.2:
		return
	# A conduit run with a junction box, above head height.
	if roll(key, side + "conduit") < float(rec["conduit"]):
		var cv := minf(top - 0.5, 3.0 + 0.9 * roll(key, side + "conduitv"))
		var cl := length * (0.4 + 0.5 * roll(key, side + "conduitl"))
		var cu := (roll(key, side + "conduitu") - 0.5) * (length - cl)
		_on_wall(d, rect, south, cu, cv, Vector3(cl, 0.05, 0.05), metal.darkened(0.2), 0.01)
		_on_wall(d, rect, south, cu + cl * 0.5, cv, Vector3(0.2, 0.26, 0.1), metal, 0.0)
	# Upper wall, in slots: an AC unit, a balcony or a blade sign per slot.
	var slots := maxi(1, int(length / SLOT))
	var slot_w := length / slots
	var floors := maxi(1, int((top - 2.4) / 1.25))
	for sidx in slots:
		for f in floors:
			var u2 := -length * 0.5 + (sidx + 0.5) * slot_w
			var v := 2.55 + f * 1.25
			if v > top - 0.45:
				continue
			var s2 := "%s:%d:%d" % [side, sidx, f]
			var r := roll(key, s2)
			var ac := float(rec["ac"])
			var bal := float(rec["balcony"])
			var blade := float(rec["blade"])
			if r < ac:
				_on_wall(d, rect, south, u2, v, Vector3(0.46, 0.3, 0.3), Palette.METAL_PALE.darkened(0.25 * roll(key, s2 + "t")), 0.0)
				_on_wall(d, rect, south, u2, v - 0.19, Vector3(0.4, 0.04, 0.26), metal.darkened(0.3), 0.0)
				_on_wall(lit, rect, south, u2 + 0.15, v + 0.08, Vector3(0.04, 0.04, 0.02), Palette.GREEN if roll(key, s2 + "led") < 0.7 else Palette.RED, 0.3)
			elif r < ac + bal and slot_w >= 1.0:
				_on_wall(d, rect, south, u2, v - 0.3, Vector3(slot_w * 0.82, 0.06, 0.4), metal.darkened(0.1), 0.0)
				_on_wall(d, rect, south, u2, v - 0.02, Vector3(slot_w * 0.82, 0.05, 0.04), metal.lightened(0.1), 0.38)
				_on_wall(d, rect, south, u2 - slot_w * 0.4, v - 0.15, Vector3(0.04, 0.3, 0.04), metal, 0.38)
				_on_wall(d, rect, south, u2 + slot_w * 0.4, v - 0.15, Vector3(0.04, 0.3, 0.04), metal, 0.38)
			elif r < ac + bal + blade and f == 0:
				var ncol := _neon(rec["neon"], key, s2 + "neon")
				var bh := minf(1.1, top - v - 0.3) * (0.6 + 0.4 * roll(key, s2 + "bh"))
				if bh > 0.4:
					_on_wall(lit, rect, south, u2, v + bh * 0.5 - 0.1, Vector3(0.07, bh, 0.34), ncol.darkened(0.25), 0.1)
					_on_wall(d, rect, south, u2, v + bh - 0.08, Vector3(0.05, 0.05, 0.46), metal, 0.0)


static func _roof(out: Dictionary, rec: Dictionary, rect: Rect2, top: float, key: int, rim := true) -> void:
	var d: Array = out["detail"]
	var lit: Array = out["lit"]
	var c := rect.get_center()
	var metal := _pick(rec["metal"], key, "roofmetal")
	if rim and roll(key, "parapet") < float(rec["parapet"]):
		var ph := 0.14 + 0.12 * roll(key, "parapeth")
		var col := metal.lightened(0.05)
		_box(d, Vector3(c.x, top + ph * 0.5, rect.end.y - 0.05), Vector3(rect.size.x, ph, 0.1), col)
		_box(d, Vector3(c.x, top + ph * 0.5, rect.position.y + 0.05), Vector3(rect.size.x, ph, 0.1), col)
		_box(d, Vector3(rect.end.x - 0.05, top + ph * 0.5, c.y), Vector3(0.1, ph, rect.size.y), col)
		_box(d, Vector3(rect.position.x + 0.05, top + ph * 0.5, c.y), Vector3(0.1, ph, rect.size.y), col)
	var inner := rect.grow(-0.45) if rim else rect
	if inner.size.x < 0.9 or inner.size.y < 0.9:
		return
	var nx := maxi(1, int(inner.size.x / ROOF_CELL))
	var nz := maxi(1, int(inner.size.y / ROOF_CELL))
	var cw := inner.size.x / nx
	var cd := inner.size.y / nz
	# One stair head and one mast per roof, each in its own cell.
	var head := -1
	if nx * nz >= 4 and roll(key, "bulkhead") < float(rec["bulkhead"]):
		head = absi(hash("bh:%d" % key)) % (nx * nz)
	var mast := -1
	if roll(key, "mast") < float(rec["mast"]):
		mast = absi(hash("ma:%d" % key)) % (nx * nz)
		if mast == head:
			mast = (mast + 1) % (nx * nz)
	for iz in nz:
		for ix in nx:
			var idx := iz * nx + ix
			var p := Vector3(inner.position.x + (ix + 0.5) * cw, top, inner.position.y + (iz + 0.5) * cd)
			var s := "r%d" % idx
			var fit := minf(cw, cd)
			if idx == head:
				var bw := minf(1.2, fit - 0.15)
				_box(d, p + Vector3(0, 0.55, 0), Vector3(bw, 1.1, bw), metal.lightened(0.08))
				_box(d, p + Vector3(0, 1.13, 0), Vector3(bw + 0.14, 0.06, bw + 0.14), metal.darkened(0.2))
				_box(lit, p + Vector3(0, 0.82, bw * 0.5 + 0.03), Vector3(0.18, 0.08, 0.05), Palette.WINDOW_WARM)
				continue
			if idx == mast:
				var mh := 1.6 + 1.4 * roll(key, s + "mh")
				_box(d, p + Vector3(0, mh * 0.5, 0), Vector3(0.05, mh, 0.05), metal)
				_box(d, p + Vector3(0, mh * 0.62, 0), Vector3(0.5, 0.03, 0.03), metal)
				_box(lit, p + Vector3(0, mh + 0.05, 0), Vector3(0.09, 0.09, 0.09), Palette.RED)
				continue
			var r := roll(key, s)
			var unit := float(rec["unit"])
			var vent := float(rec["vent"])
			var sky := float(rec["skylight"])
			var solar := float(rec["solar"])
			if r < unit:
				# HVAC: a casing with a dark fan top, turned by the hash.
				var uw := minf(0.95, fit - 0.2)
				var long_x := roll(key, s + "o") < 0.5
				var size := Vector3(uw, 0.5, uw * 0.65) if long_x else Vector3(uw * 0.65, 0.5, uw)
				_box(d, p + Vector3(0, 0.25, 0), size, Palette.METAL_PALE.darkened(0.3 * roll(key, s + "t")))
				_box(d, p + Vector3(0, 0.52, 0), Vector3(size.x * 0.7, 0.04, size.z * 0.7), Palette.METAL_DARK)
			elif r < unit + vent:
				var vh := 0.4 + 0.5 * roll(key, s + "vh")
				_box(d, p + Vector3(0, vh * 0.5, 0), Vector3(0.2, vh, 0.2), metal)
				_box(d, p + Vector3(0, vh + 0.03, 0), Vector3(0.32, 0.06, 0.32), metal.darkened(0.25))
			elif r < unit + vent + sky:
				var warm := roll(key, s + "skc") < 0.6
				var sw := minf(1.0, fit - 0.25)
				_box(d, p + Vector3(0, 0.06, 0), Vector3(sw + 0.1, 0.12, sw * 0.6 + 0.1), metal.darkened(0.1))
				_box(lit, p + Vector3(0, 0.13, 0), Vector3(sw, 0.03, sw * 0.6), (Palette.WINDOW_WARM if warm else Palette.WINDOW_COOL).darkened(0.45))
			elif r < unit + vent + sky + solar:
				var pw := minf(1.15, fit - 0.15)
				_box(d, p + Vector3(0, 0.22, 0), Vector3(pw, 0.04, pw * 0.7), Palette.SOLAR, Basis(Vector3.RIGHT, 0.35))
				_box(d, p + Vector3(0, 0.1, -pw * 0.2), Vector3(pw * 0.8, 0.2, 0.05), metal)
	# Pipe runs along the roof, off the rim.
	if roll(key, "roofpipe") < float(rec["roof_pipe"]) and inner.size.x > 2.0:
		var pz := inner.position.y + 0.12 + (inner.size.y - 0.24) * roll(key, "roofpipez")
		var pl := inner.size.x * (0.5 + 0.45 * roll(key, "roofpipel"))
		_box(d, Vector3(inner.position.x + pl * 0.5, top + 0.09, pz), Vector3(pl, 0.08, 0.08), metal.darkened(0.15))
		_box(d, Vector3(inner.position.x + pl, top + 0.12, pz), Vector3(0.14, 0.24, 0.14), metal)
	# A billboard on the street-side rim: a lit panel on two legs, facing south.
	if rim and top >= 3.6 and rect.size.x >= 3.4 and roll(key, "billboard") < float(rec["billboard"]):
		var ncol := _neon(rec["neon"], key, "billneon")
		var bw2 := minf(rect.size.x - 0.8, 2.2 + 1.6 * roll(key, "billw"))
		var bz := rect.end.y - 0.35
		var bx := c.x + (roll(key, "billx") - 0.5) * (rect.size.x - bw2 - 0.4)
		_box(d, Vector3(bx - bw2 * 0.35, top + 0.45, bz - 0.06), Vector3(0.07, 0.9, 0.07), metal)
		_box(d, Vector3(bx + bw2 * 0.35, top + 0.45, bz - 0.06), Vector3(0.07, 0.9, 0.07), metal)
		_box(d, Vector3(bx, top + 1.45, bz - 0.04), Vector3(bw2 + 0.1, 1.2, 0.06), Palette.METAL_DARK)
		_box(lit, Vector3(bx, top + 1.45, bz), Vector3(bw2, 1.08, 0.03), ncol.darkened(0.55))
		_box(lit, Vector3(bx, top + 1.45 + 0.3 * (roll(key, "bills") - 0.5), bz + 0.02), Vector3(bw2 * 0.7, 0.16, 0.02), ncol)


## Builds the clutter under a building body whose origin is the lot centre at
## half its height. Returns the two materials for the body's "fade_materials"
## (empty if the recipe is unknown or nothing was planned).
static func build(body: Node3D, height: float, masses: Array, key: int, recipe_id: String) -> Array:
	var planned := plan(masses, key, recipe_id)
	var fade: Array = []
	for part in [["detail", DETAIL_NAME], ["lit", "FacadeLit"]]:
		var boxes: Array = planned[part[0]]
		if boxes.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var unit := BoxMesh.new()
		unit.size = Vector3.ONE
		mm.mesh = unit
		mm.instance_count = boxes.size()
		for i in boxes.size():
			mm.set_instance_transform(i, boxes[i][0])
			mm.set_instance_color(i, boxes[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = String(part[1])
		mmi.multimesh = mm
		var mat := MaterialLibrary.detail() if part[0] == "detail" else MaterialLibrary.detail_lit()
		mmi.material_override = mat
		if part[0] == "lit":
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.position = Vector3(0.0, -height * 0.5, 0.0)
		body.add_child(mmi)
		fade.append(mat)
	return fade

class_name ZoneView
extends Node3D
## Draws one zone of a region: ground, water, the walls on its side of a
## border, buildings and street lights. Built a few items per frame
## (build_step) so walking into a new zone never stalls a frame. Read-only:
## nothing here feeds back into the simulation.
##
## Build order: ground, water, lane paint, buildings (kit pieces with signs
## where AssetTable.BUILDING_KINDS knows the kind), kerbs, street lights, seeded
## clutter (ZoneDressing) and one small flavour step per zone. The seed only
## changes presentation (shop names, clutter); walls never move.

const GROUND_CHUNK := 4  # tiles; small because lights are assigned per mesh
const FERRY_AT := Vector2(118.5, 26.5)  # the moored boat, over water beside the pier
## Ground by zone (MaterialLibrary.SURFACES); the others are "street".
const ZONE_SURFACE := {"helix_plaza": "plaza", "the_stacks": "yard"}
## Mist (M1-5): a sheet under every second lamp, and sheets along the canal.
const MIST_LAMP_SIZE := 9.0
const MIST_LAMP_Y := 0.45
const MIST_LAMP_DENSITY := 0.2
const MIST_WATER_STEP := 12
const MIST_WATER_Y := 0.2
const MIST_WATER_DENSITY := 0.3
const SHAFT_TOP_RADIUS := 0.12
const SHAFT_BOTTOM_RADIUS := 1.5
## Helix Plaza: every building is white glass (MaterialLibrary.STYLES).
const ZONE_STYLE := {"helix_plaza": "helix_white"}
## M1-16: the wall looks a zone's kit buildings draw from (indices into the
## style's "variants", repeated to weight them); a building picks one by a hash
## of where it stands. Landmark kinds keep a fixed look so they stay landmarks.
const ZONE_VARIANTS := {
	"precinct_row": [0, 1, 1, 3, 3, 2],
	"neon_arcade": [0, 4, 4, 1, 5, 2, 3],
	"helix_plaza": [0, 0, 1],
	"the_stacks": [0, 1, 1, 2, 3],
	"canal_edge": [5, 5, 0, 3, 2],
}
const KIND_VARIANT := {"precinct": 3, "morgue": 0, "paper_lantern": 4, "feed_booth": 5, "mission": 2}
## The tower forecourt inside the Helix fence: from this column east, down to the fence row.
const HELIX_FORECOURT_X0 := 20
## Steam columns a zone may have (M1-17): 6 x 14 particles on PC, half on the
## Deck, the slice street's budget. A test holds every layout to it.
const MAX_VENTS := 6
const HELIX_FENCE_Y := 30

var zone_id := ""
var region: Region
## Sign and street lights in build order: this zone's part of the light budget.
var budget_lights: Array[OmniLight3D] = []
var building_count := 0
var prop_count := 0
## Mist sheets in build order (canal first): hidden past the preset's "fog_cards".
var fog_cards: Array[MeshInstance3D] = []
## Lit-air cones under lamps; each has "shaft_color" and "shaft_height" metas.
var shafts: Array[MeshInstance3D] = []
var steam: Array[CPUParticles3D] = []  # one per layout steam vent (M1-17)
var seed := ""
var _clutter: Array[MultiMeshInstance3D] = []  # facade clutter that may cast (M1-10)
var _steps: Array = []  # pending build items: [kind, payload]
var _built := false
# City looks (M3-15; docs/specs/M3-15.md): the zone's signs, windows, mist and lamps
# follow the city's mood for it. The view is handed a look id; it never reads City.
const LOOK_EASE := 2.0          # seconds from one look to the next
const LOOK_LAMP_TINT := 0.35    # how far a lamp's colour goes toward the tint
const SIGN_TEXT_FLOOR := 0.15   # a dead sign's letters keep this much of their colour
var sign_lights: Array[OmniLight3D] = []   # what BuildingKit.build appended during "building" steps
var lamp_lights: Array[OmniLight3D] = []   # street lamps and the yard's work lights
var sign_texts: Array[Label3D] = []        # every Label3D named "Text" (sign boards), found once when built
var look_id := ""                          # the look this zone is going to
var _look_applied := false
var _look_now := {}
var _look_from := {}
var _look_to := {}
var _look_t := 0.0
var _look_easing := false


func setup(p_region: Region, p_zone_id: String, p_seed := "") -> void:
	region = p_region
	zone_id = p_zone_id
	seed = p_seed
	name = "Zone_" + zone_id
	var rect := region.zone_rect(zone_id)
	var lay := region.layout(zone_id)
	_steps = [["ground", rect]]
	if not lay.get("water", []).is_empty():
		_steps.append(["water", lay["water"]])
	_steps.append(["paint", rect])
	var rows: Array = []
	for b in region.data.get("borders", []):
		if rect.has_point(Vector2i(int(b[0]), int(b[1]))):
			rows.append(b)
	rows.append_array(lay.get("buildings", []))
	for b in rows:
		_steps.append(["building", b])
	for b in rows:
		if _wants_kerb(b):
			_steps.append(["kerb", b])
	for cell in lay.get("street_lights", []):
		_steps.append(["light", cell])
	for cell in lay.get("steam_vents", []).slice(0, MAX_VENTS):
		_steps.append(["steam", cell])
	_steps.append(["mist", zone_id])
	for p in ZoneDressing.plan(region, zone_id, seed):
		_steps.append(["prop", p])
	_steps.append(["flavour", zone_id])
	_built = _steps.is_empty()


func is_built() -> bool:
	return _built


## Builds up to max_items pending items, and with max_ms > 0 stops early once
## that much time has gone (always at least one item; M1-10: a streamed zone
## should not stall a frame). True once the zone is complete.
func build_step(max_items: int, max_ms := 0.0) -> bool:
	var n := 0
	var t0 := Time.get_ticks_usec()
	MaterialLibrary.open_look_group(zone_id)
	while n < max_items and not _steps.is_empty():
		if n > 0 and max_ms > 0.0 and (Time.get_ticks_usec() - t0) >= max_ms * 1000.0:
			break
		var step: Array = _steps.pop_front()
		match String(step[0]):
			"ground":
				_build_ground(step[1])
			"water":
				_build_water(step[1])
			"paint":
				_build_paint(step[1])
			"building":
				var b: Array = step[1]
				var before := budget_lights.size()
				BuildingKit.build(self, b, int(b[0]) * 1000 + int(b[1]), budget_lights, _sign_opts(b))
				for i in range(before, budget_lights.size()):
					sign_lights.append(budget_lights[i])
				building_count += 1
			"kerb":
				_build_kerb(step[1])
			"light":
				_build_street_light(step[1])
			"steam":
				_build_steam(step[1])
			"mist":
				_build_mist()
			"prop":
				_build_prop(step[1])
			"flavour":
				_build_flavour()
		n += 1
	MaterialLibrary.close_look_group()
	_built = _steps.is_empty()
	return _built


## Call every rendered frame once the zone exists (M3-15). Not built: remembers id.
## First call after the build completes, or snap: applies id at once. Later, when
## id differs from look_id: eases from the values shown now to the new row over
## LOOK_EASE (smoothstep on elapsed / LOOK_EASE). Does nothing in a frame where
## nothing is changing.
func sync_look(id: String, delta: float, snap := false) -> void:
	if not _built:
		look_id = id
		return
	if not _look_applied:
		_snap_look(id)
		return
	if id != look_id:
		_look_from = _look_now.duplicate()
		_look_to = _look_values(id, _look_now.get("tint", Color.WHITE))
		_look_t = 0.0
		_look_easing = true
		look_id = id
	if not _look_easing:
		return
	if snap:
		_snap_look(id)
		return
	_look_t += maxf(delta, 0.0)
	if _look_t >= LOOK_EASE:
		_look_easing = false
		_look_now = _look_to.duplicate()
	else:
		var k := smoothstep(0.0, 1.0, _look_t / LOOK_EASE)
		var v := {}
		for key in ["sign_dim", "window_lit", "fog", "flicker", "tint_k"]:
			v[key] = lerpf(float(_look_from[key]), float(_look_to[key]), k)
		v["tint"] = (_look_from["tint"] as Color).lerp(_look_to["tint"], k)
		_look_now = v
	_apply_look(_look_now)


## The values shown now: {"sign_dim", "window_lit", "fog", "flicker", "tint": Color, "tint_k": float}.
## tint_k is 0 for the row with tint "", else 1; a row with tint "" keeps the last colour.
func look_now() -> Dictionary:
	if _look_now.is_empty():
		return _look_values(look_id, Color.WHITE)
	return _look_now.duplicate()


func _snap_look(id: String) -> void:
	look_id = id
	_look_easing = false
	_look_now = _look_values(id, _look_now.get("tint", Color.WHITE))
	_look_applied = true
	_apply_look(_look_now)


## The row for a look id, as values (CityData.look_of is the one source).
func _look_values(id: String, last_tint: Color) -> Dictionary:
	var row := CityData.look_of(id, id == "fallen")
	var tint := String(row["tint"])
	return {"sign_dim": row["sign_dim"], "window_lit": row["window_lit"], "fog": row["fog"], "flicker": row["flicker"],
		"tint": Palette.get_color(tint) if tint != "" else last_tint, "tint_k": 1.0 if tint != "" else 0.0}


func _apply_look(v: Dictionary) -> void:
	if sign_texts.is_empty():
		for l in find_children("Text", "Label3D", true, false):
			sign_texts.append(l)
	MaterialLibrary.set_look(zone_id, float(v["sign_dim"]), float(v["window_lit"]), float(v["fog"]), float(v["flicker"]))
	var dim := float(v["sign_dim"])
	for l in sign_lights:
		if not l.has_meta("look_energy"):
			l.set_meta("look_energy", l.light_energy)
		l.light_energy = float(l.get_meta("look_energy")) * dim
	var tint: Color = v["tint"]
	var tk := LOOK_LAMP_TINT * float(v["tint_k"])
	for l in lamp_lights:
		if not l.has_meta("look_color"):
			l.set_meta("look_color", l.light_color)
		l.light_color = (l.get_meta("look_color") as Color).lerp(tint, tk)
	var text_k := maxf(dim, SIGN_TEXT_FLOOR)
	for t in sign_texts:
		if not t.has_meta("look_modulate"):
			t.set_meta("look_modulate", t.modulate)
		var base: Color = t.get_meta("look_modulate")
		t.modulate = Color(base.r * text_k, base.g * text_k, base.b * text_k, t.modulate.a)


## Every water tile of the zone, as a set.
func _water_cells() -> Dictionary:
	var out := {}
	for w in region.layout(zone_id).get("water", []):
		for x in range(int(w[0]), int(w[0]) + int(w[2])):
			for y in range(int(w[1]), int(w[1]) + int(w[3])):
				out[Vector2i(x, y)] = true
	return out


## Lights past the preset's cap are hidden in build order (per zone). No light
## casts a shadow here: RegionView picks the few nearest Clay (M1-10,
## "max_shadowed_lights"). Facade clutter joins the sun's shadow pass only when
## the preset's "clutter_shadows" says so.
func apply_quality(preset: Dictionary) -> void:
	var cap := int(preset.get("max_dynamic_lights", budget_lights.size()))
	for i in budget_lights.size():
		budget_lights[i].visible = i < cap
		budget_lights[i].shadow_enabled = false
	var cast := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(preset.get("clutter_shadows", true)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _clutter.is_empty() and _built:
		for m in find_children(FacadeKit.DETAIL_NAME, "MultiMeshInstance3D", true, false):
			_clutter.append(m)
	for m in _clutter:
		m.cast_shadow = cast
	var cards := int(preset.get("fog_cards", fog_cards.size()))
	for i in fog_cards.size():
		fog_cards[i].visible = i < cards
	var n := FxLibrary.scaled_amount(int(FxLibrary.STEAM["amount"]), float(preset.get("particles_scale", 1.0)))
	for s in steam:
		if s.amount != n:
			s.amount = n  # restarts the emitter, so only on a change
	var mode := String(preset.get("light_shafts", "cards"))
	for s in shafts:
		s.material_override = MaterialLibrary.light_shaft(s.get_meta("shaft_color"), mode, float(s.get_meta("shaft_height")))


## The zone's lamp colour: what puddles, mist and shafts pick up.
func lamp_color() -> Color:
	var mood: Dictionary = region.zone(zone_id).get("mood", {})
	return Palette.get_color(String(mood["lamp"])) if mood.has("lamp") else Palette.LAMP_LIGHT


## Asphalt in GROUND_CHUNK squares. Chunks that touch water are cut into
## per-row runs of dry tiles, because the water sits below the street (M1-4).
func _build_ground(rect: Rect2i) -> void:
	var wet := _water_cells()
	for cx in range(rect.position.x, rect.end.x, GROUND_CHUNK):
		for cz in range(rect.position.y, rect.end.y, GROUND_CHUNK):
			var w := mini(GROUND_CHUNK, rect.end.x - cx)
			var d := mini(GROUND_CHUNK, rect.end.y - cz)
			var any_wet := false
			for x in range(cx, cx + w):
				for z in range(cz, cz + d):
					any_wet = any_wet or wet.has(Vector2i(x, z))
			if not any_wet:
				_ground_plane(Vector3(cx + w * 0.5, 0.0, cz + d * 0.5), Vector2(w, d))
				continue
			for z in range(cz, cz + d):
				var x := cx
				while x < cx + w:
					if wet.has(Vector2i(x, z)):
						x += 1
						continue
					var start := x
					while x < cx + w and not wet.has(Vector2i(x, z)):
						x += 1
					_ground_plane(Vector3((start + x) * 0.5, 0.0, z + 0.5), Vector2(x - start, 1))


func _ground_plane(pos: Vector3, size: Vector2) -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	m.mesh = plane
	m.position = pos
	m.name = "Ground"
	m.material_override = MaterialLibrary.surface(String(ZONE_SURFACE.get(zone_id, "street")), lamp_color())
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # flat: nothing below it to shade (M1-10)
	add_child(m)


const WATER_Y := -0.4  # the water sits below the quay
const LIP_H := 0.5
const LIP_T := 0.3
const BOLLARD_STEP := 4


## The canal (M1-4): water planes below the street, a stone quay lip with
## bollards on every bank, a dark skirt and a dim cyan strip under the edge,
## decks and railings on the bridges and the pier, and the moored ferry.
## Purely visual: the grid's water is never touched.
func _build_water(rows: Array) -> void:
	var wet := _water_cells()
	var decks := _deck_rects()
	for w in rows:
		var m := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(float(w[2]), float(w[3]))
		m.mesh = plane
		m.position = Vector3(float(w[0]) + float(w[2]) * 0.5, WATER_Y, float(w[1]) + float(w[3]) * 0.5)
		m.name = "Water"
		m.material_override = MaterialLibrary.surface("water", lamp_color())
		add_child(m)
	# Every edge between a water tile and a dry one, grouped into straight runs.
	# A run is [axis, line, start, end, bank side (+1/-1), quay (true) or deck side (false)].
	var lips: Array = []
	var skirts: Array = []
	var bollards: Array[Transform3D] = []
	var strip := MaterialLibrary.emissive(Palette.CYAN.darkened(0.6), 0.6)
	var lip_mat := MaterialLibrary.shared("curb")
	var skirt_mat := MaterialLibrary.shared("facade_roof")
	for dir in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var edges := {}  # "line|is_quay" -> [positions along]
		for c in wet.keys():
			var n: Vector2i = c + dir
			if wet.has(n) or not region.grid.in_bounds(n):
				continue
			var on_deck := false
			for r in decks:
				on_deck = on_deck or (r as Rect2i).has_point(n)
			var quay := region.grid.is_walkable(n) and not on_deck
			var line: int = (c.y if dir.y < 0 else c.y + 1) if dir.x == 0 else (c.x if dir.x < 0 else c.x + 1)
			var along: int = c.x if dir.x == 0 else c.y
			var key := "%d|%s" % [line, quay]
			if not edges.has(key):
				edges[key] = []
			edges[key].append(along)
		for key in edges.keys():
			var line := int(key.get_slice("|", 0))
			var quay: bool = key.get_slice("|", 1) == "true"
			var along: Array = edges[key]
			along.sort()
			var i := 0
			while i < along.size():
				var j := i
				while j + 1 < along.size() and int(along[j + 1]) == int(along[j]) + 1:
					j += 1
				var a0 := float(along[i])
				var a1 := float(along[j]) + 1.0
				var side: float = float(dir.x + dir.y)  # +1: the bank is toward +axis
				var len := a1 - a0
				var mid := (a0 + a1) * 0.5
				if dir.x == 0:
					if quay:
						PrimitiveKit.box(Vector3(mid, WATER_Y + LIP_H * 0.5, line + side * LIP_T * 0.5), Vector3(len, LIP_H, LIP_T), lip_mat, self).name = "Quay"
					else:
						PrimitiveKit.box(Vector3(mid, WATER_Y * 0.5, line + side * 0.05), Vector3(len, -WATER_Y, 0.1), skirt_mat, self).name = "Skirt"
					PrimitiveKit.box(Vector3(mid, WATER_Y + 0.12, line - side * 0.02), Vector3(len, 0.05, 0.04), strip, self).name = "QuayStrip"
				else:
					if quay:
						PrimitiveKit.box(Vector3(line + side * LIP_T * 0.5, WATER_Y + LIP_H * 0.5, mid), Vector3(LIP_T, LIP_H, len), lip_mat, self).name = "Quay"
					else:
						PrimitiveKit.box(Vector3(line + side * 0.05, WATER_Y * 0.5, mid), Vector3(0.1, -WATER_Y, len), skirt_mat, self).name = "Skirt"
					PrimitiveKit.box(Vector3(line - side * 0.02, WATER_Y + 0.12, mid), Vector3(0.04, 0.05, len), strip, self).name = "QuayStrip"
				if quay:
					var k := int(a0) + 1
					while float(k) < a1 - 0.5:
						var bank_line := line + side * 0.45
						var pos := Vector3(k + 0.5, 0.25, bank_line) if dir.x == 0 else Vector3(bank_line, 0.25, k + 0.5)
						bollards.append(Transform3D(Basis.from_scale(Vector3(0.22, 0.5, 0.22)), pos))
						k += BOLLARD_STEP
				i = j + 1
	if not bollards.is_empty():
		BuildingKit._boxes(bollards, MaterialLibrary.shared("pole"), self, "Bollards")
	for mark in decks.size():
		_build_deck(_deck_names()[mark], decks[mark])
	_build_ferry()


## Bridges and the pier in this zone (landmark rects): they get a deck, not a quay.
func _deck_names() -> Array:
	var out: Array = []
	var marks: Dictionary = region.layout(zone_id).get("landmarks", {})
	for id in ["west_bridge", "east_bridge", "ferry_stage"]:
		if marks.has(id):
			out.append(id)
	return out


func _deck_rects() -> Array:
	var out: Array = []
	for id in _deck_names():
		out.append(region.layout(zone_id)["landmarks"][id]["rect"])
	return out


## A deck slab over a bridge or the pier, with railings along its long sides
## (posts in one multimesh, one rail box a side). No new lights.
func _build_deck(id: String, r: Rect2i) -> void:
	var deck := PrimitiveKit.box(Vector3(r.position.x + r.size.x * 0.5, 0.0, r.position.y + r.size.y * 0.5), Vector3(r.size.x, 0.12, r.size.y), MaterialLibrary.solid(Palette.CURB.lightened(0.1), 0.6), self)
	deck.name = "Deck_" + id
	var along_z := r.size.y >= r.size.x
	var posts: Array = []
	var rail := MaterialLibrary.shared("pole")
	for s in [0.0, 1.0]:
		var side: float = (r.position.x + 0.08 + s * (r.size.x - 0.16)) if along_z else (r.position.y + 0.08 + s * (r.size.y - 0.16))
		var length := float(r.size.y if along_z else r.size.x)
		var start := float(r.position.y if along_z else r.position.x)
		var t := 0.5
		while t < length:
			posts.append(Transform3D(Basis.from_scale(Vector3(0.08, 0.9, 0.08)), Vector3(side, 0.45, start + t) if along_z else Vector3(start + t, 0.45, side)))
			t += 1.5
		var mid := start + length * 0.5
		PrimitiveKit.box(Vector3(side, 0.9, mid) if along_z else Vector3(mid, 0.9, side), Vector3(0.08, 0.08, length) if along_z else Vector3(length, 0.08, 0.08), rail, self).name = "Railing"
	BuildingKit._boxes(posts, rail, self, "RailPosts_" + id)


## The ferry, moored beside the pier: a code-built hull (three boxes). M3-5 moves it.
func _build_ferry() -> void:
	if not region.layout(zone_id).get("landmarks", {}).has("ferry_stage"):
		return
	var boat := Node3D.new()
	boat.name = "Ferry"
	boat.position = Vector3(FERRY_AT.x, WATER_Y, FERRY_AT.y)
	add_child(boat)
	PrimitiveKit.box(Vector3(0, 0.15, 0), Vector3(1.4, 0.4, 3.2), MaterialLibrary.shared("facade_roof"), boat).name = "Hull"
	PrimitiveKit.box(Vector3(0, 0.38, 0), Vector3(1.5, 0.06, 3.3), MaterialLibrary.shared("curb"), boat).name = "Gunwale"
	PrimitiveKit.box(Vector3(0, 0.75, -0.5), Vector3(1.0, 0.7, 1.2), MaterialLibrary.shared("facade"), boat).name = "Cabin"
	PrimitiveKit.box(Vector3(0, 0.85, 0.12), Vector3(0.8, 0.2, 0.04), MaterialLibrary.emissive(Palette.YELLOW, 1.2), boat).name = "CabinLight"


func _build_street_light(cell: Vector2i) -> void:
	var lamp := AssetTable.spawn("prop.streetlight")
	lamp.name = "StreetLight"
	lamp.position = Iso.to_world(Iso.cell_center(cell))
	# The kit lamp's arm points along -X; turn it out over the street.
	var away := Vector2(-ZoneDressing.wall_side(region, cell))
	if away == Vector2.ZERO:
		away = Vector2(1, 0)
	lamp.rotation.y = atan2(away.y, -away.x)
	add_child(lamp)
	var box := BuildingKit.aabb_of(lamp)
	var light := OmniLight3D.new()
	light.position = Vector3(box.position.x + 0.2, box.end.y - 0.25, 0.0) if box.size.y > 0.5 else Vector3(0, 3.4, 0)
	light.light_color = lamp_color()
	light.light_energy = 2.2
	light.omni_range = 6.0
	light.shadow_enabled = false
	lamp.add_child(light)
	budget_lights.append(light)
	lamp_lights.append(light)
	_add_shaft(lamp, light.position, light.light_color)


## A steam column on a vent (M1-17), the same emitter as the slice street's
## (Weather). It lives under this zone, so it is built and freed with it.
func _build_steam(cell: Vector2i) -> void:
	var s := FxLibrary.build_steam(1.0)
	s.position = Iso.to_world(Iso.cell_center(cell), 0.05)
	add_child(s)
	steam.append(s)


## A cone of lit air from a lamp down to the street (light_shaft shader). Not a
## light: it costs one small draw and stays on when the lamp is over budget.
func _add_shaft(parent: Node3D, top: Vector3, col: Color) -> void:
	var height := maxf(top.y, 0.5)
	var cone := CylinderMesh.new()
	cone.top_radius = SHAFT_TOP_RADIUS
	cone.bottom_radius = SHAFT_BOTTOM_RADIUS
	cone.height = height
	cone.radial_segments = 12
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var m := MeshInstance3D.new()
	m.name = "Shaft"
	m.mesh = cone
	m.position = Vector3(top.x, height * 0.5, top.z)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("shaft_color", col)
	m.set_meta("shaft_height", height)
	m.material_override = MaterialLibrary.light_shaft(col, "cards", height)
	parent.add_child(m)
	shafts.append(m)


## Mist sheets: along the canal first (they are what the preset cap keeps),
## then under every second street lamp. Flat quads on the fog_card shader.
func _build_mist() -> void:
	var lay := region.layout(zone_id)
	var lamp := lamp_color()
	for w in lay.get("water", []):
		var along_x := int(w[2]) >= int(w[3])
		var length := int(w[2]) if along_x else int(w[3])
		var across := float(w[3]) if along_x else float(w[2])
		var n := maxi(1, length / MIST_WATER_STEP)
		for i in n:
			var t := (float(i) + 0.5) * float(length) / float(n)
			var size := Vector2(float(length) / float(n) * 1.5, across + 4.0)
			var pos := Vector3(float(w[0]) + t, MIST_WATER_Y, float(w[1]) + across * 0.5)
			if not along_x:
				size = Vector2(size.y, size.x)
				pos = Vector3(float(w[0]) + across * 0.5, MIST_WATER_Y, float(w[1]) + t)
			_add_mist(pos, size, lamp.darkened(0.45), MIST_WATER_DENSITY)
	var lights: Array = lay.get("street_lights", [])
	for i in range(0, lights.size(), 2):
		var c: Vector2i = lights[i]
		_add_mist(Vector3(c.x + 0.5, MIST_LAMP_Y, c.y + 0.5), Vector2(MIST_LAMP_SIZE, MIST_LAMP_SIZE), lamp.darkened(0.3), MIST_LAMP_DENSITY)


func _add_mist(pos: Vector3, size: Vector2, col: Color, density: float) -> void:
	var m := MeshInstance3D.new()
	m.name = "Mist"
	var plane := PlaneMesh.new()
	plane.size = size
	m.mesh = plane
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = MaterialLibrary.fog_card(col, density)
	add_child(m)
	fog_cards.append(m)


# --- dressing (M1-3) ---------------------------------------------------------------

## Kit pieces and stand-in facades bring their own base; walls and containers
## get a kerb slab here. Blocking props sit on the street.
func _wants_kerb(b: Array) -> bool:
	var kind := String(b[6]) if b.size() > 6 else ""
	return kind in BuildingKit.WALL_KINDS or kind == "container"


func _build_kerb(b: Array) -> void:
	var w := float(b[2])
	var d := float(b[3])
	var kerb := PrimitiveKit.box(Vector3(float(b[0]) + w * 0.5, 0.04, float(b[1]) + d * 0.5), Vector3(w + 0.25, 0.08, d + 0.25), MaterialLibrary.shared("curb"), self)
	kerb.name = "Kerb"
	kerb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # 8 cm high (M1-10)


## Which face a building's sign goes on, and the shop name for a signed row.
func _sign_opts(b: Array) -> Dictionary:
	var x := int(b[0])
	var y := int(b[1])
	var w := int(b[2])
	var h := int(b[3])
	var south := 0
	for i in range(x, x + w):
		if region.grid.is_walkable(Vector2i(i, y + h)):
			south += 1
	var east := 0
	for j in range(y, y + h):
		if region.grid.is_walkable(Vector2i(x + w, j)):
			east += 1
	var face := "south"
	if south * 2 < w and east * 2 >= h:
		face = "east"
	var opts := {"face": face, "detail": zone_id, "open_south": south * 2 >= w, "open_east": east * 2 >= h}
	var kind := String(b[6]) if b.size() > 6 else ""
	if KIND_VARIANT.has(kind):
		opts["variant"] = int(KIND_VARIANT[kind])
	elif ZONE_VARIANTS.has(zone_id):
		var looks: Array = ZONE_VARIANTS[zone_id]
		opts["variant"] = int(looks[absi(hash("v:%d:%d" % [x, y])) % looks.size()])
	if String(b[5]) != "":
		opts["sign_text"] = SignNames.pick(zone_id, seed, x, y)
	if ZONE_STYLE.has(zone_id):
		opts["style"] = ZONE_STYLE[zone_id]
	if b.size() > 6 and String(b[6]) == "overline":
		# The deck runs on over a gate east of the row and carries its street board.
		for gid in region.gate_ids():
			var cells: Rect2i = region.gate(gid)["cells"]
			if cells.position.x == x + w and cells.position.y == y:
				opts["deck_east"] = cells.size.x
				opts["board"] = String(SignNames.GATE_BOARDS.get(gid, ""))
	return opts


func _build_prop(p: Dictionary) -> void:
	var n := AssetTable.spawn(String(p["role"]))
	if n == null:
		return
	n.name = "Prop"
	n.position = Iso.to_world(p["pos"])
	n.rotation.y = float(p["yaw"])
	add_child(n)
	prop_count += 1


## Lane dashes down the middle of every street run at least 4 tiles wide (and
## no wider than 6, so squares stay plain) and 8 long, plus a zebra crossing at
## each gate mouth. One MultiMeshInstance3D: one draw call for the whole zone.
func _build_paint(rect: Rect2i) -> void:
	var xforms: Array[Transform3D] = []
	for horizontal in [true, false]:
		var runs := {}  # "centre" -> {along index: true}
		var outer := rect.size.x if horizontal else rect.size.y
		for a in outer:
			var b := 0
			var inner := rect.size.y if horizontal else rect.size.x
			while b < inner:
				var start := b
				while b < inner and _walk(rect, horizontal, a, b):
					b += 1
				var width := b - start
				if width >= 4 and width <= 6:
					var key := "%.1f" % ((start + b) * 0.5)
					if not runs.has(key):
						runs[key] = {}
					runs[key][a] = true
				b += 1
		for key in runs.keys():
			var centre := float(key)
			var along: Array = runs[key].keys()
			along.sort()
			var i := 0
			while i < along.size():
				var j := i
				while j + 1 < along.size() and int(along[j + 1]) == int(along[j]) + 1:
					j += 1
				if j - i + 1 >= 8:
					for k in range(i + 1, j, 2):
						var a0 := float(along[k]) + 0.5
						var pos := Vector3(rect.position.x + a0, 0.012, rect.position.y + centre) if horizontal else Vector3(rect.position.x + centre, 0.012, rect.position.y + a0)
						var basis := Basis.from_scale(Vector3(0.9, 1.0, 0.08)) if horizontal else Basis.from_scale(Vector3(0.08, 1.0, 0.9))
						xforms.append(Transform3D(basis, pos))
				i = j + 1
	for gid in region.gate_ids():
		var g := region.gate(gid)
		if g["a"] != zone_id and g["b"] != zone_id:
			continue
		var cells: Rect2i = g["cells"]
		var along_x := cells.size.x < cells.size.y  # the passage runs east-west
		var mouths: Array = []
		if along_x:
			mouths = [cells.position.x - 1, cells.end.x]
		else:
			mouths = [cells.position.y - 1, cells.end.y]
		for m in mouths:
			var span := cells.size.y if along_x else cells.size.x
			for s in span * 2:
				var t := (s + 0.5) * 0.5
				var cell := Vector2i(int(m), cells.position.y + int(t)) if along_x else Vector2i(cells.position.x + int(t), int(m))
				if not rect.has_point(cell):
					continue
				var pos := Vector3(m + 0.5, 0.012, cells.position.y + t) if along_x else Vector3(cells.position.x + t, 0.012, m + 0.5)
				var basis := Basis.from_scale(Vector3(0.85, 1.0, 0.22)) if along_x else Basis.from_scale(Vector3(0.22, 1.0, 0.85))
				xforms.append(Transform3D(basis, pos))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var quad := BoxMesh.new()
	quad.size = Vector3(1.0, 0.02, 1.0)
	mm.mesh = quad
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Paint"
	mmi.multimesh = mm
	mmi.material_override = MaterialLibrary.emissive(Palette.YELLOW, 0.4)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # 2 cm of paint (M1-10)
	add_child(mmi)


func _walk(rect: Rect2i, horizontal: bool, a: int, b: int) -> bool:
	var cell := Vector2i(rect.position.x + a, rect.position.y + b) if horizontal else Vector2i(rect.position.x + b, rect.position.y + a)
	return region.grid.is_walkable(cell)


## Small and cheap: the precinct's roof beacons; the Arcade's bulb strings over
## Lantern Street and the awning over the Lantern's door; Helix's ground lights
## and sealed lift; the yard's work lights and number; the mission's warm light
## and the outflow's grate (M1-4).
func _build_flavour() -> void:
	var lay := region.layout(zone_id)
	var marks: Dictionary = lay.get("landmarks", {})
	if marks.has("precinct"):
		var r: Rect2i = marks["precinct"]["rect"]
		var top := _height_of(r) + 0.25
		var c := Vector3(r.position.x + r.size.x * 0.5, top, r.position.y + r.size.y - 1.2)
		PrimitiveKit.box(c + Vector3(-0.5, 0, 0), Vector3(0.45, 0.3, 0.3), MaterialLibrary.emissive(Palette.CYAN.lerp(Color(0.2, 0.35, 1.0), 0.6), 3.0), self).name = "BeaconBlue"
		PrimitiveKit.box(c + Vector3(0.5, 0, 0), Vector3(0.45, 0.3, 0.3), MaterialLibrary.emissive(Palette.RED, 3.0), self).name = "BeaconRed"
	if marks.has("paper_lantern"):
		_build_bulbs()
		var lr: Rect2i = marks["paper_lantern"]["rect"]
		var door_x := lr.position.x + lr.size.x * 0.5
		for d in region.data.get("doors", []):
			if d["landmark"] == "paper_lantern":
				door_x = float(d["cell"].x) + 0.5
		# Below the name board (centred 2.2 up), so its glow never covers the letters.
		PrimitiveKit.box(Vector3(door_x, 1.55, lr.end.y + 0.35), Vector3(3.2, 0.06, 0.7), MaterialLibrary.emissive(Palette.MAGENTA.darkened(0.3), 0.9), self).name = "Awning"
	if marks.has("helix_tower"):
		_build_helix_flavour(marks)
	if marks.has("container_yard"):
		_build_yard_flavour(marks["container_yard"]["rect"])
	if marks.has("mission"):
		_build_canal_flavour(marks)


## Strings of bulbs across Lantern Street (the street the Row gate opens onto)
## every 8 tiles, 4.2 up, cycling magenta, cyan and yellow.
func _build_bulbs() -> void:
	var g := region.gate("row_arcade")
	if g.is_empty():
		return
	var cells: Rect2i = g["cells"]
	var rect := region.zone_rect(zone_id)
	var cols := [Palette.MAGENTA, Palette.CYAN, Palette.YELLOW]
	var xforms: Array[Transform3D] = []
	var colours: Array[Color] = []
	var y0 := float(cells.position.y)
	var y1 := float(cells.end.y)
	for x in range(cells.end.x + 4, rect.end.x, 8):
		var open := true
		for y in range(cells.position.y, cells.end.y):
			if not region.grid.is_walkable(Vector2i(x, y)):
				open = false
		if not open:
			continue
		var n := int((y1 - y0) / 0.5) + 1
		for i in n:
			var t := float(i) / float(n - 1)
			var sag := sin(t * PI) * 0.35
			xforms.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.12), Vector3(x + 0.5, 4.2 - sag, y0 + t * (y1 - y0))))
			colours.append(cols[(i + x / 8) % cols.size()])
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	bulb.radial_segments = 6
	bulb.rings = 3
	mm.mesh = bulb
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colours[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Bulbs"
	mmi.multimesh = mm
	mmi.material_override = MaterialLibrary.bulbs()
	add_child(mmi)


func _height_of(r: Rect2i) -> float:
	for b in region.layout(zone_id).get("buildings", []):
		if int(b[0]) == r.position.x and int(b[1]) == r.position.y:
			return float(b[4])
	return 4.0


## A ring of small white ground lights around the tower forecourt, inside the
## fence (one multimesh), and the red bar across the sealed lift.
func _build_helix_flavour(marks: Dictionary) -> void:
	var tower: Rect2i = marks["helix_tower"]["rect"]
	var ring := Rect2i(HELIX_FORECOURT_X0, tower.end.y, region.zone_rect(zone_id).end.x - HELIX_FORECOURT_X0, HELIX_FENCE_Y - tower.end.y)
	var xforms: Array[Transform3D] = []
	var cells: Array[Vector2i] = []
	for x in range(ring.position.x, ring.end.x, 3):
		cells.append(Vector2i(x, ring.position.y))
		cells.append(Vector2i(x, ring.end.y - 1))
	for y in range(ring.position.y + 3, ring.end.y - 1, 3):
		cells.append(Vector2i(ring.position.x, y))
		cells.append(Vector2i(ring.end.x - 1, y))
	for c in cells:
		if region.grid.is_walkable(c):
			xforms.append(Transform3D(Basis.from_scale(Vector3(0.36, 0.04, 0.36)), Vector3(c.x + 0.5, 0.02, c.y + 0.5)))
	if not xforms.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var disc := CylinderMesh.new()
		disc.top_radius = 0.5
		disc.bottom_radius = 0.5
		disc.height = 1.0
		disc.radial_segments = 10
		disc.rings = 1
		mm.mesh = disc
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "GroundLights"
		mmi.multimesh = mm
		mmi.material_override = MaterialLibrary.emissive(Palette.MOOD_HELIX_LAMP, 1.6)
		add_child(mmi)
	if marks.has("sealed_lift"):
		var lift: Rect2i = marks["sealed_lift"]["rect"]
		PrimitiveKit.box(Vector3(lift.position.x + lift.size.x * 0.5, 1.6, tower.end.y + 0.06), Vector3(lift.size.x, 3.2, 0.06), MaterialLibrary.emissive(Palette.RED.darkened(0.35), 0.6), self).name = "SealedLift"


## Amber work lights on poles at the yard's four corners (first in the budget, so
## the Deck cap keeps them: the Midpoint is staged here) and the yard number on the ground.
func _build_yard_flavour(yard: Rect2i) -> void:
	var corners := [
		Vector2(yard.position.x + 0.5, yard.position.y + 0.5), Vector2(yard.end.x - 0.5, yard.position.y + 0.5),
		Vector2(yard.position.x + 0.5, yard.end.y - 0.5), Vector2(yard.end.x - 0.5, yard.end.y - 0.5),
	]
	var pole := MaterialLibrary.shared("pole")
	var lamp := MaterialLibrary.emissive(Palette.MOOD_STACKS_LAMP, 3.0)
	var work: Array[OmniLight3D] = []
	for i in corners.size():
		var c: Vector2 = corners[i]
		PrimitiveKit.box(Vector3(c.x, 2.7, c.y), Vector3(0.18, 5.4, 0.18), pole, self).name = "WorkPole"
		PrimitiveKit.box(Vector3(c.x, 5.45, c.y), Vector3(0.7, 0.2, 0.4), lamp, self).name = "WorkLamp"
		var light := OmniLight3D.new()
		light.name = "WorkLight%d" % i
		light.light_color = Palette.MOOD_STACKS_LAMP
		light.light_energy = 2.4
		light.omni_range = 9.0
		light.shadow_enabled = false
		light.position = Vector3(c.x, 5.0, c.y)
		add_child(light)
		work.append(light)
		_add_shaft(self, light.position, light.light_color)
	for i in work.size():
		budget_lights.insert(i, work[i])
		lamp_lights.append(work[i])
	var number := Label3D.new()
	number.name = "YardNumber"
	number.text = "7"
	number.font_size = 128
	number.outline_size = 0
	number.modulate = Palette.YELLOW.darkened(0.35)
	var font := number.font if number.font != null else ThemeDB.fallback_font
	number.pixel_size = 6.0 / font.get_height(128)
	number.rotation_degrees.x = -90.0
	number.position = Vector3(yard.position.x + yard.size.x * 0.5, 0.02, yard.position.y + yard.size.y * 0.5)
	add_child(number)


## The mission's warm window strip and door light; the outflow's grated arch.
func _build_canal_flavour(marks: Dictionary) -> void:
	var warm := Palette.YELLOW.lerp(Palette.MOOD_ROW_LAMP, 0.6)
	var m: Rect2i = marks["mission"]["rect"]
	# Above the name board (centred 2.2 up), so the strip never crowds the letters.
	PrimitiveKit.box(Vector3(m.position.x + m.size.x * 0.5, 3.4, m.end.y + 0.04), Vector3(m.size.x - 2.0, 0.3, 0.05), MaterialLibrary.emissive(warm.darkened(0.2), 0.9), self).name = "MissionWindows"
	var door: Vector2i = marks["mission"]["cell"]
	var light := OmniLight3D.new()
	light.name = "MissionLight"
	light.light_color = warm
	light.light_energy = 1.8
	light.omni_range = 6.0
	light.position = Vector3(door.x + 0.5, 2.2, m.end.y + 0.8)
	add_child(light)
	budget_lights.append(light)
	if marks.has("tower_outflow"):
		var o: Rect2i = marks["tower_outflow"]["rect"]
		var cx := o.position.x + o.size.x * 0.5
		var face := float(o.end.y) + 0.1
		var grate := MaterialLibrary.shared("pole")
		# Kept under the OUTFLOW board (centred 2.2 up).
		for sx in [-1.0, 1.0]:
			PrimitiveKit.box(Vector3(cx + sx * 1.4, 0.8, face), Vector3(0.3, 1.6, 0.3), grate, self).name = "Arch"
		PrimitiveKit.box(Vector3(cx, 1.6, face), Vector3(3.1, 0.25, 0.3), grate, self).name = "Arch"
		PrimitiveKit.box(Vector3(cx, 0.75, face - 0.12), Vector3(2.5, 1.4, 0.05), MaterialLibrary.emissive(Palette.GREEN.darkened(0.5), 0.4), self).name = "OutflowGlow"

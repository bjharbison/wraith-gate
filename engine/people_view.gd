class_name PeopleView
extends Node3D
## The people Clay can talk to, drawn where CasePeople.where puts them (M2-4;
## spec docs/specs/M2-4.md). View only: it polls the story and never writes
## it. People are not in CombatSystem, block nothing and have no collider, no
## ring and no health bar. Bodies are made and freed by distance, like enemy
## rigs. A phone row (a call, not a meeting) gets a handset marker, no body.

const SHOW_RADIUS := 34.0  # tiles
const FACE_RADIUS := 4.0   # tiles: a person turns to face Clay inside this
const ROLES := {
	"varga": "char.npc_coat", "okafor": "char.npc_coat", "castellan": "char.npc_coat",
	"lin": "char.npc_suit", "rhee": "char.npc_suit", "brandt": "char.npc_suit",
	"marchetti": "char.npc_suit", "ansah": "char.npc_suit",
	"kade": "char.npc_uniform", "greaves": "char.npc_uniform", "marsh": "char.npc_uniform",
	"finch": "char.npc_uniform",
}
const DEFAULT_ROLE := "char.npc_coat"
const SHARE_OFFSET := Vector2(0.8, -0.4)  # tiles between two people on one place (view only)

var story: StoryDirector
var case_world: CaseWorld
var _bodies := {}  # person -> ActorView
var _phones := {}  # person -> Node3D
var _cells := {}   # person -> Vector2i the drawn node stands on
## M3-14: a gold mark over a wanted person (an offer, or a promise's talk step).
## Who is wanted is handed in by the world view (Quests.people_wanted, worked
## out by main); this view never works it out.
const MARK_HEIGHT := 2.6         # metres over a body's feet (2.35 in the spec sat on the KayKit heads)
const MARK_HEIGHT_PHONE := 1.6   # over a handset
const MARK_BOB := 0.08
var wanted := {}                 # person -> "offer" | "step"; set by the world view, never worked out here
var reduced_motion := false
var _marks := {}                 # person -> Node3D
var _time := 0.0
## M4-20: a soft ground disc under every body. One MultiMesh for the space on screen.
const DISC_RADIUS := 0.55   # tiles
const DISC_HEIGHT := 0.02   # over the body's feet
const DISC_NODE := "PersonDiscs"
var disc_rebuilds := 0            # times the multimesh was refilled (tests)
var _discs: MultiMeshInstance3D = null
var _disc_points: Array = []      # what the multimesh holds now: Array of Vector3


static func role_for(person: String) -> String:
	return String(ROLES.get(person, DEFAULT_ROLE))


func setup(p_story: StoryDirector, p_case_world: CaseWorld) -> void:
	story = p_story
	case_world = p_case_world


## Polls CasePeople.where (through CaseWorld.people_rows, or the rows main
## hands the world as rows_source since M3-4); never writes.
func sync(space: String, player_pos: Vector2, delta: float = 0.0) -> void:
	_time += delta
	var want := {}
	if story != null and story.state != null and case_world != null:
		var rows: Array = case_world.rows_source.call() if case_world.rows_source.is_valid() \
			else case_world.people_rows(story.case, story.state)
		for r in rows:
			if String(r["space"]) != space:
				continue
			if player_pos.distance_to(Iso.cell_center(r["cell"])) > SHOW_RADIUS:
				continue
			want[String(r["person"])] = r
	for person in _bodies.keys():
		if not want.has(person) or bool(want[person]["phone"]) or _cells[person] != want[person]["cell"]:
			_drop(_bodies, person)
	for person in _phones.keys():
		if not want.has(person) or not bool(want[person]["phone"]) or _cells[person] != want[person]["cell"]:
			_drop(_phones, person)
	var on_cell := {}  # two people on one place (Kade and Rhee at the gate) stand apart
	for person in want:
		var r: Dictionary = want[person]
		var k := 0
		if not bool(r.get("stand", false)):  # M3-4: a row moved to its own cell needs no offset
			k = int(on_cell.get(r["cell"], 0))
			on_cell[r["cell"]] = k + 1
		var at := Iso.cell_center(r["cell"]) + SHARE_OFFSET * float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)
		if bool(r["phone"]):
			if not _phones.has(person):
				var marker := AssetTable.spawn("prop.phone_marker")
				if marker != null:
					marker.name = "Phone_" + person
					marker.position = Iso.to_world(at)
					add_child(marker)
					_phones[person] = marker
					_cells[person] = r["cell"]
			continue
		var v: ActorView = _bodies.get(person)
		if v == null:
			v = ActorView.create(role_for(person))
			if v == null:
				continue
			v.name = "Person_" + person
			add_child(v)
			_bodies[person] = v
			_cells[person] = r["cell"]
			v.position = Iso.to_world(at)
			v.get_node("Body").rotation.y = 0.0  # facing the camera's side of the street
		var to_clay := player_pos - at
		if to_clay.length() <= FACE_RADIUS and to_clay.length_squared() > 0.0001:
			v.get_node("Body").rotation.y = atan2(to_clay.x, to_clay.y)
		v.apply({"logical": "idle", "mode": "loop", "t": 0.0, "speed": 1.0}, delta)
	_sync_marks()
	_sync_discs()


## One mark per wanted person drawn this frame (a body or a handset); others freed.
func _sync_marks() -> void:
	for person in _marks.keys():
		if not wanted.has(person) or not (_bodies.has(person) or _phones.has(person)):
			_free_mark(person)
	for person in wanted:
		var host: Node3D = _bodies.get(person, _phones.get(person, null))
		if host == null:
			continue
		var m: Node3D = _marks.get(person)
		if m == null:
			m = AssetTable.spawn("prop.promise_mark")
			if m == null:
				continue
			m.name = "Mark_" + String(person)
			add_child(m)
			_marks[person] = m
		var h := MARK_HEIGHT if _bodies.has(person) else MARK_HEIGHT_PHONE
		var gem := m.get_node_or_null("Mark") as Node3D
		if not reduced_motion:
			h += sin(_time * 2.5) * MARK_BOB
			if gem != null:
				gem.rotation.y = _time * 1.8
		m.position = Vector3(host.position.x, host.position.y + h, host.position.z)
		var band := m.get_node_or_null("Band") as Node3D
		if band != null:
			band.visible = String(wanted[person]) == "step"



## Where the discs go. stands: {person: Vector3}, the position of each drawn body.
## Returns one Vector3 per person, in order of person id, each DISC_HEIGHT above its
## body's position. Pure. A handset is not passed in and gets no disc.
static func disc_points(stands: Dictionary) -> Array:
	var ids: Array = stands.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var out: Array = []
	for id in ids:
		var p: Vector3 = stands[id]
		out.append(Vector3(p.x, p.y + DISC_HEIGHT, p.z))
	return out


## Discs now drawn (0 before the first body).
func disc_count() -> int:
	return _disc_points.size()


## Called last in sync() and last in clear(). Refills the one multimesh only when
## the bodies' positions changed. Reads nothing but _bodies.
func _sync_discs() -> void:
	var stands := {}
	for person in _bodies:
		stands[person] = (_bodies[person] as Node3D).position
	var points := disc_points(stands)
	if points == _disc_points:
		return
	if _discs == null:
		if points.is_empty():
			return
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(DISC_RADIUS * 2.0, DISC_RADIUS * 2.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		_discs = MultiMeshInstance3D.new()
		_discs.name = DISC_NODE
		_discs.multimesh = mm
		_discs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_discs.material_override = MaterialLibrary.person_disc()
		add_child(_discs)
	_discs.multimesh.instance_count = points.size()
	for i in points.size():
		_discs.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, points[i]))
	_discs.visible = points.size() > 0
	_disc_points = points
	disc_rebuilds += 1


## {person: "offer" | "step"} for every mark drawn right now (tests).
func marked_people() -> Dictionary:
	var out := {}
	for person in _marks:
		out[person] = String(wanted.get(person, ""))
	return out


func _free_mark(person: String) -> void:
	var n: Node = _marks[person]
	_marks.erase(person)
	if is_instance_valid(n):
		remove_child(n)
		n.queue_free()


## Ids with a body right now (tests).
func shown_people() -> Array:
	var out: Array = _bodies.keys()
	out.sort()
	return out


func has_phone(person: String) -> bool:
	return _phones.has(person)


func clear() -> void:
	for person in _bodies.keys():
		_drop(_bodies, person)
	for person in _phones.keys():
		_drop(_phones, person)
	for person in _marks.keys():
		_free_mark(person)
	_sync_discs()


func _drop(table: Dictionary, person: String) -> void:
	var n: Node = table[person]
	table.erase(person)
	_cells.erase(person)
	if is_instance_valid(n):
		remove_child(n)
		n.queue_free()

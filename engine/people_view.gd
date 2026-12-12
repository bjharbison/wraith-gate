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


static func role_for(person: String) -> String:
	return String(ROLES.get(person, DEFAULT_ROLE))


func setup(p_story: StoryDirector, p_case_world: CaseWorld) -> void:
	story = p_story
	case_world = p_case_world


## Polls CasePeople.where (through CaseWorld.people_rows, or the rows main
## hands the world as rows_source since M3-4); never writes.
func sync(space: String, player_pos: Vector2, delta: float = 0.0) -> void:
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


func _drop(table: Dictionary, person: String) -> void:
	var n: Node = table[person]
	table.erase(person)
	_cells.erase(person)
	if is_instance_valid(n):
		remove_child(n)
		n.queue_free()

class_name AssetTable
extends RefCounted
## role -> file. The only script allowed to contain asset file paths.
##
## Role names are lower case "category.name"; categories: char, building, road,
## prop, fx, tex, sfx, music, ui. Swapping a model is a one-line edit here.
## A role with no model (or a model that fails to load) falls back to a
## PrimitiveKit stand-in, so a missing file never crashes the game.

## role -> a .gltf or .glb under assets/kits/<pack>/. Gameplay characters
## (char.clay, char.bruiser, ...) are not here: they are in CHARACTERS below and
## built by CharacterKit from one of these bodies (M1-6).
const MODELS := {
	"building.block_a": "res://assets/kits/kaykit_city_builder_bits/building_A.gltf",
	"building.block_b": "res://assets/kits/kaykit_city_builder_bits/building_B.gltf",
	"building.block_c": "res://assets/kits/kaykit_city_builder_bits/building_C.gltf",
	"building.block_d": "res://assets/kits/kaykit_city_builder_bits/building_D.gltf",
	"building.block_e": "res://assets/kits/kaykit_city_builder_bits/building_E.gltf",
	"building.block_f": "res://assets/kits/kaykit_city_builder_bits/building_F.gltf",
	"building.block_g": "res://assets/kits/kaykit_city_builder_bits/building_G.gltf",
	"building.block_h": "res://assets/kits/kaykit_city_builder_bits/building_H.gltf",
	"road.straight": "res://assets/kits/kaykit_city_builder_bits/road_straight.gltf",
	"road.crossing": "res://assets/kits/kaykit_city_builder_bits/road_straight_crossing.gltf",
	"road.corner": "res://assets/kits/kaykit_city_builder_bits/road_corner.gltf",
	"road.corner_curved": "res://assets/kits/kaykit_city_builder_bits/road_corner_curved.gltf",
	"road.tsplit": "res://assets/kits/kaykit_city_builder_bits/road_tsplit.gltf",
	"road.junction": "res://assets/kits/kaykit_city_builder_bits/road_junction.gltf",
	"prop.streetlight": "res://assets/kits/kaykit_city_builder_bits/streetlight.gltf",
	"prop.trafficlight_a": "res://assets/kits/kaykit_city_builder_bits/trafficlight_A.gltf",
	"prop.trafficlight_b": "res://assets/kits/kaykit_city_builder_bits/trafficlight_B.gltf",
	"prop.trafficlight_c": "res://assets/kits/kaykit_city_builder_bits/trafficlight_C.gltf",
	"prop.dumpster": "res://assets/kits/kaykit_city_builder_bits/dumpster.gltf",
	"prop.hydrant": "res://assets/kits/kaykit_city_builder_bits/firehydrant.gltf",
	"prop.bench": "res://assets/kits/kaykit_city_builder_bits/bench.gltf",
	"prop.trash_a": "res://assets/kits/kaykit_city_builder_bits/trash_A.gltf",
	"prop.trash_b": "res://assets/kits/kaykit_city_builder_bits/trash_B.gltf",
	"prop.crate_a": "res://assets/kits/kaykit_city_builder_bits/box_A.gltf",
	"prop.crate_b": "res://assets/kits/kaykit_city_builder_bits/box_B.gltf",
	"prop.watertower": "res://assets/kits/kaykit_city_builder_bits/watertower.gltf",
	"prop.base": "res://assets/kits/kaykit_city_builder_bits/base.gltf",
	"vehicle.hatchback": "res://assets/kits/kaykit_city_builder_bits/car_hatchback.gltf",
	"vehicle.police": "res://assets/kits/kaykit_city_builder_bits/car_police.gltf",
	"vehicle.sedan": "res://assets/kits/kaykit_city_builder_bits/car_sedan.gltf",
	"vehicle.wagon": "res://assets/kits/kaykit_city_builder_bits/car_stationwagon.gltf",
	"vehicle.taxi": "res://assets/kits/kaykit_city_builder_bits/car_taxi.gltf",
	"industrial.module_a": "res://assets/kits/kaykit_space_base_bits/basemodule_A.gltf",
	"industrial.module_b": "res://assets/kits/kaykit_space_base_bits/basemodule_B.gltf",
	"industrial.module_c": "res://assets/kits/kaykit_space_base_bits/basemodule_C.gltf",
	"industrial.module_d": "res://assets/kits/kaykit_space_base_bits/basemodule_D.gltf",
	"industrial.module_e": "res://assets/kits/kaykit_space_base_bits/basemodule_E.gltf",
	"industrial.garage": "res://assets/kits/kaykit_space_base_bits/basemodule_garage.gltf",
	"industrial.cargo_a": "res://assets/kits/kaykit_space_base_bits/cargo_A.gltf",
	"industrial.cargo_a_stack": "res://assets/kits/kaykit_space_base_bits/cargo_A_stacked.gltf",
	"industrial.cargo_b": "res://assets/kits/kaykit_space_base_bits/cargo_B.gltf",
	"industrial.cargo_b_stack": "res://assets/kits/kaykit_space_base_bits/cargo_B_stacked.gltf",
	"industrial.depot_a": "res://assets/kits/kaykit_space_base_bits/cargodepot_A.gltf",
	"industrial.depot_b": "res://assets/kits/kaykit_space_base_bits/cargodepot_B.gltf",
	"industrial.depot_c": "res://assets/kits/kaykit_space_base_bits/cargodepot_C.gltf",
	"industrial.containers_a": "res://assets/kits/kaykit_space_base_bits/containers_A.gltf",
	"industrial.containers_b": "res://assets/kits/kaykit_space_base_bits/containers_B.gltf",
	"industrial.containers_c": "res://assets/kits/kaykit_space_base_bits/containers_C.gltf",
	"industrial.containers_d": "res://assets/kits/kaykit_space_base_bits/containers_D.gltf",
	"industrial.lights": "res://assets/kits/kaykit_space_base_bits/lights.gltf",
	"industrial.roof_base": "res://assets/kits/kaykit_space_base_bits/roofmodule_base.gltf",
	"industrial.roof_cargo_a": "res://assets/kits/kaykit_space_base_bits/roofmodule_cargo_A.gltf",
	"industrial.roof_cargo_b": "res://assets/kits/kaykit_space_base_bits/roofmodule_cargo_B.gltf",
	"industrial.roof_cargo_c": "res://assets/kits/kaykit_space_base_bits/roofmodule_cargo_C.gltf",
	"industrial.roof_solar": "res://assets/kits/kaykit_space_base_bits/roofmodule_solarpanels.gltf",
	"industrial.solarpanel": "res://assets/kits/kaykit_space_base_bits/solarpanel.gltf",
	"industrial.structure_low": "res://assets/kits/kaykit_space_base_bits/structure_low.gltf",
	"industrial.structure_tall": "res://assets/kits/kaykit_space_base_bits/structure_tall.gltf",
	"industrial.tunnel_a": "res://assets/kits/kaykit_space_base_bits/tunnel_straight_A.gltf",
	"industrial.tunnel_b": "res://assets/kits/kaykit_space_base_bits/tunnel_straight_B.gltf",
	"vehicle.truck": "res://assets/kits/kaykit_space_base_bits/spacetruck.gltf",
	"vehicle.truck_large": "res://assets/kits/kaykit_space_base_bits/spacetruck_large.gltf",
	"vehicle.trailer": "res://assets/kits/kaykit_space_base_bits/spacetruck_trailer.gltf",
	"interior.barrel_a": "res://assets/kits/kaykit_prototype_bits/Barrel_A.gltf",
	"interior.barrel_b": "res://assets/kits/kaykit_prototype_bits/Barrel_B.gltf",
	"interior.barrel_c": "res://assets/kits/kaykit_prototype_bits/Barrel_C.gltf",
	"interior.box_a": "res://assets/kits/kaykit_prototype_bits/Box_A.gltf",
	"interior.box_b": "res://assets/kits/kaykit_prototype_bits/Box_B.gltf",
	"interior.box_c": "res://assets/kits/kaykit_prototype_bits/Box_C.gltf",
	"interior.pallet_large": "res://assets/kits/kaykit_prototype_bits/Pallet_Large.gltf",
	"interior.pallet_small": "res://assets/kits/kaykit_prototype_bits/Pallet_Small.gltf",
	"interior.door_a": "res://assets/kits/kaykit_prototype_bits/Door_A.gltf",
	"interior.door_b": "res://assets/kits/kaykit_prototype_bits/Door_B.gltf",
	"interior.floor": "res://assets/kits/kaykit_prototype_bits/Floor.gltf",
	"interior.pillar_a": "res://assets/kits/kaykit_prototype_bits/Pillar_A.gltf",
	"interior.pillar_b": "res://assets/kits/kaykit_prototype_bits/Pillar_B.gltf",
	"interior.wall": "res://assets/kits/kaykit_prototype_bits/Wall.gltf",
	"interior.wall_doorway": "res://assets/kits/kaykit_prototype_bits/Wall_Doorway.gltf",
	"interior.wall_half": "res://assets/kits/kaykit_prototype_bits/Wall_Half.gltf",
	"interior.wall_window_closed": "res://assets/kits/kaykit_prototype_bits/Wall_Window_Closed.gltf",
	"interior.wall_window_open": "res://assets/kits/kaykit_prototype_bits/Wall_Window_Open.gltf",
	"interior.table": "res://assets/kits/kaykit_prototype_bits/table_medium.gltf",
	"interior.table_long": "res://assets/kits/kaykit_prototype_bits/table_medium_long.gltf",
	"char.model.rogue": "res://assets/kits/kaykit_adventurers/Rogue.glb",
	"char.model.rogue_hooded": "res://assets/kits/kaykit_adventurers/Rogue_Hooded.glb",
	"char.model.knight": "res://assets/kits/kaykit_adventurers/Knight.glb",
	"char.model.barbarian": "res://assets/kits/kaykit_adventurers/Barbarian.glb",
	"char.model.mage": "res://assets/kits/kaykit_adventurers/Mage.glb",
}

## role -> float, default 1.0. Measured against a 1.8 unit Clay (M0-4 showcase):
## City Builder buildings, roads, base plate and water tower 2.5 (a 2x2 kit tile
## becomes a 5x5 tile footprint); other city props and vehicles 4.0 (streetlight
## 3.8 tall, car 3.8 long); Space Base pieces 2.5 (same kit grid as the city);
## Prototype interiors and characters 0.82 (Clay height, door 2.3, wall 3.3).
const MODEL_SCALE := {
	"building.block_a": 2.5,
	"building.block_b": 2.5,
	"building.block_c": 2.5,
	"building.block_d": 2.5,
	"building.block_e": 2.5,
	"building.block_f": 2.5,
	"building.block_g": 2.5,
	"building.block_h": 2.5,
	"road.straight": 2.5,
	"road.crossing": 2.5,
	"road.corner": 2.5,
	"road.corner_curved": 2.5,
	"road.tsplit": 2.5,
	"road.junction": 2.5,
	"prop.streetlight": 4.0,
	"prop.trafficlight_a": 4.0,
	"prop.trafficlight_b": 4.0,
	"prop.trafficlight_c": 4.0,
	"prop.dumpster": 4.0,
	"prop.hydrant": 4.0,
	"prop.bench": 4.0,
	"prop.trash_a": 4.0,
	"prop.trash_b": 4.0,
	"prop.crate_a": 4.0,
	"prop.crate_b": 4.0,
	"prop.watertower": 2.5,
	"prop.base": 2.5,
	"vehicle.hatchback": 4.0,
	"vehicle.police": 4.0,
	"vehicle.sedan": 4.0,
	"vehicle.wagon": 4.0,
	"vehicle.taxi": 4.0,
	"industrial.module_a": 2.5,
	"industrial.module_b": 2.5,
	"industrial.module_c": 2.5,
	"industrial.module_d": 2.5,
	"industrial.module_e": 2.5,
	"industrial.garage": 2.5,
	"industrial.cargo_a": 2.5,
	"industrial.cargo_a_stack": 2.5,
	"industrial.cargo_b": 2.5,
	"industrial.cargo_b_stack": 2.5,
	"industrial.depot_a": 2.5,
	"industrial.depot_b": 2.5,
	"industrial.depot_c": 2.5,
	"industrial.containers_a": 2.5,
	"industrial.containers_b": 2.5,
	"industrial.containers_c": 2.5,
	"industrial.containers_d": 2.5,
	"industrial.lights": 2.5,
	"industrial.roof_base": 2.5,
	"industrial.roof_cargo_a": 2.5,
	"industrial.roof_cargo_b": 2.5,
	"industrial.roof_cargo_c": 2.5,
	"industrial.roof_solar": 2.5,
	"industrial.solarpanel": 2.5,
	"industrial.structure_low": 2.5,
	"industrial.structure_tall": 2.5,
	"industrial.tunnel_a": 2.5,
	"industrial.tunnel_b": 2.5,
	"vehicle.truck": 4.0,
	"vehicle.truck_large": 4.0,
	"vehicle.trailer": 4.0,
	"interior.barrel_a": 0.82,
	"interior.barrel_b": 0.82,
	"interior.barrel_c": 0.82,
	"interior.box_a": 0.82,
	"interior.box_b": 0.82,
	"interior.box_c": 0.82,
	"interior.pallet_large": 0.82,
	"interior.pallet_small": 0.82,
	"interior.door_a": 0.82,
	"interior.door_b": 0.82,
	"interior.floor": 0.82,
	"interior.pillar_a": 0.82,
	"interior.pillar_b": 0.82,
	"interior.wall": 0.82,
	"interior.wall_doorway": 0.82,
	"interior.wall_half": 0.82,
	"interior.wall_window_closed": 0.82,
	"interior.wall_window_open": 0.82,
	"interior.table": 0.82,
	"interior.table_long": 0.82,
	"char.model.rogue": 0.82,
	"char.model.rogue_hooded": 0.82,
	"char.model.knight": 0.82,
	"char.model.barbarian": 0.82,
	"char.model.mage": 0.82,
}

## role -> float, default 0.0 (kits that face -Z need 180). KayKit faces +Z.
## City buildings: measured in docs/screenshots/kits-building.png, every block has
## its shopfront and awnings on +Z (south, the camera's left face) at yaw 0, and
## a turn of 180 would hide it, so they stay at 0 (M1-3).
const MODEL_YAW_DEG := {
	"building.block_a": 0.0, "building.block_b": 0.0, "building.block_c": 0.0, "building.block_d": 0.0,
	"building.block_e": 0.0, "building.block_f": 0.0, "building.block_g": 0.0, "building.block_h": 0.0,
}

## Layout kind -> model roles to pick from (by hash of the lot position). Kinds
## not listed keep the stand-in (BuildingKit). M1-3.
const BUILDING_KINDS := {
	"shop": ["building.block_a", "building.block_b"],
	"arcade": ["building.block_a", "building.block_e"],
	"brick": ["building.block_c", "building.block_d"],
	"office": ["building.block_e", "building.block_f"],
	"tenement": ["building.block_g", "building.block_h"],
	"precinct": ["building.block_f"], "morgue": ["building.block_e"], "booth": ["building.block_a"],
	"paper_lantern": ["building.block_g"], "feed_booth": ["building.block_b"],
	# M1-4: Helix Plaza, the Stacks, Canal Edge (industrial kit)
	"lab": ["industrial.module_a", "industrial.module_c", "industrial.module_e"],
	"bay": ["industrial.garage"], "dock": ["industrial.depot_a"],
	"warehouse": ["industrial.depot_a", "industrial.depot_b", "industrial.depot_c"],
	"boathouse": ["industrial.garage", "industrial.depot_b"],
	"mission": ["building.block_d"], "outflow": ["industrial.structure_low"],
	"cutter_shop": ["industrial.garage"], "shelter": ["industrial.depot_c"],
	# "container" is code-built (BuildingKit): the kit has no shipping container.
}

## Small street clutter by zone (ZoneDressing); never blocks.
const PROP_SETS := {
	"precinct_row": ["prop.hydrant", "prop.trash_a", "prop.trash_b", "prop.bench", "prop.crate_a"],
	"neon_arcade": ["prop.trash_a", "prop.trash_b", "prop.crate_a", "prop.crate_b", "prop.dumpster", "prop.bench"],
	"helix_plaza": ["prop.bench", "industrial.lights"],
	"the_stacks": ["prop.crate_a", "prop.crate_b", "interior.barrel_a", "interior.barrel_b", "interior.pallet_small"],
	"canal_edge": ["prop.crate_a", "interior.barrel_c", "interior.pallet_small", "prop.bench", "prop.trash_a"],
}

const TEXTURES := {}        # "tex.puddle_mask" -> path

## The KayKit Adventurers clips this game uses: logical name -> clip in the file.
const ADVENTURER_CLIPS := {
	"idle": "Idle", "walk": "Walking_A", "run": "Running_A", "dash": "Dodge_Forward",
	"shoot": "1H_Ranged_Shoot", "aim": "1H_Ranged_Aiming", "shoot_heavy": "2H_Ranged_Shoot",
	"slash": "1H_Melee_Attack_Slice_Horizontal", "smash": "2H_Melee_Attack_Chop",
	"punch": "Unarmed_Melee_Attack_Punch_A", "cast": "Spellcast_Shoot",
	"hurt": "Hit_A", "die": "Death_A", "dead": "Death_A_Pose",
	"interact": "Interact", "sit": "Sit_Chair_Idle", "lie": "Lie_Idle",
}

## role -> {logical_name -> animation name in the file}
const ANIMATIONS := {
	"char.model.rogue": ADVENTURER_CLIPS,
	"char.model.rogue_hooded": ADVENTURER_CLIPS,
	"char.model.knight": ADVENTURER_CLIPS,
	"char.model.barbarian": ADVENTURER_CLIPS,
	"char.model.mage": ADVENTURER_CLIPS,
}

## Gameplay characters (M1-6): a kit body from MODELS, recoloured and given
## code-built accessories (CharacterKit.ACCESSORIES) so the role reads from the
## silhouette. "scale" replaces MODEL_SCALE for the body; "tint" and "ring" are
## Palette names; "anims" maps the view's keys (ActorView picks) to logical clip
## names in ANIMATIONS. The Drifter is not here: it stays a PrimitiveKit column.
const CHARACTERS := {
	"char.clay": {
		"model": "char.model.rogue", "scale": 0.82, "tint": "COAT_LIGHT",
		"accessories": ["hat_fedora", "coat_tails", "visor_cyan", "pulse_gun", "katana", "deck_cyan"],
		"ring": "CYAN",
		"anims": {"idle": "idle", "move": "run", "dash": "dash", "pulse": "shoot",
			"katana": "slash", "cyberdeck": "cast", "hurt": "hurt", "down": "die"},
	},
	"char.bruiser": {
		"model": "char.model.barbarian", "scale": 1.05, "tint": "ROLE_BRUISER",
		"accessories": ["shoulder_plates", "gauntlets_red"],
		"ring": "RED",
		"anims": {"idle": "idle", "move": "walk", "windup": "smash", "attack": "smash",
			"recover": "idle", "stagger": "hurt", "down": "die"},
	},
	"char.sniper": {
		"model": "char.model.mage", "scale": 0.9, "tint": "ROLE_SNIPER",
		"accessories": ["long_rifle", "scope_yellow"],
		"ring": "YELLOW",
		"anims": {"idle": "idle", "move": "walk", "windup": "aim", "attack": "shoot_heavy",
			"recover": "idle", "stagger": "hurt", "down": "die"},
	},
	"char.swarm": {
		"model": "char.model.rogue_hooded", "scale": 0.55, "tint": "ROLE_SWARM",
		"accessories": ["claws_magenta"],
		"ring": "MAGENTA",
		"anims": {"idle": "idle", "move": "run", "windup": "punch", "attack": "punch",
			"recover": "idle", "stagger": "hurt", "down": "die"},
	},
	"char.hacker": {
		"model": "char.model.mage", "scale": 0.82, "tint": "ROLE_HACKER",
		"accessories": ["deck_cyan", "visor_cyan", "antenna"],
		"ring": "CYAN_DIM",
		"anims": {"idle": "idle", "move": "walk", "windup": "cast", "attack": "cast",
			"recover": "idle", "stagger": "hurt", "down": "die"},
	},
	"char.stalker": {
		"model": "char.model.rogue_hooded", "scale": 0.92, "tint": "ROLE_STALKER",
		"accessories": ["twin_blades", "eyes_magenta"],
		"ring": "MAGENTA",
		"anims": {"idle": "idle", "move": "run", "windup": "slash", "attack": "slash",
			"recover": "idle", "stagger": "hurt", "down": "die"},
	},
	# People Clay talks to (M2-4, PeopleView.ROLES). No ring, bar or telegraph:
	# CharacterKit leaves them off a char.npc_ role so nobody reads as an enemy.
	"char.npc_coat": {
		"model": "char.model.rogue", "scale": 0.82, "tint": "NPC_COAT",
		"accessories": [], "ring": "", "anims": {"idle": "idle"},
	},
	"char.npc_suit": {
		"model": "char.model.mage", "scale": 0.82, "tint": "NPC_SUIT",
		"accessories": [], "ring": "", "anims": {"idle": "idle"},
	},
	"char.npc_uniform": {
		"model": "char.model.knight", "scale": 0.82, "tint": "NPC_UNIFORM",
		"accessories": [], "ring": "", "anims": {"idle": "idle"},
	},
}

## Sound files (M4-3). A role is a file here or a recipe in SoundSynth.RECIPES, never both.
const AUDIO := {
	"sfx.pulse_fire": "res://assets/kits/kenney_starter_kit_fps/blaster_repeater.ogg",
	"sfx.enemy_shot": "res://assets/kits/kenney_starter_kit_fps/blaster.ogg",
	"sfx.enemy_windup": "res://assets/kits/kenney_starter_kit_fps/enemy_attack.ogg",
	"sfx.hit_pulse": "res://assets/kits/kenney_starter_kit_fps/enemy_hurt.ogg",
	"sfx.enemy_down": "res://assets/kits/kenney_starter_kit_fps/enemy_destroy.ogg",
	"sfx.dash_a": "res://assets/kits/kenney_starter_kit_fps/jump_a.ogg",
	"sfx.dash_b": "res://assets/kits/kenney_starter_kit_fps/jump_b.ogg",
	"sfx.dash_c": "res://assets/kits/kenney_starter_kit_fps/jump_c.ogg",
	"sfx.shot_wall": "res://assets/kits/kenney_starter_kit_fps/land.ogg",
	"sfx.weapon_swap": "res://assets/kits/kenney_starter_kit_fps/weapon_change.ogg",
	"sfx.pickup_collect": "res://assets/kits/kenney_starter_kit_platformer/coin.ogg",
	"sfx.pickup_drop_a": "res://assets/kits/kenney_starter_kit_city_builder/placement-a.ogg",
	"sfx.pickup_drop_b": "res://assets/kits/kenney_starter_kit_city_builder/placement-b.ogg",
	"sfx.pickup_drop_c": "res://assets/kits/kenney_starter_kit_city_builder/placement-c.ogg",
	"sfx.pickup_drop_d": "res://assets/kits/kenney_starter_kit_city_builder/placement-d.ogg",
}

## Restyle per role category (MaterialLibrary.STYLES).
const STYLE_BY_CATEGORY := {
	"building": "city_night", "road": "city_night", "prop": "city_night", "vehicle": "city_night",
	"industrial": "industrial", "interior": "interior", "char": "character",
}

static var _warned := {}


static func _table(kind: String) -> Dictionary:
	match kind:
		"model":
			return MODELS
		"texture":
			return TEXTURES
		"animation":
			return ANIMATIONS
		"audio":
			return AUDIO
	return {}


static func has(kind: String, role: String) -> bool:
	return _table(kind).has(role)


## "" if absent, no error. For "animation" there is no single path: returns "".
static func path(kind: String, role: String) -> String:
	if kind == "animation":
		return ""
	return String(_table(kind).get(role, ""))


## Sorted role names for a kind; empty for an unknown kind.
static func roles(kind: String) -> Array:
	var r: Array = _table(kind).keys()
	r.sort()
	return r


## The node for a role: the table's model wrapped to the actor contract, else
## the PrimitiveKit stand-in, else null (warned once per role).
static func spawn(role: String) -> Node3D:
	if MODELS.has(role):
		var scene = load(String(MODELS[role]))
		if scene is PackedScene:
			return _wrap(role, scene.instantiate())
		_warn(role, "model failed to load, using the primitive stand-in")
	var prim := PrimitiveKit.build(role)
	if prim == null:
		_warn(role, "no model and no primitive for this role")
	return prim


## The stream for an audio role, or null (warned once per role, like spawn()).
static func stream(role: String) -> AudioStream:
	if not AUDIO.has(role):
		_warn(role, "no audio file for this role")
		return null
	var res = load(String(AUDIO[role]))
	if res is AudioStream:
		return res
	_warn(role, "audio failed to load")
	return null


## The palette style a role's category is restyled with ("" if none).
static func style_of(role: String) -> String:
	return String(STYLE_BY_CATEGORY.get(role.get_slice(".", 0), ""))


## "" if absent.
static func animation(role: String, logical: String) -> String:
	return String(ANIMATIONS.get(role, {}).get(logical, ""))


## root Node3D -> Body Node3D -> model (scaled and turned). Character roles get
## an empty flash_materials list; M1-6 fills the rest of the actor contract.
static func _wrap(role: String, model: Node) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	if model is Node3D:
		var s := float(MODEL_SCALE.get(role, 1.0))
		model.scale = Vector3(s, s, s)
		model.rotation_degrees.y = float(MODEL_YAW_DEG.get(role, 0.0))
	body.add_child(model)
	var style: String = STYLE_BY_CATEGORY.get(role.get_slice(".", 0), "")
	if style != "" and model is Node3D:
		MaterialLibrary.restyle(model, style)
	root.set_meta("flash_materials", [])
	return root


static func _warn(role: String, msg: String) -> void:
	if _warned.has(role):
		return
	_warned[role] = true
	push_warning("AssetTable: %s: %s" % [role, msg])

class_name Palette
extends RefCounted
## Style-guide colours (assets/STYLE_GUIDE.md). Use these, not ad-hoc hexes.

const BG := Color("#071019")
const CYAN := Color("#3ee8ff")
const MAGENTA := Color("#ff4fd8")
const GREEN := Color("#65ff9a")
const RED := Color("#ff536f")
const YELLOW := Color("#ffd45c")
const ASPHALT := Color("#14161f")
const CURB := Color("#2a2d3a")
const FACADE := Color("#262338")
const FACADE_ROOF := Color("#37334f")
const COAT := Color("#2c3a5e")
const SKIN := Color("#c9a07c")
const POLE := Color("#3a3f52")
const HAT := Color("#15151c")
const AMBIENT := Color("#1c2747")
const FOG := Color("#0e1830")
const MOON := Color("#7f95d6")
const KEY_LIGHT := Color("#ffe6c8")
const LAMP := Color("#bff4ff")
const LAMP_LIGHT := Color("#8fe9ff")
const BRUISER_HULL := Color("#3b1b27")
const SNIPER_HULL := Color("#2c2a1c")
const SWARM_SHELL := Color("#25142c")
const BAR_BACK := Color("#111111")
# Characters (M1-6): body tints are muted; the saturated role colour is only on
# emissive accessories and the ground ring.
const COAT_LIGHT := Color("#616b86")  # COAT lightened 0.25, Clay's coat
const ROLE_BRUISER := Color("#b0606a")
const ROLE_SNIPER := Color("#b9a76a")
const ROLE_SWARM := Color("#a45a9a")
const ROLE_HACKER := Color("#5a9aa8")
const ROLE_STALKER := Color("#4a4266")
const CYAN_DIM := Color("#2ba2b3")  # CYAN darkened 0.3, the Hacker's ring
# People Clay talks to (M2-4): muted, no role colour, so nobody reads as an enemy.
const NPC_COAT := Color("#7a6a58")
const NPC_SUIT := Color("#8a93a6")
const NPC_UNIFORM := Color("#4f6a7a")
# Kit tints (multiplied over the KayKit atlases by MaterialLibrary.restyle).
const KIT_CITY := Color("#7c84ad")
const KIT_INDUSTRIAL := Color("#76808f")
const KIT_INTERIOR := Color("#8a8798")
const KIT_CHARACTER := Color("#d8d8e6")
const KIT_HELIX := Color("#c9d6e6")  # Helix Plaza only: white glass against everyone else's brick
# Region (M1-1): canal water, container stacks, and each zone's lighting mood.
const WATER := Color("#06141f")
const PLAZA_STONE := Color("#1b212e")  # Helix Plaza paving: paler and smoother than asphalt (M1-5)
const CONTAINER_RUST := Color("#5a2f2a")
const CONTAINER_TEAL := Color("#1f4a4f")
const CONTAINER_OCHRE := Color("#6a5524")
const CONTAINER_SLATE := Color("#343a4a")
const MOOD_ROW_AMBIENT := Color("#2a2233")
const MOOD_ROW_FOG := Color("#1a1420")
const MOOD_ROW_LAMP := Color("#ffb561")
const MOOD_HELIX_AMBIENT := Color("#34445f")  # M4-5: lifted; the plaza read darker than the Row
const MOOD_HELIX_FOG := Color("#141d2c")
const MOOD_HELIX_LAMP := Color("#e6f2ff")
const MOOD_ARCADE_AMBIENT := Color("#2a1f4a")
const MOOD_ARCADE_FOG := Color("#1a1033")
const MOOD_ARCADE_LAMP := Color("#ff9be8")
const MOOD_STACKS_AMBIENT := Color("#463c27")  # M4-5: lifted; the yard floor was lost between lamps
const MOOD_STACKS_FOG := Color("#1c170c")
const MOOD_STACKS_LAMP := Color("#ffc24a")
const MOOD_CANAL_AMBIENT := Color("#13233a")
const MOOD_CANAL_FOG := Color("#08121f")
const MOOD_CANAL_LAMP := Color("#7fd8ff")
# Interiors (M1-9): the precinct's warm, tired ground floor.
const MOOD_OFFICE_AMBIENT := Color("#3a3026")
const MOOD_OFFICE_FOG := Color("#1a1410")
const MOOD_OFFICE_LAMP := Color("#ffd9a0")
const OFFICE_WOOD := Color("#5a4632")
# Sublevel Seven and the Aperture Warden (M3-9).
const MOOD_SUBLEVEL_AMBIENT := Color("#1c2230")
const MOOD_SUBLEVEL_FOG := Color("#0c1018")
const MOOD_SUBLEVEL_LAMP := Color("#bcd4ff")
## The Paper Lantern (M3-10): warm paper-lantern orange against the Arcade's cyan and magenta.
const MOOD_LANTERN_AMBIENT := Color("#2a1418")
const MOOD_LANTERN_FOG := Color("#3a1a22")
const MOOD_LANTERN_LAMP := Color("#ff9a4a")
const WARDEN_RING := Color("#cfe4ff")
const WARDEN_CORE := Color("#7a3cff")
const PYLON_GLOW := Color("#ff9a3c")
const PYLON_SHIELD := Color("#7ff0ff")
# Weather (M1-7): alpha is applied by the effect (rain 0.35, steam 0.22).
const RAIN := Color("#8fb4d8")
const STEAM := Color("#9fb0c8")
# Pickups (M1-15): the health bar's red, lightened.
const HEALTH := Color("#ff8fa6")
# Story panels (M2-5, CasePanel): the pause menu's row colour on a night-blue back.
const PANEL_BACK := Color("#0a1422")  # drawn at 88% alpha
const PANEL_EDGE := Color("#2ba2b3")  # CYAN_DIM
const PANEL_TEXT := Color("#cfe9ff")
const PANEL_DIM := Color("#7f8aa8")
# Story-mode hints (M2-11): a soft amber ring, none of the health, telegraph,
# evidence or stamina colours.
const HINT := Color("#f2a65a")
# M3-5: a quest's fetch point (the evidence marker in this colour): gold, so it
# never reads as a clue (the evidence marker is GREEN).
const QUEST := Color("#ffc93c")

# Building look pass (M1-16): wall tints multiplied over the kit atlases, the
# colours of code-built facade clutter, and lit windows.
const WALL_RUST := Color("#b98470")
const WALL_OCHRE := Color("#ada174")
const WALL_SLATE := Color("#8f9bb0")
const WALL_PLUM := Color("#9a78a6")
const WALL_TEAL := Color("#6f9fa0")
const WALL_OLIVE := Color("#8d9474")
const WALL_HELIX_BLUE := Color("#a9c4e0")
const METAL_DARK := Color("#2b2f3d")
const METAL_RUST := Color("#5c3d30")
const METAL_PALE := Color("#6c7488")
const AWNING_RED := Color("#8f3345")
const AWNING_TEAL := Color("#2c6f76")
const AWNING_MUSTARD := Color("#9c7c2e")
const AWNING_CANVAS := Color("#a9a493")
const SOLAR := Color("#172a52")
const WINDOW_WARM := Color("#ffc27a")
const WINDOW_COOL := Color("#9ee6ff")
# City looks (M3-15): the air of an afraid, hopeful or fallen zone (CityData.LOOKS names them).
const LOOK_AFRAID := Color("#6d8fc7")   # a pale steel blue
const LOOK_HOPEFUL := Color("#ffc98a")  # lamp amber
const LOOK_FALLEN := Color("#56607a")   # grey slate

const SIGNS := {
	"magenta": MAGENTA,
	"cyan": CYAN,
	"green": GREEN,
	"yellow": YELLOW,
}

## Every constant above by name, for data that names a colour (MaterialLibrary.DEFS).
const BY_NAME := {
	"BG": BG, "CYAN": CYAN, "MAGENTA": MAGENTA, "GREEN": GREEN, "RED": RED, "YELLOW": YELLOW,
	"ASPHALT": ASPHALT, "CURB": CURB, "FACADE": FACADE, "FACADE_ROOF": FACADE_ROOF,
	"COAT": COAT, "SKIN": SKIN, "POLE": POLE, "HAT": HAT, "AMBIENT": AMBIENT, "FOG": FOG,
	"MOON": MOON, "KEY_LIGHT": KEY_LIGHT, "LAMP": LAMP, "LAMP_LIGHT": LAMP_LIGHT,
	"BRUISER_HULL": BRUISER_HULL, "SNIPER_HULL": SNIPER_HULL, "SWARM_SHELL": SWARM_SHELL,
	"BAR_BACK": BAR_BACK, "COAT_LIGHT": COAT_LIGHT, "ROLE_BRUISER": ROLE_BRUISER, "ROLE_SNIPER": ROLE_SNIPER,
	"ROLE_SWARM": ROLE_SWARM, "ROLE_HACKER": ROLE_HACKER, "ROLE_STALKER": ROLE_STALKER, "CYAN_DIM": CYAN_DIM,
	"NPC_COAT": NPC_COAT, "NPC_SUIT": NPC_SUIT, "NPC_UNIFORM": NPC_UNIFORM,
	"KIT_CITY": KIT_CITY, "KIT_INDUSTRIAL": KIT_INDUSTRIAL,
	"KIT_INTERIOR": KIT_INTERIOR, "KIT_CHARACTER": KIT_CHARACTER, "KIT_HELIX": KIT_HELIX,
	"WATER": WATER, "PLAZA_STONE": PLAZA_STONE, "CONTAINER_RUST": CONTAINER_RUST, "CONTAINER_TEAL": CONTAINER_TEAL, "CONTAINER_OCHRE": CONTAINER_OCHRE, "CONTAINER_SLATE": CONTAINER_SLATE,
	"MOOD_ROW_AMBIENT": MOOD_ROW_AMBIENT, "MOOD_ROW_FOG": MOOD_ROW_FOG, "MOOD_ROW_LAMP": MOOD_ROW_LAMP,
	"MOOD_HELIX_AMBIENT": MOOD_HELIX_AMBIENT, "MOOD_HELIX_FOG": MOOD_HELIX_FOG, "MOOD_HELIX_LAMP": MOOD_HELIX_LAMP,
	"MOOD_ARCADE_AMBIENT": MOOD_ARCADE_AMBIENT, "MOOD_ARCADE_FOG": MOOD_ARCADE_FOG, "MOOD_ARCADE_LAMP": MOOD_ARCADE_LAMP,
	"MOOD_STACKS_AMBIENT": MOOD_STACKS_AMBIENT, "MOOD_STACKS_FOG": MOOD_STACKS_FOG, "MOOD_STACKS_LAMP": MOOD_STACKS_LAMP,
	"MOOD_CANAL_AMBIENT": MOOD_CANAL_AMBIENT, "MOOD_CANAL_FOG": MOOD_CANAL_FOG, "MOOD_CANAL_LAMP": MOOD_CANAL_LAMP,
	"MOOD_OFFICE_AMBIENT": MOOD_OFFICE_AMBIENT, "MOOD_OFFICE_FOG": MOOD_OFFICE_FOG, "MOOD_OFFICE_LAMP": MOOD_OFFICE_LAMP,
	"OFFICE_WOOD": OFFICE_WOOD,
	"MOOD_SUBLEVEL_AMBIENT": MOOD_SUBLEVEL_AMBIENT, "MOOD_SUBLEVEL_FOG": MOOD_SUBLEVEL_FOG, "MOOD_SUBLEVEL_LAMP": MOOD_SUBLEVEL_LAMP,
	"MOOD_LANTERN_AMBIENT": MOOD_LANTERN_AMBIENT, "MOOD_LANTERN_FOG": MOOD_LANTERN_FOG, "MOOD_LANTERN_LAMP": MOOD_LANTERN_LAMP,
	"WARDEN_RING": WARDEN_RING, "WARDEN_CORE": WARDEN_CORE, "PYLON_GLOW": PYLON_GLOW, "PYLON_SHIELD": PYLON_SHIELD,
	"RAIN": RAIN, "STEAM": STEAM, "HEALTH": HEALTH,
	"PANEL_BACK": PANEL_BACK, "PANEL_EDGE": PANEL_EDGE, "PANEL_TEXT": PANEL_TEXT, "PANEL_DIM": PANEL_DIM, "HINT": HINT, "QUEST": QUEST,
	"WALL_RUST": WALL_RUST, "WALL_OCHRE": WALL_OCHRE, "WALL_SLATE": WALL_SLATE, "WALL_PLUM": WALL_PLUM,
	"WALL_TEAL": WALL_TEAL, "WALL_OLIVE": WALL_OLIVE, "WALL_HELIX_BLUE": WALL_HELIX_BLUE,
	"METAL_DARK": METAL_DARK, "METAL_RUST": METAL_RUST, "METAL_PALE": METAL_PALE,
	"AWNING_RED": AWNING_RED, "AWNING_TEAL": AWNING_TEAL, "AWNING_MUSTARD": AWNING_MUSTARD, "AWNING_CANVAS": AWNING_CANVAS,
	"SOLAR": SOLAR, "WINDOW_WARM": WINDOW_WARM, "WINDOW_COOL": WINDOW_COOL,
	"LOOK_AFRAID": LOOK_AFRAID, "LOOK_HOPEFUL": LOOK_HOPEFUL, "LOOK_FALLEN": LOOK_FALLEN,
}


static func get_color(name: String) -> Color:
	if BY_NAME.has(name):
		return BY_NAME[name]
	push_warning("Palette: unknown colour '%s'" % name)
	return Color.MAGENTA

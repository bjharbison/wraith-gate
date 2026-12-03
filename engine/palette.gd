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
# Kit tints (multiplied over the KayKit atlases by MaterialLibrary.restyle).
const KIT_CITY := Color("#7c84ad")
const KIT_INDUSTRIAL := Color("#76808f")
const KIT_INTERIOR := Color("#8a8798")
const KIT_CHARACTER := Color("#d8d8e6")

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
	"BAR_BACK": BAR_BACK, "KIT_CITY": KIT_CITY, "KIT_INDUSTRIAL": KIT_INDUSTRIAL,
	"KIT_INTERIOR": KIT_INTERIOR, "KIT_CHARACTER": KIT_CHARACTER,
}


static func get_color(name: String) -> Color:
	if BY_NAME.has(name):
		return BY_NAME[name]
	push_warning("Palette: unknown colour '%s'" % name)
	return Color.MAGENTA

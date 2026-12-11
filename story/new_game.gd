class_name NewGame
extends RefCounted
## New Game choices (M3-6, spec docs/specs/M3-6.md): New Case seeds a player
## can set with a pad ("EMBER-QUAY-41"), their labels, and the pre-check that
## a seed has a playable case. Pure: no autoload, no vectors, no RNG object.
## The only clock reading is the integer main hands to seed_from, and it only
## picks which seed to offer.

## A New Case seed is "<FIRST>-<SECOND>-<NN>": 32 x 32 x 100 = 102,400 seeds.
## Invented words; none is a cast name, a place id or the canon seed's "HELIX".
## The same lists are in docs/story/BIBLE.md section 2 (a static check holds them in step).
const FIRST := ["AMBER", "ASH", "BRASS", "BRINE", "CHROME", "CINDER", "COBALT", "DUSK",
	"EMBER", "FERRO", "GLASS", "HALO", "INK", "JADE", "KILN", "LUMEN",
	"MIST", "NEON", "ONYX", "PALE", "QUARTZ", "RUST", "SABLE", "SLATE",
	"STATIC", "TIN", "UMBER", "VAPOR", "WIRE", "XENON", "YARROW", "ZINC"]
const SECOND := ["ALLEY", "ARCADE", "BASIN", "BRIDGE", "CANAL", "CULVERT", "DEPOT", "DOCK",
	"EAVES", "FERRY", "FLUE", "GANTRY", "GUTTER", "HARBOR", "HATCH", "IRON",
	"JETTY", "KERB", "LANTERN", "MARKET", "NICHE", "ORBIT", "PIER", "QUAY",
	"RELAY", "SIGNAL", "TOWER", "UNDER", "VAULT", "WHARF", "YARD", "ZENITH"]
const NUMBERS := 100
const SLOTS := ["first", "second", "number"]


## {"first": int, "second": int, "number": int} -> "EMBER-QUAY-41". Indices wrap (posmod).
static func seed_text(parts: Dictionary) -> String:
	return "%s-%s-%02d" % [FIRST[posmod(int(parts.get("first", 0)), FIRST.size())],
		SECOND[posmod(int(parts.get("second", 0)), SECOND.size())],
		posmod(int(parts.get("number", 0)), NUMBERS)]


## The inverse; {} when the text is not a seed of this shape.
static func parse(seed: String) -> Dictionary:
	var bits := seed.split("-")
	if bits.size() != 3:
		return {}
	var f := FIRST.find(bits[0])
	var s := SECOND.find(bits[1])
	var n: String = bits[2]
	if f < 0 or s < 0 or n.length() != 2 or not n.is_valid_int():
		return {}
	var num := n.to_int()
	if num < 0 or num >= NUMBERS:
		return {}
	return {"first": f, "second": s, "number": num}


## A seed from any integer (the title hands in a clock reading): no hash, no RNG.
static func seed_from(n: int) -> String:
	return seed_text({"first": posmod(n, FIRST.size()), "second": posmod(n / FIRST.size(), SECOND.size()),
		"number": posmod(n / (FIRST.size() * SECOND.size()), NUMBERS)})


## parts with one slot moved by dir (-1 / +1), wrapping. slot: "first", "second", "number".
static func step(parts: Dictionary, slot: String, dir: int) -> Dictionary:
	var out := {"first": int(parts.get("first", 0)), "second": int(parts.get("second", 0)),
		"number": int(parts.get("number", 0))}
	var size := {"first": FIRST.size(), "second": SECOND.size(), "number": NUMBERS}
	if out.has(slot):
		out[slot] = posmod(int(out[slot]) + (1 if dir >= 0 else -1), int(size[slot]))
	return out


## Can this seed be played as a New Case? Runs the generator the game will run
## (it validates and re-rolls on sub-seeds) and returns its "ok". Never true
## for the canon seed, nor with a cast file that has no core or canon block.
static func playable(seed: String, cast: Dictionary, site_counts: Dictionary) -> bool:
	if not cast.has("core") or not cast.has("canon"):
		return false
	if seed == canon_seed(cast) or seed == "":
		return false
	var case := CaseGenerator.generate(seed, cast, site_counts, {"mode": "new"})
	return bool(case.get("ok", false))


## The cast file's canon seed ("" without one).
static func canon_seed(cast: Dictionary) -> String:
	var c = cast.get("canon", {})
	return String(c.get("seed", "")) if c is Dictionary else ""


## "Canon Case" for the canon seed, else "New Case  EMBER-QUAY-41" (two spaces).
static func case_label(seed: String, cast: Dictionary) -> String:
	return "Canon Case" if mode_for(seed, cast) == "canon" else "New Case  %s" % seed


## The save's "mode": "canon" for the canon seed, else "new".
static func mode_for(seed: String, cast: Dictionary) -> String:
	var c := canon_seed(cast)
	return "canon" if c != "" and seed == c else "new"

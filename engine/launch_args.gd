class_name LaunchArgs
extends RefCounted
## Command-line arguments (after `--`) and what a plain launch plays. Kept out
## of main.gd so headless tests can ask it without a scene or autoloads.

## The generation a new game is made with (M1-8: the Downtown region).
## StoryDirector.GENERATION_VERSION_STABLE stays 1, so headless callers and old
## tests keep their default; the story generator proper arrives in M2-1.
const NEW_GAME_VERSION := 2
## Fixtures framed on the slice street: they pin generation 1.
const SLICE_FIXTURES := ["combat", "evidence", "lowhp", "occlusion", "demo", "pause", "kits", "fx", "cast", "sprint", "pickups", "hack", "levelup", "sheet", "roles2", "settings"]


## "--key=value" -> {key: "value"}, "--flag" -> {flag: true}.
static func parse(user_args: PackedStringArray) -> Dictionary:
	var out := {}
	for a in user_args:
		var s := String(a).trim_prefix("--")
		var parts := s.split("=", true, 1)
		out[parts[0]] = parts[1] if parts.size() > 1 else true
	return out


## The generation for a launch with no --gen: 1 for a slice fixture or a
## --capture (the demo pilot drives the slice street), else NEW_GAME_VERSION.
static func default_version(args: Dictionary) -> int:
	if args.has("capture"):
		return 1
	var fixture := String(args.get("fixture", "")) if typeof(args.get("fixture", "")) == TYPE_STRING else ""
	if SLICE_FIXTURES.has(fixture.get_slice(":", 0)):
		return 1
	return NEW_GAME_VERSION


## --gen=N wins; otherwise default_version().
static func version_for(args: Dictionary) -> int:
	if args.has("gen") and String(args["gen"]).is_valid_int():
		return String(args["gen"]).to_int()
	return default_version(args)


## A run follows the story's gates unless it asks for the whole map (M2-8): any
## --fixture, --beat=N, --replay (BotRunner reads "gated" from the replay's own
## header), --perf, or --bot without --bot-case turn gating off; --bot --bot-case
## (M2-9) plays gated.
static func story_gated(args: Dictionary) -> bool:
	for key in ["fixture", "beat", "replay", "perf"]:
		if args.has(key):
			return false
	if args.has("bot") and not args.has("bot-case"):
		return false
	return true


## Arguments that ask for something other than the title screen (M3-6).
## "bot-sweep" is not in the spec's list; a sweep is a bot run too (M3-6 as built).
const NOT_TITLE := ["fixture", "screenshot", "capture", "perf", "bot", "bot-sweep", "replay", "seed", "load", "gen", "beat"]


## A launch shows the title screen only when it asks for nothing else: none of
## fixture, screenshot, capture, perf, bot, replay, seed, load, gen, beat
## (M3-6). --fixture=title[:step] shows it on purpose (main handles that as a
## fixture), so every fixture, bot run, replay and test keeps starting in the world.
static func wants_title(args: Dictionary) -> bool:
	for key in NOT_TITLE:
		if args.has(key):
			return false
	return true


## Arguments that turn checkpoints off (M4-15): a run nobody is playing, or one
## that starts from a made-up state.
const NO_CHECKPOINTS := ["fixture", "screenshot", "capture", "perf", "bot", "bot-sweep", "replay", "screenshot-title"]


## True when a launch with these arguments may write the checkpoint file.
static func checkpoints(args: Dictionary) -> bool:
	for key in NO_CHECKPOINTS:
		if args.has(key):
			return false
	return true


## --beat=N as a Region beat: "all" (or anything not a number) is Region.OPEN_ALL.
static func beat_arg(args: Dictionary) -> int:
	var v := String(args.get("beat", "all")) if typeof(args.get("beat", "all")) == TYPE_STRING else "all"
	return v.to_int() if v.is_valid_int() else Region.OPEN_ALL


## --bot-quests (M3-13) counts only with --bot-sweep, or with --bot and
## --bot-case, and never with --replay (the replay's header decides).
static func bot_quests(args: Dictionary) -> bool:
	if not args.has("bot-quests") or args.has("replay"):
		return false
	return args.has("bot-sweep") or (args.has("bot") and args.has("bot-case"))


## "" when --bot-quests is absent or valid; else why not.
static func bot_quests_error(args: Dictionary) -> String:
	if not args.has("bot-quests") or args.has("replay") or bot_quests(args):
		return ""
	return "--bot-quests needs --bot-case or --bot-sweep"


## --screenshot-title=PATH (M4-4): a plain launch photographed at its title. Not
## in NOT_TITLE on purpose: the point is that the launch stays plain.
const TITLE_SHOT_FRAMES := 90  # as a --screenshot run renders


## The path of --screenshot-title=PATH when the launch is otherwise plain
## (wants_title) and PATH is a non-empty string; else "".
static func title_shot(args: Dictionary) -> String:
	var path = args.get("screenshot-title", "")
	if typeof(path) != TYPE_STRING or not wants_title(args):
		return ""
	return path


## "" when --screenshot-title is absent or usable; else why not.
static func title_shot_error(args: Dictionary) -> String:
	if not args.has("screenshot-title") or title_shot(args) != "":
		return ""
	return "--screenshot-title needs a path and a plain launch"


## --window=WxH (M4-18) bounds: a side outside these gives no size.
const WINDOW_MIN := Vector2i(640, 360)
const WINDOW_MAX := Vector2i(7680, 4320)


## --window=WxH (M4-18): the window's size in pixels for this run only, not saved.
## Vector2i.ZERO when the argument is absent, is not "<int>x<int>" (lower-case x),
## or either side is outside WINDOW_MIN..WINDOW_MAX. Not in NOT_TITLE or
## NO_CHECKPOINTS: --window alone is still a plain launch.
static func window_size(args: Dictionary) -> Vector2i:
	var v = args.get("window", "")
	if typeof(v) != TYPE_STRING:
		return Vector2i.ZERO
	var parts := String(v).split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return Vector2i.ZERO
	var size := Vector2i(parts[0].to_int(), parts[1].to_int())
	if size.x < WINDOW_MIN.x or size.y < WINDOW_MIN.y or size.x > WINDOW_MAX.x or size.y > WINDOW_MAX.y:
		return Vector2i.ZERO
	return size

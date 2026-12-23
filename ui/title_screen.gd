class_name TitleScreen
extends CasePanel
## The title screen on a plain launch (M3-6, spec docs/specs/M3-6.md 3.3):
## Continue the saved case, start the Canon Case, or start a New Case on a
## seed the game offers or the player sets with the pad; Settings, Credits (M4-16)
## and Quit. The game's version stands small in the corner. A CasePanel, so it
## fits any text size and shows pad or keyboard hints. It holds no game state:
## it emits what was chosen, and asks the generator only "is this playable"
## (through the check Callable main passes in).

signal continue_requested
signal canon_requested
signal new_case_requested(seed: String)
signal quit_requested
signal settings_requested  # M4-2: main opens the Settings page over the title
signal credits_requested   # M4-16: main opens the credits over the title

const TITLE := "WRAITH GATE"
const ROOT_BODY := "Vesper Bay, 02:40. A scientist is dead and everybody has a story."
const NEW_TITLE := "New Case"
const NEW_BODY := "Same city, same night, same people. A different one of them did it."
const REFUSED_BODY := "That seed has no case in it. Roll another."
const SEED_TITLE := "Set the seed"
const SEED_BODY := "Left and Right change a part. Give the seed to a friend and they get the same case."
const CONFIRM_TITLE := "Start over?"
const CONFIRM_BODY := "Your saved case stays on file until you save this one."
## How far "Roll another" moves through the 102,400 seeds: a prime stride, so
## the next offer differs in every part, not only the number.
const ROLL_STRIDE := 7919
const ROLL_TRIES := 100
const VERSION_SIZE := CasePanel.FOOTER_SIZE   # M4-16: the version line at text scale 1

var mode := "root"      # "root", "new", "seed", "confirm"
var parts := {}         # the New Case seed on offer

var _save := {}
var _check: Callable
var _text_scale := 1.0
var _refused := false    # "new" shows the refusal line
var _pending := ""       # what confirm's Start emits: "canon" or "new"
var _confirm_from := ""  # the mode confirm returns to
var _before_edit := {}   # the parts as they were when "seed" opened
var _version: Label      # M4-16: a child of the screen, so hide_panel hides it


func _init() -> void:
	super()
	_version = _label(self, VERSION_SIZE, Palette.PANEL_DIM)
	_version.text = GameVersion.label()
	_version.set_anchors_preset(Control.PRESET_CENTER)


## save_info: {} when there is no save, else {"label": String} (NewGame.case_label of the save's seed).
## offer: the seed to show first. check: Callable(seed) -> bool, NewGame.playable bound to cast and site counts.
func open(save_info: Dictionary, offer: String, check: Callable, text_scale: float = 1.0) -> void:
	_save = save_info.duplicate()
	_check = check
	_text_scale = text_scale
	parts = NewGame.parse(offer)
	if parts.is_empty():
		parts = NewGame.parse(NewGame.seed_from(0))
	_refused = false
	_pending = ""
	_go("root")


## The seed on offer now.
func offered_seed() -> String:
	return NewGame.seed_text(parts)


## What the body shows now (tests).
func body_shown() -> String:
	return String(_content.get("body", ""))


## The row texts shown now (tests).
func rows_shown() -> Array:
	var out: Array = []
	for r in _rows:
		out.append(String(r["text"]))
	return out


## Pure: the rows for a mode, so tests need no scene. pending is the action
## confirm would take ("canon" or "new"); the rows read the same for both.
static func rows_for(mode: String, save_info: Dictionary, parts: Dictionary, pending: String = "") -> Array:
	match mode:
		"root":
			var rows: Array = []
			if not save_info.is_empty():
				rows.append("Continue  %s" % String(save_info.get("label", "")))
			rows.append_array(["Canon Case", "New Case", "Settings", "Credits", "Quit"])
			return rows
		"new":
			return ["Start  %s" % NewGame.seed_text(parts), "Roll another", "Set the seed", "Back"]
		"seed":
			return ["First   < %s >" % NewGame.FIRST[posmod(int(parts.get("first", 0)), NewGame.FIRST.size())],
				"Second   < %s >" % NewGame.SECOND[posmod(int(parts.get("second", 0)), NewGame.SECOND.size())],
				"Number   < %02d >" % posmod(int(parts.get("number", 0)), NewGame.NUMBERS),
				"Use this seed"]
		"confirm":
			return ["Start", "Not yet"]
	return []


## What each row of a mode does, in the same order as rows_for.
static func row_ids(mode: String, save_info: Dictionary) -> Array:
	match mode:
		"root":
			var ids: Array = ["continue"] if not save_info.is_empty() else []
			ids.append_array(["canon", "new", "settings", "credits", "quit"])
			return ids
		"new":
			return ["start", "roll", "set", "back"]
		"seed":
			return ["first", "second", "number", "use"]
		"confirm":
			return ["start", "not_yet"]
	return []


## The panel content for a mode.
static func content_for(mode: String, save_info: Dictionary, parts: Dictionary, refused: bool = false) -> Dictionary:
	var title := TITLE
	var body := ROOT_BODY
	match mode:
		"new":
			title = NEW_TITLE
			body = REFUSED_BODY if refused else NEW_BODY
		"seed":
			title = SEED_TITLE
			body = SEED_BODY
		"confirm":
			title = CONFIRM_TITLE
			body = CONFIRM_BODY
	var hints: Array = [["move", "Choose"], ["accept", "Pick"]]
	if mode == "seed":
		hints.append(["turn", "Change"])
	if mode != "root":
		hints.append(["cancel", "Back"])
	return {"title": title, "body": body, "rows": rows_for(mode, save_info, parts), "hints": hints}


## "ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", "ui_cancel" (the bare CasePanel names work too).
func handle_action(action: String) -> void:
	var a := action.trim_prefix("ui_")
	if a != "up" and a != "down":
		give_feedback(a)  # M4-3: up and down get theirs from super
	match a:
		"up", "down":
			super.handle_action(a)
		"left", "right":
			if mode == "seed":
				var ids := row_ids(mode, _save)
				var id: String = ids[index] if index < ids.size() else ""
				if id in NewGame.SLOTS:
					parts = NewGame.step(parts, id, -1 if a == "left" else 1)
					_redraw(index)
		"accept":
			_accept()
		"cancel":
			_cancel()


func _accept() -> void:
	var ids := row_ids(mode, _save)
	if index < 0 or index >= ids.size():
		return
	var id: String = ids[index]
	match mode:
		"root":
			match id:
				"continue":
					continue_requested.emit()
				"canon":
					if _save.is_empty():
						canon_requested.emit()
					else:
						_confirm("canon", "root")
				"new":
					_refused = false
					_go("new")
				"settings":
					settings_requested.emit()
				"credits":
					credits_requested.emit()
				"quit":
					quit_requested.emit()
		"new":
			match id:
				"start":
					var seed := offered_seed()
					if not _playable(seed):
						_refused = true
						_go("new")
					elif _save.is_empty():
						new_case_requested.emit(seed)
					else:
						_confirm("new", "new")
				"roll":
					_roll()
				"set":
					_before_edit = parts.duplicate()
					_go("seed")
				"back":
					_go("root")
		"seed":
			if id == "use":
				_refused = false
				_go("new")
		"confirm":
			if id == "start":
				if _pending == "canon":
					canon_requested.emit()
				elif _pending == "new":
					new_case_requested.emit(offered_seed())
			else:
				_go(_confirm_from)


## Back from Settings (M4-2) or the credits (M4-16): the current mode again with
## the cursor on `row` (root; a mode without that row keeps its first row).
## text_scale > 0 replaces the stored scale first.
func reopen(row: String = "settings", text_scale: float = 0.0) -> void:
	if text_scale > 0.0:
		_text_scale = text_scale
	var at := row_ids(mode, _save).find(row)
	_redraw(at if at >= 0 else 0)


func _cancel() -> void:
	match mode:
		"new":
			_go("root")
		"seed":
			parts = _before_edit.duplicate() if not _before_edit.is_empty() else parts
			_go("new")
		"confirm":
			_go(_confirm_from)


func _confirm(pending: String, from: String) -> void:
	_pending = pending
	_confirm_from = from
	_go("confirm")


## The next offer: a stride through the seeds, then the number stepped by one
## until the check passes (at most ROLL_TRIES steps; in practice the first).
func _roll() -> void:
	var n := int(parts["first"]) + NewGame.FIRST.size() * (int(parts["second"]) + NewGame.SECOND.size() * int(parts["number"]))
	parts = NewGame.parse(NewGame.seed_from(n + ROLL_STRIDE))
	for i in ROLL_TRIES:
		if _playable(NewGame.seed_text(parts)):
			break
		parts = NewGame.step(parts, "number", 1)
	_refused = false
	_go("new")


func _playable(seed: String) -> bool:
	return _check.is_valid() and bool(_check.call(seed))


func _go(to: String) -> void:
	mode = to
	_redraw(1 if to == "confirm" else 0)


func _redraw(cursor: int) -> void:
	show_panel(content_for(mode, _save, parts, _refused), _text_scale)
	select_row(cursor)
	_place_version()


# --- the version line (M4-16) --------------------------------------------------

## Where the version line sits on the design-size screen (ScreenFit.DESIGN): its size is the fallback
## font's size of `text` at this text scale, its right and bottom edges are
## CasePanel.MARGIN inside the screen's.
static func version_rect(text: String, text_scale: float) -> Rect2:
	var s := clampf(text_scale, SettingsStore.TEXT_SCALE_MIN, SettingsStore.TEXT_SCALE_MAX)
	var size := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(VERSION_SIZE * s)).ceil()
	return Rect2(ScreenFit.DESIGN - Vector2(MARGIN, MARGIN) - size, size)


## The version text shown now (tests).
func version_shown() -> String:
	return _version.text


## The label's rectangle now, in the same design-size coordinates (tests).
func version_rect_shown() -> Rect2:
	return Rect2(Vector2(_version.offset_left, _version.offset_top) + ScreenFit.DESIGN * 0.5,
		Vector2(_version.offset_right - _version.offset_left, _version.offset_bottom - _version.offset_top))


## Anchored to the centre, as the panel is, so on a wider window the line stays
## inside the centred design-size area (M4-18: decided by M4-16, kept).
func _place_version() -> void:
	_version.add_theme_font_size_override("font_size", roundi(VERSION_SIZE * _scale))
	var r := version_rect(_version.text, _text_scale)
	var c := ScreenFit.DESIGN * 0.5
	_version.offset_left = r.position.x - c.x
	_version.offset_top = r.position.y - c.y
	_version.offset_right = r.end.x - c.x
	_version.offset_bottom = r.end.y - c.y

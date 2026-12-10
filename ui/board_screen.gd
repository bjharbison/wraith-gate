class_name BoardScreen
extends RefCounted
## The Investigation Board (M2-6; spec docs/specs/M2-6.md section 3.5). Drives
## one CasePanel and holds no rules: what a page holds, whether a link or a
## theory holds, all come from BoardLogic and the director's last check. It
## changes nothing itself either: a link and a theory leave as `command`, which
## main sends to story_command (recorded when a bot records), and main answers
## with refresh() or show_found().
##
## The selection being edited is a copy of board["theory"]; it reaches the
## director only through the "theory" command on "Run the check", so a save or
## a replay never sees a half-edited theory.

signal closed
signal command(name: String, arg: String)   # main connects this to story_command

const GROUP_LABELS := {"means": "Means", "opportunity": "Opportunity", "motive": "Motive",
	"clears": "Clears", "other": "Other"}
const PILLAR_LABELS := {"means": "Means", "opportunity": "Opportunity", "motive": "Motive"}
## Verdict wording (spec 3.5, copied exactly).
const VERDICTS := {"holds": "holds", "unsupported": "nothing you have supports it",
	"wrong_clue": "that clue does not show it", "empty": "nothing offered"}
const TAG := "Investigation Board"
const LINK_ROW := "Link to another clue"
const BACK_ROW := "Back"
const RUN_ROW := "Run the check"
const NOTHING_ROW := "Nothing"
const NO_SUSPECT := "Pick a suspect first."

var page_index := 0
var mode := "page"          # "page", "clue", "pick_link", "theory", "pick_pillar", "result", "found"

var _panel: CasePanel = null
var _case := {}
var _state: CaseState = null
var _board := {}
var _cast := {}
var _scale := 1.0
var _selection := BoardLogic.empty_theory()
var _check := {}
var _rows: Array = []        # what the panel shows now
var _ids: Array = []         # per row: the clue id, an action name, or "" (headers)
var _clue := ""              # clue mode: the clue open
var _page_row := 0           # page mode: the row a clue was opened from
var _pillar := ""            # pick_pillar mode: the pillar being chosen
var _found := ""             # found mode: the board clue the desk gave
var _hints_on := false       # M2-11: Story-mode hints (main passes CaseHints.enabled; never read here)
var _nudge: Array = []       # M2-11: the two cards marked on the page shown, or []


func setup(panel: CasePanel) -> void:
	_panel = panel
	_panel.accepted.connect(_on_accept)
	_panel.cancelled.connect(_on_cancel)
	_panel.turned.connect(_on_turn)


func open(case: Dictionary, state: CaseState, board: Dictionary, cast: Dictionary, text_scale: float,
		page_id: String = "") -> void:
	_case = case
	_state = state
	_board = board
	_cast = cast
	_scale = text_scale
	_selection = BoardLogic.empty_theory()
	var t = board.get("theory", {})
	if t is Dictionary:
		for k in _selection:
			_selection[k] = String(t.get(k, ""))
	_check = {}
	page_index = maxi(0, BoardLogic.pages().find(page_id))
	_show_page()


## M2-11: Story-mode hints on or off. Main calls this on open and when the
## difficulty changes; an open board redraws at once.
func set_hints(on: bool) -> void:
	_hints_on = on
	if is_open():
		var row := _panel.index
		refresh(_board, _check)
		_panel.select_row(row)


## The two cards the link nudge marks now (tests), [] when none.
func nudge() -> Array:
	return _nudge.duplicate()


## After a command took effect. A "theory" command answers here with the check.
func refresh(board: Dictionary, last_check: Dictionary = {}) -> void:
	_board = board
	match mode:
		"result":
			_check = last_check
			if _check.is_empty():
				_show_theory()
				_panel.set_note(NO_SUSPECT)
			else:
				_show_result()
		"clue":
			_show_clue()
		"pick_link":
			_show_pick_link()
		"theory":
			_show_theory()
		"page":
			_show_page()


## The desk rule found a board clue (main, after a check at Clay's desk): its
## text replaces the result.
func show_found(clue_id: String) -> void:
	_found = clue_id
	mode = "found"
	var c := CaseState.clue(_case, clue_id)
	var text := CaseText.clue(_case, c, _cast)
	_put({"tag": "The board", "title": text["title"], "body": text["body"]}, [BACK_ROW], ["back"],
		[["accept", "Back"]])


## Sets the selection and runs the check, as "Run the check" does (fixtures).
func run_check(theory: Dictionary) -> void:
	for k in _selection:
		_selection[k] = String(theory.get(k, ""))
	mode = "result"
	command.emit("theory", BoardLogic.encode_theory(_selection))


func close() -> void:
	if _panel != null:
		_panel.hide_panel()
	mode = "page"
	closed.emit()


func is_open() -> bool:
	return _panel != null and _panel.is_open()


## What the panel shows now (tests read this): [{"text", "header", "dim"}].
func rows() -> Array:
	return CasePanel.normalize_rows(_rows)


## The selection being edited (tests).
func selection() -> Dictionary:
	return _selection.duplicate()


func page_id() -> String:
	return String(BoardLogic.pages()[page_index])


# --- screens -----------------------------------------------------------------------

func _put(content: Dictionary, rows: Array, ids: Array, hints: Array) -> void:
	if mode != "page":
		_nudge = []
	_rows = rows
	_ids = ids
	var c := content.duplicate()
	c["rows"] = rows
	c["hints"] = hints
	_panel.show_panel(c, _scale)


func _page_hint() -> Array:
	return ["turn", "Page %d / %d" % [page_index + 1, BoardLogic.pages().size()]]


func _show_page() -> void:
	var pid := page_id()
	if pid == BoardLogic.THEORY_PAGE:
		_show_theory()
		return
	mode = "page"
	var title := "The case"
	if pid != BoardLogic.CASE_PAGE:
		title = _name(pid) if _role(pid) == "" else "%s, %s" % [_name(pid), _role(pid)]
	var rows: Array = []
	var ids: Array = []
	var groups := BoardLogic.page(_case, _state, pid)
	# M2-11: the cards on this page, in the order shown, are what the nudge may mark.
	var placed: Array = []
	for g in groups:
		for c in g["clues"]:
			if not placed.has(String(c["id"])):
				placed.append(String(c["id"]))
	_nudge = []
	if _hints_on:
		_nudge = CaseHints.link_nudge(_case, _state, placed, _board.get("links", []))
	for g in groups:
		rows.append({"text": GROUP_LABELS[g["group"]], "header": true})
		ids.append("")
		for c in g["clues"]:
			var id := String(c["id"])
			rows.append({"text": _clue_title(c) + _links_mark(id), "mark": _nudge.has(id)})
			ids.append(id)
	var body := ""
	var hints: Array = [_page_hint(), ["cancel", "Close"]]
	if rows.is_empty():
		body = "Nothing found yet." if pid == BoardLogic.CASE_PAGE else "Nothing found on %s yet." % _name(pid)
	else:
		hints = [["move", "Pick"], ["accept", "Read"], _page_hint(), ["cancel", "Close"]]
	var content := {"tag": TAG, "title": title, "body": body}
	if not _nudge.is_empty():
		content["hint_line"] = CaseText.hint("link")
	_put(content, rows, ids, hints)


func _show_clue() -> void:
	mode = "clue"
	var c := CaseState.clue(_case, _clue)
	var text := CaseText.clue(_case, c, _cast)
	var rows: Array = [LINK_ROW]
	var ids: Array = ["link"]
	if CaseData.SUSPECTS.has(page_id()):
		for p in BoardLogic.PILLARS:
			rows.append("Use for %s" % String(p))
			ids.append("use:" + String(p))
	rows.append(BACK_ROW)
	ids.append("back")
	_put({"tag": "%s evidence" % CaseText.KIND_LABEL.get(String(c.get("kind", "")), "Case"),
		"title": text["title"], "body": text["body"]}, rows, ids,
		[["move", "Pick"], ["accept", "Choose"], ["cancel", "Back"]])


func _show_pick_link() -> void:
	mode = "pick_link"
	var rows: Array = []
	var ids: Array = []
	for c in BoardLogic.found_clues(_case, _state):
		var id := String(c["id"])
		if id == _clue:
			continue
		var linked := BoardLogic.has_link(_board, _clue, id)
		rows.append({"text": _clue_title(c) + (" (linked)" if linked else ""), "dim": linked})
		ids.append(id)
	var hints: Array = [["move", "Pick"], ["accept", "Link"], ["cancel", "Back"]]
	var body := ""
	if rows.is_empty():
		body = "Nothing else found yet."
		hints = [["cancel", "Back"]]
	_put({"tag": TAG, "title": "Link %s to..." % _clue_title(CaseState.clue(_case, _clue)), "body": body},
		rows, ids, hints)


func _show_theory() -> void:
	mode = "theory"
	page_index = BoardLogic.pages().find(BoardLogic.THEORY_PAGE)
	var suspect := String(_selection["suspect"])
	var rows: Array = ["Suspect: %s" % (_name(suspect) if suspect != "" else "nobody")]
	var ids: Array = ["suspect"]
	for p in BoardLogic.PILLARS:
		var id := String(_selection[p])
		rows.append("%s: %s" % [PILLAR_LABELS[p], _clue_title(CaseState.clue(_case, id)) if id != "" else "nothing"])
		ids.append("pillar:" + String(p))
	rows.append(RUN_ROW)
	ids.append("run")
	_put({"tag": TAG, "title": "Theory", "body": ""}, rows, ids,
		[["move", "Pick"], ["accept", "Change"], _page_hint(), ["cancel", "Close"]])


func _show_pick_pillar() -> void:
	mode = "pick_pillar"
	var suspect := String(_selection["suspect"])
	var rows: Array = [NOTHING_ROW]
	var ids: Array = [""]
	for c in BoardLogic.page_clues(_case, _state, suspect):
		var id := String(c["id"])
		rows.append({"text": _clue_title(c), "dim": id == String(_selection[_pillar])})
		ids.append(id)
	_put({"tag": TAG, "title": "%s against %s" % [PILLAR_LABELS[_pillar], _name(suspect)], "body": ""}, rows, ids,
		[["move", "Pick"], ["accept", "Pin"], ["cancel", "Back"]])


func _show_result() -> void:
	mode = "result"
	var who := _name(String(_check.get("suspect", "")))
	var title := "%s: it does not hold." % who
	if bool(_check.get("cleared", false)):
		title = "%s is cleared." % who
	elif bool(_check.get("holds", false)):
		title = "%s: it holds." % who
	var rows: Array = []
	var ids: Array = []
	var verdicts: Dictionary = _check.get("pillars", {})
	for p in BoardLogic.PILLARS:
		rows.append("%s: %s" % [PILLAR_LABELS[p], VERDICTS.get(String(verdicts.get(p, "empty")), "")])
		ids.append("back")
	var content := {"tag": TAG, "title": title, "body": ""}
	# M2-11: after three failed checks in a row, which pillar does not hold by known facts.
	if _hints_on and not bool(_check.get("holds", false)):
		var pillar := CaseHints.weak_pillar(_case, _state, String(_check.get("suspect", "")), int(_board.get("failed", 0)))
		if pillar != "":
			content["hint_line"] = CaseText.hint(CaseHints.pillar_key(pillar))
	_put(content, rows, ids, [["accept", "Back"]])


# --- input ---------------------------------------------------------------------------

func _on_accept(index: int) -> void:
	if index < 0 or index >= _ids.size():
		return
	var id := String(_ids[index])
	match mode:
		"page":
			if id == "":
				return
			_clue = id
			_page_row = index
			_show_clue()
		"clue":
			if id == "link":
				_show_pick_link()
			elif id.begins_with("use:"):
				var p := id.substr(4)
				_selection[p] = _clue
				_selection["suspect"] = page_id()
				_back_to_page()
				_panel.set_note("Pinned as %s against %s" % [p, _name(page_id())])
			else:
				_back_to_page()
		"pick_link":
			mode = "clue"
			_show_clue()
			command.emit("link", "%s|%s" % [_clue, id])
		"theory":
			if id == "suspect":
				_cycle_suspect()
				_show_theory()
				_panel.select_row(0)
			elif id.begins_with("pillar:"):
				if String(_selection["suspect"]) == "":
					_panel.set_note(NO_SUSPECT)
					return
				_pillar = id.substr(7)
				_show_pick_pillar()
			elif id == "run":
				run_check(_selection)
		"pick_pillar":
			_selection[_pillar] = id
			var row := 1 + BoardLogic.PILLARS.find(_pillar)
			_show_theory()
			_panel.select_row(row)
		"result", "found":
			_show_theory()


func _on_cancel() -> void:
	match mode:
		"page", "theory":
			close()
		"clue":
			_back_to_page()
		"pick_link":
			_show_clue()
		"pick_pillar", "result", "found":
			_show_theory()


func _on_turn(dir: int) -> void:
	if mode != "page" and mode != "theory":
		return
	page_index = posmod(page_index + dir, BoardLogic.pages().size())
	_show_page()


func _back_to_page() -> void:
	_show_page()
	_panel.select_row(_page_row)


## nobody, kade, lin, okafor, rhee, castellan, nobody...
func _cycle_suspect() -> void:
	var order: Array = [""]
	order.append_array(CaseData.SUSPECTS)
	var at := order.find(String(_selection["suspect"]))
	_selection["suspect"] = order[posmod(at + 1, order.size())]


# --- text ------------------------------------------------------------------------------

func _clue_title(c: Dictionary) -> String:
	if c.is_empty():
		return "nothing"
	return String(CaseText.clue(_case, c, _cast)["title"])


func _links_mark(id: String) -> String:
	var n := BoardLogic.link_count(_board, id)
	if n == 0:
		return ""
	return " (1 link)" if n == 1 else " (%d links)" % n


func _name(id: String) -> String:
	return CaseText.person_name(_cast, id) if id != "" else "nobody"


func _role(id: String) -> String:
	for p in _cast.get("core", []):
		if p is Dictionary and String(p.get("id", "")) == id:
			return String(p.get("role", ""))
	return ""

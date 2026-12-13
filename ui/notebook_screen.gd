class_name NotebookScreen
extends Control
## Clay's Notebook (M3-5; docs/specs/M3-5.md): read-only, opened from the pause
## menu like the Character Sheet, drawn on a CasePanel like every story screen.
## Two pages, switched with Left / Right: Case (Clay's page for each beat
## reached, CaseText.journal, newest first, Up / Down turns) and Promises (the
## quests he took and how they ended: a row each, Up / Down picks one, its ask
## and current step or ending below). B closes it back to the pause menu.
## Reads what it is handed; never writes story state.

signal closed

const PAGES := ["case", "promises"]
const PAGE_LABELS := {"case": "Case", "promises": "Promises"}
const HEADING := "NOTEBOOK"
const EMPTY_CASE := "Nothing written yet."
const EMPTY_PROMISES := "No promises made."
const STATE_TAGS := {"active": "OPEN", "kept": "KEPT", "broken": "BROKEN"}
const PROMISE_ROWS := 4  # rows visible at once on the Promises page

var page := "case"
var index := 0          # the case page shown (0 = newest) or the promise row picked
var panel: CasePanel
var _case_rows: Array = []
var _promise_rows: Array = []
var _scale := 1.0


## Case page rows, newest first: [{"title", "body"}] for every beat reached,
## from CaseText.journal(case, beat id). [] with no case.
static func case_pages(case: Dictionary, beat: int) -> Array:
	var out: Array = []
	if case.is_empty():
		return out
	for n in range(mini(beat, BeatSheet.COUNT), 0, -1):
		var entry := CaseText.journal(case, String(BeatSheet.beat(n)["id"]))
		out.append({"title": String(entry.get("title", "")), "body": String(entry.get("body", ""))})
	return out


## Promise rows: active first (slate order), then kept, then broken:
## [{"id", "title", "state", "giver": display name, "body": the ask and the current
## step's text, or the ask and the ending's text}]. A quest on offer but not
## taken has no row, so it is not listed. M3-14: each row has "urgency"
## (Quests.urgency) for an active row when beat > 0, else "".
static func promise_rows(slate: Dictionary, quests: Dictionary, cast: Dictionary, beat: int = 0) -> Array:
	var out: Array = []
	for want in Quests.STATES:
		for id in Quests.ids(slate):
			var row = quests.get(id, null)
			if not row is Dictionary or String(row.get("state", "")) != want:
				continue
			var q := Quests.quest(slate, id)
			var last := ""
			if want == "active":
				last = String(Quests.current_step(q, row).get("text", ""))
			else:
				last = String(q.get(want, {}).get("text", ""))
			var body := String(q.get("ask", ""))
			if last != "":
				body = "%s\n\n%s" % [body, last]
			var urgency := Quests.urgency(q, beat) if want == "active" and beat > 0 else ""
			out.append({"id": id, "title": String(q.get("title", id)), "state": want,
				"giver": Dialogue.person_name(cast, String(q.get("giver", ""))), "body": body, "urgency": urgency})
	return out


## The tag line: the heading and both tabs, the shown one in brackets.
static func tabs_text(shown: String) -> String:
	var parts: Array = []
	for p in PAGES:
		parts.append("[ %s ]" % PAGE_LABELS[p] if p == shown else PAGE_LABELS[p])
	return "%s      %s" % [HEADING, "   ".join(parts)]


## A promise row as listed: the state tag first, so the state reads without colour.
## An urgent row (M3-14) leaves the giver off and shows the word before the title.
static func promise_line(r: Dictionary) -> String:
	var u := String(r.get("urgency", ""))
	if u != "":
		return "%-7s %s  %s" % [STATE_TAGS.get(String(r["state"]), "?"), CaseText.promise_word(u), r["title"]]
	return "%-7s %s  (%s)" % [STATE_TAGS.get(String(r["state"]), "?"), r["title"], r["giver"]]


## What the panel shows for a case page (i of the rows).
static func case_content(rows: Array, i: int) -> Dictionary:
	var hints := [["turn", "Case / Promises"], ["cancel", "Back"]]
	if rows.is_empty():
		return {"tag": tabs_text("case"), "title": "Case", "body": EMPTY_CASE, "rows": [], "hints": hints}
	var r: Dictionary = rows[clampi(i, 0, rows.size() - 1)]
	hints.insert(1, ["move", "Turn page (%d of %d)" % [clampi(i, 0, rows.size() - 1) + 1, rows.size()]])
	return {"tag": tabs_text("case"), "title": r["title"], "body": r["body"], "rows": [], "hints": hints}


## What the panel shows for the Promises page with row i picked.
static func promises_content(rows: Array, i: int) -> Dictionary:
	var hints := [["turn", "Case / Promises"], ["cancel", "Back"]]
	if rows.is_empty():
		return {"tag": tabs_text("promises"), "title": "Promises", "body": EMPTY_PROMISES, "rows": [], "hints": hints}
	var lines: Array = []
	for r in rows:
		lines.append(promise_line(r))
	hints.insert(1, ["move", "Choose"])
	var r: Dictionary = rows[clampi(i, 0, rows.size() - 1)]
	return {"tag": tabs_text("promises"), "title": "%s  (%s)" % [r["title"], STATE_TAGS.get(String(r["state"]), "?")],
		"body": r["body"], "rows": lines,
		"max_rows": PROMISE_ROWS, "hints": hints}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	panel = CasePanel.new()
	add_child(panel)
	panel.set_process_unhandled_input(false)  # input comes through handle_action


func open(case: Dictionary, beat: int, slate: Dictionary, quests: Dictionary, cast: Dictionary,
		text_scale: float = 1.0, p_page: String = "case") -> void:
	_case_rows = case_pages(case, beat)
	_promise_rows = promise_rows(slate, quests, cast, beat)
	_scale = text_scale
	page = p_page if PAGES.has(p_page) else "case"
	index = 0
	visible = true
	_show()


func close() -> void:
	visible = false
	panel.hide_panel()


func is_open() -> bool:
	return visible


## What is shown now (tests): {"tag", "title", "body", "rows"}.
func shown() -> Dictionary:
	return case_content(_case_rows, index) if page == "case" else promises_content(_promise_rows, index)


func _show() -> void:
	panel.show_panel(shown(), _scale)
	if page == "promises" and not _promise_rows.is_empty():
		panel.select_row(index)


## "up", "down", "left", "right", "accept", "cancel" (the input handler and the tests).
func handle_action(action: String) -> void:
	if not visible:
		return
	match action:
		"left", "right":
			page = PAGES[posmod(PAGES.find(page) + (-1 if action == "left" else 1), PAGES.size())]
			index = 0
			_show()
		"up", "down":
			var n := _case_rows.size() if page == "case" else _promise_rows.size()
			if n == 0:
				return
			var to := clampi(index + (-1 if action == "up" else 1), 0, n - 1)
			if to != index:
				index = to
				_show()
		"cancel":
			close()
			closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for pair in [["ui_up", "up"], ["ui_down", "down"], ["ui_left", "left"], ["ui_right", "right"],
			["ui_accept", "accept"], ["ui_cancel", "cancel"]]:
		if event.is_action_pressed(pair[0], true):
			handle_action(pair[1])
			get_viewport().set_input_as_handled()
			return

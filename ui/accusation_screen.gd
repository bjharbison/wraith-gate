class_name AccusationScreen
extends CasePanel
## Naming the killer (M2-8; spec docs/specs/M2-8.md section 3.8). Five steps on
## the shared CasePanel: who, then one found clue per pillar (means,
## opportunity, motive), then a confirm. Thin: the offer lists are
## CaseFlow.offerable (every found clue of the pillar's kind, about anyone, so
## the screen never narrows to the answer), the order of suspects is
## CaseData.SUSPECTS, and the verdict is the director's. It sends nothing
## itself: main turns `confirmed` into the "accuse" story command.

signal confirmed(suspect: String, links: Dictionary)
# signal cancelled is CasePanel's: emitted on "Not yet" and on cancel at step 0.

const TAG := "Accusation"
const TITLE := "Name the killer"
const STEPS := ["Who?", "How could they? (means)", "Where were they? (opportunity)", "Why? (motive)"]
const EMPTY_LIST := "Nothing in the file answers that."
const LEAVE_EMPTY := "Leave it empty"
const CONFIRM_BODY := "This goes in the report under your name. It cannot be taken back."
const SAY_IT := "Say it"
const NOT_YET := "Not yet"

var step := 0  # 0 who, 1 means, 2 opportunity, 3 motive, 4 confirm
var suspect := ""
var links := {"means": "", "opportunity": "", "motive": ""}

var _case := {}
var _state: CaseState = null
var _names := {}
var _cast := {}
var _text_scale := 1.0
var _offers: Array = []  # clue ids of the list shown at steps 1 to 3, rows in this order
var _cursor := {}  # step -> row, so stepping back lands where the player was
var _current := {}


## names: suspect id -> display name.
func open(case: Dictionary, state: CaseState, names: Dictionary, text_scale: float = 1.0) -> void:
	_case = case
	_state = state
	_names = names
	_cast = StoryDirector.load_cast()
	_text_scale = text_scale
	step = 0
	suspect = ""
	links = {"means": "", "opportunity": "", "motive": ""}
	_cursor = {}
	_show()


## The content shown now (tests: it must fit the screen).
func content() -> Dictionary:
	return _current.duplicate(true)


## "ui_up", "ui_down", "ui_accept", "ui_cancel" (cancel: back one step; at step
## 0 it closes). The bare CasePanel names work too.
func handle_action(action: String) -> void:
	var a := action.trim_prefix("ui_")
	if a != "up" and a != "down":
		give_feedback(a)  # M4-3: up and down get theirs from super
	match a:
		"up", "down":
			super.handle_action(a)
			_cursor[step] = index
		"accept":
			_accept()
		"cancel":
			_back()


func _accept() -> void:
	if step == 0:
		var ids: Array = CaseData.SUSPECTS
		suspect = String(ids[clampi(index, 0, ids.size() - 1)])
		_cursor[0] = index
		step = 1
	elif step <= 3:
		var pillar := String(CaseFlow.PILLARS[step - 1])
		links[pillar] = String(_offers[index]) if index < _offers.size() else ""
		_cursor[step] = index
		step += 1
	else:
		if index == 0:
			hide_panel()
			confirmed.emit(suspect, links.duplicate())
		else:
			hide_panel()
			cancelled.emit()  # "Not yet": walk away, nothing said
		return
	_show()


func _back() -> void:
	if step == 0:
		hide_panel()
		cancelled.emit()
		return
	step -= 1
	_show()


func _show() -> void:
	var rows: Array = []
	var body := ""
	var hints: Array = [["move", "Choose"], ["accept", "Pick"], ["cancel", "Back" if step > 0 else "Close"]]
	_offers = []
	if step == 0:
		body = STEPS[0]
		for id in CaseData.SUSPECTS:
			rows.append(String(_names.get(id, id)))
	elif step <= 3:
		var pillar := String(CaseFlow.PILLARS[step - 1])
		_offers = CaseFlow.offerable(_case, _state, pillar)
		body = STEPS[step] if not _offers.is_empty() else "%s\n%s" % [STEPS[step], EMPTY_LIST]
		for id in _offers:
			rows.append(_title_of(String(id)))
		rows.append(LEAVE_EMPTY)
	else:
		var lines: Array = [CONFIRM_BODY, "", String(_names.get(suspect, suspect))]
		for i in CaseFlow.PILLARS.size():
			var id := String(links[CaseFlow.PILLARS[i]])
			lines.append("%s: %s" % [String(CaseFlow.PILLARS[i]).capitalize(), _title_of(id) if id != "" else "nothing"])
		body = "\n".join(lines)
		rows = [SAY_IT, NOT_YET]
		hints = [["move", "Choose"], ["accept", "Pick"], ["cancel", "Back"]]
	_current = {"tag": TAG, "title": TITLE, "body": body, "rows": rows, "hints": hints}
	show_panel(_current, _text_scale)
	if _cursor.has(step):
		select_row(int(_cursor[step]))


func _title_of(clue_id: String) -> String:
	var c := CaseState.clue(_case, clue_id)
	if c.is_empty():
		return clue_id
	return String(CaseText.clue(_case, c, _cast)["title"])

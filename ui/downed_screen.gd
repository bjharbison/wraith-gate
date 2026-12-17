class_name DownedScreen
extends CasePanel
## Clay is down (M4-15): what the player can do about it. Thin: main says which
## rows there are and acts on the one chosen. Holds no state but the ids shown.
## Its words come from story/text/system.json through CaseText.system; the only
## button names are CasePanel's footer hints.

signal chosen(id: String)

const ROW_IDS := ["retry", "load", "restart", "title"]
const LABEL_KEYS := {"retry": "down_retry", "load": "down_load", "restart": "down_restart", "title": "down_title_row"}
const NOTE_KEYS := {"retry": "down_retry_note", "load": "down_load_note"}
const NOTE_INDENT := "    "
const HINTS := [["move", "Choose"], ["accept", "Pick"]]

var _ids: Array = []
var _shown := {}


## The rows, as ids in screen order. same_file: the manual save is the newest
## file, so "retry" loads it. "retry" when either file exists; "load" when both
## exist and the manual one is the older; "restart" when neither; "title" last.
static func rows(has_auto: bool, has_manual: bool, same_file: bool) -> Array:
	var out: Array = []
	if has_auto or has_manual:
		out.append("retry")
	else:
		out.append("restart")
	if has_auto and has_manual and not same_file:
		out.insert(1, "load")
	out.append("title")
	return out


## The id the old restart button takes: ids[0] ("title" for an empty list).
static func default_id(ids: Array) -> String:
	return String(ids[0]) if not ids.is_empty() else "title"


## One entry per panel row: the id for a row that can be chosen, "" for the
## note under it. content_for(ids)["rows"] has the same length.
static func row_ids(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(id)
		if NOTE_KEYS.has(id):
			out.append("")
	return out


## The id under panel row `index` ("" for a note row or an index out of range).
static func id_at(ids: Array, index: int) -> String:
	var r := row_ids(ids)
	if index < 0 or index >= r.size():
		return ""
	return String(r[index])


static func content_for(ids: Array) -> Dictionary:
	var shown_rows: Array = []
	for id in ids:
		shown_rows.append(CaseText.system(LABEL_KEYS[id]))
		if NOTE_KEYS.has(id):
			shown_rows.append({"text": NOTE_INDENT + CaseText.system(NOTE_KEYS[id]), "header": true})
	return {
		"tag": "",
		"title": CaseText.system("down_title"),
		"body": CaseText.system("down_body"),
		"rows": shown_rows,
		"hints": HINTS,
	}


func open(ids: Array, text_scale: float = 1.0) -> void:
	_ids = []
	for id in ids:
		if ROW_IDS.has(id):
			_ids.append(id)
	_shown = content_for(_ids)
	show_panel(_shown, text_scale)


## The ids given to open ([] before the first open).
func shown_ids() -> Array:
	return _ids.duplicate()


## The content shown now (tests).
func content() -> Dictionary:
	return _shown.duplicate(true)


## Up and Down move; accept picks. Cancel, Left and Right do nothing: there is
## nothing behind this screen to go back to.
func handle_action(action: String) -> void:
	var a := action.trim_prefix("ui_")
	if a != "up" and a != "down":
		give_feedback(a)  # M4-3: up and down get theirs from super
	match a:
		"up", "down":
			super.handle_action(a)
		"accept":
			var id := id_at(_ids, index)
			if id != "":
				hide_panel()
				chosen.emit(id)

class_name CreditsScreen
extends CasePanel
## M4-16: the credits, opened from the title's Credits row. A CasePanel with no
## list: one page of story/text/credits.json at a time. It reads no file and no
## autoload: main hands it the pages and the version line.

signal closed

const TAG := "Credits"

var page := 0
var _pages: Array = []
var _version := ""
var _text_scale := 1.0


## The panel content for page i of pages ({} when i is out of range). The
## version stands under page 1 only; accept closes on the last page.
static func content_for(pages: Array, i: int, version: String) -> Dictionary:
	if i < 0 or i >= pages.size():
		return {}
	var body := "\n".join(PackedStringArray(pages[i]["lines"]))
	if i == 0 and version != "":
		body += "\n\n" + version
	return {
		"tag": TAG if pages.size() == 1 else "%s  %d / %d" % [TAG, i + 1, pages.size()],
		"title": String(pages[i]["title"]),
		"body": body,
		"rows": [],
		"hints": [["accept", "Close" if i == pages.size() - 1 else "Next"], ["turn", "Page"], ["cancel", "Back"]],
	}


## Shows page `at` (clamped). Does nothing but hide_panel() when pages is empty.
func open(pages: Array, version: String, text_scale: float = 1.0, at: int = 0) -> void:
	_pages = pages.duplicate(true)
	_version = version
	_text_scale = text_scale
	page = 0
	if _pages.is_empty():
		hide_panel()
		return
	_go(at)


## "ui_" is trimmed, as SettingsMenu does. Accept walks the pages and closes
## after the last; Left and Right walk and never close; cancel always closes.
func handle_action(action: String) -> void:
	var a := action.trim_prefix("ui_")
	if a == "up" or a == "down":
		super.handle_action(a)
		return
	give_feedback(a)  # M4-3: up and down get theirs from super
	match a:
		"accept":
			if page >= _pages.size() - 1:
				closed.emit()
			else:
				_go(page + 1)
		"right":
			if page < _pages.size() - 1:
				_go(page + 1)
		"left":
			if page > 0:
				_go(page - 1)
		"cancel":
			closed.emit()


## What the body shows now (tests).
func body_shown() -> String:
	return String(_content.get("body", ""))


func _go(to: int) -> void:
	page = clampi(to, 0, _pages.size() - 1)
	show_panel(content_for(_pages, page, _version), _text_scale)

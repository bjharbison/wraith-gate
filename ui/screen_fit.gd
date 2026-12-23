class_name ScreenFit
extends RefCounted
## The one place a UI script learns a screen size (M4-18; docs/specs/M4-18.md).
## The project stretches canvas_items with aspect "expand": the tighter axis of
## the window keeps DESIGN's size and the other grows, so the logical screen a
## layout works in is never smaller than DESIGN. Static and pure.

## The size every layout was drawn for, and the smallest logical screen there is.
const DESIGN := Vector2(1280, 800)
## The windows M4-18 checks: [name, window size].
const SHAPES := [["deck", Vector2i(1280, 800)], ["720p", Vector2i(1280, 720)], ["1080p", Vector2i(1920, 1080)],
	["4x3", Vector2i(1024, 768)], ["ultrawide", Vector2i(2560, 1080)]]


## What get_visible_rect().size is for this window under canvas_items + expand:
## the tighter axis stays at DESIGN, the other grows. Whole numbers, floored.
## A window with a zero side gives DESIGN.
static func logical_size(window: Vector2i) -> Vector2:
	var dw := int(DESIGN.x)
	var dh := int(DESIGN.y)
	if window.x <= 0 or window.y <= 0:
		return DESIGN
	if window.x * dh > window.y * dw:
		@warning_ignore("integer_division")
		return Vector2(dh * window.x / window.y, dh)
	@warning_ignore("integer_division")
	return Vector2(dw, dw * window.y / window.x)


## size centred on the screen, on whole pixels (floorf).
static func centred(size: Vector2, screen: Vector2) -> Rect2:
	return Rect2(Vector2(floorf((screen.x - size.x) * 0.5), floorf((screen.y - size.y) * 0.5)), size)


## How far a top-centre piece drawn for DESIGN moves right on this screen:
## 0 at DESIGN, 71 at 1422 wide.
static func shift_x(screen: Vector2) -> float:
	return floorf((screen.x - DESIGN.x) * 0.5)

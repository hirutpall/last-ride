class_name CountdownRing
extends Control
## A ring that empties as time runs out, with the seconds left in the middle.
## Used on the conversation bubble (5-second choice timer).

const BACK_COLOR := Color(0, 0, 0, 0.5)
const RING_COLOR := Color.WHITE
const LOW_COLOR := Color(1.0, 0.35, 0.3)
const THICKNESS := 12.0

## 1.0 = full time left, 0.0 = none.
var ratio := 1.0
var seconds_left := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_time(left: float, total: float) -> void:
	seconds_left = left
	ratio = clampf(left / total, 0.0, 1.0) if total > 0.0 else 0.0
	queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - THICKNESS / 2.0
	draw_circle(center, radius + THICKNESS / 2.0, BACK_COLOR)
	var color := LOW_COLOR if seconds_left <= 2.0 else RING_COLOR
	if ratio > 0.0:
		# Starts at the top and runs clockwise, shrinking as time passes.
		draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * ratio, 64, color, THICKNESS, true)
	var font := get_theme_default_font()
	var text := str(ceili(maxf(seconds_left, 0.0)))
	var font_size := int(radius)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	draw_string(font, center + Vector2(-text_size.x / 2.0, font_size * 0.35), text,
			HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, color)

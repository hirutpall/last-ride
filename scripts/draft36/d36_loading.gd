class_name D36Loading
extends Control
## Draft 36: the picture while the port is loading: the ship and the cranes at night, only drawn (no file). Words: [d36_port].


static func on_top(of: Node) -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = 120
	of.add_child(c)
	var p := D36Loading.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(p)
	return c


func _draw() -> void:
	var s := size
	var sea := s.y * 0.7
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, sea), Vector2(0, sea)]), PackedColorArray([Color(0.01, 0.015, 0.04), Color(0.01, 0.015, 0.04), Color(0.16, 0.1, 0.12), Color(0.09, 0.09, 0.15)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 36
	for i in 130:
		draw_circle(Vector2(rng.randf() * s.x, rng.randf() * sea * 0.7), rng.randf_range(0.6, 1.8), Color(1, 1, 1, rng.randf_range(0.2, 0.8)))
	draw_circle(Vector2(s.x * 0.82, s.y * 0.2), s.y * 0.055, Color(0.92, 0.9, 0.8))
	draw_rect(Rect2(0, sea, s.x, s.y - sea), Color(0.012, 0.02, 0.04))
	var u := s.y / 100.0
	# The ship.
	var x := s.x * 0.2
	var long := s.x * 0.6
	draw_colored_polygon(PackedVector2Array([Vector2(x, sea - 14 * u), Vector2(x + long + 14 * u, sea - 14 * u), Vector2(x + long, sea + u), Vector2(x + 3 * u, sea + u)]), Color(0.1, 0.11, 0.15))
	for k in 5:
		var r := Rect2(x + (4 + k * 3) * u, sea - (17.5 + k * 3.5) * u, long - (10 + k * 9) * u, 3.4 * u)
		draw_rect(r, Color(0.13, 0.14, 0.19))
		var at := r.position.x + 2 * u
		while at < r.end.x - 2 * u:
			if rng.randf() < 0.8:
				draw_rect(Rect2(at, r.position.y + u, 1.1 * u, 1.2 * u), Color(1.0, 0.78, 0.4, rng.randf_range(0.5, 1.0)))
				draw_rect(Rect2(at, sea + (3 + k * 2.6) * u, 1.1 * u, 1.3 * u), Color(1.0, 0.7, 0.35, 0.1))
			at += 2.4 * u
	draw_rect(Rect2(x + long * 0.3, sea - 40 * u, 7 * u, 8 * u), Color(0.32, 0.07, 0.06))
	# Cranes before it.
	var black := Color(0.02, 0.022, 0.03)
	for q: float in [0.08, 0.3, 0.74, 0.95]:
		var c := s.x * q
		for e: float in [-5.0, 5.0]:
			draw_rect(Rect2(c + e * u - 0.7 * u, sea - 34 * u, 1.4 * u, 40 * u), black)
		draw_rect(Rect2(c - 22 * u, sea - 36 * u, 40 * u, 2.2 * u), black)
		draw_rect(Rect2(c - 0.6 * u, sea - 47 * u, 1.2 * u, 12 * u), black)
		draw_line(Vector2(c, sea - 46 * u), Vector2(c - 21 * u, sea - 35 * u), black, 0.5 * u, true)
		draw_line(Vector2(c, sea - 46 * u), Vector2(c + 17 * u, sea - 35 * u), black, 0.5 * u, true)
		draw_circle(Vector2(c, sea - 47.5 * u), 0.8 * u, Color(1.0, 0.15, 0.1))
	draw_rect(Rect2(0, sea + 5 * u, s.x, s.y), Color(0.008, 0.01, 0.016))
	var font := get_theme_default_font()
	for e: Array in [["title", 11.0, 85.0, Color(0.96, 0.9, 0.78)], ["title_small", 3.6, 92.5, Color(0.65, 0.65, 0.68)]]:
		draw_string(font, Vector2(0, e[2] * u), str(Config.value("d36_port", e[0])), HORIZONTAL_ALIGNMENT_CENTER, s.x, int(e[1] * u), e[3])

class_name D22Marks
extends Control
## Draft 22: the red mark on the guard who can be taken down now (D22Take), an arrow under it when
## he is below; the small up and down arrows of Survival Instinct for guards on other floors.

const RED := Color(1.0, 0.2, 0.12)
const GOLD := Color(1.0, 0.78, 0.2)  # the power up: from cover

var take: D22Take


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if take == null or take.walk == null:
		return
	var w := take.watch
	var cam := take.walk.cam
	if not cam.current:
		return
	for g: D22Sentry in [take.victim, take.second]:
		if g == null or not g.alive():
			continue
		var p := g.position + Vector3.UP * 1.35
		if not cam.is_position_behind(p):
			var s := cam.unproject_position(p)
			var r := 13.0 + 2.0 * sin(Time.get_ticks_msec() * 0.008)
			if not D28Ring.on():      # (Draft 28: the ring is in the world)
				draw_arc(s, r + 7.0, 0.0, TAU, 28, Color(0, 0, 0, 0.6), 7.0, true)
			var color := GOLD if take.how == "power" else RED
			if not D28Ring.on():
				draw_arc(s, r + 7.0, 0.0, TAU, 28, color, 3.5, true)
				draw_circle(s, 4.5, color)
			if take.how == "drop" and g == take.victim:
				for k in 2:
					var a := s + Vector2(0, -r - 34.0 + k * 13.0)
					draw_polyline(PackedVector2Array([a + Vector2(-13, -8), a, a + Vector2(13, -8)]), RED, 5.0, true)
	if w.instinct and w.instinct.on:
		for g in w.guards:
			if g.alive() and g.shown and w.instinct.reaches(g.position):
				var dy := g.position.y - take.walk.at.y
				var p := g.position + Vector3.UP * 2.05
				if absf(dy) < 2.2 or cam.is_position_behind(p):
					continue
				var s := cam.unproject_position(p)
				var u := -signf(dy)
				draw_colored_polygon(PackedVector2Array([s + Vector2(0, 9 * u), s + Vector2(8, -5 * u), s + Vector2(-8, -5 * u)]), Color(RED, 0.9))

class_name D29Alarm
extends Control
## Draft 29.8: the one sign for enemies outside the picture who strike ([d29_alarm] in data/draft4.cfg), instead of two that lay over
## each other and jumped (the round arrows of D4Hud and the ticks of D28Senses). Each enemy has one mark on a ring round the middle:
##   it fades in and out, stays at least `least` seconds, glides along the ring instead of jumping, and keeps `apart` from the others
##   he is outside only when he is clearly outside (`out`) and inside again only when he is clearly inside (`in`)
##   pale = he winds up; full with "!" = the heavy blow can be countered now; red = a light blow
## D29Alarm.fight(hud) by D4Hud, for every fight. For the palace and the island D28Senses uses `glide` and `hidden`.

var hud: D4Hud
var marks := {}                 # who -> {angle, want, alpha, held, heavy, open, out}
var _was := 0


static func on() -> bool:
	return Config.has_value("d29_alarm", "enabled") and bool(Config.value("d29_alarm", "enabled"))


## Draft 30.1: no sign at all for enemies outside the picture (the designer, 2026-12-28; [d29_alarm] signs = false).
static func none() -> bool:
	return Config.has_value("d29_alarm", "signs") and not bool(Config.value("d29_alarm", "signs"))


static func f(key: String) -> float:
	return float(Config.value("d29_alarm", key))


static func fight(h: D4Hud) -> D29Alarm:
	var a := D29Alarm.new()
	a.name = "Alarm"
	a.hud = h
	a.set_anchors_preset(Control.PRESET_FULL_RECT)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a


## Outside the picture? Two borders, so that it does not flicker at the rim: `was` = what it was before.
static func hidden(cam: Camera3D, p: Vector3, was: bool) -> bool:
	if cam.is_position_behind(p):
		return true
	var s := cam.get_viewport().get_visible_rect().size
	var at := cam.unproject_position(p)
	var rim := (f("in") if was else -f("out")) * s.x
	return not Rect2(Vector2.ZERO, s).grow_individual(-rim, -rim * 0.4, -rim, -rim * 0.4).has_point(at)


## The angle on the ring: ahead = up, behind = down; seen from `from`.
static func angle_to(cam: Camera3D, from: Vector3, p: Vector3) -> float:
	var ahead := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var right := cam.global_basis.x * Vector3(1, 0, 1)
	var to := p - from
	return atan2(-to.dot(ahead), to.dot(right.normalized()))


static func glide(a: float, to: float, delta: float) -> float:
	return lerp_angle(a, to, 1.0 - exp(-f("glide") * delta))


func _process(delta: float) -> void:
	delta = minf(delta / maxf(Engine.time_scale, 0.05), 0.05)
	var fi: D4Fight = hud.fight if hud and is_instance_valid(hud.fight) else null
	var cam := get_viewport().get_camera_3d()
	var quiet := fi == null or cam == null or fi.over or fi.finisher_running or not fi.player or not is_instance_valid(fi.player)
	var seen := {}
	if not quiet:
		for d: Node3D in fi.drivers:
			if not is_instance_valid(d) or not d.is_inside_tree() or not d.is_winding_up() or d.dodged:
				continue
			var m: Dictionary = marks.get(d, {})
			var out := hidden(cam, d.global_position + Vector3.UP * 1.1, m.get("out", false))
			if not out:
				if not m.is_empty():
					m.out = false
				continue
			var want := angle_to(cam, fi.player.global_position, d.global_position)
			if m.is_empty():
				m = {"angle": want, "alpha": 0.0, "held": 0.0}
				marks[d] = m
			m.want = want
			m.out = true
			m.heavy = d.heavy
			m.open = d.counter_open() or d.light_open()
			seen[d] = true
	for d: Variant in marks.keys():
		var m: Dictionary = marks[d]
		m.held += delta
		var stay: bool = seen.has(d) or m.held < f("least") and not quiet and is_instance_valid(d) and m.out
		m.alpha = move_toward(m.alpha, (1.0 if m.open else f("pale")) if stay else 0.0, delta / f("fade"))
		if m.alpha <= 0.0 and not stay:
			marks.erase(d)
			continue
		m.angle = glide(m.angle, m.want, delta)
	_spread(delta)
	if not marks.is_empty() or _was > 0:
		queue_redraw()
	_was = marks.size()


## Two who come from the same side: their marks side by side.
func _spread(delta: float) -> void:
	var all := marks.values()
	for i in all.size():
		for k in range(i + 1, all.size()):
			var d := angle_difference(all[i].angle, all[k].angle)
			var lacks := deg_to_rad(f("apart")) - absf(d)
			if lacks > 0.0:
				var by := minf(lacks / 2.0, delta * 6.0) * (1.0 if d >= 0.0 else -1.0)
				all[i].angle -= by
				all[k].angle += by


func _draw() -> void:
	var centre := size / 2.0
	var ring := centre - Vector2.ONE * float(Config.value("d4_counter", "edge_margin"))
	ring.x = minf(ring.x, ring.y * 1.4)
	var font := ThemeDB.fallback_font
	for m: Dictionary in marks.values():
		var dir := Vector2.from_angle(m.angle)
		var spot := centre + dir * ring
		var side := dir.orthogonal()
		var c: Color = Config.value("d4_counter", "icon_color") if m.heavy else Config.value("d29_alarm", "light")
		c.a *= m.alpha
		var dark := Color(0.08, 0.05, 0.02, 0.8 * m.alpha)
		draw_colored_polygon(PackedVector2Array([spot + dir * 54.0, spot + dir * 20.0 + side * 25.0, spot + dir * 20.0 - side * 25.0]), dark)
		draw_circle(spot, 31.0, dark)
		draw_colored_polygon(PackedVector2Array([spot + dir * 47.0, spot + dir * 22.0 + side * 17.0, spot + dir * 22.0 - side * 17.0]), c)
		draw_circle(spot, 26.0, c)
		if m.heavy:
			var w := font.get_string_size("!", HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
			draw_string(font, spot + Vector2(-w / 2, 13), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(0.1, 0.05, 0.0, m.alpha))

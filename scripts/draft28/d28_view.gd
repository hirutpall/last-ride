class_name D28View
extends RefCounted
## Draft 28: small things of the camera ([d28_camera] in data/draft4.cfg), used by D22Walk (palace, island), D4Camera (fights) and
## FollowCamera (the street):
##   wider when he sprints, a little closer when he walks slowly or bent low     fov_add
##   which shoulder it looks over: button or key ]                                shoulder, Swap
##   a punch of 2 or 3 frames on heavy blows                                      Punch
##   how much further back when several enemies are near                           framing
## enabled = false: everything as before.

static var shoulder := 1.0      # 1 = over his right one, -1 = left
static var _n := {}


static func on() -> bool:
	return Config.has_value("d28_camera", "enabled") and bool(Config.value("d28_camera", "enabled"))


static func f(key: String) -> float:
	if not _n.has(key):
		_n[key] = float(Config.value("d28_camera", key))
	return _n[key]


## Degrees: `sprint` 0 .. 1, slow = walks calmly or bent.
static func fov_add(sprint: float, slow: bool) -> float:
	return f("sprint_fov") * sprint - (f("slow_fov") if slow and sprint <= 0.0 else 0.0)


## Metres back for so many enemies near him; `hidden`: one of them attacks from outside the picture.
static func framing(near: int, hidden: bool) -> float:
	return minf(maxi(near - 1, 0) * f("crowd_back"), f("crowd_most")) + (f("hidden_back") if hidden else 0.0)


## Subtle: the way he steers bends a little towards the nearest of `them` who stands roughly there ([d28_magnet]).
static func drawn_to(dir: Vector3, at: Vector3, them: Array) -> Vector3:
	if not Config.has_value("d28_magnet", "enabled") or not bool(Config.value("d28_magnet", "enabled")):
		return dir
	var cone := deg_to_rad(float(Config.value("d28_magnet", "cone")))
	var far := float(Config.value("d28_magnet", "far"))
	var best := 0.0
	var off := 0.0
	for d: Node3D in them:
		var to := (d.global_position - at) * Vector3(1, 0, 1)
		var long := to.length()
		if long > far or long < 0.5:
			continue
		var a := dir.signed_angle_to(to, Vector3.UP)
		var w := (1.0 - absf(a) / cone) * (1.0 - 0.5 * long / far)
		if absf(a) < cone and w > best:
			best = w
			off = a
	var most := deg_to_rad(float(Config.value("d28_magnet", "most")))
	return dir.rotated(Vector3.UP, clampf(off * float(Config.value("d28_magnet", "pull")), -most, most)) if best > 0.0 else dir


## One short knock that swings out: a turn of the camera (radians: nod, roll).
class Punch extends RefCounted:
	var _at := -1000.0
	var _much := 0.0
	var _side := 1.0

	func hit(much: float) -> void:
		var now := Time.get_ticks_msec() / 1000.0
		if not D28View.on() or now - _at < 0.06 and much <= _much:
			return
		_at = now
		_much = much
		_side = -_side

	func turn() -> Vector2:
		var t := Time.get_ticks_msec() / 1000.0 - _at
		if t > 0.12:
			return Vector2.ZERO
		return Vector2(1.0, 0.5 * _side) * deg_to_rad(D28View.f("punch")) * _much * exp(-t * 34.0) * cos(t * 95.0)


## The small round button: the other shoulder.
class Swap extends Control:
	static func on_screen(ui: Node) -> void:
		if not D28View.on() or ui.has_node("Shoulder"):
			return
		var b := Swap.new()
		b.name = "Shoulder"
		b.anchor_left = 1.0
		b.anchor_right = 1.0
		var p: Vector2 = Config.value("d28_camera", "button")
		b.offset_left = p.x
		b.offset_right = p.x + 72.0
		b.offset_top = p.y
		b.offset_bottom = p.y + 72.0
		ui.add_child(b)

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 32.0, Color(0, 0, 0, 0.4))
		var s := D28View.shoulder
		draw_circle(c + Vector2(-5.0 * s, -8), 6.0, Color(1, 1, 1, 0.8))
		draw_arc(c + Vector2(-5.0 * s, 16), 13.0, PI, TAU, 14, Color(1, 1, 1, 0.8), 5.0, true)
		draw_circle(c + Vector2(15.0 * s, 0), 4.0, Color(1.0, 0.78, 0.2))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
			accept_event()
			change()

	func _unhandled_key_input(e: InputEvent) -> void:
		if e.is_pressed() and not e.is_echo() and (e as InputEventKey).physical_keycode == KEY_BRACKETRIGHT and is_visible_in_tree():
			change()

	func change() -> void:
		D28View.shoulder = -D28View.shoulder
		AudioCues.play("hit_cloth", 1.5)
		queue_redraw()

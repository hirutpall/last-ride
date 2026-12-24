class_name D22Mag
extends Control
## Draft 22: the bullets of Player 1's pistol. A reading at the bottom of the screen (in the gun / in the pocket, a small
## bullet for each one in the gun), and beside the gun an icon as soon as one is missing: tap it (or I, or the middle mouse
## button) and he reloads with his quick reload (D22Pistol.reload). An empty gun reloads by itself (mind).
## The first time: D22First "reload". Numbers and colours: [d22_mag].

const KEY := KEY_I

var pistol: D22Pistol
var walk: D22Walk
var spot := Vector2.INF     # the middle of the icon (INF = not there)
var _blink := 0.0


static func _f(key: String) -> float:
	return float(Config.value("d22_mag", key))


static func allowed() -> bool:
	return Config.has_value("d22_mag", "enabled") and bool(Config.value("d22_mag", "enabled"))


func begin(p: D22Pistol) -> void:
	pistol = p
	walk = p.walk
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	walk.ui.add_child(self)
	walk.ui.move_child(self, 0)


func full() -> int:
	return int(D22Pistol._f("magazine"))


func reloads() -> bool:
	var r := D22Reload.of(walk.rig)
	return r != null and r.on and r.kind == "player"


## Can he reload now?
func can() -> bool:
	var p := pistol
	if not p.has or p.thrown or p.free or p.lesson != null or p.picking or p.spare <= 0 or p.loaded >= full() or reloads():
		return false
	if walk.scoped or walk.filmed or walk.flying or not walk.visible or walk.busy and not p.aiming or p.watch.arena != null or p.watch.sniper != null and p.watch.sniper._down:
		return false
	return not (p.rush != null and p.rush.on or p.env != null and p.env.on or p.disarm != null and p.disarm.on or p.shield != null and p.shield.guard != null)


func press() -> void:
	if not can():
		return
	if pistol.watch.first:
		pistol.watch.first.done("reload")
	pistol.reload()
	print("[D22Mag] reloads: %d / %d (d22_mag.gd press; [d22_reload] player_fast)" % [pistol.loaded, pistol.spare])


func tapped(p: Vector2) -> bool:
	if spot == Vector2.INF or p.distance_to(spot) > _f("icon_px") * _f("icon_finger"):
		return false
	press()
	return true


## D22Pistol._process, every frame.
func mind(real: float) -> void:
	_blink += real
	if can():
		if pistol.loaded <= 0 and pistol._wait <= 0.0:
			pistol.reload()   # empty: by himself
		_place(real)
	else:
		spot = Vector2.INF
	queue_redraw()


## Beside the gun, always on the screen and never under a button.
func _place(real: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or pistol._gun == null:
		spot = Vector2.INF
		return
	var at: Vector3 = pistol._gun.global_position
	if cam.is_position_behind(at):
		spot = Vector2.INF
		return
	var to := cam.unproject_position(at) + Vector2(float(Config.value("d22_mag", "beside")[0]), float(Config.value("d22_mag", "beside")[1]))
	var r := _f("icon_px") + 12.0
	to = to.clamp(Vector2(r, r), size - Vector2(r, 300.0))
	for c: Node in walk.ui.get_children():
		if c is TouchButton and (c as Control).is_visible_in_tree():
			var b := (c as Control).get_global_rect().grow(r)
			if b.has_point(to):
				to.x = b.position.x
	spot = to if spot == Vector2.INF else spot.lerp(to, 1.0 - exp(-14.0 * real))


func _unhandled_input(event: InputEvent) -> void:
	if walk == null or not walk.keyboard or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY or event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_MIDDLE:
		if can():
			press()
			get_viewport().set_input_as_handled()


func _draw() -> void:
	var p := pistol
	if p == null or not p.has or p.thrown or not p._shoot.visible:
		return
	_reading(p)
	if spot != Vector2.INF:
		_icon()


func _reading(p: D22Pistol) -> void:
	var font := ThemeDB.fallback_font
	var mid := Vector2(size.x * 0.5, size.y - _f("up"))
	var big := int(_f("size"))
	var small := int(big * 0.55)
	var low := p.loaded <= int(_f("low"))
	var c: Color = Config.value("d22_mag", "low_colour") if low else Color.WHITE
	var a := str(p.loaded)
	var b := " / %d" % p.spare
	var wa := font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var wb := font.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	var x := mid.x - (wa + wb) * 0.5
	for k in 2:   # the dark edge first
		var edge := 10 if k == 0 else 0
		for e: Array in [[a, x, big, c], [b, x + wa, small, Color(0.85, 0.85, 0.85)]]:
			if k == 0:
				draw_string_outline(font, Vector2(e[1], mid.y), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, e[2], edge, Color(0, 0, 0, 0.8))
			else:
				draw_string(font, Vector2(e[1], mid.y), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, e[2], e[3])
	var n := full()
	var step := 13.0
	for i in n:
		var q := Vector2(mid.x + (i - (n - 1) * 0.5) * step, mid.y + 12.0)
		var on := i < p.loaded
		draw_rect(Rect2(q + Vector2(-4, 5), Vector2(8, 13)), Color(c, 0.95) if on else Color(0, 0, 0, 0.45))
		draw_circle(q + Vector2(0, 5), 4.0, Color(c, 0.95) if on else Color(0, 0, 0, 0.45))


## A magazine with an arrow round it.
func _icon() -> void:
	var r := _f("icon_px")
	var c: Color = Config.value("d22_mag", "low_colour") if pistol.loaded <= int(_f("low")) else Config.value("d22_mag", "colour")
	var beat := 0.5 + 0.5 * sin(_blink * 6.0) if pistol.loaded <= int(_f("low")) else 0.3
	draw_circle(spot, r + 5.0 + 5.0 * beat, Color(c, 0.15 + 0.2 * beat))
	draw_circle(spot, r, Color(0.04, 0.05, 0.08, 0.72))
	draw_arc(spot, r * 0.76, -1.1, 3.9, 32, c, 4.0, true)
	var tip := spot + Vector2.from_angle(-1.1) * r * 0.76
	var way := Vector2.from_angle(-1.1 - PI * 0.5)
	var out := Vector2.from_angle(-1.1)
	draw_colored_polygon(PackedVector2Array([tip + way * r * 0.34, tip + out * r * 0.24 - way * 2.0, tip - out * r * 0.24 - way * 2.0]), c)
	draw_rect(Rect2(spot + Vector2(-0.19, -0.3) * r, Vector2(0.38, 0.68) * r), Color.WHITE)
	draw_circle(spot + Vector2(0, -0.3) * r, r * 0.19, Color.WHITE)
	for i in 3:
		draw_line(spot + Vector2(-0.12, -0.08 + i * 0.16) * r, spot + Vector2(0.12, -0.08 + i * 0.16) * r, Color(0.1, 0.1, 0.14), 2.0)
	if walk.keyboard and not DisplayServer.is_touchscreen_available():
		var k := spot + Vector2(r * 0.8, -r * 0.8)
		draw_circle(k, 14.0, Color(0.04, 0.05, 0.08, 0.95))
		draw_string(ThemeDB.fallback_font, k + Vector2(-3.0, 7.0), OS.get_keycode_string(KEY), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)

class_name D33Hoops
extends Node3D
## Draft 33: basketball on the first court of the school. Who walks onto the court is asked (PLAY / NOT NOW). Then `seconds` long:
## the mark runs up and down the bar, SHOOT (blue button, Space, a tap) when it is in the green: in. Near the green: the ring decides.
## After every throw he goes to the next place; from behind the line it counts 3. Best result: user://gauhati.cfg "hoops".
## Numbers and words: [d33_hoops].      _play the game   _throw one throw   _fly the ball

const HOOP := Vector3(13.28, 3.05, -37.0)
const COURT := Rect2(-13.0, -43.0, 28.0, 12.0)
const R := 0.12

var scene: D33Scene
var on_ := false
var score := 0
var left := 0.0
var power := 0.0            # where the mark is (0..1)
var need := 0.6             # the middle of the green
var good := 0.07            # half as wide as the green
var aiming := false
var ball: MeshInstance3D
var _asked := false
var _shoot := false
var _t := 0.0
var _held := false
var _cam: Camera3D
var _ui: CanvasLayer
var _bar: Control
var _word: Label
var _top: Label


static func n_(key: String) -> float:
	return float(Config.value("d33_hoops", key))


static func s_(key: String) -> String:
	return str(Config.value("d33_hoops", key))


static func on() -> bool:
	return Config.has_value("d33_hoops", "enabled") and bool(Config.value("d33_hoops", "enabled"))


func begin(s: D33Scene) -> void:
	scene = s
	var m := SphereMesh.new()
	m.radius = R
	m.height = R * 2
	m.radial_segments = 20
	m.rings = 10
	var st := StandardMaterial3D.new()
	st.albedo_color = Color(0.72, 0.3, 0.09)
	st.roughness = 0.75
	m.material = st
	ball = MeshInstance3D.new()
	ball.mesh = m
	add_child(ball)
	ball.position = Vector3(1.0, 0.04 + R, -37.0)
	ball.visible = on()


func _in_court() -> bool:
	return scene.walk.at.y < 1.0 and COURT.has_point(Vector2(scene.walk.at.x, scene.walk.at.z))


## The blue button on the court, after he said NOT NOW.
func offer() -> Dictionary:
	if not on() or on_ or not _in_court():
		return {}
	return {"kind": "do", "text": s_("button"), "do": ask}


func _process(delta: float) -> void:
	if scene == null or not scene.ready_ or not on():
		return
	if not on_:
		var here := _in_court()
		if here and not _asked and not scene.walk.busy:
			_asked = true
			ask()
		elif not here and scene.walk.at.distance_to(Vector3(1, 0, -37)) > 24.0:
			_asked = false
		return
	if _held and is_instance_valid(scene.walk.rig):
		var a: Vector3 = scene.walk.rig.joints["l_wrist"].global_position
		var b: Vector3 = scene.walk.rig.joints["r_wrist"].global_position
		ball.global_position = (a + b) / 2 + (scene.walk.facing * 0.1 + Vector3.UP * 0.09)
	if left > 0.0 and _ui:
		left = maxf(left - delta, 0.0)
		_top.text = s_("top") % [score, ceili(left)]
	if aiming:
		_t += delta
		power = pingpong(_t * n_("speed"), 1.0)
		_bar.queue_redraw()


func ask() -> void:
	if on_:
		return
	on_ = true
	var walk := scene.walk
	walk.busy = true
	walk.ui.visible = false
	walk.rig.play("idle", 0.2)
	var i: int = await scene.talk.box(self, s_("title"), s_("ask") % int(D29Save.value("hoops", 0)), [s_("yes"), s_("no")])
	scene.talk._close()
	if i == 0:
		await _play()
	walk.ui.visible = true
	walk.busy = false
	on_ = false


func _play() -> void:
	var walk := scene.walk
	D33Poses.give(walk.rig)
	walk.filmed = true
	_cam = Camera3D.new()
	_cam.environment = scene.school.env
	_cam.fov = 52.0
	_cam.far = walk.cam.far
	add_child(_cam)
	_cam.global_transform = walk.cam.global_transform
	_cam.make_current()
	_make_ui()
	score = 0
	left = n_("seconds")
	var spots: Array = Config.value("d33_hoops", "spots")
	var again := true
	while again:
		var k := 0
		while left > 0.0:
			await _go(HOOP * Vector3(1, 0, 1) + Vector3(-float(spots[k % spots.size()][0]), 0.05, float(spots[k % spots.size()][1])))
			if left <= 0.0:
				break
			await _throw()
			k += 1
		_held = false
		var best := int(D29Save.value("hoops", 0))
		if score > best:
			D29Save.put({"hoops": score})
		AudioCues.play("counter_success")
		_ui.visible = false
		var i: int = await scene.talk.box(self, s_("title"), s_("over") % [score, maxi(best, score)] + ("\n" + s_("record") if score > best else ""), [s_("again"), s_("done")])
		scene.talk._close()
		again = i == 0
		if again:
			score = 0
			left = n_("seconds")
			_ui.visible = true
	_ui.queue_free()
	_ui = null
	ball.position = HOOP * Vector3(1, 0, 1) + Vector3(-2.0, 0.04 + R, 1.5)
	walk.filmed = false
	walk.cam.make_current()
	_cam.queue_free()
	walk.rig.play("idle", 0.2)


## He walks to the next place with the ball in his hands.
func _go(to: Vector3) -> void:
	var walk := scene.walk
	var from := walk.at
	var off := (to - from) * Vector3(1, 0, 1)
	_held = true
	walk.rig.play("sc/hold", 0.15)
	var long := clampf(off.length() / 4.5, 0.25, 1.4)
	if off.length() > 0.4:
		walk.rig.play("walk", 0.12, 1.7)
	var t := 0.0
	while t < long:
		var d := get_process_delta_time()
		t += d
		walk.put(from.lerp(to, smoothstep(0.0, 1.0, t / long)), walk.yaw)
		_face(off if off.length() > 0.4 and t < long * 0.8 else HOOP - to)
		_film(to if t > long * 0.5 else walk.at, d)
		await get_tree().process_frame
	_face(HOOP - to)
	walk.rig.play("sc/hold", 0.15)


func _face(v: Vector3) -> void:
	v.y = 0.0
	scene.walk.facing = v.normalized()
	scene.walk.rig.rotation.y = atan2(-v.x, -v.z)


## Behind him, the basket over his shoulder.
func _film(p: Vector3, delta: float) -> void:
	var way := ((HOOP - p) * Vector3(1, 0, 1)).normalized()
	var at := p - way * 3.1 + Vector3.UP * 2.0 + way.cross(Vector3.UP) * 0.85
	var want := Transform3D(Basis(), at).looking_at(p + (HOOP - p) * 0.55 + Vector3.UP * 0.55)
	_cam.global_transform = _cam.global_transform.interpolate_with(want, 1.0 - exp(-6.0 * delta))


func _throw() -> void:
	var walk := scene.walk
	var far := ((HOOP - walk.at) * Vector3(1, 0, 1)).length()
	need = clampf(0.42 + far * 0.055, 0.45, 0.86)
	good = n_("green") * clampf(1.25 - far * 0.05, 0.6, 1.1)
	_t = randf() * 0.4
	_shoot = false
	aiming = true
	_bar.visible = true
	while not _shoot and left > 0.0:
		_film(walk.at, get_process_delta_time())
		await get_tree().process_frame
	aiming = false
	if not _shoot:
		_bar.visible = false
		return
	var off := power - need
	walk.rig.play("sc/throw", 0.05)
	await _wait(0.4)
	_held = false
	_bar.visible = false
	var in_ := absf(off) <= good
	var rim := not in_ and absf(off) <= good * 2.1
	if rim:
		in_ = randf() < 0.4
	var target := HOOP
	var way := ((HOOP - walk.at) * Vector3(1, 0, 1)).normalized()
	if rim:
		target += way * 0.2 * signf(off)
	elif not in_:
		target += way * clampf(off * 4.0, -1.3, 0.75) + way.cross(Vector3.UP) * randf_range(-0.2, 0.2)
	AudioCues.play("player_punch_swing", 1.5)
	await _fly(ball.global_position, target, clampf(0.62 + far * 0.055, 0.7, 1.15))
	if rim:
		AudioCues.play("stick_block", 1.6)
		await _fly(target, HOOP if in_ else target + way * signf(off) * 0.9 + Vector3.DOWN * 0.7, 0.42, 0.5)
	if in_:
		var points := 3 if far > n_("three_from") else 2
		score += points
		AudioCues.play("cloth_change", 1.5)
		AudioCues.play("counter_success", 1.3)
		_say(s_("in") % points if not rim else s_("rim") % points)
		await _fly(HOOP, HOOP + Vector3(0, -HOOP.y + R + 0.04, 0), 0.5, 0.0)
	else:
		_say(s_("short") if off < 0.0 else s_("long"))
		var p := ball.global_position
		await _fly(p, Vector3(clampf(p.x, -12, 14.0), R + 0.04, p.z), 0.5, 0.0)
	AudioCues.play("pk_land", 1.6)


func _wait(t: float) -> void:
	while t > 0.0:
		var d := get_process_delta_time()
		t -= d
		_film(scene.walk.at, d)
		await get_tree().process_frame


func _fly(a: Vector3, b: Vector3, long: float, up := -1.0) -> void:
	if up < 0.0:
		up = 1.0 + a.distance_to(b) * 0.16
	var t := 0.0
	while t < long:
		var d := get_process_delta_time()
		t += d
		var k := minf(t / long, 1.0)
		ball.global_position = a.lerp(b, k * k if up == 0.0 else k) + Vector3.UP * up * 4.0 * k * (1.0 - k)
		ball.rotate_x(-7.0 * d)
		_film(scene.walk.at, d)
		await get_tree().process_frame


func press() -> void:
	if aiming:
		_shoot = true


func _unhandled_key_input(e: InputEvent) -> void:
	if aiming and e.is_pressed() and not e.is_echo() and not get_tree().paused and (e as InputEventKey).physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		press()


# --- the picture over it ---------------------------------------------------------------------------------------------------------------------

func _label(size: int, preset: int, y: float) -> Label:
	var l := Label.new()
	l.set_anchors_and_offsets_preset(preset)
	l.offset_top = y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(l)
	return l


func _make_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 30
	add_child(_ui)
	_top = _label(44, Control.PRESET_TOP_WIDE, 30.0)
	_word = _label(50, Control.PRESET_TOP_WIDE, 130.0)
	_bar = Control.new()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_bar.offset_left = 190
	_bar.offset_top = -200
	_bar.custom_minimum_size = Vector2(46, 400)
	_bar.size = Vector2(46, 400)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_ui.add_child(_bar)
	var b := TouchButton.new()
	b.setup(s_("shoot"), 200.0, Color(0.16, 0.42, 0.85, 0.8))
	for side: String in ["left", "right", "top", "bottom"]:
		b.set("anchor_" + side, 1.0)
	b.offset_left = -270
	b.offset_top = -270
	b.offset_right = -70
	b.offset_bottom = -70
	b.pressed.connect(press)
	_ui.add_child(b)


func _draw_bar() -> void:
	var h := 400.0
	_bar.draw_rect(Rect2(-4, -4, 54, h + 8), Color(0, 0, 0, 0.65))
	_bar.draw_rect(Rect2(0, 0, 46, h), Color(0.45, 0.16, 0.12))
	_bar.draw_rect(Rect2(0, h * (1.0 - need - good * 2.1), 46, h * good * 4.2), Color(0.75, 0.6, 0.16))
	_bar.draw_rect(Rect2(0, h * (1.0 - need - good), 46, h * good * 2), Color(0.2, 0.72, 0.3))
	_bar.draw_rect(Rect2(-12, h * (1.0 - power) - 4, 70, 8), Color.WHITE)


func _say(s: String) -> void:
	_word.text = s
	_word.modulate.a = 1.0
	var tw := _word.create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(_word, "modulate:a", 0.0, 0.4)

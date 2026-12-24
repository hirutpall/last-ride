class_name D22Dive
extends Node3D
## Draft 22: Player 1 and the lake (D22Lake). Under the parachute an icon stands over the lake;
## pressed (or F), the parachute flies there by itself (D22Chute._to_lake) and he lets go: the long
## fall, the splash and the swim of the parkour scene's hotel pool (D19Runner._dive_in,
## D19Parkour._in_pool, _step_blur; clips pk/pencilflip, dunk, swim), only heavier. Then he wades out.
## He may also walk in, jump in from a roof, or come down in it: he always swims out by himself.
##   fall(to)     from where he is down into the water      plunge(v)   he is at the surface
##   wade()       he walked in                              busy while it lasts (await)
## Numbers: [d22_lake]; blur, slow motion: [d19_parkour] pool_*.

const PULL := 14.0  # as D19Runner.GRAVITY

var walk: D22Walk
var lake: D22Lake
var state := ""        # "", "fall", "sink", "swim", "out"
var falls := 0         # tests

var _icon: TouchButton
var _icon_text: Label
var _pop := 0.0
var _t := 0.0
var _blur: ColorRect
var _flash: ColorRect
var _fall := 0.0
var _crash := 0.0
var _hit := 0.0
var _far := 0.0        # 0 = behind him, 1 = the view over the whole lake
var _film := false
var _way := Vector3.FORWARD
var _view := Vector3.ZERO
var _k := 0.0
var _dry := 0
var _hidden: Array[CanvasItem] = []


static func _l(key: String) -> float:
	return float(Config.value("d22_lake", key))


func begin(w: D22Walk) -> void:
	walk = w
	lake = w.palace.lake
	lake.walk = w
	if D19Detail.value("parkour_blur") > 0.0:
		_blur = _cover_all(Color.WHITE)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d19_speed_blur.gdshader")
		_blur.material = m
		_blur.visible = false
	_flash = _cover_all(Color(0.85, 0.97, 1.0, 0.0))
	_icon = TouchButton.new()
	_icon.setup("", _l("icon"), Color(0.05, 0.42, 0.6))
	_icon.pressed.connect(func() -> void:
		if walk.chute:
			walk.chute.to_lake())
	var drawing := Control.new()
	drawing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawing.draw.connect(_draw_icon.bind(drawing))
	_icon.add_child(drawing)
	_icon_text = Label.new()
	_icon_text.position = Vector2(-100, _l("icon") + 2)
	_icon_text.size = Vector2(_l("icon") + 200, 34)
	_icon_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_icon_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_text.add_theme_font_size_override("font_size", 26)
	_icon_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_icon_text.add_theme_constant_override("outline_size", 8)
	_icon.add_child(_icon_text)
	_icon.visible = false
	walk.ui.add_child(_icon)


func _cover_all(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = c
	walk.ui.add_child(r)
	walk.ui.move_child(r, 0)
	return r


## Somebody going head over into three waves.
func _draw_icon(c: Control) -> void:
	var s := c.size.x / 100.0
	if walk.chute and walk.chute.goal != Vector3.INF:  # (out of the palace: it glows, a parachute and an arrow)
		for k in 6:
			c.draw_arc(Vector2(50, 50) * s, (52.0 + k * 4.5) * s, 0.0, TAU, 40, Color(0.35, 0.85, 1.0, (0.55 - k * 0.09) * (0.65 + 0.35 * sin(_t * 6.0))), 5.0 * s, true)
		c.draw_arc(Vector2(50, 47) * s, 25.0 * s, PI, TAU, 24, Color.WHITE, 8.0 * s, true)
		for x: float in [26.0, 42.0, 58.0, 74.0]:
			c.draw_line(Vector2(x, 47) * s, Vector2(50, 70) * s, Color.WHITE, 2.5 * s, true)
		c.draw_circle(Vector2(50, 72) * s, 5.5 * s, Color.WHITE)
		c.draw_polyline(PackedVector2Array([Vector2(66, 66) * s, Vector2(78, 74) * s, Vector2(66, 82) * s]), Color(0.6, 0.95, 1.0), 6.0 * s, true)
		return
	var pts := func(a: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p: Vector2 in a:
			out.append(p * s)
		return out
	c.draw_circle(Vector2(37, 47) * s, 6.5 * s, Color.WHITE)
	c.draw_polyline(pts.call([Vector2(43, 41), Vector2(56, 29), Vector2(70, 21)]), Color.WHITE, 8.0 * s, true)
	c.draw_polyline(pts.call([Vector2(45, 40), Vector2(34, 36), Vector2(24, 50)]), Color.WHITE, 5.0 * s, true)
	for row in 2:
		var line := PackedVector2Array()
		for i in 25:
			line.append(Vector2(20 + i * 2.5, 66 + row * 12 + 3.5 * sin(i * 0.78 + _t * 3.0 + row)) * s)
		c.draw_polyline(line, Color(0.6, 0.93, 1.0), 4.5 * s, true)


# --- the icon ----------------------------------------------------------------------------------------------------------------

## May he let the parachute fly there now?
func can_glide() -> bool:
	return walk.chute != null and walk.chute.state == D22Chute.State.GLIDE and not walk.chute.auto and walk.chute.gliding() > 0.5 and walk.at.y > _l("lowest")


func _step_icon(real: float) -> void:
	var yes := can_glide()
	if yes and not _icon.visible:
		_pop = 0.0
		AudioCues.play("choice_tick", 1.3)
	_icon.visible = yes
	if not yes:
		return
	_pop = minf(_pop + real * 3.0, 1.0)
	var cam := walk.cam
	var goal := walk.chute.target()
	var p := goal + Vector3.UP * 4.0
	var view := walk._touch.size
	var at := cam.unproject_position(p)
	var room := Rect2(Vector2(330, 90), view - Vector2(330 + 420, 90 + 260))  # clear of the map and the buttons
	if cam.is_position_behind(p):  # turned away from it: at the side to turn to
		var local := cam.global_transform.affine_inverse() * p
		at = Vector2(room.end.x if local.x > 0.0 else room.position.x, view.y * 0.45)
	at = at.clamp(room.position, room.end)
	var size_ := (1.0 + 0.06 * sin(_t * 5.0)) * (1.0 + 0.5 * sin(_pop * PI)) * _pop
	_icon.pivot_offset = _icon.size / 2
	_icon.scale = Vector2.ONE * maxf(size_, 0.01)
	_icon.position = at - _icon.size / 2
	_icon_text.text = "%s  %d m" % [walk.chute.goal_text(), roundi(Vector2(walk.at.x - goal.x, walk.at.z - goal.z).length())]
	(_icon.get_child(2) as Control).queue_redraw()


# --- down ---------------------------------------------------------------------------------------------------------------------

func _path(secs: float, way: Callable) -> void:
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float) -> void:
		_k = k
		walk.at = way.call(k)
		walk.rig.position = walk.at, 0.0, 1.0, secs)
	await tw.finished


func _turn(d: Vector3) -> void:
	d.y = 0.0
	if d.length() < 0.05:
		return
	_way = d.normalized()
	walk.facing = _way
	walk.rig.basis = Basis(Vector3.UP, atan2(-_way.x, -_way.z))


## The whole of it, from the air; `to` = where he goes in.
func fall(to: Vector3) -> void:
	falls += 1
	walk.flying = true
	walk.running = false
	var off := walk.at
	to.y = D22Lake.SURFACE - 0.1
	var high := maxf(off.y - to.y, 1.0)
	var secs := maxf(sqrt(2.0 * high / PULL) * 1.06, 0.75)
	var long := high > 14.0
	_turn(to - off)
	state = "fall"
	_far = 0.0
	if long:
		_film = true
		walk.filmed = true
		_clear_screen()
		_view = walk.cam.position
		AudioCues.play("pk_slow_in", randf_range(0.95, 1.05))
		AudioCues.play("pk_slow_air")
		_slow(D19Parkour._f("slow"), D19Parkour._f("slow_seconds"), 0.22)
		AudioCues.play("pool_fall", _l("fall_pitch"))
	AudioCues.play("dash_whoosh", 0.8)
	walk.rig.anim.speed_scale = 1.0
	walk.rig.play("pk/pencilflip" if long else "pk/pencil", 1.0 / secs, 0.02)
	print("[D22Dive] lets go at %.0f m, falls %.1f s (d22_dive.gd fall; [d22_lake])" % [off.y, secs])
	await _path(secs, func(u: float) -> Vector3:
		return Vector3(lerpf(off.x, to.x, smoothstep(0.0, 1.0, u)), lerpf(off.y, to.y, u) + PULL * secs * secs / 2.0 * u * (1.0 - u) * minf(high / (PULL * secs * secs / 2.0), 1.12), lerpf(off.z, to.z, smoothstep(0.0, 1.0, u))))
	await plunge(clampf(0.7 + high / 45.0, 0.8, _l("heavy")))


## The water stops him deep down; he swims to the shore and wades out. `size`: 1 = as the pool.
func plunge(size: float) -> void:
	walk.flying = true
	walk.running = false
	walk.rig.anim.speed_scale = 1.0
	state = "sink"
	var at := walk.at
	walk.rig.position = at
	lake.splash(at, size)
	D19Wet.soak(walk.rig)
	walk.noise.emit(at, _l("heard") * minf(size, 1.0))
	AudioCues.play("pool_splash", lerpf(1.0, _l("splash_pitch"), clampf((size - 0.8) / 0.8, 0.0, 1.0)))
	var big := size >= 1.0
	if big:
		AudioCues.stop("pool_fall")
		AudioCues.play("pk_land_heavy", 0.6)
		AudioCues.play("pool_boom", 0.85)
		_hit = 1.0
		_crash = 1.0
		_flash.color.a = 0.55
		_slow(D19Parkour._f("pool_slow"), D19Parkour._f("pool_slow_seconds") * 1.35)
	walk.jolt(0.8 if big else 0.35, 5.0)
	var goal := _way_out()
	var middle := D22Lake.share(at) < 0.45
	var low := at + _way * (2.6 if middle else 1.0)
	low.y = D22Lake.SURFACE - 1.0 - (_l("sink") * clampf(size, 0.5, 1.0) if middle else 0.5)
	walk.rig.play("pk/dunk", 1.0 / _l("sink_seconds"))
	await _path(_l("sink_seconds"), func(q: float) -> Vector3:
		return Vector3(0, lerpf(at.y, low.y, (1.0 - exp(-4.4 * q)) / (1.0 - exp(-4.4))), 0) + Vector3(1, 0, 1) * at.lerp(low, (1.0 - exp(-2.2 * q)) / (1.0 - exp(-2.2))))
	await _swim(goal)


## He walked in up to his chest.
func wade() -> void:
	walk.running = false
	walk.rig.anim.speed_scale = 1.0
	_way = walk.facing
	lake.splash(walk.at, 0.3)
	AudioCues.play("pool_splash_2", 0.95)
	D19Wet.soak(walk.rig)
	await _swim(_way_out())


func _swim(turn_: float) -> void:
	state = "swim"
	var from := walk.at
	var up := D22Lake.point(turn_, 0.84)
	up.y = D22Lake.SURFACE - 1.05
	var long := maxf(Vector2(up.x - from.x, up.z - from.z).length(), 0.5)
	var strokes := maxf(roundf(long / 0.95 / 1.4), 1.0)
	var secs := long / D19Parkour._f("swim_speed")
	var old := _way
	var new := (up - from) * Vector3(1, 0, 1)
	walk.rig.play("pk/swim", strokes / secs)
	var heard := [0]
	await _path(secs, func(q: float) -> Vector3:
		var turned := smoothstep(0.0, minf(0.9 / secs, 1.0), q)
		var a := lerp_angle(atan2(-old.x, -old.z), atan2(-new.x, -new.z), turned)
		walk.rig.basis = Basis(Vector3.UP, a)
		var n := int(q * strokes + 0.75)
		if n != heard[0]:
			heard[0] = n
			AudioCues.play("pool_stroke", randf_range(0.9, 1.1))
			if walk.at.y > D22Lake.SURFACE - 2.0:
				lake.splash(walk.at, 0.14)
		var push := -sin(TAU * strokes * q - 0.6) * 0.16 - 0.09
		return from.lerp(up, q) * Vector3(1, 0, 1) + Vector3.UP * lerpf(from.y, up.y, pow(q, 0.8)) + new.normalized() * push * sin(PI * q))
	# He finds the ground, stands up and wades out, dripping.
	state = "out"
	_turn(new)
	lake.splash(walk.at, 0.32)
	AudioCues.play("pool_up", randf_range(0.95, 1.05))
	D19Wet.pour(walk.rig)
	if _film:
		_film = false
		walk.filmed = false
		for c in _hidden:
			if is_instance_valid(c):
				c.visible = true
		_hidden.clear()
		walk.yaw = atan2(-_way.x, -_way.z)
		walk.pitch = deg_to_rad(D22Walk._c("tilt"))
		walk._pivot = walk.at + Vector3.UP * 1.6
		D22Glide.fly(walk, walk.cam.global_transform, walk.cam, 1.1)
	var stand := D22Lake.point(turn_, 0.88)
	stand.y = D22Lake.ground(0.88)
	var a0 := walk.at
	walk.rig.play("pk/mantle", 0.9, 0.5)
	await _path(0.5, func(q: float) -> Vector3: return a0.lerp(stand, smoothstep(0.0, 1.0, q)))
	walk.rig.play("walk", 0.95)
	var steps := [0.0]
	var width := (D22Lake.point(turn_, 1.0) - D22Lake.MID * Vector3(1, 0, 1)).length()
	var wide := 0.27 * width
	await _path(wide / 1.45, func(q: float) -> Vector3:
		var k := lerpf(0.88, 1.15, q)
		if q > steps[0]:
			steps[0] += 0.34
			if k < 0.97:
				AudioCues.play("pool_stroke", 1.25)
				lake.splash(walk.at, 0.1)
			else:
				D22Walk.step_sound()
		return D22Lake.point(turn_, k) + Vector3.UP * D22Lake.ground(k))
	state = ""
	walk.flying = false
	_dry += 1
	var mine := _dry
	print("[D22Dive] out of the lake at %s (d22_dive.gd _swim, _way_out)" % str(walk.at.snapped(Vector3.ONE * 0.1)))
	get_tree().create_timer(_l("wet_seconds"), false).timeout.connect(func() -> void:
		if mine == _dry and state == "":
			D19Wet.dry(walk.rig))


## Where he gets out: rather the way the stick (or he) points, free ground, no guard beside it.
func _way_out() -> float:
	var want := walk._wish()
	if want.length() < 0.3:
		want = _way
	var best := 0.0
	var worth := -INF
	for i in 48:
		var a := TAU * i / 48.0
		var p := D22Lake.point(a, 1.15) + Vector3.UP * D22Lake.TOP
		if not walk._fits(p + Vector3.UP * 0.05):
			continue
		if D22Lake.STONES.any(func(e: Array) -> bool: return absf(wrapf(a - float(e[0]), -PI, PI)) < 0.24):
			continue
		var v := (p - walk.at) * Vector3(1, 0, 1)
		var w := v.normalized().dot(want.normalized()) * 4.0 - v.length() * 0.12
		if sin(a * 2.0 + 0.6) >= 0.1:  # reeds
			w -= 1.5
		for g: Variant in walk.enemies:
			if is_instance_valid(g) and absf(g.position.y - D22Lake.TOP) < 2.0 and g.alive() and g.position.distance_to(p) < 6.0:
				w -= 4.0
		if w > worth:
			worth = w
			best = a
	return best


# --- the picture ---------------------------------------------------------------------------------------------------------------

func _slow(factor: float, seconds: float, wait := 0.0) -> void:
	if wait > 0.0:
		await get_tree().create_timer(wait, false).timeout
	D17GameSpeed.slow("d22_dive", factor)
	await get_tree().create_timer(seconds, false, false, true).timeout
	D17GameSpeed.clear("d22_dive")


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_t += real
	_step_icon(real)
	_crash = move_toward(_crash, 0.0, real * 1.5)
	_hit = move_toward(_hit, 0.0, real * 3.5)
	_flash.color.a = move_toward(_flash.color.a, 0.0, real * 1.4)
	var want := 0.0
	if _film and state == "fall":
		want = smoothstep(0.08, 0.45, _k) * (1.0 - 0.5 * smoothstep(0.85, 0.97, _k))
	_fall = move_toward(_fall, want, real * 4.0)
	if _blur:
		var power := _fall * (D19Parkour._f("pool_blur") * _l("blur") + D19Parkour._f("blur")) + _crash * 0.12
		_blur.visible = power > 0.001
		if _blur.visible:
			var m := _blur.material as ShaderMaterial
			m.set_shader_parameter("strength", power)
			m.set_shader_parameter("clear", D19Parkour._f("blur_clear") - 0.2 * maxf(_fall, _crash))
			m.set_shader_parameter("streaks", D19Parkour._f("streaks") * _fall * 3.2)
			m.set_shader_parameter("warp", _fall * D19Parkour._f("pool_warp") + _crash * 0.12)
			m.set_shader_parameter("ripple", maxf(_hit, _crash))
			m.set_shader_parameter("ripple_power", D19Parkour._f("warp_hit") * (1.0 + 3.4 * _crash))
	if _film:
		_step_camera(delta, real)


## No buttons, map or words while the fall is shown.
func _clear_screen() -> void:
	for c: Node in walk.ui.get_children():
		if c is CanvasItem and c.visible and c != _blur and c != _flash and c != _icon:
			_hidden.append(c)
			c.visible = false


## After him, the lake far below; under water from high above, all of it (as D19RunCam does).
func _step_camera(delta: float, real: float) -> void:
	var cam := walk.cam
	var on := smoothstep(0.02, 0.45, _k) if state == "fall" else 1.0
	var behind := _way.rotated(Vector3.UP, 0.3)
	var goal := walk.at - behind * 3.1 + Vector3.UP * (1.0 + lerpf(1.3, 5.2, on))
	var side := 1.0 - exp(-6.0 * delta)
	_view.x = lerpf(_view.x, goal.x, side)
	_view.z = lerpf(_view.z, goal.z, side)
	_view.y = lerpf(_view.y, goal.y, 1.0 - exp(-15.0 * delta))
	var from := _view
	var to := walk.at + Vector3.UP * lerpf(0.9, -0.4, on) + _way * 1.0
	from.y = maxf(from.y, D22Lake.SURFACE + 1.5)
	to.y = maxf(to.y, D22Lake.SURFACE - 0.4)
	_far = move_toward(_far, 1.0 if state in ["sink", "swim"] else 0.0, real * 1.2)
	var k := smoothstep(0.0, 1.0, _far)
	from = from.lerp(D22Lake.MID - _way * 11.0 + Vector3.UP * _l("above"), k)
	to = to.lerp(D22Lake.MID.lerp(walk.at, 0.4) * Vector3(1, 0, 1) + Vector3.UP * D22Lake.TOP, k)
	var shake := (_crash * 0.35 + _fall * 0.03) * 0.25
	from += Vector3(sin(_t * 53.0), sin(_t * 61.0), sin(_t * 47.0)) * shake
	cam.position = from
	cam.basis = Basis.looking_at((to - from).normalized(), Vector3.UP if absf((to - from).normalized().y) < 0.99 else _way) * Basis(Vector3.BACK, 0.13 * sin(on * 5.0) * (1.0 - k))
	cam.fov = lerpf(cam.fov, 76.0 if state == "fall" else 62.0, 1.0 - exp(-5.0 * real))
	walk.palace.step_lights(walk.at, delta)
	walk.palace.rim.basis = Basis.from_euler(Vector3(deg_to_rad(-14.0), atan2(-_way.x, -_way.z) + 1.9, 0))

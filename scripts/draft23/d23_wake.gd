class_name D23Wake
extends Node3D
## Draft 23: from the kidnapping into the palace ([d23_wake]). The Mafia Boss has taken everybody (D20Capture);
## D19Blockade._end calls `go`: black with a title, the city is given back, scenes/palace.tscn is loaded
## (D23PalaceScene). There `begin`: Player 1 wakes up tied to a chair in a cell of the Old Prison.
##   1 through his eyes; the boss speaks and leaves with his two men; the gate shuts
##   2 he loosens the rope (D23Ask, "tap")
##   3 a guard comes by and turns his back to the bars: GRAB (timed; missed: he comes round again)
##   4 he has the key: the gate slides open, from here on he is played
## With enabled = false the old hangar (D21Hangar) comes instead. Test: scenes/palace.tscn (F6).

signal finished

const GATE := Vector3(-75.75, 0, -47.13)   # the middle of the cell's doorway (room 0 of D22Palace._rooms, south side)
const ROOM := Rect2(-78, -47.3, 4.5, 7.3)
const CHAIR := Vector3(-75.75, 0, -43.2)
const WIDE := 1.56
const HIGH := 2.7
const SLIDE := 1.32

static var curtain: CanvasLayer

var watch: D22Watch
var walk: D22Walk
var running := false
var ask: D23Ask
var step := ""      # tests
var misses := 0

var _cam: Camera3D
var _ui: CanvasLayer
var _dark: ColorRect
var _lids: Array[ColorRect] = []
var _box: D18Box
var _gate: StaticBody3D
var _ropes: Array[Node3D] = []
var _boss: D4Rig
var _men: Array[D4Rig] = []
var _guard: D4Rig
var _shot := Callable()
var _shot_t := 0.0
var _shake := 0.0
var _lamp: OmniLight3D  # faces are seen in the dark cell; gone when the scene is over
var _was_blind := false


static func on() -> bool:
	return Config.has_value("d23_wake", "enabled") and bool(Config.value("d23_wake", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d23_wake", key))


static func _s(key: String) -> String:
	return str(Config.value("d23_wake", key))


## Out of the city into the palace. The curtain hangs on the root, so nothing is seen of the change.
static func go(tree: SceneTree) -> void:
	hang(tree)
	D17GameSpeed.reset()
	AudioCues.stop_all()
	print("[D23Wake] to the palace (d23_wake.gd go; [d23_wake] scene)")
	await tree.process_frame
	await tree.process_frame  # (the title is on the screen before the loading stops the picture)
	D22Swap.to(tree, _s("scene"))


## Black, with the title.
static func hang(tree: SceneTree) -> void:
	if is_instance_valid(curtain):
		return
	curtain = CanvasLayer.new()
	curtain.name = "D23Curtain"
	curtain.layer = 120
	tree.root.add_child.call_deferred(curtain)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.add_child(back)
	for k in 2:
		var l := Label.new()
		l.text = _s("title" if k == 0 else "title_small")
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_top = -60 + k * 170
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 64 if k == 0 else 30)
		l.add_theme_color_override("font_color", Color(0.92, 0.9, 0.84) if k == 0 else Color(0.6, 0.6, 0.62))
		curtain.add_child(l)


static func lift() -> void:
	if is_instance_valid(curtain):
		curtain.queue_free()
	curtain = null


# --- the cell -------------------------------------------------------------------------------------------------------

func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	running = true
	_was_blind = watch.blind
	watch.blind = true
	walk.busy = true
	walk.filmed = true
	walk.ui.visible = false
	walk.put(CHAIR, 0.0)
	walk.busy = true
	walk.lights_at = CHAIR
	_screen()
	_bars()
	D22Doings.furniture("chair", CHAIR, Vector3.FORWARD, self)
	_boss = D20Capture.golden_boss()
	add_child(_boss)
	_give(_boss)
	for i in 2:
		var m := D20Capture.hitman(i + 7)
		add_child(m)
		D20Capture._give_pistol(m)
		_give(m)
		_men.append(m)
	_guard = D22Guard._man(1)
	add_child(_guard)
	_give(_guard)
	_guard.visible = false
	for r: D4Rig in [_boss, _guard] + _men:
		walk.palace.shape_light(r)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.86, 0.66)
	_lamp.light_energy = _f("light")
	_lamp.omni_range = 4.5
	_lamp.position = CHAIR + Vector3(0.6, 1.9, -0.9)
	add_child(_lamp)
	_cam.make_current()
	await get_tree().process_frame
	await get_tree().process_frame
	if not running:      # Draft 28: back to a later checkpoint
		return
	lift()
	await _wake()
	if running:
		await _rope()
	if running:
		await _grab()
	if running:
		await _out()


func _give(r: D4Rig) -> void:
	D21Moves.give(r)
	var c := D20Capture.new()  # hands up, aim, the boss
	c._give(r)
	c.free()


## The gate (it slides to the right, behind the wall) and bars before the cell's windows.
func _bars() -> void:
	_gate = _grid(WIDE, HIGH)
	_gate.position = GATE + Vector3(SLIDE, 0, 0)
	for w: Dictionary in walk.palace.windows:
		var p: Vector3 = w["at"]
		var out: Vector3 = w["out"]
		if p.y < 1.0 and ROOM.grow(0.4).has_point(Vector2(p.x, p.z)):
			var g := _grid(1.5, 2.1)
			g.position = p - out * D22Palace.WALL * 0.5 + Vector3.UP * 1.0
			g.rotation.y = atan2(out.x, out.z)


func _grid(wide: float, high: float) -> StaticBody3D:
	var s := D18Shapes.new()
	var n := roundi(wide / 0.17)
	for i in n + 1:
		s.cyl("iron", 0.016, high, Vector3(-wide / 2 + wide * i / n, high / 2, 0), "y", 8)
	for y: float in [0.06, high * 0.42, high - 0.06]:
		s.box("iron", Vector3(wide + 0.03, 0.05, 0.022), Vector3(0, y, 0))
	var b := StaticBody3D.new()
	b.collision_layer = D22Palace.LAYER
	b.collision_mask = 0
	var m := MeshInstance3D.new()
	m.mesh = s.mesh({"iron": D18Shapes.material(Color(0.1, 0.1, 0.115), 0.45, 0.6)})
	b.add_child(m)
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(wide, high, 0.06)
	c.shape = box
	c.position.y = high / 2
	b.add_child(c)
	add_child(b)
	return b


func _tie() -> void:
	for i in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.215
		t.outer_radius = 0.245
		t.rings = 20
		t.ring_segments = 6
		var m := MeshInstance3D.new()
		m.mesh = t
		m.material_override = D18Shapes.material(Color(0.55, 0.42, 0.25), 0.9)
		m.scale = Vector3(1.0, 1.0, 0.86)
		m.position = CHAIR + Vector3(0, 0.82 + i * 0.08, -0.03)
		m.rotation = Vector3(0.05 * (i - 1), 0, 0.06)
		add_child(m)
		_ropes.append(m)


# --- 1: waking up -----------------------------------------------------------------------------------------------------

func _wake() -> void:
	step = "wake"
	print("[D23Wake] he wakes up in the cell (d23_wake.gd; [d23_wake])")
	_tie()
	_stand(walk.rig, CHAIR, 0.0, "hg/out")
	_stand(_boss, CHAIR + Vector3(0, 0, -2.1), PI, "cap/stand")
	for i in 2:
		_stand(_men[i], CHAIR + Vector3(-1.2 + 2.4 * i, 0, -2.5), PI + 0.35 - 0.7 * i, "cap/aim")
	walk.rig.visible = false
	var eye := CHAIR + Vector3(0, 1.12, -0.14)
	_film(func(t: float) -> Array:
		var up := smoothstep(0.0, 3.0, t)
		return [eye + Vector3(0, 0.02 * sin(t * 1.3), 0), CHAIR + Vector3(0.25 * sin(t * 0.8) * (1.0 - up), lerpf(0.5, 1.5, up), -2.1), 58.0, 12.0 * (1.0 - up)])
	_dark.color.a = 0.0
	_lid(1.0)
	AudioCues.play("intro_drone")
	AudioCues.play("intro_heartbeat")
	await _pass(1.0)
	await _lid_to(1.0, 0.55, 0.5)
	await _lid_to(0.55, 1.0, 0.25)
	await _pass(0.35)
	if not running:
		return
	AudioCues.play("intro_heartbeat")
	await _lid_to(1.0, 0.0, 0.9)
	await _line("boss_1")
	if not running:
		return
	walk.rig.visible = true
	walk.rig.play("hg/wakes", 1.0, 0.0)
	_film(func(t: float) -> Array:  # past the boss's arm on Player 1
		return [CHAIR + Vector3(0.72, 1.72, -3.0 + t * 0.05), CHAIR + Vector3(-0.05, 0.95, -0.1), 38.0, -4.0])
	await _line("boss_2")
	if not running:
		return
	_film(func(t: float) -> Array:
		return [CHAIR + Vector3(0.55, 1.0 + t * 0.015, -1.25), CHAIR + Vector3(0, 1.12, 0), 40.0, 5.0])
	await _line("you_1")
	if not running:
		return
	_boss.play("cap/order", 1.0, 0.0)
	_film(func(t: float) -> Array:
		return [CHAIR + Vector3(0.95 - t * 0.04, 1.05, 0.35), CHAIR + Vector3(0, 1.42, -2.1), 44.0, 6.0])
	await _line("boss_3")
	if not running:
		return
	await _line("boss_4")
	if not running:
		return
	# They leave, the boss first.
	_boss.play("cap/stroll", 1.3)
	_film(func(t: float) -> Array:
		return [CHAIR + Vector3(-1.75, 1.75 + t * 0.05, 1.3), CHAIR + Vector3(0.1, 1.05, -2.4), 58.0, 3.0])
	var t := 0.0
	while t < 3.3 and running:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		_go(_boss, [Vector3(-75.75, 0, -48.6), Vector3(-70, 0, -49)], 1.5 * dt)
		for i in 2:
			if t > 0.7 + 0.9 * i:
				if _men[i].current() != "hg/round":
					_men[i].play("hg/round", 1.2)
				_go(_men[i], [Vector3(-75.75, 0, -46.3), Vector3(-75.75, 0, -48.6), Vector3(-70, 0, -49)], 1.6 * dt)
	if not running:
		return
	# From outside: the gate shuts before him.
	for r: D4Rig in [_boss] + _men:
		r.visible = false
	walk.rig.play("hg/tied")
	_film(func(q: float) -> Array:
		return [GATE + Vector3(0.35, 1.5, -1.5 - q * 0.05), CHAIR + Vector3(0, 0.95, 0), 46.0, 0.0])
	await _slide(SLIDE, 0.0, 0.55)
	AudioCues.play("door_slam", 1.35)
	AudioCues.play("blade_clash", 0.55)
	_shake = 0.03
	await _pass(1.5)


# --- 2: the rope ----------------------------------------------------------------------------------------------------------

func _rope() -> void:
	step = "rope"
	_film(func(t: float) -> Array:
		return [CHAIR + Vector3(-1.35, 1.25, -1.7 + 0.05 * sin(t)), CHAIR + Vector3(0.1, 0.95, 0), 52.0, 0.0])
	while running:
		walk.rig.play("hg/tied")
		ask.ask(_s("rope_word"), _f("rope_seconds"), "tap")
		var pull := 0.0
		var good := [false, false]
		ask.answered.connect(func(g: bool) -> void:
			good[0] = true
			good[1] = g, CONNECT_ONE_SHOT)
		while running and not good[0]:
			await get_tree().process_frame
			pull -= get_process_delta_time()
			if pull <= 0.0:
				pull = 0.36
				walk.rig.play("hg/strain", 1.2, 0.0)
				AudioCues.play("hit_cloth", randf_range(1.2, 1.5))
		if not running:
			return
		if good[1]:
			break
		misses += 1
		await _pass(0.8)
	for r in _ropes:
		r.queue_free()
	_ropes.clear()
	AudioCues.play("hit_cloth", 0.8)
	walk.rig.play("hg/free", 1.0, 0.0)
	await _pass(1.3)


# --- 3: the guard at the bars ---------------------------------------------------------------------------------------------------

func _grab() -> void:
	step = "grab"
	var he := GATE + Vector3(0.62, 0, 0.62)   # beside the doorway, behind the wall
	_stand(walk.rig, he, 0.0, "hg/wait")
	walk.lights_at = GATE
	_lamp.position = GATE + Vector3(0.7, 2.0, -1.5)
	var stop_ := GATE + Vector3(0, 0, -0.24)
	_film(func(t: float) -> Array:
		return [GATE + Vector3(-0.85, 1.55, 2.6 - t * 0.03), GATE + Vector3(0.15, 1.15, -0.3), 50.0, 0.0])
	while running:
		_stand(_guard, Vector3(-72.6, 0, -49.0), PI / 2, "hg/round")
		var t := 0.0
		while running and not _go(_guard, [Vector3(-75.4, 0, -48.6), stop_], 1.35 * get_process_delta_time()):
			await get_tree().process_frame
			t += get_process_delta_time()
			if t > 8.0:
				break
		if not running:
			return
		_guard.play("hg/watch")
		var from := _guard.rotation.y
		for k in 10:  # his back to the bars
			_guard.rotation.y = lerp_angle(from, 0.0, (k + 1) / 10.0)
			await _pass(0.025)
		_guard.position = stop_
		if not running:
			return
		ask.ask(_s("grab_word"), _f("grab_seconds"))
		D17GameSpeed.slow("d23_wake", 0.45)
		var good: bool = await ask.answered
		D17GameSpeed.clear("d23_wake")
		if not running:
			return
		if good:
			break
		misses += 1
		_guard.play("hg/round")
		var m := 0.0
		while running and m < 2.6:  # he walks on; he comes back
			await get_tree().process_frame
			m += get_process_delta_time()
			_go(_guard, [Vector3(-75.75, 0, -48.8), Vector3(-72.0, 0, -49.0)], 1.35 * get_process_delta_time())
	if not running:
		return
	step = "choke"
	AudioCues.play("dash_whoosh", 1.2)
	var tw := create_tween()
	tw.tween_property(walk.rig, "position", GATE + Vector3(0, 0, 0.2), 0.14)
	walk.rig.rotation.y = 0.0
	walk.rig.play("hg/choke", 1.0, 0.0)
	_guard.play("hg/choked", 1.0, 0.0)
	_film(func(t: float) -> Array:
		return [GATE + Vector3(1.35 - t * 0.1, 1.45, -1.55), GATE + Vector3(0, 1.3 - 0.12 * smoothstep(1.3, 2.0, t), -0.1), 48.0, 5.0])
	await _pass(0.16)
	AudioCues.play("fin_grab")
	_shake = 0.02
	await _pass(0.4)
	AudioCues.play("grab_grunt", 0.75)
	await _pass(1.02)
	if not running:
		return
	walk.rig.play("hg/use", 0.8, 0.0)   # the key from his belt, before he falls
	var a := _guard.position
	var fall := create_tween().set_parallel()
	fall.tween_property(_guard, "position", a + Vector3(0.35, 0, -0.62), 0.6)
	fall.tween_property(_guard, "rotation:y", PI / 2, 0.45)   # he slides down along the wall, not through the bars
	await _pass(0.62)
	AudioCues.play("knockdown", 0.6)
	await _pass(0.5)
	_guard.play("hg/asleep")


# --- 4: out ---------------------------------------------------------------------------------------------------------------------------------

func _out() -> void:
	step = "out"
	var stand := GATE + Vector3(-0.1, 0, 0.95)
	_stand(walk.rig, stand, 0.0, "hg/use")
	_film(func(t: float) -> Array:
		return [stand + Vector3(0.75, 1.6, 2.1 - t * 0.1), GATE + Vector3(0, 1.1, -0.6), 52.0, 0.0])
	AudioCues.play("fin_joint_crack", 1.5)
	await _pass(0.45)
	AudioCues.play("blade_clash", 0.5)
	await _slide(0.0, SLIDE, 0.8)
	await _pass(0.2)
	if running:
		_finish(true)


## (SKIP and SKIP AREA too.)
func skip() -> void:
	if running:
		_finish(false)


func _finish(glide: bool) -> void:
	running = false
	step = "over"
	D17GameSpeed.clear("d23_wake")
	ask.stop()
	for r in _ropes:
		r.queue_free()
	_ropes.clear()
	for r: D4Rig in [_boss] + _men:
		r.queue_free()
	_men.clear()
	_gate.position = GATE + Vector3(SLIDE, 0, 0)
	if not glide:  # as if all of it had happened
		_guard.visible = true
		_guard.position = GATE + Vector3(0.35, 0, -0.86)
		_guard.rotation.y = PI / 2
		_guard.play("hg/asleep")
	walk.rig.visible = true
	walk.put(GATE + Vector3(-0.1, 0, 0.95), 0.0)
	walk.rig.play("idle")
	walk.lights_at = Vector3.INF
	walk.filmed = false
	walk.ui.visible = true
	watch.blind = _was_blind
	if glide:
		D22Glide.fly(walk, _cam.global_transform, walk.cam, 0.6)
	else:
		walk.cam.make_current()
	_lamp.queue_free()
	_cam.queue_free()
	_cam = null
	_ui.queue_free()
	if is_instance_valid(_box):
		_box.queue_free()
	set_process(false)
	print("[D23Wake] out of the cell, misses %d (d23_wake.gd _finish)" % misses)
	finished.emit()


# --- tools --------------------------------------------------------------------------------------------------------------------------------------

func _stand(r: D4Rig, at: Vector3, turn: float, clip: String) -> void:
	r.visible = true
	r.position = at
	r.rotation = Vector3(0, turn, 0)
	r.play(clip, 1.0, 0.0)


## One step along the places; true when he is at the last one. The place he goes to next is kept in the rig.
func _go(r: D4Rig, way: Array, far: float) -> bool:
	var key := "way%d" % hash(way)
	var i: int = r.get_meta("leg", 0) if r.get_meta("way", "") == key else 0
	r.set_meta("way", key)
	if i >= way.size():
		return true
	var to: Vector3 = way[i]
	var d := (to - r.position) * Vector3(1, 0, 1)
	if d.length() <= far:
		r.position = to
		i += 1
	else:
		r.position += d.normalized() * far
		r.rotation.y = lerp_angle(r.rotation.y, atan2(-d.x, -d.z), minf(far * 6.0, 1.0))
	r.set_meta("leg", i)
	if i >= way.size():
		r.set_meta("way", "")
		return true
	return false


func _slide(from: float, to: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(x: float) -> void: _gate.position = GATE + Vector3(x, 0, 0), from, to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished


func _line(key: String) -> void:
	var l: Array = (Config.value("d23_wake", "lines") as Dictionary)[key]
	_box.say(str(l[0]), str(l[1]), float(l[2]))
	await _box.done


func _pass(seconds: float) -> void:
	var t := 0.0
	while t < seconds and running:
		await get_tree().process_frame
		t += get_process_delta_time()


func _film(shot: Callable) -> void:
	_shot = shot
	_shot_t = 0.0
	_process(0.0)


func _process(delta: float) -> void:
	if _cam == null or not _shot.is_valid():
		return
	_shot_t += delta
	_shake = maxf(_shake - delta * 0.08, 0.0)
	var s: Array = _shot.call(_shot_t)
	var from: Vector3 = s[0]
	var to: Vector3 = s[1]
	_cam.position = from + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
	_cam.look_at(to, Vector3.UP.rotated((to - from).normalized(), deg_to_rad(float(s[3]))))
	_cam.fov = s[2]


func _lid(shut: float) -> void:
	if not is_instance_valid(_dark):  # (skipped: _finish took it away)
		return
	var h := _dark.size.y if _dark.size.y > 0.0 else 1080.0
	_lids[0].offset_bottom = h * 0.5 * shut
	_lids[1].offset_top = -h * 0.5 * shut


func _lid_to(from: float, to: float, seconds: float) -> void:
	if not running:
		return
	var tw := create_tween()
	tw.tween_method(_lid, from, to, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _screen() -> void:
	_cam = Camera3D.new()
	_cam.environment = walk.cam.environment
	_cam.near = 0.05
	_cam.far = walk.cam.far
	add_child(_cam)
	_ui = CanvasLayer.new()
	_ui.layer = 38
	add_child(_ui)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(b)
		_lids.append(b)
	ask = D23Ask.new()
	_ui.add_child(ask)
	_dark = ColorRect.new()
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.color = Color.BLACK
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_dark)
	_box = D18Box.new()
	add_child(_box)
	var b := Button.new()
	b.text = _s("skip")
	b.focus_mode = Control.FOCUS_NONE
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -190
	b.offset_right = -30
	b.offset_top = 24
	b.offset_bottom = 84
	b.add_theme_font_size_override("font_size", 26)
	b.modulate.a = 0.7
	b.pressed.connect(skip)
	_ui.add_child(b)

class_name D23Free
extends Node3D
## Draft 23, event 2 part 0: the first floor. Player 1 walks by himself down a dark row of cells, Arjun and Kiran
## behind him; he opens two gates, frees Vikram and Sameer from their chairs, and leads all four through the door at
## the end; there D23Escape goes on with its first step ("found"). No enemies here, nothing is timed.
## D23Escape.play_from makes it (`begin`), calls `step` every frame and waits for `finished`. Words, numbers: [d23_free].
## enabled = false: the event begins with both already free. Alone: scenes/test/escape.tscn (F6).

signal finished

const END := 60.0       # the door at the end (z); he walks towards -z
const START := 83.4
const WIDE := 1.6
const HIGH := 3.2
const DOOR := 0.72      # half width of a cell's doorway
## Cells: which side, middle (z), who sits in it.
const CELLS := [[-1.0, 76.0, "v"], [1.0, 67.6, "s"]]
const BODY := 0.32

var e: D23Escape
var freed := {}
var open_ := {}
var at := Vector3(0, 0, START)   # Player 1
var yaw := 0.0                   # of the camera
var pitch := 0.0
var over := false
var stick := Vector2.ZERO        # tests
var running_ := false            # tests: RUN is held

var _touch: TouchControls
var _run: TouchButton
var _do: TouchButton
var _word: Label
var _goal: Label
var _ui: CanvasLayer
var _gates: Array[Node3D] = []
var _chairs := {}
var _ropes := {}
var _busy := false
var _shot: Array = []            # [from, to] while he does something
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _trail: Array = []           # [place, metres so far]
var _line: Array = []            # who follows, in this order: {who, d}
var _face := 0.0
var _foot := 0.0
var _what := {}                  # what the button does now


static func on() -> bool:
	return Config.has_value("d23_free", "enabled") and bool(Config.value("d23_free", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d23_free", key))


static func _s(key: String) -> String:
	return str(Config.value("d23_free", key))


# --- the row of cells -------------------------------------------------------------------------------------------------

## Called while the event is loaded, so that nothing stops later.
func build(event: D23Escape) -> void:
	e = event
	var y := e.yard
	y._open()
	y._b("floor", Vector3(-5.6, -0.3, END - 0.3), Vector3(5.6, 0, 88.3))
	y._b("stone", Vector3(-5.6, HIGH, END - 0.3), Vector3(5.6, HIGH + 0.2, 88.3))
	y._across(WIDE, END, 0.85, 2.4)
	y._b("black", Vector3(-1.2, 0, END - 1.6), Vector3(1.2, 3.0, END - 1.5))
	y._b("wall", Vector3(-WIDE, 0, 87.9), Vector3(WIDE, HIGH, 88.2))
	for c: Array in CELLS:
		var q: float = c[0]
		var z: float = c[1]
		for w: Array in [[END, z - DOOR, 0.0], [z + DOOR, 88.2, 0.0], [z - DOOR, z + DOOR, 2.35]]:
			y._b("wall", Vector3(q * WIDE, w[2], w[0]), Vector3(q * (WIDE + 0.3), HIGH, w[1]))
		for u: float in [-1.0, 1.0]:
			y._b("iron", Vector3(q * (WIDE - 0.05), 0, z + u * DOOR - 0.05), Vector3(q * (WIDE + 0.33), 2.4, z + u * DOOR + 0.05))
			y._b("wall", Vector3(q * (WIDE + 0.3), 0, z + u * 2.0), Vector3(q * 5.3, HIGH, z + u * 2.3))
		y._b("iron", Vector3(q * (WIDE - 0.05), 2.32, z - DOOR), Vector3(q * (WIDE + 0.33), 2.42, z + DOOR))
		y._b("wall", Vector3(q * 5.0, 0, z - 2.3), Vector3(q * 5.3, HIGH, z + 2.3))
		# A small barred window high up, the moon behind it; a plank to sleep on.
		y._b("moon", Vector3(q * 4.97, 2.0, z - 0.45), Vector3(q * 5.0, 2.6, z + 0.45))
		for k in 5:
			y._s.cyl("iron", 0.018, 0.64, Vector3(q * 4.94, 2.3, z - 0.36 + k * 0.18), "y", 6)
		y._b("wood", Vector3(q * 3.2, 0.42, z + 1.25), Vector3(q * 4.95, 0.5, z + 1.95))
		for x: float in [3.3, 4.8]:
			y._b("iron", Vector3(q * x, 0, z + 1.3), Vector3(q * (x + 0.06), 0.42, z + 1.9))
	for d: Array in [[1.0, 81.5], [1.0, 75.5], [-1.0, 68.6], [-1.0, 63.6], [1.0, 63.0]]:  # shut iron doors
		var q: float = d[0]
		y._b("rust", Vector3(q * (WIDE - 0.07), 0, d[1] - 0.6), Vector3(q * WIDE, 2.2, d[1] + 0.6))
		y._b("iron", Vector3(q * (WIDE - 0.09), 1.45, d[1] - 0.2), Vector3(q * WIDE, 1.65, d[1] + 0.2))
	for x: float in [-1.35, -1.18]:
		y._s.cyl("rust", 0.05, 27.6, Vector3(x, HIGH - 0.13, 74.1), "z", 8)
	for c: Array in [[1.25, 78.6, 0.55], [-1.2, 71.3, 0.6], [-1.25, 86.6, 0.7]]:
		y._b("crate", Vector3(c[0] - c[2] / 2, 0, c[1] - c[2] / 2), Vector3(c[0] + c[2] / 2, c[2], c[1] + c[2] / 2))
	var n := y._close("block")
	y._lamp(n, Vector3(0, 2.95, 83.0), 6.5, 1.15)
	y._lamp(n, Vector3(0, 2.95, 72.0), 7.0, 1.15)
	y._lamp(n, Vector3(0, 2.7, END + 0.9), 5.5, 1.3, Color(1.0, 0.5, 0.26))
	for c: Array in CELLS:
		y._lamp(n, Vector3(c[0] * 4.3, 2.35, c[1]), 5.0, 1.3, Color(0.6, 0.74, 1.0), false)
		var s := D18Shapes.new()
		for i in 9:
			s.cyl("iron", 0.018, 2.3, Vector3(0, 1.17, -DOOR + i * DOOR / 4.0), "y", 6)
		for h: float in [0.06, 1.0, 1.25, 2.28]:
			s.box("iron", Vector3(0.026, 0.05, DOOR * 2.0), Vector3(0, h, 0))
		s.box("rust", Vector3(0.09, 0.25, 0.16), Vector3(0, 1.12, DOOR - 0.1))
		var g := y._thing(s, "block")
		g.position = Vector3(c[0] * (WIDE + 0.15), 0, c[1])
		_gates.append(g)
	n.visible = false


## Where one can stand (x0, z0, x1, z1); a shut gate is a wall.
func _free(p: Vector3) -> bool:
	if absf(p.x) <= WIDE - BODY and p.z >= END - 0.6 and p.z <= 87.9 - BODY:
		return not _in_crate(p)
	for i in CELLS.size():
		var q: float = CELLS[i][0]
		var x := p.x * q
		var z := p.z - float(CELLS[i][1])
		if open_.has(i) and x > 0.0 and x < WIDE + 0.7 and absf(z) < DOOR - BODY * 0.75:
			return true
		if x > WIDE + 0.3 + BODY and x < 5.0 - BODY and z > -2.0 + BODY and z < 1.25 - BODY:
			return Vector2(x - 3.7, z).length() > 0.55 or freed.has(CELLS[i][2])
	return false


func _in_crate(p: Vector3) -> bool:
	for c: Array in [[1.25, 78.6, 0.55], [-1.2, 71.3, 0.6], [-1.25, 86.6, 0.7]]:
		if absf(p.x - c[0]) < c[2] / 2 + BODY and absf(p.z - c[1]) < c[2] / 2 + BODY:
			return true
	return false


# --- the beginning ----------------------------------------------------------------------------------------------------

func begin() -> void:
	e.yard.show_rooms(["block"])
	e.yard.rest()
	e.yard.moon.visible = false
	for who: String in e.men:
		(e.men[who] as D23Film.Man).node.visible = who in ["p", "a", "k", "v", "s"]
	for who: String in ["p", "a", "k", "v", "s"]:
		_man(who).rig.scale = Vector3.ONE
		_man(who).rig.anim.speed_scale = 1.0
		e.armed(who, false)
	for c: Array in CELLS:
		var p := _seat(c)
		var to := Vector3(-float(c[0]), 0, 0)
		var m := _man(c[2])
		m.node.position = p
		m.node.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
		m.rig.play("hg/tied")
		_chairs[c[2]] = D22Doings.furniture("chair", p, to, self)
		_ropes[c[2]] = _tie(p, to)
	for k in 44:  # the friends stand behind him
		var z := START + 4.3 - k * 0.1
		_trail.append([Vector3(0, 0, z), k * 0.1])
	at = _trail[-1][0]
	for who: String in ["a", "k"]:
		_line.append({"who": who, "d": 0.0})
		_man(who).node.position = Vector3(-0.4 if who == "a" else 0.4, 0, at.z + (3.2 if who == "a" else 4.0))
		_man(who).node.rotation = Vector3.ZERO
	_screen()
	e.ask.visible = false
	e.cam.make_current()
	_eye = Vector3.INF
	_camera(1.0)
	e.create_tween().set_ignore_time_scale(true).tween_property(e._dark, "color:a", 0.0, 1.0)
	AudioCues.play("intro_drone")
	print("[D23Free] the first floor: he walks and frees them himself (d23_free.gd begin; [d23_free])")
	await _talk("begin")


func _man(who: String) -> D23Film.Man:
	return e.men[who]


static func _seat(c: Array) -> Vector3:
	return Vector3(float(c[0]) * 3.7, 0, float(c[1]))


func _tie(p: Vector3, to: Vector3) -> Array:
	var out := []
	for k in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.215
		t.outer_radius = 0.245
		t.rings = 20
		t.ring_segments = 6
		var m := MeshInstance3D.new()
		m.mesh = t
		m.material_override = D18Shapes.material(Color(0.55, 0.42, 0.25), 0.9)
		m.scale = Vector3(1.0, 1.0, 0.86)
		m.position = p + to * 0.03 + Vector3.UP * (0.82 + k * 0.08)
		m.rotation = Vector3(0.05 * (k - 1), atan2(-to.x, -to.z), 0.06)
		add_child(m)
		out.append(m)
	return out


func _screen() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 80
	add_child(_ui)
	_touch = TouchControls.new()
	_ui.add_child(_touch)
	_touch.look_dragged.connect(func(r: Vector2) -> void:
		yaw -= r.x * 0.005
		pitch = clampf(pitch - r.y * 0.004, -0.5, 0.45))
	_run = TouchButton.new()
	_run.setup(_s("text_run"), 170.0, Color(0.15, 0.42, 0.27))
	_do = TouchButton.new()
	_do.setup("", 210.0, Color(0.12, 0.4, 0.75))
	for b: Array in [[_run, 90, 80], [_do, 300, 90]]:
		var c: TouchButton = b[0]
		c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		c.offset_right = -b[1]
		c.offset_left = c.offset_right - c.custom_minimum_size.x
		c.offset_bottom = -b[2]
		c.offset_top = c.offset_bottom - c.custom_minimum_size.y
		_ui.add_child(c)
	_do.pressed.connect(act)
	_do.visible = false
	_word = Label.new()
	_word.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.add_theme_font_size_override("font_size", 34)
	_word.add_theme_color_override("font_outline_color", Color.BLACK)
	_word.add_theme_constant_override("outline_size", 8)
	_do.add_child(_word)
	_goal = Label.new()
	_goal.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_goal.offset_top = 26
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal.add_theme_font_size_override("font_size", 32)
	_goal.add_theme_color_override("font_outline_color", Color.BLACK)
	_goal.add_theme_constant_override("outline_size", 10)
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_goal)


# --- every frame ------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	if over:
		return
	delta = minf(delta, 0.05)
	e._line_left -= delta
	if e._line_left <= 0.0 and e._line.text != "":
		e._line.text = ""
	if not _busy:
		_walk(delta)
	_follow(delta)
	_camera(delta)
	_offer()
	_goal.text = _s("goal").replace("%d", str(freed.size())) if freed.size() < CELLS.size() else _s("goal_door")


func _walk(delta: float) -> void:
	var v := _touch.move_vector + stick + Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	v = v.limit_length(1.0)
	var way := Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw)
	var fast := running_ or _run.held or Input.is_physical_key_pressed(KEY_SHIFT)
	var pace := (_f("run") if fast else _f("walk")) * v.length()
	var m := _man("p")
	var before := at
	if pace > 0.1:
		var go := way.normalized() * pace * delta
		for part: Vector3 in [Vector3(go.x, 0, 0), Vector3(0, 0, go.z)]:  # along a wall he slides
			if _free(at + part):
				at += part
		_face = lerp_angle(_face, atan2(-way.x, -way.z), 1.0 - exp(-11.0 * delta))
		if absf(v.x) > 0.2 and v.y < 0.3:  # the camera comes round behind him
			yaw = lerp_angle(yaw, _face, 1.0 - exp(-1.6 * delta))
	var gone := before.distance_to(at)
	_clip(m, gone / delta)
	_steps(gone)
	if gone > 0.0:
		var last: Array = _trail[-1]
		var d := (last[0] as Vector3).distance_to(at)
		if d > 0.05:
			_trail.append([at, float(last[1]) + d])
	m.node.position = at
	m.node.rotation = Vector3(0, _face, 0)
	if at.z < END + 0.35 and freed.size() == CELLS.size():
		done()
	elif at.z < END + 0.35:
		at.z = END + 0.35
		if e._line_left <= 0.0:
			e.say("Arjun", _s("not_yet"), 2.4)


func _clip(m: D23Film.Man, pace: float, hurt := false) -> void:
	var clip := "jl/stand" if pace < 0.25 else (D35Moves.jog() if m.rig.anim.has_animation(D35Moves.jog()) else "hg/run") if pace > 2.4 else "walk"
	if m.rig.current() != clip:
		m.rig.play(clip)
	m.rig.anim.speed_scale = 1.0 if clip == "jl/stand" else clampf(pace / (D35Moves.jog_pace() if clip == "d35/jog" else float(D21Moves.PACE["run"]) if clip == "hg/run" else 1.4), 0.5, 2.2)
	# The two hurt ones bend forward and drop onto one leg at every other step.
	var c := m.rig.anim.current_animation_position / maxf(m.rig.length_of(clip), 0.1) * TAU
	m.node.rotation.x = -0.13 if hurt else 0.0
	m.node.rotation.z = (0.05 + 0.07 * sin(c)) if hurt and pace >= 0.25 else 0.0


func _steps(gone: float) -> void:
	_foot += gone
	if _foot > 0.78:
		_foot = 0.0
		AudioCues.play("pk_step", randf_range(0.6, 0.7))


func _place(d: float) -> Vector3:
	var i := _trail.size() - 1
	while i > 0 and float(_trail[i][1]) > d:
		i -= 1
	var a: Array = _trail[i]
	var b: Array = _trail[mini(i + 1, _trail.size() - 1)]
	return (a[0] as Vector3).lerp(b[0], clampf((d - float(a[1])) / maxf(float(b[1]) - float(a[1]), 0.001), 0.0, 1.0))


## One behind the other on his own trail, a little to the left and right of it.
func _follow(delta: float) -> void:
	for i in _line.size():
		var f: Dictionary = _line[i]
		var m := _man(f["who"])
		var hurt: bool = f["who"] in ["v", "s"]
		var want := float(_trail[-1][1]) - (_f("camera") + 0.5 + _f("gap") * i)   # (behind the camera: they never fill the picture)
		f["d"] = maxf(move_toward(float(f["d"]), want, (_f("run") + 0.6) * delta), float(f["d"]))
		var to := _place(f["d"])
		var side := 0.32 if i % 2 == 0 else -0.32
		for q: float in [side, 0.0]:
			if _free(to + Vector3(q, 0, 0)):
				to.x += q
				break
		var away := (m.node.position - at) * Vector3(1, 0, 1)   # not into him when he comes back
		if away.length() < 0.75:
			var push := to + (away.normalized() if away.length() > 0.05 else Vector3.RIGHT) * (0.75 - away.length()) * 2.0
			if _free(push):
				to = push
		var before := m.node.position
		var off := to - before
		var pace := clampf(off.length() * 3.0, 0.0, 4.4)
		if off.length() < 0.12:
			pace = 0.0
		m.node.position = before.move_toward(to, pace * delta)
		var r := m.node.rotation.y
		if pace > 0.3:
			r = lerp_angle(r, atan2(-off.x, -off.z), 1.0 - exp(-9.0 * delta))
		m.node.rotation.y = r
		_clip(m, pace, hurt)


func _camera(delta: float) -> void:
	var eye: Vector3
	var look: Vector3
	if _shot.is_empty():
		var way := Basis(Vector3.UP, yaw) * Vector3(0.45, 0, 1).normalized()
		look = at + Vector3.UP * (1.35 + pitch)
		var far := 0.0
		while far < _f("camera") and _sees(at + way * (far + 0.1)):
			far += 0.1
		eye = at + way * far + Vector3.UP * (1.75 - pitch * 0.8 + maxf(1.1 - far, 0.0) * 0.35)
		look += Basis(Vector3.UP, yaw) * Vector3(0, 0, -1.6)
	else:
		eye = _shot[0]
		look = _shot[1]
	if _eye == Vector3.INF:
		_eye = eye
		_look = look
	var k := 1.0 - exp(-(3.5 if not _shot.is_empty() else 9.0) * delta)
	_eye = _eye.lerp(eye, k)
	_look = _look.lerp(look, k)
	e.cam.position = _eye
	e.cam.look_at(e.to_global(_look), Vector3.UP)
	e.cam.fov = 60.0
	for f: Dictionary in _line:  # nobody right before the lens
		_man(f["who"]).node.visible = _man(f["who"]).node.position.distance_to(_eye * Vector3(1, 0, 1)) > 0.75


## Is this place inside the hallway or an open cell? (for the camera: nearer to the walls than a man)
func _sees(p: Vector3) -> bool:
	if absf(p.x) < WIDE - 0.14 and p.z < 87.8 and p.z > END:
		return true
	for c: Array in CELLS:
		var x := p.x * float(c[0])
		var z := absf(p.z - float(c[1]))
		if x > 0.0 and x < WIDE + 0.5 and z < DOOR - 0.12 or x > WIDE + 0.4 and x < 4.88 and z < 1.88:
			return true
	return false


# --- the button -------------------------------------------------------------------------------------------------------

func _offer() -> void:
	_what = {}
	if not _busy:
		for i in CELLS.size():
			var c: Array = CELLS[i]
			if not open_.has(i) and at.distance_to(Vector3(float(c[0]) * WIDE, 0, c[1])) < _f("reach"):
				_what = {"text": _s("text_open"), "do": _open_gate.bind(i)}
			elif open_.has(i) and not freed.has(c[2]) and at.distance_to(_seat(c)) < _f("reach"):
				_what = {"text": _s("text_free"), "do": _set_free.bind(i)}
	_do.visible = not _what.is_empty()
	if _do.visible:
		_word.text = _what["text"]


func act() -> void:
	if not _what.is_empty() and not _busy:
		(_what["do"] as Callable).call()


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed and not ev.is_echo() and ev.physical_keycode == KEY_SPACE and not over:
		act()


func _hands(m: D23Film.Man, clip: String) -> void:
	m.rig.anim.speed_scale = 1.0
	m.rig.play(clip, 1.0, 0.0)


func _turn_to(p: Vector3) -> void:
	_face = atan2(-(p.x - at.x), -(p.z - at.z))
	_man("p").node.rotation.y = _face


func _open_gate(i: int) -> void:
	_busy = true
	var c: Array = CELLS[i]
	var q: float = c[0]
	var lock := Vector3(q * (WIDE + 0.15), 1.1, float(c[1]) + 0.5)
	at = Vector3(q * (WIDE - 0.5), 0, float(c[1]) + 0.35)
	create_tween().tween_property(_man("p").node, "position", at, 0.25)
	_turn_to(lock)
	_hands(_man("p"), "hg/use")
	_shot = [Vector3(-q * 0.9, 1.75, float(c[1]) + 1.9), Vector3(q * 2.2, 1.15, float(c[1]))]
	AudioCues.play("fin_joint_crack", 1.5)
	await _pass(0.65)
	AudioCues.play("blade_clash", 0.5)
	var g := _gates[i]
	var tw := create_tween()
	tw.tween_property(g, "position:z", float(c[1]) - DOOR * 1.95, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _pass(0.9)
	AudioCues.play("door_slam", 1.35)
	open_[i] = true
	_shot = []
	yaw = -q * PI / 2   # he looks into the cell
	_busy = false
	_talk("see_" + str(c[2]))
	print("[D23Free] gate %d is open (d23_free.gd _open_gate)" % i)


func _set_free(i: int) -> void:
	_busy = true
	var c: Array = CELLS[i]
	var q: float = c[0]
	var who: String = c[2]
	var seat := _seat(c)
	var m := _man(who)
	at = seat + Vector3(-q * 0.35, 0, -0.85)
	create_tween().tween_property(_man("p").node, "position", at, 0.3)
	_turn_to(seat)
	_shot = [seat + Vector3(-q * 1.55, 1.45, 0.75), seat + Vector3(0, 0.95, -0.3)]
	_hands(_man("p"), "hg/use")
	AudioCues.play("cloth_change")
	await _pass(0.8)
	for r: Node3D in _ropes[who]:
		r.queue_free()
	_ropes.erase(who)
	AudioCues.play("hit_cloth", 0.8)
	_hands(m, "hg/free")
	await _pass(1.1)
	# He gets up from the chair, and nearly falls.
	var stand := seat + Vector3(-q * 0.62, 0, 0.1)
	_hands(m, "jl/getup")
	create_tween().tween_property(m.node, "position", stand, 0.9)
	_hands(_man("p"), "jl/stand")
	await _pass(0.95)
	AudioCues.play("grab_grunt", 0.8)
	_hands(m, "jl/speak")
	m.node.rotation = Vector3(-0.13, atan2(-(at.x - stand.x), -(at.z - stand.z)), 0)
	_turn_to(stand)
	_shot = [seat + Vector3(q * 0.75, 1.62, 1.35), stand.lerp(at, 0.5) + Vector3(0, 1.42, 0)]
	await _talk("free_" + who)
	freed[who] = true
	_trail.append([at, float(_trail[-1][1]) + 0.05])
	_line.append({"who": who, "d": float(_trail[-1][1]) - 0.05})
	_shot = []
	yaw = q * PI / 2 * 0.999   # back out through the gate
	_busy = false
	print("[D23Free] %s is free (d23_free.gd _set_free)" % who)
	if freed.size() == CELLS.size():
		_talk("both")


func _pass(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## [who, words, seconds], one after the other; he may walk meanwhile. New words cut off the old ones.
var _said := 0

func _talk(key: String) -> void:
	_said += 1
	var mine := _said
	for l: Array in (Config.value("d23_free", "lines") as Dictionary).get(key, []):
		if over or mine != _said:
			return
		e.say(str(l[0]), str(l[1]), float(l[2]))
		await _pass(float(l[2]) + 0.15)


# --- on with the event -------------------------------------------------------------------------------------------------

## Through the door (or SKIP).
func done() -> void:
	if over:
		return
	over = true
	_ui.visible = false
	e._line.text = ""
	AudioCues.stop("intro_drone")
	var tw := e.create_tween().set_ignore_time_scale(true)
	tw.tween_property(e._dark, "color:a", 1.0, 0.5)
	await tw.finished
	for who: String in ["p", "a", "k", "v", "s"]:
		_man(who).node.rotation = Vector3.ZERO
		_man(who).rig.anim.speed_scale = 1.0
	e.ask.visible = true
	print("[D23Free] through the door: the event goes on (d23_free.gd done)")
	finished.emit()

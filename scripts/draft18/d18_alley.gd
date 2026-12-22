class_name D18Alley
extends Node3D
## Draft 18 M7: the alley cinematic ([d18_alley] in data/draft4.cfg). Its own
## place, away from the yard (main.gd frees the yard meanwhile):
##   "run"     Player 1 runs in through a side gap; a parked truck hides the way back
##   "ring"    his phone rings; "call" Tammy and he talk (tap to go on)
##   "arrive"  two supercars race in, sirens louder
##   "board"   a friend leaves the red car's driver seat; Player 1 takes it
##   "race"    Arjun, from the other car: "Race to the wedding!"
##   "go"      burnout, launch, black: `finished`
## SKIP goes straight to `finished`. Local space: the lane runs along -Z.

signal finished

var stage := ""
var actor: D4Rig
var arjun: D4Rig
var friend: D4Rig
var red: D18Supercar
var other: D18Supercar
var box: D18Box
var cam: Camera3D
var _t := 0.0
var _line := 0
var _look_from := Vector3.ZERO
var _look_at := Vector3.ZERO
var _push := 0.0
var _push_time := 5.0
var _black: ColorRect
var _ui: CanvasLayer
var _siren: AudioStreamPlayer
var _siren_db := -30.0
var _moves: Array = []
var _over := false
var night: D18Night
## The lane's lights: [light, energy at night].
var _lights: Array = []
var _windows: StandardMaterial3D
var _lamps: StandardMaterial3D


static func _c(key: String) -> Variant:
	return Config.value("d18_alley", key)


static func _f(key: String) -> float:
	return float(_c(key))


func begin() -> void:
	# Model both cars now, behind the black, so nothing stops later on.
	D18Supercar.make(Config.value("d18_cars", "red_car")).free()
	D18Supercar.make((Config.value("d18_cars", "cars") as Array)[0]).free()
	if D18StreetLights.on():
		D18StreetLights.warm()
	_build_set()
	actor = HumanoidBody.make(HumanoidBody.Who.PLAYER)
	add_child(actor)
	D18Suit.dress(actor)
	actor.position = Vector3(6.5, 0, 0)
	cam = Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.make_current()
	box = D18Box.new()
	add_child(box)
	_siren = AudioStreamPlayer.new()
	_siren.stream = AudioCues.stream_of("police_siren")
	_siren.bus = AudioCues.BUS
	_siren.volume_db = -40.0
	add_child(_siren)
	if _siren.stream:
		_siren.play()
	if night:
		night.go(float(D18Night._c("at_ring")), 4.0)
	_build_ui()
	_go("run")


func _friend(i: int) -> D4Rig:
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, Config.value("d18_opening", "friend_shirts")[i], false, Config.value("d18_opening", "friend_trousers")[i])
	add_child(r)
	D18Suit.friend(r, i)
	r.visible = false
	return r


func _go(s: String) -> void:
	if _over:
		return
	stage = s
	_t = 0.0
	match s:
		"run":
			_shot(Vector3(-3.4, 1.5, -7.0), Vector3(2.2, 1.1, 0.0), 0.4)
			_move(actor, [Vector3(1.0, 0, -0.5), Vector3(0.2, 0, -5.0)], 4.2, "run")
		"ring":
			_siren_db = -26.0
			D18Stand.play(actor)
			_face(actor, Vector3(0.3, 0, 1))
			actor.phone.visible = true
			AudioCues.play("intro_ring")
			box.show_caller(str(_c("caller")), str(_c("ringing")))
			_shot(Vector3(1.5, 1.65, -1.6), Vector3(0.2, 1.4, -5.0), 0.3)
		"call":
			AudioCues.stop("intro_ring")
			actor.play("phone_call")
			box.caller_status(str(_c("on_call")))
			_line = 0
			_next_line()
		"arrive":
			box.hide_caller()
			if night:
				night.jump(1.0)
			actor.phone.visible = false
			D18Stand.play(actor)
			_face(actor, Vector3(0, 0, 1))
			_siren_db = -16.0
			arjun = _friend(0)
			friend = _friend(1)
			red = _car(Config.value("d18_cars", "red_car"), Vector3(-2.1, 0, 52), 3.0, 0.0)
			other = _car((Config.value("d18_cars", "cars") as Array)[0], Vector3(2.0, 0, 62), 8.6, 0.25)
			AudioCues.play("sc_arrive")
			_shot(Vector3(2.7, 0.8, -8.6), Vector3(-0.7, 0.9, 9.0), 0.4)
		"board":
			AudioCues.play("door_slam")
			for item: Array in [[friend, Vector3(-0.65, 0, 3.1)], [arjun, Vector3(0.55, 0, 8.4)]]:
				(item[0] as D4Rig).position = item[1]
				(item[0] as D4Rig).visible = true
				D18Stand.play(item[0])
			_face(arjun, Vector3(-0.4, 0, -1))
			_shot(Vector3(2.7, 1.5, -2.6), Vector3(-1.2, 0.9, 2.8), 0.5)
			# The friend goes round the nose to the other seat; Player 1 gets in.
			_move(friend, [Vector3(-0.7, 0, 0.1), Vector3(-3.4, 0, 0.1), Vector3(-3.5, 0, 2.9)], 3.4, "run")
			_move(actor, [Vector3(0.3, 0, 0.4), Vector3(-0.7, 0, 2.9)], 2.6, "walk")
		"race":
			AudioCues.play("door_slam")
			actor.visible = false
			friend.visible = false
			red.state = "parked"
			red.start_engine()
			_siren_db = -9.0
			_shot(Vector3(-0.6, 1.6, 5.2), Vector3(0.6, 1.4, 8.4), 0.3)
			box.done.connect(func() -> void:
				if stage == "race":
					_go("go"), CONNECT_ONE_SHOT)
			box.say(str(_c("arjun_name")), str(_c("arjun_line")), _f("line_seconds"))
		"go":
			AudioCues.play("door_slam")
			arjun.visible = false
			_shot(Vector3(0.4, 0.7, -10.0), Vector3(-0.6, 0.7, 4.0), 0.0)
			red.burnout(0.7)
			other.after(0.25, other.burnout.bind(0.7))
			if night:
				for car: D18Supercar in [red, other]:
					car.smoke_tint = D18Night._c("smoke")


func _next_line() -> void:
	var lines: Array = _c("lines")
	if _line >= lines.size():
		_go("arrive")
		return
	var l: Array = lines[_line]
	_line += 1
	if night:  # darker with every line, night at the last one
		night.go(lerpf(float(D18Night._c("at_ring")), 1.0, float(_line) / lines.size()), 2.5)
	_shot(Vector3(1.3, 1.6, -3.0) if _line % 2 else Vector3(-1.1, 1.6, -3.1), Vector3(0.2, 1.45, -5.0), 0.15)
	box.done.connect(_next_line, CONNECT_ONE_SHOT)
	box.say(str(l[0]), str(l[1]), _f("line_seconds"))


func _process(delta: float) -> void:
	if stage == "" or _over:
		return
	_t += delta
	var k := smoothstep(0.0, 1.0, clampf(_t / _push_time, 0.0, 1.0))
	cam.position = _look_from + (_look_at - _look_from).normalized() * _push * k
	cam.look_at(to_global(_look_at), Vector3.UP)
	_siren.volume_db = move_toward(_siren.volume_db, _siren_db, delta * 12.0)
	var dark := night.night if night else 0.0
	for l: Array in _lights:
		(l[0] as Light3D).light_energy = float(l[1]) * smoothstep(0.3, 1.0, dark)
	_windows.emission_energy_multiplier = 1.1 * dark
	_lamps.emission_energy_multiplier = 1.5 + 2.5 * dark
	_step_moves(delta)
	match stage:
		"run":
			if _moves.is_empty() and _t > 0.5:
				_go("ring")
		"ring":
			if _t >= _f("ring_seconds"):
				_go("call")
		"arrive":
			if _t >= _f("arrive_seconds"):
				_go("board")
		"board":
			if _moves.is_empty() and _t > 0.5:
				_go("race")
		"go":
			if _t > _f("chase_from"):  # behind the red car, up the lane
				var p := red.position
				_shot(p + Vector3(0.3, 1.9, 5.8), p + Vector3(0, 0.9, -9.0), 0.0)
			_black.color.a = clampf((_t - _f("go_seconds") + 0.2) / 0.2, 0.0, 1.0)
			if _t >= _f("go_seconds"):
				_end()


func skip() -> void:
	_end()


func _end() -> void:
	if _over:
		return
	_over = true
	_black.color.a = 1.0
	AudioCues.stop("intro_ring")
	if box.speaking:
		for c: Dictionary in box.done.get_connections():
			box.done.disconnect(c.callable)
	box.queue_free()
	finished.emit()


# --- people, cars, camera ---------------------------------------------------------

func _shot(from: Vector3, at: Vector3, push: float) -> void:
	_look_from = from
	_look_at = at
	_push = push


func _face(r: Node3D, dir: Vector3) -> void:
	r.rotation.y = atan2(-dir.x, -dir.z)


func _move(r: D4Rig, points: Array, speed: float, clip: String) -> void:
	_moves.append({"rig": r, "points": points.duplicate(), "speed": speed})
	r.play(clip)


func _step_moves(delta: float) -> void:
	for m: Dictionary in _moves.duplicate():
		var r: D4Rig = m.rig
		var to: Vector3 = m.points[0] - r.position
		var step: float = m.speed * delta
		if to.length() <= step:
			r.position = m.points[0]
			m.points.pop_front()
			if m.points.is_empty():
				_moves.erase(m)
				D18Stand.play(r)
			continue
		r.position += to.normalized() * step
		_face(r, to)


## A car that races in from `from` and brakes to a stop at z = `stop`.
func _car(look: Dictionary, from: Vector3, stop: float, wait: float) -> D18Supercar:
	var car := D18Supercar.make(look)
	add_child(car)
	car.position = from
	car.state = "drive"
	if night:
		car.headlights()
	var time := _f("arrive_seconds") - 0.9 - wait
	var t := car.create_tween()
	t.tween_interval(maxf(wait, 0.01))
	t.tween_method(func(k: float) -> void:
		var e := 1.0 - (1.0 - k) * (1.0 - k)
		car.position.z = lerpf(from.z, stop, e)
		car.speed = (from.z - stop) * 2.0 * (1.0 - k) / time, 0.0, 1.0, time)
	t.tween_callback(func() -> void: car.speed = 0.0)
	return car


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 116
	add_child(_ui)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 1)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_black)
	create_tween().tween_property(_black, "color:a", 0.0, 0.5)
	var b := Button.new()
	b.name = "Skip"
	b.text = "SKIP"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.offset_left = -190
	b.offset_right = -30
	b.offset_top = 210
	b.offset_bottom = 274
	b.pressed.connect(skip)
	_ui.add_child(b)


# --- the lane --------------------------------------------------------------------

func _build_set() -> void:
	var s := D18Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 18
	var half := 4.4
	s.box("road", Vector3(half * 2.0, 0.1, 190), Vector3(0, -0.05, 0))
	s.box("road", Vector3(30, 0.1, 12), Vector3(15, -0.06, 0))
	s.box("drain", Vector3(0.35, 0.02, 190), Vector3(-half + 0.3, 0.005, 0))
	for i in 14:  # wet patches and worn tar
		s.cyl("wet", rng.randf_range(0.5, 1.4), 0.006, Vector3(rng.randf_range(-3.2, 3.2), 0.004, rng.randf_range(-40, 40)), "y", 14)
	var walls := ["w0", "w1", "w2", "w3", "w4"]
	var last := -1
	for side: float in [-1.0, 1.0]:
		var z := -72.0
		while z < 72.0:
			var w := rng.randf_range(6.0, 9.0)
			var z1 := z + w
			if side > 0.0 and z1 > -2.4 and z < 2.4:  # the gap he comes in through
				if z < -2.4:
					z1 = -2.4
				else:
					z = 2.4
					continue
			w = z1 - z
			var c := rng.randi() % walls.size()
			if c == last:
				c = (c + 1) % walls.size()
			last = c
			var h := rng.randf_range(6.5, 11.0)
			var mid := (z + z1) / 2.0
			var x := side * (half + 2.5)
			var face := side * half
			s.box(walls[c], Vector3(5.0, h, w), Vector3(x, h / 2.0, mid))
			s.box("trim", Vector3(0.12, 0.25, w), Vector3(face, h, mid))
			s.box("grime", Vector3(0.03, 0.9, w), Vector3(face, 0.45, mid))
			if rng.randf() < 0.55:  # a rolled-down shutter, else a door
				s.box("steel", Vector3(0.08, 2.5, 2.8), Vector3(face, 1.25, mid))
				for r in 9:
					s.box("dark", Vector3(0.1, 0.02, 2.8), Vector3(face, 0.25 + 0.26 * r, mid))
			else:
				s.box("door", Vector3(0.1, 2.1, 1.0), Vector3(face, 1.05, mid - 1.2))
				s.box("glass", Vector3(0.08, 1.0, 1.3), Vector3(face, 1.6, mid + 1.2))
				for r in 5:
					s.box("dark", Vector3(0.12, 1.0, 0.03), Vector3(face, 1.6, mid + 0.7 + 0.25 * r))
			var y := 4.2
			while y < h - 1.0:
				for wz: float in [-w / 4.0, w / 4.0]:
					s.box("lit" if rng.randf() < 0.3 else "glass", Vector3(0.08, 1.2, 1.1), Vector3(face, y, mid + wz))
					s.box("trim", Vector3(0.5, 0.07, 1.5), Vector3(face - side * 0.2, y + 0.75, mid + wz))
				y += 3.0
			if rng.randf() < 0.6:
				s.box("steel", Vector3(0.35, 0.5, 0.8), Vector3(face - side * 0.18, 3.5, z1 - 0.8))
			s.cyl("dark", 0.05, h, Vector3(face - side * 0.07, h / 2.0, z + 0.25), "y", 8)
			if rng.randf() < 0.7:  # posters
				for q in 3:
					s.box(["p0", "p1", "p2"][rng.randi() % 3], Vector3(0.02, 0.7, 0.5), Vector3(face - side * 0.055, 1.6, z + 0.7 + 0.55 * q))
			z = z1
	for i in 9:  # cables across, and lamps
		var cz := -36.0 + 9.0 * i
		s.box("dark", Vector3(half * 2.0, 0.025, 0.025), Vector3(0, 5.2 + 0.4 * (i % 3), cz))
		if i % 2 == 0:
			s.box("lamp", Vector3(0.5, 0.08, 0.16), Vector3(-half + 0.35, 4.6, cz))
	for item: Array in [[-3.7, -9.0], [3.6, -12.5], [-3.7, 15.0], [3.6, 24.0]]:  # bins, crates
		s.cyl("bin", 0.34, 0.95, Vector3(item[0], 0.48, item[1]), "y", 14)
		for k in 3:
			s.box("crate", Vector3(0.55, 0.32, 0.45), Vector3(item[0], 0.16 + 0.33 * k, item[1] + 0.9))
	# The truck across the gap: nothing of the yard to see behind him.
	s.box("truck", Vector3(2.3, 2.3, 6.4), Vector3(8.6, 1.75, 0.6))
	s.box("cab", Vector3(2.2, 1.9, 1.8), Vector3(8.6, 1.5, -3.7))
	s.box("glass", Vector3(2.25, 0.7, 1.0), Vector3(8.6, 1.95, -3.9))
	s.box("p1", Vector3(0.04, 0.5, 6.2), Vector3(7.44, 1.5, 0.6))
	for wz: float in [-3.4, 1.6, 2.8]:
		s.cyl("dark", 0.5, 2.35, Vector3(8.6, 0.5, wz), "x", 16)
	s.box("w1", Vector3(1.0, 9.0, 22.0), Vector3(12.0, 4.5, 0))
	for e: float in [-1.0, 1.0]:  # what closes the view at both ends
		s.box("w2", Vector3(26, 10, 4), Vector3(0, 5, e * 98.0))
	var mats := {}
	var colors: Dictionary = _c("colors")
	for k: String in colors:
		mats[k] = D18Shapes.material(colors[k], 0.1 if k in ["wet", "glass"] else 0.85, 0.0, 1.5 if k == "lamp" else 0.0)
	mats["lit"] = D18Shapes.material(_c("lit_window"), 0.4)
	_windows = mats.lit
	_windows.emission_enabled = true
	_windows.emission = Color(1, 0.72, 0.38)
	_lamps = mats.lamp
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh(mats)
	add_child(mi)
	for item: Array in _c("night_lights"):
		var l := OmniLight3D.new()
		l.position = item[0]
		l.omni_range = item[1]
		l.light_color = Color(1, 0.78, 0.5)
		l.light_energy = 0.0
		add_child(l)
		_lights.append([l, item[2]])

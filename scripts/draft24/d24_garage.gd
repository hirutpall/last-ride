class_name D24Garage
extends Node3D
## Draft 24: all vehicles of the island. Parked ones: Player 1 stands beside one, the blue button says GET IN, and he
## drives it (gas and brake on the right, steering on the stick; W A S D, SPACE hand brake, F out). The rebels who follow him
## sit with him as far as there are seats. A few townspeople drive on the roads and wait for whoever is in their way.
## Numbers: [d24_car]; places: D24Island.parking and [d24_car] parked.

signal entered(car: D24Car)
signal left(car: D24Car)

var island: D24Island
var walk: D22Walk
var watch: D24Watch
var crew: D24Crew
var people: D24People
var cars: Array[D24Car] = []
var town: Array[D24Car] = []      # driven by townspeople
var driving: D24Car = null
var super_: D35Car                # Draft 35: the SUPER CAR of JETPACK ROBOTICS (null = not sold here)
var stick := Vector2.ZERO         # tests
var hand := false                 # tests
var ui: CanvasLayer
var _touch: TouchControls
var _gas: TouchButton
var _brake: TouchButton
var _speed: Label
var _look := Vector2.ZERO         # the camera turned by hand
var _look_t := 9.0
var _cam_yaw := 0.0
var _cam_at := Vector3.ZERO
var _lamp: SpotLight3D
var _out := false
var _bump := 0.0
var _rng := RandomNumberGenerator.new()
var _turn := 0
var _fov := 60.0


static func _f(key: String) -> float:
	return float(Config.value("d24_car", key))


static func _s(key: String) -> String:
	return str(Config.value("d24_car", key))


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	island = w.palace
	w.garage = self
	_rng.seed = 77
	var n := 0
	for e: Array in island.parking + _on_the_roads():
		var c := D24Car.new()
		var colours: Array = Config.value("d24_car", "colours")
		var col: Color = colours[n % colours.size()]
		var what := str(e[2])
		if what == "black":
			col = Color(0.035, 0.035, 0.042)
		elif what == "jeep":
			col = Color(0.13, 0.16, 0.1)
		elif what == "driver":
			col = Color(0.1, 0.25, 0.55)
		add_child(c)
		c.number = n
		c.make(what, col)
		c.park(e[0], e[1])
		c.crashed.connect(_crash.bind(c))
		cars.append(c)
		n += 1
	_make_ui()
	_lamp = SpotLight3D.new()
	_lamp.spot_range = _f("light_far")
	_lamp.spot_angle = 34.0
	_lamp.spot_attenuation = 0.8
	_lamp.light_color = Color(1.0, 0.9, 0.7)
	_lamp.light_energy = 0.0
	_lamp.visible = false
	add_child(_lamp)
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := before.call() as Dictionary if before.is_valid() else {}
		return a if not a.is_empty() else _offer()
	if D27Traffic.on():   # Draft 27: it is night here
		D27Traffic.night(_f("lamps"))
		tree_exiting.connect(D27Traffic.night.bind(0.0))
	print("[D24Garage] %d vehicles parked (d24_garage.gd begin; [d24_car] parked)" % cars.size())


## Along the roads, on the left and the right, never at a corner.
func _on_the_roads() -> Array:
	var out: Array = []
	var kinds: Array = Config.value("d24_car", "parked")
	var tries := 0
	while out.size() < kinds.size() and tries < 600:
		tries += 1
		var up := _rng.randf() < 0.5
		var xs := D24Plan.ROADS_X
		var zs := D24Plan.ROADS_Z
		var s := 1.0 if _rng.randf() < 0.5 else -1.0
		var p: Vector3
		if up:
			var r := _rng.randi_range(0, zs.size() - 2)
			p = Vector3(xs[_rng.randi_range(0, xs.size() - 1)] + s * _f("kerb"), 0, _rng.randf_range(zs[r] + 9, zs[r + 1] - 9))
		else:
			var c := _rng.randi_range(0, xs.size() - 2)
			p = Vector3(_rng.randf_range(xs[c] + 9, xs[c + 1] - 9), 0, zs[_rng.randi_range(0, zs.size() - 1)] + s * _f("kerb"))
		if out.any(func(e: Array) -> bool: return (e[0] as Vector3).distance_to(p) < 16.0) or island.lamps.any(func(l: Dictionary) -> bool: return l["post"] == false and absf(l["at"].x - p.x) < 2.6 and absf(l["at"].z - p.z) < 2.6 and l["at"].y < 6.0):
			continue
		if island.parking.any(func(e: Array) -> bool: return (e[0] as Vector3).distance_to(p) < 9.0):
			continue
		var yaw := (PI if s > 0.0 else 0.0) if up else (PI / 2 if s > 0.0 else -PI / 2)   # (they keep left)
		out.append([p, yaw, kinds[out.size()]])
	return out


# --- in and out --------------------------------------------------------------------------------------------------------------

func _near() -> D24Car:
	var best: D24Car = null
	var least := _f("reach")
	for c in cars:
		if c == driving or absf(c.position.y - walk.at.y) > 1.2:
			continue
		var l := c.to_local(walk.at)
		var s: Vector3 = c.spec["size"]
		var d := Vector2(maxf(absf(l.x) - s.x / 2, 0.0), maxf(absf(l.z) - s.z / 2, 0.0)).length()
		if d < least:
			least = d
			best = c
	return best


func _offer() -> Dictionary:
	if driving or walk.run_on or watch.sniper == null or watch.sniper._down:
		return {}
	var c := _near()
	if c == null:
		return {}
	if c.locked != "":
		return {"kind": "do", "text": _s("text_locked"), "do": func() -> void: watch.sniper.say(c.locked)}
	return {"kind": "do", "text": _s("text_in"), "do": ride.bind(c)}


## Until he gets out again (D22Walk is busy so long).
func ride(c: D24Car) -> void:
	driving = c
	_out = false
	walk.busy = true
	walk.cover.leave()
	if walk.gun:
		walk.gun.drop_all()
	if watch.instinct:
		watch.instinct.off()
	var side := signf(c.to_local(walk.at).x + 0.001)
	walk._face((c.position - walk.at) * Vector3(1, 0, 1) if walk.at.distance_to(c.position) > 0.2 else -c.basis.z)
	walk.rig.play("hg/use", 2.0)
	AudioCues.play("shop_door", 0.9 if c.open() else 0.7)
	await get_tree().create_timer(0.22, false).timeout
	if D42Crash.now:      # (a bike that lay on its side)
		D42Crash.now.forget(c)
	c.take(true)
	_sit(walk.rig, c, 0)
	D27Traffic.hold_bar(walk.rig, c._view, c.kind)   # Draft 27
	var n := 1
	for m in crew.mates if crew else []:
		var yes: bool = n < c.seats().size()
		m.begin_script()
		m.visible = yes and c.open()
		if yes:
			_sit(m.rig, c, n)
		n += 1
	_cam_yaw = walk.yaw
	_cam_at = walk.cam.position
	_look = Vector2.ZERO
	_look_t = 9.0
	_fov = walk.cam.fov
	walk.filmed = true
	walk.ui.visible = false
	ui.visible = true
	_lamp.visible = true
	_lamp.light_energy = _f("light")
	AudioCues.play("engine_rev", 0.7)
	AudioCues.play("sc_eng_low", 0.8)
	AudioCues.set_volume_db("sc_eng_low", -9.0)
	entered.emit(c)
	print("[D24Garage] in the %s with %d friends (d24_garage.gd ride; [d24_car] kinds)" % [c.kind, mini(n - 1, c.seats().size() - 1)])
	var side_out := side
	while true:
		await get_tree().physics_frame
		if driving != c:   # (thrown out)
			return
		if _out:
			_out = false
			var p := _place_beside(c, side_out)
			if p == Vector3.INF:
				watch.sniper.say(_s("no_room"))
				continue
			_leave(c, p)
			return


func _sit(r: D4Rig, c: D24Car, i: int) -> void:
	r.sit("drive" if i == 0 else "ride")
	r.anim.speed_scale = 1.0
	r.visible = c.open()


## Where he can stand beside it.
func _place_beside(c: D24Car, side: float) -> Vector3:
	var s: Vector3 = c.spec["size"]
	for e: Vector2 in [Vector2(side, 0), Vector2(-side, 0), Vector2(side, 0.4), Vector2(-side, 0.4), Vector2(side, -0.4), Vector2(-side, -0.4), Vector2(0, 1), Vector2(0, -1)]:
		var l := Vector3(e.x * (s.x / 2 + 0.55), 0, e.y * s.z) if e.x != 0.0 else Vector3(0, 0, e.y * (s.z / 2 + 0.6))
		var p := c.global_transform * l
		var y := walk._floor(p + Vector3.UP * 0.5, 0.6, 1.4)
		if y == -INF:
			continue
		p.y = y
		if walk._fits(p) and walk._ray(c.position + Vector3.UP, p + Vector3.UP).is_empty():
			return p
	return Vector3.INF


func leave() -> void:
	if driving and absf(driving.speed) < _f("out_below"):
		_out = true
	elif driving:
		watch.sniper.say(_s("too_fast"))


## At once, wherever he is (he is shot down, a scene begins).
func throw_out() -> void:
	if driving:
		var p := _place_beside(driving, 1.0)
		_leave(driving, p if p != Vector3.INF else driving.position + Vector3.UP * 0.1)


func _leave(c: D24Car, p: Vector3) -> void:
	D27Traffic.let_bar(walk.rig)
	c.take(false)
	driving = null
	for cue: String in ["sc_eng_low", "sc_skid", "engine_rev"]:
		AudioCues.stop(cue)
	AudioCues.play("door_slam", 1.1)
	ui.visible = false
	_lamp.visible = false
	walk.ui.visible = true
	walk.filmed = false
	walk.rig.visible = true
	walk.put(p, _cam_yaw)
	walk.rig.play("idle")
	if crew:
		for m in crew.mates:
			m.visible = true
			m.scripted = false
			m.rig.visible = true
		crew.place_mates()
	left.emit(c)


# --- the screen ----------------------------------------------------------------------------------------------------------------

func _make_ui() -> void:
	D42Crash.of(self)
	ui = CanvasLayer.new()
	ui.layer = 38
	ui.visible = false
	add_child(ui)
	_touch = TouchControls.new()
	ui.add_child(_touch)
	_touch.look_dragged.connect(func(d: Vector2) -> void:
		_look += Vector2(-d.x, -d.y) * D22Walk._c("drag")
		_look.y = clampf(_look.y, -0.5, 0.5)
		_look_t = 0.0)
	_gas = _button(_s("text_gas"), 210.0, Color(0.15, 0.42, 0.27), Vector2(-270, -290), func() -> void: pass)
	_brake = _button(_s("text_brake"), 170.0, Color(0.6, 0.2, 0.14), Vector2(-470, -240), func() -> void: pass)
	_button(_s("text_out"), 130.0, Color(0.3, 0.34, 0.42), Vector2(-190, -470), leave)
	_button(_s("text_horn"), 110.0, Color(0.55, 0.45, 0.15), Vector2(-345, -440), horn)
	_speed = Label.new()
	_speed.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_speed.offset_top = -86
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed.add_theme_font_size_override("font_size", 34)
	_speed.add_theme_constant_override("outline_size", 9)
	_speed.add_theme_color_override("font_outline_color", Color.BLACK)
	_speed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_speed)


func _button(text: String, size: float, color: Color, offset: Vector2, on_press: Callable) -> TouchButton:
	var b := TouchButton.new()
	b.setup(text, size, color)
	for side: String in ["left", "right", "top", "bottom"]:
		b.set("anchor_" + side, 1.0)
	b.offset_left = offset.x
	b.offset_top = offset.y
	b.offset_right = offset.x + size
	b.offset_bottom = offset.y + size
	b.pressed.connect(on_press)
	ui.add_child(b)
	return b


func horn() -> void:
	AudioCues.play("fin_car_horn", {"auto": 1.5, "driver": 1.5, "scooter": 1.7, "motorbike": 1.45, "lorry": 0.7}.get(driving.kind, 1.0) if driving else 1.0)
	if people and driving:
		people.scare(driving.position, 9.0, false)


func _unhandled_key_input(event: InputEvent) -> void:
	if driving and walk.keyboard and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_F:
			leave()
		elif k == KEY_H:
			horn()


## Draft 33: the engine is only heard while the vehicle moves; it fades out as it stops and is silent as long as it stands
## ([d24_car] quiet_stop). Also for the auto he only rides in (D29Drive.passenger).
var _motor_k := 0.0
var _motor_on := false


func _motor(delta: float) -> void:
	if not bool(Config.value("d24_car", "quiet_stop")):
		return
	var c := driving
	if c == null or c.kind == "cycle":
		if _motor_on:
			_motor_on = false
			for cue: String in ["sc_eng_low", "engine_rev"]:
				AudioCues.stop(cue)
				AudioCues.set_volume_db(cue, 0.0)
		return
	_motor_on = true
	_motor_k = move_toward(_motor_k, 1.0 if absf(c.speed) > 0.4 else 0.0, delta * 3.0)
	for e: Array in [["sc_eng_low", -9.0, 0.8], ["engine_rev", 0.0, 0.7]]:
		if _motor_k <= 0.0:
			AudioCues.stop(e[0])
			continue
		if not AudioCues.is_playing(e[0]):
			AudioCues.play(e[0], e[2])
		AudioCues.set_volume_db(e[0], float(e[1]) + linear_to_db(maxf(_motor_k, 0.001)))
	if _motor_k <= 0.0 and AudioCues.is_playing("sc_skid"):
		AudioCues.stop("sc_skid")


# --- every frame ---------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_step_town(delta * D35Sprint.world)
	_motor(delta)
	if driving == null:
		return
	var c := driving
	var v := stick if stick != Vector2.ZERO else _touch.move_vector
	var brake := hand
	if walk.keyboard:
		if v == Vector2.ZERO:
			v = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		brake = brake or Input.is_key_pressed(KEY_SPACE)
	var gas := -v.y if absf(v.y) > 0.3 else 0.0
	if _gas.held:
		gas = 1.0
	if _brake.held:
		gas = -1.0
	gas = _own_gas(c, gas, delta)
	if super_:      # Draft 35: the nitro of the SUPER CAR
		gas = super_.step(c, gas, delta)
	c.drive(delta, gas, clampf(v.x * 1.15, -1.0, 1.0), brake)
	walk.at = c.position
	walk._fall_from = -INF
	_seat_all(c)
	_run_over(c)
	_bump = maxf(_bump - delta, 0.0)
	AudioCues.set_pitch("sc_eng_low", 0.75 + 1.0 * absf(c.speed) / float(c.spec["top"]))
	if c.skid > 2.5 and c.is_on_floor():
		if not AudioCues.is_playing("sc_skid"):
			AudioCues.play("sc_skid", 1.0)
			AudioCues.set_volume_db("sc_skid", -10.0)
	elif AudioCues.is_playing("sc_skid"):
		AudioCues.stop("sc_skid")


## Draft 35: a vehicle that is not driven with gas (D29Drive: the cycle rickshaw).
func _own_gas(_c: D24Car, gas: float, _delta: float) -> float:
	return gas


func _seat_all(c: D24Car) -> void:
	var n := 0
	for r: D4Rig in [walk.rig] + (crew.mates.map(func(m: D22Mate) -> D4Rig: return m.rig) if crew else []):
		if n >= c.seats().size():
			break
		var hip := r.seated_hip_height()
		var b := (c.global_transform * c._view.transform).basis
		if n == 0:
			r.position = c.seat(n) - b.y * hip
			r.basis = b
		else:
			var m := crew.mates[n - 1]
			m.position = c.seat(n) - b.y * hip
			m.rig.basis = b
		n += 1


## Whoever stands before a quick vehicle: the townspeople jump aside, a mafia man is thrown down.
func _run_over(c: D24Car) -> void:
	if absf(c.speed) < 3.5:
		return
	var s: Vector3 = c.spec["size"]
	var dir := -c.basis.z * signf(c.speed)
	if people:
		people.make_way(c.position, dir, absf(c.speed), s)
	for g in watch.guards:
		if not g.alive() or g.held or absf(g.position.y - c.position.y) > 1.0 or g.position.distance_squared_to(c.position) > 16.0:
			continue
		var l := c.to_local(g.position)
		if absf(l.x) < s.x / 2 + 0.35 and absf(l.z) < s.z / 2 + 0.45:
			AudioCues.play("car_crash_2", 1.3)
			AudioCues.gore()
			if g.rig == null:
				g.make()
			g.show_him(true)
			watch.pistol.kill(g, false)
			c.velocity *= 0.8
			_bump = 0.3


func _crash(at: Vector3, hard: float, c: D24Car) -> void:
	if c != driving:
		return
	for b: Dictionary in island.breaks:   # wooden boxes fly to pieces
		if b["whole"] and (b["at"] as Vector3).distance_to(at) < 2.0 and absf(b["at"].y - at.y) < 1.5:
			for k in 9:
				if island.shot_at(b["at"] + Vector3.UP * 0.4) == "broken":
					break
			c.velocity = -c.basis.z * maxf(hard, 0.0) * 0.6 * signf(c.speed + 0.01)
	if D42Crash.now and D42Crash.now.felt(c, hard):      # Draft 42: he flies out
		return
	if _bump > 0.0:
		return
	_bump = 0.35
	AudioCues.play("car_crash_1" if hard > 8.0 else "car_crash_2", randf_range(0.95, 1.15))
	if watch.pistol:
		watch.pistol.puff(at + Vector3.UP * 0.6, Vector3.UP, Color(1.0, 0.75, 0.35), int(6 + hard * 2), 0.4, 4.0, true)
	if hard > _f("hurt_from"):
		watch.sniper.hurt(minf((hard - _f("hurt_from")) * _f("hurt"), 0.35), "shot_text")


func _process(delta: float) -> void:
	if driving == null or walk == null:
		return
	var c := driving
	_look_t += delta
	var fwd := -c.basis.z
	if _look_t > 1.2:
		_look = _look.lerp(Vector2.ZERO, 1.0 - exp(-2.5 * delta))
	var yaw := atan2(-fwd.x, -fwd.z)
	if c.speed < -1.0:   # backwards: it looks where he goes only after a moment
		yaw = _cam_yaw
	_cam_yaw = lerp_angle(_cam_yaw, yaw, 1.0 - exp(-(2.2 + absf(c.speed) * 0.25) * delta))
	var back: float = float(c.spec["back"]) + absf(c.speed) * 0.06
	var high: float = c.spec["high"]
	var all := Basis.from_euler(Vector3(deg_to_rad(-11.0) + _look.y, _cam_yaw + _look.x, 0))
	var from := c.position + Vector3.UP * (high + _bump * 0.12 * sin(Time.get_ticks_msec() * 0.07))
	_cam_at = c.position if _cam_at.distance_to(c.position) > 14.0 else _cam_at
	var free := walk._ball_way(from, all.z * back)
	var goal := from + all.z * maxf(back * free, 0.4)
	_cam_at = _cam_at.lerp(goal, 1.0 - exp(-14.0 * delta))
	walk.cam.position = _cam_at if free > 0.98 else goal
	walk.cam.basis = all
	_fov = lerpf(_fov, _f("fov") + 14.0 * absf(c.speed) / float(c.spec["top"]), 1.0 - exp(-3.0 * delta))
	walk.cam.fov = _fov
	walk.yaw = _cam_yaw
	walk.facing = fwd
	island.rim.basis = Basis.from_euler(Vector3(deg_to_rad(-14.0), _cam_yaw + 1.9, 0))
	walk._lights += delta
	if walk._lights > 0.05:
		island.step_lights(c.position + fwd * 9.0, walk._lights)
		walk._lights = 0.0
	var s: Vector3 = c.spec["size"]
	_lamp.position = c.position + fwd * (s.z / 2 + 0.1) + Vector3.UP * 0.9
	_lamp.basis = Basis.looking_at((fwd + Vector3.DOWN * 0.1).normalized())
	_speed.text = "%s   %d km/h" % [str(c.spec["name"]), roundi(absf(c.speed) * 3.6)]


# --- the townspeople's traffic ----------------------------------------------------------------------------------------------------------

## [d24_car] traffic of them, on the roads round Player 1; one far away starts anew where he does not see it.
func make_town(p: D24People) -> void:
	people = p
	var kinds: Array = Config.value("d24_car", "traffic")
	var many := int(_f("traffic_low" if D19Detail.low() else "traffic_most"))
	for i in mini(many, kinds.size()):
		var c := D24Car.new()
		var colours: Array = Config.value("d24_car", "colours")
		add_child(c)
		c.number = i * 3 + 1
		c.make(kinds[i], colours[(i * 3 + 1) % colours.size()])
		if c._view is D27Traffic:
			c._view.set_process(true)
		c._roll.disabled = true
		var r := p.body(40 + i)
		D19Street.sleep(r, false)
		r.scale = Vector3.ONE
		r.reparent(c._view, false)
		r.sit("drive")
		r.position = (c.spec["seats"][0] as Vector3) - Vector3.UP * r.seated_hip_height()
		r.rotation = Vector3.ZERO
		c.rider = r
		D27Traffic.hold_bar(r, c._view, c.kind)   # Draft 27
		town.append(c)
		_send(c, 24.0)
		await get_tree().process_frame


func _side(from: Vector3, to: Vector3) -> Vector3:
	return (to - from).normalized().cross(Vector3.UP) * -_f("lane")


## On a road at least `far` from him, going to the next corner.
func _send(c: D24Car, far: float) -> void:
	for tries in 14:
		var k := Vector2i(_rng.randi_range(0, D24Plan.ROADS_X.size() - 1), _rng.randi_range(0, D24Plan.ROADS_Z.size() - 1))
		var a := D24Plan.corner(k.x, k.y)
		var d := a.distance_to(walk.at)
		if d < far or d > _f("traffic_far") * 0.9 or town.any(func(o: D24Car) -> bool: return o != c and o.position.distance_to(a) < 12.0):
			continue
		var n := _next(k, Vector2i.ZERO)
		var b := D24Plan.corner(n.x, n.y)
		c.set_meta("from", k)
		c.set_meta("to", n)
		var s := _side(a, b)
		var way := (b - a).normalized()
		c.position = a + s + way * 4.0
		c.rotation.y = atan2(-way.x, -way.z)
		c.speed = 3.0
		c.road = PackedVector3Array([b + s - way * 3.0])
		c.visible = true
		return


func _next(at_: Vector2i, not_: Vector2i) -> Vector2i:
	var list: Array[Vector2i] = []
	for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		var q := at_ + d
		if d != not_ and q.x >= 0 and q.y >= 0 and q.x < D24Plan.ROADS_X.size() and q.y < D24Plan.ROADS_Z.size():
			list.append(q)
	return list[_rng.randi_range(0, list.size() - 1)]


func _step_town(delta: float) -> void:
	_turn += 1
	for i in town.size():
		var c := town[i]
		if D42Crash.now and D42Crash.now.holds(c):
			continue
		var d := c.position.distance_to(walk.at)
		if d > _f("traffic_far"):
			_send(c, 55.0)
			continue
		if c.road.is_empty():
			var a: Vector2i = c.get_meta("from")
			var b: Vector2i = c.get_meta("to")
			var n := _next(b, a - b)
			var p := D24Plan.corner(b.x, b.y)
			var q := D24Plan.corner(n.x, n.y)
			var s := _side(p, q)
			var way := (q - p).normalized()
			c.set_meta("from", b)
			c.set_meta("to", n)
			c.road = PackedVector3Array([p + s + way * 3.0, q + s - way * 3.0])
		if (_turn + i) % 6 == 0:
			c.set_meta("free", _is_free(c))
		c.follow(delta, c.get_meta("free", true))


func _is_free(c: D24Car) -> bool:
	var fwd := -c.basis.z
	var long: float = (c.spec["size"] as Vector3).z / 2
	var see := long + 2.0 + c.speed * 0.6
	var others: Array = [walk.at if driving == null else driving.position]
	for o in town:
		if o != c:
			others.append(o.position)
	if people:
		others.append_array(people.near(c.position, see + 2.0))
	for p: Vector3 in others:
		var to := p - c.position
		if absf(to.y) < 1.5 and to.dot(fwd) > 0.3 and to.dot(fwd) < see and absf(to.dot(fwd.cross(Vector3.UP))) < 1.15:
			c.set_meta("waits", float(c.get_meta("waits", 0.0)) + 0.1)
			if float(c.get_meta("waits")) > 4.0 and others.find(p) > 0:   # two who wait for each other: one goes on
				if float(c.get_meta("waits")) > 5.0:
					c.set_meta("waits", 0.0)
				return true
			return false
	c.set_meta("waits", 0.0)
	var h := walk._ray(c.position + Vector3.UP * 0.7 + fwd * (long + 0.1), c.position + Vector3.UP * 0.7 + fwd * see)
	return h.is_empty() or h["collider"] == c

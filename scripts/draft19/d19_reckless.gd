class_name D19Reckless
extends Node3D
## Draft 19 M8: the reckless auto ([d19_reckless] in data/draft4.cfg), a child of
## D19Street. While the player drives, somebody ahead on the right footpath waves at an
## oncoming auto. It swerves over the oncoming lane and parks by him (he gets in, it
## drives on), or it runs into a street lamp and falls on its side; he has jumped clear.
## One at a time. It never comes left of `keep_right`, so it is never in the player's way.

const PARK := -4.6  # metres left of the middle where it parks (half on the footpath)
const CLIENT := -6.15  # where he waits for the one that parks
const LAMP_FROM := 10.0
const NOSE := 1.45
## The way of the auto: [metres to go, side].
const TO_PARK := [[60.0, -2.0], [44.0, -2.0], [34.0, -1.25], [24.0, -3.1], [15.0, -1.9], [7.0, -3.9], [0.0, PARK], [-8.0, PARK]]
const TO_LAMP := [[60.0, -2.0], [46.0, -2.0], [36.0, -1.25], [26.0, -3.0], [16.0, -1.7], [8.0, -4.0], [5.0, -5.0], [0.0, -6.38], [-8.0, -6.38]]

var street: D19Street
var does := ""  # "", come, parked, leave, wreck
var crash := false
var events := 0
var nearest := INF  # the client's smallest distance to the moving auto (tests)
var wait := 0.0
var d := 0.0  # the auto
var s := 0.0
var goal := 0.0  # where it stops
var speed := 0.0
var client_d := 0.0
var client_s := 0.0
var client: D4Rig
var car: Node3D
var _tilt: Node3D  # everything of it that falls over
var _shell: MeshInstance3D
var _whole: ArrayMesh
var _bent: ArrayMesh
var _wheels: Array[Node3D] = []
var _loose := Vector3.ZERO
var _driver: D4Rig
var _word: Label3D
var _said := -1.0
var _t := 0.0
var _act := ""  # the client: hail, jump, hop, look, board, seat
var _act_t := 0.0
var _from := 0.0
var _yaw := 0.0
var _lean := 0.0
var _honked := 0
var _glass: CPUParticles3D
var _dust: CPUParticles3D
var _smoke: CPUParticles3D
var _voice := {}


static func _c(key: String) -> Variant:
	return Config.value("d19_reckless", key)


static func _f(key: String) -> float:
	return float(_c(key))


func setup(st: D19Street) -> void:
	street = st
	wait = _f("first")
	car = Node3D.new()
	add_child(car)
	_tilt = Node3D.new()
	car.add_child(_tilt)
	var real := D27Traffic.on()  # Draft 27
	_whole = D27Traffic.model("auto", "body") if real else load("res://scripts/vehicle/auto_look.gd").prop_mesh()
	_shell = MeshInstance3D.new()
	if real:
		_shell.material_override = D27Traffic.look("auto")
	_shell.mesh = _whole
	_tilt.add_child(_shell)
	for w in [Vector3(0, 0.3, -1.1), Vector3(-0.65, 0.3, 0.8), Vector3(0.65, 0.3, 0.8)]:
		var wheel := MeshInstance3D.new()
		if real:
			wheel.add_child(D27Traffic.auto_wheel(w.x > 0.1, Basis.IDENTITY, 0.3 / D27Traffic.radius()))
		else:
			wheel.mesh = VehicleShapes.to_mesh([VehicleShapes._wheel(Config.value("env_props", "tyre"), 0.3, 0.2, Vector3.ZERO),
				VehicleShapes._box(Color(0.6, 0.6, 0.62), Vector3(0.22, 0.34, 0.07), Vector3.ZERO)])
		wheel.position = w
		_tilt.add_child(wheel)
		_wheels.append(wheel)
	D19Look.shadow(car, Vector2(0.95, 1.7))
	await get_tree().process_frame
	_bent = _crumple(_whole)
	_glass = _burst(0.07, Color(0.75, 0.9, 0.95, 0.9), 1.0, 7.0, -11.0, false)
	_dust = _burst(0.9, Color(0.62, 0.57, 0.5, 0.5), 1.4, 2.4, -0.3, true)
	_smoke = _burst(0.7, Color(0.45, 0.45, 0.47, 0.35), 2.6, 0.5, 0.9, true)
	_smoke.one_shot = false
	_smoke.explosiveness = 0.0
	_smoke.amount = maxi(_smoke.amount / 2, 5)
	_smoke.emitting = false
	client = street.body(23)
	await get_tree().process_frame
	_driver = D4Rig.new()
	_driver.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"), true)
	_tilt.add_child(_driver)
	D19Body._join(_driver)
	D19Moves.give_street(_driver)
	_word = street.word()
	for cue: String in ["honk_auto", "brake_screech", "car_crash_1", "glass_break", "pool_woah_2", "auto_start"]:
		var p := AudioStreamPlayer3D.new()
		p.stream = AudioCues.stream_of(cue)
		p.bus = AudioCues.BUS
		p.unit_size = 14.0
		p.max_distance = 140.0
		car.add_child(p)
		_voice[cue] = p
	stop()


## Puts it away.
func stop() -> void:
	does = ""
	car.visible = false
	_word.visible = false
	_smoke.emitting = false
	_driver.process_mode = Node.PROCESS_MODE_DISABLED
	_driver.visible = false
	D19Street.sleep(client, true)


func _sound(cue: String, pitch := 1.0) -> void:
	var p: AudioStreamPlayer3D = _voice[cue]
	p.pitch_scale = pitch
	p.play()


# --- a new one ----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if street == null or street.place != "road" or _word == null:
		return
	var a := street.auto
	if does == "":
		var driving: bool = a.driving and a.current_speed > 10.0 and street.main.ride.state == 0 and street.main.confrontation.step == 0
		if driving:
			wait -= delta
			if wait <= 0.0 and not begin(randf() < _f("crash")):
				wait = 0.7
		return
	_t += delta
	_step_auto(delta)
	_step_client(delta)
	if _said >= 0.0:
		_said += delta
		D19Street.show_word(_word, client.global_position, _said, _f("shout_seconds"))
	# Out of sight behind the player: over.
	if maxf(d, client_d) < a.distance - 45.0 or d < -40.0 or does == "leave" and d < a.distance - 30.0:
		stop()
		var g: Array = _c("gap")
		wait = randf_range(float(g[0]), float(g[1]))


## Starts one if there is a good place; `smash`: with the crash.
func begin(smash: bool) -> bool:
	var a := street.auto
	var v := _f("speed")
	var secs := 6.5
	var where := a.distance + float(Config.value("auto", "speed")) * secs + _f("see")
	if smash:  # at a street lamp
		var gap := float(Config.value("env_props", "lamp_every"))
		where = LAMP_FROM + ceilf((where - LAMP_FROM) / gap) * gap
	var last := float(Config.value("road", "length")) - 130.0
	if where > last or _in_the_way(where, smash):
		return false
	goal = where + NOSE if smash else where
	d = goal + v * secs
	for w: Array in _traffic():  # not into another one: both drive on as they are
		for k in 24:
			var t := k * 0.35
			if absf((float(w[1]) - float(w[2]) * t) - maxf(d - v * t, goal)) < 9.0 and d - v * t > goal - 1.0:
				return false
	crash = smash
	client_d = goal + 5.0 if smash else where
	client_s = -5.5 if smash else CLIENT
	events += 1
	nearest = INF
	does = "come"
	speed = v
	_t = 0.0
	_said = -1.0
	_honked = 0
	_lean = 0.0
	_loose = Vector3.ZERO
	_shell.mesh = _whole
	_tilt.transform = Transform3D.IDENTITY
	for i in 3:
		_wheels[i].transform = Transform3D(Basis.IDENTITY, [Vector3(0, 0.3, -1.1), Vector3(-0.65, 0.3, 0.8), Vector3(0.65, 0.3, 0.8)][i])
	car.visible = true
	_smoke.emitting = false
	if _driver.get_parent() != _tilt:
		_driver.reparent(_tilt, false)
	_sit(_driver, "drive", -0.5)
	D27Traffic.hold_bar(_driver, _tilt, "driver")      # Draft 30.2
	_place_auto(0.0)
	if client.get_parent() != street:
		client.reparent(street, false)
	client.scale = Vector3.ONE * 0.97
	D19Street.sleep(client, false)
	client.in_air = false
	_yaw = street.yaw(1.0, 0.3)
	street.clear_way()
	_do("hail")
	client.play("st/hail", 1.15)
	return true


## A bike, a stack of pavers, a sign or a signpost there?
func _in_the_way(where: float, smash: bool) -> bool:
	var a := where - 7.0
	var b := where + (14.0 if smash else 7.0)
	for t in street.things:
		if t.y < 0.0 and t.x > a and t.x < b:
			return true
	var others: Array = [float(Config.value("env_props", "pavers_at")), float(Config.value("env_props", "road_sign_at"))]
	others.append_array(Config.value("env_props", "speed_signs_at"))
	for o: float in others:
		if o > a and o < b:
			return true
	if not smash:  # no lamp where he waits
		var gap := float(Config.value("env_props", "lamp_every"))
		var off := fposmod(where - LAMP_FROM, gap)
		return off < 3.5 or off > gap - 3.5
	return false


func _traffic() -> Array:
	var n := street.main.get_node_or_null("Road/MainRoadTraffic")
	return n.get("_vehicles") if n else []


func _sit(r: D4Rig, kind: String, z: float) -> void:
	r.visible = true
	r.process_mode = Node.PROCESS_MODE_INHERIT
	r.in_air = true
	r.sit(kind)
	r.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.94 - r.seated_hip_height(), z))


# --- the auto -------------------------------------------------------------------------------------------

## Its side with `x` metres to go: a smooth line through the points.
func _side_at(x: float) -> float:
	var way: Array = TO_LAMP if crash else TO_PARK
	if x >= float(way[0][0]):
		return way[0][1]
	for i in way.size() - 1:
		var a: Array = way[i]
		var b: Array = way[i + 1]
		if x >= float(b[0]):
			var pre: float = (way[i - 1] if i > 0 else a)[1]
			var post: float = (way[i + 2] if i + 2 < way.size() else b)[1]
			var w := (float(a[0]) - x) / (float(a[0]) - float(b[0]))
			return minf(cubic_interpolate(a[1], b[1], pre, post, w), _f("keep_right"))
	return way[-1][1]


func _place_auto(delta: float) -> void:
	var x := d - goal
	s = _side_at(x)
	var slope := (_side_at(x - 0.4) - _side_at(x + 0.4)) / 0.8  # to the left, a metre on
	var bend := _side_at(x - 2.0) + _side_at(x + 2.0) - 2.0 * s
	_lean = lerpf(_lean, clampf(bend * speed * speed * 0.004, -0.2, 0.2), 1.0 - exp(-9.0 * delta))
	# It drives towards the start of the road; its left is the road's right.
	car.global_transform = Transform3D(Basis(Vector3.UP, atan2(slope, -1.0)), Track.point(d, s))
	_tilt.rotation.z = _lean
	for w in _wheels:
		w.rotate_object_local(Vector3.RIGHT, -speed * delta / 0.3)


func _step_auto(delta: float) -> void:
	var x := d - goal
	match does:
		"come":
			if crash:
				if x < 12.0:
					speed = maxf(speed - 4.0 * delta, 8.0)
			else:
				speed = minf(speed, sqrt(2.0 * 8.0 * maxf(x, 0.0)) + 0.15)
			if x < 42.0 and _honked == 0 or x < 26.0 and _honked == 1:
				_honked += 1
				_sound("honk_auto", 1.0 + 0.06 * _honked)
			if x < 13.0 and _honked == 2:
				_honked = 3
				_sound("brake_screech", 1.1)
			d = maxf(d - speed * delta, goal)
			_place_auto(delta)
			if d <= goal + 0.02:
				if crash:
					_smash()
				else:
					does = "parked"
					speed = 0.0
					_t = 0.0
		"parked":
			_tilt.rotation = Vector3(0.05 * exp(-_t * 5.0) * cos(_t * 16.0), 0, 0)
		"leave":
			if _t > 0.8 and (speed > 0.0 or _road_free()):
				if speed <= 0.0:
					_sound("auto_start")
				speed = minf(speed + 3.0 * delta, 9.0)
				d -= speed * delta
				var k := clampf((goal - d) / 14.0, 0.0, 1.0)
				s = lerpf(PARK, -2.0, smoothstep(0.0, 1.0, k))
				var turn := (2.0 + PARK) * -6.0 * k * (1.0 - k) / 14.0
				car.global_transform = Transform3D(Basis(Vector3.UP, atan2(turn, -1.0)), Track.point(d, s))
				for w in _wheels:
					w.rotate_object_local(Vector3.RIGHT, -speed * delta / 0.3)
		"wreck":
			_step_wreck(delta)


func _road_free() -> bool:
	for w: Array in _traffic():
		if float(w[1]) > d - 12.0 and float(w[1]) < d + 34.0:
			return false
	return true


func _smash() -> void:
	does = "wreck"
	_t = 0.0
	_shell.mesh = _bent
	_sound("car_crash_1", 1.12)
	_sound("glass_break")
	var nose := car.to_global(Vector3(0, 1.1, -NOSE))
	_glass.global_position = nose
	_glass.restart()
	_dust.global_position = Vector3(nose.x, 0.3, nose.z)
	_dust.restart()
	_loose = Vector3(2.4, 2.6, -1.5)  # the front wheel comes off
	_from = car.rotation.y


## It bounces off the lamp, falls on its side and slides a little.
func _step_wreck(delta: float) -> void:
	var back := 0.9 * (1.0 - exp(-_t * 5.0))
	var fall := clampf((_t - 0.08) / 0.62, 0.0, 1.0)
	var angle := 1.5 * fall * fall
	if fall >= 1.0:
		angle = 1.5 - 0.13 * absf(sin((_t - 0.7) * 9.0)) * exp(-(_t - 0.7) * 5.0)
	car.rotation.y = _from + 0.5 * (1.0 - exp(-_t * 3.5))
	car.position = Track.point(goal + back, -6.38)
	# It turns over its left lower edge (away from the road).
	var edge := Vector3(-0.68, 0.0, 0)
	var turn := Basis(Vector3.BACK, angle)
	_tilt.transform = Transform3D(turn, edge - turn * edge + Vector3(0, 0.03, 0))
	# The loose wheel hops and rolls away over the footpath.
	if _loose != Vector3.ZERO:
		var w := _wheels[0]
		if w.get_parent() != self:
			w.reparent(self)
		_loose.y -= 9.8 * delta
		w.global_position += _loose * delta
		if w.global_position.y < 0.3:
			w.global_position.y = 0.3
			_loose.y = absf(_loose.y) * 0.45 if _loose.y < -0.8 else 0.0
		_loose.x = move_toward(_loose.x, 0.0, delta * 1.3)
		_loose.z = move_toward(_loose.z, 0.0, delta * 0.8)
		w.rotate_object_local(Vector3.RIGHT, -4.0 * delta * _loose.length())
		if Vector2(_loose.x, _loose.z).length() < 0.05:  # and falls flat
			w.global_transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(w.global_position.x, 0.1, w.global_position.z))
			_loose = Vector3.ZERO
	if _t > 0.35 and not _smoke.emitting:
		_smoke.global_position = car.to_global(Vector3(-0.4, 0.7, -1.2))
		_smoke.emitting = true
	# The driver is thrown out on the footpath, lies there, gets up and holds his head.
	if _t > 0.3 and _driver.get_parent() == _tilt:
		_driver.reparent(self, false)
		_driver.in_air = false
		_driver.rotation = Vector3(0, street.yaw(0.4, -1.0), 0)
		_driver.play("get_up", 1.0, 0.0)
	elif _driver.get_parent() == self:
		var out := 1.0 - exp(-(_t - 0.3) * 4.0)
		_driver.global_position = Track.point(goal + 1.6 + 1.0 * out, -7.6 - 1.6 * out)
		var up := _driver.length_of("get_up")
		if _t < 1.7:
			_driver.anim.seek(0.0, true)
		elif _t > 1.7 + up * 0.97 and _driver.current() != "st/headgrab" and _driver.current() != "idle":
			if _driver.has_meta("held") and float(_driver.get_meta("held")) == float(events):
				_driver.play("idle")
			else:
				_driver.set_meta("held", events)
				_driver.play("st/headgrab")


# --- the client -------------------------------------------------------------------------------------------

func _do(what: String) -> void:
	_act = what
	_act_t = 0.0


func _step_client(delta: float) -> void:
	_act_t += delta
	var look := _yaw
	var x := d - client_d
	match _act:
		"hail":
			look = street.yaw(d - client_d, s - client_s)
			if does == "come" and x < _f("jump") + (0.0 if crash else -4.0):
				_shout()
				if crash:
					_do("jump")
					client.in_air = true
					client.play("st/jumpclear", 1.0, 0.0)
				else:
					_do("hop")
					client.play("st/hopback", 1.0, 0.0)
		"jump":  # away from the road, flat through the air
			look = street.yaw(0.35, -1.0)
			var k := clampf((_act_t - 0.06) / 0.72, 0.0, 1.0)
			client_s = -5.5 - 4.6 * k - 0.9 * smoothstep(0.7, 1.35, _act_t)
			client_d = goal + 5.0 + 1.3 * k
			client.in_air = _act_t < 0.62
			if _act_t > 1.95:
				_do("look")
				client.play("st/fist")
		"hop":
			look = street.yaw(d - client_d + 0.6, s - client_s)
			client_s = CLIENT - 0.75 * smoothstep(0.02, 0.35, _act_t)
			if _act_t > 1.6 and does == "parked":
				_do("board")
				client.play("walk", 1.0)
		"look":
			look = street.yaw(d - client_d, s - client_s)
			if _act_t > 2.8 and client.current() != "idle":
				client.play("idle")
		"board":
			look = street.yaw(goal - 0.5 - client_d, PARK - client_s)
			client_s = move_toward(client_s, PARK - 1.05, delta * 1.0)
			client_d = move_toward(client_d, goal + 0.4, delta * 0.7)
			if _act_t > 1.1:
				_do("seat")
				client.reparent(_tilt, false)
				client.scale = Vector3.ONE * 0.97
				_sit(client, "ride", 0.55)
				client.scale = Vector3.ONE * 0.97
				does = "leave"
				_t = 0.0
	if _act == "seat":
		return
	_yaw = lerp_angle(_yaw, look, 1.0 - exp(-(16.0 if _act == "jump" else 8.0) * delta))
	client.global_position = Track.point(client_d, client_s)
	client.rotation.y = _yaw
	if does == "come":
		# From his middle to the auto's outline.
		var p := car.global_transform.affine_inverse() * client.global_position
		nearest = minf(nearest, Vector2(maxf(absf(p.x) - 0.7, 0.0), maxf(absf(p.z) - NOSE, 0.0)).length())


func _shout() -> void:
	var words: Array = _c("words")
	_word.text = str(words[randi() % words.size()])
	_said = 0.0
	_sound("pool_woah_2", randf_range(0.95, 1.1))


# --- making it -----------------------------------------------------------------------------------------------

## The same auto with its nose pushed in.
func _crumple(from: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in from.get_surface_count():
		var a := from.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var p := v[k]
			var near := smoothstep(-0.55, -1.4, p.z) * (1.0 - 0.75 * clampf(absf(p.x) / 0.65, 0.0, 1.0))
			p.z += 0.55 * near
			p.x += 0.07 * near * sin(p.y * 17.0 + p.x * 9.0)
			p.y += 0.06 * near * sin(p.x * 21.0) - 0.1 * smoothstep(1.5, 1.9, p.y) * smoothstep(0.2, -1.2, p.z)
			v[k] = p
		a[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(i, from.surface_get_material(i))
	return out


func _burst(size: float, color: Color, life: float, fast: float, fall: float, soft: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(int(D19Detail.value("street_bits") * (0.5 if soft else 1.0)), 4)
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.95
	p.lifetime = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = fast * 0.3
	p.initial_velocity_max = fast
	p.gravity = Vector3(0, fall, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	if soft:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 64
		tex.height = 64
		m.albedo_texture = tex
	quad.material = m
	p.mesh = quad
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

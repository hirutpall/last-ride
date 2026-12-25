class_name D19Chase
extends Node3D
## Draft 19 M2: the police in the race ([d19_chase] in data/draft4.cfg), a part
## of D19Race (race.chase).
##   meter      0..1, how close the cops are: up when he is slow and with each
##              crash, down when he is fast
##   chase      two police cars behind him: after the 2nd crash and slowing
##              down, or when the meter is full; at 0 they have lost him
##   block      he stands still: they drive round him and stop across the road
##              in front; the line, game over (step_block)
## The cars' places are `gap` = metres behind him, so a lap back (D19Race._wrap)
## changes nothing here.

signal chase_started
signal chase_lost
signal blocked

const LENGTH := 4.8

var race: D19Race
var meter := 0.0
var chasing := false
var blocking := false
## 0..1: the camera moves back so the cars behind him are seen (D18Drive).
var view := 0.0
var cars: Array[Dictionary] = []  # {node, gap, side, slide, lane}
var _standing := 0.0
var _halt_grace := 0.0
var _urge_in := 0.0
var _slow_after_crash := false
var _t := 0.0
var _said := false
var _going := false
var _cops: Array[D4Rig] = []
var _red: StandardMaterial3D
var _blue: StandardMaterial3D
var _halos: Array = []  # [red, blue] per car
var _light: OmniLight3D
var _siren: AudioStreamPlayer
var _siren_t := 0.0  # seconds since they came
var _bar: ColorRect
var _bar_box: ColorRect
var _edges: Array[TextureRect] = []
var _box: D18Box
var _cam := Transform3D()

static var _mesh: ArrayMesh


static func on() -> bool:
	return Config.has_value("d19_chase", "enabled") and bool(Config.value("d19_chase", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_chase", key)


static func _f(key: String) -> float:
	return float(_c(key))


# --- making everything ----------------------------------------------------------------

func build(r: D19Race) -> void:
	race = r
	_red = _lamp(Color(1, 0.05, 0.03))
	_blue = _lamp(Color(0.08, 0.25, 1))
	if _mesh == null:
		_mesh = _model()
	await get_tree().process_frame
	for i in 2:
		cars.append({"node": _make_car(), "gap": 60.0, "side": 0.0, "slide": 0.0, "lane": 0})
		await get_tree().process_frame
	if D19Detail.value("chase_light") > 0.0:
		_light = OmniLight3D.new()
		_light.omni_range = 13.0
		_light.light_energy = 3.0
		_light.visible = false
		add_child(_light)
	for i in 2:
		_cops.append(_make_cop(i))
		await get_tree().process_frame
	_siren = AudioStreamPlayer.new()
	_siren.stream = AudioCues.stream_of("police_siren")
	_siren.bus = AudioCues.BUS
	_siren.volume_db = -60.0
	add_child(_siren)


static func _lamp(color: Color) -> StandardMaterial3D:
	return D18Shapes.material(color, 0.3, 0.0, 0.1)


## A white police jeep with a blue band. Front is -Z.
static func _model() -> ArrayMesh:
	var s := D18Shapes.new()
	s.box("white", Vector3(1.84, 0.62, 4.5), Vector3(0, 0.78, 0))
	s.box("white", Vector3(1.7, 0.12, 1.25), Vector3(0, 1.14, -1.5), Basis(Vector3.RIGHT, -0.05))
	s.box("glass", Vector3(1.62, 0.56, 2.75), Vector3(0, 1.38, 0.72))
	s.box("white", Vector3(1.68, 0.09, 2.75), Vector3(0, 1.7, 0.72))
	for x: float in [-0.79, 0.79]:
		for z: float in [-0.6, 0.35, 1.25, 2.05]:
			s.box("white", Vector3(0.08, 0.58, 0.1), Vector3(x, 1.38, z))
		s.box("blue_band", Vector3(0.03, 0.2, 4.3), Vector3(signf(x) * 0.93, 0.84, 0))
		s.box("dark", Vector3(0.05, 0.06, 2.3), Vector3(signf(x) * 0.95, 0.42, 0))
		s.box("lamp", Vector3(0.36, 0.17, 0.04), Vector3(signf(x) * 0.66, 0.9, -2.26))
		s.box("tail", Vector3(0.14, 0.34, 0.04), Vector3(signf(x) * 0.82, 0.95, 2.26))
		s.box("white", Vector3(0.2, 0.14, 0.1), Vector3(signf(x) * 1.0, 1.2, -0.62))
	s.box("dark", Vector3(0.92, 0.2, 0.04), Vector3(0, 0.9, -2.26))
	s.box("dark", Vector3(1.9, 0.2, 0.2), Vector3(0, 0.5, -2.28))
	s.box("dark", Vector3(1.9, 0.2, 0.16), Vector3(0, 0.5, 2.28))
	s.box("dark", Vector3(1.3, 0.05, 0.3), Vector3(0, 1.77, 0.05))
	s.box("red", Vector3(0.56, 0.15, 0.26), Vector3(-0.33, 1.86, 0.05))
	s.box("blue", Vector3(0.56, 0.15, 0.26), Vector3(0.33, 1.86, 0.05))
	for x: float in [-0.82, 0.82]:
		for z: float in [-1.42, 1.42]:
			s.cyl("dark", 0.39, 0.26, Vector3(x, 0.39, z), "x", 18)
			s.cyl("rim", 0.21, 0.28, Vector3(x, 0.39, z), "x", 12)
	return s.mesh({
		"white": D18Shapes.material(Color(0.86, 0.87, 0.9), 0.3),
		"glass": D18Shapes.material(Color(0.02, 0.025, 0.035), 0.1),
		"blue_band": D18Shapes.material(Color(0.03, 0.12, 0.55), 0.4),
		"dark": D18Shapes.material(Color(0.02, 0.02, 0.022), 0.8),
		"rim": D18Shapes.material(Color(0.5, 0.5, 0.52), 0.4, 0.6),
		"lamp": D18Shapes.material(Color(1, 0.97, 0.88), 0.2, 0.0, 2.4),
		"tail": D18Shapes.material(Color(1, 0.05, 0.03), 0.3, 0.0, 1.4),
		"red": _lamp(Color(1, 0.05, 0.03)), "blue": _lamp(Color(0.08, 0.25, 1))})


func _make_car() -> Node3D:
	var node := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = _mesh
	for i in _mesh.get_surface_count():  # this chase's own flashing lamps
		var m := _mesh.surface_get_material(i) as StandardMaterial3D
		if m.albedo_color.is_equal_approx(_red.albedo_color) and m.emission_energy_multiplier < 1.0:
			body.set_surface_override_material(i, _red)
		elif m.albedo_color.is_equal_approx(_blue.albedo_color):
			body.set_surface_override_material(i, _blue)
	node.add_child(body)
	for item: Array in [[Vector3(0, 1.213, -1.5), Vector3(-PI / 2.0 - 0.05, PI, 0)], [Vector3(-0.955, 1.06, 0.3), Vector3(0, -PI / 2.0, 0)], [Vector3(0.955, 1.06, 0.3), Vector3(0, PI / 2.0, 0)]]:
		var l := Label3D.new()
		l.text = "POLICE"
		l.font_size = 72
		l.pixel_size = 0.0036
		l.modulate = Color(0.03, 0.1, 0.5)
		l.outline_size = 0
		l.position = item[0]
		l.rotation = item[1]
		node.add_child(l)
	var pair := []
	for item: Array in [[Color(1, 0.08, 0.05, 0.8), -0.33], [Color(0.1, 0.3, 1, 0.9), 0.33]]:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 1.9
		q.material = D18StreetLights._glow_material(item[0], true)
		var h := MeshInstance3D.new()
		h.mesh = q
		h.position = Vector3(item[1], 1.95, 0.05)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(h)
		pair.append(h)
	_halos.append(pair)
	var glow := QuadMesh.new()
	glow.size = Vector2.ONE * 0.9
	glow.material = D18StreetLights._glow_material(Color(1, 0.95, 0.82, 0.8), true)
	for x: float in [-0.66, 0.66]:
		var h := MeshInstance3D.new()
		h.mesh = glow
		h.position = Vector3(x, 0.9, -2.35)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(h)
	node.visible = false
	add_child(node)
	return node


## A policeman in khaki with a cap and a belt.
func _make_cop(i: int) -> D4Rig:
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, _c("uniform"), false, _c("uniform"))
	if D27Cast.one(r, "police", i):  # Draft 27: a real body
		add_child(r)
		r.visible = false
		r.process_mode = Node.PROCESS_MODE_DISABLED
		return r
	var cap := D18Shapes.material(_c("cap"), 0.7)
	var head: BoneAttachment3D = r.joints["head"]
	var top := r._rest("Head").y - 0.02 + D4Rig.HEAD.y
	var z := r._rest("Head").z - 0.01
	r._box(head, Vector3(0.27, 0.09, 0.29), Vector3(0, top + 0.02, z), cap)
	r._box(head, Vector3(0.22, 0.02, 0.1), Vector3(0, top - 0.02, z + 0.17), D18Shapes.material(Color(0.03, 0.03, 0.03), 0.3))
	if D19Clothes.of(r):
		D19Clothes.outfit(r, "tucked", {"shirt": _c("uniform"), "trousers": _c("uniform"), "belt": Color(0.2, 0.08, 0.03)})
	else:
		r._box(r.joints["hips"], Vector3(D4Rig.TORSO.x * 1.03, 0.06, D4Rig.TORSO.z * 1.08), Vector3(0, r._rest("Spine").y - 0.01, 0), D18Shapes.material(Color(0.2, 0.08, 0.03), 0.5))
	add_child(r)
	r.visible = false
	r.process_mode = Node.PROCESS_MODE_DISABLED
	return r


func build_ui(to: Control) -> void:
	var word := race._label(28, Vector2(260, 104), 300)
	word.text = str(_c("meter_text"))
	_bar_box = ColorRect.new()
	_bar_box.color = Color(0, 0, 0, 0.55)
	_bar_box.anchor_left = 0.5
	_bar_box.anchor_right = 0.5
	_bar_box.offset_left = 314
	_bar_box.offset_right = 506
	_bar_box.offset_top = 148
	_bar_box.offset_bottom = 172
	_bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(_bar_box)
	_bar = ColorRect.new()
	_bar.position = Vector2(4, 4)
	_bar.size = Vector2(0, 16)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_box.add_child(_bar)
	# Red and blue light from the sides of the screen while they are near.
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 4
	for i in 2:
		var e := TextureRect.new()
		e.texture = tex
		e.stretch_mode = TextureRect.STRETCH_SCALE
		e.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		e.flip_h = i == 1
		e.anchor_bottom = 1.0
		e.anchor_left = i
		e.anchor_right = i
		e.offset_left = 0.0 if i == 0 else -260.0
		e.offset_right = 260.0 if i == 0 else 0.0
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		e.modulate = Color(1, 1, 1, 0)
		to.add_child(e)
		_edges.append(e)


# --- the chase --------------------------------------------------------------------------

func begin() -> void:
	_halt_grace = _f("start_grace")


## After RETRY: nobody is chasing.
func reset() -> void:
	leaving = false
	_dark = false
	meter = 0.0
	blocking = false
	race.halting = false
	_standing = 0.0
	_slow_after_crash = false
	_said = false
	view = 0.0
	_stop_chase()
	for r in _cops:
		r.visible = false
		r.process_mode = Node.PROCESS_MODE_DISABLED
	if _box:
		_box.queue_free()
		_box = null


func crashed(count: int) -> void:
	meter = minf(meter + _f("crash_add"), 1.0)
	_halt_grace = _f("crash_grace")
	_slow_after_crash = count >= int(_f("crashes"))


func step(delta: float) -> void:
	_t += delta
	var speed := race.drive.speed
	_halt_grace = maxf(_halt_grace - delta, 0.0)
	var ending := D19Race._f("seconds") - race.drive.time < _f("leave_before_end")
	var slow := _f("slow_speed")
	if ending:
		meter = maxf(meter - _f("leave_rate") * delta, 0.0)
	elif _halt_grace <= 0.0 or chasing:
		if speed < slow:
			meter = minf(meter + _f("rise") * (1.0 - speed / slow) * delta, 1.0)
		else:
			meter = maxf(meter - _f("fall") * (speed - slow) / (float(D18Drive._c("top")) - slow) * delta, 0.0)
	if not chasing and not ending and (meter >= 1.0 or (_slow_after_crash and speed < slow)):
		_start_chase()
	elif chasing and meter <= 0.0:
		_stop_chase()
		chase_lost.emit()
		race.say(str(_c("lost_text")), Color(0.4, 0.9, 1), 1.6)
	if chasing:
		_step_cars(delta)
		_urge_in -= delta
		if _urge_in <= 0.0 and speed < slow and not ending:
			_urge_in = _f("urge_every")
			race.say(str(_c("urge_text")), Color(1, 0.45, 0.2), 1.6)
	view = move_toward(view, 1.0 if chasing and not ending else 0.0, delta * 0.9)
	_show(delta)
	_standing = _standing + delta if speed < _f("halt_speed") and _halt_grace <= 0.0 else 0.0
	if _standing >= _f("halt_seconds"):
		_block()


func _start_chase() -> void:
	chasing = true
	_slow_after_crash = false
	meter = maxf(meter, _f("start_meter"))
	_urge_in = _f("urge_every")
	var free := [-1, 0, 1].filter(func(l: int) -> bool: return l != race.lane)
	for i in 2:
		var c := cars[i]
		c.gap = 48.0 + i * 9.0
		c.lane = free[i]
		c.side = c.lane * D19Race.LANE
		c.slide = 0.0
		(c.node as Node3D).visible = true
	_siren_t = 0.0
	if _siren.stream and not _siren.playing:
		_siren.play()
	race.say(str(_c("start_text")), Color(1, 0.3, 0.2), 2.2)
	chase_started.emit()


func _stop_chase() -> void:
	chasing = false
	for c in cars:
		(c.node as Node3D).visible = false
	if _light:
		_light.visible = false
	_siren.stop()
	for e in _edges:
		e.modulate.a = 0.0


## A vehicle is about to come through this lane at the police car's place.
func _taken(lane: int, at: float) -> bool:
	for v in race.vehicles:
		var way := float(v.at) - at
		if absf(float(v.side) - lane * D19Race.LANE) < 3.0 and way > -8.0 and way < (race.drive.speed + D19Race._f("traffic_speed")) * _f("look"):
			return true
	return false


## Each stays beside his lane; when something comes there it changes to the
## other lane, or drops back and hides behind him.
func _step_cars(delta: float) -> void:
	var near := lerpf(_f("gap_far"), _f("gap_near"), minf(meter / _f("near_from"), 1.0))
	for i in 2:
		var c := cars[i]
		var other := cars[1 - i]
		var here := race.at - float(c.gap)
		if c.lane == race.lane or c.lane == other.lane or absi(int(c.lane) - race.lane) == 2 or _taken(c.lane, here):
			var best := 99
			var pick: int = c.lane
			for l in [-1, 0, 1]:
				if _taken(l, here):
					continue
				var cost := absi(l - int(c.lane)) + (2 if absi(l - race.lane) == 2 and i == 0 else 0) + (6 if l == race.lane else 0) + (2 if l == other.lane else 0)
				if cost < best:
					best = cost
					pick = l
			c.lane = pick
		var want := near + i * (LENGTH + 0.9)
		if c.lane == race.lane or absf(float(c.side) - race.side) < 2.6:
			want = maxf(want, _f("hide_gap") + i * (LENGTH + 0.9))
		c.gap = move_toward(c.gap, want, _f("close_speed") * delta * clampf(absf(want - float(c.gap)) / 5.0, 0.15, 1.0))
		c.slide += ((c.lane * D19Race.LANE - float(c.side)) * 100.0 - 20.0 * float(c.slide)) * delta
		c.side += float(c.slide) * delta
		_place(c, here, 0.0)


func _place(c: Dictionary, at: float, turned: float) -> void:
	var here := race.drive.road_at(maxf(at, 1.0))
	var dir: Vector3 = here[1]
	var node: Node3D = c.node
	node.position = (here[0] as Vector3) + dir.cross(Vector3.UP) * float(c.side)
	node.rotation = Vector3(0, atan2(-dir.x, -dir.z) - clampf(float(c.slide) / maxf(race.drive.speed, 15.0), -0.4, 0.4) + turned, -clampf(float(c.slide) * 0.006, -0.08, 0.08))


func _show(delta: float) -> void:
	var first := fmod(_t * _f("flash_rate"), 1.0) < 0.5
	_red.emission_energy_multiplier = 5.0 if first else 0.1
	_blue.emission_energy_multiplier = 0.1 if first else 5.0
	for pair: Array in _halos:
		(pair[0] as Node3D).visible = first and not _dark
		(pair[1] as Node3D).visible = not first and not _dark
	if _dark:
		_red.emission_energy_multiplier = 0.1
		_blue.emission_energy_multiplier = 0.1
	var near := 0.0
	if chasing:
		near = clampf(1.0 - (float(cars[0].gap) - 5.0) / 40.0, 0.0, 1.0)
	if _light:
		_light.visible = chasing and not _dark
		_light.light_color = Color(1, 0.1, 0.06) if first else Color(0.12, 0.3, 1)
		_light.position = (cars[0].node as Node3D).position + Vector3.UP * 2.4
	# Loud when they arrive, then quiet for as long as they are on his tail.
	if chasing:
		_siren_t += delta
	var quiet := _siren_t > _f("siren_loud_seconds")
	var db := linear_to_db(maxf(near, 0.02)) + (_f("siren_chase_db") if quiet else _f("siren_db"))
	_siren.volume_db = lerpf(_siren.volume_db, db, 1.0 - exp(-(1.5 if quiet else 4.0) * delta))
	for i in 2:
		_edges[i].modulate = Color(1, 0.08, 0.05) if first == (i == 0) else Color(0.1, 0.25, 1)
		_edges[i].modulate.a = near * _f("edge_light")
	_bar.size.x = 184.0 * meter
	var alarm := meter > 0.7 and fmod(_t * 3.0, 1.0) < 0.5
	_bar.color = Color.WHITE if alarm else Color(0.2, 0.5, 1).lerp(Color(1, 0.15, 0.1), meter)


## The race is over (its time, or SKIP AREA).
func finished() -> void:
	_stop_chase()
	view = 0.0


# --- the third crash: they stop behind the wreck -----------------------------------------

func step_wreck(delta: float) -> void:
	if not chasing:
		return
	_t += delta
	for i in 2:
		var c := cars[i]
		var want := 11.0 + i * 7.0
		# (He slides to a stop; the gap closes until they stand.)
		c.gap = move_toward(c.gap, want, delta * clampf(absf(want - float(c.gap)) * 1.5, 0.5, 18.0))
		c.slide = 0.0
		_place(c, race.at - float(c.gap), 0.0)
	_show(delta)
	for e in _edges:
		e.modulate.a = 0.0


# --- he stopped: blocked from the front ----------------------------------------------------

func _block() -> void:
	blocking = true
	_t = 0.0
	_going = false
	_said = false
	race.caught()
	if not chasing:
		_start_chase()
		race.say("", Color.WHITE, 0.0)
	view = 0.0
	for e in _edges:
		e.modulate.a = 0.0
	# Round him on the side where there is room. In an outer lane both pass on
	# the same side: then the first one goes further, so the second need not
	# drive through it.
	cars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.gap) < float(b.gap))
	var same := race.lane != 0
	for i in 2:
		var c := cars[i]
		var way := -1 if i == 0 else 1
		if absi(race.lane + way) > 1:
			way = -way
		c.gap = maxf(float(c.gap), 9.0 + i * 8.0)
		c.pass = race.side + way * 4.6
		var far := (i == 0) if same else (i == 1)
		c.end = race.at + (10.6 if far else 7.6)
		if same:
			c.end_side = race.side + race.lane * (0.6 if far else -2.4)
		else:
			c.end_side = race.side + (-1.9 if i == 0 else 2.6)
		c.turn = -way * deg_to_rad(72.0)
		c.at = race.at - float(c.gap)
	_cam = race.drive.cam.transform
	blocked.emit()


func step_block(delta: float) -> void:
	_t += delta
	var there := 0
	if not _going and _t > _f("block_wait"):
		# Who is already beside him still drives past first.
		_going = not race.vehicles.any(func(v: Dictionary) -> bool: return v.thrown == null and float(v.at) < race.at + 15.0 and float(v.at) > race.at - 24.0) or _t > 4.0
	for c in cars:
		var left := maxf(float(c.end) - float(c.at), 0.0)
		if _going:
			c.at += minf(minf(sqrt(2.0 * 13.0 * left) + 0.3, 24.0) * delta, left)
		if left < 0.05:
			there += 1
		var k := smoothstep(race.at + 1.5, c.end, c.at)
		var before := float(c.side)
		c.side = move_toward(c.side, lerpf(c.pass, c.end_side, k), (11.0 if _going else 0.0) * delta)
		c.slide = 0.0
		_place(c, c.at, float(c.turn) * smoothstep(float(c.end) - 6.5, c.end, c.at) - clampf((float(c.side) - before) / maxf(delta, 0.001) * 0.03, -0.3, 0.3))
	_show(delta)
	for e in _edges:
		e.modulate.a = 0.0
	if there == 2 and not _said:
		_said = true
		_t = 100.0
		_get_out()
	if _said:
		_step_cops(delta)
		if _t > 100.0 + _f("end_after") and not race.over:
			race.show_game_over(str(_c("over_title")), str(_c("over_text")))
	# The camera: from behind him to a place at his side, seeing both.
	var here := race.drive.road_at(race.at)
	var dir: Vector3 = here[1]
	var right := dir.cross(Vector3.UP)
	var s := -1.0 if race.side > 0.0 else 1.0
	var from: Vector3 = race.drive.car.position - dir * 4.6 + right * s * 3.9 + Vector3.UP * 2.5
	var to := Transform3D(Basis(), from).looking_at(race.drive.car.position + dir * 5.6 + Vector3.UP * 0.8, Vector3.UP)
	_cam = _cam.interpolate_with(to, 1.0 - exp(-2.2 * delta))
	race.drive.cam.transform = _cam
	race.drive.cam.fov = lerpf(race.drive.cam.fov, 58.0, 1.0 - exp(-2.2 * delta))


func _get_out() -> void:
	var here := race.drive.road_at(race.at)
	var dir: Vector3 = here[1]
	for i in 2:
		var r := _cops[i]
		r.visible = true
		r.process_mode = Node.PROCESS_MODE_INHERIT
		r.position = _spot(i, 6.3 if i == 0 else 7.6)
		r.rotation.y = atan2(dir.x, dir.z)  # (a D4Rig looks along its -Z: towards him)
		r.play("walk")
	AudioCues.play("door_slam")
	_box = D18Box.new()
	add_child(_box)
	_box.say(str(_c("cop_name")), str(_c("cop_line")), _f("end_after"))


func _spot(i: int, ahead: float) -> Vector3:
	var here := race.drive.road_at(race.at + ahead)
	return (here[0] as Vector3) + (here[1] as Vector3).cross(Vector3.UP) * (race.side + (-0.7 if i == 0 else 1.0))


func _step_cops(delta: float) -> void:
	for i in 2:
		var r := _cops[i]
		var goal := _spot(i, 3.9 + i * 0.5)
		if r.position.distance_to(goal) > 0.05:
			r.position = r.position.move_toward(goal, 1.9 * delta)
		elif r.current() == "walk":
			D18Stand.play(r)


# --- the blockade: they stop behind the wrecks (D19Blockade) ----------------------------------

var arrived := false
var leaving := false
var _dark := false  # their lamps are off


## Both jeeps come up the road and stop side by side at `to` metres.
func arrive(to: float, way: float) -> void:
	leaving = false
	_dark = false
	arrived = false
	_said = false
	_t = 0.0
	chasing = true
	view = 0.0
	for i in 2:
		var c := cars[i]
		c.end = to - i * 1.6
		c.at = to - 42.0 - i * 9.0
		c.side = way * (3.3 if i == 0 else -2.6)
		c.slide = 0.0
		c.gap = 8.0
		c.turn = way * (0.42 if i == 0 else -0.42)
		(c.node as Node3D).visible = true
	_siren_t = 0.0
	_siren.volume_db = -20.0
	if _siren.stream and not _siren.playing:
		_siren.play()


func step_arrive(delta: float) -> void:
	if leaving:
		_step_leave(delta)
		return
	_t += delta
	var there := 0
	for c in cars:
		var left := maxf(float(c.end) - float(c.at), 0.0)
		c.at += minf((minf(sqrt(2.0 * 9.0 * left), 22.0) + 0.3) * delta, left)
		if left < 0.05:
			there += 1
		_place(c, c.at, float(c.turn) * smoothstep(float(c.end) - 7.0, c.end, c.at))
	_show(delta)
	for e in _edges:
		e.modulate.a = 0.0
	if there == 2 and not arrived:
		arrived = true
		AudioCues.play("door_slam")
		for i in 2:
			var node: Node3D = cars[i].node
			var r := _cops[i]
			r.visible = true
			r.process_mode = Node.PROCESS_MODE_INHERIT
			var inner := -signf(float(cars[i].side))
			r.position = node.position + node.basis * Vector3(inner * 1.4, 0, -0.4)
			r.set_meta("goal", node.position + node.basis * Vector3(inner * 1.2, 0, -3.6))
			r.play("walk")
	if arrived:
		for r in _cops:
			var goal: Vector3 = r.get_meta("goal")
			var to := goal - r.position
			if to.length() > 0.05:
				r.position = r.position.move_toward(goal, 1.8 * delta)
				r.rotation.y = atan2(-to.x, -to.z)
			elif r.current() == "walk":
				D18Stand.play(r)


## "Arrest them!": the two policemen come a little nearer.
func step_forward() -> void:
	for i in 2:
		var node: Node3D = cars[i].node
		_cops[i].set_meta("goal", (_cops[i].get_meta("goal") as Vector3) + race.drive.road_at(float(cars[i].end))[1] * 1.6)
		_cops[i].play("walk")


## The mafia sends them away: back to the doors, in, and off in reverse.
func leave() -> void:
	leaving = true
	_t = 0.0
	_siren.stop()
	for i in 2:
		var c := cars[i]
		var node: Node3D = c.node
		c.erase("in")
		c.back = 0.0
		_cops[i].set_meta("goal", node.position + node.basis * Vector3(-signf(float(c.side)) * 1.35, 0, -0.4))
		_cops[i].play("walk", 1.2)


func _step_leave(delta: float) -> void:
	_t += delta
	_dark = true
	for i in 2:
		var c := cars[i]
		var r := _cops[i]
		if not c.has("in"):
			var goal: Vector3 = r.get_meta("goal")
			var to := goal - r.position
			r.position = r.position.move_toward(goal, 2.6 * delta)
			if to.length() > 0.05:
				r.rotation.y = atan2(-to.x, -to.z)
			else:
				c["in"] = true
				r.visible = false
				r.process_mode = Node.PROCESS_MODE_DISABLED
				AudioCues.play("door_slam")
		else:
			c.back = minf(float(c.back) + 5.0 * delta, 9.0)
			c.at -= float(c.back) * delta
		_place(c, c.at, float(c.turn) * smoothstep(float(c.end) - 7.0, c.end, c.at))
	_show(delta)
	for e in _edges:
		e.modulate.a = 0.0


## Out of the picture: they are not drawn any more.
func gone() -> void:
	_stop_chase()
	for r in _cops:
		r.visible = false
		r.process_mode = Node.PROCESS_MODE_DISABLED
	leaving = true
	for c in cars:
		c["in"] = true
	race.blockade._police = false

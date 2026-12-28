class_name D19Race
extends Node3D
## Draft 19 M1: the 100 s race with oncoming traffic ([d19_race] in
## data/draft4.cfg), a part of D18Drive (drive.race). D18Drive keeps the road,
## gas, brake, nitrous, camera and sound; this has:
##   lanes      one press left / right = one lane (swerve)
##   traffic    rows of 1 or 2 oncoming vehicles, one lane always free
##   near miss  pressed within near_seconds before the impact: nitrous full
##   crashes    1 and 2: bent car, much slower; 3: the end (step_end), RETRY
##   Arjun      drives ahead and dodges the same traffic
## Places are `at` = metres along the road and `side` = metres right of its
## middle. The road repeats: after LOOP_FROM + LOOP metres everything is put
## back by LOOP (_wrap); that place looks the same, so nobody sees it.

signal near_miss
signal crashed(count: int)
signal game_over

# The lap: whole numbers of CHUNK, of the lamp spacings (40, 32, 24 m) and of
# the road's 18 m joints. Change them only together.
const CHUNK := 120.0
const LOOP_FROM := 360.0
const LOOP := 2880.0
const SIGHT := 900.0  # the camera's reach: this much road lies after the lap
const SIGN_EVERY := 4  # pieces
const LANE := 5.0
const CAR := Vector2(0.95, 2.2)  # half width, half length

var drive: D18Drive
var at := 0.0
var side := 0.0
var lane := 0  # -1, 0, 1
var hits := 0
var perfects := 0
var laps := 0
var _skip: Button  # SKIP RACE
var _skipping := false
var dead := false
var _loose := false  # he flies as a loose body (D19Ragdoll)
var over := false  # game over is shown
var shake := 0.0
var lead_side := 0.0
## Vehicles: {node, kind, at, side, half (Vector2), perfect, honked, thrown}
var vehicles: Array[Dictionary] = []
var _rows: Array[Dictionary] = []  # {at, free: Array of lanes}
var _slide := 0.0  # m/s sideways
var _lead_slide := 0.0
var _lead_lane := 0
var _last_row := 0.0
var _free := 0
var _grace := 0.0
var _spin := 0.0
var _spin_t := 0.0
var _meshes := {}  # "kind_variant" -> mesh
var _spare := {}  # the same -> nodes not in use
## Lost races one after another (kept over RETRY and a restart; 0 again when he gets through).
static var fails := 0
var _rng := RandomNumberGenerator.new()
var _marker: MeshInstance3D
var _marker_mat: StandardMaterial3D
var _smoke: CPUParticles3D
var _bits: CPUParticles3D
var _sparks: CPUParticles3D
var _hole: MeshInstance3D
var _halo_left: Array[Node3D] = []
var _rig: D4Rig
var _pivot: Node3D
var _spray: CPUParticles3D
var _pool: MeshInstance3D
var _ui: Control
var _time_label: Label
var _gap_label: Label
var _boxes: Array[ColorRect] = []
var _note: Label
var _note_tween: Tween
var _flash: ColorRect
var _end_ui: Control
var _dim: Tween
var _t := 0.0  # the third crash's own clock
var _fly := Vector3.ZERO
var _cam_at := Vector3.ZERO
var _focus := Vector3.ZERO
var _landed := false
var _slide_dir := Vector3.FORWARD
## Draft 19 M2: the police (null = off). halting: the traffic stops for them.
var chase: D19Chase
var halting := false
## Draft 19 M3: the blockades at the end (null = off).
var blockade: D19Blockade


static func on() -> bool:
	return Config.has_value("d19_race", "enabled") and bool(Config.value("d19_race", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_race", key)


static func _f(key: String) -> float:
	return float(_c(key))


static func road_length() -> float:
	return LOOP_FROM + LOOP + SIGHT


# --- making everything (while the lane scene plays) -----------------------------------

func build(d: D18Drive) -> void:
	drive = d
	_rng.randomize()
	var maker = load("res://scripts/world/background_traffic.gd").new()
	for kind: String in _c("kinds"):
		for variant in 3:
			var key := "%s_%d" % [kind, variant if kind in ["car", "lorry"] else 0]
			if not _meshes.has(key):
				_meshes[key] = maker._make_mesh(kind, variant)
				await get_tree().process_frame
	maker.free()
	await D19Damage.prepare(drive.car)
	# The sign over a vehicle on his lane: yellow, green in the last moment.
	_marker = MeshInstance3D.new()
	var tri := PrismMesh.new()
	tri.size = Vector3(1.5, 1.2, 0.12)
	_marker.mesh = tri
	_marker_mat = D18Shapes.material(Color(1, 0.8, 0.1))
	_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_mat.disable_fog = true
	_marker.material_override = _marker_mat
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	add_child(_marker)
	_smoke = make_smoke(drive.car)
	_bits = _burst(Vector3(0.09, 0.05, 0.07), Color(0.75, 0.85, 0.9), 0.9)
	_sparks = _burst(Vector3(0.03, 0.03, 0.16), Color(1, 0.65, 0.2), 0.45)
	_hole = D19Damage.windscreen_hole()
	_hole.visible = false
	drive.car._body.add_child(_hole)
	_pivot = Node3D.new()
	_pivot.visible = false
	add_child(_pivot)
	_rig = HumanoidBody.make(HumanoidBody.Who.PLAYER)
	_pivot.add_child(_rig)
	D18Suit.dress(_rig)
	_rig.position.y = -0.95  # (turns round his hips)
	_rig.set_process(false)
	if GoreSettings.blood_on():
		_make_blood()
	await get_tree().process_frame
	if D19Chase.on():
		chase = D19Chase.new()
		add_child(chase)
		await chase.build(self)
	if D19Blockade.on():
		blockade = D19Blockade.new()
		add_child(blockade)
		await blockade.build(self)


## Grey smoke from a broken car's bonnet.
func make_smoke(car: D18Supercar) -> CPUParticles3D:
	var p := car._make_smoke(Vector3(0, 0.85, -1.5))
	p.emitting = false
	p.amount = int(D19Detail.value("race_smoke"))
	p.color = Color(0.9, 0.9, 0.95, 0.4)
	# Keep each puff's own size: without it, puffs not sent out yet are drawn as
	# black circles in the first second.
	p.mesh = p.mesh.duplicate()
	var puff := (p.mesh as QuadMesh).material.duplicate() as StandardMaterial3D
	puff.billboard_keep_scale = true
	(p.mesh as QuadMesh).material = puff
	return p


func _burst(size: Vector3, color: Color, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(int(D19Detail.value("race_bits")), 1)
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.95
	p.lifetime = life
	p.local_coords = false
	p.direction = Vector3(0, 0.6, 1)
	p.spread = 60.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 11.0
	p.angular_velocity_max = 500.0
	p.particle_flag_rotate_y = true
	var m := BoxMesh.new()
	m.size = size
	var mat := D18Shapes.material(color, 0.2)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	p.position = Vector3(0, 0.8, -2.2)
	drive.car.add_child(p)
	return p


## Only with GORE on: drops as he goes through the glass, a pool where he lies.
func _make_blood() -> void:
	var color: Color = Config.value("d6_execute", "blood_color")
	_spray = _burst(Vector3(0.05, 0.05, 0.05), color, 0.8)
	_spray.position = Vector3(0, 1.1, -0.7)
	_spray.direction = Vector3(0, 0.6, -1)
	_pool = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.75
	disc.bottom_radius = 0.75
	disc.height = 0.012
	disc.radial_segments = 20
	disc.rings = 1
	_pool.mesh = disc
	_pool.material_override = D18Shapes.material(color.darkened(0.45), 0.15)
	_pool.visible = false
	add_child(_pool)


# --- the race -----------------------------------------------------------------------

## The player takes over (also after RETRY).
func begin() -> void:
	at = drive._i * drive.STEP + (drive.car.position - drive._points[drive._i]).dot(drive._dirs[drive._i])
	side = drive._side
	lane = clampi(roundi(side / LANE), -1, 1)
	_lead_lane = lane
	lead_side = lane * LANE
	drive._set_lead()
	_last_row = at + _f("first_row")
	_free = lane
	if _ui == null:
		_build_ui()
		(drive._buttons.LEFT as TouchButton).pressed.connect(swerve.bind(-1))
		(drive._buttons.RIGHT as TouchButton).pressed.connect(swerve.bind(1))
	_ui.visible = true
	_skip.visible = blockade != null and bool(_c("skip_button"))
	_show_hits()
	if chase:
		chase.begin()
	var words := _try_hint()
	if words != "":
		say(words, Color(1, 0.85, 0.3), _f("fail_hint_seconds"))
	else:
		say(str(_c("hint")), Color.WHITE, 4.5)
	AudioCues.play("tutorial_hint")


## After some lost races in a row: other words at the start ([d19_race] fail_hints).
func _try_hint() -> String:
	var all: Array = _c("fail_hints")
	return str(all[fails]) if fails < all.size() else ""


func _racing() -> bool:
	return drive.running and not drive.intro and not drive.over and not dead


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_A, KEY_LEFT:
			swerve(-1)
		KEY_D, KEY_RIGHT:
			swerve(1)


## One press = one lane. Pressed at the last moment before an impact, the
## vehicle is marked: if he gets past it, that was a perfect near miss.
func swerve(way: int) -> void:
	if not _racing():
		return
	var to := clampi(lane + way, -1, 1)
	if to == lane:
		return
	lane = to
	var v := _threat()
	if not v.is_empty() and seconds_to(v) <= _f("near_seconds"):
		v.perfect = true


## Seconds until his nose meets the vehicle's.
func seconds_to(v: Dictionary) -> float:
	return (float(v.at) - (v.half as Vector2).y - at - CAR.y) / maxf(drive.speed + _f("traffic_speed"), 1.0)


## The nearest vehicle he would run into where the car is now.
func _threat() -> Dictionary:
	var best := {}
	for v in vehicles:
		if v.thrown == null and seconds_to(v) > 0.0 and absf(side - float(v.side)) < CAR.x + (v.half as Vector2).x:
			if best.is_empty() or float(v.at) < float(best.at):
				best = v
	return best


## SKIP RACE (button; also on the GAME OVER card): black for a moment, then right before
## the first row of autos, so the cutscene starts by itself ([d19_race] skip_*).
func skip_to_scene() -> void:
	if blockade == null or drive.intro or drive.over or drive.time <= 0.0 or _skipping:
		return
	if blockade.stage == "drive" and blockade.first - at < _f("skip_before"):
		return  # (nearly there)
	if not blockade.stage in ["", "drive"]:
		return
	_skipping = true
	_skip.visible = false
	drive._black.color.a = 1.0
	if dead and not retry():
		_skipping = false
		drive._black.color.a = 0.0
		return
	drive._black.color.a = 1.0
	_skip.visible = false  # (RETRY shows both again)
	if is_instance_valid(drive.go_label):
		drive.go_label.visible = false
	for who in ["near_miss", "third_crash"]:
		D17GameSpeed.clear(who)
	if chase:
		chase.finished()
	for v: Dictionary in vehicles.duplicate():
		_remove(v)
	_rows.clear()
	_note.modulate.a = 0.0
	drive.time = maxf(drive.time, _f("seconds") - D19Blockade._f("place_before"))
	if blockade.stage == "":
		blockade.place()
	at = blockade.first - _f("skip_before")
	side = lane * LANE
	_slide = 0.0
	_spin = 0.0
	drive.speed = D19Blockade._f("approach_speed")
	drive._lead_at = blockade.first - _f("skip_before") * 0.5
	drive._lead_speed = drive.speed
	drive.put_car(at, side, 0.0)
	drive._cam_yaw = drive._yaw
	drive._set_lead()
	print("[D19Race] SKIP RACE: %d m before the blockade (d19_race.gd skip_to_scene; [d19_race] skip_*)" % int(blockade.first - at))
	var tween := create_tween()
	tween.tween_interval(0.25)
	tween.tween_property(drive._black, "color:a", 0.0, 0.35)
	tween.tween_callback(func() -> void: _skipping = false)


func step(delta: float) -> void:
	_grace = maxf(_grace - delta, 0.0)
	shake = move_toward(shake, 0.0, delta * 0.5)
	# Sideways: a spring to the lane's middle, weaker when he is slow.
	var pull := _f("swerve") * clampf(drive.speed / 25.0, 0.0, 1.0)
	_slide += ((lane * LANE - side) * pull * pull - 2.0 * pull * _slide) * delta
	side += _slide * delta
	at += drive.speed * delta
	_wrap()
	# The nose follows the swerve; a crash shakes the tail.
	_spin_t += delta
	var wag := _spin * exp(-_spin_t * 2.2) * sin(_spin_t * 7.5)
	drive.put_car(at, side, clampf(-atan2(_slide, maxf(drive.speed, 10.0)), -0.45, 0.45) + wag)
	drive._steer = lerpf(drive._steer, clampf(_slide / (_f("swerve") * 1.6), -1.0, 1.0), 1.0 - exp(-14.0 * delta))
	drive.scraping = false
	if not drive.over:
		_make_rows()
	_step_traffic(delta)
	_show(delta)
	if chase and not dead and not drive.over:
		chase.step(delta)
	if blockade and not dead and not drive.over:
		if blockade.stage == "" and _f("seconds") - drive.time <= D19Blockade._f("place_before"):
			blockade.place()
		blockade.step(delta)


## A lap back. Everything that has a place on the road moves with it.
func _wrap() -> void:
	if at < LOOP_FROM + LOOP or (blockade and blockade.stage != ""):
		return
	at -= LOOP
	laps += 1
	_last_row -= LOOP
	drive._lead_at -= LOOP
	for v in vehicles:
		v.at -= LOOP
	for r in _rows:
		r.at -= LOOP
	if drive.lights:
		drive._passed -= roundi(LOOP / (drive.lights._every * drive.STEP))
	drive._passed_sign -= int(LOOP / (CHUNK * SIGN_EVERY))


# --- traffic -----------------------------------------------------------------------

func _make_rows() -> void:
	var left := _f("seconds") - drive.time
	if left < _f("clear_before_end"):
		return
	var k := clampf(drive.time / _f("seconds"), 0.0, 1.0)
	var closing := float(D18Drive._c("top")) + _f("traffic_speed")
	while true:
		var gap := closing * lerpf(_f("gap_start"), _f("gap_end"), k) * _rng.randf_range(0.85, 1.2)
		if _last_row + gap > at + D19Detail.value("race_sight"):
			return
		_last_row += gap
		_make_row(_last_row, not (chase and chase.chasing) and _rng.randf() < lerpf(_f("double_start"), _f("double_end"), k))


## One or two lanes blocked. The free lane is never more than one lane away
## from the free lane before, so there is always a way through.
func _make_row(where: float, two: bool) -> void:
	var blocked: Array[int] = []
	if two:
		var near: Array[int] = []
		for l in [-1, 0, 1]:
			if absi(l - _free) == 1:
				near.append(l)
		_free = near[_rng.randi() % near.size()]
		for l in [-1, 0, 1]:
			if l != _free:
				blocked.append(l)
	else:
		# Mostly in his way, so he has to do something.
		var l := lane if _rng.randf() < _f("in_his_way") else _rng.randi_range(-1, 1)
		blocked.append(l)
		if _free == l:
			_free = 0 if l != 0 else (-1 if _rng.randf() < 0.5 else 1)
	_rows.append({"at": where, "blocked": blocked})
	for l in blocked:
		_add_vehicle(where + _rng.randf_range(-1.5, 1.5), l * LANE + _rng.randf_range(-0.25, 0.25))


func _add_vehicle(where: float, x: float) -> void:
	var key: String = _meshes.keys()[_rng.randi() % _meshes.size()]
	var kind := key.get_slice("_", 0)
	var half: Vector2 = (_c("sizes") as Dictionary)[kind]
	var node: Node3D
	var pool: Array = _spare.get_or_add(key, [])
	if pool.is_empty():
		node = Node3D.new()
		var body := MeshInstance3D.new()
		body.mesh = _meshes[key]
		node.add_child(body)
		_add_lamps(node, half)
		D19Look.shadow(node, half * 1.25)
		add_child(node)
	else:
		node = pool.pop_back()
		node.visible = true
	var v := {"node": node, "key": key, "kind": kind, "at": where, "side": x, "half": half, "perfect": false, "honked": false, "passed": false, "thrown": null, "fall": Vector3.ZERO}
	vehicles.append(v)
	_place(v)


## Lit headlamps (a glow each) and, on HIGH, their light on the road.
func _add_lamps(node: Node3D, half: Vector2) -> void:
	var color := Color(1.0, 0.93, 0.78)
	var glow := QuadMesh.new()
	glow.size = Vector2.ONE * 1.3
	glow.material = D18StreetLights._glow_material(Color(color, 0.95), true)
	for x: float in [-0.75, 0.75]:
		var h := MeshInstance3D.new()
		h.mesh = glow
		h.position = Vector3(x * half.x if half.x > 0.8 else 0.0, 0.75, -half.y - 0.08)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(h)
	if D19Detail.value("race_beams") > 0.0:
		var beam := PlaneMesh.new()
		beam.size = Vector2(4.5, 14.0)
		beam.material = D18StreetLights._glow_material(Color(color, 0.4), false)
		var b := MeshInstance3D.new()
		b.mesh = beam
		b.position = Vector3(0, 0.05, -half.y - 7.0)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(b)


func _place(v: Dictionary) -> void:
	var here := drive.road_at(v.at)
	var dir: Vector3 = here[1]
	var node: Node3D = v.node
	node.position = (here[0] as Vector3) + dir.cross(Vector3.UP) * float(v.side)
	node.rotation = Vector3(0, atan2(dir.x, dir.z), 0)  # towards him
	if v.thrown != null:
		node.position.y = (v.fall as Vector3).y
		node.rotation += v.thrown


func _remove(v: Dictionary) -> void:
	(v.node as Node3D).visible = false
	(_spare[v.key] as Array).append(v.node)
	vehicles.erase(v)


func _step_traffic(delta: float) -> void:
	for v: Dictionary in vehicles.duplicate():
		if v.thrown != null:  # hit: it spins off to the side
			var f: Vector3 = v.fall
			v.at += float(v.push) * delta
			v.push = move_toward(v.push, 0.0, 16.0 * delta)
			v.side = clampf(float(v.side) + f.x * delta, -7.0 + (v.half as Vector2).x, 7.0 - (v.half as Vector2).x)
			f.z -= 14.0 * delta
			f.y = maxf(f.y + f.z * delta, 0.0)
			v.fall = f
			v.thrown = (v.thrown as Vector3) + Vector3(0, float(v.turn) * delta, 0)
			v.turn = move_toward(v.turn, 0.0, 2.2 * delta)
		else:
			v.at -= (_f("traffic_speed") if not halting else _halting_speed(v, delta)) * delta
		if float(v.at) < at - 25.0:
			_remove(v)
			continue
		_place(v)
		if v.thrown != null or dead:
			continue
		var half: Vector2 = v.half
		var ahead := float(v.at) - at
		var beside := absf(side - float(v.side))
		if absf(ahead) < half.y + CAR.y and beside < half.x + CAR.x - _f("forgive"):
			if _grace <= 0.0 and not drive.over:
				_crash(v)
				if dead:
					return
			continue
		if ahead < -(half.y + CAR.y) and not v.passed:
			v.passed = true
			if drive.engine:
				drive.engine.passed(1 if float(v.side) > side else -1, 1.0 if beside < 5.5 else 0.5, drive.speed + _f("traffic_speed"))
			if v.perfect:
				_perfect()
	for r in _rows:
		r.at -= _f("traffic_speed") * delta
	_rows = _rows.filter(func(r: Dictionary) -> bool: return float(r.at) > at - 20.0)
	_last_row -= _f("traffic_speed") * delta
	_warn()


## The police block the road: who is still ahead brakes and queues up.
func _halting_speed(v: Dictionary, delta: float) -> float:
	var speed := float(v.get("speed", _f("traffic_speed")))
	var stop := at + 17.0
	for u in vehicles:
		if absf(float(u.side) - float(v.side)) < 2.5 and float(u.at) < float(v.at) and float(u.at) > at + 14.0:
			stop += (u.half as Vector2).y * 2.0 + 2.0
	var left := float(v.at) - (v.half as Vector2).y - stop
	if float(v.at) > at + 14.0 and speed * speed / maxf(2.0 * left, 0.1) > 6.0:
		speed = maxf(speed - minf(speed * speed / maxf(2.0 * left, 0.1), 40.0) * delta, 0.0)
	v.speed = speed
	return speed


## A sign over the vehicle that is coming at him; it also honks.
func _warn() -> void:
	var v := _threat() if _racing() else {}
	var left := seconds_to(v) if not v.is_empty() else INF
	_marker.visible = left < _f("warn_seconds")
	if not _marker.visible:
		return
	if not v.honked:
		v.honked = true
		if drive.engine:
			drive.engine.shot("honk_bus" if v.kind in ["bus", "lorry"] else ("honk_auto" if v.kind == "auto" else "honk_car"), 1, _f("honk_db"))
	var node: Node3D = v.node
	_marker.position = node.position + Vector3.UP * ((3.9 if v.kind in ["bus", "lorry"] else 2.7) + 0.12 * sin(drive._t * 18.0))
	_marker.rotation = Vector3(0, node.rotation.y, PI)
	_marker_mat.albedo_color = Color(0.2, 1.0, 0.35) if left <= _f("near_seconds") else Color(1, 0.8, 0.1)


func _perfect() -> void:
	perfects += 1
	drive.nitro = 1.0
	drive._spent = false
	AudioCues.play("near_miss")
	say(str(_c("near_text")), Color(0.3, 1, 0.45), 1.1)
	_slow("near_miss", _f("near_slow"), _f("near_slow_seconds"))
	near_miss.emit()


## Slow motion for `seconds` real seconds.
func _slow(who: String, factor: float, seconds: float) -> void:
	if factor >= 1.0 or seconds <= 0.0:
		return
	D17GameSpeed.slow(who, factor)
	get_tree().create_timer(seconds, false, false, true).timeout.connect(_normal_speed.bind(who))


func _normal_speed(who: String) -> void:
	D17GameSpeed.clear(who)


func _exit_tree() -> void:
	for who in ["near_miss", "third_crash", "blockade"]:
		D17GameSpeed.clear(who)


# --- Arjun ---------------------------------------------------------------------------

func step_lead(delta: float) -> void:
	if blockade and blockade.stage == "drive":
		blockade.step_lead(delta)
		return
	# He looks ahead for a blocked lane and takes the nearest free one.
	for r in _rows:
		var way := float(r.at) - drive._lead_at
		if way > 4.0 and way < (drive._lead_speed + _f("traffic_speed")) * _f("lead_look"):
			if _lead_lane in r.blocked:
				var best := _lead_lane
				for l in [0, -1, 1]:
					if not l in r.blocked and (best in r.blocked or absi(l - _lead_lane) < absi(best - _lead_lane)):
						best = l
				_lead_lane = best
			break
	_lead_slide += ((_lead_lane * LANE - lead_side) * 81.0 - 18.0 * _lead_slide) * delta
	lead_side += _lead_slide * delta
	# Near when the player is fast, away when he is slow, never out of sight.
	var share := clampf(drive.speed / float(D18Drive._c("top")), 0.0, 1.0)
	var gap := drive._lead_at - at
	var want := float(D18Drive._c("lead_gap")) + (1.0 - share) * _f("lead_far")
	var most := D18Drive._n("top") + 10.0
	drive._lead_speed = move_toward(drive._lead_speed, clampf(drive.speed + (want - gap) * 0.8, 0.0, most), 45.0 * delta)
	drive._lead_at = maxf(drive._lead_at + drive._lead_speed * delta, at + 10.0)
	drive._set_lead()
	drive.lead.rotation.y -= atan2(_lead_slide, maxf(drive._lead_speed, 12.0))
	drive.lead.lean = clampf(_lead_slide / 18.0, -1.0, 1.0) * 0.06


# --- crashes ---------------------------------------------------------------------------

func _crash(v: Dictionary) -> void:
	hits += 1
	v.perfect = false
	var out := signf(float(v.side) - side)
	if out == 0.0:
		out = 1.0 if _rng.randf() < 0.5 else -1.0
	v.thrown = Vector3.ZERO
	v.push = drive.speed * 0.45
	v.turn = out * _rng.randf_range(3.0, 5.0) * (0.4 if v.kind in ["bus", "lorry"] else 1.0)
	v.fall = Vector3(out * 6.0, 0.0, 1.0 if v.kind in ["bus", "lorry"] else 4.0)
	drive.burning = false
	drive._spent = true
	_grace = _f("grace")
	shake = 0.16
	_spin = -out * 0.32
	_spin_t = 0.0
	_bits.restart()
	_sparks.restart()
	_show_hits()
	_flash.color = Color(1, 0.15, 0.05, 0.4)
	crashed.emit(hits)
	if chase:
		chase.crashed(hits)
	if hits >= int(_f("crashes")):
		_total()
		return
	_bend_car(hits)
	drive.speed *= _f("crash_keep")
	AudioCues.play("car_crash_%d" % mini(hits, 2))
	say(str((_c("crash_texts") as Array)[mini(hits, 2) - 1]), Color(1, 0.35, 0.2), 1.8)


## The car's looks after so many crashes (0 = as new).
func _bend_car(level: int) -> void:
	D19Damage.show(drive.car, level)
	_smoke.emitting = level >= 2
	_hole.visible = level == 3
	if _halo_left.is_empty():
		for n in drive.car.get_children():  # the left tail lamp's glow
			if n is MeshInstance3D and n.position.x < 0.0 and n.position.z > 2.0 and (n as MeshInstance3D).mesh is QuadMesh:
				_halo_left.append(n)
	for n in _halo_left:
		n.visible = level == 0


## The third crash: totalled; he flies out through the windscreen.
func _total() -> void:
	dead = true
	_t = 0.0
	_landed = false
	_marker.visible = false
	drive._show_controls(false)
	_ui.visible = false
	_bend_car(3)
	if drive._blur:
		drive._blur.visible = false
	AudioCues.play("car_total")
	_slow("third_crash", _f("total_slow"), _f("total_slow_seconds"))
	drive.speed = clampf(drive.speed * 0.4, 14.0, 24.0)
	# Straight on, but so that he comes down on the road also in a bend.
	var far := drive.road_at(at + 30.0)
	var dir := ((far[0] as Vector3) + (far[1] as Vector3).cross(Vector3.UP) * side - drive.car.position).normalized()
	_slide_dir = dir
	_pivot.visible = true
	_pivot.position = drive.car.position + dir * 0.8 + Vector3.UP * 1.15
	_pivot.rotation = Vector3(0, atan2(-dir.x, -dir.z) + PI, 0)
	_rig.play("knockdown", 1.0, 0.25)
	_fly = dir * (drive.speed + _f("throw_speed")) + Vector3.UP * _f("throw_up")
	_loose = D19Ragdoll.fall(_rig, null, _fly, 0.0, drive.global_position.y, _f("tumble") * 0.7)  # Draft 19 M9
	if _spray and GoreSettings.blood_on():
		_spray.restart()
	# The camera waits just past the place where he will lie, towards the middle.
	var air := (_fly.y + sqrt(_fly.y * _fly.y + 2.0 * 9.8 * 0.8)) / 9.8
	var s := -1.0 if side > 0.0 else 1.0
	_cam_at = _pivot.position + dir * (dir.dot(_fly) * air + _f("end_camera"))
	_cam_at += dir.cross(Vector3.UP) * s * 3.6
	_cam_at.y = 1.5


func step_end(delta: float) -> void:
	if blockade and blockade.stage in ["crash", "out", "cops", "talk", "run", "end"]:
		blockade.step_scene(delta)
		return
	if chase and chase.blocking:
		_step_caught(delta)
		return
	_t += delta
	shake = move_toward(shake, 0.0, delta * 0.4)
	_step_traffic(delta)
	# The wreck slides to a stop, its tail up at first and turning.
	drive.speed = move_toward(drive.speed, 0.0, 17.0 * delta)
	at += drive.speed * delta
	_spin_t += delta
	drive._steer = 0.0
	drive._kick = 0.0
	drive.put_car(at, side, signf(_spin) * 0.75 * smoothstep(0.0, 1.3, _spin_t))
	drive.car.rotation.y = drive._yaw
	drive.car.speed = drive.speed
	drive.car.flame = 0.0
	drive.car.pitch = -0.2 * sin(clampf(_t / 0.6, 0.0, 1.0) * PI) - 0.03
	if drive.engine:
		drive.engine.fade = move_toward(drive.engine.fade, 0.0, delta * 1.5)
		drive.engine.update(delta, drive.speed, false, false, 0.6 if drive.speed > 3.0 else 0.0, drive.speed > 2.0)
	# Arjun does not see it and drives on.
	if drive.lead.visible:
		drive._lead_at += drive._lead_speed * delta
		drive._set_lead()
		drive.lead.visible = drive._lead_at < at + 300.0
	if chase:
		chase.step_wreck(delta)
	_step_body(delta)
	var focus := _pivot.position + Vector3.UP * (0.4 if _landed else 0.0)
	_focus = focus if _t <= delta * 1.5 else _focus.lerp(focus, 1.0 - exp(-12.0 * delta))
	var tremble := Vector3(sin(drive._t * 61.0), sin(drive._t * 47.0), 0) * shake * 0.3
	drive.cam.position = _cam_at + tremble
	drive.cam.fov = clampf(rad_to_deg(2.0 * atan(3.6 / maxf(_cam_at.distance_to(_focus), 0.1))), 14.0, 54.0)
	drive.cam.look_at(drive.to_global(_focus), Vector3.UP)
	_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 1.5)
	if _t > _f("end_after") and not over:
		show_game_over(str(_c("over_title")), str(_c("over_text")))


## He stopped and the police have him (D19Chase._block): no more driving.
func caught() -> void:
	dead = true
	halting = true
	_marker.visible = false
	drive.speed = 0.0
	drive.burning = false
	drive._show_controls(false)
	_ui.visible = false
	_note.modulate.a = 0.0
	if drive._blur:
		drive._blur.visible = false


func _step_caught(delta: float) -> void:
	_step_traffic(delta)
	drive.car.speed = 0.0
	drive.car.flame = 0.0
	drive.car.pitch = 0.0
	if drive.engine:
		drive.engine.update(delta, 0.0, false, false, 0.0, false)
	if drive.lead.visible:
		drive._lead_speed = move_toward(drive._lead_speed, 50.0, 14.0 * delta)
		drive._lead_at += drive._lead_speed * delta
		drive._set_lead()
		drive.lead.visible = drive._lead_at < at + 300.0
	chase.step_block(delta)


## Out through the glass, over the nose, on the road, a short slide, still.
func _step_body(delta: float) -> void:
	if _loose:
		var r := _rig.ragdoll
		if r.holds():
			_pivot.position = to_local(r.hips())
		if not _landed and r.touched:
			_landed = true
			AudioCues.play("knockdown")
			r.brake(_f("throw_speed") * 0.75)
		_fly = Vector3.ZERO if r.state == "rest" else Vector3.ONE
		_grow_pool(delta)
		return
	if not _landed:
		_fly.y -= 9.8 * delta
		_pivot.position += _fly * delta
		_pivot.rotate_object_local(Vector3.RIGHT, _f("tumble") * delta)
		if _pivot.position.y > 0.35 or _fly.y > 0.0:
			return
		_landed = true
		AudioCues.play("knockdown")
		_fly = _slide_dir * _f("throw_speed") * 0.6
		_pivot.position.y = 0.0
		_pivot.rotation = Vector3(0, atan2(-_slide_dir.x, -_slide_dir.z) + PI, 0)
		_rig.position.y = 0.0
		_rig.set_process(true)
		_rig._blend_time = 0.0
		_rig.play("knockdown", 1.0, maxf(_rig.length_of("knockdown") - 0.02, 0.0))
	_fly = _fly.move_toward(Vector3.ZERO, 14.0 * delta)
	_pivot.position += _fly * delta
	_grow_pool(delta)


func _grow_pool(delta: float) -> void:
	if _pool and _fly.length() < 0.05 and GoreSettings.blood_on():
		if not _pool.visible:
			_pool.visible = true
			_pool.scale = Vector3(0.05, 1, 0.05)
			var chest: Node3D = _rig.joints["chest"]
			_pool.position = Vector3(to_local(chest.global_position).x, 0.02, to_local(chest.global_position).z)
		_pool.scale = _pool.scale.lerp(Vector3.ONE, 1.0 - exp(-1.2 * delta))


func show_game_over(title: String, text: String) -> void:
	if blockade == null or blockade.stage in ["", "drive"]:  # (not the run over the roofs)
		fails += 1
	over = true
	drive._black.color.a = 0.0
	_dim = create_tween()
	_dim.tween_property(drive._black, "color:a", 0.6, 0.6)
	_end_ui = Control.new()
	_end_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drive._ui.add_child(_end_ui)
	for item: Array in [[title, 120, Color(1, 0.2, 0.15), 340.0], [text, 44, Color.WHITE, 520.0]]:
		var l := drive._text(str(item[0]), item[1], item[2])
		l.offset_top = item[3]
		l.reparent(_end_ui, false)
	var b := Button.new()
	b.name = "Retry"
	b.text = str(_c("retry_text"))
	b.add_theme_font_size_override("font_size", 42)
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.offset_left = -190
	b.offset_right = 190
	b.offset_top = 640
	b.offset_bottom = 740
	b.pressed.connect(retry)
	_end_ui.add_child(b)
	if blockade and blockade.stage in ["", "drive"] and bool(_c("skip_button")):
		var s := b.duplicate(0) as Button
		s.name = "SkipRace"
		s.text = str(_c("skip_text"))
		s.offset_top = 770
		s.offset_bottom = 850
		s.add_theme_font_size_override("font_size", 32)
		s.pressed.connect(skip_to_scene)
		_end_ui.add_child(s)
	game_over.emit()


## Only the race again, from where the player takes over. False if there is
## no race to do again (then R restarts the game as before).
func retry() -> bool:
	if blockade and blockade.highrise and blockade.highrise.parkour and blockade.highrise.parkour.retry():
		return true  # only the run over the rooftops again
	if not (_racing() or dead) or drive.over:
		return false
	for who in ["near_miss", "third_crash", "blockade"]:
		D17GameSpeed.clear(who)
	if _dim:
		_dim.kill()  # (RETRY pressed at once: the screen would stay dark)
	if _end_ui:
		_end_ui.queue_free()
		_end_ui = null
	for v: Dictionary in vehicles.duplicate():
		_remove(v)
	_rows.clear()
	dead = false
	over = false
	hits = 0
	perfects = 0
	laps = 0
	shake = 0.0
	_slide = 0.0
	_lead_slide = 0.0
	_spin = 0.0
	_grace = 0.0
	drive.lead.visible = true
	if chase:
		chase.reset()
	if blockade:
		blockade.reset()
	_bend_car(0)
	_pivot.visible = false
	_rig.set_process(false)
	if _rig.ragdoll:
		_rig.ragdoll.stop()
	_rig.position.y = -0.95
	_rig._posture.position.y = 0.0
	if _pool:
		_pool.visible = false
	drive.car.pitch = 0.0
	drive.time = 0.0
	drive.nitro = 1.0
	drive._spent = false
	drive.burning = false
	drive._steer = 0.0
	drive.speed = D18Drive._f("lane_top")
	drive._passed = 0
	drive._passed_sign = 0
	at = (D18Drive.LANE_AT + 8) * D18Drive.STEP
	drive.put_car(at, 0.0, 0.0)
	drive._cam_yaw = drive._yaw
	drive._lead_at = at + D18Drive._f("lead_gap")
	drive._lead_speed = drive.speed
	drive._black.color.a = 0.0
	if drive.engine:
		drive.engine.fade = 1.0
	drive._show_controls(true)
	drive._hand_over()
	return true


## The time is up: the road is clear, the words follow (D18Drive._finish).
func finished() -> void:
	fails = 0
	if chase:
		chase.finished()
	_ui.visible = false
	_marker.visible = false
	for v: Dictionary in vehicles.duplicate():
		if float(v.at) > at:
			_remove(v)
	lane = 0


# --- on the screen ------------------------------------------------------------------------

func _build_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drive._ui.add_child(_ui)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.15, 0.05, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drive._ui.add_child(_flash)
	_time_label = _label(46, Vector2(-560, 24), 300)
	_gap_label = _label(28, Vector2(-560, 86), 300)
	var word := _label(28, Vector2(260, 24), 300)
	word.text = str(_c("damage_text"))
	var n := int(_f("crashes"))
	for i in n:
		var b := ColorRect.new()
		b.anchor_left = 0.5
		b.anchor_right = 0.5
		b.offset_left = 410 - n * 32 + i * 64 + 4
		b.offset_right = b.offset_left + 56
		b.offset_top = 70
		b.offset_bottom = 92
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(b)
		_boxes.append(b)
	if chase:
		chase.build_ui(_ui)
	_skip = Button.new()
	_skip.name = "SkipRace"
	_skip.text = str(_c("skip_text"))
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_size_override("font_size", 28)
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.offset_left = -230
	_skip.offset_right = -30
	_skip.offset_top = 210
	_skip.offset_bottom = 274
	_skip.pressed.connect(skip_to_scene)
	_ui.add_child(_skip)
	_note = drive._text("", 48, Color.WHITE)
	_note.offset_top = 290
	_note.modulate.a = 0.0


func _label(size: int, where: Vector2, wide: float) -> Label:
	var l := drive._text("", size, Color.WHITE)
	l.reparent(_ui, false)
	l.anchor_left = 0.5
	l.anchor_right = 0.5
	l.offset_left = where.x
	l.offset_right = where.x + wide
	l.offset_top = where.y
	return l


func say(words: String, color: Color, seconds: float) -> void:
	_note.text = words
	_note.add_theme_color_override("font_color", color)
	_note.modulate.a = 1.0
	if _note_tween:
		_note_tween.kill()
	_note_tween = create_tween()
	_note_tween.tween_interval(seconds)
	_note_tween.tween_property(_note, "modulate:a", 0.0, 0.4)


func _show_hits() -> void:
	for i in _boxes.size():
		_boxes[i].color = Color(1, 0.2, 0.1) if i < hits else Color(0.25, 0.8, 0.35, 0.85)


func _show(delta: float) -> void:
	_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 1.2)
	var left := ceili(maxf(_f("seconds") - drive.time, 0.0))
	_time_label.text = "%d:%02d" % [left / 60, left % 60]
	_gap_label.text = "%s  %d m" % [str(_c("lead_name")), roundi(drive._lead_at - at)]

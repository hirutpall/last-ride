class_name D19Blockade
extends Node3D
## Draft 19 M3: the end of the race ([d19_blockade] in data/draft4.cfg), a part
## of D19Race (race.blockade).
##   place      a few seconds before the race's time is up two rows of autos
##              stand across the road ahead
##   drive      Arjun goes first and smashes through at one side; the player
##              steers until he hits the row himself (_smash)
##   crash      his car slides and stops before the second row, both wrecked
##   out        he and his 4 friends get out in front of the wrecks
##   cops       two police jeeps stop behind them
##   talk       the mafia (D19Mafia)
##   run        into the high-rise and up to its roof (D19Highrise); end card
## Places are `at` metres along the road and `side` metres right of its middle,
## as in D19Race. The road does not go back a lap any more once this is placed.

signal smashed(side: float)
signal stage_changed(stage: String)

const AUTO := Vector3(0.75, 0.9, 1.44)  # half width, height of its middle, half length
const ROW := 5
const STEP_SIDE := 3.0

var race: D19Race
var stage := ""  # "", drive, crash, out, cops, end
var first := 0.0  # `at` of the two rows
var second := 0.0
var lead_side := 1  # where Arjun goes through: -1 left, 1 right
var lead_hit := false
var people: Array[D4Rig] = []  # the player, his passenger, Arjun and his two
var _autos: Array[Dictionary] = []  # the first row
var _wall: Array[Node3D] = []  # the second row
var _parts: Array[Node3D] = []  # [his car's, Arjun's] loose parts on the road
var _part_wheels: Array[MeshInstance3D] = []
var _lead_smoke: CPUParticles3D
var _lead_bits: CPUParticles3D
var _moves: Array[Dictionary] = []
var _hidden: Array[Node3D] = []  # lamps switched off on the wrecks
var _t := 0.0
var _from_side := 0.0
var _to_side := 0.0
var _brake := 0.0
var _lead_brake := 0.0
var _lead_v := 0.0
var _lead_t := 0.0
var _turn := 0.0
var _cam_from := Vector3.ZERO
var _look := Vector3.ZERO
var _shot := ""
var _police := false  # they are on their way
var mafia: D19Mafia  # Draft 19 M4 (null = off)
var hangar: D21Hangar  # Draft 21
var highrise: D19Highrise  # Draft 19 M5 (null = off)
var _fov := 58.0
var _lamps: Array[MeshInstance3D] = []  # the warning lights on the autos
var _light: OmniLight3D
var _rng := RandomNumberGenerator.new()


static func on() -> bool:
	return Config.has_value("d19_blockade", "enabled") and bool(Config.value("d19_blockade", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_blockade", key)


static func _f(key: String) -> float:
	return float(_c(key))


# --- making everything (while the lane scene plays) ----------------------------------

func build(r: D19Race) -> void:
	race = r
	_rng.randomize()
	var mesh: ArrayMesh = race._meshes.get("auto_0")
	if mesh == null:
		var maker = load("res://scripts/world/background_traffic.gd").new()
		mesh = maker._make_mesh("auto", 0)
		maker.free()
	for i in ROW * 2:
		var node := Node3D.new()
		var body := MeshInstance3D.new()
		body.mesh = mesh
		body.position.y = -AUTO.y  # (it turns round its middle)
		node.add_child(body)
		node.visible = false
		D19Look.shadow(node, Vector2(0.95, 1.75), -AUTO.y)
		add_child(node)
		if i < ROW:
			_autos.append({"node": node})
		else:
			_wall.append(node)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.5
	var glow := (D18StreetLights._glow_material(_c("lamp_color"), true) as Material).duplicate() as Material
	if glow is BaseMaterial3D:
		(glow as BaseMaterial3D).billboard_keep_scale = true
	q.material = glow
	for i in ROW * 2:
		var h := MeshInstance3D.new()
		h.mesh = q
		h.position = Vector3(0, 1.15, 0)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(_autos[i].node if i < ROW else _wall[i - ROW]).add_child(h)
		_lamps.append(h)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.9, 0.76)
	_light.light_energy = _f("scene_light")
	_light.omni_range = 15.0
	_light.visible = false
	add_child(_light)
	await get_tree().process_frame
	await D19Damage.prepare(race.drive.car, 4)
	await D19Damage.prepare(race.drive.lead, 4)
	if D19Door.on():
		await D19Door.prepare(race.drive.car)
		await D19Door.prepare(race.drive.lead)
	for car: D18Supercar in [race.drive.car, race.drive.lead]:
		_parts.append(_loose_parts(car))
		await get_tree().process_frame
	_lead_smoke = race.make_smoke(race.drive.lead)
	_lead_bits = race._burst(Vector3(0.09, 0.05, 0.07), Color(0.75, 0.85, 0.9), 0.9)
	_lead_bits.reparent(race.drive.lead, false)
	var player: D4Rig = HumanoidBody.make(HumanoidBody.Who.PLAYER)
	add_child(player)
	D18Suit.dress(player)
	people.append(player)
	# D18Opening's friends: 1 = Arjun, 2 = the one who rides with the player.
	for i: int in [1, 0, 2, 3]:
		var f := D4Rig.new()
		f.setup(HumanoidRig.Look.PLAYER, (Config.value("d18_opening", "friend_shirts") as Array)[i], false, (Config.value("d18_opening", "friend_trousers") as Array)[i])
		add_child(f)
		D18Suit.friend(f, i)
		people.append(f)
		await get_tree().process_frame
	for p in people:
		if D19Crawl.on():
			D19Crawl.make(p)
			await get_tree().process_frame
		D19Hurt.make(p, people.find(p))
	for p in people:
		p.visible = false
		p.process_mode = Node.PROCESS_MODE_DISABLED
	if D19Mafia.on():
		mafia = D19Mafia.new()
		add_child(mafia)
		await mafia.build(self)
	if D19Highrise.on():
		highrise = D19Highrise.new()
		add_child(highrise)
		await highrise.build(self)


## The torn-off bonnet, bumper, glass and a wheel, lying round the wreck.
func _loose_parts(car: D18Supercar) -> Node3D:
	var paint: Color = car._look.get("color", Color.RED)
	var s := D18Shapes.new()
	s.box("paint", Vector3(1.25, 0.035, 0.6), Vector3(2.95, 0.1, -2.9), Basis.from_euler(Vector3(0.1, 0.6, 0.06)))
	s.box("paint", Vector3(1.2, 0.035, 0.5), Vector3(3.15, 0.2, -2.5), Basis.from_euler(Vector3(0.5, 0.6, 0.06)))
	s.box("dark", Vector3(1.5, 0.13, 0.12), Vector3(-0.9, 0.07, -3.3), Basis(Vector3.UP, -0.35))
	s.box("dark", Vector3(0.7, 0.1, 0.3), Vector3(-1.9, 0.05, 1.1), Basis(Vector3.UP, 1.1))
	s.box("paint", Vector3(0.28, 0.14, 0.2), Vector3(-2.9, 0.07, 0.6), Basis(Vector3.UP, 0.8))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in int(D19Detail.value("wreck_shards")):
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.5, 3.6)
		s.box(["glass", "glass", "dark", "paint"][i % 4], Vector3(rng.randf_range(0.05, 0.16), 0.02, rng.randf_range(0.04, 0.1)), Vector3(cos(a) * r, 0.02, sin(a) * r - 0.6), Basis(Vector3.UP, a * 3.0))
	var node := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh({"paint": D18Shapes.material(paint.darkened(0.35), 0.5, 0.2), "dark": D18Shapes.material(Color(0.02, 0.02, 0.022), 0.8),
			"glass": D18Shapes.material(Color(0.6, 0.68, 0.7), 0.2)})
	node.add_child(mi)
	var wheel := MeshInstance3D.new()
	wheel.mesh = car._wheels[0].mesh
	wheel.position = Vector3(0.5, 0.14, -3.7)
	wheel.rotation = Vector3(0.05, 0.4, PI / 2.0)
	node.add_child(wheel)
	node.visible = false
	add_child(node)
	return node


# --- placing the rows -------------------------------------------------------------------

## Farther away than the last oncoming vehicle, where the road is straightest.
func place() -> void:
	var from := race.at + _f("ahead")
	for v in race.vehicles:
		from = maxf(from, float(v.at) + 20.0)
	from = maxf(from, race.drive._lead_at + 170.0)
	var best := INF
	for k in 13:
		var s := from + k * 10.0
		var here: Vector3 = race.drive.road_at(s)[1]
		var bend := absf(here.signed_angle_to(race.drive.road_at(s - 110.0)[1], Vector3.UP)) + absf(here.signed_angle_to(race.drive.road_at(s + _f("apart"))[1], Vector3.UP))
		if bend + k * 0.01 < best:
			best = bend + k * 0.01
			first = s
	if highrise and race.drive.lights:  # no lamp post in front of the high-rise's door
		var gap := race.drive.lights._every * D18Drive.STEP
		first += gap / 2.0 - fposmod(first + _f("apart") - D19Highrise.DOOR, gap)
	second = first + _f("apart")
	stage = "drive"
	lead_hit = false
	lead_side = -race.lane if race.lane != 0 else (1 if _rng.randf() < 0.5 else -1)
	for i in ROW:
		var x := (i - (ROW - 1) / 2.0) * STEP_SIDE
		var a := _autos[i]
		a.merge({"at": first + _rng.randf_range(-0.25, 0.25), "side": x, "y": AUTO.y, "va": 0.0, "vs": 0.0, "vy": 0.0,
				"yaw": PI / 2.0 + _rng.randf_range(-0.12, 0.12) + (PI if i % 2 else 0.0), "roll": 0.0, "wyaw": 0.0, "wroll": 0.0, "hit": false}, true)
		(a.node as Node3D).visible = true
		_place_auto(a)
		var w := _wall[i]
		var here := race.drive.road_at(second + (0.5 if i % 2 else -0.2))
		var dir: Vector3 = here[1]
		w.position = (here[0] as Vector3) + dir.cross(Vector3.UP) * x + Vector3.UP * AUTO.y
		w.rotation = Vector3(0, atan2(-dir.x, -dir.z) + PI / 2.0 + (0.1 if i % 2 else PI - 0.08), 0)
		w.visible = true
	var mid := race.drive.road_at(first - 5.0)
	_light.position = (mid[0] as Vector3) + Vector3.UP * 5.0
	_light.light_energy = _f("row_light")
	_light.visible = true
	if highrise:
		highrise.place()
	race.say(str(_c("ahead_text")), Color(1, 0.45, 0.2), 3.0)
	stage_changed.emit(stage)


## Everything away again (RETRY, or built but not reached yet).
func reset() -> void:
	_police = false
	if mafia:
		mafia.reset()
	if highrise:
		highrise.reset()
	_light.visible = false
	stage = ""
	lead_hit = false
	_moves.clear()
	_shot = ""
	for a in _autos:
		(a.node as Node3D).visible = false
	for w in _wall:
		w.visible = false
	for p in _parts:
		p.visible = false
	for p in people:
		p.visible = false
		p.process_mode = Node.PROCESS_MODE_DISABLED
		if D19Hurt.of(p):
			D19Hurt.of(p).heal()
	for n in _hidden:
		n.visible = true
	_hidden.clear()
	for car: D18Supercar in [race.drive.car, race.drive.lead]:
		D19Door.take_off(car)
		D19Damage.show(car, 0)
		(car._wheels[0].get_parent() as Node3D).visible = true
		(car._wheels[1].get_parent() as Node3D).rotation.z = 0.0
		car.lean = 0.0
		car.pitch = 0.0
		car.steer = 0.0
	_lead_smoke.emitting = false
	race.drive.lead.position.y = 0.0


# --- before the impact ---------------------------------------------------------------------

func step(delta: float) -> void:
	if stage != "drive":
		return
	var drive := race.drive
	# Right before the row there is no stopping any more,
	# and before that he eases off, so there is time to see it and to choose.
	var left := first - race.at
	if left < _f("ease_from"):
		var most := _f("approach_speed")
		if drive.burning:
			drive.burning = false
			drive._spent = true  # (let go before it lights again)
		if drive.speed > most:
			drive.speed = maxf(drive.speed - _f("ease") * delta, most)
	if first - race.at < _f("no_stop"):
		drive.speed = maxf(drive.speed, _f("least_speed"))
	_step_autos(delta)
	if race.at + D19Race.CAR.y >= first - AUTO.x:
		_smash()


## Arjun: far enough ahead to be through before the player gets there.
func step_lead(delta: float) -> void:
	var drive := race.drive
	if not lead_hit:
		var time := (first - race.at) / maxf(drive.speed, 1.0)
		var need := (first - drive._lead_at) / maxf(time - _f("lead_first"), 0.25)
		drive._lead_speed = move_toward(drive._lead_speed, clampf(need, 30.0, 150.0), 70.0 * delta)
		race._lead_slide += ((lead_side * D19Race.LANE - race.lead_side) * 81.0 - 18.0 * race._lead_slide) * delta
		race.lead_side += race._lead_slide * delta
		if drive._lead_at + D19Race.CAR.y >= first - AUTO.x:
			_lead_smash()
	_roll_lead(delta)


func _lead_smash() -> void:
	var drive := race.drive
	lead_hit = true
	_lead_t = 0.0
	race._lead_slide = 0.0
	_knock(race.lead_side, 26.0)
	_lead_v = 27.0
	_lead_brake = _lead_v * _lead_v / (2.0 * maxf(second - _f("stop_before") + 2.5 - drive._lead_at, 5.0))
	_wreck(drive.lead)
	_lead_smoke.emitting = true
	_lead_bits.restart()
	AudioCues.play("car_crash_1")
	race.say(str(_c("choose_text")), Color(1, 0.85, 0.25), 2.0)


func _roll_lead(delta: float) -> void:
	var drive := race.drive
	if lead_hit:
		_lead_t += delta
		_lead_v = maxf(_lead_v - _lead_brake * delta, 0.0)
		drive._lead_speed = _lead_v
		race.lead_side = move_toward(race.lead_side, lead_side * 4.7, delta)
	drive._lead_at += drive._lead_speed * delta
	drive._set_lead()
	if lead_hit:
		var k := smoothstep(0.0, 2.6, _lead_t)
		drive.lead.rotation.y += -lead_side * 0.6 * k + 0.3 * sin(_lead_t * 7.0) * exp(-_lead_t * 1.6)
		_sag(drive.lead)
	else:
		drive.lead.rotation.y -= atan2(race._lead_slide, maxf(drive._lead_speed, 12.0))


## A wreck hangs on the corner where its wheel is gone.
func _sag(car: D18Supercar) -> void:
	car.lean = 0.055
	car.pitch = -0.04
	car.flame = 0.0


func _wreck(car: D18Supercar) -> void:
	D19Damage.show(car, 4)
	D19Door.fit(car)
	(car._wheels[0].get_parent() as Node3D).visible = false
	(car._wheels[1].get_parent() as Node3D).rotation.z = 0.32
	# The lamps go out.
	for n in car.get_children():
		if (n is SpotLight3D or (n is MeshInstance3D and ((n as MeshInstance3D).mesh is QuadMesh or (n as MeshInstance3D).mesh is PlaneMesh))) and n.visible:
			n.visible = false
			_hidden.append(n)


## Every auto of the row within reach of a car at `side` flies off.
func _knock(side: float, speed: float) -> void:
	var near := {}
	var any := false
	for a in _autos:
		if a.hit or float(a.at) > first + 1.5:
			continue
		var off := absf(float(a.side) - side)
		if near.is_empty() or off < absf(float(near.side) - side):
			near = a
		if off < AUTO.z + D19Race.CAR.x - 0.1:
			_throw(a, side, speed)
			any = true
	# In the gap Arjun made: he still catches the next auto.
	if not any and not near.is_empty():
		_throw(near, side, speed * 0.6)


func _throw(a: Dictionary, side: float, speed: float) -> void:
	var out := signf(float(a.side) - side)
	if out == 0.0:
		out = 1.0 if side <= 0.0 else -1.0
	var share := clampf(1.0 - absf(float(a.side) - side) / 3.0, 0.25, 1.0)
	a.hit = true
	a.va = speed * lerpf(0.45, 0.8, share)
	a.vs = out * _rng.randf_range(3.0, 5.0)
	a.vy = lerpf(2.0, 6.0, share)
	a.wroll = -(1.0 if sin(float(a.yaw)) > 0.0 else -1.0) * lerpf(2.5, 7.5, share)
	a.wyaw = -out * _rng.randf_range(1.0, 3.0)


## Flying, bouncing, sliding, at last still on its wheels, side or roof.
func _step_autos(delta: float) -> void:
	# The warning lights blink in turns and look bigger from far away.
	var tick := fmod(race.drive._t * 1.6, 1.0) < 0.5
	for i in _lamps.size():
		var row := first if i < ROW else second
		_lamps[i].visible = tick == (i % 2 == 0) and not (i < ROW and _autos[i].hit)
		_lamps[i].scale = Vector3.ONE * clampf((row - race.at) / 38.0, 0.9, 6.0)
	for a in _autos:
		if not a.hit:
			continue
		a.vy -= 14.0 * delta
		a.at += float(a.va) * delta
		a.side = clampf(float(a.side) + float(a.vs) * delta, -6.4, 6.4)
		a.y += float(a.vy) * delta
		a.yaw += float(a.wyaw) * delta
		a.roll += float(a.wroll) * delta
		var r := float(a.roll)
		var low := AUTO.y * absf(cos(r)) + AUTO.x * absf(sin(r))
		if float(a.y) <= low:
			a.y = low
			if float(a.vy) < -2.5:
				a.vy *= -0.3
				a.wroll *= 0.6
			else:
				a.vy = 0.0
			a.va = move_toward(a.va, 0.0, 13.0 * delta)
			a.vs = move_toward(a.vs, 0.0, 5.0 * delta)
			a.wyaw = move_toward(a.wyaw, 0.0, 3.0 * delta)
			if absf(a.wroll) < 3.0:  # it tips onto the nearest side
				a.wroll = 0.0
				a.roll = lerpf(r, roundf(r / (PI / 2.0)) * PI / 2.0, 1.0 - exp(-7.0 * delta))
			else:
				a.wroll = move_toward(a.wroll, 0.0, 5.0 * delta)
		_place_auto(a)


func _place_auto(a: Dictionary) -> void:
	var here := race.drive.road_at(a.at)
	var dir: Vector3 = here[1]
	var node: Node3D = a.node
	node.position = (here[0] as Vector3) + dir.cross(Vector3.UP) * float(a.side) + Vector3.UP * float(a.y)
	node.basis = Basis(Vector3.UP, atan2(-dir.x, -dir.z) + float(a.yaw)) * Basis(Vector3.BACK, float(a.roll))


# --- the impact and after ---------------------------------------------------------------------

## His own impact: from here on it is a scene (D19Race.step_end steps it).
func _smash() -> void:
	var drive := race.drive
	if not lead_hit:  # (never seen, but both must be through)
		drive._lead_at = maxf(drive._lead_at, first)
		race.lead_side = lead_side * D19Race.LANE
		_lead_smash()
	stage = "crash"
	D19Race.fails = 0  # he got through the race
	_t = 0.0
	race.dead = true
	race._marker.visible = false
	race._ui.visible = false
	race._note.modulate.a = 0.0
	drive._show_controls(false)
	drive.burning = false
	if drive._blur:
		drive._blur.visible = false
	if race.chase:
		race.chase.finished()
	_knock(race.side, drive.speed)
	race._bend_car(4)
	_wreck(drive.car)
	race._bits.restart()
	race._sparks.restart()
	race._flash.color = Color(1, 0.5, 0.2, 0.45)
	race.shake = 0.16
	AudioCues.play("car_total")
	race._slow("blockade", _f("slow"), _f("slow_seconds"))
	drive.speed = clampf(drive.speed, 22.0, 32.0)
	_brake = drive.speed * drive.speed / (2.0 * maxf(second - _f("stop_before") - race.at, 5.0))
	_from_side = race.side
	# Beside Arjun's wreck, never in it.
	_to_side = -lead_side * (3.4 if race.lane == -lead_side else 1.2)
	_turn = lead_side * 0.5
	_cut("impact")
	smashed.emit(race.side)
	stage_changed.emit(stage)


func step_scene(delta: float) -> void:
	var drive := race.drive
	_t += delta
	race.shake = move_toward(race.shake, 0.0, delta * 0.35)
	race._flash.color.a = move_toward(race._flash.color.a, 0.0, delta * 1.5)
	_step_autos(delta)
	_roll_lead(delta)
	_roll_car(delta)
	_step_moves(delta)
	match stage:
		"crash":
			if drive.speed <= 0.0 and _lead_v <= 0.0 and _t > _f("impact_seconds") + 1.0:
				_get_out()
		"out":
			if _moves.is_empty() and _t > _f("out_seconds"):
				_cops_come()
		"cops":
			race.chase.step_arrive(delta)
			if race.chase.arrived and _t > _f("cops_seconds"):
				_talk()
		"talk":
			if _police:
				race.chase.step_arrive(delta)
			mafia.step(delta)
		"run":
			highrise.step(delta)
		"end":
			if highrise:
				highrise.step(delta)
			if _police:
				race.chase.step_arrive(delta)
	_step_camera(delta)


func _roll_car(delta: float) -> void:
	var drive := race.drive
	drive.speed = maxf(drive.speed - _brake * delta, 0.0)
	race.at += drive.speed * delta
	var k := smoothstep(first, second - _f("stop_before"), race.at)
	race.side = lerpf(_from_side, _to_side, k)
	drive._steer = 0.0
	drive.put_car(race.at, race.side, _turn * smoothstep(0.1, 1.0, k) + 0.3 * sin(_t * 8.0) * exp(-_t * 1.8))
	drive.car.rotation.y = drive._yaw
	drive.car.speed = drive.speed
	_sag(drive.car)
	if stage == "crash":
		drive.car.pitch -= 0.16 * sin(clampf(_t / 0.6, 0.0, 1.0) * PI)
	if drive.engine:
		drive.engine.fade = move_toward(drive.engine.fade, 0.0, delta * 1.2)
		drive.engine.update(delta, drive.speed, false, false, 0.6 if drive.speed > 3.0 else 0.0, drive.speed > 2.0)
	if drive.lights:
		drive.lights.follow(race.at)


## A place on the road: metres before the second row, metres right.
func _spot(before: float, side: float) -> Vector3:
	var here := race.drive.road_at(second - before)
	return (here[0] as Vector3) + (here[1] as Vector3).cross(Vector3.UP) * side


## All five step out beside the cars and gather in front of them.
func _get_out() -> void:
	stage = "out"
	_t = 0.0
	drive_still()
	_clear_way()
	if not D19Crawl.on():
		AudioCues.play("door_slam")
	var s := float(lead_side)
	var list: Array = [
		# who, car, which door (-1 left, 1 right), waits, stands (before the row, side)
		[0, race.drive.car, -1.0, 0.0, Vector2(6.3, -s * 0.9)],
		[1, race.drive.car, 1.0, 0.5, Vector2(6.9, -s * 2.6)],
		[2, race.drive.lead, -1.0, 0.3, Vector2(6.2, s * 0.8)],
		[3, race.drive.lead, 1.0, 0.8, Vector2(6.0, s * 2.1)],
		[4, race.drive.lead, -s, (4.4 if D19Door.on() else 3.2) if D19Crawl.on() else 1.6, Vector2(4.9, s * 3.4)]]
	for item: Array in list:
		var p := people[item[0]]
		var car: D18Supercar = item[1]
		var door: float = item[2]
		p.injury = 1
		if D19Hurt.of(p):
			D19Hurt.of(p).start(2)
		p.position = car.position + car.basis * Vector3(door * 1.45, 0, 0.1)
		var stand := _spot((item[4] as Vector2).x, (item[4] as Vector2).y)
		var corner := car.position + car.basis * Vector3(door * 1.75, 0, -2.7)
		_moves.append({"rig": p, "points": [corner, stand], "wait": item[3], "speed": D19Hurt._f("walk_speed") if D19Hurt.on() else _f("walk_speed"), "crawl": _crawl_way(car, door), "car": car, "door": door})
	_cut("crawl" if D19Crawl.on() else "out")
	stage_changed.emit(stage)


## In the seat, outside the window, a bit forward along the car (then he rises).
func _crawl_way(car: D18Supercar, door: float) -> Array:
	if not D19Crawl.on():
		return []
	var out := []
	var way: Array = [Vector3(0.35, 0, 0.1), Vector3(1.55, 0, 0.0), Vector3(1.95, 0, -0.7), Vector3(1.95, 0, -1.7)]
	if D19Door.on():  # round the open door
		way = [Vector3(0.35, 0, 0.0), Vector3(1.6, 0, 0.12), Vector3(2.35, 0, -0.05), Vector3(2.45, 0, -1.2)]
	for v: Vector3 in way:
		var w := car.position + car.basis * Vector3(v.x * door, 0, v.z)
		w.y = car.position.y
		out.append(w)
	return out


## The picture has just changed: an auto that lies beside the wrecks, where
## they crawl, lies a bit farther back now.
func _clear_way() -> void:
	var back := second - 17.5
	for a in _autos:
		if a.hit and float(a.at) > second - 17.0:
			a.at = back
			back -= 3.4
			a.merge({"va": 0.0, "vs": 0.0, "vy": 0.0, "wyaw": 0.0, "wroll": 0.0}, true)
			_place_auto(a)


func drive_still() -> void:
	for i in 2:
		var car: D18Supercar = [race.drive.car, race.drive.lead][i]
		_parts[i].transform = car.transform
		_parts[i].visible = true


func _step_moves(delta: float) -> void:
	for m: Dictionary in _moves.duplicate():
		var p: D4Rig = m.rig
		if float(m.wait) > 0.0:
			m.wait -= delta
			if float(m.wait) > 0.0:
				continue
		if not (m.crawl as Array).is_empty():  # hands first out of the window
			if not m.has("crawler"):
				var kick := D19Door.on() and not D19Door.is_open(m.car, m.door)
				var mine: bool = p == people[0]
				m.crawler = D19Crawl.start(p, m.crawl, {"car": m.car, "side": m.door, "blow": func(n: int) -> void: race.shake = maxf(race.shake, (0.07 if mine else 0.03) * n)} if kick else {})
				AudioCues.play("grab_grunt" if _moves.size() % 2 else "hit_cloth", _rng.randf_range(0.85, 1.05))
			if not D19Crawl.step(m.crawler, delta):
				continue
			m.crawl = []
			p.play("walk", 0.75 if D19Hurt.on() else 0.9)
			if D19Hurt.on():
				AudioCues.play("player_hurt", _rng.randf_range(0.8, 1.0))
		if not p.visible:
			p.visible = true
			p.process_mode = Node.PROCESS_MODE_INHERIT
			p._last_position = p.global_position
			p.play("walk", 0.9)
		var to: Vector3 = (m.points as Array)[0] - p.position
		to.y = 0.0
		var step: float = float(m.speed) * delta
		if to.length() <= step:
			(m.points as Array).pop_front()
			if (m.points as Array).is_empty():
				_moves.erase(m)
				D18Stand.play(p)
			continue
		p.position += to.normalized() * step
		p.rotation.y = lerp_angle(p.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-10.0 * delta))
	if stage == "run" or (highrise and highrise.at_top):
		return
	# Who stands turns: to the row of autos first, to the police when they come.
	var ahead: Vector3 = race.drive.road_at(second - 6.0)[1]
	# (While the cops leave they still look back.)
	if stage == "cops" or (_police and race.chase.leaving) or (stage == "talk" and mafia._at < 1) or (stage == "end" and mafia == null):
		ahead = -ahead
	for p in people:
		if p.visible and p.current() == D18Stand.CLIP:
			p.rotation.y = lerp_angle(p.rotation.y, atan2(-ahead.x, -ahead.z), 1.0 - exp(-4.0 * delta))


func _cops_come() -> void:
	if race.chase == null:  # ([d19_chase] is off: no police)
		_talk()
		return
	stage = "cops"
	_t = 0.0
	_police = true
	race.chase.arrive(second - _f("cops_before"), -float(lead_side))
	_cut("cops")
	stage_changed.emit(stage)


## The mafia takes over (D19Mafia); without it the end card comes at once.
func _talk() -> void:
	if mafia == null:
		run_away()
		return
	stage = "talk"
	_t = 0.0
	stage_changed.emit(stage)
	mafia.begin()


func _end(dark := 0.6) -> void:
	if D23Wake.on():  # Draft 23: he wakes up in a cell of the palace (another scene; the city is given back)
		if stage != "palace":
			stage = "palace"
			stage_changed.emit(stage)
			D23Wake.go(get_tree())
		return
	if D21Hangar.on() and hangar == null:  # Draft 21: he wakes up in the hangar
		_into_hangar()
		return
	stage = "end"
	race.drive.over = true
	race.drive.show_end_card(dark)
	stage_changed.emit(stage)


## Draft 21 (D21Hangar): the whole city stands still and is hidden meanwhile.
func _into_hangar() -> void:
	stage = "hangar"
	stage_changed.emit(stage)
	var drive := race.drive
	drive.over = true
	AudioCues.stop_all()
	hangar = D21Hangar.new()
	hangar.name = "Hangar"
	get_tree().current_scene.add_child(hangar)
	hangar.global_position = Config.value("d21_hangar", "at")
	for c: CanvasLayer in drive.find_children("*", "CanvasLayer", true, false):  # the fight buttons
		c.visible = false
	hangar.finished.connect(func() -> void:
		drive._ui.visible = true
		drive.process_mode = Node.PROCESS_MODE_INHERIT
		_end(1.0))
	hangar.begin([drive])
	drive._black.color.a = 0.0
	drive.process_mode = Node.PROCESS_MODE_DISABLED


## The talk is over (or there is none): into the high-rise (D19Highrise).
func run_away() -> void:
	if highrise == null:
		_end()
		return
	stage = "run"
	_t = 0.0
	stage_changed.emit(stage)
	highrise.begin()


## SKIP AREA in the scene: on to the run into the high-rise; there: the end card.
func skip() -> void:
	if stage == "palace":
		return
	if stage == "hangar":
		if hangar:
			hangar.skip()
		return
	if stage == "run":
		if not highrise.skip():
			_end()
	elif stage in ["crash", "out", "cops", "talk"]:
		D17GameSpeed.clear("blockade")
		if mafia:
			mafia.skip()
		_all_out()
		run_away()


## (SKIP AREA before they are out:) both cars stand, all five in front of them.
func _all_out() -> void:
	if highrise == null:
		return
	if stage == "crash":
		race.drive.speed = 0.0
		race.at = maxf(race.at, second - _f("stop_before"))
		race.side = _to_side
		race.drive._lead_at = second - _f("stop_before") + 2.5
		_lead_v = 0.0
		_lead_t = 9.0
		_roll_lead(0.0)
		_t = 9.0
		_roll_car(0.0)
		_get_out()
	for m in _moves:
		var p: D4Rig = m.rig
		p.position = (m.points as Array)[-1]
		p.visible = true
		p.process_mode = Node.PROCESS_MODE_INHERIT
		p._last_position = p.global_position
	_moves.clear()
	if race.chase and _police:
		race.chase.gone()


# --- the camera ---------------------------------------------------------------------------------

## A picture: from and at = metres before the second row, side, height.
func look_from(from: Vector3, at: Vector3, fov: float) -> void:
	_cam_from = _spot(from.x, from.y) + Vector3.UP * from.z
	_look = _spot(at.x, at.y) + Vector3.UP * at.z
	_fov = fov


func _cut(to: String) -> void:
	_shot = to
	var drive := race.drive
	match to:
		"impact":  # behind the row's other side, just over the autos: they fly away from here
			var here := drive.road_at(first - 6.5)
			var s := -1.0 if race.side > 0.0 else 1.0
			_cam_from = (here[0] as Vector3) + (here[1] as Vector3).cross(Vector3.UP) * s * 4.6 + Vector3.UP * 3.0
			_look = drive.car.position
		"slide":
			_cam_from = Vector3.ZERO
		"crawl":  # low, close to his own window
			var c := race.drive.car
			var w := c.position + c.basis * Vector3(-1.5, 0, -0.3)
			var flat := c.basis.orthonormalized()
			_cam_from = w + flat * Vector3(-1.9, 0, -3.0) + Vector3.UP * 0.75
			if D19Door.on():  # from behind the door, so that it does not hide him
				_cam_from = w + flat * Vector3(-2.7, 0, 1.5) + Vector3.UP * 0.7
			_look = w + Vector3.UP * 0.5
			_light.light_energy = _f("scene_light")
			_light.position = w + flat * (Vector3(-1.5, 0, 0.9) if D19Door.on() else Vector3(-1.0, 0, -2.6)) + Vector3.UP * (1.5 if D19Door.on() else 2.6)
			_light.visible = true
		"out":  # from the second row back at both wrecks
			_light.light_energy = _f("scene_light")
			_light.position = _spot(1.5, 0.0) + Vector3.UP * 4.2
			_light.visible = true
			_cam_from = _spot(1.0, lead_side * 0.4) + Vector3.UP * 2.0
			_look = _spot(10.0, lead_side * 0.4) + Vector3.UP * 0.7
		"cops":
			_cam_from = _spot(0.6, lead_side * 0.9) + Vector3.UP * 2.9
			_look = _spot(17.0, 0.8 * lead_side) + Vector3.UP * 0.9


func _step_camera(delta: float) -> void:
	if highrise and highrise.parkour and highrise.parkour.active():
		return  # (it has its own camera)
	var drive := race.drive
	var tremble := Vector3(sin(drive._t * 61.0), sin(drive._t * 47.0), 0) * race.shake * 0.35
	if _shot == "impact" and _t > _f("impact_seconds"):
		_cut("slide")
	if _shot == "crawl" and _t > D19Crawl._f("close_seconds"):
		_cut("out")
	match _shot:
		"impact":
			_look = _look.lerp(drive.car.position + Vector3.UP * 0.7, 1.0 - exp(-14.0 * delta))
			drive.cam.fov = 50.0
		"slide":  # behind him: Arjun's wreck and the second row ahead
			var here := drive.road_at(race.at)
			var dir: Vector3 = here[1]
			var want := (here[0] as Vector3) - dir * 7.5 + dir.cross(Vector3.UP) * race.side * 0.6 + Vector3.UP * 2.7
			_cam_from = want
			_look = (here[0] as Vector3) + dir * 9.0 + Vector3.UP * 0.6
			drive.cam.fov = 60.0
		_:
			# A slow push in.
			_cam_from = _cam_from.move_toward(_look, delta * 0.12)
			drive.cam.fov = 62.0 if _shot == "out" else (_fov if _shot == "talk" else 58.0)
	drive.cam.position = _cam_from + tremble
	drive.cam.look_at(drive.to_global(_look), Vector3.UP)

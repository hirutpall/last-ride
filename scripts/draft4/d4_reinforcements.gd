class_name D4Reinforcements
extends Node3D
## Milestone 10 (GDD "Fight start and the five parked autos"). The fight
## grows from Driver A alone to six drivers:
##  1. Player 1's first strike on Driver A (a counter-strike counts) sets it
##     off. It happens once; if he never strikes, it never happens.
##  2. Driver A hits back with a heavy attack, then (on his feet again if he
##     was knocked down) phones for 2 s. He can't be hurt while calling and
##     the call always completes. "Drivers left" counts the five on the way.
##  3. When the call ends, five autos screech in over about 1 s from both
##     directions along the road (3 from ahead, 2 from behind) and park in a
##     line along the roadside: five fixed spots in a straight row, level
##     with the fight, park_spacing metres apart (a gap a driver walks
##     through). They stay as static props and obstacles (D4Navigation).
##  4. Drivers B to F get out on the fight side and run in: all six in play
##     about 3 s after the call starts.
## Numbers: [reinforcements] and [d4_parking] in the data file.

signal triggered
signal call_started
signal autos_arriving
signal arrived

enum Phase { WAITING, CALL, AUTOS, DONE }

const AUTO_SCENE := "res://scenes/auto_rickshaw.tscn"
const LETTERS := ["A", "B", "C", "D", "E", "F"]

var fight: D4Fight
## Makes driver `letter` with `build` at a point: Callable(letter, build, at)
## -> D4Driver (the owner adds him to the fight).
var make_driver: Callable
## The road: a point on it and its direction (flat).
var road_point := Vector3.ZERO
var road_direction := Vector3.RIGHT
## Builds for Drivers B to F (D4Builds.pick_for_fight()[1..5]).
var builds: Array = []
var phase := Phase.WAITING
var autos: Array[Node3D] = []
## Designer change (Draft 6): other solid vehicles already in the fight (the
## auto Player 1 rode in). No parking spot leaves less than [d4_parking]
## vehicle_gap metres between a parked auto and one of these, and the
## navigation steers round them too.
var keep_clear: Array = []
## Draft 14 ([arrivals], set by D14Arrivals before the call): two transforms
## where two of the five autos park ACROSS the road (drivers only, no NPC).
var block_spots: Array = []
## Draft 14: those two autos once parked (the crowd skips them).
var blockers: Array[Node3D] = []


func begin(f: D4Fight, maker: Callable, on_road: Vector3, along: Vector3, driver_builds: Array) -> void:
	fight = f
	make_driver = maker
	road_point = Vector3(on_road.x, 0.0, on_road.z)
	road_direction = Vector3(along.x, 0.0, along.z).normalized()
	builds = driver_builds
	f.strike_landed.connect(func(d: Node3D, _heavy: bool) -> void: _on_first_strike(d))
	f.counter_landed.connect(func(d: Node3D, _place: int) -> void: _on_first_strike(d))


func _driver_a() -> D4Driver:
	return fight.drivers[0] if not fight.drivers.is_empty() else null


func _on_first_strike(d: Node3D) -> void:
	var a := _driver_a()
	if phase != Phase.WAITING or d != a or fight.over:
		return
	phase = Phase.CALL
	triggered.emit()
	a.call_started.connect(func(_x: Node3D) -> void:
		fight.incoming = 5
		call_started.emit(), CONNECT_ONE_SHOT)
	a.call_ended.connect(func(_x: Node3D) -> void: _send_autos(), CONNECT_ONE_SHOT)
	a.lunge_back_and_call()


## The five autos screech in and park; then the drivers get out.
func _send_autos() -> void:
	if phase != Phase.CALL or fight.over:
		return
	phase = Phase.AUTOS
	autos_arriving.emit()
	var arrive := float(Config.value("reinforcements", "autos_arrive_time"))
	var behind := float(Config.value("reinforcements", "auto_start_behind"))
	var lane := float(Config.value("d4_parking", "drive_lane"))
	var turn_in := float(Config.value("d4_parking", "turn_in"))
	var spots := parking_spots()
	var side := _side()
	var from_back: int = Config.value("reinforcements", "autos_from_back")
	if block_spots.size() == 2 and spots.size() == 5:  # Draft 14: three park as before, two block the road
		spots = spots.slice(1, 4)
		from_back = mini(from_back, 1)
	for i in spots.size():
		var spot: Vector3 = spots[i]
		# The first spots (behind) are filled from behind, the rest from ahead:
		# no auto drives through another's spot.
		var sign_ := 1.0 if i < from_back else -1.0
		var heading := road_direction * sign_
		var auto := _make_auto()
		# Along the road in its lane, then a swing into the spot.
		var abreast := spot - side * (spot - road_point).dot(side) + side * lane * -sign_
		auto.global_position = abreast - heading * behind
		auto.rotation.y = atan2(-heading.x, -heading.z)
		var tween := create_tween()
		tween.tween_property(auto, "global_position", abreast - heading * 2.0, arrive * (1.0 - turn_in)) \
				.set_trans(Tween.TRANS_LINEAR)
		tween.tween_property(auto, "global_position", spot, arrive * turn_in) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if block_spots.size() == 2 and autos.size() == 3:
		for b: Transform3D in block_spots:
			_send_blocker(b, arrive, behind)
	await get_tree().create_timer(arrive).timeout
	if phase != Phase.AUTOS:
		return
	# Parked: obstacles from now on.
	if fight.nav:
		fight.nav.bake(fight.player.global_position, Array(autos) + keep_clear)
	for i in autos.size():
		_driver_out_of(autos[i], i + 1)
	phase = Phase.DONE
	fight.incoming = 0
	arrived.emit()


## DEBUG: the five autos appear parked and Drivers B to F join at once.
func arrive_now() -> void:
	if phase == Phase.DONE or phase == Phase.AUTOS:
		return
	phase = Phase.AUTOS
	for spot: Vector3 in parking_spots():
		var auto := _make_auto()
		auto.global_position = spot
		auto.rotation.y = atan2(-road_direction.x, -road_direction.z)
	if fight.nav:
		fight.nav.bake(fight.player.global_position, Array(autos) + keep_clear)
	for i in autos.size():
		_driver_out_of(autos[i], i + 1)
	phase = Phase.DONE
	fight.incoming = 0
	arrived.emit()


## The five parking spots: a straight row along the roadside on the fight's
## side, park_side metres from the road's centre line, centred level with
## the fight (park_ahead metres further along the road), park_spacing
## metres apart. If a spot would be within clear_radius of Player 1 or a
## driver, the whole row slides along the road a spot at a time.
func parking_spots() -> Array:
	var spacing := float(Config.value("d4_parking", "park_spacing"))
	var p := fight.player.global_position
	var along := (p - road_point).dot(road_direction) + float(Config.value("d4_parking", "park_ahead"))
	# Draft 7 designer change ([d7_layout]): the far side of the road.
	var far := -1.0 if bool(Config.value("d7_layout", "enabled")) else 1.0
	var row_centre := road_point + road_direction * along + _side() * far * float(Config.value("d4_parking", "park_side"))
	var clear := float(Config.value("d4_parking", "clear_radius"))
	var spots: Array = []
	# Designer change (Draft 6): a spot too close to another vehicle (the
	# ride auto) is left empty and the row takes the next spot out at an end
	# instead; spots are then in order along the road.
	for shift in [0, 1, -1, 2, -2, 3, -3]:
		spots.clear()
		var blocked := false
		for k: int in [-2, -1, 0, 1, 2, 3, -3, 4, -4, 5, -5]:
			if spots.size() == 5:
				break
			var s: Vector3 = row_centre + road_direction * spacing * (k + shift)
			s.y = 0.0
			if _too_close_to_vehicles(s):
				continue
			spots.append(s)
			var who: Array = [fight.player] + fight.drivers
			for x: Node3D in who:
				if Vector2(x.global_position.x - s.x, x.global_position.z - s.z).length() < clear:
					blocked = true
		if not blocked:
			break
	var dir := road_direction
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.dot(dir) < b.dot(dir))
	return spots


## Across the road, towards the fight.
func _side() -> Vector3:
	var side := road_direction.cross(Vector3.UP)
	if side.dot(fight.player.global_position - road_point) < 0.0:
		side = -side
	return side


## Driver `index` (1 = B) gets out of `auto` on the side towards the fight.
func _driver_out_of(auto: Node3D, index: int) -> void:
	var to_fight := fight.player.global_position - auto.global_position
	to_fight.y = 0.0
	var side := auto.global_transform.basis.x
	if side.dot(to_fight) < 0.0:
		side = -side
	var d: D4Driver = make_driver.call(LETTERS[index], int(builds[index - 1]), auto.global_position + side * 1.3)
	d.rotation.y = atan2(-to_fight.x, -to_fight.z)


func _make_auto() -> Node3D:
	var auto: Node3D = (load(AUTO_SCENE) as PackedScene).instantiate()
	auto.set_script(null)  # a static prop: no driving logic
	auto.name = "ParkedAuto%d" % (autos.size() + 1)
	add_child(auto)
	# Empty seats: the Draft 4 drivers appear as they get out.
	for seat in ["PassengerSeat/PlayerPlaceholder", "DriverSeat/DriverPlaceholder"]:
		var n := auto.get_node_or_null(seat)
		if n:
			n.visible = false
	autos.append(auto)
	return auto


## Designer change: an auto parked at `spot` (lined up with the road) would
## leave less than vehicle_gap metres to one of `keep_clear`: a pocket where
## people get wedged.
func _too_close_to_vehicles(spot: Vector3) -> bool:
	var gap := float(Config.value("d4_parking", "vehicle_gap"))
	var footprint: Vector2 = Config.value("d4_navigation", "auto_footprint")
	var parked := Transform3D(Basis.looking_at(road_direction, Vector3.UP), spot)
	for v: Variant in keep_clear:
		if not is_instance_valid(v):
			continue
		if _box_gap(parked, (v as Node3D).global_transform, footprint) < gap:
			return true
	return false


## The flat gap between two auto footprints (0 if they overlap): the nearest
## corner of either to the other's box.
static func _box_gap(a: Transform3D, b: Transform3D, fp: Vector2) -> float:
	var best := INF
	for pair: Array in [[a, b], [b, a]]:
		var from: Transform3D = pair[0]
		var to_inv: Transform3D = (pair[1] as Transform3D).affine_inverse()
		for k: Vector2 in [Vector2(-fp.x, -fp.y), Vector2(fp.x, -fp.y), Vector2(fp.x, fp.y), Vector2(-fp.x, fp.y), Vector2.ZERO]:
			var l: Vector3 = to_inv * (from * Vector3(k.x / 2.0, 0.0, k.y / 2.0))
			var dx := maxf(absf(l.x) - fp.x / 2.0, 0.0)
			var dz := maxf(absf(l.z) - fp.y / 2.0, 0.0)
			best = minf(best, Vector2(dx, dz).length())
	return best


## Draft 14: an auto drives in from the entrance side along the road, then
## swings across it and stops at `spot` (a transform across the road).
func _send_blocker(spot: Transform3D, arrive: float, behind: float) -> void:
	var auto := _make_auto()
	blockers.append(auto)
	var start := spot.origin - road_direction * behind
	var near := spot.origin - road_direction * 3.0
	auto.global_position = start
	auto.rotation.y = atan2(-road_direction.x, -road_direction.z)
	var end_yaw := auto.rotation.y + wrapf(spot.basis.get_euler().y - auto.rotation.y, -PI, PI)
	var turn_in := float(Config.value("d4_parking", "turn_in"))
	var tween := create_tween()
	tween.tween_property(auto, "global_position", near, arrive * (1.0 - turn_in)).set_trans(Tween.TRANS_LINEAR)
	tween.tween_property(auto, "global_position", spot.origin, arrive * turn_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(auto, "rotation:y", end_yaw, arrive * turn_in)


## Draft 14: the autos that bring an NPC (all of them, unless two block the road).
func npc_autos() -> Array:
	var out: Array = []
	for a in autos:
		if not blockers.has(a):
			out.append(a)
	return out

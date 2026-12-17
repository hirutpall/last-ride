class_name FreeflowReinforcements
extends Node3D
## The fight grows from one driver to six (GDD "The fight sequence").
##
##  1. Player 1's first strike on Driver A (a counter counts) sets it off.
##  2. Driver A lunges back at him: a normal attack with the warning icon.
##  3. Driver A takes out his phone and calls for about 2 s. He can't be hurt
##     while calling, and the call always completes.
##  4. When the call ends, five autos screech in along the road from both
##     directions over about 1 s and stop 15-20 m from the fight, as props.
##  5. Drivers B-F get out and run into the fight (all six in play about 3 s
##     after the call started). The attack slots (FreeflowFight) do the rest.
## If Player 1 never strikes, none of this happens. It happens only once.
## Numbers come from [reinforcements] in the data file.

signal triggered
signal call_started
signal autos_arriving
signal arrived

enum Phase { WAITING, LUNGE_BACK, CALL, AUTOS, DONE }

const AUTO_SCENE := "res://scenes/auto_rickshaw.tscn"

var fight: FreeflowFight
## Where new drivers are added in the scene tree.
var scene_root: Node
## A point on the road and the road's direction (flat), for the autos.
var road_point := Vector3.ZERO
var road_direction := Vector3.FORWARD
## False: the first strike sets nothing off (debug: practise on one driver).
var enabled := true
var phase := Phase.WAITING
var autos: Array[Node3D] = []

var _call_time: float
var _arrive_time: float
var _stop_min: float
var _stop_max: float
var _start_behind: float
var _from_front: int
var _from_back: int
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_call_time = Config.value("reinforcements", "call_time")
	_arrive_time = Config.value("reinforcements", "autos_arrive_time")
	_stop_min = Config.value("reinforcements", "auto_stop_min")
	_stop_max = Config.value("reinforcements", "auto_stop_max")
	_start_behind = Config.value("reinforcements", "auto_start_behind")
	_from_front = Config.value("reinforcements", "autos_from_front")
	_from_back = Config.value("reinforcements", "autos_from_back")
	_rng.randomize()


## Watches `f` for Player 1's first strike. New drivers go under `root`.
func begin(f: FreeflowFight, root: Node, on_road: Vector3, along: Vector3) -> void:
	fight = f
	scene_root = root
	road_point = on_road
	road_direction = Vector3(along.x, 0, along.z).normalized()
	f.strike_landed.connect(func(d: FreeflowDriver, _heavy: bool) -> void: _on_first_strike(d))
	f.counter_succeeded.connect(_on_first_strike)


func _driver_a() -> FreeflowDriver:
	return fight.drivers[0] if not fight.drivers.is_empty() else null


func _on_first_strike(d: FreeflowDriver) -> void:
	if not enabled or phase != Phase.WAITING or d != _driver_a():
		return
	phase = Phase.LUNGE_BACK
	triggered.emit()
	d.lunge_back_done.connect(_on_lunge_back_done, CONNECT_ONE_SHOT)
	d.request_lunge_back()


func _on_lunge_back_done(a: FreeflowDriver) -> void:
	phase = Phase.CALL
	a.call_started.connect(func(_x: FreeflowDriver) -> void:
		fight.incoming = 5
		fight.drivers_left_changed.emit(fight.drivers_left())
		call_started.emit(), CONNECT_ONE_SHOT)
	a.call_ended.connect(func(_x: FreeflowDriver) -> void: _send_autos(), CONNECT_ONE_SHOT)
	a.request_call(_call_time)


## The five autos screech in; when they stop, the drivers get out.
func _send_autos() -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.AUTOS
	autos_arriving.emit()
	var stops := _stop_points()
	for i in stops.size():
		var stop: Vector3 = stops[i][0]
		var heading: Vector3 = stops[i][1]
		var auto := _make_auto()
		auto.global_position = stop - heading * _start_behind
		auto.rotation.y = atan2(-heading.x, -heading.z)
		var tween := create_tween()
		tween.tween_property(auto, "global_position", stop, _arrive_time) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(_arrive_time).timeout
	if phase == Phase.DONE:
		return
	for i in autos.size():
		_driver_out_of(autos[i], i + 1)
	_finish()


## DEBUG (GDD working rule 8): the five extra drivers join at once, next to
## the fight; their autos appear already parked.
func arrive_now() -> void:
	if phase == Phase.DONE:
		return
	if phase == Phase.AUTOS:
		return  # already on their way
	phase = Phase.AUTOS
	var p := fight.player.global_position
	var stops := _stop_points()
	for i in stops.size():
		var auto := _make_auto()
		auto.global_position = stops[i][0]
		var h: Vector3 = stops[i][1]
		auto.rotation.y = atan2(-h.x, -h.z)
		var angle := TAU * (i + 1) / 6.0
		var d := _spawn_driver(i + 1, p + Vector3(sin(angle), 0, cos(angle)) * 5.0)
		auto.get_node("DriverSeat/DriverPlaceholder").visible = false
		d.rotation.y = angle
	_finish()


func _finish() -> void:
	phase = Phase.DONE
	fight.incoming = 0
	fight.drivers_left_changed.emit(fight.drivers_left())
	arrived.emit()


## Driver `index` (1 = B) gets out of `auto` on the side towards the fight.
func _driver_out_of(auto: Node3D, index: int) -> void:
	auto.get_node("DriverSeat/DriverPlaceholder").visible = false
	var to_fight := fight.player.global_position - auto.global_position
	to_fight.y = 0.0
	var side := auto.global_transform.basis.x
	if side.dot(to_fight) < 0.0:
		side = -side
	var d := _spawn_driver(index, auto.global_position + side * 1.3)
	d.rotation.y = atan2(-to_fight.x, -to_fight.z)


func _spawn_driver(index: int, at: Vector3) -> FreeflowDriver:
	var d := FreeflowDriver.new()
	d.setup(index)
	d.position = at
	fight.incoming = maxi(fight.incoming - 1, 0)
	fight.add_driver(d)
	scene_root.add_child(d)
	return d


## Five stop points along the road, 15-20 m from the fight: 3 coming from
## ahead, 2 from behind. Each: [position, driving direction].
func _stop_points() -> Array:
	var p := fight.player.global_position
	# The point on the road nearest the fight, and how far the fight is from it.
	var along := (p - road_point).dot(road_direction)
	var nearest := road_point + road_direction * along
	nearest.y = 0.0
	var lateral := Vector2(p.x - nearest.x, p.z - nearest.z).length()
	var points: Array = []
	for group in [[_from_front, 1.0], [_from_back, -1.0]]:
		var count: int = group[0]
		var sign_: float = group[1]
		for k in count:
			# Spread the stops over 15-20 m so the autos don't overlap.
			var share := (k + 0.5) / count
			var dist := lerpf(_stop_min, _stop_max, share) + _rng.randf_range(-0.4, 0.4)
			var offset := sqrt(maxf(dist * dist - lateral * lateral, 1.0))
			var lane := 1.0 if k % 2 == 0 else -1.0
			var stop := nearest + road_direction * offset * sign_ \
					+ road_direction.cross(Vector3.UP) * lane
			# Coming from beyond the stop, driving towards the fight.
			points.append([stop, -road_direction * sign_])
	return points


func _make_auto() -> Node3D:
	var auto: Node3D = (load(AUTO_SCENE) as PackedScene).instantiate()
	auto.set_script(null)  # a static prop: no driving logic
	auto.name = "ArrivedAuto%d" % (autos.size() + 1)
	add_child(auto)
	auto.get_node("PassengerSeat/PlayerPlaceholder").visible = false
	# The driver who will get out (B, C, ...) is already sitting in it.
	AutoRickshaw.seat_humanoids(auto, autos.size() + 1, false)
	autos.append(auto)
	return auto

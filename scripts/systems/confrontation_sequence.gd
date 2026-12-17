class_name ConfrontationSequence
extends Node
## The snap: how every Draft 2 fight starts (GDD "The snap").
##
##  1. (RideController / main) STOP, FORCE STOP and any conversation are
##     switched off, the subtitle "Enough!" shows and the scream plays.
##  2. Normal case: the driver floors it at 4x cruise speed for 2 s, then
##     brakes hard and stops on the roadside, wherever that is.
##     Shop case: if the player is on foot at a shop (e.g. rage hit 100 at
##     CONFIRM), there is no run: the driver gets out after about 2 s and the
##     fight happens at the shop. If the player is back in the auto by then,
##     the normal snap runs instead.
##  3. The driver gets out (door slam), then the player, with the free
##     third-person camera.
##  4. `fight_ready` is emitted; the fight and its 60 s countdown start then.
## All numbers come from [snap] and [confrontation] in the data file.

## The driver got out of the auto (sound: door_slam).
signal driver_exited
signal fight_ready

enum Step { IDLE, SHOP_WAIT, SNAP_RUN, DRIVER_OUT, PLAYER_OUT, READY }

@export var auto_path: NodePath
@export var driver_path: NodePath
@export var road_path: NodePath
@export var boarding_path: NodePath

var step := Step.IDLE
## Why the confrontation started (for the debug readout).
var reason := ""
## Where the fight happens, in metres along the road.
var fight_distance := -1.0
## True if this was the shop case (no run-up).
var at_shop := false
## Where the snap started (debug / tests: the run length).
var snap_start_distance := -1.0

var _auto: AutoRickshaw
var _driver: Driver
var _road: Node3D
var _boarding: Boarding
var _cruise_speed: float
var _speed_multiplier: float
var _burst_time: float
var _burst_accel: float
var _brake: float
var _shop_case_delay: float
var _driver_exit_delay: float
var _player_exit_delay: float
var _driver_step_away: float
var _timer := 0.0


func _ready() -> void:
	_auto = get_node(auto_path)
	_driver = get_node(driver_path)
	_road = get_node(road_path)
	_boarding = get_node(boarding_path)
	_cruise_speed = Config.value("auto", "speed")
	_speed_multiplier = Config.value("snap", "speed_multiplier")
	_burst_time = Config.value("snap", "burst_time")
	_burst_accel = Config.value("snap", "burst_acceleration")
	_brake = Config.value("snap", "brake_deceleration")
	_shop_case_delay = Config.value("snap", "shop_case_delay")
	_driver_exit_delay = Config.value("confrontation", "driver_exit_delay")
	_player_exit_delay = Config.value("confrontation", "player_exit_delay")
	_driver_step_away = Config.value("confrontation", "driver_step_away")
	_auto.arrived.connect(_on_auto_arrived)


func start(why: String) -> void:
	if step != Step.IDLE:
		return
	reason = why
	if _boarding.player_is_out() and not _auto.driving:
		# Shop case: the player is on foot at a shop.
		at_shop = true
		step = Step.SHOP_WAIT
		_timer = _shop_case_delay
		return
	_begin_snap_run()


func _begin_snap_run() -> void:
	at_shop = false
	step = Step.SNAP_RUN
	snap_start_distance = _auto.distance
	_auto.snap_run(_cruise_speed * _speed_multiplier, _burst_time, _burst_accel, _brake,
			_road.parking_side())


func _process(delta: float) -> void:
	match step:
		Step.SHOP_WAIT:
			_timer -= delta
			if _timer <= 0.0:
				if _boarding.player_is_out():
					fight_distance = _auto.distance
					_driver_gets_out()
					step = Step.PLAYER_OUT
					_timer = _player_exit_delay
				else:
					_begin_snap_run()  # back in the auto in time: normal snap
		Step.DRIVER_OUT:
			_timer -= delta
			if _timer <= 0.0:
				_driver_gets_out()
				step = Step.PLAYER_OUT
				_timer = _player_exit_delay
		Step.PLAYER_OUT:
			_timer -= delta
			if _timer <= 0.0:
				_player_gets_out()
				step = Step.READY
				fight_ready.emit()


func _on_auto_arrived(distance: float) -> void:
	if step == Step.SNAP_RUN:
		fight_distance = distance
		step = Step.DRIVER_OUT
		_timer = _driver_exit_delay


func _driver_gets_out() -> void:
	_auto.set_driver_visible(false)
	var facing := _auto.rotation.y + PI / 2.0  # the auto's left side
	_driver.place(_boarding.beside_auto(Vector3(-1.3, 0.1, -0.6)), facing)
	_driver.set_active(true)
	_driver.walk_to(_boarding.beside_auto(Vector3(-1.3 - _driver_step_away, 0.1, -1.5)))
	driver_exited.emit()


func _player_gets_out() -> void:
	if _boarding.player_is_out():
		return
	var exit_local := Vector3(-1.4, 0.1, 0.6)
	var to_driver := _driver.global_position - _boarding.beside_auto(exit_local)
	_boarding.get_out(exit_local, atan2(-to_driver.x, -to_driver.z))

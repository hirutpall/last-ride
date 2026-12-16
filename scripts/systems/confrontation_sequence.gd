class_name ConfrontationSequence
extends Node
## The lead-up to the fight (GDD "Confrontation and combat", steps 1-2).
##
##  1. If the auto is moving, it drives on to the first pull-off point ahead
##     (540, 600, 660, 720 m) and stops on its shoulder. A 3rd STOP in zone 3
##     therefore always ends at 540 m. If the auto is already standing
##     (e.g. rage hit 100 while waiting at a shop) the fight happens right
##     there (GDD assumption 3).
##  2. The driver gets out and steps away from the auto, then the player gets
##     out (unless already on foot) facing him, with the third-person camera.
##  3. `fight_ready` is emitted; Milestone 7 starts the fight and its timer.
## If no pull-off is far enough ahead (only possible with debug keys late in
## the ride) the auto just stops at the end of the road.

signal fight_ready

enum Step { IDLE, TO_PULLOFF, DRIVER_OUT, PLAYER_OUT, READY }

@export var auto_path: NodePath
@export var driver_path: NodePath
@export var road_path: NodePath
@export var boarding_path: NodePath

var step := Step.IDLE
## Why the confrontation started (for messages / debug).
var reason := ""
## Where the fight happens, in metres along the road.
var fight_distance := -1.0

var _auto: AutoRickshaw
var _driver: Driver
var _road: Node3D
var _boarding: Boarding
var _pulloffs: Array
var _acceleration: float
var _driver_exit_delay: float
var _player_exit_delay: float
var _driver_step_away: float
var _timer := 0.0


func _ready() -> void:
	_auto = get_node(auto_path)
	_driver = get_node(driver_path)
	_road = get_node(road_path)
	_boarding = get_node(boarding_path)
	_pulloffs = Config.value("road", "pulloff_points")
	_pulloffs.sort()
	_acceleration = Config.value("auto", "acceleration")
	_driver_exit_delay = Config.value("confrontation", "driver_exit_delay")
	_player_exit_delay = Config.value("confrontation", "player_exit_delay")
	_driver_step_away = Config.value("confrontation", "driver_step_away")
	_auto.arrived.connect(_on_auto_arrived)


func start(why: String) -> void:
	if step != Step.IDLE:
		return
	reason = why
	if not _auto.driving:
		fight_distance = _auto.distance
		_begin_exits()
		return

	step = Step.TO_PULLOFF
	var pulloff := _pulloff_ahead()
	if pulloff < 0.0:
		fight_distance = _auto.end_distance
		_auto.drive_to(_auto.end_distance)
	else:
		fight_distance = pulloff
		_auto.pull_over(pulloff, _road.parking_side())


func _process(delta: float) -> void:
	match step:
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


func _on_auto_arrived(_distance: float) -> void:
	if step == Step.TO_PULLOFF:
		_begin_exits()


func _begin_exits() -> void:
	step = Step.DRIVER_OUT
	_timer = _driver_exit_delay


func _driver_gets_out() -> void:
	_auto.set_driver_visible(false)
	var facing := _auto.rotation.y + PI / 2.0  # the auto's left side
	_driver.place(_boarding.beside_auto(Vector3(-1.3, 0.1, -0.6)), facing)
	_driver.set_active(true)
	_driver.walk_to(_boarding.beside_auto(Vector3(-1.3 - _driver_step_away, 0.1, -1.5)))


func _player_gets_out() -> void:
	if _boarding.player_is_out():
		return
	var exit_local := Vector3(-1.4, 0.1, 0.6)
	var to_driver := _driver.global_position - _boarding.beside_auto(exit_local)
	_boarding.get_out(exit_local, atan2(-to_driver.x, -to_driver.z))


## First pull-off far enough ahead to brake for comfortably, or -1 if none.
func _pulloff_ahead() -> float:
	var braking := _auto.current_speed * _auto.current_speed / (2.0 * _acceleration)
	for p in _pulloffs:
		if float(p) >= _auto.distance + braking + 1.0:
			return float(p)
	return -1.0

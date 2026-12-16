class_name AutoRickshaw
extends Node3D
## The self-driving auto-rickshaw.
##
## It moves along the road "on rails": it tracks `distance` (metres from the
## start) and `side` (metres left of the road centre). Other systems tell it
## where to go:
##   drive_to(distance)          drive on in the current lane and stop there
##   pull_over(distance, side)   drift onto the shoulder and stop at distance
##   pull_out()                  drift back into the lane and drive to the end
## It speeds up, cruises and brakes smoothly, then emits `arrived`.
## The player never steers it.

## Emitted when the auto comes to a stop at its target.
signal arrived(distance: float)

const WHEEL_RADIUS := 0.3  # matches the wheel meshes in auto_rickshaw.tscn
const MIN_CRAWL_SPEED := 0.5  # so the auto never creeps forever near the target

## Metres from the start of the road.
var distance := 0.0
## Metres left of the road centre (lane or shoulder).
var side := 0.0
## Current speed in metres per second.
var current_speed := 0.0
## True while the auto is moving towards its target.
var driving := false
## Furthest point the auto may drive to (just before the end barrier).
var end_distance: float

var _cruise_speed: float
var _acceleration: float
var _lane_side: float
var _pull_over_length: float
var _target_distance := 0.0

# Sideways move: from _side_from at _side_start_d to _side_to at _side_end_d.
var _side_from := 0.0
var _side_to := 0.0
var _side_start_d := 0.0
var _side_end_d := 1.0

@onready var _wheels: Node3D = $Wheels


func _ready() -> void:
	_cruise_speed = Config.value("auto", "speed")
	_acceleration = Config.value("auto", "acceleration")
	_lane_side = Config.value("auto", "lane_side")
	_pull_over_length = Config.value("auto", "pull_over_length")
	var road_length: float = Config.value("road", "length")
	var margin: float = Config.value("auto", "end_stop_margin")
	end_distance = road_length - margin
	_side_from = _lane_side
	_side_to = _lane_side
	_place()


## Start driving (or keep driving) until `target` metres, then stop there.
func drive_to(target: float) -> void:
	_target_distance = clampf(target, distance, end_distance)
	driving = true


## Drive to `target` metres, drifting sideways to `to_side` over the last
## stretch (pull_over_length in the data file), and stop there.
func pull_over(target: float, to_side: float) -> void:
	drive_to(target)
	var start := maxf(distance, _target_distance - _pull_over_length)
	_begin_side_change(to_side, start, _target_distance)


## Shows or hides the seated player placeholder (hidden while on foot).
func set_passenger_visible(on: bool) -> void:
	$PassengerSeat/PlayerPlaceholder.visible = on


## Shows or hides the seated driver placeholder (hidden once he gets out).
func set_driver_visible(on: bool) -> void:
	$DriverSeat/DriverPlaceholder.visible = on


## Drift back into the lane and drive on to the end of the road.
func pull_out() -> void:
	_begin_side_change(_lane_side, distance, distance + _pull_over_length)
	drive_to(end_distance)


func _process(delta: float) -> void:
	if not driving:
		return

	var remaining := _target_distance - distance
	# Fastest speed that still lets us brake smoothly to zero at the target.
	var braking_limit := sqrt(2.0 * _acceleration * maxf(remaining, 0.0))
	var wanted_speed := maxf(minf(_cruise_speed, braking_limit), MIN_CRAWL_SPEED)
	var rate := _acceleration
	if current_speed > wanted_speed and remaining > 0.01:
		# Stop requested late: brake harder so we still stop on the mark.
		rate = maxf(rate, current_speed * current_speed / (2.0 * remaining))
	current_speed = move_toward(current_speed, wanted_speed, rate * delta)

	distance += current_speed * delta
	if distance >= _target_distance:
		distance = _target_distance
		current_speed = 0.0
		driving = false
		_place()
		arrived.emit(distance)
		return

	_place()
	_spin_wheels(delta)


func _begin_side_change(to_side: float, start_d: float, end_d: float) -> void:
	_side_from = side
	_side_to = to_side
	_side_start_d = start_d
	_side_end_d = maxf(end_d, start_d + 0.01)


func _side_at(d: float) -> float:
	var t := clampf((d - _side_start_d) / (_side_end_d - _side_start_d), 0.0, 1.0)
	return lerpf(_side_from, _side_to, smoothstep(0.0, 1.0, t))


func _place() -> void:
	side = _side_at(distance)
	position = Track.point(distance, side)
	# Turn the nose the way the auto is drifting (sideways change per metre).
	var slope := _side_at(distance + 0.5) - _side_at(distance - 0.5)
	rotation.y = atan(slope)


func _spin_wheels(delta: float) -> void:
	var angle := current_speed * delta / WHEEL_RADIUS
	for wheel: Node3D in _wheels.get_children():
		# Each wheel cylinder is turned on its side, so its own Y axis is the axle.
		wheel.rotate_object_local(Vector3.UP, -angle)

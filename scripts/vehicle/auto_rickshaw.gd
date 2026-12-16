class_name AutoRickshaw
extends Node3D
## The self-driving auto-rickshaw.
##
## It moves along the road "on rails": the only thing it tracks is `distance`
## (metres from the start). Other systems tell it where to go with
## drive_to(distance); it speeds up, cruises, slows down smoothly and stops
## exactly there, then emits `arrived`. The player never steers it.

## Emitted when the auto comes to a stop at the target set by drive_to().
signal arrived(distance: float)

const WHEEL_RADIUS := 0.3  # matches the wheel meshes in auto_rickshaw.tscn
const MIN_CRAWL_SPEED := 0.5  # so the auto never creeps forever near the target

## Metres from the start of the road.
var distance := 0.0
## Current speed in metres per second.
var current_speed := 0.0
## True while the auto is moving towards its target.
var driving := false
## Furthest point the auto may drive to (just before the end barrier).
var end_distance: float

var _cruise_speed: float
var _acceleration: float
var _lane_side: float
var _target_distance := 0.0

@onready var _wheels: Node3D = $Wheels


func _ready() -> void:
	_cruise_speed = Config.value("auto", "speed")
	_acceleration = Config.value("auto", "acceleration")
	_lane_side = Config.value("auto", "lane_side")
	var road_length: float = Config.value("road", "length")
	var margin: float = Config.value("auto", "end_stop_margin")
	end_distance = road_length - margin
	_place()


## Start driving (or keep driving) until `target` metres, then stop there.
func drive_to(target: float) -> void:
	_target_distance = clampf(target, distance, end_distance)
	driving = true


func _process(delta: float) -> void:
	if not driving:
		return

	var remaining := _target_distance - distance
	# Fastest speed that still lets us brake smoothly to zero at the target.
	var braking_limit := sqrt(2.0 * _acceleration * maxf(remaining, 0.0))
	var wanted_speed := maxf(minf(_cruise_speed, braking_limit), MIN_CRAWL_SPEED)
	current_speed = move_toward(current_speed, wanted_speed, _acceleration * delta)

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


func _place() -> void:
	position = Track.point(distance, _lane_side)


func _spin_wheels(delta: float) -> void:
	var angle := current_speed * delta / WHEEL_RADIUS
	for wheel: Node3D in _wheels.get_children():
		# Each wheel cylinder is turned on its side, so its own Y axis is the axle.
		wheel.rotate_object_local(Vector3.UP, -angle)

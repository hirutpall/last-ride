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
##   snap_run(...)               the driver floors it, then brakes hard onto
##                               the roadside wherever that is (Draft 2 snap)
## It speeds up, cruises and brakes smoothly, then emits `arrived`.
## The player never steers it.

## Emitted when the auto comes to a stop at its target.
signal arrived(distance: float)
## Snap run: the burst is over and the hard braking starts (tyre screech).
signal snap_braking

enum Snap { NONE, BURST, BRAKE }

## Which part of a snap run is happening (NONE when driving normally).
var snap_phase := Snap.NONE
var _snap_speed := 0.0
var _snap_time_left := 0.0
var _snap_accel := 0.0
var _snap_brake := 0.0
var _snap_side := 0.0

const WHEEL_RADIUS := 0.3  # matches the wheel meshes in auto_rickshaw.tscn
var wheel_radius := WHEEL_RADIUS  # (Draft 27: the realistic wheels are a little smaller)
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
	seat_humanoids(self)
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


## Puts the Draft 3 humanoids in the seats of `auto` in place of the old
## capsules: Driver A at the handlebar, Player 1 behind. Each sits inside its
## placeholder node, so hiding the placeholder hides him. Static so the
## parked reinforcement autos (which have no script) can use it too; for
## those, `driver_index` picks the driver's trousers and towel (1 = B).
static func seat_humanoids(auto: Node3D, driver_index := 0, passenger := true) -> void:
	var seats := [["DriverSeat/DriverPlaceholder", "sit_drive"]]
	if passenger:
		seats.append(["PassengerSeat/PlayerPlaceholder", "sit_ride"])
	if driver_index == 0 and HumanoidBody.draft4():
		_seat_draft4(auto, seats)
		return
	for seat: Array in seats:
		var holder: MeshInstance3D = auto.get_node(seat[0])
		holder.mesh = null
		var rig := HumanoidRig.new()
		rig.name = "Humanoid"
		if seat[1] == "sit_ride":
			HumanoidBody.outfit(rig, HumanoidBody.Who.PLAYER)
		elif driver_index == 0:
			HumanoidBody.outfit(rig, HumanoidBody.Who.DRIVER_A)
		else:
			var towels: Array = Config.value("humanoid", "driver_towels")
			var trousers: Array = Config.value("humanoid", "driver_trouser_colors")
			rig.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"),
					towels[driver_index], trousers[driver_index])
		# The placeholder sits 0.4 m above the seat marker (1.0 m up); the rig
		# stands so his seated pelvis rests on the seat.
		rig.position = Vector3(0, Config.value("humanoid", "seated_rig_height") - 0.4, 0)
		holder.add_child(rig)
		rig.play(seat[1])


## The real game's own auto with [draft4] fight on: Player 1 and Driver A
## sit in the Draft 4 models (D4Rig.sit), hips on the seat.
static func _seat_draft4(auto: Node3D, seats: Array) -> void:
	for seat: Array in seats:
		var holder: MeshInstance3D = auto.get_node(seat[0])
		holder.mesh = null
		var who := HumanoidBody.Who.PLAYER if seat[1] == "sit_ride" else HumanoidBody.Who.DRIVER_A
		var rig: D4Rig = HumanoidBody.make(who)
		rig.name = "Humanoid"
		holder.add_child(rig)
		rig.sit("ride" if who == HumanoidBody.Who.PLAYER else "drive")
		rig.position = Vector3(0, float(Config.value("d4_seated", "hip_height")) - rig.seated_hip_height(), 0)
		if who == HumanoidBody.Who.DRIVER_A:
			D27Traffic.hold_bar(rig, auto, "driver")      # Draft 30.2


## Shows or hides the seated player (hidden while on foot).
func set_passenger_visible(on: bool) -> void:
	$PassengerSeat/PlayerPlaceholder.visible = on


## Shows or hides the seated driver (hidden once he gets out).
func set_driver_visible(on: bool) -> void:
	$DriverSeat/DriverPlaceholder.visible = on


## Drift back into the lane and drive on to the end of the road.
func pull_out() -> void:
	_begin_side_change(_lane_side, distance, distance + _pull_over_length)
	drive_to(end_distance)


## The snap: speed up hard towards `top_speed` for `burst_time` seconds (back
## into the lane if parked), then brake at `brake` m/s² and drift onto the
## roadside at `stop_side`, stopping wherever that is. Emits `arrived`.
## It always brakes in time to stop before the end of the road.
func snap_run(top_speed: float, burst_time: float, accel: float, brake: float,
		stop_side: float) -> void:
	snap_phase = Snap.BURST
	_snap_speed = top_speed
	_snap_time_left = burst_time
	_snap_accel = accel
	_snap_brake = brake
	_snap_side = stop_side
	driving = true
	_target_distance = end_distance
	if not is_equal_approx(side, _lane_side):
		_begin_side_change(_lane_side, distance, distance + _pull_over_length)


## Metres needed to stop from the current speed at the snap braking rate.
func snap_stopping_distance() -> float:
	return current_speed * current_speed / (2.0 * _snap_brake) if _snap_brake > 0.0 else 0.0


func _process(delta: float) -> void:
	if not driving:
		return
	if snap_phase != Snap.NONE:
		_process_snap(delta)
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


func _process_snap(delta: float) -> void:
	if snap_phase == Snap.BURST:
		current_speed = move_toward(current_speed, _snap_speed, _snap_accel * delta)
		_snap_time_left -= delta
		# Brake now if the burst is over, or if we'd otherwise hit the barrier.
		if _snap_time_left <= 0.0 or distance + snap_stopping_distance() >= end_distance - 1.0:
			snap_phase = Snap.BRAKE
			var stop_at := distance + snap_stopping_distance()
			_begin_side_change(_snap_side, distance, stop_at)
			snap_braking.emit()
	else:
		current_speed = maxf(current_speed - _snap_brake * delta, 0.0)

	distance += current_speed * delta
	if distance >= end_distance:  # never past the barrier, even on a long frame
		distance = end_distance
		current_speed = 0.0
		snap_phase = Snap.BRAKE
	if snap_phase == Snap.BRAKE and current_speed <= 0.0:
		snap_phase = Snap.NONE
		driving = false
		_target_distance = distance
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


## Draft 10 Y3: puts the auto at any world transform, off its rails (the lane
## run turns it into a side lane and drives it in the fight yard). Set
## `driving` false first, or the rails move it back.
func place_free(xform: Transform3D) -> void:
	global_transform = xform


## Draft 10 Y3: turns the wheels for `delta` s at current_speed.
func spin_wheels(delta: float) -> void:
	_spin_wheels(delta)


func _spin_wheels(delta: float) -> void:
	var angle := current_speed * delta / wheel_radius
	for wheel: Node3D in _wheels.get_children():
		# Each wheel cylinder is turned on its side, so its own Y axis is the axle.
		wheel.rotate_object_local(Vector3.UP, -angle)

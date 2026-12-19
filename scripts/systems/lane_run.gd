class_name LaneRun
extends Node
## Draft 10 Y3: the snap's burst into a side lane and the swap to the fight yard.
##
## Instead of braking on the roadside (the old snap run), the driver floors it
## to the nearest side lane ahead ([env_yard] lane_at, at least [yard] min_run
## metres on), brakes hard to [yard] turn_speed, turns left into the lane and,
## just before the compound wall, the screen dips to black. During the dip
## the main road is hidden and the fight yard shown; the auto comes out of
## the yard's entrance lane, turns left onto the yard's shoulder and brakes to
## a stop. Then `arrived` is emitted and the old sequence (driver out, player
## out, fight_ready) carries on.
## The burst numbers are the old ones in [snap]; the lane-run numbers are in [yard].
##
## The yard is turned 180 degrees, so in its own space it is laid out like the
## main road (Track coordinates, shops on the left): its moves are worked out
## in that space and put into the world through the yard's transform.

## The screen is black: the main road is now hidden and the yard shown.
signal swapped
## The auto has stopped in the yard. `yard_distance` is along the yard's road.
signal arrived(yard_distance: float)

enum Phase { IDLE, APPROACH, TURN_IN, LANE, YARD_IN, YARD_TURN, YARD_BRAKE }

var phase := Phase.IDLE
## The main-road lane being used (metres), or -1.
var lane := -1.0

var _auto: AutoRickshaw
var _road: Node3D
var _yard: Node3D
var _lanes: Array = []
var _speed := 0.0
var _top_speed: float
var _accel: float
var _brake: float
var _turn_speed: float
var _radius: float
var _min_run: float
var _lane_side: float
var _park_side: float
var _dip_side: float
var _dip_time: float
var _entrance: float
var _yard_start_side: float
var _yard_speed: float
var _start_d := 0.0
var _start_side := 0.0
var _d := 0.0  # along the current road (main or yard), metres
var _s := 0.0  # left of the current road's centre, metres
var _angle := 0.0  # progress round a turn, radians
var _braking_said := false
var _dip: ColorRect
var _dip_tween: Tween


func setup(auto: AutoRickshaw, road: Node3D, yard: Node3D) -> void:
	if _auto != null:
		return  # already set up
	_auto = auto
	_road = road
	_yard = yard
	_lanes = Config.value("env_yard", "lane_at")
	_top_speed = float(Config.value("auto", "speed")) * float(Config.value("snap", "speed_multiplier"))
	_accel = Config.value("snap", "burst_acceleration")
	_brake = Config.value("snap", "brake_deceleration")
	_turn_speed = Config.value("yard", "turn_speed")
	_radius = Config.value("yard", "turn_radius")
	_min_run = Config.value("yard", "min_run")
	_lane_side = Config.value("auto", "lane_side")
	_park_side = road.parking_side()
	_dip_side = Config.value("yard", "dip_at_side")
	_dip_time = Config.value("yard", "dip_time")
	_entrance = Config.value("env_yard", "entrance_at")
	_yard_start_side = Config.value("yard", "yard_start_side")
	_yard_speed = Config.value("yard", "yard_speed")
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_dip = ColorRect.new()
	_dip.color = Color(0, 0, 0, 0)
	_dip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_dip)


## The nearest lane at least min_run metres ahead of `from_distance`, or -1.
func pick_lane(from_distance: float) -> float:
	var best := -1.0
	for l in _lanes:
		var at := float(l)
		if at - from_distance >= _min_run and (best < 0.0 or at < best):
			best = at
	return best


## Starts the run into lane `at` (from pick_lane).
func start(at: float) -> void:
	lane = at
	_d = _auto.distance
	_s = _auto.side
	_start_d = _d
	_start_side = _s
	_speed = _auto.current_speed
	_braking_said = false
	_auto.driving = false  # the auto's own rails stop; this script moves it now
	phase = Phase.APPROACH


func _process(delta: float) -> void:
	match phase:
		Phase.APPROACH:
			# Floor it, but never so fast that it can't brake to turn_speed by the turn.
			var turn_at := lane - _radius
			var limit := sqrt(_turn_speed * _turn_speed + 2.0 * _brake * maxf(turn_at - _d, 0.0))
			_speed = move_toward(_speed, _top_speed, _accel * delta)
			if _speed > limit:
				if not _braking_said:
					_braking_said = true
					_auto.snap_braking.emit()  # the old screech
				_speed = maxf(limit, _speed - _brake * delta * 3.0)
			var before := _d
			_d = minf(_d + _speed * delta, turn_at)
			# Back into the lane if it was parked (smoothly over 15 m).
			var t := clampf((_d - _start_d) / 15.0, 0.0, 1.0)
			_s = lerpf(_start_side, _lane_side, smoothstep(0.0, 1.0, t))
			var slope := (_s - lerpf(_start_side, _lane_side, smoothstep(0.0, 1.0, clampf((before - _start_d) / 15.0, 0.0, 1.0)))) / maxf(_d - before, 0.001)
			_put_main(_d, _s, atan(slope))
			if _d >= turn_at:
				_speed = minf(_speed, _turn_speed)
				_angle = 0.0
				_start_side = _s
				phase = Phase.TURN_IN
		Phase.TURN_IN:
			# Quarter circle to the left: from heading along the road to heading
			# straight into the lane.
			_angle = minf(_angle + _speed * delta / _radius, PI / 2.0)
			_d = lane - _radius + _radius * sin(_angle)
			_s = _start_side + _radius * (1.0 - cos(_angle))
			_put_main(_d, _s, _angle)
			if _angle >= PI / 2.0:
				phase = Phase.LANE
		Phase.LANE:
			_s += _speed * delta
			_put_main(lane, _s, PI / 2.0)
			if _s >= _dip_side and _dip_tween == null:
				_dip_out()
		Phase.YARD_IN:
			# Out of the yard's entrance lane towards its road: speeds up, then
			# brakes to turn_speed for the turn onto the shoulder.
			var room := maxf(_s - (_park_side + _radius), 0.0)
			var cap := sqrt(_turn_speed * _turn_speed + 2.0 * _brake * room)
			_speed = minf(move_toward(_speed, _yard_speed, _accel * delta), cap)
			_s -= _speed * delta
			if _s <= _park_side + _radius:
				_s = _park_side + _radius
				_angle = 0.0
				phase = Phase.YARD_TURN
			_put_yard(_entrance, _s, -PI / 2.0)
		Phase.YARD_TURN:
			# Quarter circle to the left onto the shoulder, nose along the yard road.
			_angle = minf(_angle + _speed * delta / _radius, PI / 2.0)
			_d = _entrance + _radius * (1.0 - cos(_angle))
			_s = _park_side + _radius - _radius * sin(_angle)
			_put_yard(_d, _s, _angle - PI / 2.0)
			if _angle >= PI / 2.0:
				phase = Phase.YARD_BRAKE
				_auto.snap_braking.emit()  # the old screech as it stops
		Phase.YARD_BRAKE:
			_speed = maxf(_speed - _brake * delta, 0.0)
			_d += _speed * delta
			_put_yard(_d, _park_side, 0.0)
			if _speed <= 0.0:
				phase = Phase.IDLE
				_auto.distance = _d  # (yard distance; the auto's own rails stay off)
				_auto.side = _park_side
				arrived.emit(_d)
	if phase != Phase.IDLE:
		_auto.current_speed = _speed
		_auto.spin_wheels(delta)


## A point in the yard (yard distance `d`, `s` m left of its centre line);
## with s = 0 the fight's centre.
func yard_point(d: float, s := 0.0) -> Vector3:
	return _yard.to_global(Track.point(d, s))


## The yard road's forward direction in the world.
func yard_forward() -> Vector3:
	return _yard.global_transform.basis * (Track.point(1.0) - Track.point(0.0))


func _put_main(d: float, s: float, yaw: float) -> void:
	_auto.place_free(Transform3D(Basis(Vector3.UP, yaw), Track.point(d, s)))


func _put_yard(d: float, s: float, yaw: float) -> void:
	_auto.place_free(_yard.global_transform * Transform3D(Basis(Vector3.UP, yaw), Track.point(d, s)))


## Fade to black; at black swap the roads and put the auto in the yard's lane.
func _dip_out() -> void:
	_dip_tween = create_tween()
	_dip_tween.tween_property(_dip, "color:a", 1.0, _dip_time)
	_dip_tween.tween_callback(_swap)
	_dip_tween.tween_property(_dip, "color:a", 0.0, _dip_time)


func _swap() -> void:
	_road.visible = false
	_road.process_mode = Node.PROCESS_MODE_DISABLED  # no traffic or kites while away
	_yard.visible = true
	_s = _yard_start_side
	_d = _entrance
	phase = Phase.YARD_IN
	_put_yard(_d, _s, -PI / 2.0)
	swapped.emit()

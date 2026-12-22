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
##
## Draft 10 Y2 ([yard] enabled): the shop case is replaced by the pending
## snap. If the player is on foot when the snap starts, the driver waits
## (SNAP_PENDING) until the player gets back in (GET IN near the auto). After
## [yard] pending_time s the player is walked back to the auto with the
## controls off (GUIDE_BACK) and seated. Then the snap run starts as usual.
## Player already seated: no waiting. With [yard] enabled = false, all as before.

## The driver got out of the auto (sound: door_slam).
signal driver_exited
signal fight_ready
## Draft 10 Y2: the driver waits for the player to get in (subtitle, rage hold).
signal snap_pending
## Draft 10 Y2: the wait ran out; the player is walked back, controls off.
signal guide_back_started
## Draft 10 Y2: the player is seated after a pending snap; the run starts now.
signal pending_seated
## Draft 10 Y3: the screen dipped inside a side lane; the auto is now in the yard.
signal lane_swapped
## Draft 18 ([d18_cross]): the driver leads the player across the yard road.
signal crossing_started

## Draft 15: the reason RideController gives when the auto leaves the last
## shop's zone without stopping ([skip_rule]): the snap then rides on round
## the end-road turn into the yard (end_turn_on_last_skip).
const LAST_SKIP_REASON := "skipped the last stop"

enum Step { IDLE, SHOP_WAIT, SNAP_RUN, DRIVER_OUT, PLAYER_OUT, READY, SNAP_PENDING, GUIDE_BACK, CROSS }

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
var _player: Player
var _yard_on := false
var _pending_time := 30.0
var _board_range := 2.5
var _guide_stop := 0.6
var _guide_timeout := 15.0
var _lane_run: LaneRun  # Draft 10 Y3 (null with [yard] or [env_yard] off)
## Draft 10 Y3: true once the snap took the auto into the fight yard.
var in_yard := false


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
	_player = _boarding.get_node(_boarding.player_path)
	_yard_on = bool(Config.value("yard", "enabled"))
	_pending_time = Config.value("yard", "pending_time")
	_guide_stop = Config.value("yard", "guide_stop_range")
	_guide_timeout = Config.value("yard", "guide_timeout")
	_board_range = Config.value("shop", "board_range")
	if _yard_on and bool(Config.value("env_yard", "enabled")):
		_lane_run = LaneRun.new()
		_lane_run.name = "LaneRun"
		add_child(_lane_run)
		_lane_run.swapped.connect(func() -> void: lane_swapped.emit())
		_lane_run.arrived.connect(_on_lane_arrived)


func start(why: String) -> void:
	if step != Step.IDLE:
		return
	reason = why
	if _yard_on:
		if _boarding.player_is_out():
			step = Step.SNAP_PENDING  # Draft 10 Y2: wait for the player to get in
			_timer = _pending_time
			snap_pending.emit()
			return
		_begin_snap_run()
		return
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
	if _lane_run != null:  # Draft 10 Y3: burst into the nearest side lane
		var yard := _road.get_parent().get_node_or_null("FightYard") as Node3D
		var lane := -1.0
		if yard != null:
			_lane_run.setup(_auto, _road, yard)
			lane = _lane_run.pick_lane(_auto.distance)
			if reason == LAST_SKIP_REASON and Config.has_value("skip_rule", "enabled") and bool(Config.value("skip_rule", "enabled")) \
					and bool(Config.value("skip_rule", "end_turn_on_last_skip")) and _lane_run.end_lane() >= 0.0:
				lane = _lane_run.end_lane()  # Draft 15: on round the end-road turn to the yard
		if lane >= 0.0:
			_lane_run.start(lane)
			return
		# No lane far enough ahead (past the last one): the old roadside snap.
	_auto.snap_run(_cruise_speed * _speed_multiplier, _burst_time, _burst_accel, _brake,
			_road.parking_side())


func _process(delta: float) -> void:
	match step:
		Step.SNAP_PENDING:
			_timer -= delta
			if not _boarding.player_is_out():
				_seated()
			elif _timer <= 0.0:
				step = Step.GUIDE_BACK
				_timer = _guide_timeout
				_player.input_enabled = false
				guide_back_started.emit()
		Step.GUIDE_BACK:
			_timer -= delta
			var to_door := _door_point() - _player.global_position
			to_door.y = 0.0
			if to_door.length() <= _guide_stop or _timer <= 0.0:  # (timeout: stuck on something)
				_board()
			else:
				_player.guide_direction = to_door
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
				if in_yard and cross_on():
					_begin_cross()
					return
				step = Step.READY
				fight_ready.emit()
		Step.CROSS:
			_step_cross(delta)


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


# --- Draft 18: across the yard road before the fight ([d18_cross]) ------------


static func cross_on() -> bool:
	return Config.has_value("d18_cross", "enabled") and bool(Config.value("d18_cross", "enabled"))


## Where they end: `side` metres left of the yard road, `ahead` of the auto.
func _cross_point(side_key: String, ahead: float) -> Vector3:
	return _lane_run.yard_point(fight_distance + ahead, float(Config.value("d18_cross", side_key)))


func _begin_cross() -> void:
	step = Step.CROSS
	_timer = float(Config.value("d18_cross", "max_time"))
	_player.input_enabled = false
	_driver.walk_to(_cross_point("driver_side", 1.5))
	crossing_started.emit()


func _step_cross(delta: float) -> void:
	_timer -= delta
	var at := _cross_point("player_side", -0.6)
	var to := at - _player.global_position
	to.y = 0.0
	var there := to.length() < 0.3
	# He follows: never closer than `follow` metres behind the driver.
	var lead := _driver.global_position - _player.global_position
	lead.y = 0.0
	var wait := _driver.is_walking() and lead.length() < float(Config.value("d18_cross", "follow"))
	_player.guide_direction = Vector3.ZERO if there or wait else to
	if _timer <= 0.0:  # held up by something: put them there
		_player.global_position = at + Vector3.UP * 0.1
		_driver.global_position = _cross_point("driver_side", 1.5) + Vector3.UP * 0.1
	if (there and not _driver.is_walking()) or _timer <= 0.0:
		_player.guide_direction = Vector3.ZERO
		_player.input_enabled = true
		step = Step.READY
		fight_ready.emit()


# --- Draft 10 Y2: the pending snap -------------------------------------------


## GET IN pressed (E or the button) while the snap is pending.
func try_get_in() -> void:
	if step == Step.SNAP_PENDING and player_near_auto():
		_board()


## True if the player is close enough to the auto to get in.
func player_near_auto() -> bool:
	var d := _player.global_position - _auto.global_position
	return Vector2(d.x, d.z).length() <= _board_range


## Where the player walks to before sitting down: beside the passenger side.
func _door_point() -> Vector3:
	return _boarding.beside_auto(Vector3(-1.4, 0.1, 0.3))


func _board() -> void:
	_player.guide_direction = Vector3.ZERO
	_player.input_enabled = true
	_boarding.get_in()
	_seated()


func _seated() -> void:
	pending_seated.emit()
	_begin_snap_run()  # (Draft 10 Y3 replaces this with the lane burst)


# --- Draft 10 Y3: the lane run into the fight yard ---------------------------


func _on_lane_arrived(yard_distance: float) -> void:
	in_yard = true
	fight_distance = yard_distance
	step = Step.DRIVER_OUT
	_timer = _driver_exit_delay


## Where the fight is centred: the road's centre line at fight_distance, on
## the main road or (after a lane run) in the fight yard.
func fight_point() -> Vector3:
	return _lane_run.yard_point(fight_distance) if in_yard else Track.point(fight_distance)


## The fight's road direction in the world (main road or fight yard).
func fight_forward() -> Vector3:
	return _lane_run.yard_forward() if in_yard else Track.point(1.0) - Track.point(0.0)


## Draft 10 Y3: the lane being used (-1 if none / the old snap run).
func lane_target() -> float:
	if _lane_run != null and (in_yard or _lane_run.phase != LaneRun.Phase.IDLE):
		return _lane_run.lane
	return -1.0


## Draft 10 Y4: the police route in the yard: from beyond the far-end gap
## along the yard road to just past the fight ([] when not in the yard).
func police_route() -> Array:
	if not in_yard:
		return []
	var lane_s := float(Config.value("yard", "police_side"))
	var from_d := float(Config.value("env_yard", "far_wall_at")) + float(Config.value("yard", "police_start_past_wall"))
	var to_d := fight_distance + float(Config.value("yard", "police_stop_ahead"))
	return [_lane_run.yard_point(from_d, lane_s), _lane_run.yard_point(to_d, lane_s)]

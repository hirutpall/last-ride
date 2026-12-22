class_name ShopSequence
extends Node
## The cigarette task at a shop (GDD "The shop sequence").
##
##  1. The auto has stopped at the shop (RideController calls start()).
##  2. The two-option wheel appears; the player picks one.
##  3. The player gets out and walks the fixed path to the counter.
##  4. At the counter CONFIRM appears. Rage and tokens change ONLY here
##     (Draft 2 values, from [shop]):
##       FOR YOU ................................ rage +10
##       FOR YOU while the driver option was locked rage +10
##       for You and Auto Driver ................ rage -5, tokens -5
##  5. The player walks back; GET IN appears next to the auto.
##  6. Getting in emits `finished`, and the ride continues.
## Until CONFIRM is pressed the driver waits and rage creeps up
## (+1 every 3 s in the data file). Every number comes from [shop].

## The player is back in the auto; the ride can continue.
signal finished(shop_index: int)
## Draft 6 Milestone 7: CONFIRM pressed (before the rage changes): the
## option bought, and whether FOR YOU was picked with the driver option locked.
signal bought(option: Option, while_locked: bool)

enum Option { FOR_YOU, WITH_DRIVER }
enum Step { IDLE, CHOOSING, TO_COUNTER, RETURNING }

@export var auto_path: NodePath
@export var player_path: NodePath
@export var road_path: NodePath
@export var hud_path: NodePath
@export var boarding_path: NodePath

var stops: D18Stops  # Draft 18 (main.gd sets it), else null
var step := Step.IDLE
var shop_index := -1
var chosen := Option.FOR_YOU
## True if FOR YOU was picked while the driver option was locked.
var chosen_while_locked := false
## Seconds waited since the last rage creep tick.
var waiting_time := 0.0

var _auto: AutoRickshaw
var _player: Player
var _road: Node3D
var _hud: Hud
var _boarding: Boarding

var _shop_positions: Array
var _walk_distance: float
var _offer_cost: float
var _offer_rage: float
var _for_you_rage: float
var _locked_rage: float
var _creep_amount: float
var _creep_interval: float
var _confirm_range: float
var _board_range: float


func _ready() -> void:
	_auto = get_node(auto_path)
	_player = get_node(player_path)
	_road = get_node(road_path)
	_hud = get_node(hud_path)
	_boarding = get_node(boarding_path)

	_shop_positions = Config.value("road", "shop_positions")
	_walk_distance = Config.value("road", "shop_walk_distance")
	_offer_cost = Config.value("shop", "offer_token_cost")
	_offer_rage = Config.value("shop", "offer_rage_change")
	_for_you_rage = Config.value("shop", "for_you_rage_change")
	_locked_rage = Config.value("shop", "locked_for_you_rage_change")
	_creep_amount = Config.value("shop", "wait_creep_amount")
	_creep_interval = Config.value("shop", "wait_creep_interval")
	_confirm_range = Config.value("shop", "confirm_range")
	_board_range = Config.value("shop", "board_range")


## Step 1-2: the auto has stopped at shop `index`; show the wheel.
func start(index: int) -> void:
	shop_index = index
	if _toilet():
		waiting_time = 0.0  # Draft 18: no choice, straight out
		_get_out()
		step = Step.TO_COUNTER
		return
	step = Step.CHOOSING
	waiting_time = 0.0
	_hud.show_shop_wheel(index + 1, _driver_option_unlocked(), int(_offer_cost))


## Step 3: an option was picked (wheel button or keys 1 / 2).
func choose(option: Option) -> void:
	if step != Step.CHOOSING:
		return
	var unlocked := _driver_option_unlocked()
	if option == Option.WITH_DRIVER and not unlocked:
		return  # greyed out
	chosen = option
	chosen_while_locked = option == Option.FOR_YOU and not unlocked
	_hud.hide_shop_wheel()
	_get_out()
	step = Step.TO_COUNTER
	_hud.show_message(D18Stops.word("walk_to", shop_index, "Walk to the shop counter"))


## The context button (CONFIRM / GET IN) or the E key.
func interact() -> void:
	match step:
		Step.TO_COUNTER:
			if _player_near_counter():
				_confirm()
		Step.RETURNING:
			if _player_near_auto():
				_get_in()


## Stops the task at once (e.g. the confrontation started while waiting).
func cancel() -> void:
	step = Step.IDLE
	_hud.hide_shop_wheel()
	_hud.set_interact("")


func _process(delta: float) -> void:
	if step == Step.IDLE:
		return

	# The driver waits, getting angrier, until CONFIRM is pressed.
	if (step == Step.CHOOSING or step == Step.TO_COUNTER) and not _toilet():
		waiting_time += delta
		while waiting_time >= _creep_interval and step != Step.IDLE:
			waiting_time -= _creep_interval
			Meters.rage.add(_creep_amount)  # may start the confrontation -> cancel()

	match step:
		Step.TO_COUNTER:
			_hud.set_interact(D18Stops.word("buttons", shop_index, Hud._d16s("counter_button", "CONFIRM")) if _player_near_counter() else "")
		Step.RETURNING:
			_hud.set_interact("GET IN" if _player_near_auto() else "")
		_:
			_hud.set_interact("")


# Step 4: apply the chosen option's effects.
func _confirm() -> void:
	step = Step.RETURNING  # set first: the rage change below may cancel the task
	if _toilet():
		stops.bought(shop_index)
		return
	bought.emit(chosen, chosen_while_locked)  # (Draft 6: the personality meter)
	match chosen:
		Option.WITH_DRIVER:
			Meters.tokens.add(-_offer_cost)
			Meters.rage.add(_offer_rage)
		Option.FOR_YOU:
			Meters.rage.add(_locked_rage if chosen_while_locked else _for_you_rage)
	if step == Step.RETURNING:
		if stops:
			stops.bought(shop_index)
			return
		_hud.show_message(Hud._d16s("bought_message", "Cigarettes bought. Walk back to the auto"))


func _get_out() -> void:
	# Step out on the auto's left side, facing the shop (the auto's left).
	_boarding.get_out(Vector3(-1.4, 0.1, 0.3), _auto.rotation.y + PI / 2.0)


# Step 6.
func _get_in() -> void:
	_boarding.get_in()
	if stops:
		stops.seated()
	step = Step.IDLE
	finished.emit(shop_index)


## Draft 18: this stop is the public toilet.
func _toilet() -> bool:
	return stops != null and shop_index == D18Stops.TOILET


func _driver_option_unlocked() -> bool:
	return Meters.tokens.value >= _offer_cost


func _counter_point() -> Vector3:
	# Front edge of the counter, matching RoadBuilder's shop layout.
	return Track.point(_shop_positions[shop_index], _road.parking_side() + _walk_distance)


func _player_near_counter() -> bool:
	return _flat_distance(_player.global_position, _counter_point()) <= _confirm_range


func _player_near_auto() -> bool:
	return _flat_distance(_player.global_position, _auto.global_position) <= _board_range


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))

class_name RideController
extends Node
## Runs the ride: stop zones, the STOP / FORCE STOP rules, pulling in at
## shops, and deciding when the confrontation starts.
##
## Rules (GDD "Rage, tokens and STOP"):
##  - STOP is active only inside a stop zone the auto hasn't stopped in yet.
##  - Pressing STOP first checks rage BEFORE any penalty: at the refusal line
##    (70) or more the driver refuses and FORCE STOP replaces STOP.
##  - The stop penalty (+20 / +30 / +40 for stop 1 / 2 / 3) is then added;
##    FORCE STOP adds a further +5.
##  - The 3rd STOP, or rage reaching 100 from any source, starts the
##    confrontation. Otherwise the auto pulls into the shop and stops.
##  - On the 3rd STOP the driver always "refuses" by heading for the fight,
##    so no refusal check or FORCE +5 there. This is what makes the GDD
##    worked examples come out exactly (e.g. 70 + 40 = 110).
## Stops are counted over the whole ride; a skipped zone doesn't count.

signal prompt_changed(prompt: Prompt)
signal message_shown(text: String)
signal stopped_at_shop(shop_index: int)
signal confrontation_triggered(reason: String)

enum Prompt { NONE, STOP, FORCE_STOP }
enum State { DRIVING, PULLING_IN, AT_SHOP, CONFRONTATION }

@export var auto_path: NodePath
@export var road_path: NodePath

var state := State.DRIVING
var prompt := Prompt.NONE
## Accepted or forced stops so far this ride.
var stop_count := 0
## Index of the stop zone the auto is in (-1 = none or already used).
var current_zone := -1
## Shop the auto is pulling into / stopped at (-1 = none).
var current_shop := -1

var _auto: AutoRickshaw
var _road: Node3D
var _zone_starts: Array
var _zone_ends: Array
var _shop_positions: Array
var _penalties: Array
var _force_extra: float
var _fight_stop_number: int
var _refusal_line: float
var _fight_threshold: float
var _used_zones := {}
var _refused_in_zone := false


func _ready() -> void:
	_auto = get_node(auto_path)
	_road = get_node(road_path)
	_zone_starts = Config.value("road", "stop_zone_starts")
	_zone_ends = Config.value("road", "stop_zone_ends")
	_shop_positions = Config.value("road", "shop_positions")
	_penalties = Config.value("stops", "penalties")
	_force_extra = Config.value("stops", "force_stop_extra")
	_fight_stop_number = Config.value("stops", "fight_on_stop_number")
	_refusal_line = Config.value("rage", "refusal_line")
	_fight_threshold = Config.value("rage", "fight_threshold")

	_auto.arrived.connect(_on_auto_arrived)
	Meters.rage.changed.connect(_on_rage_changed)


## Starts the ride from the beginning of the road.
func start_ride() -> void:
	_auto.drive_to(_auto.end_distance)


## The STOP / FORCE STOP button (touch) or Space key (Windows).
func press_stop() -> void:
	match prompt:
		Prompt.STOP:
			_request_stop()
		Prompt.FORCE_STOP:
			_accept_stop(_force_extra)


## Leaves the shop and drives on. The shop sequence (Milestone 5) calls this
## when the player is back in the auto.
func resume_ride() -> void:
	if state != State.AT_SHOP:
		return
	state = State.DRIVING
	current_shop = -1
	_auto.pull_out()


func _process(_delta: float) -> void:
	if state != State.DRIVING:
		return
	var zone := _zone_at(_auto.distance)
	if zone != current_zone:
		current_zone = zone
		_refused_in_zone = false
		if zone >= 0:
			message_shown.emit("SHOP %d AHEAD" % (zone + 1))
	_update_prompt()


func _request_stop() -> void:
	var stop_number := stop_count + 1
	var is_fight_stop := stop_number >= _fight_stop_number
	if not is_fight_stop and Meters.rage.value >= _refusal_line:
		_refused_in_zone = true
		message_shown.emit("DRIVER REFUSES TO STOP!  FORCE STOP?")
		_update_prompt()
		return
	_accept_stop(0.0)


func _accept_stop(extra_rage: float) -> void:
	stop_count += 1
	var penalty: float = _penalties[mini(stop_count, _penalties.size()) - 1]
	var zone := current_zone
	_used_zones[zone] = true
	current_zone = -1

	if stop_count >= _fight_stop_number:
		# Mark the fight first, so the rage jump below isn't reported as the cause.
		state = State.CONFRONTATION
		Meters.rage.add(penalty + extra_rage)
		_start_confrontation("STOP %d" % stop_count)
		return

	# Adding rage can itself start the confrontation (see _on_rage_changed).
	Meters.rage.add(penalty + extra_rage)
	if state == State.CONFRONTATION:
		return

	state = State.PULLING_IN
	current_shop = zone  # zone N leads to shop N
	_update_prompt()
	message_shown.emit("STOP %d: driver pulls in at shop %d  (rage +%d)" % [
		stop_count, zone + 1, int(penalty + extra_rage)])
	_auto.pull_over(_shop_positions[zone], _road.parking_side())


func _on_auto_arrived(_distance: float) -> void:
	if state == State.PULLING_IN:
		state = State.AT_SHOP
		stopped_at_shop.emit(current_shop)


func _on_rage_changed(new_value: float, _old_value: float) -> void:
	if new_value >= _fight_threshold and state != State.CONFRONTATION:
		_start_confrontation("rage reached %d" % int(new_value))


func _start_confrontation(reason: String) -> void:
	state = State.CONFRONTATION
	current_zone = -1
	_update_prompt()
	confrontation_triggered.emit(reason)


func _zone_at(d: float) -> int:
	for i in _zone_starts.size():
		if _used_zones.has(i):
			continue
		if d >= float(_zone_starts[i]) and d < float(_zone_ends[i]):
			return i
	return -1


func _update_prompt() -> void:
	var wanted := Prompt.NONE
	if state == State.DRIVING and current_zone >= 0:
		wanted = Prompt.FORCE_STOP if _refused_in_zone else Prompt.STOP
	if wanted != prompt:
		prompt = wanted
		prompt_changed.emit(prompt)

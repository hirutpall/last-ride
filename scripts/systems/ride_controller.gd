class_name RideController
extends Node
## Runs the ride: stop zones, the STOP / FORCE STOP rules, pulling in at
## shops, and deciding when the confrontation starts.
##
## Rules (Draft 2 GDD "Rage, tokens and STOP"):
##  - STOP is active only inside a stop zone the auto hasn't stopped in yet.
##  - Pressing STOP first checks rage BEFORE any penalty: at the refusal line
##    (70) or more the driver refuses and FORCE STOP replaces STOP. This
##    applies to every STOP, the 5th included (worked example 2: 75 → 105).
##  - The stop penalty (+5 / +10 / +15 / +20 / +25 for stops 1-5) is then
##    added; FORCE STOP adds a further +5.
##  - The 5th STOP, or rage reaching 100 from any source, starts the
##    confrontation (the snap, from Milestone 7). Otherwise the auto pulls
##    into the shop and stops. Before shop 1 is finished rage is capped at 99
##    (see Meters), so no fight can start there.
##  - Driving out of a zone without stopping (or after a refusal without
##    FORCE STOP) adds that zone's skip penalty (+15/+20/+25/+30/+35).
##  - Zone 5 always ends in the fight: a STOP there starts it, and so does
##    leaving it without stopping. So every ride reaches the fight by zone 5.
## Stops are counted over the whole ride; a skipped zone doesn't count as one.

signal prompt_changed(prompt: Prompt)
signal message_shown(text: String)
signal stopped_at_shop(shop_index: int)
signal confrontation_triggered(reason: String)
## Draft 6 Milestone 7: the player forced a stop the driver refused.
signal force_stopped
## Draft 18 ([d18_stops]): stop 5, the toilet: the auto pulls in by itself.
signal toilet_stop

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
var _skip_penalties: Array
var _last_zone_fights: bool
var _used_zones := {}
var _refused_in_zone := false
var _d18 := D18Stops.on()  # Draft 18: the wedding stops; no fight before stop 5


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
	_skip_penalties = Config.value("stops", "skip_penalties")
	_last_zone_fights = Config.value("stops", "last_zone_always_fights")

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
			force_stopped.emit()  # (Draft 6: the personality meter)
			_accept_stop(_force_extra)


## DEBUG: make the driver snap right now (ignores the rage cap and rules).
func force_snap() -> void:
	if state != State.CONFRONTATION:
		_start_confrontation("debug key")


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
	# Driving past shop 1 without stopping also ends the "capped at 99" stretch
	# (a shop-1 visit ends it when the player gets back in).
	if not _d18 and not Meters.first_shop_done and _auto.distance >= float(_shop_positions[0]):
		Meters.finish_first_shop()
	var zone := _zone_at(_auto.distance)
	if zone != current_zone:
		var left_zone := current_zone
		current_zone = zone
		_refused_in_zone = false
		if left_zone >= 0:
			_skip_zone(left_zone)  # drove out without stopping
			if state != State.DRIVING:
				return
		if _d18 and zone == D18Stops.TOILET:
			_pull_in_at_toilet(zone)
			return
		if zone >= 0:
			message_shown.emit(D18Stops.word("ahead", zone, "SHOP %d AHEAD" % (zone + 1)))
	_update_prompt()


## The auto left stop zone `zone` without stopping there.
func _skip_zone(zone: int) -> void:
	_used_zones[zone] = true
	var penalty: float = _skip_penalties[mini(zone, _skip_penalties.size() - 1)]
	if _is_last_zone(zone):
		state = State.CONFRONTATION  # first, so the rage jump isn't reported as the cause
		if _skip_rule():
			# Draft 15: no stop at the last shop and not snapped yet: the rage
			# fills to the fight line (exactly what is missing) and he snaps;
			# he rides on round the end-road turn to the yard
			# (ConfrontationSequence: LAST_SKIP_REASON).
			Meters.rage.add(maxf(_fight_threshold - Meters.rage.value, 0.0))
		else:
			Meters.rage.add(penalty)
		_start_confrontation(ConfrontationSequence.LAST_SKIP_REASON)
		return
	if _skip_rule():
		# Draft 15 ([skip_rule]): driving past shops 1-4 costs no rage.
		message_shown.emit(D18Stops.word("passed", zone, "NO STOP AT SHOP %d" % (zone + 1)))
		return
	message_shown.emit("NO STOP AT SHOP %d: driver annoyed%s" % [zone + 1, _rage_words(penalty)])
	Meters.rage.add(penalty)  # may start the confrontation (see _on_rage_changed)


## Draft 18: stop 5. No STOP button, no choice, no penalty: he always stops.
func _pull_in_at_toilet(zone: int) -> void:
	_used_zones[zone] = true
	current_zone = -1
	current_shop = zone
	state = State.PULLING_IN
	_update_prompt()
	toilet_stop.emit()
	_auto.pull_over(_shop_positions[zone], _road.parking_side())


## Draft 18: he is back from the toilet: the rage fills up and the driver
## snaps, then rides on round the end of the road to the yard.
func snap_after_toilet() -> void:
	if state == State.CONFRONTATION:
		return
	state = State.CONFRONTATION
	current_shop = -1
	Meters.rage.add(maxf(_fight_threshold - Meters.rage.value, 0.0))
	_start_confrontation(ConfrontationSequence.LAST_SKIP_REASON)


func _is_last_zone(zone: int) -> bool:
	return not _d18 and _last_zone_fights and zone == _zone_starts.size() - 1


func _request_stop() -> void:
	if Meters.rage.value >= _refusal_line:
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

	if (not _d18 and stop_count >= _fight_stop_number) or _is_last_zone(zone):
		# Mark the fight first, so the rage jump below isn't reported as the cause.
		state = State.CONFRONTATION
		Meters.rage.add(penalty + extra_rage)
		_start_confrontation("STOP %d" % stop_count if stop_count >= _fight_stop_number \
				else "STOP at the last shop")
		return

	# Adding rage can itself start the confrontation (see _on_rage_changed).
	Meters.rage.add(penalty + extra_rage)
	if state == State.CONFRONTATION:
		return

	state = State.PULLING_IN
	current_shop = zone  # zone N leads to shop N
	_update_prompt()
	message_shown.emit(D18Stops.word("pulls_in", zone, "STOP %d: driver pulls in at shop %d%s" % [
		stop_count, zone + 1, _rage_words(penalty + extra_rage)]))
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


## Draft 14 ([d14_hud] rage_glow): the "(rage +N)" part of a message, or
## nothing once the rage bar shows changes with its glow instead.
func _rage_words(amount: float) -> String:
	if Config.has_value("d14_hud", "rage_glow") and bool(Config.value("d14_hud", "rage_glow")):
		return ""
	return "  (rage +%d)" % int(amount)


## Draft 14 (the STOP timer, read only): where the stop zone the auto is in
## ends, or -1 if it is in none (or has used it).
func stop_zone_end() -> float:
	return float(_zone_ends[current_zone]) if current_zone >= 0 else -1.0


## Draft 15 ([skip_rule] enabled): only the last shop's skip matters (the
## snap); the others cost no rage. false = every skip adds skip_penalties.
func _skip_rule() -> bool:
	return Config.has_value("skip_rule", "enabled") and bool(Config.value("skip_rule", "enabled"))

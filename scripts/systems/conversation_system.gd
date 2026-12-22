class_name ConversationSystem
extends Node
## The driver's five conversations (Draft 2 GDD "Conversations").
##
## Where: conversation 1 starts at 100 m; conversations 2-5 start 120 m past
## shops 1-4 (370, 670, 970, 1270 m), whether or not the player stopped there.
## After a stop the auto pulls out from the shop's own spot, so this is the
## same as "120 m after getting back in".
## When a trigger point is reached, the conversation only starts if ALL of
## these are true, otherwise it is skipped (not delayed):
##   - the player and the driver are both in the auto,
##   - the auto is moving,
##   - the auto is not inside a stop zone,
##   - no snap is in progress and no fight is pending.
## A conversation: the bubble shows the driver's line and two replies in a
## shuffled order with a 5 s countdown ring. The player picks one, or when the
## time runs out one is picked at random (50/50) and applied the same way.
##   calm  "Okay Okay"  rage -3
##   snappy "Thu"       rage +15
## A fight that starts earlier removes the remaining conversations (cancel_all).
## Every number and line comes from [conversations] in the data file.

## A bubble appeared (audio: convo_start + driver_mumble, Milestone 7).
signal started(number: int)
## One of the last seconds of the countdown (audio: choice_tick).
signal ticked(seconds_left: int)
## A reply was applied (audio: reply_calm / reply_snappy / reply_timeout).
signal replied(reply: Reply, timed_out: bool, rage_change: float)

enum Reply { CALM, SNAPPY }
enum Step { IDLE, CHOOSING, RESULT }

@export var auto_path: NodePath
@export var ride_path: NodePath
@export var player_path: NodePath
@export var hud_path: NodePath

var step := Step.IDLE
## Number (1-5) of the conversation on screen, or 0.
var current := 0
## Seconds left to choose.
var time_left := 0.0
## True if the calm reply is on the left this time.
var calm_on_left := true
## Conversation number -> distance (m) where it is due to start.
var pending := {}
## Numbers already shown, and numbers skipped (debug readout / tests).
var done: Array[int] = []
var skipped: Array[int] = []
## Random numbers for shuffling and the timeout pick (tests can seed it).
var rng := RandomNumberGenerator.new()

var _auto: AutoRickshaw
var _ride: RideController
var _player: Player
var _hud: Hud
var _count: int
var _after_shop: float
var _choice_time: float
var _tick_last: int
var _result_time: float
var _calm_change: float
var _snappy_change: float
var _zone_starts: Array
var _zone_ends: Array
var _result_left := 0.0
var _disabled := false


func _ready() -> void:
	_auto = get_node(auto_path)
	_ride = get_node(ride_path)
	_player = get_node(player_path)
	_hud = get_node(hud_path)
	_count = Config.value("conversations", "count")
	_after_shop = Config.value("conversations", "after_shop")
	_choice_time = Config.value("conversations", "choice_time")
	_tick_last = Config.value("conversations", "tick_last_seconds")
	_result_time = Config.value("conversations", "result_time")
	_calm_change = Config.value("conversations", "calm_rage_change")
	_snappy_change = Config.value("conversations", "snappy_rage_change")
	_zone_starts = Config.value("road", "stop_zone_starts")
	_zone_ends = Config.value("road", "stop_zone_ends")
	rng.randomize()
	pending[1] = float(Config.value("conversations", "first_at"))
	var shops: Array = Config.value("road", "shop_positions")
	for number in range(2, _count + 1):  # shop 1 -> conversation 2, ... shop 4 -> 5
		pending[number] = float(shops[number - 2]) + _after_shop


## Reply button / key: side 0 = left, 1 = right.
func choose_side(side: int) -> void:
	if step != Step.CHOOSING:
		return
	var calm := (side == 0) == calm_on_left
	_apply(Reply.CALM if calm else Reply.SNAPPY, false)


## DEBUG: start the next conversation now, wherever the auto is (still only
## while both are in the auto and no fight is coming).
func force_next() -> void:
	if step != Step.IDLE or _disabled or not _both_in_auto():
		return
	for number in range(1, _count + 1):
		if not done.has(number) and not skipped.has(number):
			pending.erase(number)
			_start(number)
			return


## The snap / fight started: close any open conversation and drop the rest.
func cancel_all() -> void:
	_disabled = true
	pending.clear()
	if step != Step.IDLE:
		step = Step.IDLE
		_hud.hide_conversation()


func _process(delta: float) -> void:
	match step:
		Step.IDLE:
			_check_triggers()
		Step.CHOOSING:
			var before := ceili(time_left)
			time_left -= delta
			var now := ceili(maxf(time_left, 0.0))
			if now < before and now >= 1 and now <= _tick_last:
				ticked.emit(now)
			if time_left <= 0.0:
				_apply(Reply.CALM if rng.randf() < 0.5 else Reply.SNAPPY, true)
			else:
				_hud.set_conversation_time(time_left, _choice_time)
		Step.RESULT:
			_result_left -= delta
			if _result_left <= 0.0:
				step = Step.IDLE
				current = 0
				_hud.hide_conversation()


func _check_triggers() -> void:
	if _disabled:
		return
	for number: int in pending.keys():
		if _auto.distance < pending[number]:
			continue
		pending.erase(number)
		if _can_start():
			_start(number)
		else:
			skipped.append(number)
		return  # at most one per frame


func _can_start() -> bool:
	return _both_in_auto() \
			and _ride.state == RideController.State.DRIVING \
			and _auto.current_speed > 0.0 \
			and not _in_stop_zone(_auto.distance)


func _both_in_auto() -> bool:
	# The driver only leaves the auto for the fight (state CONFRONTATION).
	return not _player.active and _ride.state != RideController.State.CONFRONTATION


func _in_stop_zone(d: float) -> bool:
	for i in _zone_starts.size():
		if d >= float(_zone_starts[i]) and d < float(_zone_ends[i]):
			return true
	return false


func _start(number: int) -> void:
	current = number
	done.append(number)
	step = Step.CHOOSING
	time_left = _choice_time
	calm_on_left = rng.randf() < 0.5  # shuffled every time
	_hud.show_conversation(number, _talk("driver_line"),
			_reply_text(Reply.CALM if calm_on_left else Reply.SNAPPY),
			_reply_text(Reply.SNAPPY if calm_on_left else Reply.CALM),
			calm_on_left)
	_hud.set_conversation_time(time_left, _choice_time)
	started.emit(number)


func _apply(reply: Reply, timed_out: bool) -> void:
	var change := _calm_change if reply == Reply.CALM else _snappy_change
	step = Step.RESULT  # set first: the rage change may start the snap (cancel_all)
	_result_left = _result_time
	var left_was_picked := (reply == Reply.CALM) == calm_on_left
	_hud.show_conversation_result(left_was_picked, _reply_text(reply), change, timed_out)
	_hud.show_conversation_answer(_answer_text(reply))  # (designer change 2026-12-20)
	replied.emit(reply, timed_out, change)
	Meters.rage.add(change)


func _reply_text(reply: Reply) -> String:
	return _talk("calm_text" if reply == Reply.CALM else "snappy_text")


## The driver's answer to the reply ([conversations] calm_answer / snappy_answer);
## empty if the data file has none.
func _answer_text(reply: Reply) -> String:
	var key := "calm_answer" if reply == Reply.CALM else "snappy_answer"
	return _talk(key)


## Draft 17 ([d17_talks]): a conversation's own line, replies or answers.
## talks: {"<number>": {key: text}} replaces [conversations] key for that
## conversation; anything not given there (or the section off) is the usual.
func _talk(key: String) -> String:
	if Config.has_value("d18_talks", "enabled") and bool(Config.value("d18_talks", "enabled")):  # Draft 18 M3
		var talks18: Dictionary = Config.value("d18_talks", "talks")
		var own18: Dictionary = talks18.get(str(current), {})
		if own18.has(key + "_no_flowers") and not D18Story.flowers:
			return str(own18[key + "_no_flowers"])
		if own18.has(key):
			return str(own18[key])
	if Config.has_value("d17_talks", "enabled") and bool(Config.value("d17_talks", "enabled")):
		var talks: Dictionary = Config.value("d17_talks", "talks")
		var own: Dictionary = talks.get(str(current), {})
		if own.has(key):
			return str(own[key])
	return str(Config.value("conversations", key)) if Config.has_value("conversations", key) else ""

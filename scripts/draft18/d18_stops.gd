class_name D18Stops
extends Node
## Draft 18 M2: the five stops of the wedding ride ([d18_stops] in
## data/draft4.cfg): 1 clothes store (navy suit), 2 flower store (flowers),
## 3 wine shop (bag), 4 cigarette shop, 5 public toilet (by itself, always).
## Hangs under Main (main.gd _ready). RideController, ShopSequence, Hud and
## ConversationSystem ask the static functions here for their words and rules;
## this node does what happens at the counter: the dark transition, the suit,
## the flowers and the bag (in his hand while he walks back, on the auto's
## seat afterwards).

const TOILET := 4

var main: Node
var box: D18Box
var _held: D18Props
var _seat: Array[D18Props] = []
var _black: ColorRect
var _toilet_message := false
var changing := false  # he is in the clothes store / a seller speaks to him (tests read it)


static func on() -> bool:
	return Config.has_value("d18_stops", "enabled") and bool(Config.value("d18_stops", "enabled"))


static func c(key: String) -> Variant:
	return Config.value("d18_stops", key)


## A stop's own word from the list `key`, or `old` when Draft 18 is off.
static func word(key: String, index: int, old: String) -> String:
	if not on() or index < 0:
		return old
	var list: Array = c(key)
	return str(list[index]) if index < list.size() else old


func setup(m: Node) -> void:
	main = m
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_black)
	box = D18Box.new()
	add_child(box)
	main.ride.toilet_stop.connect(_on_toilet_stop)


## Stop 5: the message stays until he has used the toilet.
func _on_toilet_stop() -> void:
	_toilet_message = true
	main.hud.show_message(str(c("toilet_message")), INF)
	box.say(str(c("player_name")), str(c("toilet_line")), float(c("toilet_line_time")))


## What he gets at the counter of stop `index` (ShopSequence._confirm).
func bought(index: int) -> void:
	match index:
		0:
			var wear := func() -> void:
				D18Story.suit = true
				D18Suit.dress_ride(main)
			var shop := get_tree().get_first_node_in_group("d18_suit_shop") as D18SuitShop
			if shop:  # he walks in, changes and comes out
				changing = true
				await shop.change(main, wear)
				changing = false
			else:
				await _dark(wear, "door_slam")
			_say_bought(index)
		1:
			D18Story.flowers = true
			var stall := get_tree().get_first_node_in_group("d26_mallige") as D26Mallige
			if stall:  # Draft 26: the seller holds the bouquet out to him
				changing = true
				await stall.sell(main)
				changing = false
			_carry(D18Props.bouquet(), "r_wrist", c("flowers_hold"))
			_say_bought(index)
		2:
			D18Story.drinks = true
			var bar := get_tree().get_first_node_in_group("d26_cheers") as D26Cheers
			if bar:  # Draft 26: the sleepy seller pushes the bag over the counter
				changing = true
				await bar.sell(main)
				changing = false
			var at: Vector3 = c("bag_hold")
			if D26Cheers.on():  # Draft 26: held round its middle: the bottle's neck shows
				at += Config.value("d26_cheers", "hold_shift")
			_carry(D18Props.bag(), "l_wrist", at)
			_say_bought(index)
		3:
			var kiosk := get_tree().get_first_node_in_group("d26_raju") as D26Raju
			if kiosk:  # Draft 26: Raju holds the packet out to him
				changing = true
				await kiosk.sell(main)
				changing = false
			_say_bought(index)
		TOILET:
			var block := get_tree().get_first_node_in_group("d26_toilet") as D26Toilet
			if block:  # Draft 26: he runs in, the door shuts, he comes out
				_toilet_message = false
				changing = true
				await block.use(main)
				changing = false
			else:
				await _dark(func() -> void:
					_toilet_message = false
					main.hud.show_message(""), "door_slam")
			_say_bought(index)
		_:
			_say_bought(index)


func _say_bought(index: int) -> void:
	main.hud.show_message(word("bought_messages", index, ""))


## Fades to black, does `what` (with a door sound), and back. No walking.
func _dark(what: Callable, cue: String) -> void:
	main.player.input_enabled = false
	var t := create_tween()
	t.tween_property(_black, "color:a", 1.0, float(c("dark_fade")))
	t.tween_callback(AudioCues.play.bind(cue))
	t.tween_callback(what)
	t.tween_interval(float(c("dark_hold")))
	t.tween_property(_black, "color:a", 0.0, float(c("dark_fade")))
	await t.finished
	main.player.input_enabled = true


func _carry(p: D18Props, joint: String, offset: Vector3) -> void:
	_held = p
	add_child(p)
	p.hold(main.player.find_child("Humanoid", true, false), joint, offset)


## He is back in the auto: what he carried goes on the seat beside him.
func seated() -> void:
	if _held == null:
		return
	var is_bag := _held.is_bag
	_held.queue_free()
	_held = null
	var p := D18Props.bag() if is_bag else D18Props.bouquet()
	main.auto.add_child(p)
	p.position = c("bag_seat") if is_bag else c("flowers_seat")
	if is_bag and D26Cheers.on():  # Draft 26: the paper bag stands on the seat
		p.position += Config.value("d26_cheers", "seat_shift")
	if not is_bag:
		p.rotation = Vector3(-1.2, 0.5, 0.0)
		if D26Mallige.on():  # Draft 26: the new bouquet is bigger: clear of his arm
			p.position += Config.value("d26_mallige", "seat_shift")
	_seat.append(p)


## The flowers leave the seat (he takes them along to the fight).
func clear_seat() -> void:
	for p in _seat:
		if is_instance_valid(p):
			p.queue_free()
	_seat.clear()

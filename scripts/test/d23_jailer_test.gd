extends Node3D
## Draft 23: event 1 alone, without the palace. Open scenes/test/jailer.tscn, press F6.
## 1 .. 9 = begin at step 1 .. 9, 0 and - = the standoff and what comes after, R = again from the start.

const KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS]
const STEPS := ["walk", "snatch", "table", "wallrun", "gallery", "slide", "leap", "swing", "hook", "standoff", "after"]

var event: D23Jailer


func _ready() -> void:
	event = D23Jailer.new()
	add_child(event)
	await event.prepare()
	event.play_from()
	event.over.connect(func() -> void: event.say("", str(Config.value("d23_event1", "test_over")), 600.0))


func _unhandled_key_input(e: InputEvent) -> void:
	if event == null or event.beats.is_empty() or not e.pressed or e.is_echo():
		return
	if e.physical_keycode == KEY_R:
		D22Swap.again(get_tree())
	var i := KEYS.find(e.physical_keycode)
	if i >= 0:
		event._again()
		AudioCues.stop_all()
		event.play_from(STEPS[i])

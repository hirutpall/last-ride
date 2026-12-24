extends Node3D
## Draft 23: event 2 alone, without the palace. Open scenes/test/escape.tscn, press F6.
## 1 .. 9 = begin at one of the steps in STEPS, 0 = the crane, - = the glass roof: slide, jump, shoot in the air, = the hallway with the RPG, R = again from the start.

const KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL]
const STEPS := ["found", "smash", "stop", "dine", "taken", "strange", "dodge", "shaft", "roof", "crane", "slide", "rpg"]

var event: D23Escape


func _ready() -> void:
	event = D23Escape.new()
	add_child(event)
	await event.prepare()
	event.play_from()
	event.over.connect(func() -> void: event.say("", str(Config.value("d23_event2", "test_over")), 600.0))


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

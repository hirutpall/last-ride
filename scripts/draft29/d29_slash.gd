class_name D29Slash
extends Node
## Draft 29.1: the KATANA button in Gauhati (F, or the round button where the red attack button is on the island). There are no
## enemies here, so D28Katana slashes the air. On the island and in the palace the button belongs to D22Take.

var watch: D29Watch
var button: TouchButton


func begin(w: D29Watch) -> void:
	watch = w
	button = w.walk._button(D28Katana.s("text"), 170.0, Config.value("d28_katana", "button_colour"), Vector2(-232, -462), press)
	button.visible = false


func press() -> void:
	if D33Campus.at(watch.walk.at):      # Draft 33
		return
	if watch.walk.ui and watch.walk.ui.visible and watch.katana and watch.katana.takes_over():
		watch.katana.slash()


func _process(_delta: float) -> void:
	if button and watch.katana:
		button.visible = not D33Campus.at(watch.walk.at) and watch.katana.takes_over() and not (watch.jet and watch.jet.on()) and watch.garage.driving == null


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and not get_tree().paused and (e as InputEventKey).physical_keycode == KEY_F and not (watch.jet and watch.jet.on()) and watch.garage.driving == null:
		press()

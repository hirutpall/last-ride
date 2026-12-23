extends Node3D
## Draft 22, step 0: the finished room by itself. Open scenes/test/palace_room.tscn, press F6.
##   W A S D sneak   Shift sprint   drag the mouse on the right half: look   F take down   R again

var game: D22Stealth


func _ready() -> void:
	D18Story.suit = true
	game = D22Stealth.new()
	add_child(game)
	game.begin()
	var l := Label.new()
	l.position = Vector2(44, 100)
	l.add_theme_font_size_override("font_size", 20)
	game._ui.add_child(l)
	while true:
		await get_tree().create_timer(0.5).timeout
		l.text = "%d fps   R again" % Engine.get_frames_per_second()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_R:
		get_tree().reload_current_scene()

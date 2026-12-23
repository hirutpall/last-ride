extends Node3D
## Draft 21: the hangar by itself. Open scenes/test/hangar.tscn, press F6.
##   W A S D sneak   Space run   F tap / take down / open   Q throw a bolt
## Only for testing:   N  the next step (as SKIP AREA)   R  from the start

var hangar: D21Hangar


func _ready() -> void:
	D18Story.suit = true
	var info := Label.new()
	info.position = Vector2(44, 100)
	info.add_theme_font_size_override("font_size", 22)
	info.name = "Info"
	var layer := CanvasLayer.new()
	layer.layer = 39
	add_child(layer)
	layer.add_child(info)
	hangar = D21Hangar.new()
	add_child(hangar)
	hangar.finished.connect(func() -> void: hangar._text("TO BE CONTINUED", 120, Color(1, 0.82, 0.2)).offset_top = 380)
	hangar.begin()
	while true:
		await get_tree().create_timer(0.5).timeout
		info.text = "N next step   R again   %d fps" % Engine.get_frames_per_second()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo:
		match event.keycode:
			KEY_N:
				hangar.skip()
			KEY_R:
				if hangar.stage != "caught":
					get_tree().reload_current_scene()

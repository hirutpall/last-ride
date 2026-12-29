extends "../checks/check.gd"
## Draft 42: the rage bar in the ride (v42_rage_0, 1) and the boxes of the tutorial (v42_hint_0 to 3). Run with -w.
func _go() -> void:
	skip_the_start()
	change_scene_to_file("res://scenes/main.tscn")
	await until(func() -> bool: return current_scene and current_scene.get("ride") and current_scene.ride._auto, 20.0)
	await secs(1.0)
	var meters := root.get_node("Meters")
	for v: float in [35.0, 80.0]:
		meters.rage.set_value(v, true)
		await secs(0.9)
		await _shot("rage_%d" % int(v > 50.0), 0.45)
	var layer := CanvasLayer.new()
	layer.layer = 90
	root.add_child(layer)
	var l := Label.new()
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = 300.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 34)
	layer.add_child(l)
	root.get_node("AudioCues").hints(l)
	l.text = "Hold ATTACK near a wall to run up it"
	for t: float in [0.12, 0.45, 0.6]:
		await secs(t)
		await _shot("hint_%d" % int(t * 10.0), 1.0)
	quit()

func _shot(n: String, part: float) -> void:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	if part < 1.0:
		im = im.get_region(Rect2i(0, 0, int(im.get_width() * part), int(im.get_height() * part)))
	im.save_jpg("res://.godot/quick_test/pictures/v42_%s.jpg" % n, 0.92)
	print("TK  picture ", n)

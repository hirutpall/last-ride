extends "res://tests/checks/check.gd"
## Pictures of the lamps (-w): the street of the ride, or with the word palace the palace, gauhati the city. [d37_light] cones
func _go() -> void:
	skip_the_start()
	load("res://scripts/draft27/d27_graphics.gd").preset("HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("high")
	var words := OS.get_cmdline_user_args()
	var name_ := "palace" if "palace" in words else "gauhati" if "gauhati" in words else "main"
	change_scene_to_file("res://scenes/%s.tscn" % name_)
	await secs(3.0)
	if name_ == "main":
		var l: Node = null
		for n in root.find_children("*", "", true, false):
			if n.get_script() and n.get_script().get_global_name() == "D18StreetLights":
				l = n
		if l:
			var c := Camera3D.new()
			current_scene.add_child(c)
			var k: int = l._points.size() / 3
			c.position = l._points[k] + Vector3.UP * 3.0
			c.look_at(l._points[k] + l._dirs[k] * 20.0 + Vector3.UP * 2.0)
			c.make_current()
			current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		await until(func() -> bool: return current_scene and current_scene.get("ready_"), 60.0)
	await secs(1.0)
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.resize(1280, 720)
	im.save_jpg("res://.godot/quick_test/pictures/lamps_%s.jpg" % name_, 0.9)
	done(true, name_)

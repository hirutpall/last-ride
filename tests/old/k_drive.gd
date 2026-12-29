extends "res://tests/checks/check.gd"
## A picture of the street lamps on the road of the supercar drive (-w). [d18_street_lights], [d37_light] cones
func _go() -> void:
	skip_the_start()
	load("res://scripts/draft18/d18_street_lights.gd").set_level("high")
	var d: Node3D = load("res://scripts/draft18/d18_drive.gd").new()
	root.add_child(d)
	if not d.is_built and d.has_method("build"):
		d.build()
	if not await until(func() -> bool: return d.is_built, 45.0):
		done(false, "the road was not built")
		return
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.02, 0.03, 0.07)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.2, 0.25, 0.4)
	root.add_child(e)
	var c := Camera3D.new()
	root.add_child(c)
	var k: int = d._points.size() / 4
	c.position = d._points[k] + Vector3.UP * 5.0
	c.look_at(d._points[k + 8] + Vector3.UP)
	c.make_current()
	d.lights.follow(k * d.STEP)
	await secs(1.0)
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.resize(1280, 720)
	im.save_jpg("res://.godot/quick_test/pictures/lamps_drive.jpg", 0.9)
	done(true, "picture")

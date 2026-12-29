extends "base.gd"
# the Bengaluru autos: the ride's driver, still figures of the traffic, the reckless driver
func _initialize(): go()
func go():
	await process_frame; await process_frame
	load("res://scripts/draft28/d28_checkpoint.gd").file = "user://checkpoint_test_f%d.cfg" % OS.get_process_id()
	await boot("res://scenes/main.tscn")
	var s = current_scene; await secs(1.0)
	for n in root.find_children("*", "CanvasLayer", true, false): n.visible = false
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 42; cam.near = .03; cam.make_current()
	var auto = s.auto; print("T28 auto ", auto, " process ", auto.is_processing())
	var rig = auto.get_node_or_null("DriverSeat/DriverPlaceholder/Humanoid"); print("T28 driver ", rig, " clip ", rig.current(), " bar ", rig.skeleton.get_node_or_null("BarHands"))
	var show := func(tag: String, base: Transform3D):
		for v in [["f", Vector3(-.75, 1.75, -2.1), Vector3(0, 1.2, -.7)], ["s", Vector3(1.9, 1.6, -.9), Vector3(0, 1.2, -.7)], ["b", Vector3(-1.15, 1.65, -.1), Vector3(0, 1.2, -.9)]]:
			cam.global_position = base * v[1]; cam.look_at(base * v[2]); cam.make_current(); await real(4); await pic("r_%s_%s" % [tag, v[0]])
	auto.set_process(false); await show.call("driver", auto.global_transform)
	print("T28 gap ", rig.skeleton.get_node("BarHands").gap, " lean ", rad_to_deg(rig.skeleton.get_node("BarHands").leans))
	var T = load("res://scripts/draft27/d27_traffic.gd"); var spot: Transform3D = auto.global_transform.translated(Vector3(0, 20, 0))
	for i in 3:
		var m = T.make("auto", Color.WHITE); var d = T.sitter("drive", i); s.add_child(m); m.add_child(d); m.global_transform = spot.translated(Vector3(i * 6, 0, 0)); await real(3); await show.call("still%d" % i, m.global_transform)
	var j := MeshInstance3D.new(); j.mesh = T.jam_mesh("scooter"); s.add_child(j); j.global_transform = spot.translated(Vector3(30, 0, 0)); await real(3); await show.call("jam", j.global_transform)
	var rk = null
	for n in root.find_children("*", "", true, false):
		if n.get_script() and str(n.get_script().resource_path).ends_with("d19_reckless.gd"): rk = n
	if rk and rk._driver:
		auto.set_process(true); auto.driving = true; var ok := false
		for t in 40:
			auto.distance = 60.0 + t * 12.0; auto._place(); ok = rk.begin(false)
			if ok: break
		await real(20); rk.set_process(false); await real(3); await show.call("reck", rk._tilt.global_transform)
		print("T28 reckless begun ", ok, " clip ", rk._driver.current(), " gap ", rk._driver.skeleton.get_node("BarHands").gap)
	else: print("T28 no reckless ", rk)
	for q in ["checkpoint", "finishers", "tokens", "techniques", "island"]:
		var p := ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, OS.get_process_id()])
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	quit()

extends "base.gd"
# Player 1 on the cycle rickshaw, and one in the traffic with its driver
func _initialize(): go()
func go():
	await process_frame; await process_frame
	load("res://scripts/draft29/d29_save.gd").file = "user://gauhati_test_f%d.cfg" % OS.get_process_id()
	await boot("res://scenes/gauhati.tscn")
	var s = current_scene; var w = s.walk; var g = s.garage; w.keyboard = false
	var c = null; var n := 0
	for x in g.cars:
		if x.kind == "cycle": n += 1; c = x if c == null else c
	print("T28 cycles parked ", n, " in the traffic ", g.town.filter(func(x): return x.kind == "cycle").size(), " of ", g.town.size())
	w.put(c.global_transform * Vector3(1.5, 0.1, 0), 0.0); await s.city.near_now(w.at); g.ride(c); await secs(1.5)
	var cam := Camera3D.new(); s.add_child(cam); cam.fov = 45; cam.make_current(); w.ui.visible = false
	for k in 2:
		cam.global_position = c.global_transform * [Vector3(-2.6, 1.7, -2.4), Vector3(2.4, 1.6, -1.6)][k]; cam.look_at(c.global_position + Vector3.UP * 0.9)
		await secs(0.2); await pic("cyc%d" % k)
	for x in g.town:
		if x.kind == "cycle":
			w.put(x.global_position + Vector3(4, 0.2, 0), 0.0); await secs(0.5)
			cam.global_position = x.global_transform * Vector3(-2.6, 1.7, -2.6); cam.look_at(x.global_position + Vector3.UP * 0.9); await process_frame; await process_frame
			cam.global_position = x.global_transform * Vector3(-2.6, 1.7, -2.6); cam.look_at(x.global_position + Vector3.UP * 0.9); await pic("cyc2"); break
	DirAccess.remove_absolute(ProjectSettings.globalize_path(load("res://scripts/draft29/d29_save.gd").file))
	quit()

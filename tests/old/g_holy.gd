extends "base.gd"
# runs and jumps at temple, shrine and mosque from 12 sides: how near to the middle, how high does he get
func _initialize(): go()
func go():
	await process_frame; await process_frame
	load("res://scripts/draft29/d29_save.gd").file = "user://gauhati_test_f%d.cfg" % OS.get_process_id()
	await boot("res://scenes/gauhati.tscn")
	var s = current_scene; var w = s.walk; w.keyboard = false
	var Plan = load("res://scripts/draft29/d29_plan.gd")
	for n in ["temple", "shrine", "mosque"]:
		var site = Plan.site(n); var m := Vector3(site["c"][0], 0, site["c"][1])
		var nearest := 99.0; var high := 0.0; var side := -1
		for k in 8:
			var from := m + Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)) * 17 + Vector3.UP * 0.1
			if not w._fits(from): continue
			w.put(from, 0.0)
			for i in 330:
				var d: Vector3 = (m - w.at) * Vector3(1, 0, 1)
				w.yaw = atan2(-d.x, -d.z); w.stick = Vector2(0, -1); w.running = true; w.run_on = true
				await physics_frame
				if d.length() < 13.0 and w.at.y > high: high = w.at.y; side = k
				nearest = minf(nearest, d.length())
		print("T28 %s: nearest to the middle %.1f m, highest %.1f (side %d)" % [n, nearest, high, side])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(load("res://scripts/draft29/d29_save.gd").file))
	quit()

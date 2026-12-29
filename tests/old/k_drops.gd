extends "base.gd"
# the near drops: picture, and GPU/CPU time of a frame without and with them; LOW has none
func _initialize(): go()
func go():
	await process_frame; await process_frame
	var me := OS.get_process_id()
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	await boot("res://scenes/gauhati.tscn")
	var s = current_scene; var w = s.walk; w.keyboard = false
	var r = load("res://scripts/world/env_rain.gd").streaks(); r.amount = 1300; s.add_child(r); r.emitting = true; r.amount_ratio = 1.0
	r.global_position = w.cam.global_position
	var d = r.get_node("NearDrops"); var vp := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	await real(2.0)
	print("T28 level low? ", load("res://scripts/draft19/d19_detail.gd").low(), " visible ", d.visible, " size ", root.size)
	await pic("drops")
	for turn in 3:
		for on in [false, true]:
			d.set_process(on); d.visible = on; d.emitting = on
			await real(0.8); var g := 0.0; var n := 0; var t := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t < 3000: await process_frame; g += RenderingServer.viewport_get_measured_render_time_gpu(vp); n += 1
			print("T28 drops %s: %.2f ms a frame (gpu %.2f ms)" % [on, 3000.0 / n, g / n])
	load("res://scripts/draft18/d18_street_lights.gd").set("_level", "low")
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()

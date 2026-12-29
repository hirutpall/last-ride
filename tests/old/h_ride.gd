extends SceneTree
func _initialize() -> void:
	await process_frame; load("res://scripts/draft18/d18_age.gd")._known = "adult"; load("res://scripts/draft16/d16_location_menu.gd").shown = true; load("res://scripts/draft16/d16_intro.gd").played = true
	for q in [["17/d17_finisher_bag", "finishers"], ["22/d22_tokens", "tokens"], ["22/d22_first", "techniques"], ["24/d24_save", "island"], ["28/d28_checkpoint", "checkpoint"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], OS.get_process_id()]
	var C = root.get_node("Config"); C.override("tutorial", "enabled", false); C.override("d28_checkpoint", "enabled", false); var A = root.get_node("AudioCues")
	change_scene_to_file("res://scenes/main.tscn"); await create_timer(3.0).timeout
	var m = current_scene; m.ride.start_ride(); await create_timer(2.0).timeout; m.ride.force_snap(); var low := 0.0; var on := false; var bus := AudioServer.get_bus_index("SFX")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 25000 and (m.d4 == null or Time.get_ticks_msec() - t0 < 12000):
		await physics_frame; low = minf(low, AudioServer.get_bus_volume_db(bus)); on = on or A.is_playing("snap_scream")
	print("T28 the driver screamed ", on, " others down to %.0f dB, now %.1f" % [low, AudioServer.get_bus_volume_db(bus)], " fight ", m.d4 != null)
	if m.d4:
		var f = m.d4.fight; f.player.max_health = 1e6; f.player.set_health(1e6)
		for d in f.drivers: d.knock_down(6.0, 1.0)
		await create_timer(5.5).timeout
		var g = root.find_children("Groans", "Node", true, false); print("T28 yard groans ", g[0].played if g.size() else "none", " drivers ", f.drivers.size(), " steps ", load("res://scripts/draft34/d34_steps.gd").played)
	quit()

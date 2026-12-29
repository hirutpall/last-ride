extends SceneTree
func _initialize() -> void:
	await process_frame; load("res://scripts/draft18/d18_age.gd")._known = "adult"; load("res://scripts/draft16/d16_location_menu.gd").shown = true; load("res://scripts/draft16/d16_intro.gd").played = true
	for q in [["17/d17_finisher_bag", "finishers"], ["22/d22_tokens", "tokens"], ["22/d22_first", "techniques"], ["24/d24_save", "island"], ["28/d28_checkpoint", "checkpoint"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], OS.get_process_id()]
	var C = root.get_node("Config"); C.override("tutorial", "enabled", false); C.override("d28_checkpoint", "enabled", false)
	change_scene_to_file("res://scenes/main.tscn"); await create_timer(3.0).timeout
	var m = current_scene; m.ride.start_ride(); await create_timer(2.0).timeout; m.ride.force_snap()
	var t0 := Time.get_ticks_msec()
	while m.d4 == null and Time.get_ticks_msec() - t0 < 30000: await process_frame
	await create_timer(3.0).timeout
	t0 = Time.get_ticks_msec()
	while m.d4.fight.player.locked and Time.get_ticks_msec() - t0 < 25000: await process_frame
	var au = root.find_children("*", "Node", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("d4_audio.gd"))
	var D = load("res://scripts/draft34/d34_steps.gd"); var f = m.d4.fight; print("T28 audio nodes ", au.size(), " ground says ", au[0]._ground_at(f.player.global_position), " in the yard ", m.confrontation.in_yard)
	var p = f.player; p.keyboard_enabled = false
	var d4d := Vector2.ZERO
	for i in 420:
		p.locked = false; p.set_physics_process(true); p.stick = Vector2(0, 1); await physics_frame
		if i % 60 == 0: print("T28 at ", p.global_position.snapped(Vector3.ONE * .01), " v ", p.velocity.length(), " clip ", p.rig.current(), " scale ", Engine.time_scale, " drivers ", f.drivers.map(func(d): return snappedf(d.global_position.distance_to(p.global_position), .1)), " steps ", D.played)
	p.stick = Vector2.ZERO; print("T28 player state ", p.state, " locked ", p.locked, " at ", p.global_position)
	print("T28 steps in this fight ", D.played, " feet ", au[0]._feet.count if au[0]._feet else "none"); quit()

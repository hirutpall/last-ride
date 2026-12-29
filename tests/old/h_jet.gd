extends "base.gd"
func _initialize() -> void:
	await process_frame; await process_frame
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], OS.get_process_id()]
	await boot("res://scenes/island.tscn")
	var A = root.get_node("AudioCues"); var s = current_scene; var w = s.walk; var j = s.jet; s.watch.blind = true; w.keyboard = false
	w.put(Vector3(132, 0, -7), PI / 2); await secs(0.4); A.heard.clear()
	print("T28 try ", s.robotics.try_it("pack")); await secs(.6); j.press(); j.hold_up = true; await secs(1.5); j.hold_up = false
	print("T28 up %.1f m, loop on %s, heard %s" % [w.at.y, A.is_playing("jet_loop"), A.heard]); j.stick = Vector2(0, -1); await secs(1.0); j.stick = Vector2.ZERO; j.land()
	for i in 30: await secs(.5); if j.state == 0: break
	await secs(.5); print("T28 down: state %s height %.1f loop on %s, heard %s" % [j.state, w.at.y, A.is_playing("jet_loop"), A.heard])
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, OS.get_process_id()]))
	quit()

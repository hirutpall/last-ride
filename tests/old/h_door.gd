extends "base.gd"
func _initialize(): go()
func go():
	await process_frame; await process_frame
	var me := OS.get_process_id(); var A = root.get_node("AudioCues"); var a := OS.get_cmdline_user_args()
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"], ["17/d17_finisher_bag", "finishers"], ["22/d22_tokens", "tokens"], ["22/d22_first", "techniques"], ["24/d24_save", "island"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	change_scene_to_file("res://scenes/test/%s.tscn" % a[0])
	for i in 900:
		await process_frame
		if current_scene and current_scene.get("event") and not current_scene.event.beats.is_empty(): break
	var E = current_scene.event; var names: Array = E.beats.map(func(b): return b.get("name", "")); print("T28 beats ", names)
	A.stop_all(); A.heard.clear()
	if a[0] == "jailer": E._again(); E.play_from("kick"); await secs(.3); E.beats.filter(func(b): return b.get("name", "") == "kick")[0]["do"][0][1].call()
	else: E._crash_door(); await secs(1)
	print("T28 heard: door_break ", A.heard.get("door_break", 0), " wood_break ", A.heard.get("wood_break", 0) + A.heard.get("wood_break_2", 0), " all ", A.heard)
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()

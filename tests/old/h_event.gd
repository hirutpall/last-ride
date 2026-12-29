extends "base.gd"
# jailer|escape <steps...>: plays from those steps for a while and lists the sounds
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
	var E = current_scene.event
	for st in a.slice(1):
		E._again(); A.stop_all(); A.heard.clear(); E.play_from(st); await secs(9.0)
		print("T28 ", st, ": ", A.heard)
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()

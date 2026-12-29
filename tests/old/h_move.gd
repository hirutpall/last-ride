extends "base.gd"
func _initialize(): go()
func go():
	await process_frame; await process_frame
	var me := OS.get_process_id(); var A = root.get_node("AudioCues")
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	await boot("res://scenes/school.tscn"); var W = current_scene.walk; W.keyboard = false
	for q in [["concrete", Vector3(-20, .05, 7), -PI / 2], ["gravel", Vector3(-60, .05, 12), PI / 2], ["grass", Vector3(-60, .05, -14), 0.0]]:
		W.put(q[1], q[2]); W.yaw = q[2]; await secs(.3); A.heard.clear(); W.sprint = true; W.stick = Vector2(0, -1); await secs(1.6); W.sprint = false; W.stick = Vector2.ZERO; await secs(1.0)
		print("T28 sharp stop on ", q[0], " at ", W.at, ": ", A.heard.keys().filter(func(k): return "scuff" in k))
	W.put(Vector3(-60, .05, 12), PI / 2); await secs(1.0); A.heard.clear(); W.stick = Vector2(0, -1); await secs(2.5); W.stick = Vector2.ZERO; await secs(.6); print("T28 a calm walk and stop: scuffs ", A.heard.keys().filter(func(k): return "scuff" in k))
	W.at = Vector3(-60, 4.5, 12); A.heard.clear(); W.body.global_position = W.to_global(W.at) if W is Node3D else W.at; await secs(2.0); print("T28 fell onto earth, y ", W.at.y, ": ", A.heard)
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()

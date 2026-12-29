extends "base.gd"
func _initialize(): go()
func go():
	await process_frame; await process_frame
	var me := OS.get_process_id()
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	await boot("res://scenes/gauhati.tscn")
	var s = current_scene; var w = s.walk; w.keyboard = false
	var r = load("res://scripts/world/env_rain.gd").streaks(); r.amount = 1300; s.add_child(r); r.emitting = true; r.amount_ratio = 1.0
	r.global_position = w.cam.global_position
	var d = r.get_node("NearDrops"); var m = d.draw_pass_1.material
	await secs(1.0)
	print("T28 drops ", d.emitting, d.amount_ratio, d.global_position - w.cam.global_position, " in tree vis ", d.is_visible_in_tree())
	m.set_shader_parameter("shine", 8.0); await pic("dr_shine"); m.set_shader_parameter("shine", 0.2)
	m.set_shader_parameter("size", Vector2(0.022, 0.085)); m.set_shader_parameter("warp", 0.12); m.set_shader_parameter("blur", 0.012); await secs(.6); await pic("dr_big")
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()

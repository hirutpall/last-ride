extends SceneTree
var out := "res://.godot/quick_test/pictures"
var C
func boot(scene: String) -> void:
	await process_frame; await process_frame
	C = root.get_node("Config")
	DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	for q in [["17/d17_finisher_bag", "finishers"], ["22/d22_tokens", "tokens"], ["22/d22_first", "techniques"], ["24/d24_save", "island"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], OS.get_process_id()]
	load("res://scripts/draft24/d24_save.gd").put("story", true)
	C.override("d22_first", "enabled", false)
	change_scene_to_file(scene)
	var began_ := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began_ < 60000:
		await process_frame
		var w0 = current_scene.get("walk") if current_scene else null
		if w0 and w0.ui and current_scene.get("ready_"): break
	for i in 20: await process_frame
func pic(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out + "/" + n + ".jpg", 0.85)
func secs(t: float) -> void:
	for i in int(t * 60): await physics_frame
func real(n: int) -> void:
	for i in n: await process_frame

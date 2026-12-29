extends SceneTree
## Draft 36: from the start of the game over the pause menu into the port, again, and back.


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	await process_frame
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	change_scene_to_file("res://scenes/main.tscn")
	await wait(3.0)
	var p := root.get_node("Personality")
	p.toggle_pause()
	await wait(0.5)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_user_data_dir() + "/menu.png")
	var b: Button
	for q: Node in p.find_children("*", "Button", true, false):
		if (q as Button).text == "PORT (TEST)":
			b = q
	print("T36 button %s, inside the screen %s" % [b != null, b != null and root.get_visible_rect().encloses(b.get_global_rect())])
	b.pressed.emit()
	print("T36 in the port: ", await port())
	p.toggle_pause()
	p._again(false)
	await wait(0.5)
	print("T36 again: ", await port())
	p.toggle_pause()
	b.pressed.emit()
	await wait(4.0)
	print("T36 back at: ", current_scene.scene_file_path)
	quit()


func port() -> bool:
	for i in 3000:
		await process_frame
		if current_scene and current_scene.scene_file_path == "res://scenes/port.tscn" and current_scene.get("ready_"):
			return true
	return false


func wait(t: float) -> void:
	await create_timer(t, true).timeout

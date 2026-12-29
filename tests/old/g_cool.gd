extends "base.gd"
func _initialize(): go()
func say(t):
	var K = load("res://scripts/draft29/d29_cool.gd"); var cr = current_scene.people.crowd; var sun = current_scene.city.find_children("*", "DirectionalLight3D", true, false)
	print("T28 %s: step %d, fps %d, scale %.2f, crowd %d, shadow %s" % [t, K.step, Engine.max_fps, root.scaling_3d_scale, cr.them.filter(func(e): return e.on).size(), sun.map(func(l): return l.shadow_enabled)])
func go():
	await process_frame; await process_frame
	load("res://scripts/draft29/d29_save.gd").file = "user://gauhati_test_f%d.cfg" % OS.get_process_id()
	await boot("res://scenes/gauhati.tscn")
	var w = current_scene.walk; var K = load("res://scripts/draft29/d29_cool.gd"); w.keyboard = false
	w.put(Vector3(-20, 0.1, -175), 0.0); await secs(6)
	say("PC, not a phone"); K.told = true; K.degrees = 33.0
	await secs(8); say("33 degrees")
	K.degrees = 42.0; await secs(17); say("42 after 17 s"); await secs(45); say("42 after 62 s")
	paused = true; await secs(2); print("T28 paused fps ", Engine.max_fps); paused = false
	K.degrees = 40.0; await secs(35); say("40 (between)"); K.degrees = 34.0; await secs(110); say("34 again")
	print("T28 charcoal here ", load("res://scripts/draft27/d27_real.gd").charcoal)
	change_scene_to_file("res://scenes/island.tscn"); for i in 30: await process_frame
	print("T28 charcoal on the island ", load("res://scripts/draft27/d27_real.gd").charcoal)
	quit()

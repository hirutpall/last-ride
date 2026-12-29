extends SceneTree
## Draft 36, M3: scouting and sniper cover, played by itself. Words: scout (else from the first rooftop), roof N (from there), only (one
## rooftop), seen (does not shoot at first), skip, low, look (with -w: pictures)
var words: PackedStringArray
var bad := 0
var mission: Node
var shots := 0


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	words = OS.get_cmdline_user_args()
	await process_frame
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("low" if "low" in words else "high")
	load("res://scripts/draft28/d28_checkpoint.gd").file = "user://p_cover_%s.cfg" % "_".join(words)
	if "seen" in words:
		root.get_node("Config").override("d36_cover", "patience", 0.12)
	var from := int(words[words.find("roof") + 1]) if "roof" in words else 0
	load("res://scripts/draft28/d28_checkpoint.gd").going = {"id": "port", "data": {"step": "scout" if "scout" in words or "skip" in words else "cover", "roof": from}}
	load("res://scripts/draft36/d36_scene.gd").again = true
	change_scene_to_file("res://scenes/port.tscn")
	while not (current_scene and current_scene.get("ready_")):
		await process_frame
	var s: Node = current_scene
	s.walk.keyboard = false
	mission = s.mission
	var eye: Node = mission.eye
	if "skip" in words:
		for k in 8:
			await secs(1.6)
			s.skip_area()
		await secs(1.0)
		say("skipped to the end: %s" % mission.step, mission.step == "done" and s.walk.ui.visible and not s.walk.busy and s.walk.cam.current)
		quit(bad)
		return
	var t := 0.0
	var pic := 0.0
	var last := ""
	var worst := 0
	var hold := 1.0
	var films := 0
	while not mission.step in ["down", "done"] and t < 420.0 and not ("only" in words and (mission.roof > from or mission.step == "done")):
		await process_frame
		var d := root.get_process_delta_time()
		t += d
		pic -= d
		worst = maxi(worst, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		var now := "%s %d" % [mission.step, mission.roof]
		if now != last:
			print("TC  %.0f s: %s, %d frames a second" % [t, now, Engine.get_frames_per_second()])
			last = now
		if mission.scout._box and Engine.get_process_frames() % 90 == 0:
			await shot("m_talk%d" % shots)
			mission.scout._box.next()
		if eye.mode == "glass" and not eye.rings.is_empty():
			var a: Vector2 = eye.angles(eye.cam.position, eye.rings[0]["at"].call())
			eye._pan = Vector2.INF      # (a finger ends the gliding too: D36Eye.turn)
			eye.yaw = lerp_angle(eye.yaw, a.x, 0.06)
			eye.pitch = lerpf(eye.pitch, a.y, 0.06)
		if eye.mode == "rifle" and not eye.rings.is_empty() and not ("seen" in words and mission.cover.seen < 2):
			if hold >= 1.0 and eye.zoomed:
				eye.zoom(false)
				eye.pan(eye.rings[0]["at"].call())
				await secs(0.5)
			hold -= d
			if hold < 0.9 and not eye.zoomed:
				if true:
					await shot("m_wide%d_%d" % [mission.roof, shots])
				var p: Vector2 = eye.cam.unproject_position(eye.rings[0]["at"].call())
				eye._tapped(p)
			if hold < 0.0:
				hold = 1.0
				var a: Vector2 = eye.angles(eye.cam.position, load("res://scripts/draft28/d28_head.gd").mid(eye.rings[0]["who"].rig) if shots % 2 else eye.rings[0]["who"].position + Vector3.UP * 1.2)
				eye.yaw = a.x
				eye.pitch = a.y
				await process_frame
				await process_frame
				if eye.rings.is_empty():
					continue
				var who: Node = eye.rings[0]["who"]
				await shot("m_zoom%d_%d" % [mission.roof, shots])
				eye.fire()
				if eye.filming:      # (Draft 42: bullet time)
					films += 1
					await secs(0.05)
					await shot("m_bullet%d_%d" % [mission.roof, shots])
				while eye.filming:
					await process_frame
				if who.alive:
					say("%s hit on rooftop %d" % [who.name, mission.roof + 1], false)
				if eye.rings.size() == 1:
					eye.zoom(false)
		elif pic <= 0.0 and "look" in words:
			pic = 0.45
			if eye.mode == "rifle":      # look at the rebels
				var m: Node = mission.rebels[mission.cover.ACTS[mission.roof]["team"][0]]
				eye.look(m.position + Vector3.UP)
				eye.zoom(true)
				eye.cam.fov = 4.5
				await process_frame
				await process_frame
			await shot("m_%s_%d" % [eye.mode, shots])
	say("through in %.0f s, %d shots, seen %d times" % [t, eye.shots, mission.cover.seen], t < 420.0 and (mission.cover.seen == 2 if "seen" in words else mission.cover.seen == 0))
	print("TC  bullet time %d times" % films)
	print("TC  most triangles %d, scripts %.1f ms" % [worst, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	if mission.step == "done":
		await secs(1.0)
		say("he walks again", s.walk.ui.visible and not s.walk.busy and s.walk.cam.current and s.walk.rig.visible)
	var p: Dictionary = load("res://scripts/draft28/d28_checkpoint.gd").last()
	print("TC  checkpoint in the file: ", p)
	quit(bad)


func say(what: String, good: bool) -> void:
	print("TC %s  %s" % ["ok   " if good else "WRONG", what])
	if not good:
		bad += 1


func secs(t: float) -> void:
	await create_timer(t).timeout


func shot(n: String) -> void:
	shots += 1
	if not "look" in words:
		return
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.resize(960, 540)
	im.save_jpg("res://.godot/quick_test/pictures/%s.jpg" % n, 0.85)

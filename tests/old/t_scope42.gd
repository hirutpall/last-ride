extends "../checks/check.gd"
## Draft 42: the sniper's rifle on the tower of the palace: the small cross without the scope points where the scope looks, headshot in bullet
## time. Run it with -w: pictures s42_*.
func _go() -> void:
	skip_the_start()
	var low := "low" in OS.get_cmdline_user_args()
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if low else "HIGH")
	change_scene_to_file("res://scenes/palace.tscn")
	await until(func() -> bool: return current_scene and current_scene.get("walk") and current_scene.walk.ui and current_scene.get("ready_"), 60.0)
	var walk: Node = current_scene.walk
	walk.keyboard = false
	await secs(1.0)
	var watch: Node = current_scene.watch
	var sn: Node = watch.sniper
	walk.put(load("res://scripts/draft22/d22_tower.gd").AT + Vector3(0.5, sn.height(), 0.5), 0.6)
	sn.man.put_down()
	await secs(0.5)
	sn.carrying = true
	walk.pitch = -0.5
	await secs(0.6)
	print("TK carrying cross at ", sn._cross_at, " busy ", walk.busy, " filmed ", walk.filmed, " ui ", walk.ui.visible, " carrying ", sn.carrying, " pitch ", walk.pitch, " cam.cur ", walk.cam.current)
	await pic("s42_carry")
	# The place the cross points to is the place the scope looks to.
	var from: Vector3 = sn.eye_at()
	var before: Dictionary = watch.ray(from, from + sn.way() * 190.0)
	sn._raise()
	await secs(1.2)
	var after: Dictionary = watch.ray(walk.cam.position, walk.cam.position + sn.way() * 190.0)
	var off: float = before["position"].distance_to(after["position"]) if before and after else -1.0
	print("TK cross and scope differ by %.2f m" % off)
	await pic("s42_scope")
	var g: Node = null
	for m in watch.guards:
		if m != sn.man and m.alive() and not m.held:
			var h: Vector3 = watch.to_global(m.position + Vector3.UP * 1.6)
			if watch.ray(sn.eye_at(), watch.to_local(h)).is_empty():
				g = m
				break
	print("TK guard in sight: ", g)
	if g:
		for i in 90:
			var w: Vector3 = (g.position + Vector3.UP * 1.6 - sn.eye_at()).normalized()
			sn._yaw = atan2(-w.x, -w.z)
			sn._pitch = asin(w.y)
			await process_frame
		print("TK shown ", g.shown, " rig ", g.rig)
		if g.rig == null:
			quit()
			return

		var d: Vector3 = (watch.to_local(load("res://scripts/draft28/d28_head.gd").mid(g.rig)) - sn.eye_at()).normalized()
		for i in 40:
			d = (watch.to_local(load("res://scripts/draft28/d28_head.gd").mid(g.rig)) - sn.eye_at()).normalized()
			sn._yaw = atan2(-d.x, -d.z)
			sn._pitch = asin(d.y)
			await process_frame
		await pic("s42_aimed")
		sn._fire()
		await process_frame
		print("TK headshot flies: ", watch.pistol.bullet.on)
		await secs(0.04)
		await pic("s42_flight")
		var t := 0.0
		while watch.pistol.bullet.on and t < 6.0:
			await process_frame
			t += 0.016
		await secs(1.5)
		print("TK alive ", g.alive(), " scoped ", walk.scoped, " time ", Engine.time_scale)
		sn._wait = 0.0
		sn.lower()
		await secs(0.5)
		print("TK back: pixels ", root.scaling_3d_scale, " scoped ", walk.scoped)
	quit()


func pic(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/%s.jpg" % n, 0.88)

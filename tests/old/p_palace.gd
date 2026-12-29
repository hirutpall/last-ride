extends "../checks/check.gd"
## Draft 36: the friends in the palace, all free: he walks through the rooms with the real keys, also over the stairs. Do they shake,
## get stuck in walls, lose him? The guards do not notice him here (blind to him, but about). Words: low, off
func _go() -> void:
	skip_the_start()
	var words := OS.get_cmdline_user_args()
	if "plain" in words:      # the palace before the buildings upgrade
		config.override("d39_palace", "enabled", false)
	if "off" in words:
		config.override("d36_stealth", "enabled", false)
		config.override("d36_stealth", "steady", false)
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	change_scene_to_file("res://scenes/palace.tscn")
	await until(func() -> bool: return current_scene and current_scene.get("walk") and current_scene.walk.ui and current_scene.get("ready_"), 60.0)
	await secs(1.0)
	var s := current_scene
	var walk = s.walk
	var watch = s.watch
	var story = watch.story
	var places: Array = story.held.values().map(func(h): return h["mate"].position)
	story.free_all()
	walk.put(places[0], 0.0)
	story.place_mates()
	await secs(1.0)
	print("TP  %d friends, places %s" % [story.mates.size(), places])
	var clips := 0
	var n := 0
	var wall := 0
	var far := 0
	var own := 0
	var most := 0.0
	var was := {}
	var t := 0.0
	for k in range(1, places.size() + 1):
		var to: Vector3 = places[k % places.size()]
		var w: Array = watch.way(walk.level(), walk.at, load("res://scripts/draft22/d22_routes.gd").level_of(to.y), to)
		print("TP  %.0f s: from %s to %s, %d squares" % [t, walk.at.snapped(Vector3.ONE * 0.1), to.snapped(Vector3.ONE * 0.1), w.size()])
		var i := 0
		var stay := 0.0
		while i < w.size() and t < 120.0:
			var p: Vector3 = w[i][1]
			var d: Vector3 = (p - walk.at) * Vector3(1, 0, 1)
			if d.length() < 0.45:
				i += 1
				stay = 0.0
				continue
			walk.yaw = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
			await physics_frame
			t += 1.0 / 60
			stay += 1.0 / 60
			if stay > 3.0:      # (a ladder or a door the simple test does not know: put behind it)
				walk.put(p, walk.yaw)
				stay = 0.0
			for g in watch.guards:
				g.notice = 0.0
			for m in story.mates:
				if m.scripted: continue
				n += 1
				if was.get(m, "") != m.rig.current(): clips += 1
				was[m] = m.rig.current()
				if m.hide and m.hide.active: own += 1
				if not m._copying and walk.out_of_walls(m.position, 0.1).length() > 0.08: wall += 1
				var h: float = m.position.distance_to(walk.at)
				if h > 14.0: far += 1
				most = maxf(most, h)
		Input.action_release("move_forward")
		for q in 90:
			await physics_frame
	print("TP  %.0f s, %d changes of the clip (%.1f a second for each), in their own places %.0f %%, in a wall %.1f %%, over 14 m away %.1f %%, farthest %.0f m, down by Arjun: %d" % [t, clips, clips / t / 4.0, 100.0 * own / n, 100.0 * wall / n, 100.0 * far / n, most, story.mates[0].hide.took if story.mates[0].hide else 0])
	done(wall < n * 0.02 and far < n * 0.1, "friends in the palace")

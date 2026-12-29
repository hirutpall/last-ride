extends SceneTree
## Draft 36, M4: down on the wire, past the guards, over the gate, played by itself with the real keys. Words: down, yard, gate (where it
## begins), seen (walks up to a guard twice first), skip, low, look (with -w: pictures)
var words: PackedStringArray
var bad := 0
var shots := 0
var s: Node
var walk: Node
var mission: Node
var watch: Node
var pic := 0.0
var worst := 0
var slow := 0.0
var clock := 0.0


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	words = OS.get_cmdline_user_args()
	await process_frame
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("low" if "low" in words else "high")
	load("res://scripts/draft28/d28_checkpoint.gd").file = "user://p_yard_%s.cfg" % "_".join(words)
	var from := "gate" if "gate" in words else "yard" if "yard" in words else "down"
	load("res://scripts/draft28/d28_checkpoint.gd").going = {"id": "port", "data": {"step": from, "roof": 0}}
	load("res://scripts/draft36/d36_scene.gd").again = true
	root.get_node("/root/Config").override("d36_hundred", "enabled", false)      # (M4 alone; M5: p_hundred)
	change_scene_to_file("res://scenes/port.tscn")
	while not (current_scene and current_scene.get("ready_")):
		await process_frame
	s = current_scene
	walk = s.walk
	mission = s.mission
	watch = s.watch
	await secs(1.0)
	if "skip" in words:
		for k in 3:
			print("TY  skipping ", mission.step)
			s.skip_area()
			await secs(1.6)
		say("skipped to the end: %s" % mission.step, mission.step == "done" and walk.ui.visible and not walk.busy and walk.cam.current)
		quit(bad)
		return
	if mission.step == "down":
		var go: Vector3 = load("res://scripts/draft36/d36_plan.gd").WIRE_FROM
		say("up there he is on the roof with the company", walk.at.y > 37.0 and mission.sneak.company.mates.size() == 5)
		await to(go + Vector3(0, 0, 1.2), 12.0)
		await face(Vector3(go.x + 1.0, 0, 90))
		var a: Dictionary = walk._find_action()
		say("the button at the wire: %s" % a.get("text", "-"), a.get("text", "") == "SLIDE")
		if a.is_empty():
			quit(1)
			return
		walk._do(a)
		await until(func() -> bool: return mission.step == "yard", 12.0)
		say("on the first roof of the yard: %s" % walk.at.snapped(Vector3.ONE * 0.1), mission.step == "yard" and walk.at.y > 8.0)
	if mission.step == "yard":
		if "seen" in words:
			for k in 2:
				await secs(1.0)
				var n: int = mission.sneak.seen
				var g: Node = watch.guards[0]
				watch.walk.put(g.position + g.ahead() * 4.0, 0.0)
				await until(func() -> bool: return mission.sneak.seen > n, 8.0)
				await secs(2.5)
				say("seen %d times, back on the roof at %s, step %s" % [mission.sneak.seen, walk.at.snapped(Vector3.ONE * 0.1), mission.step], mission.sneak.seen == n + 1 and walk.at.y > 8.0 and mission.step == "yard" and not walk.busy)
		await secs(5.0)
		for m: Node in mission.sneak.company.mates:
			print("TY  %s at %s, %.1f m from him" % [m.name, m.position.snapped(Vector3.ONE * 0.1), m.position.distance_to(walk.at)])
		for k in 3:
			var n: int = mission.sneak.seen
			if not await ladder():
				quit(1)
				return
			for p: Vector3 in [Vector3(9, 0, 106), Vector3(7.6, 0, 96), Vector3(7.6, 0, 90), Vector3(12, 0, 73), Vector3(15.9, 0, 64.6)]:
				if mission.step == "yard" and mission.sneak.seen == n:
					if p.z == 73.0:      # (as a player would: at the corner until the one who crosses has gone past)
						var g: Node = watch.guards[2]
						await until(func() -> bool: return not g.alive() or g.ahead().x < -0.7 and g.position.x < 5.0 and g._way.size() > 3 or mission.sneak.seen > n, 60.0)
						print("TY  %.0f s: waited at the corner, he is at %s" % [clock, g.position.snapped(Vector3.ONE * 0.1)])
					await sneak(p, 40.0)
			if mission.sneak.seen == n:
				break
			await secs(3.0)
		await until(func() -> bool: return mission.step != "yard", 6.0)
		say("at the gate after %.0f s, seen %d times, guards down %d" % [clock, mission.sneak.seen, watch.guards.filter(func(g: Node) -> bool: return not g.alive()).size()], mission.step == "gate")
	if mission.step == "gate":
		await until(func() -> bool: return not walk.filmed, 30.0)
		say("the film is over, he can move", not walk.filmed and not walk.busy and walk.ui.visible and walk.cam.current)
		await secs(1.0)
		await to(Vector3(15.9, 0, 62.5), 6.0)
		await to(Vector3(15.9, 0, 57), 6.0)
		await to(Vector3(11, 0, 47), 8.0)
		await until(func() -> bool: return mission.step == "done", 4.0)
		say("inside: %s at %s" % [mission.step, walk.at.snapped(Vector3.ONE * 0.1)], mission.step == "done" and walk.at.z < 58.0)
		await secs(5.0)
		for m: Node in mission.sneak.company.mates:
			say("%s came through: %s" % [m.name, m.position.snapped(Vector3.ONE * 0.1)], m.position.z < 60.0)
		for m: Node in mission.rebels:
			say("%s inside: %s %s" % [m.name, m.position.snapped(Vector3.ONE * 0.1), m.rig.current()], m.position.z < 60.0 and m.position.y < 0.5)
	print("TY  most triangles %d, slowest frame %.0f ms, checkpoint %s" % [worst, slow * 1000.0, load("res://scripts/draft28/d28_checkpoint.gd").last()])
	quit(bad)


func ladder() -> bool:
	await to(Vector3(20, 0, 102.0), 10.0)
	for k in 2:      # (up on the step at the low wall, then down)
		await face(Vector3(20, 0, 110))
		var a: Dictionary = walk._find_action()
		if not a.is_empty():
			walk._do(a)
			await secs(0.3)
			await until(func() -> bool: return not walk.busy, 10.0)
	say("down the ladder: %s" % walk.at.snapped(Vector3.ONE * 0.1), walk.at.y < 1.0)
	return walk.at.y < 1.0


func say(what: String, good: bool) -> void:
	print("TY %s  %s" % ["ok   " if good else "WRONG", what])
	if not good:
		bad += 1


func frame() -> void:
	await process_frame
	var d := root.get_process_delta_time()
	clock += d
	slow = maxf(slow, d)
	worst = maxi(worst, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	pic -= d
	if pic <= 0.0 and "look" in words:
		pic = 0.8
		await shot("y_%s_%03d" % [mission.step, shots])


func secs(t: float) -> void:
	var till := clock + t
	while clock < till:
		await frame()


func until(yes: Callable, most: float) -> void:
	var till := clock + most
	while clock < till and not yes.call():
		await frame()


func face(p: Vector3) -> void:
	walk.yaw = atan2(walk.at.x - p.x, walk.at.z - p.z)
	Input.action_press("move_forward")
	await secs(0.12)
	Input.action_release("move_forward")


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func to(p: Vector3, most: float) -> void:
	var till := clock + most
	while clock < till and flat(walk.at, p) > 0.4:
		walk.yaw = atan2(walk.at.x - p.x, walk.at.z - p.z)
		Input.action_press("move_forward")
		await frame()
	Input.action_release("move_forward")
	if clock >= till:
		say("could not get to %s, is at %s" % [p, walk.at.snapped(Vector3.ONE * 0.1)], false)


## Goes on only while nobody would see him there; takes whoever stands with his back to him.
func sneak(p: Vector3, most: float) -> void:
	var till := clock + most
	var from: Vector3 = walk.at
	var n: int = mission.sneak.seen
	while clock < till and flat(walk.at, p) > 0.5 and mission.step == "yard" and mission.sneak.seen == n:
		if walk.busy or watch.blind:
			Input.action_release("move_forward")
			await frame()
			continue
		var on: Vector3 = walk.at + (Vector3(p.x, 0, p.z) - Vector3(walk.at.x, 0, walk.at.z)).normalized() * 2.0
		if watch.guards.any(func(g: Node) -> bool: return g.alive() and not g.held and sees(g, on)):
			Input.action_release("move_forward")
			if watch.guards.any(func(g: Node) -> bool: return g.alive() and g.notice > 0.05) and flat(walk.at, from) > 0.6:      # back
				walk.yaw = atan2(walk.at.x - from.x, walk.at.z - from.z)
				Input.action_press("move_forward")
		elif watch.take.victim:
			watch.take.press()
			print("TY  takes ", watch.take.victim)
		else:
			walk.yaw = atan2(walk.at.x - p.x, walk.at.z - p.z)
			Input.action_press("move_forward")
		await frame()
	Input.action_release("move_forward")
	print("TY  %.0f s: at %s, seen %d" % [clock, walk.at.snapped(Vector3.ONE * 0.1), mission.sneak.seen])


func sees(g: Node, p: Vector3) -> bool:
	var d: Vector3 = p - g.position
	d.y = 0
	return d.length() < 13.0 and g.ahead().dot(d.normalized()) > 0.4 and watch.ray(g.eye(), p + Vector3.UP).is_empty()


func shot(n: String) -> void:
	shots += 1
	if not "look" in words:
		return
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.resize(960, 540)
	im.save_jpg("res://.godot/quick_test/pictures/%s.jpg" % n, 0.85)

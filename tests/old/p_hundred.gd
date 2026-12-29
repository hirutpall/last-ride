extends SceneTree
## Draft 36, M5: the Jailer's film and the 100 guards. Words: boss (from the film on), quiet (sneaks to the hangar with the real keys),
## loud (is seen; the test shoots one man in sight every 0.9 s until none is left), fell (is shot down, before and after the middle), skip,
## low, look (with -w: pictures), fast (three times as fast)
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
var hundred: Node


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	words = OS.get_cmdline_user_args()
	await process_frame
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("low" if "low" in words else "high")
	load("res://scripts/draft28/d28_checkpoint.gd").file = "user://p_hundred_%s.cfg" % "_".join(words)
	load("res://scripts/draft28/d28_checkpoint.gd").going = {"id": "port", "data": {"step": "boss" if "boss" in words or "skip" in words else "hundred", "roof": 0}}
	load("res://scripts/draft36/d36_scene.gd").again = true
	change_scene_to_file("res://scenes/port.tscn")
	while not (current_scene and current_scene.get("ready_")):
		await process_frame
	s = current_scene
	walk = s.walk
	mission = s.mission
	watch = s.watch
	hundred = mission.hundred
	await secs(0.5)
	if "skip" in words:
		for k in 2:
			print("TH  skipping ", mission.step)
			s.skip_area()
			await secs(1.6)
		say("skipped to the end: %s at %s" % [mission.step, walk.at.snapped(Vector3.ONE * 0.1)], mission.step == "done" and walk.ui.visible and not walk.busy and walk.cam.current and flat(walk.at, Vector3(44, 0, -34)) < 3.0)
		quit(bad)
		return
	if "boss" in words:
		await until(func() -> bool: return hundred.jailer.visible, 4.0)
		say("the film runs, the Jailer is there", walk.filmed and hundred.jailer.visible)
		await until(func() -> bool: return mission.step == "hundred", 45.0)
		say("the film is over after %.0f s, he can move" % clock, mission.step == "hundred" and not walk.filmed and not walk.busy and walk.cam.current and not hundred.jailer.visible)
	await secs(1.5)
	say("guards there: %d, %s, friends and rebels %d" % [hundred._alive(), hundred._left.text, mission.sneak.company.mates.size()], hundred._alive() <= hundred.most_alive() and hundred._alive() > 4 and mission.sneak.company.mates.size() == 9)
	if "quiet" in words:
		for p: Vector3 in [Vector3(12, 0, 30), Vector3(12, 0, 9.5), Vector3(24, 0, 10), Vector3(39, 0, 9), Vector3(41, 0, -6), Vector3(41, 0, -22), Vector3(40.8, 0, -30), Vector3(44, 0, -34)]:
			if mission.step == "hundred" and not hundred.alarm:
				await sneak(p, 45.0)
		say("quiet: %s after %.0f s, down %d, alarm %s, checkpoint %s" % [mission.step, clock, hundred.fallen, hundred.alarm, mission.kept], mission.step == "done" or hundred.alarm)
	if "still" in words:      # he stands in the open and does nothing, his friends neither
		load("res://scripts/draft36/d36_hundred.gd")
		root.get_node("/root/Config").override("d36_hundred", "friends", 0.0)
		watch.nearest(walk.at, 60.0)[0].notice = 1.0
		watch.spotted(watch.nearest(walk.at, 60.0)[0])
		var t0 := clock
		for k in 12:
			await secs(3.0)
			print("TH  %.0f s: health %.2f, in the fight %d, fell %d, down %d, states %s" % [clock - t0, walk.health, watch.shootout.men.size() if watch.shootout else 0, hundred.falls, hundred.fallen, watch.shootout.men.map(func(m: RefCounted) -> String: return m.state) if watch.shootout else []])
		say("he is hurt when he only stands there: lowest %.2f" % least, least < 0.7)
	if "fell" in words:
		for k in 2:
			if k == 1:
				await loud(55)
				say("the middle is a checkpoint: %s" % mission.kept, mission.kept.get("half", false) and int(mission.kept["fallen"]) >= 50)
			else:
				await loud(6)
			var n: int = hundred.falls
			watch.sniper._fall()
			await until(func() -> bool: return hundred.falls > n, 8.0)
			await secs(1.0)
			say("shot down, on again at %s: %s, alarm %s, %s" % [walk.at.snapped(Vector3.ONE * 0.1), hundred._left.text, hundred.alarm, watch.shootout], hundred.falls == n + 1 and not hundred.alarm and hundred.fallen == hundred._saved and (hundred.fallen >= 50) == (k == 1) and not walk.busy)
	if "loud" in words:
		await loud(100)
		say("all 100 down after %.0f s: %s, alarm %s, he was shot down %d times" % [clock, hundred._left.text, hundred.alarm, hundred.falls], hundred.fallen == 100 and not hundred.alarm)
		await secs(6.0)
		say("nobody comes any more, the hangar is open", hundred._alive() == 0 and hundred._shutter.collision_layer == 0)
		s.go_to(Vector3(40, 0, -34), -PI / 2)
		await to(Vector3(44, 0, -34), 5.0)
		await secs(0.5)
		say("in the hangar: %s" % mission.step, mission.step == "done")
	print("TH  most alive %d, came out before his eyes %d, guns on the floor %d, nodes %d, script %.1f ms" % [hundred.most, hundred.popped, watch.pistol.lying.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	say("never too many at once", hundred.most <= hundred.most_alive())
	print("TH  most triangles %d, slowest frame %.0f ms, mean %.1f ms" % [worst, slow * 1000.0, sum / maxf(count, 1) * 1000.0])
	quit(bad)


var sum := 0.0
var count := 0
var least := 1.0


## He walks up to somebody; then every 0.9 s one man whom he could hit falls.
func loud(until_: int) -> void:
	if "fast" in words:
		Engine.time_scale = 3.0
	var next := 2.0
	var told := 0
	var till := clock + 400.0
	var spots := [Vector3(8, 0, 30), Vector3(6, 0, 6), Vector3(20, 0, -10), Vector3(30, 0, -30), Vector3(6, 0, -30)]
	while hundred.fallen < until_ and clock < till:
		if not hundred.alarm and not watch.shootout and not walk.busy:
			var near: Array = watch.nearest(walk.at, 60.0)
			if not near.is_empty():
				near[0].notice = 1.0
				watch.spotted(near[0])
		next -= root.get_process_delta_time()
		if next <= 0.0 and watch.shootout and not walk.busy:
			next = 0.9
			for m: RefCounted in watch.shootout.men:
				if m.g.alive() and not m.g.held and watch.ray(walk.at + Vector3.UP * 1.5, m.g.position + Vector3.UP * 1.2).is_empty():
					watch.pistol.kill(m.g)
					mine += 1
					break
		if hundred.fallen >= told + 10:
			told = hundred.fallen
			print("TH  %.0f s: down %d (%d by him), alive %d, in the fight %d, health %.2f, lowest %.2f" % [clock, told, mine, hundred._alive(), watch.shootout.men.size() if watch.shootout else 0, walk.health, least])
			if not walk.busy:
				var p: Vector3 = spots[(told / 20) % spots.size()]
				if flat(walk.at, p) > 8.0:
					walk.put(p + Vector3.UP * 0.05, walk.yaw)
		await frame()
	Engine.time_scale = 1.0


var mine := 0


func say(what: String, good: bool) -> void:
	print("TH %s  %s" % ["ok   " if good else "WRONG", what])
	if not good:
		bad += 1


func frame() -> void:
	await process_frame
	var d := root.get_process_delta_time()
	clock += d
	slow = maxf(slow, d / Engine.time_scale)
	sum += d / Engine.time_scale
	count += 1
	least = minf(least, walk.health)
	worst = maxi(worst, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	pic -= d
	if pic <= 0.0 and "look" in words:
		pic = 0.8
		await shot("h_%s_%03d" % [mission.step, shots])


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
	while clock < till and flat(walk.at, p) > 0.6 and mission.step == "hundred" and not hundred.alarm:
		if walk.busy:
			Input.action_release("move_forward")
			await frame()
			continue
		var on: Vector3 = walk.at + (Vector3(p.x, 0, p.z) - Vector3(walk.at.x, 0, walk.at.z)).normalized() * 2.0
		if watch.guards.any(func(g: Node) -> bool: return g.alive() and not g.held and sees(g, on)):
			Input.action_release("move_forward")
			if watch.guards.any(func(g: Node) -> bool: return g.alive() and g.notice > 0.05) and flat(walk.at, from) > 0.6:
				walk.yaw = atan2(walk.at.x - from.x, walk.at.z - from.z)
				Input.action_press("move_forward")
		elif watch.take.victim:
			watch.take.press()
		else:
			walk.yaw = atan2(walk.at.x - p.x, walk.at.z - p.z)
			Input.action_press("move_forward")
		await frame()
	Input.action_release("move_forward")
	print("TH  %.0f s: at %s, down %d, alarm %s" % [clock, walk.at.snapped(Vector3.ONE * 0.1), hundred.fallen, hundred.alarm])


func sees(g: Node, p: Vector3) -> bool:
	var d: Vector3 = p - g.position
	d.y = 0
	return d.length() < g.range_() + 1.5 and g.ahead().dot(d.normalized()) > 0.3 and watch.ray(g.eye(), p + Vector3.UP).is_empty()


func shot(n: String) -> void:
	shots += 1
	if not "look" in words:
		return
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.resize(960, 540)
	im.save_jpg("res://.godot/quick_test/pictures/%s.jpg" % n, 0.85)

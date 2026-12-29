extends SceneTree
## Draft 36: the friends in the port. Words: calm (nobody about: how much do they shake?), stealth (guards: spread out, in cover, unseen),
## arjun (does he take somebody by himself, and only when nobody would notice?), off (as before), low, look (with -w: pictures)
var words: PackedStringArray
var bad := 0
var s: Node
var walk: Node
var watch: Node
var mates: Array
var hist := {}            # friend -> [[place, yaw, clip], ...] of the last quarter of a second
var windows := 0
var shaky := 0
var clips := 0
var worst := [0.0, 0.0]
var t := 0.0
var count := {"n": 0, "tight": 0, "seen": 0, "wall": 0, "far": 0, "covered": 0, "apart": 0.0}
var shots := 0
var above: Camera3D


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	words = OS.get_cmdline_user_args()
	await process_frame
	var C := root.get_node("Config")
	if "off" in words and C.has_value("d36_stealth", "enabled"):
		C.override("d36_stealth", "enabled", false)
		C.override("d36_stealth", "steady", false)
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("low" if "low" in words else "high")
	load("res://scripts/draft28/d28_checkpoint.gd").file = "user://p_mates.cfg"
	load("res://scripts/draft28/d28_checkpoint.gd").going = {"id": "port", "data": {"step": "yard", "roof": 0}}
	load("res://scripts/draft36/d36_scene.gd").again = true
	change_scene_to_file("res://scenes/port.tscn")
	while not (current_scene and current_scene.get("ready_")):
		await process_frame
	s = current_scene
	walk = s.walk
	watch = s.watch
	mates = s.mission.sneak.company.mates
	await steps(0.5)
	if "calm" in words:
		watch.wake(false)
		watch.asleep = true
	else:
		watch.on_seen = func() -> void: pass
		watch.blind = false
	if "arjun" in words:
		await arjun()
		quit(bad)
		return
	if "above" in words:
		above = Camera3D.new()
		s.add_child(above)
		above.fov = 55
		above.environment = walk.cam.environment
	walk.put(Vector3(9.4, 0, 107), 0.0)
	s.mission.sneak.company.place_mates()
	await steps(1.0)
	hist.clear()
	var way := [Vector3(9.4, 0, 90), Vector3(9.4, 0, 87), Vector3(20, 0, 87.4), Vector3(28, 0, 87.2), Vector3(20, 0, 87.4), Vector3(9.4, 0, 87), Vector3(9.4, 0, 105)]
	if "stealth" in words:
		way = [Vector3(8.6, 0, 100), Vector3(8.6, 0, 92), Vector3(12, 0, 86), Vector3(20, 0, 85), Vector3(31, 0, 86), Vector3(31.5, 0, 98)]
	for k in way.size():
		await to(way[k])
		await steps(2.5 if k % 2 else 0.7)      # stands, or only for a moment
	await steps(3.0)
	print("TM  %.0f s, shaky quarters of a second: %d of %d (%.1f %%), worst: %.2f m to and fro, %.0f degrees to and fro; %d changes of the clip" % [t, shaky, windows, 100.0 * shaky / maxi(windows, 1), worst[0], worst[1], clips])
	var st: GDScript = load("res://scripts/draft36/d36_steps.gd")
	print("TM  %d soft steps heard, the last ones [m, m up, dB]: %s" % [st.count, st.last.values()])
	var n := maxi(count["n"], 1)
	print("TM  nearer than 2 m to another: %.0f %%, in somebody's sight: %.0f %%, in a wall: %.1f %%, over 14 m away: %.0f %%, next to a cover: %.0f %%, from the player %.1f m" % [100.0 * count["tight"] / n, 100.0 * count["seen"] / n, 100.0 * count["wall"] / n, 100.0 * count["far"] / n, 100.0 * count["covered"] / n, count["apart"] / n])
	print("TM  nearer than 1.6 m to the player: %.0f %%" % (100.0 * count.get("on him", 0) / n))
	if not "off" in words:
		say("they do not shake", shaky < windows * 0.04)
		if "stealth" in words:
			say("spread, not in sight, not in walls, not lost", count["tight"] < n * 0.5 and count["seen"] < n * 0.1 and count["wall"] < n * 0.01 and count["far"] < n * 0.1)
	quit(bad)


## Guard 1 alone turns his back: Arjun should go. Then with somebody who looks on: he should not.
func arjun() -> void:
	var st: GDScript = load("res://scripts/draft36/d36_steps.gd")
	var me := Vector3(0, 8.8, 0)
	say("steps: beside him %.0f dB, 5 m away %.0f dB; not from 8 m away, not from the street up to the roof or down" % [st.softer(me, me), st.softer(me + Vector3(5, 0, 0), me)], st.softer(me + Vector3(8, 0, 0), me) == INF and st.softer(Vector3.ZERO, me) == INF and st.softer(me, Vector3.ZERO) == INF)
	var a: Node = mates[0]
	var g: Node = watch.guards[1]
	var other: Node = watch.guards[3]
	for k in watch.guards.size():
		if not k in [1, 3]:
			watch.guards[k].put_down()
			watch.guards[k].vanish()
	for looks: bool in [true, false]:
		g._round = [[Vector3(38, 0, 96), 999.0, Vector3.FORWARD, "stand"]]
		g.reset()
		other._round = [[Vector3(38, 0, 84), 999.0, Vector3.BACK if looks else Vector3.FORWARD, "stand"]] if looks else [[Vector3(90, 0, 66), 999.0, Vector3.FORWARD, "stand"]]
		other.reset()
		walk.put(Vector3(36, 0, 108), 0.0)
		s.mission.sneak.company.place_mates()
		var till := t + 14.0
		while t < till and g.alive():
			await steps(0.1)
			await shot("a")
		say("%s: %s, Arjun at %s" % ["somebody looks on" if looks else "nobody would notice", "he left him alone" if g.alive() else "he took him after %.0f s" % (t - till + 14.0), a.position.snapped(Vector3.ONE * 0.1)], g.alive() == looks)
	await steps(4.0)
	say("Arjun is back with him: %.1f m, script %s" % [a.position.distance_to(walk.at), a.scripted], a.position.distance_to(walk.at) < 12.0 and not a.scripted)


func say(what: String, good: bool) -> void:
	print("TM %s  %s" % ["ok   " if good else "WRONG", what])
	if not good:
		bad += 1


func steps(secs: float) -> void:
	for i in int(secs * 60):
		await physics_frame
		t += 1.0 / 60
		look()


func to(p: Vector3) -> void:
	var till := t + 25.0
	while t < till and Vector2(walk.at.x - p.x, walk.at.z - p.z).length() > 0.4:
		walk.yaw = atan2(walk.at.x - p.x, walk.at.z - p.z)
		Input.action_press("move_forward")
		await steps(0.02)
	Input.action_release("move_forward")
	if t >= till:
		print("TM  could not get to %s, is at %s" % [p, walk.at])


func look() -> void:
	if above:
		above.position = walk.at + Vector3(-9, 15, 5)
		above.look_at(walk.at)
		above.make_current()
	for m: Node in mates:
		if m.scripted or m._copying:
			hist.erase(m)
			continue
		var h: Array = hist.get_or_add(m, [])
		if not h.is_empty() and h[-1][2] != m.rig.current():
			clips += 1
		h.append([m.position, m.rig.rotation.y, m.rig.current()])
		if h.size() >= 16:
			var far := 0.0
			var turn := 0.0
			var net := 0.0
			for i in range(1, 16):
				var on: Vector3 = (h[i][0] as Vector3) - h[i - 1][0]
				if i > 1 and on.dot((h[i - 1][0] as Vector3) - h[i - 2][0]) < 0.0:      # (back again)
					far += on.length() * 2.0
				var d := angle_difference(h[i - 1][1], h[i][1])
				turn += absf(d)
				net += d
			turn = rad_to_deg(turn - absf(net))
			windows += 1
			if far > 0.05 or turn > 14.0:
				shaky += 1
				if "look" in words and shaky % 10 == 1:
					print("TM    %.1f s %s: %.2f m, %.0f degrees, speed %.1f, %.1f m away, way %d, %s" % [t, m.name, far, turn, m._speed, m.position.distance_to(walk.at), m.hide._path.size() if m.hide else 0, h[15][2]])
			worst = [maxf(worst[0], far), maxf(worst[1], turn)]
			hist[m] = []
		count["n"] += 1
		count["apart"] += m.position.distance_to(walk.at)
		if m.position.distance_to(walk.at) > 14.0: count["far"] += 1
		if walk.out_of_walls(m.position, 0.1).length() > 0.08: count["wall"] += 1
		if mates.any(func(o: Node) -> bool: return o != m and o.position.distance_to(m.position) < 2.0) or m.position.distance_to(walk.at) < 1.6: count["tight"] += 1
		if m.position.distance_to(walk.at) < 1.6: count["on him"] = count.get("on him", 0) + 1
		if watch.guards.any(func(g: Node) -> bool: return g.alive() and not watch.blind and g.position.distance_to(m.position) < 12.0 and g.ahead().dot((m.position - g.position).normalized()) > 0.5 and watch.ray(g.eye(), m.position + Vector3.UP).is_empty()): count["seen"] += 1
		if range(8).any(func(i: int) -> bool: return not walk._ray(m.position + Vector3.UP * 0.6, m.position + Vector3.UP * 0.6 + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * 0.8).is_empty()): count["covered"] += 1
	if "look" in words and int(t * 60) % 60 == 0:
		shot("m")


func shot(n: String) -> void:
	if not "look" in words or DisplayServer.get_name() == "headless" or int(t * 60) % 48 != 0:
		return
	shots += 1
	var k := shots
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.resize(960, 540)
	im.save_jpg("res://.godot/quick_test/pictures/%s_%03d.jpg" % [n, k], 0.85)

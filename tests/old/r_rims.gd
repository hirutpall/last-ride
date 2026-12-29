extends "res://tests/checks/check.gd"
## The low walls round roofs: he goes against them walking and at RUN, by himself and with the button. Does he get over, is he stuck afterwards?
## Words: island or port, with it 0, 1 .. = only that roof of the list. Prints one line per kind of wall; STUCK = he cannot get away from the place where he ended.
var s: Node
var w: Node
var hurt := [0]
var result := {}
var bad: Array = []


func _go() -> void:
	var port := "port" in OS.get_cmdline_user_args()
	skip_the_start()
	if port:
		load("res://scripts/draft28/d28_checkpoint.gd").file = "user://r_rims.cfg"
		load("res://scripts/draft28/d28_checkpoint.gd").going = {"id": "port", "data": {"step": "done", "roof": 0}}
		load("res://scripts/draft36/d36_scene.gd").again = true
	change_scene_to_file("res://scenes/port.tscn" if port else "res://scenes/island.tscn")
	await until(func() -> bool: return current_scene and current_scene.get("ready_"), 90.0)
	s = current_scene
	await secs(1.0)
	w = s.walk
	w.keyboard = false
	for c: Dictionary in w.fell.get_connections():
		w.fell.disconnect(c["callable"])
	w.fell.connect(func() -> void: hurt[0] += 1)
	if s.get("watch"):
		s.watch.set("blind", true)
	Engine.time_scale = 1.0
	var roofs: Array = []
	if port:
		var P: GDScript = load("res://scripts/draft36/d36_plan.gd")
		for i: int in [1, 3, 2]:
			roofs.append(["yard %d m" % int(P.YARD[i][1]), P.YARD[i][0], P.YARD[i][1]])
		roofs.append(["warehouse", P.HOUSES[0][0], P.HOUSES[0][1]])
		roofs.append(["high-rise", P.HIGHRISES[1], P.TOP])
	else:
		var P: GDScript = load("res://scripts/draft24/d24_plan.gd")
		for e: Array in [[21, 0, 0], [21, 2, 2], [21, 1, 0], [21, 0, 1], [20, 0, 0], [20, 2, 0]]:
			var r: Rect2 = P.plot(e[0], e[1], e[2])
			var y: float = w._floor(Vector3(r.get_center().x, 6.0, r.get_center().y), 4.0, 5.0)
			if y > 3.0:
				roofs.append(["block %d %d%d, %.1f m" % [e[0], e[1], e[2], y], r, y])
	var only := OS.get_cmdline_user_args()[-1]
	if only.is_valid_int():
		roofs = [roofs[int(only)]]
	if "show" in OS.get_cmdline_user_args():      # (with -w: pictures of the way over and down, from the side)
		await _show(roofs[0])
		return
	for q: Array in roofs:
		for e: Array in s.get("island" if not port else "port")._sides(q[1]):
			var x: Vector3 = Vector3.UP.cross(e[1])
			for run: bool in [false, true]:
				for u: float in ([-0.45, 0.35] if run else [0.35]):
					await _one(q[0], e[0] + x * u * e[2], e[1], q[2], run)
	for k: String in result:
		print("TW  %s: %s" % [k, result[k]])
	for b: String in bad:
		print("TW  STUCK ", b)
	print("TW  deadly falls: %d" % hurt[0])
	done(bad.is_empty(), "%d stuck" % bad.size())


func _show(q: Array) -> void:
	var e: Array = s.get("port" if "port" in OS.get_cmdline_user_args() else "island")._sides(q[1])[3]
	var x: Vector3 = Vector3.UP.cross(e[1])
	var edge: Vector3 = e[0] + x * -0.2 * e[2]
	w.put(Vector3(edge.x, q[2] + 0.05, edge.z) - e[1] * 1.6, atan2(-e[1].x, -e[1].z))
	var c := Camera3D.new()
	s.add_child(c)
	c.fov = 55
	c.environment = w.cam.environment
	w.ui.visible = false
	w.stick = Vector2(0, -1)
	await secs(0.8)
	w.stick = Vector2.ZERO
	w._look_for = 0.0
	await secs(0.1)
	w.act()
	for i in 12:
		c.position = edge + x * 5.0 + e[1] * 2.5 + Vector3.UP * (w.at.y + 1.6)
		c.look_at(edge + e[1] * 0.6 + Vector3.UP * (w.at.y + 0.9))
		if not "game" in OS.get_cmdline_user_args():
			c.make_current()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.resize(640, 360)
		im.save_jpg("res://.godot/quick_test/pictures/rim_%02d.jpg" % i, 0.88)
		await secs(0.16)
	done(true, "pictures")


func _one(named: String, edge: Vector3, out: Vector3, y: float, run: bool) -> void:
	var from := edge - out * (4.0 if run else 1.6)
	from.y = y + 0.05
	if not w._fits(from) or w._floor(from, 0.5, 0.5) == -INF:
		return
	w.put(from, atan2(-out.x, -out.z))
	w.sprint = false
	await secs(0.15)
	var rim := -INF
	for deep: float in [0.05, 0.15, 0.25]:
		rim = maxf(rim, w._floor(edge - out * deep + Vector3.UP * y, 1.6, 0.4) - y)
	w.stick = Vector2(0, -1)
	w.sprint = run
	await secs(1.1)
	var by_himself := "over" if (w.at - edge).dot(out) > 0.2 else "stays"
	var pressed := ""
	if by_himself == "stays":
		w.stick = Vector2(0, -0.6)
		w._look_for = 0.0
		await secs(0.1)
		var text := str(w.action.get("text", "-"))
		w.act()
		await until(func() -> bool: return not w.busy, 3.0)
		pressed = ", button %s: %s" % [text, "over" if (w.at - edge).dot(out) > 0.2 else "stays"]
	w.stick = Vector2.ZERO
	w.sprint = false
	await until(func() -> bool: return not w.busy and w.body.is_on_floor(), 4.0)
	await secs(0.2)
	# Can he get away from here? In one of four directions, 0.8 m.
	var free := 0.0
	var at: Vector3 = w.at
	for k in 4:
		var a: Vector3 = w.at
		w.stick = Vector2(0, 1).rotated(k * PI / 2)
		await secs(0.55)
		await until(func() -> bool: return not w.busy, 3.0)
		free = maxf(free, ((w.at - a) * Vector3(1, 0, 1)).length())
		if free > 0.6:
			break
	w.stick = Vector2.ZERO
	var key := "%s, wall %.2f, %s: %s%s" % [named, rim, "RUN" if run else "walk", by_himself, pressed]
	result[key] = int(result.get(key, 0)) + 1
	print("TR  %s; from %v to %v, %s" % [key, edge.snapped(Vector3.ONE * 0.1), at.snapped(Vector3.ONE * 0.1), load("res://scripts/draft37/d37_rim.gd").why])
	if free < 0.6 or not w.body.is_on_floor():
		bad.append("%s at %v (edge %v), moved %.2f, floor %s" % [key, at.snapped(Vector3.ONE * 0.01), edge.snapped(Vector3.ONE * 0.1), free, w.body.is_on_floor()])

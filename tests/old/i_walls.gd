extends "res://tests/checks/check.gd"
## The buildings upgrade: can one still go up the houses of block 21 (or of each block whose number is a word) as before? At every half metre of its outer walls: does D24Moves find a way up,
## and does a rebel (D36Runner) find a way from the road on to the roof; and are the things on the roofs free of token boxes. Word: off = without the kit
func _go() -> void:
	skip_the_start()
	if "off" in OS.get_cmdline_user_args():
		config.override("d37_kit", "enabled", false)
	change_scene_to_file("res://scenes/island.tscn")
	await until(func() -> bool: return current_scene and current_scene.get("ready_"), 90.0)
	var s: Node = current_scene
	await secs(0.5)
	s.walk.keyboard = false
	var plan: GDScript = load("res://scripts/draft24/d24_plan.gd")
	for word in OS.get_cmdline_user_args():
		if word.is_valid_int():
			await _one(s, plan, int(word))
	done(true, "measured")


func _one(s: Node, plan: GDScript, number: int) -> void:
	var b: Rect2 = plan.block(number)
	var up := 0
	var beside := 0
	var no := {}
	var all := 0
	for e: Array in s.island._sides(b):
		var x: Vector3 = Vector3.UP.cross(e[1])
		var u: float = -e[2] + 0.6
		while u < e[2] - 0.5:
			var w: Vector3 = e[0] + x * u
			u += 0.5
			s.walk.at = w + e[1] * 2.4
			var h: Dictionary = s.walk._ray(w + e[1] * 2.4 + Vector3.UP, w - e[1] * 0.5 + Vector3.UP)
			if h.is_empty():      # (an alley)
				continue
			all += 1
			var j: Dictionary = s.moves._in_the_way(w, -e[1])
			var way: Dictionary = {} if not j.is_empty() and not j["step"] else s.moves._way_up(w, -e[1], j)
			if way.is_empty():
				var why: String = s.moves.why if j.is_empty() or j["step"] else "balcony, lamp or shop"
				no[why] = int(no.get(why, 0)) + 1
			elif j.is_empty():
				up += 1
			else:
				beside += 1
	print("TW  block %d %s: %d places at the walls: %d straight up, %d over an awning, not: %s" % [number, plan.kind(number), all, up, beside, no])
	var good := 0
	var tried := 0
	var runner: RefCounted = null
	if s.crew.mates.is_empty() or not s.crew.mates.any(func(m: Node) -> bool: return m.get("runner") != null):
		for r in s.quests.rebels:
			s.crew.join(r)
		await secs(1.0)
	for m in s.crew.mates if "mates" in s.crew else s.watch.story.mates:
		if m.get("runner"):
			runner = m.runner
	if runner:
		for c in 3:
			for r in 3:
				if c == 1 and r == 1:
					continue
				var p: Rect2 = plan.plot(number, c, r)
				var mid := p.get_center()
				var y: float = runner.top(Vector3(mid.x, 0, mid.y))
				for from: Vector3 in [Vector3(mid.x, 0, b.position.y - 3.0), Vector3(mid.x, 0, b.end.y + 3.0), Vector3(b.position.x - 3.0, 0, mid.y), Vector3(b.end.x + 3.0, 0, mid.y)]:
					tried += 1
					var ok: bool = runner._plan(from, Vector3(mid.x, y, mid.y))["cost"] < INF
					good += int(ok)
					if not ok and "ways" in OS.get_cmdline_user_args():
						print("TV  block %d house %d %d (roof %.1f): no way from %v" % [number, c, r, y, from])
	print("TW  rebels: %d of %d ways from the road on to the roofs" % [good, tried])
	var bad := 0
	for q: Vector3 in s.island.hides:
		if b.has_point(Vector2(q.x, q.z)) and not s.walk._fits(q + Vector3.UP * 0.05):
			bad += 1
	print("TW  places for token boxes inside something: %d" % bad)

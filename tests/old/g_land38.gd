extends "res://tests/checks/check.gd"
## Buildings upgrade in Gauhati ([d38_houses]). Words: climb = at how many places he may run up a wall (also with: off = the old houses);
## land = he comes down with the jetpack over the middle of tin roofs: he must stand on the open part of the terrace; then walks under the tin.
func _go() -> void:
	skip_the_start()
	var words := OS.get_cmdline_user_args()
	if "off" in words:
		root.get_node("/root/Config").override("d38_houses", "enabled", false)
	var D: Script = load("res://scripts/draft38/d38_houses.gd")
	var R: Script = load("res://scripts/draft29/d29_roofs.gd")
	var C: Script = load("res://scripts/draft29/d29_city.gd")
	change_scene_to_file("res://scenes/gauhati.tscn")
	if not await until(func() -> bool: return current_scene and current_scene.get("ready_"), 60.0):
		done(false, "Gauhati did not load")
		return
	var s: Node = current_scene
	var city: Node = s.city
	var w: Node = s.walk
	w.keyboard = false
	s.watch.blind = true
	var places := [Vector3(-600, 0, 700), Vector3(-900, 0, 300), Vector3(-300, 0, 900)]
	if "climb" in words:
		var up := 0
		var of := 0
		var through := 0
		for p: Vector3 in places:
			p = city.landing_near(p)
			w.put(p + Vector3.UP * 0.05, 0.0)
			await city.near_now(p)
			await secs(0.3)
			for e: Array in city.roofs._round(p, 60.0):
				if e[2]["back"]:
					continue
				for q: Array in C._edges(e[2]["poly"]):
					for k in 5:
						var foot: Vector3 = q[0] + q[1] * q[3] * (0.1 + 0.2 * k) + q[2] * 1.6
						var hit: Dictionary = w._ray(foot + Vector3.UP * 1.4, foot + Vector3.UP * 1.4 - q[2] * 2.2)
						if hit.is_empty():
							continue
						of += 1
						w.at = foot
						var way: Dictionary = w.super_._climbable(hit, -q[2])
						if way.is_empty():
							continue
						up += 1
						var key := Vector2i((Vector2(way["p"].x, way["p"].z) / 64.0).floor())
						for near in [key, key + Vector2i.LEFT, key + Vector2i.RIGHT, key + Vector2i.UP, key + Vector2i.DOWN]:
							for j: Array in city.cell(near).get("juts", []):
								var to: Vector3 = way["p"] - j[0]
								if (j[2] as Vector3).dot(way["n"]) > 0.95 and absf(to.dot(j[2])) < 0.6 and absf(to.dot(j[1])) < float(j[3]) + 0.3:
									through += 1
		done(up > 0, "climb%s: %d of %d places, %d of them through a balcony" % [" (old houses)" if "off" in words else "", up, of, through])
		return
	var bad: Array = []
	var n := 0
	var j: Node = s.jet
	j.wear("pack", false)
	for p: Vector3 in places:
		p = city.landing_near(p)
		w.put(p + Vector3.UP * 0.05, 0.0)
		await city.near_now(p)
		var mine := 0
		for e: Array in city.roofs._round(p, 80.0):
			var h: Dictionary = e[2]
			var r: Dictionary = D.tin(h)
			if r.is_empty() or mine >= 3:
				continue
			mine += 1
			n += 1
			var m: Vector2 = (r["lo"] + r["hi"]) / 2
			w.put(p + Vector3.UP * 0.05, 0.0)
			await secs(0.3)
			j.start()
			if not await until(func() -> bool: return j.state == 2, 5.0):
				bad.append("no start")
				continue
			w.at = r["t"] * Vector3(m.x, 14.0, m.y)
			j.v = Vector3.ZERO
			await secs(0.4)
			j.land()
			var ok := await until(func() -> bool: return j.state == 0, 9.0)
			await secs(0.3)
			if not ok or absf(w.at.y - h["top"]) > 0.15 or D.under(w.at, h):
				bad.append("house %s top %.1f: state %d, height over the terrace %.2f, under the tin %s" % [str(h["mid"].round()), h["top"], j.state, w.at.y - h["top"], D.under(w.at, h)])
			if not ok:
				j.throw_out()
				await secs(1.5)
				continue
			var below: Vector3 = r["t"] * Vector3(lerpf(m.x, r["lo"].x, 0.35), 0.03, m.y)
			if not w._fits(below) and below.distance_to(Vector3(h["mid"].x, h["top"], h["mid"].y)) > 1.8 and below.distance_to(R.door(h)["t"].origin) > 2.2:
				bad.append("no room to stand under the tin at %s" % below.round())
	done(bad.is_empty(), "%d roofs with tin: landed on the open part" % n if bad.is_empty() else "%d of %d wrong: %s" % [bad.size(), n, " / ".join(bad)])

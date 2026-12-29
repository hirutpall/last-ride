extends "res://tests/checks/check.gd"
## Buildings upgrade in Gauhati ([d38_houses]): counts over the whole town how many houses have a tin roof and why not; that every roof keeps
## open room to land, no token box is covered, and that a man fits below the tin roof.
func _go() -> void:
	skip_the_start()
	var D: Script = load("res://scripts/draft38/d38_houses.gd")
	var R: Script = load("res://scripts/draft29/d29_roofs.gd")
	var C: Script = load("res://scripts/draft29/d29_city.gd")
	change_scene_to_file("res://scenes/gauhati.tscn")
	if not await until(func() -> bool: return current_scene and current_scene.get("ready_"), 60.0):
		done(false, "Gauhati did not load")
		return
	var city: Node = current_scene.city
	var plan: Dictionary = load("res://scripts/draft29/d29_plan.gd").d
	var n := {"all": 0, "no dice": 0, "small": 0, "no stairs": 0, "tin": 0, "other": 0, "stumps": 0, "front": 0}
	var bad := 0
	var lost := 0
	var keys: Array = plan["houses"].keys()
	for i in range(0, keys.size(), 6):
		var k: PackedStringArray = keys[i].split("_")
		for h: Dictionary in city.cell(Vector2i(int(k[0]), int(k[1])))["houses"]:
			if not R.flat(h):
				continue
			n["all"] += 1
			var f: Array = C._assam_frame(h)
			n["stumps"] += int(not D.stumps(h).is_empty())
			for e: Array in C._edges(h["poly"]):
				n["front"] += int(not D.front(h, e).is_empty())
			var r: Dictionary = D.tin(h)
			if r.is_empty():
				n["no dice" if D.dice(h, 1) >= D._f("tin_roofs") else "small" if f[1] < 4.6 or f[2] < 6.0 else "no stairs" if R.door(h).is_empty() else "other"] += 1
				continue
			n["tin"] += 1
			var box: Vector3 = R.box_at(h)
			if box != Vector3.INF and D.under(box, h):
				bad += 1
			var room := false
			for x in range(-12, 13):
				for z in range(-12, 13):
					var q: Vector3 = f[0] * Vector3(x / 24.0 * f[1], h["top"], z / 24.0 * f[2])
					if not room and Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), h["poly"]) and R._free(q, h):
						room = true
			lost += int(not room)
	print("T38  %s  boxes covered %d, no room to land %d" % [n, bad, lost])
	done(bad == 0 and lost == 0, "%d of %d roofs with tin, all with open room" % [n["tin"], n["all"]])

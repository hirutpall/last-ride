class_name D41Spread
extends RefCounted
## Draft 41: the 100 men of the port (D36Hundred) stand all over it from the beginning, one in each square of the field, a few wait in the
## houses. Only the nearest are drawn (D36Watch._worth). Numbers: [d41_spread].


static func on() -> bool:
	return Config.has_value("d41_spread", "enabled") and bool(Config.value("d41_spread", "enabled"))


static func p_(key: String) -> float:
	return float(Config.value("d41_spread", key))


## `n` rounds: [[place, seconds, look, what he does], ...].
static func rounds(w: D22Watch, n: int, clear: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p_("seed"))
	var r := w.palace.routes
	var home := r.piece(0, r.cell(0, D36Plan.INSIDE))
	var field: Rect2 = Config.value("d41_spread", "field")
	var side := sqrt(field.get_area() / n)
	var out: Array = []
	var used: Array[Vector3] = []
	var free := p_("free")
	while out.size() < n and side > 4.0:      # (houses and containers are in the way: smaller squares until there are enough)
		out.clear()
		used.clear()
		var x := field.position.x + side / 2
		while x < field.end.x:
			var z := field.position.y + side / 2
			while z < field.end.y:
				var p := _place(r, home, Vector3(x, 0, z), side * 0.32, rng)
				z += side
				if p == Vector3.INF or D36Plan.HANGAR.grow(1.0).has_point(Vector2(p.x, p.z)) or clear.any(func(c: Vector3) -> bool: return c.distance_to(p) < free) or used.any(func(o: Vector3) -> bool: return o.distance_to(p) < 3.0):
					continue
				used.append(p)
				out.append(p)
			x += side
		side -= 0.5
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	var list: Array = []
	for p: Vector3 in out.slice(0, n):
		var look := w._open_way(rng, p)
		var one: Array = [[p, rng.randf_range(4.0, 8.0), look, ["stand", "smoke", "stand", "phone", "check"][list.size() % 5]]]
		if list.size() % 3 != 0:      # (two of three walk to and fro)
			var q := _place(r, home, p + Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(6.0, 10.0), 2.0, rng)
			if q != Vector3.INF and not clear.any(func(c: Vector3) -> bool: return c.distance_to(q) < free) and w.clear_line(0, p, q):
				one.append([q, rng.randf_range(3.0, 7.0), w._open_way(rng, q), "stand"])
		list.append(one)
	while list.size() < n:
		list.append(list[rng.randi() % list.size()])
	return list


static func _place(r: D22Routes, home: int, p: Vector3, off: float, rng: RandomNumberGenerator) -> Vector3:
	for k in 6:
		var c := r.cell(0, p + Vector3(rng.randf_range(-off, off), 0, rng.randf_range(-off, off)), 3)
		if c.x != 9999 and r.piece(0, c) == home:
			return r.place(0, c)
	return Vector3.INF

class_name D29Commerce
extends Node3D
## Draft 29.5: the corner of the story: Rajgarh Road, its link road to Commerce Point, the railway at its end. All at its true size
## (docs/gauhati_map/convert.py: "lot" gives every plot its place). Built after the street as it is, with invented names on the signs.
##   _railway   three tracks through the whole city, level crossings, the old wall beside them with a hole at the end of Rajgarh Road
##   _median    the black and white wall with bushes between the two halves of Rajgarh Road and R.G. Baruah Road
##   _music     the old three-storey row opposite the link road; on its terrace the door of the music school, one can go in (`room`)
##   _corner .. the other houses, each on its plot; _house is what they have in common
## Numbers, names, switches: [d29_commerce].

const COL := {"mould": Color(0.62, 0.6, 0.42, 0.85), "old": Color(0.5, 0.47, 0.41, 0.85), "sky": Color(0.55, 0.63, 0.78, 0.25), "violet": Color(0.36, 0.37, 0.6, 0.25), "rose": Color(0.72, 0.4, 0.36, 0.85),
	"cream2": Color(0.8, 0.73, 0.52, 0.25), "clean": Color(0.86, 0.86, 0.84, 0.25), "ash": Color(0.42, 0.41, 0.38, 0.25), "tan": Color(0.73, 0.64, 0.46, 0.85), "mint": Color(0.68, 0.78, 0.66, 0.25), "bark": Color(0.36, 0.25, 0.17, 0.85),
	"pane": Color(0.1, 0.12, 0.2, D29Look.GLASS), "ballast": Color(0.38, 0.34, 0.3, D29Look.TAR), "sleeper": Color(0.52, 0.5, 0.47, 1), "rail": Color(0.42, 0.33, 0.27, 1), "kerb": Color(0.86, 0.85, 0.8, 1), "black": Color(0.06, 0.06, 0.06, 1),
	"net": Color(0.12, 0.5, 0.26, 1), "panel": Color(0.62, 0.42, 0.16, 0.55), "van": Color(0.82, 0.82, 0.79, 1), "cane": Color(0.7, 0.55, 0.32, 0.55), "sheet": Color(0.62, 0.61, 0.56, 1), "brass": Color(0.85, 0.65, 0.25, 1)}

var pl: D29Places
var g: D29Shapes
var room := Transform3D()      # the music school: the floor before its stage, z = to the door
var _rng := RandomNumberGenerator.new()
var _sign := 0


static func v_(key: String) -> Variant:
	return Config.value("d29_commerce", key)


static func on(key: String) -> bool:
	return Config.has_value("d29_commerce", key) and bool(Config.value("d29_commerce", key))


func build(p: D29Places) -> void:
	pl = p
	_rng.seed = 1149
	var t := Time.get_ticks_msec()
	if on("railway") and D29Plan.d.has("rails"):
		_railway()
	if not on("enabled"):
		return
	_median("Rajgarh Road", "unclassified", 0.8, -INF)
	_median("Radha Gobinda Baruah Road", "secondary", 0.34, 1120.0)
	for part: Callable in [_music, _bungalow, _corner, _garden, _phones, _stairs, _white, _bakery, _green, _tiles, _grey, _hedge, _stand, _net, _brown, _wall, _cafe, _shutters, _college]:
		var s := D29Plan.site(String(part.get_method()).substr(1))
		if s.is_empty():
			continue
		g = pl.shapes().paints(COL)
		g.frame = D29Places.frame_of(s)
		part.call(g.frame, float(s["w"]), float(s["d"]))
		g.frame = Transform3D()
		var m := g.node(float(v_("far")))
		m.name = String(part.get_method()).substr(1).capitalize()
		add_child(m)
	print("[D29Commerce] Rajgarh Road and the railway in %d ms (d29_commerce.gd; [d29_commerce])" % (Time.get_ticks_msec() - t))


func _text(f: Transform3D, s: String, at: Vector3, size: float, c: Color, turn := 0.0) -> void:
	var l := Label3D.new()
	l.text = s
	l.font_size = 64
	l.pixel_size = size / 64.0
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.transform = f * Transform3D(Basis(Vector3.UP, turn), at)
	l.visibility_range_end = 90.0
	add_child(l)


# --- the railway ------------------------------------------------------------------------------------------------------------------------

func _railway() -> void:
	var cross: Array = D29Plan.d["crossing"]
	var low := func(p: Vector3) -> float:      # the bed is flat where a road goes over it
		var y := 1.0
		for c: Array in cross:
			y = minf(y, clampf((Vector2(p.x - c[0], p.z - c[1]).length() - float(c[2]) / 2 - 1.5) / 6.0, 0.0, 1.0))
		return y
	var parts := {}
	var hard := D29Shapes.new().paints({"a": Color.WHITE})
	for t: Array in D29Plan.d["rails"]:
		var pts: Array = t.map(func(q: Array) -> Vector3: return Vector3(q[0], 0, q[1]))
		for i in range(1, pts.size()):
			var a: Vector3 = pts[i - 1]
			var b: Vector3 = pts[i]
			var k := Vector2i((Vector2(a.x, a.z) / 96.0).floor())
			if not parts.has(k):
				parts[k] = [pl.shapes().paints(COL), pl.shapes().paints(COL)]
			var s: D29Shapes = parts[k][0]
			var d: D29Shapes = parts[k][1]
			var way := (b - a).normalized()
			var c := way.cross(Vector3.UP)
			var ya := Vector3.UP * (0.02 + 0.3 * float(low.call(a)))
			var yb := Vector3.UP * (0.02 + 0.3 * float(low.call(b)))
			for u: D29Shapes in [s, hard]:
				var m := "ballast" if u == s else "a"
				u.quad(m, a - c * 1.55 + ya, a + c * 1.55 + ya, b + c * 1.55 + yb, b - c * 1.55 + yb)
				for q: float in [-1.0, 1.0]:
					var e := [a + c * q * 2.3, a + c * q * 1.55 + ya, b + c * q * 1.55 + yb, b + c * q * 2.3]
					if q > 0.0:
						e.reverse()
					u.quad(m, e[0], e[1], e[2], e[3])
			for q: float in [-0.84, 0.84]:
				s.bar("rail", a + c * q + ya + Vector3.UP * 0.1, b + c * q + yb + Vector3.UP * 0.1, 0.08, 0.16)
			var n := int(a.distance_to(b) / 0.72)
			for j in n:
				var o := a.lerp(b, (j + 0.5) / n) + ya.lerp(yb, (j + 0.5) / n) + Vector3.UP * 0.025
				d.quad("sleeper", o - c * 1.3 - way * 0.12, o + c * 1.3 - way * 0.12, o + c * 1.3 + way * 0.12, o - c * 1.3 + way * 0.12)
	for k: Vector2i in parts:
		var m := (parts[k][0] as D29Shapes).node(340.0, false)
		m.name = "Rails_%d_%d" % [k.x, k.y]
		add_child(m)
		add_child((parts[k][1] as D29Shapes).node(float(v_("sleepers")), false))
	pl.city.solid_faces(hard.faces())
	# At the crossings: planks, a barrier that stands open on both sides, a post with a cross.
	g = pl.shapes().paints(COL)
	var done: Array = []
	for c: Array in cross:
		var at := Vector3(c[0], 0, c[1])
		var f := Transform3D(Basis(Vector3.UP, c[3]), at)
		g.frame = f
		g.block("bark", Vector3(float(c[2]) + 0.4, 0.04, 1.4), Vector3(0, 0.1, 0))
		if done.any(func(q: Vector3) -> bool: return q.distance_to(at) < 26.0):
			continue
		done.append(at)
		for s: float in [-1.0, 1.0]:
			var o := Vector3(s * (float(c[2]) / 2 + 1.1), 0, s * 9.0 - 3.0)
			g.block("black", Vector3(0.4, 1.1, 0.4), o + Vector3.UP * 0.55)
			for i in 6:
				g.bar("fresh" if i % 2 else "white", o + Vector3(-s * i * 0.1, 1.0 + i * 0.9, 0), o + Vector3(-s * (i + 1) * 0.1, 1.9 + i * 0.9, 0), 0.1)
			pl.hard(f, Vector3(0.4, 1.4, 0.4), o + Vector3.UP * 0.7)
	g.frame = Transform3D()
	add_child(g.node(200.0))
	_rail_wall()


## An old brick wall between the houses of Rajgarh Road and the tracks; at the end of the road there is a hole in it.
func _rail_wall() -> void:
	var s := D29Plan.site("shutters")
	if s.is_empty():
		return
	g = pl.shapes().paints(COL)
	var track: Array = D29Plan.d["rails"][0]
	var x0: float = s["c"][0] - 210.0
	for i in range(1, track.size()):
		var a := Vector3(track[i - 1][0], 0, track[i - 1][1] + 9.0)
		var b := Vector3(track[i][0], 0, track[i][1] + 9.0)
		if a.x < x0 and b.x < x0 or a.x > s["c"][0] + 48.0:
			continue
		if a.x > b.x:
			var x := a
			a = b
			b = x
		var way := (b - a).normalized()
		var bas := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		var l := a.distance_to(b)
		var n := 4
		for k in n:
			var m := a + way * l * (k + 0.5) / n
			var hole := absf(m.x - (float(s["c"][0]) - 16.0)) < float(v_("hole")) / 2
			if hole or pl.city.on_road(m) > -0.4 or D29Plan.deck_height(m, 0.5) >= 0.0 and D29Plan.deck_height(m, 0.5) < 3.0:
				if hole:
					for q in 5:
						g.box("bark" if q % 2 else "terra", Vector3(0.3, 0.16, 0.2), m + Vector3(_rng.randf_range(-1, 1), 0.08, _rng.randf_range(-0.7, 0.7)), Basis(Vector3.UP, q * 1.3))
				continue
			var h := 2.1 + 0.12 * sin(m.x * 1.7)
			g.box("old" if int(m.x / 11.0) % 3 else "terra", Vector3(l / n + 0.02, h, 0.24), m + Vector3.UP * h / 2, bas)
			g.box("ash", Vector3(l / n + 0.02, 0.09, 0.34), m + Vector3.UP * (h + 0.04), bas)
			pl.city.solid(Vector3(l / n + 0.02, h + 0.1, 0.26), m + Vector3.UP * h / 2, bas)
	add_child(g.node(200.0))


# --- the street ---------------------------------------------------------------------------------------------------------------------------

## The wall between two one-way roads of that name that run side by side: kerbs in black and white, earth, bushes, lamps.
func _median(name_: String, kind: String, h: float, below: float) -> void:
	var all: Array = D29Plan.d["roads"].filter(func(r: Dictionary) -> bool: return r["name"] == name_ and r["k"] == kind and r["one"] and not r["deck"])
	if all.size() < 2:
		return
	g = pl.shapes().paints(COL)
	var w := float(all[0]["w"])
	var lines: Array = all.map(func(r: Dictionary) -> PackedVector3Array: return D29Plan.line(r))
	var place := D29Plan.site("music")
	var n := 0
	for i in lines.size():
		var pts: PackedVector3Array = lines[i]
		for k in range(1, pts.size()):
			var l := pts[k].distance_to(pts[k - 1])
			for j in int(l / 2.0):
				var p := pts[k - 1].lerp(pts[k], (j + 0.5) / maxf(floorf(l / 2.0), 1.0))
				if Vector2(p.x - place["c"][0], p.z - place["c"][1]).length() > float(v_("median_far")) or p.z < below:
					continue
				var way := (pts[k] - pts[k - 1]).normalized()
				var o := Vector3.INF      # the nearest place of the way back
				for m in lines.size():
					var q: PackedVector3Array = lines[m]
					if m == i:
						continue
					for e in range(1, q.size()):
						if (q[e] - q[e - 1]).normalized().dot(way) > -0.7:
							continue
						var c := Geometry3D.get_closest_point_to_segment(p, q[e - 1], q[e])
						if c.distance_to(p) < o.distance_to(p):
							o = c
				var d := o.distance_to(p) if o != Vector3.INF else 99.0
				if d < w + 0.9 or d > w + 6.0 or i > 0 and o.x > p.x:      # (each piece once: from the western way)
					continue
				if o.x < p.x:
					continue
				var mid := (p + o) / 2
				var half := minf((d - w) / 2 - 0.3, 1.3)
				if half < 0.22 or pl.city.on_road(mid) > -0.12 or D29Plan.deck_height(mid, 0.8) >= 0.0 or _side_road(mid, name_):
					continue
				var bas := Basis(way.cross(Vector3.UP), Vector3.UP, -way)
				n += 1
				for s: float in [-1.0, 1.0]:
					g.box("kerb" if n % 2 else "black", Vector3(0.2, h, 2.02), mid + bas.x * s * (half - 0.1) + Vector3.UP * h / 2, bas)
				g.box("soil", Vector3(half * 2 - 0.36, h - 0.06, 2.02), mid + Vector3.UP * (h - 0.06) / 2, bas)
				pl.city.solid(Vector3(half * 2, h, 2.02), mid + Vector3.UP * h / 2, bas)
				if n % 2 == 0:
					_bush(mid + Vector3.UP * (h + 0.35), Vector3(minf(half * 1.7, 1.1), 0.9, 1.5), 12)
				if n % 16 == 5:
					g.post("steel", 0.09, 8.2, mid, 7, 0.06)
					for s: float in [-1.0, 1.0]:
						g.bar("steel", mid + Vector3.UP * 8.1, mid + Vector3.UP * 8.5 + bas.x * s * 1.9, 0.07)
						g.box("white", Vector3(0.6, 0.09, 0.22), mid + Vector3.UP * 8.5 + bas.x * s * 2.1, bas)
	var m := g.node(260.0)
	m.name = "Median" + name_.replace(" ", "").replace(".", "")
	add_child(m)


func _side_road(p: Vector3, not_: String) -> bool:
	for r: Dictionary in D29Plan.d["roads"]:
		if r["deck"] or r["name"] == not_:
			continue
		var q: PackedVector3Array = D29Plan.line(r)
		for e: Vector3 in [q[0], q[-1]]:
			if e.distance_to(p) < 9.0 and float(r["w"]) > 6.0:
				return true
	return false


func _bush(at: Vector3, size: Vector3, many: int, flowers := 0.0) -> void:
	g.block("leaf", size * 0.6, at, _rng.randf())
	for i in many:
		var p := at + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * size / 2
		var u := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1, 1)).normalized() * _rng.randf_range(0.14, 0.34)
		var v := u.cross(Vector3(_rng.randf_range(-1, 1), 1, _rng.randf_range(-1, 1))).normalized() * 0.18
		g.quad("pink" if _rng.randf() < flowers else ("leaf" if i % 3 else "green"), p - u, p - v, p + u, p + v, true)


## Scooters and motorbikes side by side from `a` on, their front towards the houses.
func _bikes(f: Transform3D, a: Vector3, many: int, gap := 0.95) -> void:
	var keep := g.frame
	for i in many:
		var c: String = ["fresh", "black", "blue", "steel", "black", "white", "rust"][_rng.randi() % 7]
		g.frame = f * Transform3D(Basis(Vector3.UP, PI + _rng.randf_range(0.1, 0.35)), a + Vector3(i * gap, 0, _rng.randf_range(-0.2, 0.2)))
		for z: float in [-0.62, 0.62]:
			g.cyl("black", 0.27, 0.13, g.frame * Vector3(0, 0.27, z), "x", 10)
		g.block(c, Vector3(0.3, 0.34, 0.75), Vector3(0, 0.58, -0.38))
		g.block("black", Vector3(0.28, 0.12, 0.78), Vector3(0, 0.8, -0.3))
		g.block(c, Vector3(0.34, 0.1, 0.42), Vector3(0, 0.32, 0.2))
		g.bar(c, Vector3(0, 0.34, 0.6), Vector3(0, 1.0, 0.36), 0.3, 0.1)
		g.bar("black", Vector3(-0.33, 1.04, 0.32), Vector3(0.33, 1.04, 0.32), 0.05)
		g.block("white", Vector3(0.16, 0.13, 0.08), Vector3(0, 0.92, 0.47))
	g.frame = keep
	pl.hard(f, Vector3(many * gap, 0.95, 1.5), a + Vector3((many - 1) * gap / 2, 0.47, 0))


## A white share taxi that waits.
func _van(f: Transform3D, t: Transform3D, old := false) -> void:
	var keep := g.frame
	g.frame = f * t
	var c := "sheet" if old else "van"
	g.block(c, Vector3(1.5, 0.7, 3.5), Vector3(0, 0.72, 0))
	g.block(c, Vector3(1.42, 0.12, 2.9), Vector3(0, 1.86, -0.2))
	g.block("pane", Vector3(1.4, 0.72, 2.7), Vector3(0, 1.42, -0.2))
	g.quad("pane", Vector3(-0.68, 1.08, 1.62), Vector3(0.68, 1.08, 1.62), Vector3(0.64, 1.8, 1.2), Vector3(-0.64, 1.8, 1.2))
	for x: float in [-0.7, 0.7]:
		for z: float in [-1.6, -0.5, 0.55]:
			g.block(c, Vector3(0.07, 0.75, 0.1), Vector3(x, 1.42, z))
		for z: float in [-1.15, 1.2]:
			g.cyl("black", 0.27, 0.18, g.frame * Vector3(x, 0.27, z), "x", 10)
	g.block("yellow", Vector3(1.53, 0.09, 3.3), Vector3(0, 0.86, 0))
	g.block("black", Vector3(1.4, 0.2, 0.12), Vector3(0, 0.45, 1.74))
	for x: float in [-0.55, 0.55]:
		g.block("white", Vector3(0.24, 0.17, 0.06), Vector3(x, 0.78, 1.76))
	g.frame = keep
	pl.hard(f * t, Vector3(1.55, 1.9, 3.6), Vector3(0, 0.95, 0))


## A railing between two places.
func _rail(f: Transform3D, a: Vector3, b: Vector3, h := 1.0, mat := "steel", thin := true) -> void:
	var l := a.distance_to(b)
	var way := (b - a) / l
	for y: float in [0.5, 1.0]:
		g.bar(mat, a + Vector3.UP * h * y, b + Vector3.UP * h * y, 0.05)
	for i in int(l / (0.35 if thin else 1.4)) + 1:
		g.bar(mat, a + way * minf(i * (0.35 if thin else 1.4), l), a + way * minf(i * (0.35 if thin else 1.4), l) + Vector3.UP * h, 0.035 if thin else 0.06)
	pl.city.solid(Vector3(l, h, 0.1), f * ((a + b) / 2 + Vector3.UP * h / 2), f.basis * Basis(way, Vector3.UP, way.cross(Vector3.UP)))


## Stairs up to height `h`, coming down towards +z from `at` (their upper edge); a ramp is solid under them.
func _steps(f: Transform3D, at: Vector3, w: float, h: float) -> void:
	var n := maxi(2, ceili(h / 0.17))
	for i in n:
		g.block("stone", Vector3(w, h * (n - i) / n, 0.3), at + Vector3(0, h * (n - i) / n / 2, 0.15 + i * 0.3))
	var z := n * 0.3
	var p := PackedVector3Array()
	for x: float in [-w / 2, w / 2]:
		for q: Vector3 in [Vector3(x, h, 0), Vector3(x, 0, 0), Vector3(x, 0, z + 0.1)]:
			p.append(f * (at + q))
	pl.city.solid_points(p)


## The front of a house: `x` from..to, `y` its foot, `z` its plane; `kinds` from below: shop, shut, win, glass, balcony, open, blind.
func _front(x0: float, x1: float, y: float, z: float, high: float, bays: int, kinds: Array, trim := "clean") -> void:
	var w := (x1 - x0) / bays
	for n in kinds.size():
		var u := y + n * high
		var kind: String = kinds[n]
		if kind == "glass":
			g.block("pane", Vector3(x1 - x0 - 0.7, high * 0.52, 0.1), Vector3((x0 + x1) / 2, u + high * 0.55, z + 0.02))
			for i in int((x1 - x0) / 1.1):
				g.block(trim, Vector3(0.06, high * 0.52, 0.14), Vector3(x0 + 0.9 + i * 1.1, u + high * 0.55, z + 0.03))
			g.block(trim, Vector3(x1 - x0 - 0.6, 0.06, 0.16), Vector3((x0 + x1) / 2, u + high * 0.62, z + 0.03))
			g.block(trim, Vector3(x1 - x0, 0.14, 0.4), Vector3((x0 + x1) / 2, u + 0.05, z + 0.15))
			continue
		for i in bays:
			var c := Vector3(x0 + (i + 0.5) * w, u, z)
			match kind:
				"shop", "shut":
					var open := kind == "shop" and _rng.randf() < 0.72
					g.block("dark", Vector3(w - 0.5, 2.5, 0.06), c + Vector3(0, 1.3, 0.02))
					if open:
						for k in 3:
							g.block("wood", Vector3(w - 0.7, 0.05, 0.3), c + Vector3(0, 0.75 + k * 0.6, 0.12))
							for q in int((w - 0.8) / 0.32):
								g.block(["fresh", "yellow", "blue", "white", "green", "orange", "pink"][_rng.randi() % 7], Vector3(0.24, _rng.randf_range(0.2, 0.42), 0.2), c + Vector3(-w / 2 + 0.55 + q * 0.32, 0.95 + k * 0.6, 0.14))
						g.block(["cream", "wood", "blue", "white"][_rng.randi() % 4], Vector3(w * 0.55, 0.9, 0.5), c + Vector3(-w * 0.14, 0.45, 0.4))
					else:
						var m: String = ["steel", "rust", "blue", "ash"][_rng.randi() % 4]
						g.block(m, Vector3(w - 0.56, 2.44, 0.08), c + Vector3(0, 1.27, 0.06))
						for k in 9:
							g.block("dark", Vector3(w - 0.56, 0.025, 0.1), c + Vector3(0, 0.3 + k * 0.26, 0.065))
					_sign += 1
					g.sign_(_sign % 16, c + Vector3(-w / 2 + 0.12, 2.62, 0.34), c + Vector3(w / 2 - 0.12, 2.62, 0.34), 0.78)
					g.block("dark", Vector3(w - 0.24, 0.78, 0.26), c + Vector3(0, 3.01, 0.18))
					if open and _rng.randf() < 0.4:
						g.quad(["tarp", "green", "fresh"][i % 3], c + Vector3(-w / 2 + 0.1, 2.3, 1.7), c + Vector3(w / 2 - 0.1, 2.3, 1.7), c + Vector3(w / 2 - 0.1, 2.6, 0.3), c + Vector3(-w / 2 + 0.1, 2.6, 0.3), true)
				"win":
					var r := minf(w * 0.62, 1.9)
					g.block(trim, Vector3(r + 0.16, high * 0.46 + 0.16, 0.1), c + Vector3(0, high * 0.55, 0.02))
					g.block("pane", Vector3(r, high * 0.46, 0.12), c + Vector3(0, high * 0.55, 0.03))
					for q: float in [-0.17, 0.17]:
						g.block(trim, Vector3(0.05, high * 0.46, 0.15), c + Vector3(r * q, high * 0.55, 0.03))
					g.block(trim, Vector3(r + 0.6, 0.09, 0.55), c + Vector3(0, high * 0.81, 0.27))
				"balcony", "open":
					g.block("dark", Vector3(w - 0.3, high - 0.5, 0.06), c + Vector3(0, high / 2, 0.02))
					if kind == "balcony":
						g.block("wood", Vector3(0.9, 2.05, 0.1), c + Vector3(-w * 0.22, 1.1, 0.03))
						g.block("pane", Vector3(w * 0.34, 1.1, 0.1), c + Vector3(w * 0.2, 1.55, 0.04))
					g.block(trim, Vector3(w + 0.02, 0.16, 1.15), c + Vector3(0, 0.02, 0.56))
					for k in int(w / 0.22):
						g.block("black", Vector3(0.025, 0.85, 0.025), c + Vector3(-w / 2 + 0.11 + k * 0.22, 0.52, 1.08))
					g.block("black", Vector3(w, 0.05, 0.06), c + Vector3(0, 0.96, 1.08))
					if i % 2 == 0:
						_bush(c + Vector3(w * 0.25, 0.75, 0.9), Vector3(0.7, 0.5, 0.35), 7, 0.25)


## The body, side windows, roof with its edge, tank and stair head. `y0`: where it begins (below it something else stands).
func _body(f: Transform3D, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, wall: String, solid_ := true) -> void:
	var c := Vector3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	g.block(wall, Vector3(x1 - x0, y1 - y0, z1 - z0), c)
	for s: Array in [[(x0 + x1) / 2, z1 - 0.1, x1 - x0, 0.2], [(x0 + x1) / 2, z0 + 0.1, x1 - x0, 0.2], [x0 + 0.1, (z0 + z1) / 2, 0.2, z1 - z0], [x1 - 0.1, (z0 + z1) / 2, 0.2, z1 - z0]]:
		g.block(wall, Vector3(s[2], 0.95, s[3]), Vector3(s[0], y1 + 0.47, s[1]))
	g.post("black", 0.75, 1.3, Vector3(x0 + 2.2, y1 + 0.5, z0 + 2.4), 12)
	g.block(wall, Vector3(2.8, 2.3, 3.0), Vector3(x1 - 2.4, y1 + 1.15, z0 + 2.4))
	for n in int((y1 - y0) / 3.3):
		for q: float in [0.3, 0.7]:
			for x: float in [x0 - 0.01, x1 + 0.01]:
				g.block("pane", Vector3(0.08, 1.2, 1.1), Vector3(x, y0 + n * 3.3 + 1.9, lerpf(z0, z1, q)))
	if solid_:
		pl.hard(f, Vector3(x1 - x0, y1 - y0, z1 - z0), c, y0 < 0.1)


# --- west of Rajgarh Road -------------------------------------------------------------------------------------------------------------------------

## The old row: a terrace with steps, shops, cafes; behind its left door the music school.
func _music(f: Transform3D, w: float, d: float) -> void:
	var up := 0.9
	var face := d / 2 - 2.4
	var x0 := -w / 2
	var x1 := w / 2
	var cut := 1.6      # left of it: greenish and old, right of it: white with balconies
	var h := 3.3
	g.block("ash", Vector3(w, up, d), Vector3(0, up / 2, 0))
	for i in 12:
		g.block("orange" if i % 2 else "rose", Vector3(w / 12 - 0.06, up - 0.2, 0.05), Vector3(x0 + (i + 0.5) * w / 12, up / 2, d / 2 + 0.02))
	pl.hard(f, Vector3(w, up, d), Vector3(0, up / 2, 0))
	var door := -6.6
	_steps(f, Vector3(door, 0, d / 2), 2.4, up)
	_steps(f, Vector3(6.4, 0, d / 2), 2.4, up)
	for e: Array in [[x0 + 0.1, door - 1.3], [door + 1.3, 5.1], [7.7, x1 - 0.1]]:
		_rail(f, Vector3(e[0], up, d / 2 - 0.1), Vector3(e[1], up, d / 2 - 0.1), 0.95)
	# Above and beside the room.
	_body(f, x0, cut, -d / 2, face, up + h, up + h * 3, "mould", false)
	_body(f, cut, x1, -d / 2, face, up, up + h * 3, "clean", false)
	pl.city.solid(Vector3(cut - x0, 24.0, face + d / 2), f * Vector3((x0 + cut) / 2, up + h + 12.0, (face - d / 2) / 2), f.basis)
	pl.city.solid(Vector3(x1 - cut, 26.0, face + d / 2), f * Vector3((x1 + cut) / 2, 13.0, (face - d / 2) / 2), f.basis)
	_front(x0, cut, up + h, face, h, 4, ["win", "glass"], "clean")
	_front(cut, x1, up, face, h, 3, ["shop", "open", "open"], "clean")
	g.block("ash", Vector3(w + 0.4, 0.14, 1.7), Vector3(0, up + h - 0.06, face + 0.8))
	for i in 9:      # moss and dirt that ran down
		g.block("old", Vector3(_rng.randf_range(0.2, 0.7), _rng.randf_range(0.8, 2.4), 0.03), Vector3(_rng.randf_range(x0 + 0.5, cut - 0.5), up + h * 3 - 0.4, face + 0.02))
	for i in 3:      # posters between the windows of the first floor
		g.block(["rose", "violet", "cream2"][i], Vector3(0.9, 1.5, 0.05), Vector3(x0 + (i + 1) * 3.4, up + h + 1.8, face + 0.06))
	g.block("dark", Vector3(7.4, 1.05, 0.2), Vector3(door, up + h + 0.62, face + 1.62))
	g.block("brass", Vector3(7.6, 0.06, 0.22), Vector3(door, up + h + 1.16, face + 1.62))
	_text(f, str(v_("music_sign")), Vector3(door, up + h + 0.62, face + 1.74), 0.72, Color(1.0, 0.86, 0.5))
	g.sign_(5, Vector3(-1.6, up + h + 0.15, face + 1.66), Vector3(1.4, up + h + 0.15, face + 1.66), 0.9)
	_text(f, str(v_("cafe_sign")), Vector3(6.8, up + h * 2 - 0.35, face + 1.2), 0.7, Color(0.95, 0.95, 0.92))
	g.block("ash", Vector3(7.0, 0.95, 0.14), Vector3(6.8, up + h * 2 - 0.35, face + 1.1))
	# The room.
	var rx0 := x0
	var rx1 := cut - 0.2
	var rz0 := -d / 2 + 0.2
	var mid := (rx0 + rx1) / 2
	var long := face - rz0
	for e: Array in [[Vector3(rx1 - rx0, h, 0.25), Vector3(mid, up + h / 2, rz0)], [Vector3(0.25, h, long), Vector3(rx0 + 0.13, up + h / 2, (face + rz0) / 2)], [Vector3(0.25, h, long), Vector3(rx1, up + h / 2, (face + rz0) / 2)],
			[Vector3(door - 0.75 - rx0, h, 0.25), Vector3((door - 0.75 + rx0) / 2, up + h / 2, face - 0.13)], [Vector3(rx1 - door - 0.75, h, 0.25), Vector3((rx1 + door + 0.75) / 2, up + h / 2, face - 0.13)]]:
		g.block("mould", e[0], e[1])
		pl.hard(f, e[0], e[1])
	g.block("mould", Vector3(1.5, h - 2.3, 0.25), Vector3(door, up + 2.3 + (h - 2.3) / 2, face - 0.13))
	pl.hard(f, Vector3(1.5, h - 2.3, 0.25), Vector3(door, up + 2.3 + (h - 2.3) / 2, face - 0.13))
	g.block("wood", Vector3(0.06, 2.25, 0.75), Vector3(door - 0.72, up + 1.13, face + 0.36))      # (the door stands open)
	for x: float in [rx0 + 1.4, (rx1 + door + 0.75) / 2]:
		g.block("clean", Vector3(1.9, 1.5, 0.3), Vector3(x, up + 1.7, face - 0.13))
		g.block("pane", Vector3(1.7, 1.3, 0.34), Vector3(x, up + 1.7, face - 0.13))
	g.block("cream", Vector3(rx1 - rx0, 0.05, long), Vector3(mid, up + h - 0.03, (face + rz0) / 2))
	g.block("bark", Vector3(rx1 - rx0 - 0.3, 0.03, long - 0.3), Vector3(mid, up + 0.015, (face + rz0) / 2))
	for i in 26:      # walls of split bamboo, as in a rehearsal room of the hills
		var t := (i + 0.5) / 26.0
		g.block("panel" if i % 2 else "cane", Vector3((rx1 - rx0) / 26 - 0.02, 2.9, 0.04), Vector3(lerpf(rx0, rx1, t), up + 1.5, rz0 + 0.15))
		g.block("cane" if i % 2 else "panel", Vector3(0.04, 2.9, long / 26 - 0.02), Vector3(rx0 + 0.28, up + 1.5, lerpf(rz0, face, t)))
		g.block("cane" if i % 2 else "panel", Vector3(0.04, 2.9, long / 26 - 0.02), Vector3(rx1 - 0.15, up + 1.5, lerpf(rz0, face, t)))
	var st := Vector3(mid, up, rz0 + 1.9)
	g.block("wood", Vector3(rx1 - rx0 - 1.2, 0.26, 3.3), st + Vector3.UP * 0.13)
	g.block("fresh", Vector3(rx1 - rx0 - 2.4, 0.02, 2.6), st + Vector3.UP * 0.27)
	pl.hard(f, Vector3(rx1 - rx0 - 1.2, 0.26, 3.3), st + Vector3.UP * 0.13)
	_drums(st + Vector3(0, 0.27, -0.5))
	pl.hard(f, Vector3(1.9, 1.1, 1.3), st + Vector3(0, 0.8, -0.4))
	for x: float in [-4.6, -3.3, 3.4, 4.7]:
		g.block("black", Vector3(0.75, 0.85, 0.42), st + Vector3(x, 0.7, -1.1))
		g.block("ash", Vector3(0.66, 0.6, 0.02), st + Vector3(x, 0.64, -0.88))
		for q in 5:
			g.block("brass", Vector3(0.04, 0.04, 0.03), st + Vector3(x - 0.2 + q * 0.1, 1.05, -0.88))
		pl.hard(f, Vector3(0.75, 0.9, 0.45), st + Vector3(x, 0.7, -1.1))
	for i in 5:       # guitars on the wall
		_guitar(Vector3(rx1 - 0.24, up + 1.75, -2.6 + i * 1.15), ["fresh", "wood", "black", "brass", "blue"][i], -PI / 2)
	_guitar(st + Vector3(-2.3, 0.85, 0.5), "bark", 0.25)
	for x: float in [-1.6, 1.8]:      # microphones
		g.bar("steel", st + Vector3(x, 0.27, 1.1), st + Vector3(x, 1.75, 1.1), 0.03)
		g.block("black", Vector3(0.36, 0.03, 0.36), st + Vector3(x, 0.29, 1.1))
		g.bar("black", st + Vector3(x, 1.72, 1.1), st + Vector3(x, 1.82, 1.26), 0.07)
	g.block("black", Vector3(1.35, 0.1, 0.36), st + Vector3(3.0, 1.12, 0.5))      # the keyboard
	g.block("white", Vector3(1.2, 0.03, 0.17), st + Vector3(3.0, 1.18, 0.58))
	for s: float in [-1.0, 1.0]:
		g.bar("steel", st + Vector3(3.0 - s * 0.4, 0.27, 0.5), st + Vector3(3.0 + s * 0.4, 1.08, 0.5), 0.05)
	for i in 8:       # chairs for those who listen; the way in stays free
		var x := rx0 + 1.6 + (i % 4) * 1.0 + (4.4 if i % 4 > 1 else 0.0)
		var o := Vector3(x, up + 0.03, st.z + 3.4 + (i / 4) * 1.2)
		g.block("panel", Vector3(0.46, 0.05, 0.46), o + Vector3.UP * 0.45)
		g.block("panel", Vector3(0.46, 0.45, 0.05), o + Vector3(0, 0.75, 0.22))
		for q: Vector3 in [Vector3(-0.2, 0, -0.2), Vector3(0.2, 0, -0.2), Vector3(-0.2, 0, 0.2), Vector3(0.2, 0, 0.2)]:
			g.bar("panel", o + q, o + q + Vector3.UP * 0.45, 0.04)
		pl.hard(f, Vector3(0.46, 0.8, 0.46), o + Vector3.UP * 0.4)
	for x: float in [-9.0, -4.0]:
		g.block("glowing", Vector3(1.3, 0.06, 0.12), Vector3(x + 1.0, up + h - 0.1, 0.0))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.82, 0.58)
	lamp.light_energy = float(v_("lamp"))
	lamp.omni_range = 9.0
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 22.0
	lamp.distance_fade_length = 8.0
	lamp.position = f * Vector3(mid, up + 2.7, 0.6)
	add_child(lamp)
	room = f * Transform3D(Basis(), Vector3(mid, up + 0.05, st.z + 2.3))
	_bikes(f, Vector3(x0 + 0.4, 0, d / 2 + 2.6), 3)
	_bikes(f, Vector3(-4.6, 0, d / 2 + 2.6), 9)
	_bikes(f, Vector3(8.4, 0, d / 2 + 2.6), 4)
	pl.stand(f, Vector3(-9.4, up, d / 2 - 0.9), Vector3(0, 0, 1), "stand")
	pl.stand(f, Vector3(3.4, up, d / 2 - 0.9), Vector3(1, 0, 0.4), "phone")
	pl.stand(f, Vector3(4.6, up, d / 2 - 0.8), Vector3(-1, 0, 0.4), "stand")
	pl.stand(f, Vector3(-1.0, 0, d / 2 + 1.0), Vector3(0, 0, 1), "phone")
	pl.spots["music"] = f * Vector3(door, 0.05, d / 2 + 3.2)


func _drums(at: Vector3) -> void:
	var red := "fresh"
	g.cyl(red, 0.3, 0.42, g.frame * (at + Vector3(0, 0.32, 0.2)), "z", 16)
	g.cyl("white", 0.28, 0.44, g.frame * (at + Vector3(0, 0.32, 0.2)), "z", 16)
	for q: Array in [[-0.28, 0.72, 0.12, 0.17], [0.26, 0.72, 0.12, 0.17], [-0.62, 0.55, -0.35, 0.2], [0.7, 0.42, -0.35, 0.24]]:
		g.post(red, q[3], 0.24, at + Vector3(q[0], q[1] - 0.12, q[2]), 14)
		g.post("white", q[3] - 0.01, 0.25, at + Vector3(q[0], q[1] - 0.12, q[2]), 14)
		g.bar("steel", at + Vector3(q[0], 0, q[2]), at + Vector3(q[0], q[1], q[2]), 0.04)
	for q: Array in [[-0.85, 1.0, 0.0, 0.2], [0.8, 1.2, 0.05, 0.26], [-0.6, 1.25, 0.2, 0.22]]:
		g.bar("steel", at + Vector3(q[0], 0, q[2]), at + Vector3(q[0], q[1], q[2]), 0.03)
		g.turned("brass", at + Vector3(q[0], q[1], q[2]), [[q[3], 0.0], [0.05, 0.025], [0.0, 0.04]], 16)
	g.post("black", 0.17, 0.5, at + Vector3(0, 0, -0.75), 12)


func _guitar(at: Vector3, c: String, turn: float) -> void:
	var keep := g.frame
	g.frame = g.frame * Transform3D(Basis(Vector3.UP, turn), at)
	g.cyl(c, 0.2, 0.08, g.frame * Vector3(0, -0.36, 0), "z", 14)
	g.cyl(c, 0.15, 0.08, g.frame * Vector3(0, -0.12, 0), "z", 14)
	g.cyl("black", 0.05, 0.09, g.frame * Vector3(0, -0.2, 0), "z", 10)
	g.block("bark", Vector3(0.05, 0.62, 0.04), Vector3(0, 0.25, 0.03))
	g.block("black", Vector3(0.08, 0.15, 0.04), Vector3(0, 0.62, 0.02))
	g.frame = keep


## The low house beside it: a pink bungalow behind a wall, autos before it.
func _bungalow(f: Transform3D, w: float, d: float) -> void:
	g.block("tan", Vector3(w, 1.9, 0.25), Vector3(0, 0.95, d / 2 - 0.2))
	g.block("ash", Vector3(w, 0.1, 0.4), Vector3(0, 1.95, d / 2 - 0.2))
	pl.hard(f, Vector3(w, 2.0, 0.3), Vector3(0, 1.0, d / 2 - 0.2))
	for i in 7:
		g.block("rose", Vector3(0.5, 0.5, 0.28), Vector3(-w / 2 + 1.4 + i * 2.4, 1.1, d / 2 - 0.2), 0.0)
	g.block("rose", Vector3(w - 3.0, 3.4, d - 4.0), Vector3(0.5, 1.7, -1.4))
	pl.hard(f, Vector3(w - 3.0, 3.6, d - 4.0), Vector3(0.5, 1.8, -1.4), true)
	_front(-w / 2 + 2.0, w / 2 - 1.0, 0.0, d / 2 - 3.4, 3.3, 4, ["win"])
	var z0 := -1.4 - (d - 4.0) / 2 - 0.7
	var z1 := -1.4 + (d - 4.0) / 2 + 0.8
	for s: Array in [[z1, 3.35, -1.4, 4.9], [-1.4, 4.9, z0, 3.35]]:
		g.quad("steel", Vector3(-w / 2 + 1.0, s[1], s[0]), Vector3(w / 2, s[1], s[0]), Vector3(w / 2, s[3], s[2]), Vector3(-w / 2 + 1.0, s[3], s[2]), true)
	for x: float in [-w / 2 + 2.0, w / 2 - 1.0]:
		g.quad("rose", Vector3(x, 3.35, z0 + 0.6), Vector3(x, 3.35, z1 - 0.6), Vector3(x, 4.8, -1.4), Vector3(x, 4.8, -1.4), true)
	var y := f.basis.get_euler().y
	for i in 3:
		pl.parked.append([f * Vector3(-5.0 + i * 4.6, 0.05, d / 2 + 1.7), y + PI / 2, "auto"])
	pl.city.palms.append(f * Transform3D(Basis(), Vector3(-w / 2 + 0.8, 0, -3.0)))


func _tiles(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2, 0.0, 9.9, "clean")
	_front(-w / 2, w / 2, 0.0, d / 2, 3.3, 4, ["shop", "win", "win"], "clean")
	for y: float in [3.5, 6.9, 10.1]:      # red tiles over every floor
		g.quad("terra", Vector3(-w / 2 - 0.2, y - 0.3, d / 2 + 1.5), Vector3(w / 2 + 0.2, y - 0.3, d / 2 + 1.5), Vector3(w / 2 + 0.2, y + 0.45, d / 2), Vector3(-w / 2 - 0.2, y + 0.45, d / 2), true)
		g.block("fresh", Vector3(w + 0.4, 0.1, 0.06), Vector3(0, y - 0.32, d / 2 + 1.5))
	_bikes(f, Vector3(-5.0, 0, d / 2 + 2.4), 6)


func _grey(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2, 0.0, 20.4, "ash")
	_front(-w / 2, w / 2, 0.0, d / 2, 3.4, 6, ["shop", "win", "win", "win", "win", "win"], "old")
	for i in 7:
		g.block("old", Vector3(0.5, 17.0, 0.5), Vector3(-w / 2 + i * w / 6, 11.9, d / 2 + 0.1))
	g.block("yellow", Vector3(1.6, 2.6, 0.12), Vector3(w / 2 + 1.0, 5.6, d / 2 + 0.6))
	_bikes(f, Vector3(-9.0, 0, d / 2 + 2.4), 8)
	pl.stand(f, Vector3(4.0, 0, d / 2 + 1.4), Vector3(0, 0, 1), "phone")
	pl.stand(f, Vector3(5.4, 0, d / 2 + 1.5), Vector3(-1, 0, 0), "stand")


## A long pale wall with trees behind it, a transformer, posters.
func _hedge(f: Transform3D, w: float, d: float) -> void:
	g.block("pale", Vector3(w, 1.9, 0.25), Vector3(0, 0.95, d / 2 - 0.3))
	for i in int(w / 4.0) + 1:
		g.block("white", Vector3(0.4, 2.2, 0.4), Vector3(-w / 2 + minf(i * 4.0, w), 1.1, d / 2 - 0.3))
	pl.hard(f, Vector3(w, 2.2, 0.3), Vector3(0, 1.1, d / 2 - 0.3))
	for i in int(w / 2.2):
		_bush(Vector3(-w / 2 + 1.1 + i * 2.2, 2.0, d / 2 - 1.4), Vector3(2.2, 1.9, 1.4), 22)
	for i in 5:
		pl.city.tree(f * Vector3(-w / 2 + 5.0 + i * 10.0, 0, -1.5), i % 2 == 0)
	g.block("yellow", Vector3(1.8, 0.9, 0.04), Vector3(6.0, 1.2, d / 2 - 0.15))
	pl.hard(f, Vector3(w, 2.2, 0.3), Vector3(0, 1.1, -d / 2 + 0.2))
	g.block("old", Vector3(w, 2.0, 0.24), Vector3(0, 1.0, -d / 2 + 0.2))


## Where the share taxis wait, at the end of the road before the railway.
func _stand(f: Transform3D, w: float, d: float) -> void:
	g.block("ash", Vector3(w, 0.03, d), Vector3(0, 0.02, 0))
	var n := int(w / 5.0)
	for i in n:
		_van(f, Transform3D(Basis(Vector3.UP, PI * (i % 2) + 0.35 + _rng.randf_range(-0.12, 0.12)), Vector3(-w / 2 + 3.0 + i * 5.0, 0, -1.0 + (i % 3) * 0.8)), i == n - 2)
	pl.stall(g, f, Transform3D(Basis(), Vector3(w / 2 - 2.4, 0, -d / 2 + 1.6)), "tea", "tarp")
	for i in 4:
		pl.stand(f, Vector3(-w / 2 + 5.4 + i * 10.0, 0, d / 2 - 1.2), Vector3(1 if i % 2 else -1, 0, 0.2), "phone" if i == 1 else "stand")
		pl.stand(f, Vector3(-w / 2 + 6.6 + i * 10.0, 0, d / 2 - 1.1), Vector3(-1, 0, 0.1), "stand")
	pl.spots["railway"] = f * Vector3(w * 0.3, 0.1, d / 2 + 1.0)


# --- the link road, its north side ---------------------------------------------------------------------------------------------------------------------------------

## The pale blue house on the corner: a rose loggia, stairs outside with flowers, a wide roof of dark tin, the chemist below.
func _corner(f: Transform3D, w: float, d: float) -> void:
	var z := d / 2 - 1.8
	_body(f, -w / 2, w / 2, -d / 2, z, 0.0, 6.8, "sky")
	_front(-1.0, w / 2 - 0.2, 0.0, z, 3.3, 3, ["shop"], "clean")
	g.block("sky", Vector3(w + 0.6, 0.7, 1.9), Vector3(0, 3.3, z + 0.9))
	g.block("rose", Vector3(7.4, 2.5, 0.08), Vector3(-w / 2 + 4.0, 5.0, z + 0.03))
	g.block("wood", Vector3(0.95, 2.0, 0.1), Vector3(-w / 2 + 2.0, 4.75, z + 0.06))
	g.block("pane", Vector3(1.6, 1.0, 0.1), Vector3(-w / 2 + 5.0, 5.2, z + 0.06))
	for i in 34:
		g.block("black", Vector3(0.03, 0.9, 0.03), Vector3(-w / 2 + 0.2 + i * 0.24, 4.1, z + 1.7))
	g.block("black", Vector3(8.2, 0.05, 0.05), Vector3(-w / 2 + 4.1, 4.55, z + 1.7))
	g.quad("white", Vector3(-w / 2 + 2.4, 3.8, z + 1.76), Vector3(-w / 2 + 4.9, 3.75, z + 1.76), Vector3(-w / 2 + 4.9, 4.6, z + 1.76), Vector3(-w / 2 + 2.4, 4.6, z + 1.76), true)
	for i in 5:
		_bush(Vector3(-w / 2 + 0.6 + i * 0.5, 4.0, z + 1.5), Vector3(0.5, 0.5, 0.3), 7, 0.35)
	for i in 14:      # the stairs outside, up to the roof
		g.block("sky", Vector3(0.45, 0.3 + i * 0.05, 1.0), Vector3(-0.2 + i * 0.44, 3.8 + i * 0.22, z + 0.6))
		if i % 2:
			_bush(Vector3(-0.2 + i * 0.44, 4.4 + i * 0.22, z + 1.1), Vector3(0.45, 0.5, 0.35), 6, 0.3)
	g.block("sky", Vector3(8.0, 3.0, 5.0), Vector3(-w / 2 + 4.0, 8.3, z - 2.0))
	g.block("pane", Vector3(3.0, 1.3, 0.1), Vector3(-w / 2 + 4.4, 8.5, z + 0.52))
	for k in 12:
		g.block("clean", Vector3(0.05, 1.3, 0.14), Vector3(-w / 2 + 3.0 + k * 0.25, 8.5, z + 0.53))
	g.quad("black", Vector3(-w / 2 - 1.2, 9.9, z + 2.0), Vector3(w / 2 + 1.0, 9.9, z + 2.0), Vector3(w / 2 + 1.0, 10.9, -d / 2 - 0.4), Vector3(-w / 2 - 1.2, 10.9, -d / 2 - 0.4), true)
	for x: float in [1.0, w / 2 - 0.4]:
		g.bar("black", Vector3(x, 6.8, z - 0.4), Vector3(x, 10.1, z - 0.4), 0.12)
	# The painted fence, a tree, a pole full of wires.
	for i in 5:
		g.block("white", Vector3(0.35, 1.25, 0.35), Vector3(-w / 2 + i * w / 5.0, 0.62, d / 2 + 0.1))
	_rail(f, Vector3(-w / 2, 0.1, d / 2 + 0.1), Vector3(w / 2 - 4.0, 0.1, d / 2 + 0.1), 0.95, "white")
	pl.city.tree(f * Vector3(-w / 2 - 0.6, 0, d / 2 + 1.1), true)
	_pole(Vector3(-w / 2 + 3.0, 0, d / 2 + 1.0))
	pl.spots["corner"] = f * Vector3(-w / 2 + 5.0, 0.05, d / 2 + 2.0)


func _pole(at: Vector3) -> void:
	g.post("ash", 0.17, 8.6, at, 8, 0.11)
	for y: float in [7.2, 7.9]:
		g.bar("steel", at + Vector3(-1.1, y, 0), at + Vector3(1.1, y, 0), 0.09)
		for x: float in [-0.95, -0.4, 0.4, 0.95]:
			g.post("white", 0.05, 0.2, at + Vector3(x, y, 0), 6)
	g.block("ash", Vector3(0.7, 0.9, 0.35), at + Vector3(0.3, 2.6, 0.2))
	for i in 7:      # cables rolled up
		var c := at + Vector3(_rng.randf_range(-0.25, 0.25), 3.6 + _rng.randf_range(-0.8, 1.6), 0.18)
		var r := _rng.randf_range(0.25, 0.42)
		for k in 9:
			g.bar("black", c + Vector3(cos(TAU * k / 9), sin(TAU * k / 9), 0) * r, c + Vector3(cos(TAU * (k + 1) / 9), sin(TAU * (k + 1) / 9), 0) * r, 0.03)
	for i in 6:
		g.wire("black", at + Vector3(0, 6.8 - i * 0.22, 0), at + Vector3(9.0 + i * 1.3, 6.6 - (i % 3) * 0.7, -2.0 - i * 0.2), 0.4 + i * 0.1, 0.015)


## The old cream house with its garden: iron fence on a green wall, a mango tree, a hut on the roof.
func _garden(f: Transform3D, w: float, d: float) -> void:
	var z := d / 2 - 7.0
	_body(f, -w / 2 + 6.0, w / 2 - 1.0, -d / 2, z, 0.0, 6.6, "cream2")
	_front(-w / 2 + 6.0, w / 2 - 1.0, 0.0, z, 3.3, 6, ["win", "balcony"], "clean")
	g.block("rust", Vector3(9.0, 2.3, 5.0), Vector3(1.0, 7.8, z - 4.0))
	g.quad("rust", Vector3(-4.5, 9.0, z - 0.8), Vector3(6.5, 9.0, z - 0.8), Vector3(6.5, 9.6, z - 7.2), Vector3(-4.5, 9.6, z - 7.2), true)
	for x: float in [-3.4, -0.4, 2.6]:
		g.block("pane", Vector3(2.0, 1.0, 0.1), Vector3(x + 0.8, 8.0, z - 1.47))
	g.block("mint", Vector3(w, 1.0, 0.25), Vector3(0, 0.5, d / 2 - 0.2))
	pl.hard(f, Vector3(w, 1.0, 0.25), Vector3(0, 0.5, d / 2 - 0.2))
	for i in 8:
		if i != 2:
			_rail(f, Vector3(-w / 2 + i * w / 8, 1.0, d / 2 - 0.2), Vector3(-w / 2 + (i + 1) * w / 8 - 0.3, 1.0, d / 2 - 0.2), 1.0, "black")
		g.block("mint", Vector3(0.35, 2.2, 0.35), Vector3(-w / 2 + i * w / 8, 1.1, d / 2 - 0.2))
	g.block("rust", Vector3(2.9, 2.0, 0.1), Vector3(-w / 2 + 2.45 * w / 8, 1.1, d / 2 - 0.05))
	pl.city.tree(f * Vector3(-w / 2 + 3.4, 0, d / 2 - 3.6))
	pl.city.bananas.append(f * Transform3D(Basis(), Vector3(w / 2 - 3.0, 0, d / 2 - 3.0)))
	for i in 9:
		_bush(Vector3(-w / 2 + 2.0 + i * 3.0, 0.8, d / 2 - 1.5), Vector3(1.8, 1.4, 1.2), 18, 0.12)
	_pole(Vector3(w / 2 - 1.0, 0, d / 2 + 0.8))


## The blue-violet house at Commerce Point: a cut corner, arched windows, a grey canopy, before it the yellow booth.
func _phones(f: Transform3D, w: float, d: float) -> void:
	var h := 13.6
	var p := PackedVector2Array([Vector2(-w / 2, -d / 2), Vector2(w / 2, -d / 2), Vector2(w / 2, d / 2 - 4.5), Vector2(w / 2 - 4.0, d / 2 - 1.2), Vector2(-w / 2, d / 2 - 1.2)])
	g.extrude("violet", "ash", p, 0.0, h)
	var pts := PackedVector3Array()
	for q in p:
		pts.append(f * Vector3(q.x, 0, q.y))
		pts.append(f * Vector3(q.x, 26, q.y))
	pl.city.solid_points(pts)
	_front(-w / 2, w / 2 - 4.2, 0.4, d / 2 - 1.2, 3.4, 4, ["shop"], "clean")
	var z := d / 2 - 1.2
	for e: Array in [[Vector3(-w / 2, 0, z), Vector3(w / 2 - 4.0, 0, z)], [Vector3(w / 2 - 4.0, 0, z), Vector3(w / 2, 0, d / 2 - 4.5)], [Vector3(w / 2, 0, d / 2 - 4.5), Vector3(w / 2, 0, -d / 2)]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var way := (b - a).normalized()
		var out := way.cross(Vector3.UP) * -1.0
		if out.dot(Vector3(0.6, 0, 1)) < 0.0:
			out = -out
		g.quad("ash", a + Vector3.UP * 4.0 + out * 1.3, b + Vector3.UP * 4.0 + out * 1.3, b + Vector3.UP * 5.6 + out * 0.5, a + Vector3.UP * 5.6 + out * 0.5, true)
		g.quad("ash", a + Vector3.UP * 4.0, b + Vector3.UP * 4.0, b + Vector3.UP * 4.0 + out * 1.3, a + Vector3.UP * 4.0 + out * 1.3, true)
		var turn := atan2(out.x, out.z)
		var n := maxi(1, int(a.distance_to(b) / 3.4))
		for y: float in [6.4, 9.9]:
			for i in n:
				var c := a.lerp(b, (i + 0.5) / n) + Vector3.UP * (y + 1.0)
				g.block("wood", Vector3(1.5, 1.9, 0.12), c, turn)
				g.block("pane", Vector3(1.25, 1.65, 0.15), c, turn)
				g.block("wood", Vector3(0.07, 1.7, 0.18), c, turn)
				for k in 5:      # (a round arch over it)
					var q := PI * (k + 0.5) / 5
					g.block("clean", Vector3(0.36, 0.14, 0.2), c + way * cos(q) * 0.85 + Vector3.UP * (0.95 + sin(q) * 0.42), turn)
				g.block("sky", Vector3(2.2, 0.12, 0.9), c + Vector3.UP * 1.6 + out * 0.4, turn)
		g.block("sky", Vector3(a.distance_to(b), 0.25, 0.4), (a + b) / 2 + Vector3.UP * h + out * 0.1, turn)
	_text(f, str(v_("phone_sign")), Vector3(-1.5, 4.85, d / 2 - 0.2), 1.1, Color(0.95, 0.5, 0.35))
	# The booth on the corner, on a low wall over the drain.
	var o := Vector3(w / 2 - 1.2, 0, d / 2 + 0.2)
	g.block("old", Vector3(6.0, 0.6, 0.3), o + Vector3(-2.0, 0.3, 1.5))
	pl.hard(f, Vector3(6.0, 0.6, 0.3), o + Vector3(-2.0, 0.3, 1.5))
	g.block("yellow", Vector3(2.6, 1.1, 1.8), o + Vector3(0, 0.95, 0))
	g.block("pane", Vector3(2.5, 1.0, 1.7), o + Vector3(0, 2.0, 0))
	g.block("rust", Vector3(3.2, 0.1, 2.6), o + Vector3(0, 2.6, 0))
	g.block("ash", Vector3(2.8, 0.4, 2.0), o + Vector3(0, 0.2, 0))
	g.sign_(9, o + Vector3(-1.6, 2.7, 1.25), o + Vector3(1.6, 2.7, 1.25), 1.0)
	g.sign_(3, o + Vector3(-1.25, 0.6, 0.92), o + Vector3(1.25, 0.6, 0.92), 0.7)
	pl.hard(f, Vector3(2.6, 2.7, 1.8), o + Vector3(0, 1.35, 0))
	pl.stand(f, o + Vector3(-0.4, 0, 2.2), Vector3(0, 0, -1), "stand")
	pl.stand(f, o + Vector3(-1.5, 0, 2.5), Vector3(0.3, 0, -1), "phone")
	# Traffic lights and the board over the road at Commerce Point.
	var s := Vector3(w / 2 + 2.0, 0, d / 2 + 1.6)
	g.post("yellow", 0.09, 5.4, s, 8)
	g.block("black", Vector3(0.36, 1.0, 0.3), s + Vector3(0, 4.7, 0.15))
	for k in 3:
		g.block(["fresh", "orange", "green"][k], Vector3(0.2, 0.2, 0.04), s + Vector3(0, 5.0 - k * 0.3, 0.32))
	pl.spots["commerce"] = f * Vector3(w / 2 - 6.0, 0.05, d / 2 + 2.4)


# --- its south side ---------------------------------------------------------------------------------------------------------------------------------------------

func _stairs(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2, 0.0, 13.2, "pale")
	_front(-w / 2, w / 2, 0.0, d / 2, 3.3, 5, ["shop", "win", "glass", "win"], "clean")
	for i in 12:      # pink iron stairs up to the first floor
		g.block("pink", Vector3(0.32, 0.05, 1.0), Vector3(2.0 + i * 0.3, 0.25 + i * 0.27, d / 2 + 0.9))
	for z: float in [0.4, 1.4]:
		g.bar("pink", Vector3(1.9, 0.1, d / 2 + z), Vector3(5.6, 3.4, d / 2 + z), 0.07)
		g.bar("pink", Vector3(1.9, 1.0, d / 2 + z), Vector3(5.6, 4.3, d / 2 + z), 0.05)
		for i in 7:
			g.bar("pink", Vector3(1.9 + i * 0.6, 0.1 + i * 0.54, d / 2 + z), Vector3(1.9 + i * 0.6, 1.0 + i * 0.54, d / 2 + z), 0.035)
	pl.hard(f, Vector3(3.8, 3.4, 1.2), Vector3(3.8, 1.7, d / 2 + 0.9))
	g.board(2, Vector3(-9.5, 3.7, d / 2 + 0.3), Vector3(-4.5, 3.7, d / 2 + 0.3), 1.6)
	_bikes(f, Vector3(-9.5, 0, d / 2 + 2.2), 11)
	pl.stand(f, Vector3(8.6, 0, d / 2 + 1.0), Vector3(0, 0, 1), "stand")


func _white(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2, 0.0, 16.5, "clean")
	_front(-w / 2, w / 2, 0.0, d / 2, 3.3, 6, ["shop", "balcony", "win", "balcony", "glass"], "cream")
	_text(f, str(v_("salon_sign")), Vector3(-5.0, 4.3, d / 2 + 1.25), 0.9, Color(0.75, 0.15, 0.35))
	_bikes(f, Vector3(-10.0, 0, d / 2 + 2.2), 9)
	pl.stand(f, Vector3(3.0, 0, d / 2 + 1.2), Vector3(1, 0, 0.2), "stand")
	pl.stand(f, Vector3(4.3, 0, d / 2 + 1.1), Vector3(-1, 0, 0.2), "phone")


func _bakery(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2, 0.0, 9.9, "tan")
	_front(-w / 2, w / 2, 0.0, d / 2, 3.3, 5, ["shop", "win", "balcony"], "clean")
	for i in 3:
		g.block("wood", Vector3(1.6, 0.06, 0.4), Vector3(-6.0 + i * 3.0, 0.45, d / 2 + 1.5))
		pl.hard(f, Vector3(1.6, 0.48, 0.4), Vector3(-6.0 + i * 3.0, 0.24, d / 2 + 1.5))
	_bikes(f, Vector3(2.4, 0, d / 2 + 2.2), 7)
	pl.stand(f, Vector3(-4.4, 0, d / 2 + 1.7), Vector3(-1, 0, 0), "stand")
	pl.stand(f, Vector3(-5.8, 0, d / 2 + 2.1), Vector3(1, 0, -0.4), "stand")


func _green(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2, 0.0, 13.2, "mint")
	_front(-w / 2, w / 2, 0.0, d / 2, 3.3, 5, ["shop", "glass", "win", "balcony"], "clean")
	_bikes(f, Vector3(-9.0, 0, d / 2 + 2.2), 8)
	pl.stall(g, f, Transform3D(Basis(), Vector3(w / 2 + 0.2, 0, d / 2 + 1.0)), "fruit", "yellow")
	pl.stand(f, Vector3(w / 2 - 0.4, 0, d / 2 + 2.6), Vector3(0, 0, -1), "stand")


# --- east of Rajgarh Road, up to the railway -----------------------------------------------------------------------------------------------------------------------

## White house with green netting over its first floor, a white spiral stair.
func _net(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2, 0.0, 10.2, "clean")
	_front(-w / 2, w / 2, 0.0, d / 2, 3.4, 6, ["shop", "win", "win"], "mint")
	g.quad("net", Vector3(-w / 2 + 1, 3.6, d / 2 + 1.8), Vector3(w / 2 - 6, 3.5, d / 2 + 1.8), Vector3(w / 2 - 6, 5.6, d / 2 + 0.2), Vector3(-w / 2 + 1, 6.4, d / 2 + 0.2), true)
	g.block("net", Vector3(8.0, 2.4, 0.1), Vector3(-4.0, 8.2, d / 2 + 0.3))
	var c := Vector3(w / 2 - 3.0, 0, d / 2 + 1.2)
	g.post("white", 0.09, 7.4, c, 8)
	for i in 30:
		var a := i * 0.5
		g.block("white", Vector3(0.9, 0.05, 0.3), c + Vector3(cos(a) * 0.5, 0.25 + i * 0.23, sin(a) * 0.5), -a)
		g.bar("white", c + Vector3(cos(a) * 0.95, 0.25 + i * 0.23, sin(a) * 0.95), c + Vector3(cos(a) * 0.95, 1.15 + i * 0.23, sin(a) * 0.95), 0.03)
		g.bar("white", c + Vector3(cos(a) * 0.95, 1.15 + i * 0.23, sin(a) * 0.95), c + Vector3(cos(a + 0.5) * 0.95, 1.38 + i * 0.23, sin(a + 0.5) * 0.95), 0.04)
	pl.hard(f, Vector3(1.9, 7.0, 1.9), c + Vector3.UP * 3.5)
	_bikes(f, Vector3(-11.0, 0, d / 2 + 2.3), 7)
	pl.stand(f, Vector3(-2.0, 0, d / 2 + 1.0), Vector3(0, 0, 1), "stand")


func _brown(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2, 0.0, 13.6, "bark")
	_front(-w / 2, w / 2, 0.0, d / 2, 3.4, 5, ["shop", "balcony", "win", "balcony"], "old")
	for i in 6:      # iron rods that wait for one more floor
		for k in 4:
			g.bar("rust", Vector3(-w / 2 + 1.0 + i * 3.4 + (k % 2) * 0.25, 13.6, d / 2 - 1.0 - (k / 2) * 0.25), Vector3(-w / 2 + 1.0 + i * 3.4 + (k % 2) * 0.3, 15.2, d / 2 - 1.0 - (k / 2) * 0.3), 0.03)
	_bikes(f, Vector3(-6.0, 0, d / 2 + 2.3), 5)


## A tan wall with a red gate; behind it a house with a tin roof under trees and palms.
func _wall(f: Transform3D, w: float, d: float) -> void:
	var gate := 4.0
	for e: Array in [[-w / 2, gate - 2.2], [gate + 2.2, w / 2]]:
		var c: float = (e[0] + e[1]) / 2
		g.block("tan", Vector3(e[1] - e[0], 2.0, 0.25), Vector3(c, 1.0, d / 2 - 0.2))
		g.block("bark", Vector3(e[1] - e[0], 0.5, 0.27), Vector3(c, 0.25, d / 2 - 0.2))
		pl.hard(f, Vector3(e[1] - e[0], 2.0, 0.3), Vector3(c, 1.0, d / 2 - 0.2))
	g.block("rust", Vector3(4.2, 2.3, 0.12), Vector3(gate, 1.2, d / 2 - 0.2))
	for i in 9:
		g.block("fresh", Vector3(0.06, 2.3, 0.16), Vector3(gate - 2.0 + i * 0.5, 1.2, d / 2 - 0.2))
	pl.hard(f, Vector3(4.4, 2.4, 0.3), Vector3(gate, 1.2, d / 2 - 0.2))
	_body(f, 0.0, w / 2 - 3.0, -d / 2, d / 2 - 6.0, 0.0, 6.6, "clean")
	_front(0.0, w / 2 - 3.0, 0.0, d / 2 - 6.0, 3.3, 5, ["win", "balcony"], "rust")
	g.quad("rust", Vector3(-1.0, 7.6, d / 2 - 4.6), Vector3(w / 2 - 2.0, 7.6, d / 2 - 4.6), Vector3(w / 2 - 2.0, 8.6, -d / 2 - 0.4), Vector3(-1.0, 8.6, -d / 2 - 0.4), true)
	for i in 3:
		pl.city.tree(f * Vector3(-w / 2 + 4.0 + i * 6.0, 0, -1.0 + i % 2 * 3.0), i == 1)
	for x: float in [-3.0, w / 2 - 1.5]:
		pl.city.palms.append(f * Transform3D(Basis().scaled(Vector3.ONE * 1.3), Vector3(x, 0, d / 2 - 3.0)))
	for i in 6:
		_bush(Vector3(-w / 2 + 2.0 + i * 3.0, 1.9, d / 2 - 1.3), Vector3(2.4, 1.6, 1.4), 20, 0.08)


## A cafe under white curtains, plants in pots, bougainvillea on its roof.
func _cafe(f: Transform3D, w: float, d: float) -> void:
	var z := d / 2 - 5.0
	_body(f, -w / 2, w / 2, -d / 2, z, 0.0, 3.6, "clean")
	g.block("pane", Vector3(w - 3.0, 2.3, 0.1), Vector3(0, 1.4, z + 0.03))
	g.block("clean", Vector3(w, 0.14, 5.0), Vector3(0, 3.1, z + 2.5))
	g.block("net", Vector3(w, 0.03, 4.8), Vector3(0, 0.03, z + 2.5))
	var n := 7
	for i in n + 1:
		var x := -w / 2 + 0.1 + i * (w - 0.2) / n
		g.block("white", Vector3(0.12, 3.1, 0.12), Vector3(x, 1.55, d / 2 - 0.1))
		if i < n and i != 3:
			var m := x + (w - 0.2) / n / 2
			for s: float in [-1.0, 1.0]:      # curtains tied to the posts
				g.quad("white", Vector3(m + s * 1.3, 0.9, d / 2 - 0.1), Vector3(m + s * 1.45, 0.9, d / 2 - 0.1), Vector3(m + s * 1.45, 3.0, d / 2 - 0.1), Vector3(m, 3.0, d / 2 - 0.1), true)
			g.post("terra", 0.2, 0.4, Vector3(m, 0, d / 2 + 0.4), 8, 0.26)
			_bush(Vector3(m, 0.85, d / 2 + 0.4), Vector3(0.6, 0.9, 0.6), 9)
	for i in 5:
		_bush(Vector3(-w / 2 + 2.0 + i * 4.4, 3.8, d / 2 - 0.7), Vector3(3.2, 0.9, 1.4), 24, 0.75)
		if i != 2:
			var t := Vector3(-w / 2 + 2.0 + i * 4.4, 0, z + 2.4)
			g.post("wood", 0.45, 0.05, t + Vector3.UP * 0.72, 12)
			g.post("steel", 0.04, 0.72, t, 6)
			pl.hard(f, Vector3(0.8, 0.78, 0.8), t + Vector3.UP * 0.39)
	g.block("cream", Vector3(6.4, 1.3, 0.16), Vector3(-5.0, 4.3, d / 2 - 0.1))
	_text(f, str(v_("tea_sign")), Vector3(-5.0, 4.3, d / 2), 0.8, Color(0.5, 0.2, 0.25))
	pl.stand(f, Vector3(1.0, 0.04, z + 1.6), Vector3(1, 0, 0), "stand")
	pl.stand(f, Vector3(2.4, 0.04, z + 1.6), Vector3(-1, 0, 0), "stand")


## The low row of closed shops at the very end.
func _shutters(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2 - 1.0, 0.0, 3.3, "cream2")
	_front(-w / 2, w / 2, 0.0, d / 2 - 1.0, 3.3, 7, ["shut"], "clean")
	g.quad("rust", Vector3(-w / 2 - 0.4, 3.5, d / 2 + 0.8), Vector3(w / 2 + 0.4, 3.5, d / 2 + 0.8), Vector3(w / 2 + 0.4, 4.1, -d / 2), Vector3(-w / 2 - 0.4, 4.1, -d / 2), true)
	_pole(Vector3(-w / 2 + 6.0, 0, d / 2 + 1.0))
	pl.city.palms.append(f * Transform3D(Basis().scaled(Vector3.ONE * 1.4), Vector3(w / 2 + 1.5, 0, 0)))


# --- Commerce Point -------------------------------------------------------------------------------------------------------------------------------------------------

## The college behind its fence: cream and green, three floors of galleries, the long board over the gate.
func _college(f: Transform3D, w: float, d: float) -> void:
	_body(f, -w / 2, w / 2, -d / 2, d / 2, 0.0, 10.5, "cream2")
	_front(-w / 2, w / 2, 0.0, d / 2, 3.5, 22, ["win", "win", "win"], "mint")
	for y: float in [3.5, 7.0, 10.5]:
		g.block("net", Vector3(w + 0.6, 0.2, 1.1), Vector3(0, y, d / 2 + 0.4))
	g.block("cream2", Vector3(12.0, 13.4, 2.0), Vector3(0, 6.7, d / 2 + 0.6))
	for i in 5:
		g.block("pane", Vector3(0.9, 8.4, 0.1), Vector3(-4.0 + i * 2.0, 7.6, d / 2 + 1.62))
	g.block("dark", Vector3(4.0, 3.0, 0.1), Vector3(0, 1.5, d / 2 + 1.63))
	pl.hard(f, Vector3(12.0, 13.4, 2.0), Vector3(0, 6.7, d / 2 + 0.6), true)
	var z := d / 2 + 4.6
	g.block("blue", Vector3(22.0, 2.0, 0.16), Vector3(-16.0, 3.3, z))
	g.block("white", Vector3(22.0, 0.7, 0.18), Vector3(-16.0, 3.9, z))
	_text(f, str(v_("college_sign")), Vector3(-16.0, 2.95, z + 0.1), 1.0, Color(1, 1, 1))
	for x: float in [-26.0, -16.0, -6.0]:
		g.bar("steel", Vector3(x, 0, z - 0.1), Vector3(x, 4.3, z - 0.1), 0.12)
	for e: Array in [[-w / 2, -3.0], [3.0, w / 2]]:
		var c: float = (e[0] + e[1]) / 2
		g.block("cream2", Vector3(e[1] - e[0], 0.7, 0.3), Vector3(c, 0.35, z))
		_rail(f, Vector3(e[0], 0.7, z), Vector3(e[1], 0.7, z), 1.1, "net")
		pl.hard(f, Vector3(e[1] - e[0], 0.7, 0.3), Vector3(c, 0.35, z))
	for i in 7:
		pl.city.tree(f * Vector3(-w / 2 + 6.0 + i * 13.0 + (3.0 if i == 3 else 0.0), 0, d / 2 + 3.0), i % 2 == 1)
	# Before the gate: a snack cart under an umbrella, a fruit stall, students.
	pl.stall(g, f, Transform3D(Basis(), Vector3(-9.0, 0, z + 1.5)), "sweets", "fresh")
	pl.stall(g, f, Transform3D(Basis(), Vector3(9.0, 0, z + 1.5)), "tea", "yellow")
	g.post("steel", 0.04, 2.6, Vector3(-13.0, 0, z + 1.4), 6)
	for k in 8:
		var a := TAU * k / 8
		var b := TAU * (k + 1) / 8
		g.tri(["fresh", "yellow", "green", "blue"][k % 4], Vector3(-13.0, 2.75, z + 1.4), Vector3(-13.0 + cos(b) * 1.5, 2.2, z + 1.4 + sin(b) * 1.5), Vector3(-13.0 + cos(a) * 1.5, 2.2, z + 1.4 + sin(a) * 1.5))
	for i in 8:
		pl.stand(f, Vector3(-6.0 + i * 1.7, 0, z + 1.2 + (i % 3) * 0.6), Vector3(-1 if i % 2 else 1, 0, 0.3), "phone" if i % 3 == 1 else "stand")
	pl.spots["college"] = f * Vector3(0, 0.05, z + 2.0)

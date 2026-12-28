class_name D29Facades
extends RefCounted
## Draft 29.4: houses as they stand in Guwahati, besides the kit of shops: seen near and far the same, a few hundred triangles each.
##   college   cream blocks of three storeys with fins between the windows (as the older blocks of the university in Panbazar)
##   glass     offices with a front of blue, green or brown glass over the shops (G.S. Road, Zoo Road)
##   flats     apartments with balconies all along the front
##   court     the High Court: white, terracotta bands over the windows, red hipped roofs, a fence with cream posts
##   planetarium   low, of red brick, walls that lean back, a white dome, a round flower bed before it
## After photos on Wikimedia Commons, only looked at. `k` of a house stands in the plan (docs/gauhati_map/convert.py).

const GLASS := [Color(0.1, 0.2, 0.28), Color(0.08, 0.22, 0.22), Color(0.2, 0.15, 0.11), Color(0.13, 0.16, 0.21)]


static func _wall(g: D29Shapes, mat: String, a: Vector3, way: Vector3, out: Vector3, l: float, y0: float, y1: float, off := 0.0) -> void:
	var o := a + out * off
	g.quad(mat, o + Vector3.UP * y0, o + way * l + Vector3.UP * y0, o + way * l + Vector3.UP * y1, o + Vector3.UP * y1)


static func college(g: D29Shapes, h: Dictionary) -> void:
	g.paints({"cw": Color(0.84, 0.8, 0.68, D24Boxes.ROOF), "cf": Color(0.9, 0.87, 0.78, 1), "cg": Color(0.1, 0.12, 0.12, D29Look.GLASS), "cb": Color(0.4, 0.34, 0.28, 1), "cr": Color(0.6, 0.58, 0.53, D24Boxes.ROOF)})
	var top: float = h["top"]
	var n := int(h["f"])
	var fh := top / n
	for e: Array in D29City._edges(h["poly"]):
		var a: Vector3 = e[0]
		var way: Vector3 = e[1]
		var out: Vector3 = e[2]
		var l: float = e[3]
		var b := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		_wall(g, "cw", a, way, out, l, 0.0, top + 0.9)
		_wall(g, "cb", a, way, out, l, 0.0, 0.7, 0.03)
		if l < 3.0:
			continue
		g.box("cf", Vector3(l + 0.8, 0.22, 0.9), a + way * l / 2 + Vector3.UP * (top + 0.1) + out * 0.3, b)
		var bays := maxi(1, roundi(l / 3.1))
		var w := l / bays
		for i in bays + 1:
			g.box("cf", Vector3(0.22, top - 0.7, 0.5), a + way * minf(maxf(i * w, 0.11), l - 0.11) + Vector3.UP * (0.7 + (top - 0.7) / 2) + out * 0.25, b)
		for y in n:
			_wall(g, "cf", a, way, out, l, y * fh + fh * 0.28, y * fh + fh * 0.33, 0.18)
			for i in bays:
				var c := a + way * (i * w + 0.3)
				_wall(g, "cg", c, way, out, w - 0.6, y * fh + fh * 0.36, y * fh + fh * 0.84, 0.04)
				for q: float in [0.33, 0.66]:
					_wall(g, "cb", c + way * ((w - 0.6) * q - 0.03), way, out, 0.06, y * fh + fh * 0.36, y * fh + fh * 0.84, 0.06)
				_wall(g, "cb", c, way, out, w - 0.6, y * fh + fh * 0.66, y * fh + fh * 0.68, 0.06)
	g.cover("cr", h["poly"], top)


static func glass(g: D29Shapes, h: Dictionary, gf: float, fh: float) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = h["seed"]
	var c: Color = GLASS[own.randi() % GLASS.size()]
	var t: Color = h["tint"]
	g.paints({"gb": Color(0.78, 0.79, 0.8, 1) if own.randf() < 0.6 else Color(0.5, 0.2, 0.14, 1), "gm": Color(0.55, 0.57, 0.6, 1), "gw": Color(t, D24Boxes.ROOF)})
	for k in 3:
		g.paint["g%d" % k] = Color(c.r * (0.8 + k * 0.32), c.g * (0.8 + k * 0.32), c.b * (0.8 + k * 0.34), D29Look.GLASS)
	var top: float = h["top"]
	for e: Array in D29City._edges(h["poly"]):
		var a: Vector3 = e[0]
		var way: Vector3 = e[1]
		var out: Vector3 = e[2]
		var l: float = e[3]
		var front: bool = h["shops"][e[4]]
		if not front:
			_wall(g, "gw", a, way, out, l, gf, top + 0.8)
			for n in range(1, int(h["f"])):      # (windows in a strip)
				_wall(g, "g1", a + way * l * 0.2, way, out, l * 0.6, gf + (n - 1) * fh + 1.0, gf + (n - 1) * fh + 2.2, 0.03)
			continue
		var pier := minf(1.3, l * 0.12)
		_wall(g, "gb", a, way, out, pier, gf, top + 1.6, 0.35)
		_wall(g, "gb", a + way * (l - pier), way, out, pier, gf, top + 1.6, 0.35)
		_wall(g, "gb", a, way, out, l, top - 0.2, top + 1.6, 0.34)
		_wall(g, "gb", a, way, out, l, gf - 0.1, gf + 0.45, 0.34)
		g.quad("gb", a + Vector3.UP * (gf - 0.1), a + Vector3.UP * (gf - 0.1) + out * 0.35, a + way * l + Vector3.UP * (gf - 0.1) + out * 0.35, a + way * l + Vector3.UP * (gf - 0.1), true)
		var bays := maxi(2, roundi((l - pier * 2) / 1.7))
		var w := (l - pier * 2) / bays
		for n in range(1, int(h["f"])):
			var y := gf + (n - 1) * fh
			for i in bays:
				_wall(g, "g%d" % (own.randi() % 3), a + way * (pier + i * w), way, out, w, y, y + fh, 0.2)
			_wall(g, "gm", a + way * pier, way, out, l - pier * 2, y + fh - 0.1, y + fh, 0.24)
		for i in range(1, bays):
			_wall(g, "gm", a + way * (pier + i * w - 0.04), way, out, 0.08, gf, top, 0.24)


static func flats(g: D29Shapes, h: Dictionary, gf: float, fh: float) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = h["seed"]
	var t: Color = h["tint"]
	var s: Color = [Color(0.62, 0.3, 0.2), Color(0.24, 0.36, 0.42), Color(0.7, 0.52, 0.26), Color(0.42, 0.46, 0.34)][own.randi() % 4]
	g.paints({"fw": Color(t, D24Boxes.ROOF), "fs": Color(s, D24Boxes.ROOF), "fl": Color(0.85, 0.83, 0.78, 1), "fd": Color(0.09, 0.1, 0.11, D29Look.GLASS), "fr": Color(0.3, 0.3, 0.3, 1)})
	var top: float = h["top"]
	for e: Array in D29City._edges(h["poly"]):
		if not h["shops"][e[4]]:
			continue
		var a: Vector3 = e[0]
		var way: Vector3 = e[1]
		var out: Vector3 = e[2]
		var l: float = e[3]
		var b := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		_wall(g, "fw", a, way, out, l, gf, top + 0.9)
		var stair := l * own.randf_range(0.36, 0.5)
		g.box("fs", Vector3(2.4, top - gf + 2.0, 0.9), a + way * (stair + 1.2) + Vector3.UP * (gf + (top - gf + 2.0) / 2) + out * 0.4, b)
		for n in range(1, int(h["f"])):
			var y := gf + (n - 1) * fh
			_wall(g, "fd", a + way * (stair + 0.8), way, out, 0.8, y + 0.9, y + 2.0, 0.87)
			for part: Array in [[0.4, stair - 0.3], [stair + 2.7, l - 0.4]]:
				var w: float = part[1] - part[0]
				if w < 2.0:
					continue
				var m: Vector3 = a + way * (part[0] + w / 2)
				g.box("fl", Vector3(w, 0.16, 1.2), m + Vector3.UP * (y + 0.02) + out * 0.6, b)
				if n % 2 or own.randf() < 0.5:
					g.box("fs" if own.randf() < 0.3 else "fl", Vector3(w, 0.85, 0.08), m + Vector3.UP * (y + 0.5) + out * 1.16, b)
				else:
					for q: float in [0.4, 0.95]:
						g.box("fr", Vector3(w, 0.05, 0.05), m + Vector3.UP * (y + q) + out * 1.16, b)
				_wall(g, "fd", a + way * (part[0] + w * 0.12), way, out, 1.0, y + 0.1, y + 2.2, 0.03)
				_wall(g, "fd", a + way * (part[0] + w * 0.5), way, out, minf(1.6, w * 0.38), y + 0.95, y + 2.2, 0.03)
		g.box("fl", Vector3(l, 0.14, 1.3), a + way * l / 2 + Vector3.UP * (top + 0.02) + out * 0.62, b)


## A hipped roof over w x l (its ridge along z).
static func hip(g: D29Shapes, mat: String, w: float, l: float, y: float, h: float, over := 0.8) -> void:
	var x := w / 2 + over
	var z := l / 2 + over
	var r := maxf(z - x, 0.0)
	var low := y - 0.15
	for s: float in [1.0, -1.0]:
		g.quad(mat, Vector3(s * x, low, z * s), Vector3(s * x, low, -z * s), Vector3(0, y + h, -r * s), Vector3(0, y + h, r * s))
		g.tri(mat, Vector3(-s * x, low, s * z), Vector3(s * x, low, s * z), Vector3(0, y + h, s * r))
		g.quad("white", Vector3(-x, low, -z), Vector3(x, low, -z), Vector3(x, low, z), Vector3(-x, low, z), true)


static func court(pl: D29Places, p: PackedVector2Array) -> void:
	var g := pl.shapes().paints({"wall": Color(0.87, 0.86, 0.82, D24Boxes.ROOF), "red": Color(0.52, 0.13, 0.1, D24Boxes.TIN), "window": Color(0.09, 0.1, 0.11, D29Look.GLASS), "dark": Color(0.09, 0.1, 0.11, 1)})
	var fh := 3.9
	var top := fh * 3
	g.extrude("wall", "stone", p, 0.0, top)
	for e: Array in D29City._edges(p):
		var a: Vector3 = e[0]
		var way: Vector3 = e[1]
		var out: Vector3 = e[2]
		var l: float = e[3]
		var b := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		var bays := maxi(1, roundi(l / 3.4))
		var w := l / bays
		g.box("stone", Vector3(l + 0.3, 0.7, 0.3), a + way * l / 2 + Vector3.UP * 0.35, b)
		for y in 3:
			g.box("terra", Vector3(l + 1.0, 0.24, 1.1), a + way * l / 2 + Vector3.UP * (y * fh + fh - 0.1) + out * 0.35, b)
			for i in bays:
				if w < 1.8:
					continue
				var m := a + way * (i + 0.5) * w + Vector3.UP * (y * fh + 2.0)
				g.box("window", Vector3(w * 0.42, 1.6, 0.08), m, b)
				g.box("terra", Vector3(w * 0.56, 0.12, 0.6), m + Vector3.UP * 0.95 + out * 0.3, b)
				g.box("terra", Vector3(w * 0.5, 0.1, 0.24), m - Vector3.UP * 0.85 + out * 0.08, b)
				for q: float in [-0.14, 0.0, 0.14]:      # (Draft 30: flat, were boxes)
					var c := m + way * w * q + out * 0.07
					var h := way * 0.03
					g.quad("white", c - h - Vector3.UP * 0.8, c + h - Vector3.UP * 0.8, c + h + Vector3.UP * 0.8, c - h + Vector3.UP * 0.8, true)
	for q: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(p):
		var pts := PackedVector3Array()
		for v in q:
			pts.append(Vector3(v.x, 0, v.y))
			pts.append(Vector3(v.x, 26, v.y))
		pl.city.solid_points(pts)
		var area := 0.0
		for i in q.size():
			area += q[i].cross(q[(i + 1) % q.size()]) / 2
		if absf(area) < 60.0:
			continue
		var f := D29City._assam_frame({"poly": q})
		g.frame = f[0]
		hip(g, "red", f[1], f[2], top, minf(f[1], f[2]) * 0.24)
		g.frame = Transform3D()
	# The fence, where there is room between it and the street.
	var line: PackedVector2Array = Geometry2D.offset_polygon(p, 6.0, Geometry2D.JOIN_MITER)[0]
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var n := maxi(1, roundi(a.distance_to(b) / 3.2))
		for k in n:
			var u := a.lerp(b, float(k) / n)
			var v := a.lerp(b, float(k + 1) / n)
			var m := Vector3((u.x + v.x) / 2, 0, (u.y + v.y) / 2)
			if pl.city.on_path(m) > -0.4 or not pl.city.is_free(m, 0.6):
				continue
			var way := Vector3(v.x - u.x, 0, v.y - u.y)
			var l := way.length()
			var bas := Basis(way / l, Vector3.UP, (way / l).cross(Vector3.UP))
			g.box("white", Vector3(l, 0.8, 0.25), m + Vector3.UP * 0.4, bas)
			g.box("cream", Vector3(0.4, 2.1, 0.4), Vector3(u.x, 1.05, u.y), bas)
			for y: float in [1.0, 1.75]:
				g.box("dark", Vector3(l, 0.04, 0.04), m + Vector3.UP * y, bas)
			D29Centre.spikes(g, "dark", Vector3(u.x, 0, u.y), Vector3(v.x, 0, v.y), 0.8, 1.9, 0.4)      # (Draft 30: flat, were boxes)
			pl.city.solid(Vector3(l, 2.2, 0.3), m + Vector3.UP * 1.1, bas)
	pl.put(g, "Court", 520.0)


## `c` = the middle, z towards the street.
static func planetarium(pl: D29Places, f: Transform3D) -> void:
	var g := pl.shapes().paints({"brick": Color(0.56, 0.27, 0.18, D24Boxes.BRICK), "brick2": Color(0.62, 0.32, 0.21, D24Boxes.BRICK), "ring": Color(0.42, 0.52, 0.13, D29Look.LEAF), "pool": Color(0.42, 0.66, 0.76, 1.0)})
	g.frame = f
	var n := 16
	for i in n:        # a ring of brick walls that lean back, every second one stands out
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var r := 13.4 if i % 2 else 12.2
		var h := 4.6 if i % 2 else 5.4
		var p := func(t: float, q: float, y: float) -> Vector3: return Vector3(sin(t) * q, y, cos(t) * q)
		g.quad("brick" if i % 2 else "brick2", p.call(a, r + 0.9, 0.0), p.call(b, r + 0.9, 0.0), p.call(b, r, h), p.call(a, r, h))
		g.quad("terra", p.call(a, r, h), p.call(b, r, h), p.call(b, 6.0, h), p.call(a, 6.0, h))
		for s: float in [a, b]:
			g.quad("brick", p.call(s, r + 0.9, 0.0), p.call(s, 11.0, 0.0), p.call(s, 11.0, 5.4), p.call(s, r, h), true)
		var m := (a + b) / 2
		if i % 2 and absf(angle_difference(m, 0.0)) > 0.5:
			for k in 3:
				var t := Basis(Vector3.UP, m)
				g.block("window", Vector3(0.5, 2.4, 0.2), t * Vector3((k - 1) * 1.15, 2.3, r * cos(PI / n) + 0.42), m)
	g.post("white", 8.6, 1.3, Vector3(0, 5.2, 0), 32)
	var line: Array = []
	for k in 9:
		line.append([8.3 * cos(k / 8.0 * PI / 2), 6.6 * sin(k / 8.0 * PI / 2)])
	g.turned("white", Vector3(0, 6.4, 0), line, 32)
	for i in 3:        # the porch: brick gates one behind the other
		var z := 14.6 + i * 2.6
		for s: float in [-1.0, 1.0]:
			g.block("brick2", Vector3(1.0, 3.8, 0.9), Vector3(s * 3.4, 1.9, z))
			pl.hard(f, Vector3(1.0, 3.8, 0.9), Vector3(s * 3.4, 1.9, z))
		g.block("brick2", Vector3(8.2, 0.9, 0.9), Vector3(0, 4.2, z))
	g.block("dark", Vector3(3.6, 2.8, 0.2), Vector3(0, 1.4, 13.4))
	for s: float in [-1.0, 1.0]:
		g.block("brick", Vector3(0.6, 0.6, 9.0), Vector3(s * 3.4, 4.6, 16.4))
	# The round bed with its basin.
	var at := Vector3(0, 0, 25.0)
	g.post("white", 4.4, 0.25, at, 28)
	g.post("ring" if D29Centre.on() else "leaf", 4.2, 0.7, at, 28)
	g.post("terra", 2.7, 0.75, at, 24)
	g.post("white", 1.9, 1.0, at, 24)
	g.post("pool" if D29Centre.on() else "tarp", 1.7, 1.02, at, 24)
	for i in 30:
		var a := TAU * i / 30
		g.block(["fresh", "yellow", "pink"][i % 3], Vector3.ONE * 0.22, at + Vector3(sin(a) * 3.6, 0.76, cos(a) * 3.6), a)
	pl.hard(f, Vector3(7.4, 1.0, 7.4), at + Vector3.UP * 0.5)
	var pts := PackedVector3Array()
	for i in n:
		for y: float in [0.0, 26.0]:
			pts.append(f * Vector3(sin(TAU * i / n) * 13.6, y, cos(TAU * i / n) * 13.6))
	pl.city.solid_points(pts)
	g.frame = Transform3D()
	pl.put(g, "Planetarium", 520.0)

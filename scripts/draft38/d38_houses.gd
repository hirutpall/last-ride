class_name D38Houses
extends RefCounted
## The buildings upgrade in Gauhati ([d38_houses]): so that the houses no longer look like boxes, after pictures of the real streets.
##   tops()   on the roof, seen near and far: a tin roof on posts over a part of the terrace, pillars with iron that wait for the next storey
##   hut()    the house of the stairs on the far houses (near ones: D29Roofs.draw)
##   sides()  near him: pillars and floor slabs that stand out, sunshades, pipes, small windows of the bathrooms, meters, tin over the doors
##   front()  what a wall to the street gets, near and far the same: verandahs over several bays, a tower with the stairs, or a grid of concrete
##   porch()  which bay of a side gets verandahs one over the other (pieces of the kit, set by D29City._near)
## Everything goes into the meshes D29City makes anyway (D29Shapes: one drawing for each square). The tin roof is solid with its posts
## (`solid`, from D29Roofs) and nobody lands under it (`under`); it never covers the whole roof, nor a token box.

const OVER := 2.5      # its lower edge over the terrace
const TINS := [Color(0.42, 0.2, 0.14), Color(0.2, 0.34, 0.5), Color(0.22, 0.4, 0.3), Color(0.52, 0.53, 0.54), Color(0.5, 0.46, 0.4), Color(0.45, 0.16, 0.12)]
const TRIMS := [Color(0.62, 0.6, 0.55), Color(0.86, 0.84, 0.78), Color(0.55, 0.29, 0.2), Color(0.5, 0.52, 0.5), Color(0.72, 0.57, 0.34)]
const ACCENTS := [Color(0.58, 0.27, 0.18), Color(0.86, 0.83, 0.75), Color(0.3, 0.44, 0.5), Color(0.78, 0.58, 0.26), Color(0.45, 0.5, 0.36), Color(0.62, 0.6, 0.56), Color(0.7, 0.42, 0.36)]


static func on() -> bool:
	return Config.has_value("d38_houses", "enabled") and bool(Config.value("d38_houses", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d38_houses", key))


## A number 0..1 that belongs to this house and to `what`.
static func dice(h: Dictionary, what: int) -> float:
	return float(hash(Vector2i(int(h["seed"]), what)) % 10007) / 10007.0


## The tin roof: {t: frame of the house on the terrace, lo, hi: its corners in it (x, z), rise}; {} = none.
static func tin(h: Dictionary) -> Dictionary:
	if h.has("tin_roof"):
		return h["tin_roof"]
	var r := _tin(h) if on() and D29Roofs.on() and D29Roofs.flat(h) and h["k"] != "glass" and int(h["f"]) < 8 and dice(h, 1) < _f("tin_roofs") else {}
	h["tin_roof"] = r
	return r


static func _tin(h: Dictionary) -> Dictionary:
	var f := D29City._assam_frame(h)
	var w: float = f[1]
	var l: float = f[2]
	if w < 4.6 or l < 6.0:
		return {}
	var d := D29Roofs.door(h)
	if d.is_empty():
		return {}
	var at: Vector3 = (f[0] as Transform3D).affine_inverse() * (d["t"] as Transform3D).origin
	var s := 1.0 if at.z > 0.0 else -1.0      # the end where the stairs come up
	var deep := clampf(l * lerpf(0.4, 0.55, dice(h, 2)), 3.4, 9.0)
	var a := s * (l / 2 - 0.3)
	var b := a - s * deep
	var lo := Vector2(-w / 2 + 0.3, minf(a, b))
	var hi := Vector2(w / 2 - 0.3, maxf(a, b))
	for q: Vector2 in [lo, hi, Vector2(lo.x, hi.y), Vector2(hi.x, lo.y), Vector2(lo.x, (lo.y + hi.y) / 2), Vector2(hi.x, (lo.y + hi.y) / 2)]:
		var p: Vector3 = f[0] * Vector3(q.x, 0, q.y)
		if not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), h["poly"]):
			return {}
	var box := D29Roofs.box_at(h)
	if box != Vector3.INF:
		var q: Vector3 = (f[0] as Transform3D).affine_inverse() * box
		if q.x > lo.x - 1.2 and q.x < hi.x + 1.2 and q.z > lo.y - 1.2 and q.z < hi.y + 1.2:
			return {}
	var t: Transform3D = f[0]
	t.origin.y = h["top"]
	return {"t": t, "lo": lo, "hi": hi, "rise": lerpf(0.5, 0.95, dice(h, 3)), "gable": dice(h, 4) < 0.55}


## Is `q` under the tin roof (or so near that he would touch it)?
static func under(q: Vector3, h: Dictionary) -> bool:
	var r := tin(h)
	if r.is_empty():
		return false
	var p: Vector3 = (r["t"] as Transform3D).affine_inverse() * q
	return p.x > r["lo"].x - 0.5 and p.x < r["hi"].x + 0.5 and p.z > r["lo"].y - 0.5 and p.z < r["hi"].y + 0.5


static func _posts(r: Dictionary) -> Array:
	var lo: Vector2 = r["lo"]
	var hi: Vector2 = r["hi"]
	var out: Array = []
	var n := 2 if hi.y - lo.y < 6.5 else 3
	for x: float in [lo.x + 0.12, hi.x - 0.12]:
		for i in n:
			out.append(Vector2(x, lerpf(lo.y + 0.15, hi.y - 0.15, float(i) / (n - 1))))
	return out


## (another thread) What stands on the roof, near and far the same.
static func tops(g: D29Shapes, h: Dictionary, fine: bool) -> void:
	if not on() or not D29Roofs.flat(h):
		return
	_fronts(g, h, fine)
	var r := tin(h)
	var old := g.frame
	if not r.is_empty():
		g.paints({"t_tin": Color(TINS[int(dice(h, 5) * TINS.size())], D24Boxes.TIN), "t_iron": Color(0.3, 0.3, 0.3, 1), "t_wall": Color(h["tint"], D24Boxes.PLASTER)})
		g.frame = r["t"]
		var lo: Vector2 = r["lo"]
		var hi: Vector2 = r["hi"]
		var rise: float = r["rise"]
		var m := (lo + hi) / 2
		var low := OVER
		if r["gable"]:
			for s: float in [1.0, -1.0]:
				var a := Vector3(m.x + s * (hi.x - lo.x) / 2, low, m.y + s * (hi.y - lo.y) / 2)
				var b := Vector3(a.x, low, m.y - s * (hi.y - lo.y) / 2)
				g.quad("t_tin", a, b, Vector3(m.x, low + rise, b.z), Vector3(m.x, low + rise, a.z), true)
		else:
			g.quad("t_tin", Vector3(lo.x, low, hi.y), Vector3(hi.x, low + rise, hi.y), Vector3(hi.x, low + rise, lo.y), Vector3(lo.x, low, lo.y), true)
		for p: Vector2 in _posts(r):
			var high := low if r["gable"] or p.x < m.x else low + rise
			g.block("t_iron", Vector3(0.08, high, 0.08), Vector3(p.x, high / 2, p.y))
		if fine:
			for z: float in [lo.y + 0.15, hi.y - 0.15]:
				g.block("t_iron", Vector3(hi.x - lo.x, 0.07, 0.05), Vector3(m.x, low - 0.04, z))
			for x: float in [lo.x + 0.12, hi.x - 0.12]:
				g.block("t_iron", Vector3(0.05, 0.07, hi.y - lo.y), Vector3(x, low - 0.04 if r["gable"] or x < m.x else low + rise - 0.06, m.y))
	g.frame = old
	for p: Vector3 in stumps(h):
		g.paints({"t_bare": Color(0.5, 0.49, 0.46, D24Boxes.ROOF), "t_rust": Color(0.3, 0.16, 0.1, 1)})
		g.box("t_bare", Vector3(0.28, 1.25, 0.28), p + Vector3.UP * 0.62)
		if fine:
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				g.box("t_rust", Vector3(0.025, 0.75, 0.025), p + Vector3(e.x * 0.09, 1.6, e.y * 0.09))


## Which look the street wall `e` of a house has: {style, from, to (metres along it)}; {} = the plain one.
static func front(h: Dictionary, e: Array) -> Dictionary:
	var l: float = e[3]
	if not on() or h["back"] or not h["k"] in ["flat", "shop"] or not h["shops"][e[4]] or int(h["f"]) < 2 or l < 5.4:
		return {}
	var d := dice(h, 60 + int(e[4]))
	var bays := maxi(1, roundi(l / 3.0))
	var w := l / bays
	var flip := dice(h, 61 + int(e[4])) < 0.5
	if d < _f("verandahs"):      # (some of the wall stays free: SUPER SPRINT runs up there)
		var n := clampi(int(bays * lerpf(0.4, 0.8, dice(h, 62))), 1, bays - 1)
		return {"style": "verandah", "from": 0.0 if flip else (bays - n) * w, "to": n * w if flip else l}
	d -= _f("verandahs")
	if d < _f("towers"):
		var i := int(dice(h, 63) * bays)
		return {"style": "tower", "from": i * w + 0.25, "to": (i + 1) * w - 0.25}
	return {"style": "grid", "from": 0.0, "to": l} if d - _f("towers") < _f("grids") else {}


static func _fronts(g: D29Shapes, h: Dictionary, fine: bool) -> void:
	var gf := float(Config.value("env_shops", "ground_floor_height"))
	var fh := float(Config.value("env_shops", "floor_height"))
	var top: float = h["top"]
	gf = top - (int(h["f"]) - 1) * fh if absf(gf + (int(h["f"]) - 1) * fh - top) > 0.01 else gf      # (as D29City counts)
	var c: Color = ACCENTS[int(dice(h, 64) * ACCENTS.size())]
	var c2: Color = ACCENTS[[1, 5, 5, 0, 1, 2][int(dice(h, 65) * 6)]]      # (mostly a quiet one beside the first)
	for e: Array in D29City._edges(h["poly"]):
		var s := front(h, e)
		if s.is_empty():
			continue
		g.paints({"f_a": Color(c, D24Boxes.PLASTER), "f_b": Color(c2, D24Boxes.PLASTER), "f_slab": Color(0.66, 0.64, 0.59, D24Boxes.ROOF), "f_iron": Color(0.16, 0.17, 0.17, 1), "f_dark": Color(0.08, 0.09, 0.1, D29Look.GLASS), "f_tin": Color(TINS[int(dice(h, 66) * TINS.size())], D24Boxes.TIN)})
		var way: Vector3 = e[1]
		var out: Vector3 = e[2]
		var wide: float = s["to"] - s["from"]
		var m: Vector3 = e[0] + way * (s["from"] + wide / 2)
		var b := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		var kind := dice(h, 67)
		match s["style"]:
			"verandah":
				var deep := 1.05
				var posts := maxi(1, roundi(wide / 3.0))
				for n in range(1, int(h["f"])):
					var y := gf + (n - 1) * fh
					g.box("f_slab", Vector3(wide, 0.16, deep), m + Vector3.UP * (y + 0.02) + out * deep / 2, b)
					if kind < 0.45:      # a low wall
						g.box("f_a", Vector3(wide, 0.85, 0.1), m + Vector3.UP * (y + 0.52) + out * (deep - 0.05), b)
					else:      # iron: rails (their bars only near him: `sides`)
						for q: float in ([0.15, 0.95] if kind < 0.8 else [0.15, 0.95, 1.75, 2.55]):
							g.box("f_iron", Vector3(wide, 0.05, 0.05), m + Vector3.UP * (y + q) + out * (deep - 0.05), b)
					for i in posts + 1:
						g.box("f_b", Vector3(0.2, fh - 0.14, 0.2), m + way * ((wide - 0.2) * (float(i) / posts - 0.5)) + Vector3.UP * (y + fh / 2 + 0.03) + out * (deep - 0.12), b)
				if dice(h, 68) < 0.5:      # its roof: tin, or a slab
					var u := way * (wide / 2 + 0.15)
					g.quad("f_tin", m - u + out * (deep + 0.35) + Vector3.UP * (top - 0.02), m + u + out * (deep + 0.35) + Vector3.UP * (top - 0.02), m + u + out * 0.08 + Vector3.UP * (top + 0.42), m - u + out * 0.08 + Vector3.UP * (top + 0.42), true)
				else:
					g.box("f_slab", Vector3(wide + 0.2, 0.18, deep + 0.15), m + Vector3.UP * (top + 0.02) + out * (deep + 0.15) / 2, b)
			"tower":
				var high := top + 2.0 - gf
				g.box("f_a", Vector3(wide, high, 0.6), m + Vector3.UP * (gf + high / 2) + out * 0.3, b)
				g.box("f_slab", Vector3(wide + 0.3, 0.14, 0.85), m + Vector3.UP * (top + 2.0) + out * 0.3, b)
				for n in range(1, int(h["f"])):      # light for the stairs: a dark slit with fins of concrete
					var y := gf + (n - 1) * fh
					g.box("f_dark", Vector3(wide * 0.42, 1.7, 0.05), m + Vector3.UP * (y + 1.6) + out * 0.61, b)
					for q: float in ([0.95, 1.38, 1.81, 2.24] if fine else [1.2, 2.0]):
						g.box("f_b", Vector3(wide * 0.5, 0.09, 0.14), m + Vector3.UP * (y + q) + out * 0.65, b)
			"grid":      # fins between the bays, ledges at every floor
				var bays := maxi(1, roundi(wide / 3.0))
				for i in bays + 1:
					g.box("f_a", Vector3(0.24, top + 0.75 - gf, 0.32), m + way * ((wide - 0.24) * (float(i) / bays - 0.5)) + Vector3.UP * (gf + (top + 0.75 - gf) / 2) + out * 0.16, b)
				for n in range(1, int(h["f"]) + 1):
					g.box("f_b", Vector3(wide, 0.2, 0.36), m + Vector3.UP * (gf + (n - 1) * fh + 0.02) + out * 0.18, b)


## Pillars that wait for the next storey: where they stand on the roof.
static func stumps(h: Dictionary) -> Array:
	if not on() or not D29Roofs.flat(h) or h["k"] == "glass" or dice(h, 6) > _f("stumps") or not tin(h).is_empty():
		return []
	var out: Array = []
	var p: PackedVector2Array = Geometry2D.offset_polygon(h["poly"], -0.32 if not Geometry2D.is_polygon_clockwise(h["poly"]) else 0.32, Geometry2D.JOIN_MITER)[0] if h["poly"].size() == 4 else PackedVector2Array()
	for q in p:
		out.append(Vector3(q.x, h["top"], q.y))
	return out


## The solid parts of it, for a body of D29Roofs.
static func solid(b: StaticBody3D, h: Dictionary) -> void:
	for p: Vector3 in stumps(h):
		D29City._put(b, Vector3(0.28, 1.25, 0.28), Transform3D(Basis(), p + Vector3.UP * 0.62))
	var r := tin(h)
	if r.is_empty():
		return
	var t: Transform3D = r["t"]
	var lo: Vector2 = r["lo"]
	var hi: Vector2 = r["hi"]
	for p: Vector2 in _posts(r):
		D29City._put(b, Vector3(0.1, OVER, 0.1), t * Transform3D(Basis(), Vector3(p.x, OVER / 2, p.y)))
	var pts := PackedVector3Array()
	for z: float in [lo.y, hi.y]:
		pts.append(t * Vector3(lo.x, OVER, z))
		pts.append(t * Vector3(hi.x, OVER if r["gable"] else OVER + r["rise"], z))
		pts.append(t * Vector3((lo.x + hi.x) / 2, OVER + r["rise"] * (1.0 if r["gable"] else 0.5) + (0.0 if r["gable"] else 0.05), z))
	D29City._put(b, pts, Transform3D())


## (another thread) The house of the stairs of a far house: [corner, along, out, length] of its walls.
static func hut(h: Dictionary) -> Array:
	var d := D29Roofs.door(h) if on() and D29Roofs.on() else {}
	if d.is_empty() or not d["hut"]:
		return []
	var t: Transform3D = d["t"]
	var out: Array = []
	for k in 4:
		var n := t.basis * Vector3.RIGHT.rotated(Vector3.UP, k * PI / 2)
		var way := Vector3(n.z, 0, -n.x)
		out.append([t.origin + n * D29Roofs.HUT / 2 - way * D29Roofs.HUT / 2, way, n, D29Roofs.HUT])
	return out


## Which bay of the side `e` gets verandahs, -1 = none: only where it looks at open ground.
static func porch(h: Dictionary, e: Array, bays: int, others: Array, r: Rect2) -> int:
	if not on() or int(h["f"]) < 2 or e[3] < 3.6 or dice(h, 20 + int(e[4])) > _f("porches"):
		return -1
	var i := int(dice(h, 30 + int(e[4])) * bays)
	var m: Vector3 = e[0] + e[1] * (i + 0.5) * e[3] / bays
	for off: float in [0.7, 1.7, 2.6]:
		for s: float in [-1.4, 0.0, 1.4]:
			var p: Vector3 = m + e[2] * off + e[1] * s
			var q := Vector2(p.x, p.z)
			if not r.has_point(q) or others.any(func(o: Dictionary) -> bool: return o != h and Geometry2D.is_point_in_polygon(q, o["poly"])):
				return -1
	return i


## (another thread) What stands out of the walls near him.
static func sides(g: D29Shapes, h: Dictionary, gf: float, fh: float, juts: Array, porches: Dictionary) -> void:
	if not on() or h["k"] in ["assam", "college", "glass"]:
		return
	var low := D19Detail.low()
	var n := int(h["f"])
	var top: float = h["top"]
	var trim: Color = TRIMS[int(dice(h, 7) * TRIMS.size())]
	var frame := dice(h, 8) < 0.7
	var bare := D29City._finish(h, false).a < 0.9
	g.paints({"s_trim": Color(0.5, 0.49, 0.46, D24Boxes.ROOF) if bare else Color(trim, D24Boxes.PLASTER), "s_slab": Color(0.62, 0.6, 0.55, D24Boxes.ROOF), "s_tin": Color(TINS[int(dice(h, 9) * TINS.size())], D24Boxes.TIN),
		"s_pipe": Color([Color(0.6, 0.58, 0.54), Color(0.3, 0.3, 0.3), Color(0.5, 0.34, 0.24)][int(dice(h, 10) * 3)], 1), "s_dark": Color(0.07, 0.08, 0.09, D29Look.GLASS), "s_iron": Color(0.2, 0.2, 0.2, 1), "s_box": Color(0.45, 0.47, 0.46, D24Boxes.TIN)})
	for e: Array in D29City._edges(h["poly"]):
		var a: Vector3 = e[0]
		var way: Vector3 = e[1]
		var out: Vector3 = e[2]
		var l: float = e[3]
		if l < 1.2:
			continue
		var b := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		var street: bool = h["shops"][e[4]]
		var foot := gf if street else 0.0
		if frame and l > 3.0:      # its pillars; on a long wall one between two bays too
			for u: float in [0.17, l - 0.17]:
				g.box("s_trim", Vector3(0.34, top - foot, 0.2), a + way * u + Vector3.UP * (foot + top) / 2 + out * 0.03, b)
			if not street and l > 9.0:
				g.box("s_trim", Vector3(0.3, top, 0.18), a + way * roundf(l / 6.0) * 3.0 * (l / 3.0 / roundf(l / 3.0)) + Vector3.UP * top / 2 + out * 0.03, b)
		if street:
			var look := front(h, e)
			if not look.is_empty() and look["style"] != "grid":
				juts.append([a + way * (look["from"] + look["to"]) / 2.0, way, out, (look["to"] - look["from"]) / 2.0])
			if not low and not look.is_empty() and look["style"] == "verandah" and dice(h, 67) >= 0.45:
				var wide: float = look["to"] - look["from"]
				var bars := roundi(wide / 0.42)
				var high := Vector3.UP * (0.8 if dice(h, 67) < 0.8 else 2.4)
				for k in range(1, n):
					for i in range(1, bars):
						var p: Vector3 = a + way * (look["from"] + wide * i / bars) + Vector3.UP * (gf + (k - 1) * fh + 0.15) + out * 1.0
						g.quad("s_iron", p - way * 0.014, p + way * 0.014, p + way * 0.014 + high, p - way * 0.014 + high, true)
			if h["k"] == "flat" and not h["real"] and dice(h, 11) < _f("door_tin"):      # tin on irons over the doors
				var bays := maxi(1, roundi(l / 3.0))
				var i := int(dice(h, 12) * bays)
				var m := a + way * (i + 0.5) * l / bays
				var half := minf(l / bays / 2 - 0.1, 1.35)
				var u := way * half
				var y := Vector3.UP * minf(3.15, gf - 0.5)
				g.quad("s_tin", m - u + out * 1.15 + y - Vector3.UP * 0.38, m + u + out * 1.15 + y - Vector3.UP * 0.38, m + u + out * 0.1 + y, m - u + out * 0.1 + y, true)
				if not low:
					for s: float in [-0.8, 0.8]:
						g.bar("s_iron", m + u * s + out * 0.12 + y - Vector3.UP * 0.75, m + u * s + out * 1.05 + y - Vector3.UP * 0.37, 0.035)
				juts.append([m, way, out, half])
			continue
		for k in range(1, n):      # the slabs of the floors stand out
			g.box("s_slab", Vector3(l + 0.16, 0.15, 0.2), a + way * l / 2 + Vector3.UP * (gf + (k - 1) * fh + 0.02) + out * 0.04, b)
		var bays := maxi(1, roundi(l / (5.0 if h["back"] and not h["real"] else 3.0)))
		var w := l / bays
		if h["back"]:      # (its windows are painted on the wall: D29City._shell)
			for k in range(1, n):
				for i in bays:
					if not h["real"] and (i * 7 + k * 5 + int(h["seed"]) % 11) % 5 == 0:
						continue
					var m := a + way * w * (i + 0.5) + Vector3.UP * (gf + (k - 1) * fh)
					var wide: float = w * (0.44 if h["real"] else 0.28)
					g.box("s_slab", Vector3(wide + 0.36, 0.07, 0.46), m + Vector3.UP * 2.36 + out * 0.23, b)
					g.box("s_slab", Vector3(wide + 0.16, 0.07, 0.16), m + Vector3.UP * 0.9 + out * 0.08, b)
		if low:
			continue
		# A pipe down the wall, and beside it the little windows of the bathrooms.
		var at := l * lerpf(0.12, 0.3, dice(h, 40 + int(e[4])))
		var taken: int = porches.get(e[4], -1)
		if dice(h, 13 + int(e[4])) < _f("pipes") and l > 4.0 and (taken < 0 or absf((taken + 0.5) * w - at) > w / 2 + 0.3):
			var p := a + way * at + out * 0.09
			g.box("s_pipe", Vector3(0.1, top, 0.1), p + Vector3.UP * top / 2, b)
			g.box("s_pipe", Vector3(0.06, top * 0.7, 0.06), p + way * 0.2 + Vector3.UP * top * 0.35, b)
			for k in n:
				var y := 2.1 if k == 0 else gf + (k - 1) * fh + 2.0
				g.box("s_pipe", Vector3(0.5, 0.07, 0.07), p + way * 0.25 + Vector3.UP * (y - 1.3), b)
				if not h["back"] or k == 0:
					continue
				var c := p + way * 0.75 + Vector3.UP * y - out * 0.07
				if fposmod((c - a).dot(way), w) < w * 0.3 or fposmod((c - a).dot(way), w) > w * 0.7:
					g.box("s_dark", Vector3(0.45, 0.4, 0.05), c, b)
					g.box("s_slab", Vector3(0.6, 0.05, 0.2), c + Vector3.UP * 0.26 + out * 0.08, b)
		if dice(h, 50 + int(e[4])) < 0.3 and l > 4.0:      # the meters
			g.box("s_box", Vector3(0.5, 0.65, 0.16), a + way * (l * 0.86) + Vector3.UP * 1.55 + out * 0.08, b)
			g.box("s_pipe", Vector3(0.04, 2.0, 0.04), a + way * (l * 0.86) + Vector3.UP * 2.85 + out * 0.04, b)

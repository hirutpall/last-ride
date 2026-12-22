extends "res://scripts/tools/make_suit_mesh.gd"
## Draft 19: the other clothes of D19Clothes, made from the same tubes as the suit:
##   shirt   short sleeves, worn over the trousers     tucked  in the trousers, with a belt
##   kurta   long sleeves, long hem                    shorts  shirt and short trousers
##   towel   over the left shoulder (the drivers)
## Each also as <name>_low: a quarter of the triangles, without muscles and creases.
##   Godot --headless --path . --script res://scripts/tools/make_clothes_meshes.gd
## Out: assets/models/<name>.res, <name>_low.res, shirt_blood_0/1, shirt_dust_0/1

const ALL := ["shirt", "trim", "trousers", "belt"]
const SLEEVE := 0.15  # metres of the arm in a short sleeve

var kind := ""
var low := false


func _initialize() -> void:
	await process_frame
	rig = load("res://scripts/draft4/d4_rig.gd").new()
	rig.setup(0, Color.RED, false)
	root.add_child(rig)
	sk = rig.skeleton
	for l in [false, true]:
		low = l
		for k: String in ["shirt", "tucked", "kurta", "shorts"]:
			_one(k)
	quit()


func _one(k: String) -> void:
	kind = k
	shapes = []
	muscles = []
	torso = []
	parts = []
	if not low:
		_muscles()
	shapes.append("belly")
	_jacket()
	for i in 2:
		_sleeve(i)
		_leg(i)
	_pelvis()
	_front()
	var end := "_low.res" if low else ".res"
	_save(OUT + kind + end, ALL)
	if kind != "shirt":
		return
	parts = []
	_towel()
	_save(OUT + "towel" + end, ["towel"])
	if not low:
		for e in 2:
			parts = []
			_marks(1.0 if e == 0 else -1.0)
			_save(OUT + "shirt_blood_%d.res" % e, ["blood"])
			_save(OUT + "shirt_dust_%d.res" % e, ["dust"])


func _tube(surface: String, part: String, rings: Array, segs: int, round_uv: float, hang := Callable()) -> void:
	var short := kind != "kurta"
	if part == "torso":
		_body(rings)
	elif part.begins_with("arm") and short:
		var kept := rings.filter(func(r: Dictionary) -> bool: return float(r.v) <= SLEEVE)
		for r: Dictionary in kept:  # wide and loose at its end
			var k := 1.0 + 0.09 * smoothstep(0.03, SLEEVE, float(r.v))
			for h: String in ["hx", "zf", "zb"]:
				r[h] *= k
		rings = _closed(kept, 0.8)
	elif part == "cuff" and short:
		return
	elif part.begins_with("leg") and kind == "shorts":
		var kept := rings.filter(func(r: Dictionary) -> bool: return -float(r.v) >= 0.6)
		for r: Dictionary in kept:
			var k := 1.0 + 0.14 * smoothstep(-0.8, -0.6, float(r.v))
			for h: String in ["hx", "zf", "zb"]:
				r[h] *= k
		rings = _closed(kept, 0.82)
	elif (part.begins_with("leg") or part == "pelvis") and kind == "kurta":  # slim under the hem
		for r: Dictionary in rings:
			var k := 1.0 - 0.14 * smoothstep(-0.7, -0.8, float(r.v))
			for h: String in ["hx", "zf", "zb"]:
				r[h] *= k
	elif part == "pelvis" and kind == "tucked":
		for r: Dictionary in rings:
			var y: float = r.c.y
			if y > 1.0:
				r.c.y = lerpf(1.0, 1.062, (y - 1.0) / 0.13)
				r.v = -r.c.y
			r.hx = maxf(r.hx * 1.13, 0.0)
			r.zf *= 1.16
			r.zb *= 1.19
		var belt := []
		for t: Array in [[1.028, 0.97], [1.03, 1.02], [1.062, 1.02], [1.064, 0.93]]:
			belt.append(_ring(Vector3(0, t[0], 0), Vector3.RIGHT, Vector3.BACK, 0.19 * t[1], 0.129 * t[1], 0.132 * t[1], 2.3, {"Hips": 1.0}, t[0]))
		_tube("belt", "belt", belt, 24, 1.0)
	if low:
		var few := []
		for i in rings.size():
			var from_end := rings.size() - 1 - i
			if i < 1 or from_end < 2 or i % (3 if part.begins_with("arm") or part.begins_with("leg") else 2) == 0:
				few.append(rings[i])
		rings = few
		segs = maxi(int(segs * (0.4 if part != "torso" else 0.5)), 7)
	super._tube(_new_name(surface), part, rings, segs, round_uv, hang)


## The end goes back inside.
func _closed(rings: Array, k: float) -> Array:
	var last: Dictionary = rings[-1].duplicate()
	for h: String in ["hx", "zf", "zb"]:
		last[h] *= k
	rings.append(last)
	return rings


func _new_name(surface: String) -> String:
	return {"jacket": "shirt", "shirt": "trim", "lapel": "trim"}.get(surface, surface)


## The jacket's rings become a shirt (the same list is used by _jacket_at).
func _body(rings: Array) -> void:
	for r: Dictionary in rings:
		for h: String in ["hx", "zf", "zb"]:
			r[h] *= 0.965
	var from := {"shirt": 0.92, "shorts": 0.92, "tucked": 0.99, "kurta": 0.89}[kind] as float
	while float(rings[0].v) < from:
		rings.pop_front()
	if kind == "tucked":  # it goes into the belt, a little loose over it
		for r: Dictionary in rings:
			var y: float = r.v
			var k := 1.0 - 0.12 * smoothstep(1.06, 1.0, y) + 0.045 * exp(-pow((y - 1.1) / 0.03, 2.0))
			for h: String in ["hx", "zf", "zb"]:
				r[h] *= k
	elif kind == "kurta":  # longer, wider below
		for r: Dictionary in rings:  # room for the thighs in front
			r.zf *= 1.0 + 0.16 * smoothstep(1.06, 0.9, float(r.v))
		for y: float in [0.86, 0.83, 0.8, 0.77, 0.765]:
			var r: Dictionary = rings[0].duplicate()
			r.c = Vector3(0, y, 0)
			r.v = y
			var k := (1.02 if y > 0.766 else 0.93)
			for h: String in ["hx", "zf", "zb"]:
				r[h] *= k
			rings.push_front(r)
	else:
		var inside: Dictionary = _closed([rings[0]], 0.93)[1]
		inside.v -= 0.002
		rings.push_front(inside)


func _hang(q: Vector3, w: Dictionary) -> Dictionary:
	var out := super._hang(q, w)
	if q.y < 0.89:
		var side := "Left" if q.x > 0.0 else "Right"
		var other := "Right" if q.x > 0.0 else "Left"
		var k := lerpf(0.62, 0.93, smoothstep(0.89, 0.79, q.y))
		var mid := 0.5 * smoothstep(0.07, 0.0, absf(q.x))  # the middle hangs on both legs
		out = {"Hips": 1.0 - k, side + "UpLeg": k * (1.0 - mid), other + "UpLeg": k * mid}
	return out


## Buttons, pocket, collar.
func _front() -> void:
	var off := 0.0075 if low else 0.0035
	var from := {"shirt": 0.93, "shorts": 0.93, "tucked": 1.07, "kurta": 1.2}[kind] as float
	var rows := 7 if low else 16
	_strip("shirt", rows, 3, Vector2(0.03, 0.5), func(_v: float) -> float: return -0.017, func(_v: float) -> float: return 0.017, func(v: float) -> float: return lerpf(from, 1.525, v), off, off)
	for s: float in [-1.0, 1.0]:
		_strip("shirt", 4, 3, Vector2(0.05, 0.05), func(v: float) -> float: return s * lerpf(0.03, 0.004, v), func(v: float) -> float: return s * lerpf(0.05, 0.06, v), func(v: float) -> float: return lerpf(1.475, 1.535, v), off + 0.006, off + 0.004)
	if kind != "kurta":
		_strip("shirt", 4, 4, Vector2(0.08, 0.09), func(_v: float) -> float: return 0.065, func(_v: float) -> float: return 0.14, func(v: float) -> float: return lerpf(1.31, 1.395, v), off, off)
	if low:
		return
	var y := from + 0.05
	while y < 1.49:
		_blob("belt", "torso", 0.0065, 0.0065, 6, 0, func(d: Vector2) -> Array:
			var q := _jacket_at(d.x, y + d.y, off + 0.003)
			return [q, _jacket_w(q)], Vector3(0, y, 0))
		y += 0.085


func _blob(surface: String, part: String, radius: float, tall: float, rim: int, seed_: int, where: Callable, inside: Vector3) -> void:
	if part.begins_with("arm"):  # (bare arms)
		return
	super._blob(surface, part, radius, tall, rim, seed_, where, inside)


func _patch(surface: String, part: String, cols: int, rows: int, size: Vector2, where: Callable, inside: Vector3) -> void:
	super._patch(_new_name(surface), part, cols, rows, size, where, inside)


## From the chest over the left shoulder down the back; two dark stripes near its ends.
func _towel() -> void:
	var off := 0.014 if low else 0.009
	var rows := 14 if low else 30
	_patch("towel", "torso", 4 if low else 6, rows, Vector2(0.13, 0.75), func(u: float, v: float) -> Array:
		var x := lerpf(0.09, 0.2, u) * lerpf(1.0, 0.92, sin(v * PI))
		var top := _top(x)
		var front := v < 0.55
		var k := sin((1.0 - v / 0.55) * PI / 2.0) if front else sin((v - 0.55) / 0.45 * PI / 2.0)
		k = 1.0 - sqrt(maxf(1.0 - k * k, 0.0)) if k < 0.4 else lerpf(0.0835, 1.0, (k - 0.4) / 0.6)
		var y := lerpf(top, 1.14 if front else 1.24, k)
		var q := _raw_at(x, y, front)
		var mid := Vector3(x * 0.55, minf(y, 1.4) - 0.02, 0)
		q += (q - mid).normalized() * (off + 0.004 * sin(v * 40.0 + u * 5.0))
		var end := minf(v, 1.0 - v)
		var dark := 0.5 if end > 0.05 and end < 0.085 or end > 0.11 and end < 0.13 else 1.0
		return [q, _jacket_w(q), Color(dark, dark * 0.9 + 0.1 * float(dark == 1.0), dark * 0.9 + 0.1 * float(dark == 1.0))], Vector3(0.12, 1.3, 0))


## How high the shoulder is at x.
func _top(x: float) -> float:
	var i := torso.size() - 5
	while i > 0 and float(torso[i].hx) < x + 0.004:
		i -= 1
	var a: Dictionary = torso[i]
	var b: Dictionary = torso[i + 1]
	return lerpf(a.v, b.v, clampf((float(a.hx) - x - 0.004) / maxf(float(a.hx) - float(b.hx), 0.0001), 0.0, 1.0))


func _shaped(p: Dictionary, base: PackedVector3Array, n: PackedVector3Array, k: int) -> PackedVector3Array:
	if shapes[k] != "belly":
		return super._shaped(p, base, n, k)
	var out := base.duplicate()
	if p.part == "torso" or p.part == "belt":
		for i in out.size():
			var round_ := exp(-pow((base[i].y - 1.09) / 0.13, 2.0)) * exp(-pow(base[i].x / 0.14, 2.0)) * smoothstep(-0.02, 0.08, base[i].z)
			out[i] += Vector3(0, -0.02, 0.07) * round_
	return out

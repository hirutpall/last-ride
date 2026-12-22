extends SceneTree
## Draft 19: makes the suit that D19Clothes puts on the player and his friends: one
## smooth skin of cloth over the skeleton instead of boxes. Every surface is a tube
## or a patch on a tube; each point hangs on one to three bones.
## Blend shapes: one for each muscle of D19Muscles (a soft bulge that pushes the
## cloth from inside), creases at the elbows and knees, the tail of the jacket.
##   Godot --headless --path . --script res://scripts/tools/make_suit_mesh.gd
## Out: assets/models/suit.res (surfaces: SURFACES), suit_blood_0/1, suit_dust_0/1

const OUT := "res://assets/models/"
const SURFACES := ["jacket", "trousers", "shirt", "tie", "lapel"]
const B := "mixamorig_"
## [how far it lifts the cloth when tense, size (a box, rest pose)]; its middle: _muscles().
const LIFT := {"biceps": 0.021, "triceps": 0.014, "deltoid": 0.013, "forearm": 0.012, "chest": 0.015, "back": 0.015, "neck": 0.014, "thigh": 0.019, "hamstring": 0.016, "seat": 0.014, "calf": 0.017}
const LOOSE := 0.35  # so much of it shows when the muscle rests

var sk: Skeleton3D
var rig: Node3D  # (a D4Rig, loaded when the game settings are there)
var shapes := []  # names
var muscles := []  # [shape, part, middle, size, lift]
var torso := []
var parts := []  # [surface, part, pos, normals, uv, tangents, bones, weights, tris, colours]


func _initialize() -> void:
	await process_frame
	rig = load("res://scripts/draft4/d4_rig.gd").new()
	rig.setup(0, Color.RED, false)
	root.add_child(rig)
	sk = rig.skeleton
	DirAccess.make_dir_recursive_absolute(OUT)
	_muscles()
	_jacket()
	for i in 2:
		_sleeve(i)
		_leg(i)
	_pelvis()
	_front()
	_save(OUT + "suit.res", SURFACES)
	for e in 2:
		parts = []
		_marks(1.0 if e == 0 else -1.0)
		_save(OUT + "suit_blood_%d.res" % e, ["blood"])
		_save(OUT + "suit_dust_%d.res" % e, ["dust"])
	quit()


func _r(bone: String) -> Vector3:
	return rig._rest(bone)


func _muscles() -> void:
	for i in 2:
		var side: String = ["Left", "Right"][i]
		var x := 1.0 - 2.0 * i
		var arm := _r(side + "Arm")
		var elbow := _r(side + "ForeArm")
		var hand := _r(side + "Hand")
		var hip := _r(side + "UpLeg")
		var knee := _r(side + "Leg")
		var foot := _r(side + "Foot")
		var a := "arm%d" % i
		var l := "leg%d" % i
		for m: Array in [["biceps", a, arm.lerp(elbow, 0.56) + Vector3(0, 0, 0.055), Vector3(0.15, 0.1, 0.08)], ["triceps", a, arm.lerp(elbow, 0.46) + Vector3(0, -0.01, -0.055), Vector3(0.18, 0.1, 0.08)],
				["deltoid", a, arm + Vector3(x * 0.035, 0.06, 0), Vector3(0.13, 0.09, 0.14)], ["forearm", a, elbow.lerp(hand, 0.27), Vector3(0.15, 0.16, 0.16)],
				["chest", "torso", Vector3(x * 0.105, 1.395, 0.12), Vector3(0.17, 0.12, 0.12)], ["back", "torso", Vector3(x * 0.13, 1.37, -0.11), Vector3(0.17, 0.22, 0.14)],
				["neck", "torso", Vector3(x * 0.1, 1.49, -0.04), Vector3(0.12, 0.08, 0.14)], ["thigh", l, hip.lerp(knee, 0.45) + Vector3(x * 0.01, 0, 0.075), Vector3(0.15, 0.27, 0.11)],
				["hamstring", l, hip.lerp(knee, 0.52) + Vector3(0, 0, -0.075), Vector3(0.14, 0.25, 0.1)], ["seat", l, hip + Vector3(0, 0.0, -0.085), Vector3(0.15, 0.13, 0.1)],
				["calf", l, knee.lerp(foot, 0.3) + Vector3(0, 0, -0.06), Vector3(0.12, 0.19, 0.09)]]:
			shapes.append("%s_%d" % [m[0], i])
			muscles.append([shapes.size() - 1, m[1], m[2], m[3], LIFT[m[0]]])
		shapes.append("elbow_%d" % i)
		shapes.append("knee_%d" % i)
	shapes.append("tail")


# --- tubes ---------------------------------------------------------------------------------------------

## A ring: middle, its two directions, half sizes (sideways, in front, behind), corner
## (2 = round, more = squarer), bones and weights.
func _ring(c: Vector3, ax: Vector3, az: Vector3, hx: float, zf: float, zb: float, n: float, w: Dictionary, v: float) -> Dictionary:
	return {"c": c, "ax": ax, "az": az, "hx": hx, "zf": zf, "zb": zb, "n": n, "w": w, "v": v}


func _on(r: Dictionary, ang: float) -> Vector3:
	var c := cos(ang)
	var s := sin(ang)
	var e := 2.0 / float(r.n)
	return r.c + r.ax * signf(c) * pow(absf(c), e) * r.hx + r.az * signf(s) * pow(absf(s), e) * (r.zf if s > 0.0 else r.zb)


## `round_uv`: metres of cloth once round. `hang`: more bones for a point (its place) -> weights.
func _tube(surface: String, part: String, rings: Array, segs: int, round_uv: float, hang := Callable()) -> void:
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var bones := []
	var tris := PackedInt32Array()
	for r: Dictionary in rings:
		for j in segs + 1:
			var ang := -PI / 2.0 + TAU * j / segs
			var q := _on(r, ang)
			pos.append(q)
			uv.append(Vector2(round_uv * j / segs, r.v))
			bones.append(hang.call(q, r.w) if hang.is_valid() else r.w)
	for i in rings.size() - 1:
		for j in segs:
			var a := i * (segs + 1) + j
			var b := a + 1
			var c := a + segs + 1
			var d := c + 1
			var mid: Vector3 = (rings[i].c + rings[i + 1].c) / 2.0
			for t: Array in [[a, b, c], [b, d, c]]:
				var n := (pos[t[1]] - pos[t[0]]).cross(pos[t[2]] - pos[t[0]])
				var out := (pos[t[0]] + pos[t[1]] + pos[t[2]]) / 3.0 - mid
				# (Ends that close to the inside: along the tube.)
				if n.dot(out) > 0.0:
					tris.append_array([t[0], t[2], t[1]])
				else:
					tris.append_array([t[0], t[1], t[2]])
	parts.append({"surface": surface, "part": part, "pos": pos, "uv": uv, "bones": bones, "tris": tris, "segs": segs, "seam": true, "colors": PackedColorArray()})


func _mix(a: String, b: String, k: float) -> Dictionary:
	return {a: 1.0 - k, b: k}


func _jacket() -> void:
	var x := Vector3.RIGHT
	var z := Vector3.BACK
	#        y      half    front  back   corner middle z
	for t: Array in [[0.895, 0.203, 0.138, 0.14, 2.7, 0.0], [0.93, 0.2, 0.136, 0.14, 2.7, 0.0], [0.965, 0.196, 0.132, 0.139, 2.7, 0.0], [1.0, 0.19, 0.128, 0.135, 2.7, 0.0], [1.035, 0.183, 0.125, 0.128, 2.7, 0.0], [1.07, 0.176, 0.122, 0.12, 2.7, 0.0],
			[1.105, 0.171, 0.12, 0.113, 2.7, 0.0], [1.14, 0.168, 0.119, 0.108, 2.7, 0.0], [1.175, 0.168, 0.119, 0.107, 2.7, 0.0], [1.21, 0.172, 0.121, 0.109, 2.7, 0.0], [1.245, 0.178, 0.124, 0.113, 2.7, 0.0], [1.28, 0.186, 0.127, 0.118, 2.7, 0.0],
			[1.315, 0.195, 0.13, 0.123, 2.7, 0.0], [1.35, 0.203, 0.132, 0.127, 2.6, -0.001], [1.38, 0.209, 0.131, 0.129, 2.5, -0.003], [1.41, 0.213, 0.127, 0.129, 2.4, -0.006], [1.437, 0.217, 0.118, 0.127, 2.4, -0.012],
			[1.46, 0.216, 0.107, 0.121, 2.3, -0.018], [1.48, 0.203, 0.096, 0.112, 2.2, -0.023], [1.497, 0.17, 0.087, 0.1, 2.0, -0.024], [1.512, 0.125, 0.081, 0.094, 2.0, -0.027], [1.526, 0.097, 0.077, 0.088, 2.0, -0.029], [1.545, 0.083, 0.075, 0.083, 2.0, -0.03], [1.55, 0.074, 0.068, 0.076, 2.0, -0.03], [1.53, 0.066, 0.06, 0.068, 2.0, -0.03]]:
		var y: float = t[0]
		var w := {}
		if y < 1.05:
			w = {"Hips": 1.0}
		elif y < 1.15:
			w = _mix("Hips", "Spine", smoothstep(1.05, 1.15, y))
		elif y < 1.24:
			w = _mix("Spine", "Spine1", smoothstep(1.15, 1.24, y))
		elif y < 1.36:
			w = _mix("Spine1", "Spine2", smoothstep(1.24, 1.36, y))
		else:
			w = _mix("Spine2", "Neck", 0.4 * smoothstep(1.51, 1.55, y))
		torso.append(_ring(Vector3(0, y, t[5]), x, z, t[1], t[2], t[3], t[4], w, y))
	_tube("jacket", "torso", torso, 32, 1.2, _hang)
	# The white collar of the shirt.
	var col := []
	for t: Array in [[1.525, 0.078, 0.072], [1.548, 0.074, 0.068], [1.572, 0.07, 0.064], [1.576, 0.064, 0.058], [1.555, 0.06, 0.054]]:
		col.append(_ring(Vector3(0, t[0], -0.027), x, z, t[1], t[2], t[2] + 0.006, 2.0, _mix("Spine2", "Neck", 0.65), t[0]))
	_tube("shirt", "collar", col, 20, 0.4)


## The skirt of the jacket goes with the thighs, the shoulders with the arms.
func _hang(q: Vector3, w: Dictionary) -> Dictionary:
	var out := w.duplicate()
	var side := "Left" if q.x > 0.0 else "Right"
	if q.y < 1.0:
		var k := 0.62 * smoothstep(1.0, 0.89, q.y) * smoothstep(0.0, 0.07, absf(q.x)) * (1.0 if q.z > 0.0 else 0.55)
		out = {"Hips": 1.0 - k, side + "UpLeg": k}
	elif q.y > 1.36 and absf(q.x) > 0.08:
		var k := 0.6 * smoothstep(0.08, 0.2, absf(q.x)) * smoothstep(1.36, 1.43, q.y)
		for b: String in out.keys():
			out[b] *= 1.0 - k
		out[side + "Shoulder"] = k
	return out


func _sleeve(i: int) -> void:
	var side: String = ["Left", "Right"][i]
	var way := Vector3(1.0 - 2.0 * i, 0, 0)
	var arm := _r(side + "Arm")
	var up := arm.distance_to(_r(side + "ForeArm"))
	var low := _r(side + "ForeArm").distance_to(_r(side + "Hand"))
	var at := [-0.15, -0.146, -0.125, -0.1, -0.08, -0.062, -0.045, -0.03, -0.015, 0.0, 0.015, 0.03, 0.048, 0.068, 0.09, 0.112, 0.135, 0.16, 0.185]
	var e := 0.2
	while e < up + 0.085:
		at.append(e)
		e += 0.0115
	while e < up + low - 0.02:
		at.append(e)
		e += 0.028
	at.append(up + low - 0.012)
	var rings := []
	for u: float in at:
		var r := 0.072
		if u < 0.0:  # it starts inside the jacket and comes out as a shoulder
			r = 0.004 if u < -0.148 else lerpf(0.05, 0.072, smoothstep(-0.146, -0.03, u))
		elif u < up:
			r = lerpf(0.072, 0.06, smoothstep(0.0, up * 0.9, u))
		else:
			r = lerpf(0.061, 0.052, (u - up) / low)
		var w := {}
		if u < 0.06:
			w = _mix(side + "Shoulder", side + "Arm", smoothstep(-0.075, 0.055, u))
		elif u < up + 0.07:
			w = _mix(side + "Arm", side + "ForeArm", smoothstep(up - 0.055, up + 0.055, u))
		else:
			w = {side + "ForeArm": 1.0}
		rings.append(_ring(arm + way * u, Vector3.UP, Vector3.BACK, r * 1.03, r, r, 2.15, w, u))
	var last: Dictionary = rings[-1].duplicate()
	last.hx *= 0.85; last.zf *= 0.85; last.zb *= 0.85; last.c -= way * 0.012
	rings.append(last)
	_tube("jacket", "arm%d" % i, rings, 16, 0.4)
	var cuff := []
	for t: Array in [[-0.03, 0.046], [-0.012, 0.047], [0.004, 0.0475], [0.006, 0.043], [-0.01, 0.04]]:
		cuff.append(_ring(arm + way * (up + low + float(t[0])), Vector3.UP, Vector3.BACK, float(t[1]) * 1.05, t[1], t[1], 2.2, {side + "ForeArm": 1.0}, t[0]))
	_tube("shirt", "cuff", cuff, 14, 0.3)


func _leg(i: int) -> void:
	var side: String = ["Left", "Right"][i]
	var hip := _r(side + "UpLeg")
	var knee := _r(side + "Leg")
	var foot := _r(side + "Foot")
	var x := Vector3(1.0 - 2.0 * i, 0, 0)
	var at := [1.075, 1.068, 1.05, 1.02, 0.985, 0.95, 0.915, 0.88, 0.845, 0.81, 0.775, 0.74, 0.705, 0.67, 0.64]
	var y := 0.622
	while y > 0.44:
		at.append(y)
		y -= 0.0135
	while y > 0.09:
		at.append(y)
		y -= 0.034
	at.append_array([0.08, 0.055, 0.038])
	var rings := []
	for h: float in at:
		var r := 0.0
		if h > 0.985:
			r = 0.096 * sqrt(maxf(1.0 - pow((h - 0.985) / 0.091, 2.0), 0.0)) + 0.002
		elif h > knee.y:
			r = lerpf(0.069, 0.096, pow((h - knee.y) / (0.985 - knee.y), 0.8))
		else:
			r = lerpf(0.069, 0.066, smoothstep(knee.y, 0.2, h))
		var f := 1.0
		if h < 0.12:  # it breaks over the shoe
			f = 1.06 + 0.05 * sin((h - 0.03) * 70.0)
		var c := hip.lerp(knee, clampf((hip.y - h) / (hip.y - knee.y), -0.3, 1.0)) if h > knee.y else knee.lerp(foot, clampf((knee.y - h) / (knee.y - foot.y), 0.0, 1.0))
		c.y = h
		c.z += 0.006 if h < 0.12 else 0.0
		var w := {}
		if h > 0.9:
			w = _mix(side + "UpLeg", "Hips", 0.75 * smoothstep(0.92, 1.05, h))
		elif h > knee.y - 0.07:
			w = _mix(side + "UpLeg", side + "Leg", smoothstep(knee.y + 0.058, knee.y - 0.058, h))
		else:
			w = _mix(side + "Leg", side + "Foot", 0.3 * smoothstep(0.1, 0.04, h))
		var inner := minf(r * 0.98, 0.098)
		rings.append(_ring(c, x, Vector3.BACK, inner * f, r * 1.04 * f, r * 1.06 * f, 2.25, w, -h))
	var last: Dictionary = rings[-1].duplicate()
	last.hx *= 0.8; last.zf *= 0.8; last.zb *= 0.8; last.c += Vector3.UP * 0.02
	rings.append(last)
	_tube("trousers", "leg%d" % i, rings, 18, 0.6)


func _pelvis() -> void:
	var rings := []
	for t: Array in [[1.13, 0.155, 0.1], [1.08, 0.163, 0.108], [1.03, 0.17, 0.112], [0.985, 0.168, 0.108], [0.95, 0.14, 0.095], [0.92, 0.095, 0.078], [0.9, 0.05, 0.055], [0.892, 0.01, 0.01]]:
		rings.append(_ring(Vector3(0, t[0], 0.0), Vector3.RIGHT, Vector3.BACK, t[1], t[2], t[2], 2.3, {"Hips": 1.0}, -t[0]))
	_tube("trousers", "pelvis", rings, 24, 1.0)


# --- what lies on the jacket --------------------------------------------------------------------------

## A place on the jacket: x sideways, y up, on the front (or the back), `off` over it.
func _jacket_at(x: float, y: float, off: float, front := true) -> Vector3:
	var a := _raw_at(x, y, front)
	var n := (_raw_at(x + 0.004, y, front) - _raw_at(x - 0.004, y, front)).cross(_raw_at(x, y + 0.004, front) - _raw_at(x, y - 0.004, front)).normalized()
	return a + n * off * (1.0 if front else -1.0)


func _raw_at(x: float, y: float, front: bool) -> Vector3:
	var i := 0
	while i < torso.size() - 4 and y > float(torso[i + 1].v):
		i += 1
	var a: Dictionary = torso[i]
	var b: Dictionary = torso[i + 1]
	var k := clampf((y - float(a.v)) / (float(b.v) - float(a.v)), 0.0, 1.0)
	var hx := lerpf(a.hx, b.hx, k)
	var n := lerpf(a.n, b.n, k)
	var z := lerpf(a.zf, b.zf, k) if front else lerpf(a.zb, b.zb, k)
	var c := pow(clampf(absf(x) / hx, 0.0, 0.995), n / 2.0)
	var deep := z * pow(sqrt(1.0 - c * c), 2.0 / n)
	return Vector3(x, y, lerpf(a.c.z, b.c.z, k) + (deep if front else -deep))


func _jacket_w(q: Vector3) -> Dictionary:
	var i := 0
	while i < torso.size() - 4 and q.y > float(torso[i + 1].v):
		i += 1
	var a: Dictionary = torso[i]
	var b: Dictionary = torso[i + 1]
	var k := clampf((q.y - float(a.v)) / (float(b.v) - float(a.v)), 0.0, 1.0)
	var w := {}
	for n: String in a.w:
		w[n] = float(a.w[n]) * (1.0 - k)
	for n: String in b.w:
		w[n] = float(w.get(n, 0.0)) + float(b.w[n]) * k
	return _hang(q, w)


## A net of `cols` x `rows` points; `where`: (u, v) 0..1 -> [place, bones, colour].
func _patch(surface: String, part: String, cols: int, rows: int, size: Vector2, where: Callable, inside: Vector3) -> void:
	var p := {"surface": surface, "part": part, "pos": PackedVector3Array(), "uv": PackedVector2Array(), "bones": [], "tris": PackedInt32Array(), "segs": cols - 1, "seam": false, "colors": PackedColorArray()}
	for r in rows:
		for c in cols:
			var u := float(c) / (cols - 1)
			var v := float(r) / (rows - 1)
			var got: Array = where.call(u, v)
			p.pos.append(got[0])
			p.bones.append(got[1])
			p.colors.append(got[2] if got.size() > 2 else Color.WHITE)
			p.uv.append(Vector2(u * size.x, v * size.y))
	for r in rows - 1:
		for c in cols - 1:
			var a := r * cols + c
			for t: Array in [[a, a + 1, a + cols], [a + 1, a + cols + 1, a + cols]]:
				var n: Vector3 = (p.pos[t[1]] - p.pos[t[0]]).cross(p.pos[t[2]] - p.pos[t[0]])
				if n.dot(p.pos[t[0]] - inside) > 0.0:
					p.tris.append_array([t[0], t[2], t[1]])
				else:
					p.tris.append_array([t[0], t[1], t[2]])
	parts.append(p)


## A strip on the jacket between two lines x = f(v), y = g(v); offsets inside and outside.
func _strip(surface: String, rows: int, cols: int, size: Vector2, left: Callable, right: Callable, y: Callable, off_l: float, off_r: float, front := true) -> void:
	_patch(surface, "torso", cols, rows, size, func(u: float, v: float) -> Array:
		var q := _jacket_at(lerpf(left.call(v), right.call(v), u), y.call(v), lerpf(off_l, off_r, u), front)
		return [q, _jacket_w(q)], Vector3(0, 1.25, 0))


func _front() -> void:
	var y := func(v: float) -> float: return lerpf(1.235, 1.53, v)
	var open := func(v: float) -> float: return 0.004 + 0.058 * pow(v, 0.9)  # the V of the shirt
	_strip("shirt", 12, 7, Vector2(0.12, 0.3), func(v: float) -> float: return -open.call(v) - 0.006, func(v: float) -> float: return open.call(v) + 0.006, y, 0.0035, 0.0035)
	var tie := func(v: float) -> float: return minf(0.021 + 0.009 * (1.0 - v), open.call(v) * 0.92) if v < 0.86 else (0.019 if v < 0.9 else 0.024)
	_strip("tie", 14, 5, Vector2(0.06, 0.3), func(v: float) -> float: return -tie.call(v), func(v: float) -> float: return tie.call(v), func(v: float) -> float: return lerpf(1.237, 1.538, v), 0.008, 0.008)
	for s: float in [-1.0, 1.0]:
		var wide := func(v: float) -> float: return 0.012 + 0.05 * smoothstep(0.0, 0.62, v) - (0.013 if v > 0.66 and v < 0.74 else 0.0) - 0.034 * smoothstep(0.74, 1.0, v)
		_strip("lapel", 14, 4, Vector2(0.06, 0.3), func(v: float) -> float: return s * open.call(v), func(v: float) -> float: return s * (open.call(v) + wide.call(v)), y, 0.0065, 0.009)
		# Flaps of the pockets, tips of the collar.
		_strip("lapel", 3, 6, Vector2(0.1, 0.03), func(_v: float) -> float: return s * 0.075, func(_v: float) -> float: return s * 0.145, func(v: float) -> float: return lerpf(1.0, 1.03, v), 0.005, 0.005)
		_strip("shirt", 5, 3, Vector2(0.04, 0.05), func(v: float) -> float: return s * lerpf(0.034, 0.012, v), func(v: float) -> float: return s * lerpf(0.04, 0.055, v), func(v: float) -> float: return lerpf(1.488, 1.538, v), 0.012, 0.0105)
	_strip("shirt", 3, 4, Vector2(0.05, 0.02), func(v: float) -> float: return 0.105, func(v: float) -> float: return 0.15 - 0.008 * v, func(v: float) -> float: return lerpf(1.385, 1.402, v), 0.005, 0.005)
	# Where the jacket closes, its buttons, the slit behind.
	_strip("lapel", 12, 2, Vector2(0.01, 0.3), func(v: float) -> float: return -0.002 - 0.018 * pow(1.0 - v, 3.0), func(v: float) -> float: return 0.003 - 0.012 * pow(1.0 - v, 3.0), func(v: float) -> float: return lerpf(0.897, 1.235, v), 0.003, 0.003)
	_strip("lapel", 5, 2, Vector2(0.01, 0.1), func(_v: float) -> float: return -0.003, func(_v: float) -> float: return 0.003, func(v: float) -> float: return lerpf(0.897, 1.02, v), 0.003, 0.003, false)
	for b: float in [1.215, 1.125]:
		_blob("lapel", "torso", 0.011, 0.007, 8, 0, func(d: Vector2) -> Array:
			var q := _jacket_at(-0.012 + d.x, b + d.y, 0.007)
			return [q, _jacket_w(q)], Vector3(0, b, 0))


## A round spot of cloth; for stains: ragged, thin at its edge.
func _blob(surface: String, part: String, radius: float, tall: float, rim: int, seed_: int, where: Callable, inside: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 3
	var edge := []
	for i in rim:
		edge.append(1.0 if seed_ == 0 else rng.randf_range(0.78, 1.16))
	_patch(surface, part, rim + 1, 4 if seed_ else 2, Vector2(radius, radius) * 2.0, func(u: float, v: float) -> Array:
		var j := int(roundf(u * rim)) % rim
		var a := TAU * j / rim
		var got: Array = where.call(Vector2(cos(a) * radius, sin(a) * (tall if tall > 0.01 or seed_ else radius)) * v * edge[j])
		got.append(Color(1, 1, 1, 1.0 if seed_ == 0 else smoothstep(1.0, 0.45, v)))
		return got, inside)


# --- blood and dust of the crash (D19Hurt), soaked into the cloth -------------------------------------

func _marks(e: float) -> void:
	var on := func(x: float, y: float, front: bool) -> Callable:
		return func(d: Vector2) -> Array:
			var q := _jacket_at(clampf(x + d.x, -0.19, 0.19), y + d.y, 0.0045, front)
			return [q, _jacket_w(q)]
	var n := 1
	for m: Array in [[e * 0.03, 1.45, 0.03, 0.045], [e * 0.012, 1.37, 0.018, 0.04], [-e * 0.12, 1.34, 0.055, 0.045], [-e * 0.1, 1.2, 0.06, 0.05]]:
		_blob("blood", "torso", m[2], m[3], 12, n, on.call(m[0], m[1], true), Vector3(0, m[1], 0))
		n += 1
	for m: Array in [[e * 0.12, 1.29, 0.07, 0.05, true], [e * 0.1, 1.12, 0.06, 0.05, true], [-e * 0.05, 1.4, 0.1, 0.05, false], [e * 0.08, 1.31, 0.06, 0.07, false], [-e * 0.1, 1.22, 0.08, 0.04, false]]:
		_blob("dust", "torso", m[2], m[3], 12, n, on.call(m[0], m[1], m[4]), Vector3(0, m[1], 0))
		n += 1
	for i in 2:
		var side: String = ["Left", "Right"][i]
		var knee := _r(side + "Leg")
		var hurt := (i == 0) == (e > 0.0)
		for kind: String in (["dust", "blood"] if hurt else ["dust"]):
			var r := 0.05 if kind == "blood" else 0.075
			var off := 0.0765 if kind == "blood" else 0.0745
			_blob(kind, "leg%d" % i, r, r * 1.3, 12, n, func(d: Vector2) -> Array:
				var a := d.x / 0.07
				var h := knee.y - 0.05 + d.y
				return [Vector3(knee.x + sin(a) * off * 0.95, h, knee.z + cos(a) * off * 1.02), _mix(side + "UpLeg", side + "Leg", smoothstep(knee.y + 0.058, knee.y - 0.058, h))], Vector3(knee.x, knee.y - 0.05, 0))
			n += 1
		if hurt:
			var elbow := _r(side + "ForeArm")
			var hand := _r(side + "Hand")
			_blob("blood", "arm%d" % i, 0.06, 0.05, 12, n, func(d: Vector2) -> Array:
				var a := d.y / 0.06
				return [elbow.lerp(hand, 0.55) + Vector3(d.x, sin(a) * 0.063, cos(a) * 0.063), {side + "ForeArm": 1.0}], elbow.lerp(hand, 0.55))
			n += 1


# --- putting it together ------------------------------------------------------------------------------

func _normals(pos: PackedVector3Array, p: Dictionary) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(pos.size())
	var t: PackedInt32Array = p.tris
	for i in range(0, t.size(), 3):
		var f := (pos[t[i + 2]] - pos[t[i]]).cross(pos[t[i + 1]] - pos[t[i]])
		for k in 3:
			n[t[i + k]] += f
	if p.seam:  # the first and the last point of a ring are the same place
		var w: int = p.segs + 1
		for r in pos.size() / w:
			var s := n[r * w] + n[r * w + w - 1]
			n[r * w] = s
			n[r * w + w - 1] = s
	for i in n.size():
		n[i] = n[i].normalized() if n[i].length() > 0.0 else Vector3.UP
	return n


## Each point of a part with shape `k` fully on (-1: none).
func _shaped(p: Dictionary, base: PackedVector3Array, n: PackedVector3Array, k: int) -> PackedVector3Array:
	var out := base.duplicate()
	var part: String = p.part
	var named: String = shapes[k]
	for m: Array in muscles:
		if m[0] == k and m[1] == part:
			for i in out.size():
				var d: Vector3 = (base[i] - m[2]) / (m[3] * 0.62)
				out[i] += n[i] * float(m[4]) * exp(-d.length_squared())
	if named.begins_with("elbow_") and part == "arm" + named[-1]:
		var e := _r(("Left" if named[-1] == "0" else "Right") + "ForeArm")
		for i in out.size():
			var u := absf(base[i].x) - absf(e.x)
			var inner := 0.35 + 0.65 * smoothstep(-0.04, 0.05, base[i].z - e.z)
			out[i] += n[i] * (0.0075 * cos(TAU * u / 0.036 + 14.0 * (base[i].y - e.y)) + 0.004) * exp(-pow(u / 0.055, 2.0)) * inner
	if named.begins_with("knee_") and part == "leg" + named[-1]:
		var e := _r(("Left" if named[-1] == "0" else "Right") + "Leg")
		for i in out.size():
			var u := base[i].y - e.y
			var inner := 0.3 + 0.7 * smoothstep(0.05, -0.05, base[i].z - e.z)
			out[i] += n[i] * (0.009 * cos(TAU * u / 0.043 + 12.0 * (base[i].x - e.x)) + 0.004) * exp(-pow(u / 0.07, 2.0)) * inner
	if named == "tail" and part == "torso":
		for i in out.size():
			var k2 := pow(clampf((1.05 - base[i].y) / 0.155, 0.0, 1.0), 1.6)
			var back := smoothstep(0.05, -0.1, base[i].z)
			out[i] += Vector3(signf(base[i].x) * 0.018 * absf(base[i].x) / 0.2, 0.03 * back, -0.085 * back) * k2
	return out


func _save(path: String, surfaces: Array) -> void:
	var mesh := ArrayMesh.new()
	for s: String in shapes:
		mesh.add_blend_shape(s)
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var points := 0
	for surface: String in surfaces:
		if not parts.any(func(p: Dictionary) -> bool: return p.surface == surface):
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var pos := PackedVector3Array()
		var nor := PackedVector3Array()
		var tan := PackedFloat32Array()
		var uv := PackedVector2Array()
		var col := PackedColorArray()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		var tris := PackedInt32Array()
		var blends := []
		for k in shapes.size():
			blends.append([PackedVector3Array(), PackedVector3Array()])
		for p: Dictionary in parts:
			if p.surface != surface:
				continue
			var base: PackedVector3Array = p.pos
			var n0 := _normals(base, p)
			for k in shapes.size():  # muscles at rest show a little
				if not (str(shapes[k]).begins_with("elbow") or str(shapes[k]).begins_with("knee") or shapes[k] in ["tail", "belly"]):
					var full := _shaped(p, base, n0, k)
					for i in base.size():
						base[i] = base[i].lerp(full[i], LOOSE)
			var n := _normals(base, p)
			for k in shapes.size():
				var b := _shaped(p, base, n, k)
				blends[k][0].append_array(b)
				blends[k][1].append_array(_normals(b, p) if b != base else n)
			var first := pos.size()
			pos.append_array(base)
			nor.append_array(n)
			uv.append_array(p.uv)
			var w: int = p.segs + 1
			for i in base.size():
				var j := i % w
				var t: Vector3 = base[i + 1] - base[i] if j < w - 1 else base[i] - base[i - 1]
				if t.length() < 0.00001:
					t = Vector3.RIGHT if absf(n[i].x) < 0.9 else Vector3.BACK
				t = (t - n[i] * t.dot(n[i])).normalized()
				var down: Vector3 = base[i + w] - base[i] if i + w < base.size() else base[i] - base[i - w]
				var way: float = signf(p.uv[mini(i + w, base.size() - 1)].y - p.uv[i].y) if i + w < base.size() else signf(p.uv[i].y - p.uv[i - w].y)
				tan.append_array([t.x, t.y, t.z, -1.0 if n[i].cross(t).dot(down * way) < 0.0 else 1.0])
				col.append(p.colors[i] if p.colors.size() else Color.WHITE)
				var have: Dictionary = p.bones[i]
				var list := []
				for b: String in have:
					if float(have[b]) > 0.002:
						list.append([have[b], sk.find_bone(B + b)])
				list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
				list.resize(mini(list.size(), 4))
				var sum := 0.0
				for l: Array in list:
					sum += l[0]
				for q in 4:
					bones.append(list[q][1] if q < list.size() else 0)
					weights.append(float(list[q][0]) / sum if q < list.size() else 0.0)
			for t: int in p.tris:
				tris.append(first + t)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_NORMAL] = nor
		arrays[Mesh.ARRAY_TANGENT] = tan
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_COLOR] = col
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		arrays[Mesh.ARRAY_INDEX] = tris
		var shaped: Array[Array] = []
		for b: Array in blends:
			var x := []
			x.resize(Mesh.ARRAY_MAX)
			x[Mesh.ARRAY_VERTEX] = b[0]
			x[Mesh.ARRAY_NORMAL] = b[1]
			x[Mesh.ARRAY_TANGENT] = tan
			shaped.append(x)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shaped)
		mesh.surface_set_name(mesh.get_surface_count() - 1, surface)
		points += pos.size()
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	print("suit mesh: %s, %d points, %d surfaces" % [path, points, mesh.get_surface_count()])

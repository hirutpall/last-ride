class_name D18Supercar
extends Node3D
## Draft 18: an original supercar (no real make, badge or copied shape), built
## in code. Front is -Z, wheels on y = 0, about 4.5 m long.
##
##   var car := D18Supercar.make({"color": Color.RED, "wing": "blade"})
##   add_child(car); car.start_engine(); car.burnout(0.9); car.launch()
##
## The body is one smooth surface: for each position z along the car the
## curves below give half width, shoulder height, centre height and sill; the
## lower edge follows the wheel arches. Lights, vents, door lines and stripes
## are patches lying on that surface (_patch), so they follow its curves.
##
## Look options (a [d18_cars] cars entry): color, caliper, rim (Colors), wing
## ("none", "duck", "blade"), stripe (Color or absent), roof ("body"/"black"),
## nose (m longer/shorter), hips (rear width factor).
## Moving: [d18_cars] launch_*, smoke_*, mark_*.

const WHEEL_R := 0.34
const FRONT_Z := -1.36
const REAR_Z := 1.34
const ARCH_R := 0.405
const TRACK := 0.84

var speed := 0.0
var travelled := 0.0
var state := "parked"  # parked, idling, burnout, launch
var _look := {}
var _body: Node3D
var _wheels: Array[Node3D] = []  # front left, front right, rear left, rear right
var _smoke: Array[CPUParticles3D] = []
var _marks: Array[MeshInstance3D] = []
var _mark_from := Vector3.ZERO
var _t := 0.0
var _burn_for := 0.0
var _spin := 0.0
var _voice: AudioStreamPlayer3D
var _tyres: AudioStreamPlayer3D
## Sideways move while launching (m to its own right, positive), over
## merge_length m: from the kerb into the lane.
var merge := 0.0
## "drive": the front wheels' angle and the body's lean (radians).
var steer := 0.0
var lean := 0.0
## "drive": nose up (+, gas) or down (-, brake), radians.
var pitch := 0.0
## Nitrous flames from the four exhausts: 0 = none, 1 = full.
var flame := 0.0
## The tyre smoke's shade (darker at night).
var smoke_tint := Color.WHITE:
	set(value):
		smoke_tint = value
		for p in _smoke:
			p.color = value
var _flames: Array[Node3D] = []
var _flash := 0.0
var _start := Transform3D()


static func _c(key: String) -> Variant:
	return Config.value("d18_cars", key)


## The finished meshes by design: [body, wheel] (about 0.3 s of work each).
static var _built := {}


static func make(look: Dictionary) -> D18Supercar:
	var c := D18Supercar.new()
	c._look = look
	c._build()
	D19Look.shadow(c, Vector2(1.25, 2.75))
	return c


# --- the body's curves -----------------------------------------------------------

const WIDTH := [Vector2(-2.27, 0.66), Vector2(-2.15, 0.8), Vector2(-1.9, 0.9), Vector2(-1.36, 0.975), Vector2(-0.6, 0.93), Vector2(0.25, 0.93), Vector2(0.8, 0.98), Vector2(1.34, 1.0), Vector2(1.9, 0.96), Vector2(2.2, 0.88)]
const SHOULDER := [Vector2(-2.27, 0.44), Vector2(-2.15, 0.52), Vector2(-1.8, 0.68), Vector2(-1.36, 0.785), Vector2(-0.75, 0.745), Vector2(0.25, 0.78), Vector2(0.9, 0.87), Vector2(1.4, 0.92), Vector2(1.95, 0.88), Vector2(2.2, 0.82)]
const CENTRE := [Vector2(-2.27, 0.42), Vector2(-2.15, 0.49), Vector2(-1.8, 0.59), Vector2(-1.3, 0.67), Vector2(-0.8, 0.75), Vector2(0.3, 0.8), Vector2(1.2, 0.86), Vector2(1.9, 0.87), Vector2(2.2, 0.84)]
const SILL := [Vector2(-2.27, 0.24), Vector2(-2.0, 0.17), Vector2(-1.0, 0.16), Vector2(1.0, 0.17), Vector2(1.9, 0.25), Vector2(2.2, 0.36)]
const ROOF := [Vector2(-0.98, 0.7), Vector2(-0.6, 0.93), Vector2(-0.2, 1.1), Vector2(0.12, 1.155), Vector2(0.5, 1.13), Vector2(1.0, 1.0), Vector2(1.62, 0.84)]
const CABIN := [Vector2(-0.98, 0.5), Vector2(-0.6, 0.68), Vector2(0.0, 0.76), Vector2(0.5, 0.72), Vector2(1.1, 0.56), Vector2(1.62, 0.4)]


## A smooth curve through the keys (x = z along the car).
static func _curve(keys: Array, z: float) -> float:
	if z <= keys[0].x:
		return keys[0].y
	for i in keys.size() - 1:
		var a: Vector2 = keys[i]
		var b: Vector2 = keys[i + 1]
		if z <= b.x:
			var p: Vector2 = keys[maxi(i - 1, 0)]
			var n: Vector2 = keys[mini(i + 2, keys.size() - 1)]
			var h := b.x - a.x
			var ma := (b.y - p.y) / maxf(b.x - p.x, 0.001) * h
			var mb := (n.y - a.y) / maxf(n.x - a.x, 0.001) * h
			var t := (z - a.x) / h
			var t2 := t * t
			var t3 := t2 * t
			return (2.0 * t3 - 3.0 * t2 + 1.0) * a.y + (t3 - 2.0 * t2 + t) * ma + (-2.0 * t3 + 3.0 * t2) * b.y + (t3 - t2) * mb
	return keys[keys.size() - 1].y


static func _bump(z: float, at: float, reach: float) -> float:
	var k := clampf(1.0 - absf(z - at) / reach, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func _half_width(z: float) -> float:
	return _curve(WIDTH, z) * (1.0 + (float(_look.get("hips", 1.0)) - 1.0) * smoothstep(0.2, 1.3, z))


func _bottom(z: float) -> float:
	var y := _curve(SILL, z)
	for wz: float in [FRONT_Z, REAR_Z]:
		var d := absf(z - wz)
		if d < ARCH_R:
			y = maxf(y, WHEEL_R + sqrt(ARCH_R * ARCH_R - d * d))
	return y


## The left half's cross-section at z: bottom edge, side, shoulder, centre.
func _section(z: float) -> PackedVector3Array:
	var w := _half_width(z)
	var s := _curve(SHOULDER, z)
	var c := _curve(CENTRE, z)
	var b := _bottom(z)
	var zz := z - float(_look.get("nose", 0.0)) * smoothstep(-1.6, -2.27, z)
	var scoop := 0.075 * _bump(z, 0.35, 0.62)  # the pinched waist before the rear wheel
	var pts := PackedVector3Array()
	for p: Array in [[0.955, 0.0], [0.985, 0.22], [1.0 - scoop, 0.45], [1.0 - scoop * 0.6, 0.66], [0.985, 0.84], [0.93, 1.0]]:
		pts.append(Vector3(-w * float(p[0]), lerpf(b, s, float(p[1])), zz))
	pts.append(Vector3(-w * 0.8, s + 0.018, zz))
	pts.append(Vector3(-w * 0.6, lerpf(s, c, 0.55) - 0.012, zz))
	pts.append(Vector3(-w * 0.4, lerpf(s, c, 0.9) + 0.008, zz))
	pts.append(Vector3(-w * 0.2, c + 0.012, zz))
	pts.append(Vector3(0.0, c + 0.014, zz))
	return pts


## A point on the left side's surface: z along, u from 0 (sill) to 10 (centre).
func _on_body(z: float, u: float) -> Vector3:
	var pts := _section(z)
	var i := clampi(int(floorf(u)), 0, pts.size() - 2)
	return pts[i].lerp(pts[i + 1], clampf(u - i, 0.0, 1.0))


func _body_normal(z: float, u: float) -> Vector3:
	var a := _on_body(minf(z + 0.03, 2.2), u) - _on_body(z - 0.03, u)
	var b := _on_body(z, minf(u + 0.3, 10.0)) - _on_body(z, maxf(u - 0.3, 0.0))
	return a.cross(b).normalized() * -1.0


## A thin patch lying on the body, on both sides. Corners (z, u) go round.
func _patch(s: D18Shapes, mat: String, corners: Array, lift := 0.006, steps := 6) -> void:
	var a: Vector2 = corners[0]
	var b: Vector2 = corners[1]
	var c: Vector2 = corners[2]
	var d: Vector2 = corners[3]
	var left: Array = []
	var right: Array = []
	for i in steps + 1:
		var l := PackedVector3Array()
		var r := PackedVector3Array()
		for k in steps + 1:
			var lo := a.lerp(b, float(i) / steps)
			var hi := d.lerp(c, float(i) / steps)
			var q := lo.lerp(hi, float(k) / steps)
			var n := _body_normal(q.x, q.y)
			if n.y < 0.0 and q.y > 5.0:
				n = -n
			if n.x > 0.0 and q.y <= 5.0:
				n = -n
			var p := _on_body(q.x, q.y) + n * lift
			l.append(p)
			r.append(Vector3(-p.x, p.y, p.z))
		left.append(l)
		right.push_front(r)
	s.grid(left, func(_r: int, _c: int) -> String: return mat)
	s.grid(right, func(_r: int, _c: int) -> String: return mat)


# --- building --------------------------------------------------------------------

func _build() -> void:
	var paint: Color = _look.get("color", Color(0.75, 0.04, 0.03))
	var m := {
		"paint": D18Shapes.material(paint, 0.16, 0.5),
		"glass": D18Shapes.material(Color(0.012, 0.016, 0.022), 0.03, 0.35),
		"carbon": D18Shapes.material(Color(0.022, 0.022, 0.025), 0.38, 0.25),
		"dark": D18Shapes.material(Color(0.006, 0.006, 0.007), 0.9),
		"chrome": D18Shapes.material(Color(0.8, 0.8, 0.82), 0.12, 1.0),
		"lamp": D18Shapes.material(Color(1.0, 0.98, 0.92), 0.2, 0.0, 2.4),
		"tail": D18Shapes.material(Color(1.0, 0.04, 0.02), 0.2, 0.0, 2.2),
		"plate": D18Shapes.material(Color(0.93, 0.93, 0.9), 0.6),
		"tyre": D18Shapes.material(Color(0.018, 0.018, 0.02), 0.85),
		"rim": D18Shapes.material(_look.get("rim", Color(0.62, 0.63, 0.66)), 0.2, 0.9),
		"disc": D18Shapes.material(Color(0.42, 0.42, 0.44), 0.3, 0.9),
		"caliper": D18Shapes.material(_look.get("caliper", Color(0.95, 0.7, 0.05)), 0.35),
		"stripe": D18Shapes.material(_look.get("stripe", Color.WHITE), 0.25, 0.1),
	}
	m.paint = _gloss(paint, 0.45, 0.2, float(_c("gloss")), 0.22)
	m.stripe = _gloss(_look.get("stripe", Color.WHITE), 0.0, 0.25, float(_c("gloss")), 0.1)
	m.glass = _gloss(Color(0.012, 0.016, 0.022), 0.1, 0.05, float(_c("gloss")) * 1.2, 0.0)
	_body = Node3D.new()
	add_child(_body)
	var key := str(_look)
	if not _built.has(key) and D27Supercar.night(_look) != "":  # Draft 27: the car made in Blender
		_built[key] = D27Supercar.night_meshes(D27Supercar.night(_look))
	if not _built.has(key):  # each design is modelled once, then reused
		var s := D18Shapes.new()
		_shell(s)
		_cabin(s)
		_details(s)
		_built[key] = [s.mesh(m), _wheel_mesh(m)]
	var mi := MeshInstance3D.new()
	mi.mesh = _built[key][0]
	_body.add_child(mi)
	var wm: ArrayMesh = _built[key][1]
	_paint_night(0.0)  # (the paint is shared by all cars of this design)
	for z: float in [FRONT_Z, REAR_Z]:
		for x: float in [-TRACK, TRACK]:
			var hub := Node3D.new()
			hub.position = Vector3(x, WHEEL_R, z)
			hub.rotation.y = PI if x < 0.0 else 0.0
			add_child(hub)
			var w := MeshInstance3D.new()
			w.mesh = wm
			hub.add_child(w)
			_wheels.append(w)


func _shell(s: D18Shapes) -> void:
	var zs: Array[float] = []
	var z := -2.27
	while z < 2.2:
		zs.append(z)
		z += 0.045
	zs.append(2.2)
	for wz: float in [FRONT_Z, REAR_Z]:  # exact arch ends: a clean round edge
		for d: float in [-ARCH_R, -ARCH_R * 0.985, -ARCH_R * 0.94, ARCH_R * 0.94, ARCH_R * 0.985, ARCH_R]:
			zs.append(wz + d)
	zs.sort()
	var rows: Array = []
	for q: float in zs:
		var half := _section(q)
		var line := PackedVector3Array(half)
		for i in range(half.size() - 2, -1, -1):
			line.append(Vector3(-half[i].x, half[i].y, half[i].z))
		rows.append(line)
	s.grid(rows, func(_r: int, _c: int) -> String: return "paint")
	# The closed nose and tail.
	for end: int in [0, rows.size() - 1]:
		var line: PackedVector3Array = rows[end]
		var mid := Vector3(0.0, (line[0].y + line[line.size() / 2].y) / 2.0, line[0].z)
		var centre := PackedVector3Array()
		for p in line:
			centre.append(mid + (p - mid) * 0.02)
		s.grid([centre, line] if end == 0 else [line, centre], func(_r: int, _c: int) -> String: return "paint")


func _cabin(s: D18Shapes) -> void:
	var rows: Array = []
	var zs: Array[float] = []
	var n := 34
	for i in n + 1:
		var z := lerpf(-0.98, 1.62, float(i) / n)
		zs.append(z)
		var w := _curve(CABIN, z)
		var top := _curve(ROOF, z)
		var base := minf(_curve(CENTRE, z), _curve(SHOULDER, z)) - 0.05
		var half := PackedVector3Array()
		for p: Array in [[1.0, 0.0], [0.955, 0.38], [0.87, 0.74], [0.77, 0.91], [0.62, 0.975], [0.33, 0.997], [0.0, 1.0]]:
			half.append(Vector3(-w * float(p[0]), lerpf(base, top, float(p[1])), z))
		var line := PackedVector3Array(half)
		for k in range(half.size() - 2, -1, -1):
			line.append(Vector3(-half[k].x, half[k].y, half[k].z))
		rows.append(line)
	var roof := "carbon" if str(_look.get("roof", "body")) == "black" else "paint"
	s.grid(rows, func(r: int, c: int) -> String:
		var z := (zs[r] + zs[r + 1]) / 2.0
		var up := mini(c, 11 - c)
		if up >= 3:  # the top: windscreen, roof, rear window
			if z > -0.18 and z < 0.68:
				return roof
			return "paint" if up == 3 and z >= 0.68 else "glass"
		if up == 2:  # the roof rail
			return "paint"
		if z > 0.62 or (z > 0.36 and z < 0.44):  # the rear pillar and the door pillar
			return "paint"
		return "glass")
	# Louvres over the engine, wipers.
	for i in 5:
		var z := 0.8 + 0.14 * i
		var y := _curve(ROOF, z)
		s.box("carbon", Vector3(_curve(CABIN, z) * 1.05, 0.012, 0.1), Vector3(0, y + 0.018, z), Basis(Vector3.RIGHT, 0.1))
	for x: float in [-0.22, 0.2]:
		s.box("dark", Vector3(0.42, 0.012, 0.018), Vector3(x, 0.835, -0.83), Basis(Vector3.BACK, 0.05) * Basis(Vector3.RIGHT, 0.5))


func _details(s: D18Shapes) -> void:
	var nose := -float(_look.get("nose", 0.0))
	# Inside: the dark core behind the wheels, and the floor.
	s.box("dark", Vector3(1.22, 0.32, 3.7), Vector3(0, 0.33, 0.15))
	s.box("carbon", Vector3(1.66, 0.05, 1.9), Vector3(0, 0.15, 0.0))
	# Nose: splitter, three intakes with bars.
	s.box("carbon", Vector3(1.72, 0.028, 0.42), Vector3(0, 0.145, -2.1 + nose))
	s.box("dark", Vector3(0.74, 0.13, 0.05), Vector3(0, 0.29, -2.265 + nose))
	for k in 3:
		s.box("carbon", Vector3(0.74, 0.012, 0.02), Vector3(0, 0.255 + 0.035 * k, -2.295 + nose))
	for x: float in [-1.0, 1.0]:
		s.box("dark", Vector3(0.28, 0.15, 0.12), Vector3(x * 0.58, 0.295, -2.215 + nose), Basis(Vector3.UP, -x * 0.42))
		s.box("carbon", Vector3(0.02, 0.17, 0.2), Vector3(x * 0.41, 0.29, -2.24 + nose))
		s.box("carbon", Vector3(0.03, 0.12, 0.3), Vector3(x * 0.85, 0.2, -2.0 + nose))  # canards
	# Headlights: a dark lens, a bright blade and two lamps in it.
	_patch(s, "glass", [Vector2(-2.1, 4.75), Vector2(-1.62, 5.1), Vector2(-1.66, 6.5), Vector2(-2.12, 6.6)], 0.008)
	_patch(s, "lamp", [Vector2(-2.09, 4.85), Vector2(-1.65, 5.15), Vector2(-1.66, 5.36), Vector2(-2.09, 5.15)], 0.014)
	_patch(s, "lamp", [Vector2(-2.04, 5.6), Vector2(-1.94, 5.6), Vector2(-1.94, 6.25), Vector2(-2.04, 6.25)], 0.014, 3)
	_patch(s, "lamp", [Vector2(-1.87, 5.65), Vector2(-1.78, 5.65), Vector2(-1.78, 6.2), Vector2(-1.87, 6.2)], 0.014, 3)
	# Bonnet: shut lines, two vents.
	_patch(s, "dark", [Vector2(-1.98, 7.0), Vector2(-0.95, 6.7), Vector2(-0.95, 6.78), Vector2(-1.98, 7.08)], 0.004, 10)
	for k in 3:
		_patch(s, "dark", [Vector2(-1.52 + 0.1 * k, 7.5), Vector2(-1.46 + 0.1 * k, 7.5), Vector2(-1.42 + 0.1 * k, 8.9), Vector2(-1.48 + 0.1 * k, 8.9)], 0.005, 4)
	# Sides: door lines, handle, the intake before the rear wheel, wing vents.
	_patch(s, "dark", [Vector2(-0.74, 0.5), Vector2(-0.725, 0.5), Vector2(-0.665, 5.6), Vector2(-0.68, 5.6)], 0.004, 8)
	_patch(s, "dark", [Vector2(0.40, 0.5), Vector2(0.415, 0.5), Vector2(0.455, 5.6), Vector2(0.44, 5.6)], 0.004, 8)
	_patch(s, "dark", [Vector2(-0.72, 0.5), Vector2(0.41, 0.5), Vector2(0.41, 0.56), Vector2(-0.72, 0.56)], 0.004, 8)
	_patch(s, "carbon", [Vector2(0.24, 3.95), Vector2(0.37, 3.95), Vector2(0.37, 4.15), Vector2(0.24, 4.15)], 0.012, 2)
	_patch(s, "dark", [Vector2(0.5, 0.9), Vector2(0.86, 1.5), Vector2(0.88, 3.7), Vector2(0.6, 3.1)], 0.008)
	_patch(s, "carbon", [Vector2(0.62, 1.1), Vector2(0.65, 1.1), Vector2(0.72, 3.4), Vector2(0.69, 3.4)], 0.02, 4)
	for k in 3:
		_patch(s, "dark", [Vector2(-0.9 + 0.055 * k, 1.8), Vector2(-0.87 + 0.055 * k, 1.8), Vector2(-0.84 + 0.055 * k, 3.6), Vector2(-0.87 + 0.055 * k, 3.6)], 0.006, 4)
	for x: float in [-1.0, 1.0]:
		s.box("carbon", Vector3(0.07, 0.05, 1.86), Vector3(x * 0.915, 0.155, 0.0))
		# Mirrors.
		s.box("carbon", Vector3(0.2, 0.022, 0.06), Vector3(x * 0.85, 0.81, -0.54), Basis(Vector3.BACK, x * 0.45))
		s.box("paint", Vector3(0.17, 0.095, 0.1), Vector3(x * 0.98, 0.875, -0.54), Basis(Vector3.UP, x * 0.2))
		s.box("chrome", Vector3(0.14, 0.07, 0.01), Vector3(x * 0.98, 0.875, -0.486), Basis(Vector3.UP, x * 0.2))
		# Brake calipers (they do not turn).
		for z: float in [FRONT_Z, REAR_Z]:
			s.box("caliper", Vector3(0.07, 0.17, 0.09), Vector3(x * (TRACK + 0.045), WHEEL_R + 0.02, z + 0.17))
	# Stripes along the bonnet, roof and tail.
	if _look.has("stripe"):
		_patch(s, "stripe", [Vector2(-2.2, 8.3), Vector2(-0.92, 8.3), Vector2(-0.92, 9.3), Vector2(-2.2, 9.3)], 0.005, 14)
		_patch(s, "stripe", [Vector2(1.6, 8.3), Vector2(2.18, 8.3), Vector2(2.18, 9.3), Vector2(1.6, 9.3)], 0.005, 8)
		for x: float in [-1.0, 1.0]:
			var line: Array = []
			for i in 9:
				var z := lerpf(-0.16, 0.66, i / 8.0)
				var y := _curve(ROOF, z) + 0.004
				line.append(PackedVector3Array([Vector3(x * 0.215 - 0.07, y - 0.002, z), Vector3(x * 0.215 + 0.07, y - 0.002, z)]))
			s.grid(line, func(_r: int, _c: int) -> String: return "stripe")
	# Tail: black panel, the full-width light, round lamps, plate, diffuser, pipes.
	s.box("carbon", Vector3(1.56, 0.2, 0.04), Vector3(0, 0.68, 2.2))
	s.box("tail", Vector3(1.5, 0.028, 0.03), Vector3(0, 0.735, 2.215))
	for x: float in [-1.0, 1.0]:
		for k in 2:
			s.cyl("tail", 0.052, 0.03, Vector3(x * (0.5 + 0.17 * k), 0.655, 2.212), "z", 18)
			s.cyl("dark", 0.03, 0.034, Vector3(x * (0.5 + 0.17 * k), 0.655, 2.214), "z", 14)
			s.cyl("chrome", 0.055, 0.2, Vector3(x * (0.16 + 0.13 * k), 0.4, 2.19), "z", 18)
			s.cyl("dark", 0.045, 0.204, Vector3(x * (0.16 + 0.13 * k), 0.4, 2.192), "z", 18)
	s.box("dark", Vector3(1.4, 0.13, 0.04), Vector3(0, 0.505, 2.2))
	s.box("plate", Vector3(0.36, 0.09, 0.02), Vector3(0, 0.51, 2.225))
	s.box("carbon", Vector3(1.5, 0.04, 0.6), Vector3(0, 0.24, 2.0), Basis(Vector3.RIGHT, 0.28))
	for i in 6:
		s.box("carbon", Vector3(0.018, 0.17, 0.4), Vector3(-0.6 + 0.24 * i, 0.26, 2.08))
	# Rear deck line and the wing.
	_patch(s, "dark", [Vector2(1.72, 6.4), Vector2(1.74, 6.4), Vector2(1.74, 10.0), Vector2(1.72, 10.0)], 0.004, 8)
	match str(_look.get("wing", "none")):
		"duck":
			s.box("paint", Vector3(1.62, 0.03, 0.3), Vector3(0, 0.915, 2.1), Basis(Vector3.RIGHT, 0.32))
		"blade":
			for x: float in [-0.5, 0.5]:
				s.box("carbon", Vector3(0.028, 0.27, 0.2), Vector3(x, 0.97, 1.97), Basis(Vector3.RIGHT, 0.25))
			s.box("carbon", Vector3(1.74, 0.028, 0.32), Vector3(0, 1.11, 2.04), Basis(Vector3.RIGHT, 0.14))
			for x: float in [-0.87, 0.87]:
				s.box("paint", Vector3(0.022, 0.15, 0.36), Vector3(x, 1.1, 2.04))
	s.box("carbon", Vector3(0.05, 0.05, 0.16), Vector3(0, 1.165, 0.45))  # aerial fin


## One wheel, outer face towards +x.
func _wheel_mesh(m: Dictionary) -> ArrayMesh:
	var s := D18Shapes.new()
	s.lathe("tyre", [Vector2(-0.12, 0.25), Vector2(-0.135, 0.29), Vector2(-0.125, 0.325), Vector2(-0.095, 0.34), Vector2(0.095, 0.34), Vector2(0.125, 0.325), Vector2(0.135, 0.29), Vector2(0.12, 0.25)], Vector3.ZERO, 32)
	s.lathe("rim", [Vector2(0.1, 0.235), Vector2(0.125, 0.24), Vector2(0.132, 0.256), Vector2(0.12, 0.268)], Vector3.ZERO, 32)
	s.cyl("dark", 0.252, 0.03, Vector3(-0.02, 0, 0), "x", 28)
	s.cyl("disc", 0.185, 0.02, Vector3(0.02, 0, 0), "x", 28)
	for i in 10:  # five pairs of spokes
		var a := TAU * floorf(i / 2.0) / 5.0 + (0.17 if i % 2 else -0.17)
		var turn := Basis(Vector3.RIGHT, a)
		s.box("rim", Vector3(0.03, 0.2, 0.026), turn * Vector3(0.105, 0.14, 0.0), turn * Basis(Vector3.BACK, -0.1))
	s.cyl("rim", 0.055, 0.05, Vector3(0.1, 0, 0), "x", 16)
	s.cyl("carbon", 0.03, 0.056, Vector3(0.102, 0, 0), "x", 12)
	return s.mesh(m)


static func _gloss(color: Color, metal: float, rough: float, gloss: float, flake: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/d18_gloss.gdshader")
	for k: Array in [["color", color], ["metal", metal], ["rough", rough], ["gloss", gloss], ["flake", flake]]:
		m.set_shader_parameter(k[0], k[1])
	return m


# --- moving ----------------------------------------------------------------------

## Calls `what` after `seconds` (nothing happens if the car is gone by then).
func after(seconds: float, what: Callable) -> void:
	var t := create_tween()
	t.tween_interval(maxf(seconds, 0.001))
	t.tween_callback(what)


func start_engine() -> void:
	if state != "parked":
		return
	state = "idling"
	_voice = _sound("sc_start")


func _sound(cue: String) -> AudioStreamPlayer3D:
	var stream := AudioCues.stream_of(cue)
	if stream == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.unit_size = float(_c("sound_reach"))
	p.pitch_scale = float(_look.get("pitch", 1.0))
	add_child(p)
	p.play()
	return p


## Rear wheels spinning on the spot, with smoke; launch() follows.
func burnout(seconds: float) -> void:
	state = "burnout"
	_t = 0.0
	_burn_for = seconds
	_start = global_transform
	_voice = _sound("sc_launch")
	_tyres = _sound("sc_tyres")
	_mark_from = global_position
	for x: float in [-TRACK, TRACK]:
		_smoke.append(_make_smoke(Vector3(x * 1.12, 0.1, REAR_Z + 0.5)))
		var mark := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(0.24, 1.0)
		mark.mesh = q
		var mm := StandardMaterial3D.new()
		mm.albedo_color = _c("mark_color")
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mark.material_override = mm
		mark.top_level = true
		mark.visible = false
		add_child(mark)
		_marks.append(mark)


func _make_smoke(at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = int(_c("smoke_amount"))
	p.lifetime = float(_c("smoke_life"))
	p.local_coords = false
	p.direction = Vector3(0, 0.35, 1)
	p.spread = 32.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 4.2
	p.gravity = Vector3(0, 0.7, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var g := Gradient.new()
	var c: Color = _c("smoke_color")
	g.set_color(0, c)
	g.set_color(1, Color(c, 0.0))
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(1.3, 1.3)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.proximity_fade_enabled = true  # no hard edge where a puff meets the ground or the car
	m.proximity_fade_distance = 0.5
	m.albedo_texture = _puff()
	q.material = m
	p.mesh = q
	add_child(p)
	p.color = smoke_tint
	p.emitting = true
	return p


static var _puff_tex: GradientTexture2D

static func _puff() -> GradientTexture2D:
	if _puff_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.85))
		g.set_color(1, Color(1, 1, 1, 0))
		_puff_tex = GradientTexture2D.new()
		_puff_tex.gradient = g
		_puff_tex.fill = GradientTexture2D.FILL_RADIAL
		_puff_tex.fill_from = Vector2(0.5, 0.5)
		_puff_tex.fill_to = Vector2(0.95, 0.5)
		_puff_tex.width = 64
		_puff_tex.height = 64
	return _puff_tex


func _process(delta: float) -> void:
	if state == "parked":
		return
	_t += delta
	var rear := 0.0
	match state:
		"drive":  # moved from outside (D18Alley, D18Drive): `speed` turns the wheels
			_body.rotation.z = lerpf(_body.rotation.z, lean, 1.0 - exp(-6.0 * delta))
			_body.rotation.x = lerpf(_body.rotation.x, pitch, 1.0 - exp(-7.0 * delta))
			_step_flames(delta)
			for i in 2:
				(_wheels[i].get_parent() as Node3D).rotation.y = steer + (PI if i == 0 else 0.0)
		"idling":
			_body.position.y = sin(_t * 70.0) * 0.0015
		"burnout":
			rear = float(_c("burn_spin"))
			_body.position = Vector3(sin(_t * 61.0) * 0.008, sin(_t * 83.0) * 0.005, 0.0)
			_body.rotation.x = move_toward(_body.rotation.x, deg_to_rad(float(_c("squat"))), delta * 0.2)
			global_transform = _start.rotated_local(Vector3.UP, sin(_t * 9.0) * deg_to_rad(float(_c("fishtail"))))
			if _t >= _burn_for:
				state = "launch"
		"launch":
			speed = minf(speed + float(_c("launch_accel")) * delta, float(_c("launch_top")))
			travelled += speed * delta
			var k := clampf(travelled / float(_c("merge_length")), 0.0, 1.0)
			var side := merge * smoothstep(0.0, 1.0, k)
			var slope := merge * 6.0 * k * (1.0 - k) / float(_c("merge_length"))
			global_transform = _start.translated_local(Vector3(side, 0, -travelled)).rotated_local(Vector3.UP, -atan(slope))
			_body.position = Vector3.ZERO
			rear = maxf(float(_c("burn_spin")) * (1.0 - travelled / 30.0), 0.0)
			if travelled > float(_c("smoke_until")):
				for p in _smoke:
					p.emitting = false
				if _tyres:
					_tyres.volume_db -= 40.0 * delta
	var roll := speed / WHEEL_R * delta
	for i in 4:
		# (The left wheels are turned round, so they roll the other way.)
		_wheels[i].rotation.x += (roll + (rear * delta if i >= 2 else 0.0)) * (-1.0 if i % 2 else 1.0)
	_lay_marks()


func _paint_night(to: float) -> void:
	var mesh: ArrayMesh = _built[str(_look)][0]
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as ShaderMaterial
		if m:
			m.set_shader_parameter("night", to)


## Headlights for the night: glow at the lamps, light on the road in front;
## real = also a real light that shines on things.
func headlights(real := true) -> void:
	_paint_night(1.0)
	var color := Color(1.0, 0.95, 0.84)
	var road := PlaneMesh.new()
	road.size = Vector2(7.5, 26.0)
	road.material = D18StreetLights._glow_material(Color(color, float(_c("beam_on_road"))), false)
	var pool := MeshInstance3D.new()
	pool.mesh = road
	pool.position = Vector3(0, 0.06, -14.5)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	var halo := QuadMesh.new()
	halo.size = Vector2(0.8, 0.8)
	halo.material = D18StreetLights._glow_material(Color(color, 0.8), true)
	var red := QuadMesh.new()
	red.size = Vector2(0.42, 0.42)
	red.material = D18StreetLights._glow_material(Color(1, 0.08, 0.04, 0.4), true)
	for x: float in [-0.7, 0.7]:
		for back: bool in [false, true]:
			var h := MeshInstance3D.new()
			h.mesh = red if back else halo
			h.position = Vector3(x, 0.62, 2.35 if back else -2.35)
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(h)
	if real:
		var l := SpotLight3D.new()
		l.light_color = color
		l.light_energy = float(_c("headlight_energy"))
		l.spot_range = 42.0
		l.spot_angle = 27.0
		l.spot_attenuation = 0.9
		l.position = Vector3(0, 0.75, -2.3)
		l.rotation.x = deg_to_rad(-3.5)
		add_child(l)


## A short orange burst (a pop in the exhaust).
func backfire() -> void:
	_make_flames()
	_flash = 0.09


func _step_flames(delta: float) -> void:
	if flame > 0.01:
		_make_flames()
	_flash = maxf(_flash - delta, 0.0)
	for i in _flames.size():
		var f := _flames[i]
		var blue := i % 2 == 0  # (blue nitrous, orange backfire)
		var size := flame if blue else (1.0 if _flash > 0.0 else 0.0)
		f.visible = size > 0.01
		f.scale = Vector3(1, 1, size * randf_range(0.75, 1.15)) if f.visible else Vector3.ONE


func _make_flames() -> void:
	if not _flames.is_empty():
		return
	for x: float in [-0.29, -0.16, 0.16, 0.29]:
		for blue: bool in [true, false]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x, 0.4, 2.28)
			_body.add_child(pivot)
			for inner: bool in [false, true]:
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = 0.03 if inner else 0.055
				cone.height = (0.45 if inner else 0.95) * (1.0 if blue else 0.6)
				cone.radial_segments = 8
				cone.rings = 1
				cone.cap_bottom = false
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.albedo_color = Color(0.85, 0.95, 1, 0.9) if inner and blue else (Color(0.15, 0.45, 1, 0.75) if blue else Color(1, 0.55, 0.12, 0.8))
				cone.material = m
				var mi := MeshInstance3D.new()
				mi.mesh = cone
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.rotation.x = PI / 2.0
				mi.position.z = cone.height / 2.0
				pivot.add_child(mi)
			pivot.visible = false
			_flames.append(pivot)


## Black lines from where the wheels first spun, up to mark_length.
func _lay_marks() -> void:
	if _marks.is_empty() or state != "launch":
		return
	var length := minf(travelled, float(_c("mark_length")))
	if length < 0.1 or travelled > float(_c("mark_length")) + 2.0:
		return
	for i in 2:
		var x := -TRACK if i == 0 else TRACK
		var from := _start * Vector3(x, 0.022, REAR_Z)
		var to := global_transform * Vector3(x, 0.022, REAR_Z)
		var mark := _marks[i]
		mark.visible = true
		mark.global_position = (from + to) / 2.0
		mark.global_rotation = Vector3(0, atan2(from.x - to.x, from.z - to.z), 0)
		mark.scale = Vector3(1, 1, maxf(from.distance_to(to), 0.01))

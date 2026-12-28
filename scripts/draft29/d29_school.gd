class_name D29School
extends Node3D
## Draft 29.2: the big school of Panbazar, built after the photos on the school's own web pages (looked at, never copied into the
## game) and its outline in OpenStreetMap: front with a marble gateway behind a light blue wall, a passage into the quad with two
## basketball courts, three wings round it (left and at the end open galleries full of plants, on the other side the blind wall of
## the hall with coloured panels), the long side with rows of windows towards the playing field (62 x 55 m), the hall with the green
## roof. How the wings lie to each other is worked out from the pictures, not measured. The name, crest, statue and painted
## portraits of the real school are left out: the sign is [d29_school] sign.
## Frame: z = out to the street in the north, x = to the right when one looks at the front (west), front at z = 0.

const H := 3.6
const TOP := 14.4
const COL := {"white": Color(0.88, 0.87, 0.84, 1), "band": Color(0.6, 0.3, 0.23, 1), "marble": Color(0.8, 0.8, 0.78, D29Look.MARBLE), "panel": Color(0.5, 0.32, 0.22, 0.25), "dark": Color(0.06, 0.06, 0.07, 1), "rail": Color(0.17, 0.09, 0.08, 1), "wall": Color(0.42, 0.62, 0.7, 0.25), "blue": Color(0.13, 0.2, 0.42, 1),
	"brick": Color(0.66, 0.55, 0.42, 0.4), "granite": Color(0.2, 0.13, 0.12, D29Look.GRANITE), "slab": Color(0.36, 0.37, 0.42, 1), "gold": Color(0.5, 0.33, 0.12, 1), "yellow": Color(0.72, 0.66, 0.3, 1), "glass": Color(0.42, 0.45, 0.55, D29Look.GLASS), "court": Color(0.5, 0.49, 0.46, D29Look.TAR), "line": Color(0.75, 0.66, 0.24, 1),
	"stone": Color(0.62, 0.61, 0.57, 0.4), "leaf": Color(0.17, 0.33, 0.1, D29Look.LEAF), "leaf2": Color(0.28, 0.45, 0.14, D29Look.LEAF), "flower": Color(0.68, 0.16, 0.42, 1), "flower2": Color(0.88, 0.86, 0.82, 1), "pot": Color(0.55, 0.3, 0.2, 1), "roof": Color(0.22, 0.42, 0.26, 0.7), "slate": Color(0.3, 0.34, 0.5, 1),
	"mint": Color(0.45, 0.68, 0.58, 1), "lilac": Color(0.62, 0.57, 0.7, 1), "sun": Color(0.8, 0.68, 0.25, 1), "steel": Color(0.55, 0.57, 0.58, 1), "pave": Color(0.55, 0.36, 0.32, D29Look.PAVE)}

var places: D29Places
var f := Transform3D()
var g: D29Shapes       # seen from far
var d: D29Shapes       # small things, only near
var _rng := RandomNumberGenerator.new()


static func on() -> bool:
	return Config.has_value("d29_school", "enabled") and bool(Config.value("d29_school", "enabled")) and not D29Plan.site("school").is_empty()


## (these three: D33Outside, the school's own area, has other ones)
func _tree(at: Vector3) -> void:
	places.city.tree(f * at)


func _points(p: PackedVector3Array) -> void:
	places.city.solid_points(p)


## The yellow band in the passage.
func _band(s: float) -> void:
	g.block("yellow", Vector3(0.06, 1.3, 19), Vector3(s * 2.47, 0.7, -11.5))


func _bars(z: float) -> void:
	for k in 5:
		d.bar("rail", Vector3(-18.9, 0, z - 0.8 - k * 0.8), Vector3(-18.9, 2.6, z - 0.8 - k * 0.8), 0.04)


func hard(size: Vector3, at: Vector3) -> void:
	places.hard(f, size, at)


## A box from corner to corner that is drawn and solid.
func mass(mat: String, a: Vector3, b: Vector3) -> void:
	var s := (b - a).abs()
	g.block(mat, s, (a + b) / 2)
	hard(s, (a + b) / 2)


func build(pl: D29Places) -> void:
	places = pl
	f = D29Places.frame_of(D29Plan.site("school"))
	_rng.seed = 48
	g = D29Shapes.new().paints(COL)
	d = D29Shapes.new().paints(COL)
	g.frame = f
	d.frame = f
	_front()
	_gate()
	var small := d
	if D33Door.on():      # (Draft 33: who goes in is in the school's own area; from the street none of the small things behind the front is seen)
		d = D29Shapes.new().paints(COL)
	_quad()
	d.frame = f
	_field_side()
	_hall()
	_field()
	d = small
	var far := g.node(500.0)
	far.name = "School"
	add_child(far)
	var near := d.node(D29City.pair("near") * 1.7, false)
	near.name = "SchoolSmall"
	add_child(near)
	for q: Array in [] if D33Door.on() else [[Vector3(4, 0, -34), Vector3(1, 0, 0), "talk"], [Vector3(5.3, 0, -34), Vector3(-1, 0, 0), "talk"], [Vector3(-9, 0, -52), Vector3(0, 0, 1), "stand"], [Vector3(-60, 0, -30), Vector3(1, 0, 0), "stand"], [Vector3(-42, 0, -20), Vector3(-1, 0, 0), "phone"], [Vector3(5.6, 0, 11), Vector3(-1, 0, 0), "stand"], [Vector3(-3.6, 0, 18.4), Vector3(0, 0, 1), "stand"]]:
		pl.stand(f, q[0], q[1], q[2])
	pl.spots["school"] = f * Vector3(0, 0.05, 12.0)
	print("[D29School] %d + %d triangles (d29_school.gd; [d29_school] enabled, sign)" % [g._i.size() / 3, d._i.size() / 3])


func _text(s: String, at: Vector3, turn: float, size: int, c: Color) -> void:
	var l := Label3D.new()
	l.text = s
	l.font_size = size
	l.pixel_size = 0.009
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.transform = f * Transform3D(Basis(Vector3.UP, turn), at)
	l.visibility_range_end = 120.0
	add_child(l)


## The white edge of the roofs with its row of small dark holes and the red line under it.
func _edge(a: Vector3, b: Vector3, out: Vector3) -> void:
	var way := (b - a).normalized()
	var l := a.distance_to(b)
	var turn := atan2(-way.z, way.x)
	g.block("white", Vector3(l, 1.1, 0.3), (a + b) / 2 + Vector3.UP * 0.55, turn)
	g.block("band", Vector3(l, 0.16, 0.5), (a + b) / 2 + out * 0.12, turn)
	for i in int(l / 0.9):
		d.block("band", Vector3(0.24, 0.3, 0.05), a + way * (0.45 + i * 0.9) + out * 0.16 + Vector3.UP * 0.75, turn)


## Leaves (and flowers) round a place.
func _bush(at: Vector3, size: Vector3, many: int, flowers := 0.0, to: D29Shapes = null) -> void:
	var s := to if to else d
	var lumps := maxi(1, roundi(size.x / 1.6))      # (dark inside, leaves round it)
	for i in lumps:
		var w := size.x / lumps
		s.block("leaf", Vector3(w * 0.62, size.y * 0.6, size.z * 0.6), at + Vector3((i + 0.5) * w - size.x / 2, _rng.randf_range(-0.1, 0.1) * size.y, 0), _rng.randf_range(-0.5, 0.5))
	many = roundi(many * 1.5)
	for i in many:
		var p := at + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * size / 2
		var u := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1, 1)).normalized() * _rng.randf_range(0.12, 0.3)
		var v := u.cross(Vector3(_rng.randf_range(-1, 1), 1, _rng.randf_range(-1, 1))).normalized() * 0.16
		var c := ("flower" if i % 3 else "flower2") if _rng.randf() < flowers else ("leaf" if i % 2 else "leaf2")
		s.quad(c, p - u, p - v, p + u, p + v, true)


func _window(at: Vector3, w: float, h: float, turn: float, curtain := false) -> void:
	g.block("gold" if curtain else "glass", Vector3(w, h, 0.08), at, turn)
	var b := Basis(Vector3.UP, turn)
	d.block("white", Vector3(w + 0.1, 0.07, 0.14), at + Vector3.UP * h / 2, turn)
	d.block("white", Vector3(w + 0.1, 0.07, 0.14), at - Vector3.UP * h / 2, turn)
	d.block("white", Vector3(w, 0.05, 0.12), at + Vector3.UP * h * 0.12, turn)
	for k in maxi(2, roundi(w / 0.9)) + 1:
		d.block("white", Vector3(0.06, h, 0.12), at + b * Vector3(-w / 2 + k * w / maxi(2, roundi(w / 0.9)), 0, 0), turn)


# --- towards the street --------------------------------------------------------------------------------------------------------

func _front() -> void:
	# Three pieces with the passage (5 m wide) through the middle.
	for s: float in [-1.0, 1.0]:
		var a := s * 2.5
		var b := s * 30.0
		mass("white", Vector3(a, 0, -1.6), Vector3(b, H, -21))
		g.block("yellow", Vector3(27.5 - 2.0, H - 0.7, 0.1), Vector3((a + b) / 2 + s, H * 1.5, -1.55))      # the open verandas of the first floor, yellow inside
		mass("white", Vector3(a, H, -1.65), Vector3(b, H * 2, -21))
		mass("white", Vector3(a, H * 2, 0), Vector3(b, H * 3, -21))
		mass("white", Vector3(a, H, 0.05), Vector3(b, H + 0.9, -0.2))
		g.block("band", Vector3(27.5, 0.45, 0.1), Vector3((a + b) / 2, H + 0.2, 0.12))
		g.block("white", Vector3(27.5, 0.3, 1.8), Vector3((a + b) / 2, H - 0.05, -0.8))
		hard(Vector3(27.5, 0.3, 1.8), Vector3((a + b) / 2, H - 0.05, -0.8))
		for i in 6:
			var x := s * (5.4 + i * 4.75)
			g.block("white", Vector3(0.45, H * 2, 0.45), Vector3(x + s * 2.0, H, -0.2))
			hard(Vector3(0.45, H * 2, 0.45), Vector3(x + s * 2.0, H, -0.2))
			_window(Vector3(x, H * 2.62, 0.02), 2.6, 1.5, 0.0, i < 2)
			g.block("band", Vector3(2.6, 1.0, 0.1), Vector3(x, H * 2.24, 0.02))
			g.block("dark", Vector3(1.9, 1.5, 0.08), Vector3(x, 1.9, -1.58))
			d.block("white", Vector3(0.06, 1.5, 0.12), Vector3(x, 1.9, -1.57))
			_bush(Vector3(x, H + 1.05, 0.05), Vector3(3.2, 0.6, 0.6), 14, 0.15)
		# The round stairs beside the gateway: only their outer wall.
		g.block("band", Vector3(2.4, 0.9, 2.0), Vector3(s * 9.5, H * 1.9, 0.9))
		for k: float in [-0.9, 0.9]:
			g.post("white", 0.14, H * 1.65, Vector3(s * 9.5 + k, 0, 1.6), 8)
	mass("white", Vector3(-2.5, H, -0.3), Vector3(2.5, H * 3, -21))
	mass("white", Vector3(-30, H * 3, -3.5), Vector3(30, TOP, -21))      # the set-back upper storey
	for i in 11:
		_window(Vector3(-26 + i * 5.2, H * 3.5, -3.45), 2.8, 1.5, 0.0)
	# The roofs: a slab that sticks out, on it a red edge like a row of teeth.
	for q: Array in [[H * 3, 0.9, 30.4], [TOP, -2.6, 30.4]]:
		g.block("white", Vector3(q[2] * 2, 0.5, 1.8), Vector3(0, q[0] + 0.2, q[1] - 0.6))
		for i in 61:
			d.block("band", Vector3(0.55, 0.24, 0.34), Vector3(-30 + i, q[0] + 0.57, q[1] + 0.1))
	# The gateway: marble, 6.8 wide, 10 high, in it the brown panel with the name.
	for s: float in [-1.0, 1.0]:
		mass("marble", Vector3(s * 2.45, 0, 1.0), Vector3(s * 3.9, 10.2, -0.4))
	mass("marble", Vector3(-3.9, 9.2, 1.0), Vector3(3.9, 10.2, -0.4))
	g.block("dark", Vector3(4.9, 5.6, 0.1), Vector3(0, 6.4, -0.2))
	g.block("panel", Vector3(4.4, 5.3, 0.12), Vector3(0, 6.35, -0.15))
	mass("marble", Vector3(-2.45, 3.4, 0.9), Vector3(2.45, 3.75, -0.3))
	_bush(Vector3(0, 4.0, 0.6), Vector3(4.6, 0.7, 0.7), 40, 0.35)
	var words: PackedStringArray = str(Config.value("d29_school", "sign")).split(" ")
	for i in words.size():
		_text(words[i], Vector3(0, 7.6 - i * 0.95, -0.06), 0.0, 82 if words[i].length() < 8 else 70, Color(0.85, 0.76, 0.52))
	# The passage.
	g.block("pave", Vector3(5, 0.04, 37), Vector3(0, 0.02, -5.0))
	for s: float in [-1.0, 1.0]:
		_band(s)
		for k in 3:      # the open iron grille
			d.bar("dark", Vector3(s * 2.38, 0, 0.3 - k * 0.6), Vector3(s * 2.38, 3.2, 0.3 - k * 0.6), 0.06)
	# The short sides of the block.
	for s: float in [-1.0, 1.0]:
		for y in 4:
			for k in 3:
				_window(Vector3(s * 30.02, y * H + 2.0, -5.5 - k * 5.8), 2.6, 1.5, PI / 2)


func _gate() -> void:
	var z := 16.0
	# The light blue wall with dark blue pilasters round all of it, 2.5 high.
	var way := [Vector3(-3.0 - 3.4, 0, z), Vector3(-98.5, 0, z), Vector3(-98.5, 0, -86.5), Vector3(36.5, 0, -86.5), Vector3(36.5, 0, z), Vector3(3.0 + 3.4, 0, z)]
	for i in 5:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		var t := (b - a).normalized()
		var l := a.distance_to(b)
		var turn := atan2(-t.z, t.x)
		g.block("wall", Vector3(l, 2.4, 0.22), (a + b) / 2 + Vector3.UP * 1.2, turn)
		g.block("blue", Vector3(l, 0.12, 0.34), (a + b) / 2 + Vector3.UP * 2.44, turn)
		city_solid(Vector3(l, 2.5, 0.24), (a + b) / 2 + Vector3.UP * 1.25, turn)
		for k in int(l / 3.4) + 1:
			g.block("blue", Vector3(0.36, 2.5, 0.34), a + t * minf(k * 3.4, l), turn)
	for i in 30:
		if absf(-94.0 + i * 4.4) > 7.0:
			_bush(Vector3(-94.0 + i * 4.4, 2.6, z - 1.0), Vector3(4.4, 1.7, 1.2), 30, 0.12, g if i % 2 else d)
	for s: float in [-1.0, 1.0]:
		# Brick cheeks that bend inwards, granite posts with slabs across them, the open leaves.
		var a := Vector3(s * 6.4, 0, z)
		var b := Vector3(s * 4.3, 0, z - 2.4)
		g.bar("brick", a.lerp(b, 0.5), a.lerp(b, 0.5) + Vector3.UP * 2.5, 0.3, 0.3)
		g.quad("brick", b, a, a + Vector3.UP * 2.4, b + Vector3.UP * 3.0, true)
		city_solid(Vector3(a.distance_to(b), 2.6, 0.2), (a + b) / 2 + Vector3.UP * 1.3, atan2(-(b - a).z, (b - a).x))
		for q: Array in [[2.9, 4.9, 0.6], [4.3, 3.6, 0.5]]:
			g.block("granite", Vector3(q[2], q[1], q[2]), Vector3(s * q[0], q[1] / 2, z - 2.6))
			hard(Vector3(q[2], q[1], q[2]), Vector3(s * q[0], q[1] / 2, z - 2.6))
		g.block("slab", Vector3(3.1, 0.34, 0.9), Vector3(s * 3.1, 4.3, z - 2.6))
		g.block("slab", Vector3(3.3, 0.28, 0.8), Vector3(s * 3.7, 3.1, z - 2.6))
		g.block("gold", Vector3(0.1, 2.5, 2.2), Vector3(s * 2.75, 1.35, z - 4.0))
		hard(Vector3(0.12, 2.6, 2.2), Vector3(s * 2.75, 1.35, z - 4.0))
		for y in 5:
			for k in 4:
				d.block("panel", Vector3(0.14, 0.34, 0.38), Vector3(s * 2.75, 0.4 + y * 0.48, z - 4.8 + k * 0.52))


func city_solid(size: Vector3, at: Vector3, turn: float) -> void:
	places.city.solid(size, f * at, f.basis * Basis(Vector3.UP, turn))


# --- the quad --------------------------------------------------------------------------------------------------------------------

## A wing with open galleries: `t`: x along it, z = towards the quad, its back wall at z = 0, 3 m deep.
func _gallery(t: Transform3D, long: float, arches: bool, flowers: bool, gap := 0.0) -> void:
	g.frame = f * t
	d.frame = f * t
	var bays := roundi(long / 4.2)
	var w := long / bays
	for y in 4:
		var y0 := y * H
		if y > 0:
			g.block("white", Vector3(long, 0.3, 3.0), Vector3(0, y0 - 0.15, 1.5))
			g.block("band", Vector3(long, 0.62, 0.2), Vector3(0, y0 + 0.1, 2.98))
			g.block("rail", Vector3(long, 0.07, 0.07), Vector3(0, y0 + 1.12, 2.95))
		for i in bays:
			var x := -long / 2 + (i + 0.5) * w
			if y == 0 and absf(x) < gap / 2 + 1.0:
				continue
			g.block("dark", Vector3(1.1, 2.3, 0.06), Vector3(x - w * 0.24, y0 + 1.2, 0.03))
			g.block("glass", Vector3(1.5, 1.2, 0.06), Vector3(x + w * 0.2, y0 + 1.7, 0.03))
			if y > 0:
				for k in 2:
					var a := Vector3(x - w / 2 + k * w / 2 + 0.1, y0 + 0.42, 2.95)
					d.bar("rail", a, a + Vector3(w / 2 - 0.1, 0.68, 0), 0.04)
					d.bar("rail", a + Vector3(0, 0.68, 0), a + Vector3(w / 2 - 0.1, 0, 0), 0.04)
				for k in 3:
					var p := Vector3(x + (k - 1) * w * 0.27, y0 + 1.16, 2.9)
					if (i + k + y) % 5 == 0:
						continue
					d.post("pot" if (i + k) % 4 else "sun", 0.11, 0.2, p, 6)
					_bush(p + Vector3.UP * 0.42, Vector3(0.6, 0.5, 0.5), 9, 0.08)
			elif arches:
				# Stone arches on the ground floor.
				var p0 := Vector3(x - w / 2 + 0.3, 2.0, 2.95)
				for k in 8:
					var a0 := PI * k / 8.0
					var a1 := PI * (k + 1) / 8.0
					var r := w / 2 - 0.3
					var u := Vector3(x - cos(a0) * r, 2.0 + sin(a0) * 1.2, 3.0)
					var v := Vector3(x - cos(a1) * r, 2.0 + sin(a1) * 1.2, 3.0)
					g.quad("stone", u, v, Vector3(v.x, H - 0.2, 3.0), Vector3(u.x, H - 0.2, 3.0), true)
				g.block("stone", Vector3(0.6, 2.0, 0.5), Vector3(p0.x - 0.3, 1.0, 2.8))
	for i in bays + 1:
		var x := -long / 2 + i * w
		g.block("white", Vector3(0.42, TOP, 0.42), Vector3(clampf(x, -long / 2 + 0.2, long / 2 - 0.2), TOP / 2, 2.8))
		places.hard(f * t, Vector3(0.5, H, 0.45), Vector3(x, H / 2, 2.8))
	places.hard(f * t, Vector3(long, TOP - H + 0.3, 3.0), Vector3(0, (TOP + H - 0.3) / 2, 1.5))
	g.block("white", Vector3(long, 0.3, 3.3), Vector3(0, TOP - 0.05, 1.6))
	_edge(Vector3(-long / 2, TOP, 3.05), Vector3(long / 2, TOP, 3.05), Vector3.BACK)
	if flowers:      # bougainvillea hangs from the second gallery, small trees stand below
		for i in int(long / 1.1):
			_bush(Vector3(-long / 2 + 0.6 + i * 1.1, H * 2 + 0.75, 3.15), Vector3(1.2, 1.3, 0.5), 26, 0.45 if i % 4 else 0.1)
			if i % 2 == 0:
				_bush(Vector3(-long / 2 + 0.6 + i * 1.1, H + 0.7, 3.1), Vector3(2.0, 0.8, 0.4), 14, 0.05)
		for i in 6:
			var x := (2.6 + (i / 2) * 5.0) * (1.0 if i % 2 else -1.0) * 1.0
			if absf(x) < gap / 2 + 1.0:
				x += signf(x) * 1.6
			if absf(x) > long / 2 - 0.8:
				continue
			g.block("stone", Vector3(1.2, 0.8, 1.2), Vector3(x, 0.4, 4.3))
			places.hard(f * t, Vector3(1.2, 0.8, 1.2), Vector3(x, 0.4, 4.3))
			_bush(Vector3(x, 1.9, 4.3), Vector3(2.4, 1.7, 1.8), 70, 0.03, g)
		g.block("blue", Vector3(3.4, 0.5, 0.1), Vector3(0, H * 2 - 0.35, 3.12))
	g.frame = f
	d.frame = f


func _quad() -> void:
	g.quad("court", Vector3(-16, 0.03, -24), Vector3(18, 0.03, -24), Vector3(18, 0.03, -86), Vector3(-16, 0.03, -86), true)
	# The end wing (behind the front), the wing with the plants on the right-hand side of who comes in (its back towards the west).
	_gallery(Transform3D(Basis(Vector3.UP, PI), Vector3(1.0, 0, -21)), 34.0, false, true, 5.0)
	mass("white", Vector3(18, 0, -21), Vector3(30, TOP, -24))
	mass("white", Vector3(-16, 0, -21), Vector3(-30, TOP, -24))
	_gallery(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(21.0, 0, -44)), 40.0, true, false)
	mass("white", Vector3(21, 0, -24), Vector3(30, TOP, -64))
	_edge(Vector3(30, TOP, -64), Vector3(30, TOP, -21), Vector3.RIGHT)
	for y in 4:
		for k in 9:
			_window(Vector3(30.02, y * H + 2.0, -26.5 - k * 4.3), 2.6, 1.5, PI / 2)
	# The small gable and the steel frame on the roof of that wing.
	g.block("white", Vector3(0.3, 2.2, 4.4), Vector3(18.1, TOP + 1.6, -52))
	g.block("band", Vector3(0.4, 0.2, 4.6), Vector3(18.1, TOP + 2.75, -52))
	for k in 7:
		var z := -62.0 + k * 5.6
		g.bar("rail", Vector3(20, TOP, z), Vector3(20, TOP + 3.0, z), 0.09)
		g.bar("rail", Vector3(27, TOP, z), Vector3(27, TOP + 3.0, z), 0.09)
		g.bar("rail", Vector3(20, TOP + 3.0, z), Vector3(27, TOP + 3.0, z), 0.08)
		if k < 6:
			for x: float in [20.0, 27.0]:
				g.bar("rail", Vector3(x, TOP + 3.0, z), Vector3(x, TOP + 3.0, z + 5.6), 0.08)
			d.bar("rail", Vector3(20, TOP + 0.4, z), Vector3(20, TOP + 3.0, z + 5.6), 0.05)
	g.frame = f * Transform3D(Basis(), Vector3(24.5, 0, -25.5))      # the stair tower with the small green roof
	g.gable("roof", "white", 7.0, 6.0, TOP + 3.2, 1.3, 0.8)
	g.block("white", Vector3(7.0, 3.2, 6.0), Vector3(0, TOP + 1.6, 0))
	g.frame = f
	# The blind wall of the hall opposite: columns, a red line, dark slits, coloured panels, steps of red bricks.
	mass("white", Vector3(-16, H, -24), Vector3(-30, TOP, -64))
	mass("white", Vector3(-19, 0, -24), Vector3(-30, H, -64))
	_edge(Vector3(-16, TOP, -24), Vector3(-16, TOP, -64), Vector3.RIGHT)
	g.block("band", Vector3(0.25, 0.4, 40), Vector3(-15.9, TOP - 2.6, -44))
	var tone := ["sun", "mint", "lilac", "mint", "sun"]
	for i in 9:
		var z := -24.4 - i * 4.9
		g.block("white", Vector3(0.6, TOP - H, 0.5), Vector3(-15.8, (TOP + H) / 2, z))
		if i == 8:
			continue
		var m := z - 2.45
		g.block("dark", Vector3(0.1, 0.32, 3.9), Vector3(-15.97, TOP - 3.1, m))
		for k in 2:
			d.block("steel", Vector3(0.35, 0.35, 0.5), Vector3(-15.8, TOP - 1.6, m - 0.8 + k * 1.6))
		if i % 2 == 0:
			for q: Array in [["band", 1.55, 0.0], [tone[i / 2], 1.25, 0.05]]:
				var r: float = q[1]
				var x: float = -15.93 + q[2]
				var y := H + 3.3
				var p := [Vector3(x, y - r * 1.25, m + r), Vector3(x, y - r * 1.25, m - r), Vector3(x, y + r * 0.75, m - r), Vector3(x, y + r * 1.35, m - r * 0.5), Vector3(x, y + r * 1.35, m + r * 0.5), Vector3(x, y + r * 0.75, m + r)]
				g.quad(q[0], p[0], p[1], p[2], p[5], true)
				g.quad(q[0], p[5], p[2], p[3], p[4], true)
			g.block("blue", Vector3(0.05, 1.5, 0.95), Vector3(-15.84, H + 3.2, m))      # a plain picture: a sun over a river
			g.block("sun", Vector3(0.05, 0.42, 0.42), Vector3(-15.82, H + 3.5, m))
			g.block("flower2", Vector3(0.05, 0.1, 0.75), Vector3(-15.82, H + 2.85, m))
		else:
			for k in 3:
				g.block("band", Vector3(0.12, 0.6, 0.6), Vector3(-15.93, H + 3.6 - k * 0.42, m - 0.42 + k * 0.42))
			for k in 4:
				d.block("steel", Vector3(0.05, 0.04, 3.9), Vector3(-15.96, H + 2.0 + k * 0.8, m))
	# Under it the arches with iron, a terrace full of bougainvillea before the wall.
	for i in 9:
		var z := -24.6 - i * 4.85
		g.block("stone", Vector3(0.5, H, 0.6), Vector3(-16.0, H / 2, z))
		hard(Vector3(0.5, H, 0.6), Vector3(-16.0, H / 2, z))
		if i < 8:
			_bars(z)
	mass("white", Vector3(-16, H - 0.25, -24), Vector3(-14.6, H, -64))
	for i in 34:
		_bush(Vector3(-14.9, H + 0.35, -25.0 - i * 1.15), Vector3(1.3, 1.5, 1.4), 40, 0.32 if i % 3 else 0.06, g if i % 3 == 0 else d)
	# Two basketball courts side by side, lines, four baskets.
	for z0: float in [-37.0, -52.0]:
		for x: float in [-13.0, 15.0]:
			g.block("line", Vector3(0.06, 0.012, 12.5), Vector3(x, 0.04, z0))
		for z: float in [-6.25, 6.25]:
			g.block("line", Vector3(28, 0.012, 0.06), Vector3(1.0, 0.04, z0 + z))
		g.block("line", Vector3(0.06, 0.012, 12.5), Vector3(1.0, 0.04, z0))
		for s: float in [-1.0, 1.0]:
			for k in 12:
				var a := -PI / 2 + PI * k / 12.0
				var b := -PI / 2 + PI * (k + 1) / 12.0
				g.bar("line", Vector3(1.0 + s * (14.0 - cos(a) * 5.6), 0.04, z0 + sin(a) * 5.6), Vector3(1.0 + s * (14.0 - cos(b) * 5.6), 0.04, z0 + sin(b) * 5.6), 0.05, 0.012)
			var p := Vector3(1.0 + s * 13.6, 0, z0)
			for k in 6:
				g.post("dark" if k % 2 else "white", 0.11, 0.5, p + Vector3.UP * k * 0.5, 8)
			hard(Vector3(0.24, 3.0, 0.24), p + Vector3.UP * 1.5)
			g.bar("steel", p + Vector3.UP * 3.0, p + Vector3(-s * 1.0, 3.5, 0), 0.1)
			g.block("roof", Vector3(0.06, 1.05, 1.8), p + Vector3(-s * 1.0, 3.6, 0))
			g.block("white", Vector3(0.08, 0.5, 0.62), p + Vector3(-s * 1.01, 3.45, 0))
			for k in 8:
				var a := TAU * k / 8.0
				var b := TAU * (k + 1) / 8.0
				var o := p + Vector3(-s * 1.32, 3.05, 0)
				d.bar("band", o + Vector3(cos(a), 0, sin(a)) * 0.23, o + Vector3(cos(b), 0, sin(b)) * 0.23, 0.025)
				d.bar("white", o + Vector3(cos(a), 0, sin(a)) * 0.23, o + Vector3(cos(a) * 0.13, -0.42, sin(a) * 0.13), 0.012)
	for i in 7:
		var p := Vector3(17.2, 0, -28.0 - i * 5.6)
		d.post("stone", 0.26, 0.55, p, 10)
		_bush(p + Vector3.UP * 1.3, Vector3(1.0, 1.4, 1.0), 26)


# --- towards the playing field ------------------------------------------------------------------------------------------------------

func _field_side() -> void:
	# The long side: below open verandas on dark red posts with a terrace, above two rows of windows without end.
	var x := -30.0
	for y: float in [H, H * 2]:
		mass("white", Vector3(x, y - 0.3, -2), Vector3(x - 3.6, y, -64))
		g.block("white", Vector3(0.15, 0.5, 62), Vector3(x - 3.6, y + 0.05, -33))
	for i in 16:
		var z := -2.4 - i * 4.1
		g.block("rail", Vector3(0.28, H * 2, 0.28), Vector3(x - 3.4, H, z))
		hard(Vector3(0.28, H, 0.28), Vector3(x - 3.4, H / 2, z))
		if i < 15:
			g.block("yellow" if i % 3 == 0 else "dark", Vector3(0.08, 1.4, 3.2), Vector3(x - 0.05, 1.9, z - 2.05))
			g.block("band", Vector3(0.08, 1.0, 4.1), Vector3(x - 3.45, H + 0.55, z - 2.05))
			_bush(Vector3(x - 3.7, H + 1.0, z - 2.05), Vector3(0.6, 0.6, 3.0), 14, 0.1)
			if i % 4 == 1:
				_bush(Vector3(x - 3.7, H * 1.7, z), Vector3(0.9, 2.8, 1.4), 34, 0.1)
			for y in 2:
				_window(Vector3(x - 0.04, H * (2.55 + y), z - 2.05), 3.6, 1.55, PI / 2)
	for y in 2:
		g.block("white", Vector3(1.2, 0.18, 62), Vector3(x - 0.5, H * (3 + y) - 0.2, -33))
	g.block("roof", Vector3(4.0, 0.12, 9.0), Vector3(x - 2.2, H * 2 - 0.5, -30))
	_edge(Vector3(x, TOP, -2), Vector3(x, TOP, -64), Vector3.LEFT)
	# The stairs outside at the northern end.
	for k in 14:
		g.block("white", Vector3(1.6, 0.3, 0.5), Vector3(x - 4.6, 0.12 + k * H / 14.0, -20.0 + k * 0.42))
	_points(PackedVector3Array([f * Vector3(x - 5.4, 0, -20.3), f * Vector3(x - 3.8, 0, -20.3), f * Vector3(x - 5.4, H, -14.2), f * Vector3(x - 3.8, H, -14.2), f * Vector3(x - 5.4, 0, -14.2), f * Vector3(x - 3.8, 0, -14.2)]))


func _hall() -> void:
	# The hall with the green roof (the outline of OpenStreetMap: 37 x 18 m), beside the southern end of the quad.
	var a := Vector3(-19, 0, -66)
	var b := Vector3(-55, 0, -84)
	var top := 17.0
	mass("white", a, Vector3(b.x, top, b.z))
	mass("white", Vector3(-19, 0, -64), Vector3(-30, TOP, -66))
	var mid := (a + b) / 2
	var n := 8
	for i in n:       # a round roof along the hall
		var t0 := PI * (0.12 + 0.76 * i / n)
		var t1 := PI * (0.12 + 0.76 * (i + 1) / n)
		var p := Vector3(0, top - 2.6 + sin(t0) * 7.0, cos(t0) * 10.6)
		var q := Vector3(0, top - 2.6 + sin(t1) * 7.0, cos(t1) * 10.6)
		g.quad("roof", Vector3(a.x + 0.8, p.y, mid.z + p.z), Vector3(b.x - 0.8, p.y, mid.z + p.z), Vector3(b.x - 0.8, q.y, mid.z + q.z), Vector3(a.x + 0.8, q.y, mid.z + q.z), true)
		for x: float in [a.x, b.x]:
			g.quad("white", Vector3(x, top - 0.1, mid.z + p.z * 0.93), Vector3(x, top - 0.1, mid.z + q.z * 0.93), Vector3(x, q.y - 0.05, mid.z + q.z), Vector3(x, p.y - 0.05, mid.z + p.z), true)
	hard(Vector3(36, 3.6, 11), Vector3(mid.x, top + 1.8, mid.z))
	# Its side towards the field: slate blue below, a balcony, windows; big plain colours at the end.
	g.block("slate", Vector3(25, 6.4, 0.1), Vector3(-42.5, 6.4, a.z + 0.03))
	for i in 6:
		_window(Vector3(-33 - i * 3.9, 11.6, a.z + 0.05), 2.7, 2.0, 0.0)
		g.block("dark", Vector3(2.7, 1.1, 0.1), Vector3(-33 - i * 3.9, 15.2, a.z + 0.03))
		if i % 2 == 0:
			_window(Vector3(-33 - i * 3.9, 7.0, a.z + 0.1), 1.8, 1.3, 0.0)
	g.block("white", Vector3(25, 0.3, 2.2), Vector3(-42.5, H, a.z + 1.1))
	hard(Vector3(25, 0.3, 2.2), Vector3(-42.5, H, a.z + 1.1))
	g.block("rail", Vector3(25, 0.06, 0.06), Vector3(-42.5, H + 1.1, a.z + 2.15))
	for i in 13:
		d.bar("rail", Vector3(-30.2 - i * 2.05, H, a.z + 2.15), Vector3(-30.2 - i * 2.05, H + 1.1, a.z + 2.15), 0.05)
	g.block("roof", Vector3(7, 0.14, 3.0), Vector3(-34, H + 3.0, a.z + 1.5))
	for q: Array in [["sun", 13.0, 3.0], ["band", 9.6, 1.4], ["mint", 7.4, 1.4], ["blue", 5.2, 1.4]]:
		g.block(q[0], Vector3(0.1, q[2] if q[0] != "sun" else 2.6, 13.0 if q[0] != "sun" else 2.6), Vector3(b.x - 0.05, q[1], mid.z))
	_edge(Vector3(a.x, top, a.z), Vector3(b.x, top, a.z), Vector3.BACK)
	# The corner with the open stairs between the hall and the long side.
	for y in 3:
		g.block("white", Vector3(4.6, 0.9, 1.6), Vector3(-32.4, H * (y + 1.35), -64.6))
	g.block("white", Vector3(4.6, 2.6, 4.0), Vector3(-32.4, TOP + 1.3, -64.0))
	for i in 7:
		g.block("white", Vector3(0.4, 0.4, 4.1), Vector3(-34.4 + i * 0.68, TOP + 2.8, -64.0))


func _field() -> void:
	# Grass (in the picture of the ground), white lines, two goals, a net fence towards the hall, shade trees along the wall.
	for x: float in [-96.0, -38.0]:
		g.block("flower2", Vector3(0.1, 0.012, 50), Vector3(x, 0.02, -35))
	for z: float in [-10.0, -60.0]:
		g.block("flower2", Vector3(58, 0.012, 0.1), Vector3(-67, 0.02, z))
	g.block("flower2", Vector3(0.1, 0.012, 50), Vector3(-67, 0.02, -35))
	g.block("court", Vector3(3.0, 0.03, 20.1), Vector3(-67, 0.02, -35))      # the one concrete pitch
	for x: float in [-96.0, -38.0]:
		var s := signf(x + 67.0)
		for z: float in [-31.3, -38.7]:
			g.post("flower2", 0.06, 2.44, Vector3(x, 0, z), 8)
			hard(Vector3(0.14, 2.4, 0.14), Vector3(x, 1.2, z))
			d.bar("steel", Vector3(x, 2.44, z), Vector3(x + s * 1.3, 0, z), 0.04)
		g.bar("flower2", Vector3(x, 2.44, -31.3), Vector3(x, 2.44, -38.7), 0.11)
	for i in 13:
		g.post("steel", 0.05, 3.0, Vector3(-37.0 - i * 5.0, 0, -63.0), 6)
	for y: float in [0.1, 1.5, 3.0]:
		g.bar("steel", Vector3(-37, y, -63), Vector3(-97, y, -63), 0.05)
	hard(Vector3(58, 3.0, 0.1), Vector3(-68, 1.5, -63))
	for q: Vector3 in [Vector3(-96, 0, 4), Vector3(-84, 0, 8), Vector3(-70, 0, 5), Vector3(-56, 0, 8), Vector3(-43, 0, 6), Vector3(-90, 0, -72), Vector3(-74, 0, -76), Vector3(-62, 0, -72), Vector3(33.6, 0, 4), Vector3(33.4, 0, -40)]:
		_tree(q)

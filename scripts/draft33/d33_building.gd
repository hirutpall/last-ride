class_name D33Building
extends D29School
## Draft 33: the school of Panbazar from inside, in its own area (scenes/school.tscn, D33Scene). The outside is that of D29School; its
## solid blocks are left out here (`mass`) and built again hollow: four storeys of rooms, open galleries round the quad, two stairs, the
## auditorium. The inside is our own plan: not measured, not that of the real school (rooms, colours, uniforms, boards are invented).
## Frame as in D29School: x to the right when one looks at the front, z out to the street, front at z = 0.
##   _front_rooms(k), _right_wing(k), _left_wing(k)   storey k = 0..3        `rooms` for D33Rooms (what stands in them), D33Crowd (who)
##   wall(axis, ...)  a wall with door holes, drawn and solid       slab()  a floor        _stairs()

const IN := 1 << 13            # layer of what is inside: the sun does not reach it (D33School.lamp does)
const T := 0.24                # walls
const SLAB := 0.3
const DOOR := 1.25
const DOOR_H := 2.35
const INSIDE := {"cream": Color(0.9, 0.86, 0.74, 1), "dado": Color(0.36, 0.52, 0.47, 1), "top": Color(0.92, 0.91, 0.87, 1), "tile": Color(0.66, 0.6, 0.5, D29Look.MARBLE), "tile2": Color(0.6, 0.53, 0.45, D29Look.MARBLE), "sky": Color(0.8, 0.88, 0.92, 0.1), "frame": Color(0.36, 0.22, 0.13, 0.55), "door": Color(0.4, 0.25, 0.15, 0.55),
	"curtain": Color(0.42, 0.08, 0.12, 1), "wood": Color(0.45, 0.29, 0.17, 0.55), "wood2": Color(0.33, 0.2, 0.12, 0.55), "tube": Color(1.0, 0.98, 0.92, 0.1), "grass": Color(0.2, 0.25, 0.11, 0.25), "earth": Color(0.5, 0.45, 0.37, 0.25), "tar": Color(0.28, 0.28, 0.28, D29Look.TAR), "plaster": Color(0.85, 0.8, 0.68, 0.85), "plaster2": Color(0.75, 0.62, 0.5, 0.85), "plaster3": Color(0.62, 0.7, 0.68, 0.85), "red": Color(0.62, 0.13, 0.1, 1), "green": Color(0.13, 0.33, 0.22, 1)}
const FRONT := [-1.6, -1.65, 0.0, -3.5]      # where the front wall of each storey stands
# names of the rooms; "" = a class (they are numbered in turn)
const NAMES := {"0a": ["DINING HALL", "KINDERGARTEN A", "STAFF ROOM", "PRINCIPAL", "OFFICE", "SPORTS ROOM"], "1a": ["LIBRARY", "", "", "", "", "COMPUTER ROOM"], "2a": ["PHYSICS ROOM", "", "", "", "", "CHEMISTRY ROOM"], "3a": ["BIOLOGY ROOM", "", "", "", "", "MATHS ROOM"],
	"0b": ["KINDERGARTEN B", "", "", "", ""], "0c": ["ART ROOM", "MUSIC ROOM", "SICK ROOM", ""]}
const KIND := {"DINING HALL": "dining", "STAFF ROOM": "staff", "PRINCIPAL": "office", "OFFICE": "office", "SPORTS ROOM": "sports", "LIBRARY": "library", "COMPUTER ROOM": "computer", "PHYSICS ROOM": "lab", "CHEMISTRY ROOM": "lab", "BIOLOGY ROOM": "lab", "MATHS ROOM": "class", "ART ROOM": "art", "MUSIC ROOM": "music", "SICK ROOM": "sick"}

var home: D33School
var n: D29Shapes                   # the inside of the storey that is being built
var rooms: Array[Dictionary] = []  # {name, kind, x0, x1, z0, z1, y, board (the wall with the board: n s e w), door}
var tris := 0
var _classes: PackedStringArray = []


func build_in(h: D33School) -> void:
	home = h
	f = Transform3D()
	_rng.seed = 48
	for c in range(1, 13):
		for l in (3 if c < 5 else 4):
			_classes.append("CLASS %d %s" % [c, "ABCD"[l]])
	g = D29Shapes.new().paints(COL).paints(INSIDE)
	d = D29Shapes.new().paints(COL).paints(INSIDE)
	_front()
	_gate()
	_quad()
	_field_side()
	_hall()
	_field()
	_ground()
	for k in 4:
		n = D29Shapes.new().paints(COL).paints(INSIDE)
		_front_rooms(k)
		_right_wing(k)
		_left_wing(k)
		_put(n, "Inside%d" % k, 75.0, true)
	n = D29Shapes.new().paints(COL).paints(INSIDE)
	_auditorium()
	_put(n, "Auditorium", 90.0, true)
	_stairs(21.4, 1.0, 26.6, 29.85, "R")
	_stairs(-19.4, -1.0, -24.6, -29.85, "L")
	_roofs()
	_put(g, "School", 0.0, false)
	_put(d, "SchoolSmall", 48.0 if D19Detail.low() else 110.0, false)


func _put(s: D29Shapes, name_: String, far: float, in_: bool) -> void:
	tris += s._i.size() / 3
	var m := s.node(far, not in_)
	m.name = name_
	if in_:
		m.layers = IN
	add_child(m)


# --- what D29School asks for -----------------------------------------------------------------------------------------------------------

func mass(mat: String, a: Vector3, b: Vector3) -> void:
	var s := (b - a).abs()
	if mat == "white" and minf(s.x, minf(s.y, s.z)) >= 2.0:      # (one of the big blocks: hollow here)
		return
	super(mat, a, b)


func hard(size: Vector3, at: Vector3) -> void:
	if absf(at.x) < 40.0 and at.y > 18.0:
		return
	home.solid(size, at)


func city_solid(size: Vector3, at: Vector3, turn: float) -> void:
	home.solid(size, at, Basis(Vector3.UP, turn))
	home.fence(Vector3(size.x, 9.0, 0.5), Vector3(at.x, 4.5, at.z), turn)      # (nobody climbs over the wall into nothing)


func _tree(at: Vector3) -> void:
	home.tree(at)


func _points(p: PackedVector3Array) -> void:
	home.solid_points(p)


func _band(_s: float) -> void:      # (doors are there now)
	pass


func _bars(_z: float) -> void:
	pass


# --- tools ------------------------------------------------------------------------------------------------------------------------------

## A wall along `axis` ("x" or "z") at `at`, from a to b (a < b), from height y, h high. holes: [middle, width, height]. The two sides:
## towards + and towards - of the other axis: a paint, "in" = two-coloured as in the rooms, "" = not drawn; paints of `g` begin with "*".
func wall(axis: String, at: float, a: float, b: float, y: float, h: float, holes: Array, plus: String, minus: String) -> void:
	holes = holes.duplicate()
	holes.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var from := a
	for q: Array in holes + [[b + 1.0, 2.0, 0.0]]:
		var to: float = float(q[0]) - float(q[1]) / 2
		_piece(axis, at, from, minf(to, b), y, y + h, plus, minus, y)
		if float(q[2]) > 0.0:
			var e: float = float(q[0]) + float(q[1]) / 2
			_piece(axis, at, to, e, y + float(q[2]), y + h, plus, minus, y)
			for s: Array in [[to, 1.0], [e, -1.0]]:      # the frame of the door
				var p := Vector3(s[0] + s[1] * 0.04, y + float(q[2]) / 2, at) if axis == "x" else Vector3(at, y + float(q[2]) / 2, s[0] + s[1] * 0.04)
				n.block("frame", Vector3(0.08, q[2], T + 0.08) if axis == "x" else Vector3(T + 0.08, q[2], 0.08), p)
			var m := Vector3((to + e) / 2, y + float(q[2]) - 0.03, at) if axis == "x" else Vector3(at, y + float(q[2]) - 0.03, (to + e) / 2)
			n.block("frame", Vector3(e - to, 0.08, T + 0.08) if axis == "x" else Vector3(T + 0.08, 0.08, e - to), m)
			from = e


func _piece(axis: String, at: float, a: float, b: float, y0: float, y1: float, plus: String, minus: String, floor_: float) -> void:
	if b - a < 0.02 or y1 - y0 < 0.02:
		return
	var x := axis == "x"
	home.solid(Vector3(b - a, y1 - y0, T) if x else Vector3(T, y1 - y0, b - a), Vector3((a + b) / 2, (y0 + y1) / 2, at) if x else Vector3(at, (y0 + y1) / 2, (a + b) / 2))
	for s: Array in [[plus, 1.0], [minus, -1.0]]:
		var mat: String = s[0]
		if mat == "":
			continue
		var to := g if mat.begins_with("*") else n
		var p: float = at + s[1] * T / 2
		var u := a
		var v := b
		if (s[1] < 0.0) == x:      # (corners anticlockwise seen from that side)
			u = b
			v = a
		var bands := [[y0, y1, mat.trim_prefix("*")]]
		if mat == "in":
			var split := clampf(floor_ + 1.15, y0, y1)
			bands = [[y0, split, "dado"], [split, y1, "cream"]]
		for e: Array in bands:
			if e[1] - e[0] < 0.01:
				continue
			if x:
				to.quad(e[2], Vector3(u, e[0], p), Vector3(v, e[0], p), Vector3(v, e[1], p), Vector3(u, e[1], p))
			else:
				to.quad(e[2], Vector3(p, e[0], u), Vector3(p, e[0], v), Vector3(p, e[1], v), Vector3(p, e[1], u))


## A floor whose upper side is at `y`; its lower side is the ceiling of the storey below.
func slab(x0: float, x1: float, z0: float, z1: float, y: float, out := false) -> void:
	home.solid(Vector3(x1 - x0, SLAB, z1 - z0), Vector3((x0 + x1) / 2, y - SLAB / 2, (z0 + z1) / 2))
	_tiles(x0, x1, z0, z1, y, out)
	_ceiling(x0, x1, z0, z1, y - SLAB, out)


func _tiles(x0: float, x1: float, z0: float, z1: float, y: float, out := false) -> void:
	var s := g if out else n
	s.quad("tile", Vector3(x0, y + 0.004, z1), Vector3(x1, y + 0.004, z1), Vector3(x1, y + 0.004, z0), Vector3(x0, y + 0.004, z0))


func _ceiling(x0: float, x1: float, z0: float, z1: float, y: float, out := false) -> void:
	var s := g if out else n
	s.quad("top", Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1))


## A window seen from inside: the bright day behind bars. `look`: into the room.
func _pane(at: Vector3, look: Vector3, w: float, h: float) -> void:
	var turn := atan2(look.x, look.z)
	var b := Basis(Vector3.UP, turn)
	n.block("sky", Vector3(w, h, 0.02), at + look * 0.012, turn)
	for k in [-1.0, 1.0]:
		n.block("frame", Vector3(0.08, h + 0.16, 0.06), at + look * 0.03 + b.x * k * (w / 2 + 0.04), turn)
		n.block("frame", Vector3(w, 0.08, 0.06), at + look * 0.03 + Vector3.UP * k * (h / 2 + 0.04), turn)
	n.block("frame", Vector3(0.05, h, 0.04), at + look * 0.03, turn)
	for k in 3:
		n.block("steel", Vector3(w, 0.02, 0.02), at + look * 0.05 + Vector3.UP * (k - 1) * h * 0.28, turn)


## An edge he cannot fall from: drawn low, solid higher than he climbs (`fence`: only for his body).
func rail(a: Vector3, b: Vector3, drawn := true) -> void:
	var l := a.distance_to(b)
	var way := (b - a) / l
	var turn := atan2(-way.z, way.x)
	var m := (a + b) / 2
	home.solid(Vector3(l, 1.5, 0.12), m + Vector3.UP * 0.75, Basis(Vector3.UP, turn))
	home.fence(Vector3(l, H, 0.14), m + Vector3.UP * H / 2, turn)
	if drawn:
		g.bar("rail", a + Vector3.UP * 1.12, b + Vector3.UP * 1.12, 0.07)
		g.bar("rail", a + Vector3.UP * 0.6, b + Vector3.UP * 0.6, 0.04)
		for i in int(l / 1.2) + 1:
			var p := a + way * minf(i * 1.2, l)
			g.bar("rail", p, p + Vector3.UP * 1.12, 0.045)


func _room(name_: String, x0: float, x1: float, z0: float, z1: float, k: int, board: String, door: Vector3) -> void:
	if name_ == "":
		name_ = _classes[0] if not _classes.is_empty() else "STORE"
		if not _classes.is_empty():
			_classes.remove_at(0)
	rooms.append({"name": name_, "kind": KIND.get(name_, "class"), "x0": x0 + T / 2, "x1": x1 - T / 2, "z0": z0 + T / 2, "z1": z1 - T / 2, "y": k * H, "k": k, "board": board, "door": door})


## The name over a door; look: where one stands who reads it.
func _plate(s: String, at: Vector3, look: Vector3) -> void:
	var turn := atan2(look.x, look.z)
	n.block("wood2", Vector3(0.2 + s.length() * 0.085, 0.24, 0.03), at + look * 0.02, turn)
	var l := Label3D.new()
	l.text = s
	l.font_size = 34
	l.pixel_size = 0.0042
	l.modulate = Color(0.95, 0.9, 0.75)
	l.outline_size = 0
	l.double_sided = false
	l.transform = Transform3D(Basis(Vector3.UP, turn), at + look * 0.04)
	l.visibility_range_end = 16.0
	add_child(l)


## The open leaf of a door, against the wall inside.
func _leaf33(axis: String, at: float, mid: float, y: float, into: float) -> void:
	var a := mid + DOOR / 2
	var p := Vector3(a + 0.02, y + DOOR_H / 2, at + into * (T / 2 + DOOR / 2)) if axis == "x" else Vector3(at + into * (T / 2 + DOOR / 2), y + DOOR_H / 2, a + 0.02)
	var s := Vector3(0.05, DOOR_H - 0.05, DOOR - 0.06) if axis == "x" else Vector3(DOOR - 0.06, DOOR_H - 0.05, 0.05)
	n.block("door", s, p)
	home.solid(s, p)


# --- the storeys ------------------------------------------------------------------------------------------------------------------------

func _front_rooms(k: int) -> void:
	var y := k * H
	var h := H - SLAB
	var zf: float = FRONT[k]
	var zm := -10.8
	var names: Array = NAMES["%da" % k]
	var dz := -6.8 if k == 3 else -6.0
	if k == 0:
		for s: float in [-1.0, 1.0]:
			var a := minf(s * 2.5, s * 30.0)
			wall("x", zf, a, a + 27.5, y, h, [], "*white", "in")
		_tiles(-30, 30, -21, zf, 0.03)
	else:
		slab(-30, 30, -21, zf, y)
		wall("x", zf, -30, 30, y, h, [], "*white", "in")
	var back := [[-17.5, DOOR, DOOR_H], [-13.8, DOOR, DOOR_H], [-4.7, DOOR, DOOR_H], [4.7, DOOR, DOOR_H], [15.8, DOOR, DOOR_H], [19.5, DOOR, DOOR_H]]
	if k == 0:
		wall("x", -21, -30, -2.5, y, h, back.slice(0, 3), "in", "*white")
		wall("x", -21, 2.5, 30, y, h, back.slice(3), "in", "*white")
	else:
		wall("x", -21, -30, 30, y, h, back + [[0.0, 3.2, 2.7]], "in", "*white")
	for x: float in [-30.0, 30.0]:
		wall("z", x, -24, zf, y, h, [], "in" if x < 0 else "*white", "*white" if x < 0 else "in")
	for s: float in [-1.0, 1.0]:
		var hall := "*cream" if k == 0 else "in"
		wall("z", s * 2.5, -21, zf, y, h, [[dz, DOOR, DOOR_H]], "in" if s > 0 else hall, hall if s > 0 else "in")
		_leaf33("z", s * 2.5, dz, y, s)
	for x: float in [-16.0, 18.0]:
		wall("z", x, -21, zf, y, h, [], "in", "in")
	wall("x", zm, -16, -2.5, y, h, [], "in", "in")
	wall("x", zm, 2.5, 18, y, h, [], "in", "in")
	for q: Array in back:
		_leaf33("x", -21, q[0], y, 1.0)
	_room(names[0], -30, -16, -21, zf, k, "n", Vector3(-17.5, y, -21))
	_room(names[1], -16, -2.5, -21, zm, k, "n", Vector3(-4.7, y, -21))
	_room(names[2], -16, -2.5, zm, zf, k, "w", Vector3(-2.5, y, dz))
	_room(names[3], 2.5, 18, zm, zf, k, "e", Vector3(2.5, y, dz))
	_room(names[4], 2.5, 18, -21, zm, k, "n", Vector3(4.7, y, -21))
	_room(names[5], 18, 30, -21, zf, k, "n", Vector3(19.5, y, -21))
	var r := rooms.slice(-6)
	for i: int in [0, 1, 4, 5]:
		_plate(r[i]["name"], (r[i]["door"] as Vector3) + Vector3(0, DOOR_H + 0.22, -T / 2), Vector3(0, 0, -1))
	for i: int in [2, 3]:
		var s := -1.0 if i == 2 else 1.0
		_plate(r[i]["name"], (r[i]["door"] as Vector3) + Vector3(-s * T / 2, DOOR_H + 0.22, 0), Vector3(-s, 0, 0))
	# Windows: front, short sides, the end of the corridor.
	var zi := zf - T / 2
	for x: float in [-27.0, -23.0, -19.0, -13.2, -9.2, -5.2, 5.4, 10.2, 15.0, 21.0, 24.0, 27.0]:
		_pane(Vector3(x, y + 1.95, zi), Vector3(0, 0, -1), 2.2, 1.4)
	for s: float in [-1.0, 1.0]:
		for z: float in [-6.8, -12.0, -17.0]:
			_pane(Vector3(s * (30 - T / 2), y + 1.95, z), Vector3(-s, 0, 0), 2.4, 1.4)
	if k > 0:
		_pane(Vector3(0, y + 1.95, zi), Vector3(0, 0, -1), 3.4, 1.5)
		for s: float in [-1.0, 1.0]:      # boards with pictures of the pupils
			for z: float in [-10.5, -14.5, -18.3]:
				var p := Vector3(s * (2.5 - T / 2 - 0.02), y + 1.7, z)
				n.block("wood2", Vector3(0.04, 1.1, 2.0), p)
				for i in 6:
					n.block(["sun", "mint", "lilac", "red", "white", "blue"][(i + int(-z) + k) % 6], Vector3(0.05, 0.36, 0.44), p + Vector3(0, 0.24 - 0.48 * (i / 3), -0.62 + 0.62 * (i % 3)))


func _right_wing(k: int) -> void:
	var y := k * H
	var h := H - SLAB
	var doors: Array = []
	var names: Array = NAMES.get("%db" % k, ["", "", "", "", ""])
	if k == 0:
		_tiles(21, 30, -64, -24, 0.03)
		_tiles(18, 30, -24, -21, 0.03)
		g.quad("tile2", Vector3(18, 0.05, -24), Vector3(21, 0.05, -24), Vector3(21, 0.05, -64), Vector3(18, 0.05, -64))
	else:
		slab(21, 30, -64, -24, y)
		slab(18, 21.4, -24, -21, y)
	for i in 5:
		var z1 := -24.0 - i * 8.0
		var c := z1 - 1.5
		doors.append([c, DOOR, DOOR_H])
		_leaf33("z", 21, c, y, 1.0)
		if i > 0:
			wall("x", z1, 21, 30, y, h, [], "in", "in")
		_room(names[i], 21, 30, z1 - 8.0, z1, k, "n", Vector3(21, y, c))
		_plate(rooms[-1]["name"], Vector3(21 - T / 2, y + DOOR_H + 0.22, c), Vector3(-1, 0, 0))
		for z: float in [z1 - 2.6, z1 - 5.6]:
			_pane(Vector3(30 - T / 2, y + 1.95, z), Vector3(-1, 0, 0), 2.2, 1.4)
		g.block("glass", Vector3(0.06, 1.2, 2.6), Vector3(21 - T / 2 - 0.02, y + 1.8, z1 - 5.0))
		_pane(Vector3(21 + T / 2, y + 1.8, z1 - 5.0), Vector3(1, 0, 0), 2.6, 1.2)
	wall("z", 21, -64, -24, y, h, doors, "in", "*white")
	wall("x", -24, 21, 30, y, h, [], "in", "in")
	wall("x", -64, 21, 30, y, h, [], "in", "*white")
	wall("z", 30, -64, -24, y, h, [], "*white", "in")


func _left_wing(k: int) -> void:
	var y := k * H
	var h := H - SLAB
	var names: Array = NAMES.get("%dc" % k, ["", "", "", ""])
	var doors: Array = []
	if k == 0:
		_tiles(-30, -19, -66, -21, 0.03)
		g.quad("tile2", Vector3(-19, 0.05, -21), Vector3(-16, 0.05, -21), Vector3(-16, 0.05, -66), Vector3(-19, 0.05, -66))
	else:
		slab(-30, -16, -64, -24, y)
		slab(-19.4, -16, -24, -21, y)
	for i in 4:
		var z1 := -24.0 - i * 10.0
		var c := z1 - 1.5
		doors.append([c, DOOR, DOOR_H])
		_leaf33("z", -19, c, y, -1.0)
		if i > 0:
			wall("x", z1, -30, -19, y, h, [], "in", "in")
		_room(names[i], -30, -19, z1 - 10.0, z1, k, "n", Vector3(-19, y, c))
		_plate(rooms[-1]["name"], Vector3(-19 + T / 2, y + DOOR_H + 0.22, c), Vector3(1, 0, 0))
		for z: float in [z1 - 2.6, z1 - 7.0]:
			_pane(Vector3(-30 + T / 2, y + 1.95, z), Vector3(1, 0, 0), 3.0, 1.4)
	wall("z", -19, -64, -24, y, h, doors, "in" if k > 0 else "*white", "in")
	wall("z", -30, -64, -24, y, h, [], "in", "*white")
	wall("x", -24, -30, -19, y, h, [], "in", "in")
	if k == 0:
		wall("x", -64, -30, -19, y, h, [], "in", "*cream")
	else:
		wall("x", -64, -30, -16, y, h, [], "in", "*white")
		wall("z", -16, -64, -24, y, h, [], "*white", "in")
		wall("z", -30, -66, -64, y, h, [], "", "*white")
		for z: float in [-33.0, -43.0, -53.0]:      # the corridor without windows: framed colours
			var p := Vector3(-16 - T / 2 - 0.02, y + 1.75, z)
			n.block("wood2", Vector3(0.04, 1.2, 2.6), p)
			n.block(["sun", "mint", "lilac"][int(-z / 10) % 3], Vector3(0.06, 1.04, 2.44), p)
			n.block("band", Vector3(0.07, 0.3, 1.6), p + Vector3(0, 0.1, 0))
		for z: float in [-28.0, -38.0, -48.0, -58.0]:
			n.block("tube", Vector3(0.12, 0.05, 1.3), Vector3(-17.5, y + h - 0.05, z))


## Everything over the last storey, and the terrace in front of it.
func _roofs() -> void:
	n = g
	slab(-30, 30, -21, -3.5, TOP, true)
	slab(18, 30, -24, -21, TOP, true)
	slab(-30, -16, -24, -21, TOP, true)
	slab(21, 30, -64, -24, TOP, true)
	slab(-30, -16, -66, -24, TOP, true)
	slab(-30, 30, -3.5, 0, H * 3, true)
	slab(-30, -16, -66, -64, H, true)
	g.block("white", Vector3(14, TOP - H, 0.1), Vector3(-23, (TOP + H) / 2, -65.95))
	g.block("white", Vector3(0.1, TOP - H, 2.0), Vector3(-16.05, (TOP + H) / 2, -65))


## The open galleries round the quad: here one can walk on them.
func _gallery(t: Transform3D, long: float, arches: bool, flowers: bool, gap := 0.0) -> void:
	g.frame = t
	d.frame = t
	var bays := roundi(long / 4.2)
	var w := long / bays
	for y in 4:
		var y0 := y * H
		if y > 0:
			var a := t * Vector3(-long / 2, y0 - SLAB, 0)
			var b := t * Vector3(long / 2, y0, 3.0)
			home.solid((b - a).abs(), (a + b) / 2)
			g.block("white", Vector3(long, SLAB - 0.01, 3.0), Vector3(0, y0 - SLAB / 2, 1.5))
			g.quad("tile2", Vector3(-long / 2, y0 + 0.004, 3.0), Vector3(long / 2, y0 + 0.004, 3.0), Vector3(long / 2, y0 + 0.004, 0), Vector3(-long / 2, y0 + 0.004, 0))
			g.block("band", Vector3(long, 0.62, 0.2), Vector3(0, y0 + 0.1, 2.98))
			g.block("rail", Vector3(long, 0.07, 0.07), Vector3(0, y0 + 1.12, 2.95))
			rail(t * Vector3(-long / 2, y0, 2.92), t * Vector3(long / 2, y0, 2.92), false)
		for i in bays:
			var x := -long / 2 + (i + 0.5) * w
			if y > 0:
				for k in 2:
					var a := Vector3(x - w / 2 + k * w / 2 + 0.1, y0 + 0.42, 2.95)
					d.bar("rail", a, a + Vector3(w / 2 - 0.1, 0.68, 0), 0.04)
					d.bar("rail", a + Vector3(0, 0.68, 0), a + Vector3(w / 2 - 0.1, 0, 0), 0.04)
				for k in 3:
					var p := Vector3(x + (k - 1) * w * 0.27, y0 + 1.16, 2.96)
					if (i + k + y) % 5 == 0:
						continue
					d.post("pot" if (i + k) % 4 else "sun", 0.1, 0.18, p, 6)
					_bush(p + Vector3.UP * 0.36, Vector3(0.5, 0.42, 0.36), 7, 0.08)
			elif arches:
				for k in 8:
					var a0 := PI * k / 8.0
					var a1 := PI * (k + 1) / 8.0
					var r := w / 2 - 0.3
					var u := Vector3(x - cos(a0) * r, 2.0 + sin(a0) * 1.2, 3.0)
					var v := Vector3(x - cos(a1) * r, 2.0 + sin(a1) * 1.2, 3.0)
					g.quad("stone", u, v, Vector3(v.x, H - 0.2, 3.0), Vector3(u.x, H - 0.2, 3.0), true)
	for i in bays + 1:
		var x := clampf(-long / 2 + i * w, -long / 2 + 0.2, long / 2 - 0.2)
		if absf(x) < gap / 2:
			continue
		g.block("white", Vector3(0.42, TOP, 0.42), Vector3(x, TOP / 2, 2.8))
		for k in 4:
			var p := t * Vector3(x, k * H + H / 2 - 0.15, 2.8)
			home.solid(Vector3(0.45, H - 0.3, 0.45), p)
	g.block("white", Vector3(long, 0.3, 3.3), Vector3(0, TOP - 0.05, 1.6))
	var a := t * Vector3(-long / 2, TOP - 0.3, 0)
	var b := t * Vector3(long / 2, TOP + 0.1, 3.2)
	home.solid((b - a).abs(), (a + b) / 2)
	_edge(Vector3(-long / 2, TOP, 3.05), Vector3(long / 2, TOP, 3.05), Vector3.BACK)
	if flowers:
		for i in int(long / 1.1):
			_bush(Vector3(-long / 2 + 0.6 + i * 1.1, H * 2 + 0.5, 3.22), Vector3(1.2, 1.0, 0.4), 22, 0.45 if i % 4 else 0.1)
		for i in 6:
			var x := (4.6 + (i / 2) * 5.0) * (1.0 if i % 2 else -1.0)
			if absf(x) > long / 2 - 0.8:
				continue
			g.block("stone", Vector3(1.2, 0.8, 1.2), Vector3(x, 0.4, 4.3))
			home.solid((t.basis * Vector3(1.2, 1.6, 1.2)).abs(), t * Vector3(x, 0.8, 4.3))
			_bush(Vector3(x, 1.7, 4.3), Vector3(2.0, 1.4, 1.5), 60, 0.03, g)
		g.block("blue", Vector3(3.4, 0.5, 0.1), Vector3(0, H * 2 - 0.35, 3.12))
	g.frame = f
	d.frame = f


## Two flights beside each other on every storey, from x = xs to the landing xl..xe, between z = -21 and -24.
func _stairs(xs: float, way: float, xl: float, xe: float, _name: String) -> void:
	var run := absf(xl - xs)
	for k in 3:
		for lane in 2:
			var z := -21.8 if lane == 0 else -23.2
			var a := Vector3(xs, k * H, z) if lane == 0 else Vector3(xl, k * H + H / 2, z)
			var b := Vector3(xl, k * H + H / 2, z) if lane == 0 else Vector3(xs, (k + 1) * H, z)
			var dir := signf(b.x - a.x)
			for i in 10:
				g.block("stone", Vector3(run / 10, 0.34, 1.36), Vector3(a.x + dir * run * (i + 0.5) / 10, a.y + H / 2 * (i + 1) / 10.0 - 0.17, z))
			var p := PackedVector3Array()
			for s: float in [-0.7, 0.7]:
				for e: Vector3 in [a, b, a + Vector3.DOWN * 0.3, b + Vector3.DOWN * 0.3]:
					p.append(e + Vector3(0, 0, s))
			home.solid_points(p)
			g.bar("rail", a + Vector3(0, 0.95, -0.68 if lane == 0 else 0.68), b + Vector3(0, 0.95, -0.68 if lane == 0 else 0.68), 0.06)
			for i in 6:
				var q := a.lerp(b, i / 5.0) + Vector3(0, 0, -0.68 if lane == 0 else 0.68)
				g.bar("rail", q, q + Vector3.UP * 0.95, 0.035)
		var m := Vector3((xl + xe) / 2, k * H + H / 2 - 0.12, -22.5)
		g.block("stone", Vector3(absf(xe - xl), 0.24, 2.8), m)
		home.solid(Vector3(absf(xe - xl), 0.24, 2.8), m)
		home.fence(Vector3(run, H, 0.08), Vector3((xs + xl) / 2, k * H + H / 2 + 0.2, -22.5), 0.0)
	rail(Vector3(xs, H * 3, -21.1), Vector3(xs, H * 3, -22.5))
	home.fence(Vector3(run, H, 0.08), Vector3((xs + xl) / 2, H * 3.5, -22.5), 0.0)
	g.bar("rail", Vector3(xs, H * 3 + 1.12, -22.5), Vector3(xl, H * 3 + 1.12, -22.5), 0.06)
	home.solid(Vector3(3.6, 1.5, 2.8), Vector3(xl + way * 1.4, 0.75, -22.5))      # (no crawling under the first landing)
	g.block("white", Vector3(3.6, 1.55, 2.8), Vector3(xl + way * 1.4, 0.77, -22.5))


# --- the auditorium ---------------------------------------------------------------------------------------------------------------------

func _auditorium() -> void:
	var top := 11.5
	wall("z", -19, -84, -66, 0, 17.0, [[-75.0, 3.6, 3.0]], "*white", "in")
	wall("z", -55, -84, -66, 0, 17.0, [], "in", "*white")
	wall("x", -66, -55, -19, 0, 17.0, [], "*white", "in")
	wall("x", -84, -55, -19, 0, 17.0, [], "in", "*white")
	_tiles(-55, -19, -84, -66, 0.03)
	g.quad("pave", Vector3(-19, 0.04, -66), Vector3(-16, 0.04, -66), Vector3(-16, 0.04, -86), Vector3(-19, 0.04, -86))
	_ceiling(-55, -19, -84, -66, top)
	for i in 7:      # beams with lamps
		var x := -22.5 - i * 4.6
		n.block("wood2", Vector3(0.3, 0.45, 18), Vector3(x, top - 0.22, -75))
		for z: float in [-80.0, -75.0, -70.0]:
			n.block("tube", Vector3(0.12, 0.06, 1.5), Vector3(x + 2.3, top - 0.1, z))
	for i in 6:
		for s: float in [0.0, 1.0]:
			_pane(Vector3(-24.0 - i * 4.4, 7.6, -66.0 - T / 2 if s == 0.0 else -84.0 + T / 2), Vector3(0, 0, -1 if s == 0.0 else 1), 2.4, 2.2)
	# The stage: boards, steps at both sides, curtains, a plain cloth behind.
	n.block("wood", Vector3(7.0, 1.1, 17.6), Vector3(-51.4, 0.55, -75))
	home.solid(Vector3(7.0, 1.1, 17.6), Vector3(-51.4, 0.55, -75))
	for s: float in [-1.0, 1.0]:
		var z := -75 + s * 7.6
		for i in 5:
			n.block("wood2", Vector3(0.36, 0.22 * (i + 1), 1.8), Vector3(-46.1 - i * 0.36, 0.11 * (i + 1), z))
		var p := PackedVector3Array()
		for q: Vector3 in [Vector3(-45.9, 0, 0), Vector3(-47.9, 1.1, 0), Vector3(-47.9, 0, 0)]:
			p.append(q + Vector3(0, 0, z - 0.9))
			p.append(q + Vector3(0, 0, z + 0.9))
		home.solid_points(p)
		for i in 9:
			n.block("curtain", Vector3(0.3, 6.6, 0.32), Vector3(-48.6 + 0.12 * (i % 2), 4.4, -75 + s * (6.0 + i * 0.33)))
	n.block("curtain", Vector3(0.35, 1.3, 17.6), Vector3(-48.4, 8.2, -75))
	n.block("mint", Vector3(0.06, 6.4, 15.0), Vector3(-54.7, 4.4, -75))
	n.block("wood2", Vector3(0.5, 1.15, 0.7), Vector3(-49.6, 1.67, -77.6))      # the lectern
	n.block("wood", Vector3(0.6, 0.06, 0.8), Vector3(-49.6, 2.27, -77.6))
	home.solid(Vector3(0.55, 1.5, 0.75), Vector3(-49.6, 1.85, -77.6))
	for z: float in [-68.5, -71.5, -78.5, -81.5]:
		n.post("pot", 0.2, 0.36, Vector3(-48.4, 1.1, z), 9)
		var was := d
		d = n
		_bush(Vector3(-48.4, 1.8, z), Vector3(0.8, 0.8, 0.8), 22, 0.2)
		d = was
	# The balcony over the door and its stairs along the southern wall.
	home.solid(Vector3(8, SLAB, 17.8), Vector3(-23.1, 4.05, -75))
	n.block("cream", Vector3(8, SLAB, 17.8), Vector3(-23.1, 4.05, -75))
	_tiles(-27, -19.1, -83.9, -66.1, 4.2)
	var old := g
	g = n
	rail(Vector3(-27, 4.2, -66.2), Vector3(-27, 4.2, -82.3))
	g = old
	for i in 14:
		n.block("wood", Vector3(0.44, 0.3, 1.5), Vector3(-32.96 + i * 0.44, 0.15 + i * 0.3, -83.1))
	var r := PackedVector3Array()
	for q: Vector3 in [Vector3(-33.2, 0, 0), Vector3(-27.0, 4.2, 0), Vector3(-27.0, 3.9, 0), Vector3(-32.7, 0, 0)]:
		r.append(q + Vector3(0, 0, -83.9))
		r.append(q + Vector3(0, 0, -82.35))
	home.solid_points(r)
	home.fence(Vector3(5.4, 5.4, 0.1), Vector3(-29.7, 2.7, -82.3), 0.0)
	home.solid(Vector3(3.0, 2.0, 1.5), Vector3(-28.4, 1.0, -83.1))
	for z: float in [-69.0, -81.0]:
		n.block("cream", Vector3(0.4, 3.9, 0.4), Vector3(-26.6, 1.95, z))
		home.solid(Vector3(0.4, 3.9, 0.4), Vector3(-26.6, 1.95, z))
	for q: Array in [["AUDITORIUM", Vector3(-19 + T / 2, 3.35, -75), Vector3(1, 0, 0)]]:
		_plate(q[0], q[1], q[2])


# --- round it ----------------------------------------------------------------------------------------------------------------------------

func _ground() -> void:
	home.solid(Vector3(320, 1, 320), Vector3(-30, -0.5, -35))
	var y := 0.0
	g.quad("earth", Vector3(-98.5, y, 16), Vector3(36.5, y, 16), Vector3(36.5, y, -86.5), Vector3(-98.5, y, -86.5))
	g.quad("grass", Vector3(-97, 0.008, -8), Vector3(-37, 0.008, -8), Vector3(-37, 0.008, -62), Vector3(-97, 0.008, -62))
	g.quad("pave", Vector3(-29, 0.012, 13), Vector3(30, 0.012, 13), Vector3(30, 0.012, 0), Vector3(-29, 0.012, 0))
	g.quad("tile2", Vector3(-16, 0.05, -21), Vector3(18, 0.05, -21), Vector3(18, 0.05, -24), Vector3(-16, 0.05, -24))
	# The street and the houses behind the wall: only to look at.
	g.quad("earth", Vector3(-200, -0.02, 90), Vector3(150, -0.02, 90), Vector3(150, -0.02, -190), Vector3(-200, -0.02, -190))
	g.quad("tar", Vector3(-160, 0.0, 28), Vector3(100, 0.0, 28), Vector3(100, 0.0, 18.5), Vector3(-160, 0.0, 18.5))
	var paints_ := ["plaster", "plaster2", "plaster3", "white", "plaster"]
	for side: Array in [[Vector3(-105, 0, 38), Vector3(1, 0, 0), 11, 0.0], [Vector3(50, 0, 10), Vector3(0, 0, -1), 8, PI / 2], [Vector3(-112, 0, 10), Vector3(0, 0, -1), 8, -PI / 2], [Vector3(-105, 0, -103), Vector3(1, 0, 0), 11, PI]]:
		for i: int in side[2]:
			var h := 7.0 + 3.2 * _rng.randi_range(0, 4)
			var w := _rng.randf_range(9.5, 13.0)
			var p: Vector3 = side[0] + side[1] * (i * 13.6 + 6.0)
			g.block(paints_[(i * 3 + int(h)) % 5], Vector3(w, h, 12), p + Vector3.UP * h / 2, side[3])
			var look := Basis(Vector3.UP, side[3]) * Vector3(0, 0, -1)
			for l in int(h / 3.2):
				for c in 3:
					g.block("glass", Vector3(1.6, 1.4, 0.1), p + look * 6.0 + Vector3.UP * (1.9 + l * 3.2) + Basis(Vector3.UP, side[3]) * Vector3((c - 1) * w * 0.3, 0, 0), side[3])
	home.fence(Vector3(14, 9, 0.5), Vector3(0, 4.5, 21.0), 0.0)
	home.fence(Vector3(0.5, 9, 6), Vector3(-7, 4.5, 18.5), 0.0)
	home.fence(Vector3(0.5, 9, 6), Vector3(7, 4.5, 18.5), 0.0)
	rail(Vector3(-33.55, H, -2), Vector3(-33.55, H, -13.4))
	rail(Vector3(-33.55, H, -20.6), Vector3(-33.55, H, -64))
	rail(Vector3(-30.2, H, -64), Vector3(-33.55, H, -64))
	rail(Vector3(-33.55, H, -2.1), Vector3(-30.2, H, -2.1))

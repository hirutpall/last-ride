class_name D22Fort
extends Node3D
## Draft 22: the interrogation building in the middle of the palace (house D22Fort.HOUSE, before that the
## durbar hall). Ground floor: a pillared hall, every door guarded (`posts`). The floor above has no
## window and no stairs from below: only the door on its roof leads there. On the roof lies the pool
## (D22Lake). The door opens when the sniper is dead: open(). Behind it, a few steps down: the next part.
## Numbers: [d22_fort].

const HOUSE := 5
const TOP := 3 * D22Plan.STORY          # its roof, 13.2 m
const ROOM := Rect2(14.0, -5.0, 7.0, 6.0) # the little house over the stairs, its door to the west
const DOOR_Z := -2.0
const DEEP := 2.6                       # so far the steps go down for now
const WALL := 0.5

var open_ := false
var _door: Node3D
var _body: StaticBody3D
var _lamp: MeshInstance3D


static func _f(key: String) -> float:
	return float(Config.value("d22_fort", key))


## Where he stands before the door.
static func before_door() -> Vector3:
	return Vector3(ROOM.position.x - 1.3, TOP, DOOR_Z)


static func inside(p: Vector3) -> bool:
	return ROOM.has_point(Vector2(p.x, p.z)) and p.y > TOP - DEEP - 1.0 and p.y < TOP + 2.5


## The men outside at the doors: [place, looks towards], two and two together.
static func posts() -> Array:
	var out: Array = []
	for d: Array in D22Plan.DOORS:
		if d[0] != HOUSE:
			continue
		var e := D22Plan.on_side(HOUSE, d[1], d[2])
		var side := (e[1] as Vector3).cross(Vector3.UP)
		for q: float in [-1.0, 1.0]:
			out.append([e[0] + e[1] * 1.5 + side * q * (float(d[4]) / 2 + 0.5), e[1]])
	var r := D22Plan.rect(HOUSE)
	for p: Array in [[Vector3(r.end.x - 6.0, 0, r.position.y - 1.6), Vector3(0, 0, -1)], [Vector3(r.end.x - 7.4, 0, r.position.y - 1.6), Vector3(0, 0, -1)], [Vector3(r.end.x + 1.6, 0, r.end.y + 1.4), Vector3(1, 0, 1).normalized()]]:
		out.append(p)
	return out


## The upper floors and the roof; the ground floor is an ordinary hall (D22Palace._storey).
static func build(p: D22Palace) -> D22Fort:
	var H := D22Plan.STORY
	var r := D22Plan.rect(HOUSE)
	var x0 := r.position.x
	var x1 := r.end.x
	var z0 := r.position.y
	var z1 := r.end.y
	p._box("floor%d" % HOUSE, Vector3(x0, H - 0.3, z0), Vector3(x1, H, z1), "in")
	for w: Array in [[Vector3(x0, H, z0), Vector3(x1, TOP, z0 + WALL)], [Vector3(x0, H, z1 - WALL), Vector3(x1, TOP, z1)], [Vector3(x0, H, z0 + WALL), Vector3(x0 + WALL, TOP, z1 - WALL)], [Vector3(x1 - WALL, H, z0 + WALL), Vector3(x1, TOP, z1 - WALL)]]:
		p._box("outer%d" % HOUSE, w[0], w[1], "out")
	for l in [1, 2]:
		p.drawn[l]["walls"].append([r, true] if l == 1 else [Rect2(), true])
	# Outside: bands, buttresses, and where the windows were only bricks behind iron bars.
	for y: float in [H + 0.1, 2 * H, TOP - 0.35]:
		p._box("trim", Vector3(x0 - 0.12, y - 0.12, z0 - 0.12), Vector3(x1 + 0.12, y + 0.12, z1 + 0.12), "out", false)
	for side: String in ["N", "S", "W", "E"]:
		var way := "x" if side in ["N", "S"] else "z"
		var from := x0 if way == "x" else z0
		var long := r.size.x if way == "x" else r.size.y
		var at: float = {"N": z0, "S": z1, "W": x0, "E": x1}[side]
		var o := -1.0 if side in ["N", "W"] else 1.0
		var n := int(long / 6.0)
		for i in n + 1:
			var u := from + long * i / n
			p._box("stone", D22Palace._p(way, u - 0.35, at - 0.05 * o, 0.0), D22Palace._p(way, u + 0.35, at + 0.28 * o, TOP - 0.3), "out", false)
			if i == n:
				continue
			var c := u + long / n / 2
			for y: float in [H + 1.2, 2 * H + 1.0]:
				p._box("trim", D22Palace._p(way, c - 0.95, at, y - 0.12), D22Palace._p(way, c + 0.95, at + 0.07 * o, y + 2.0), "out", false)
				p._box("rust", D22Palace._p(way, c - 0.8, at, y), D22Palace._p(way, c + 0.8, at + 0.09 * o, y + 1.88), "out", false)
				for k in 4:
					p._box("iron", D22Palace._p(way, c - 0.62 + k * 0.4, at + 0.08 * o, y), D22Palace._p(way, c - 0.57 + k * 0.4, at + 0.15 * o, y + 1.88), "out", false)
	# The roof: tiles round the garden with the pool, a wall at the rim, the little house of the stairs.
	var hole := D22Lake.HOLE if D22Lake.on_() else Rect2()
	var down := Rect2(ROOM.position.x + 1.6, ROOM.position.y + 1.6, ROOM.size.x - 2.0, ROOM.size.y - 3.2)
	_roof(p, r, [hole, down] if hole.has_area() else [down])
	p.drawn[2]["floors"].append(r)
	for w: Array in [["x", z0 + 0.15, x0, x1], ["x", z1 - 0.15, x0, x1], ["z", x0 + 0.15, z0, z1], ["z", x1 - 0.15, z0, z1]]:
		p._box("trim", D22Palace._p(w[0], w[2], w[1] - 0.15, TOP), D22Palace._p(w[0], w[3], w[1] + 0.15, TOP + 1.0), "out")
	for q: Vector2 in [Vector2(x0 + 0.5, z0 + 0.5), Vector2(x1 - 0.5, z0 + 0.5), Vector2(x0 + 0.5, z1 - 0.5), Vector2(x1 - 0.5, z1 - 0.5)]:
		p._out.cyl("iron", 0.05, 2.6, Vector3(q.x, TOP + 1.3, q.y), "y", 6)
		p._out.ball("red", 0.13, Vector3(q.x, TOP + 2.7, q.y), 8)
	for q: Vector2 in [Vector2(-15, -14), Vector2(-15, 10), Vector2(12.6, -8), Vector2(12.6, 6)]:
		p._lamp(Vector3(q.x, TOP + 3.0, q.y), 3.0, 3, false, true)
	for e: Array in Config.value("d22_fort", "pool_lamps"):  # round the pool, low and close together
		p._lamp(Vector3(e[0], TOP + float(e[2]), e[1]), float(e[3]), 3, false, true)
	for c: Array in [[-19, -6, 2, "z"], [-18, 7, 3, "x"], [16, 11, 3, "x"], [18, -14, 2, "z"], [-4, -17.5, 2, "x"], [3, 14, 2, "x"]]:
		p._crates(Vector3(c[0], TOP, c[1]), c[2], 1.1, c[3], "out")
	_stairs(p, down)
	var f := D22Fort.new()
	f.name = "Fort"
	p.add_child(f)
	f._make_door(p)
	if _f("pool_light") > 0.0:
		var o := OmniLight3D.new()
		o.position = Vector3(0, TOP + 2.8, -2)
		o.omni_range = 17.0
		o.omni_attenuation = 0.8
		o.light_color = Config.value("d22_fort", "pool_color")
		o.light_energy = _f("pool_light")
		o.shadow_enabled = false
		f.add_child(o)
	return f


static func _roof(p: D22Palace, r: Rect2, holes: Array) -> void:
	var xs := [r.position.x, r.end.x]
	var zs := [r.position.y, r.end.y]
	for h: Rect2 in holes:
		xs.append_array([h.position.x, h.end.x])
		zs.append_array([h.position.y, h.end.y])
	xs.sort()
	zs.sort()
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			var c := Vector2((xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2)
			if xs[i + 1] - xs[i] > 0.01 and zs[j + 1] - zs[j] > 0.01 and not holes.any(func(h: Rect2) -> bool: return h.has_point(c)):
				p._box("pave", Vector3(xs[i], TOP - 0.3, zs[j]), Vector3(xs[i + 1], TOP, zs[j + 1]), "out")


static func _stairs(p: D22Palace, down: Rect2) -> void:
	var o := "outer%d" % HOUSE
	var r := ROOM
	var y1 := TOP + 2.9
	p._box(o, Vector3(r.position.x, TOP, r.position.y), Vector3(r.end.x, y1, r.position.y + 0.3), "out")
	p._box(o, Vector3(r.position.x, TOP, r.end.y - 0.3), Vector3(r.end.x, y1, r.end.y), "out")
	p._box(o, Vector3(r.end.x - 0.3, TOP, r.position.y + 0.3), Vector3(r.end.x, y1, r.end.y - 0.3), "out")
	p._box(o, Vector3(r.position.x, TOP, r.position.y + 0.3), Vector3(r.position.x + 0.3, y1, DOOR_Z - 0.9), "out")
	p._box(o, Vector3(r.position.x, TOP, DOOR_Z + 0.9), Vector3(r.position.x + 0.3, y1, r.end.y - 0.3), "out")
	p._box(o, Vector3(r.position.x, TOP + 2.35, DOOR_Z - 0.9), Vector3(r.position.x + 0.3, y1, DOOR_Z + 0.9), "out")
	p._box("tile", Vector3(r.position.x - 0.3, y1, r.position.y - 0.3), Vector3(r.end.x + 0.3, y1 + 0.16, r.end.y + 0.3), "out")
	for q: float in [-1.0, 1.0]:
		p._box("trim", Vector3(r.position.x - 0.1, TOP, DOOR_Z + q * 0.98 - 0.09), Vector3(r.position.x + 0.36, TOP + 2.45, DOOR_Z + q * 0.98 + 0.09), "out", false)
	# The steps, the walls beside them, and at the bottom the iron door of the floor below.
	var n := 13
	for k in n:
		var a := down.position.x + (down.size.x - 1.2) * k / n
		var b := down.position.x + (down.size.x - 1.2) * (k + 1) / n
		var y := TOP - DEEP * (k + 1) / n
		p._box("stone", Vector3(a, y - 0.3, down.position.y), Vector3(b, y, down.end.y), "out")
	p._box("stone", Vector3(down.end.x - 1.2, TOP - DEEP - 0.3, down.position.y), Vector3(down.end.x, TOP - DEEP, down.end.y), "out")
	for z: float in [down.position.y - 0.15, down.end.y]:
		p._box(o, Vector3(down.position.x, TOP - DEEP - 0.3, z), Vector3(down.end.x, TOP - 0.3, z + 0.15), "out")
	p._box("iron", Vector3(down.end.x, TOP - DEEP - 0.3, down.position.y - 0.15), Vector3(down.end.x + 0.15, TOP - 0.3, down.end.y + 0.15), "out")
	p.lamps.append({"at": Vector3(down.end.x - 0.8, TOP + 2.3, DOOR_Z), "r": 2.0, "level": 3, "color": Color(1.0, 0.3, 0.2), "on": true, "post": true, "house": HOUSE})
	p._out.ball("red", 0.08, Vector3(down.end.x - 0.8, TOP + 2.4, DOOR_Z), 6)


func _make_door(p: D22Palace) -> void:
	_door = Node3D.new()
	_door.position = Vector3(ROOM.position.x + 0.15, TOP, DOOR_Z - 0.9)
	add_child(_door)
	var s := D18Shapes.new()
	s.box("iron", Vector3(0.1, 2.33, 1.78), Vector3(0, 1.17, 0.9))
	for y: float in [0.35, 1.17, 2.0]:
		s.box("rust", Vector3(0.14, 0.12, 1.7), Vector3(0, y, 0.9))
	s.cyl("rust", 0.16, 0.18, Vector3(-0.06, 1.17, 1.45), "x", 12)
	var m := MeshInstance3D.new()
	m.mesh = s.mesh(p._mats)
	_door.add_child(m)
	_body = StaticBody3D.new()
	_body.collision_layer = D22Palace.LAYER
	_body.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.14, 2.35, 1.8)
	c.shape = b
	c.position = Vector3(0, 1.17, 0.9)
	_body.add_child(c)
	_door.add_child(_body)
	_lamp = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.12
	ball.height = 0.24
	_lamp.mesh = ball
	_lamp.position = Vector3(ROOM.position.x - 0.12, TOP + 2.62, DOOR_Z)
	add_child(_lamp)
	_light(Color(1.0, 0.1, 0.06))


func _light(c: Color) -> void:
	_lamp.material_override = D18Shapes.material(c, 0.5, 0.0, 5.0)


## Unlocked: it swings open inwards, its lamp turns green.
func open(at_once := false) -> void:
	if open_:
		return
	open_ = true
	_light(Color(0.15, 1.0, 0.3))
	print("[D22Fort] the door on the roof is open (d22_fort.gd open)")
	if at_once:
		_door.rotation.y = deg_to_rad(80.0)
		return
	AudioCues.play("spark_zap", 0.6)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", deg_to_rad(80.0), 1.6)

class_name D21Place
extends Node3D
## Draft 21: the hangar: walls, containers, crates, the cage, the big door, the lorry, lamps.
## No physics: everything solid is a box in `solids` ([x, z, half width, half depth, height]);
## who walks asks push_out(), who looks asks sees() and reach(), who needs a way asks way().
## x runs to the right along the hangar, z towards the camera; the floor is y = 0.

const HALF := Vector2(18.0, 13.0)
const HEIGHT := 7.5
## The big door in the right wall, the switch beside it, the lorry before it.
const DOOR_Z := 9.0
const DOOR_WIDE := 2.7
const SWITCH := Vector3(17.2, 0, 4.4)
const LORRY := Vector3(10.2, 0, 9.0)
const CAGE := Rect2(-17.6, -12.6, 5.4, 4.4)
const CAGE_DOOR := Vector3(-12.2, 0, -10.4)
const CHAIR := Vector3(-14.4, 0, 8.4)
## [x, z, half width, half depth, height, what]
const THINGS := [
	[-6.6, 10.6, 3.0, 1.2, 2.6, "blue"], [-8.4, 2.6, 3.0, 1.2, 2.6, "red"], [1.4, 6.2, 1.2, 3.0, 2.6, "green"], [-1.6, -1.6, 3.0, 1.2, 2.6, "blue"], [-1.6, -1.6, 3.0, 1.2, 2.6, "top"],
	[7.6, 0.4, 3.0, 1.2, 2.6, "red"], [4.6, -8.6, 1.2, 3.0, 2.6, "green"], [-8.0, -6.8, 1.2, 3.0, 2.6, "blue"],
	[-13.6, -2.4, 1.0, 0.8, 1.15, "crates"], [-2.8, 6.0, 0.9, 0.9, 1.15, "crates"], [-3.0, -8.6, 1.4, 0.9, 1.15, "crates"], [12.2, -5.0, 0.9, 1.4, 1.15, "crates"], [5.6, 5.2, 1.0, 0.8, 1.15, "crates"],
	[13.6, 3.0, 1.2, 0.7, 1.15, "crates"], [-12.4, 5.2, 0.7, 0.7, 1.15, "drums"], [-13.2, 10.9, 0.9, 0.6, 1.15, "crates"], [10.0, -10.4, 1.7, 0.75, 0.85, "desk"], [16.6, -11.4, 0.8, 1.0, 2.1, "locker"], [0.6, -11.6, 1.6, 0.7, 2.1, "shelf"],
	[10.2, 9.0, 3.6, 1.25, 2.9, "lorry"],
]

var solids: Array = []
var grid := AStarGrid2D.new()
var lorry: Node3D
var _shutter: MeshInstance3D
var _open := 0.0
var _boxes: Array = []  # [MeshInstance3D, AABB]: what may stand between the camera and Player 1
var _ghost: StandardMaterial3D
var _cage_door: Node3D
var shades: MeshInstance3D  # the lamps themselves: only in the filmed scenes (else before the camera)
var _mats := {}


func build() -> void:
	for t: Array in THINGS:
		if t[5] != "top":
			solids.append([t[0], t[1], t[2], t[3], t[4], t[5]])
	var c := CAGE.get_center()
	solids.append([c.x, c.y, CAGE.size.x / 2.0, CAGE.size.y / 2.0, 0.0, "cage"])  # (one sees through it)
	_mats = {
		"floor": _m(Color(0.3, 0.31, 0.33), 0.75), "line": _m(Color(0.62, 0.5, 0.12), 0.8), "wall": _m(Color(0.25, 0.29, 0.33), 0.6, 0.35), "rib": _m(Color(0.17, 0.2, 0.24), 0.6, 0.35),
		"steel": _m(Color(0.34, 0.36, 0.4), 0.45, 0.5), "dark": _m(Color(0.05, 0.05, 0.06), 0.7), "wood": _m(Color(0.42, 0.28, 0.15), 0.85), "wood2": _m(Color(0.33, 0.21, 0.11), 0.85),
		"blue": _m(Color(0.1, 0.24, 0.42), 0.6, 0.3), "red": _m(Color(0.45, 0.12, 0.09), 0.6, 0.3), "green": _m(Color(0.12, 0.32, 0.2), 0.6, 0.3), "drum": _m(Color(0.6, 0.38, 0.05), 0.5, 0.4),
		"lamp": D18Shapes.material(Color(1.0, 0.86, 0.6), 0.5, 0.0, 2.2), "moon": D18Shapes.material(Color(0.35, 0.48, 0.75), 0.4, 0.0, 0.55), "paper": _m(Color(0.75, 0.73, 0.65), 0.9), "go": D18Shapes.material(Color(0.2, 0.9, 0.35), 0.4, 0.0, 1.4), "rope": _m(Color(0.6, 0.48, 0.28), 0.95),
	}
	_ghost = StandardMaterial3D.new()
	_ghost.albedo_color = Color(0.4, 0.5, 0.65, 0.05)
	_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hall()
	for t: Array in THINGS:
		if t[5] != "lorry":
			_thing(t)
	_cage()
	_lorry()
	_lamps()
	_make_grid()


static func _m(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	return D18Shapes.material(c, rough, metal)


func _add(s: D18Shapes, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = s.mesh(_mats)
	m.position = at
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _hall() -> void:
	var s := D18Shapes.new()
	var hx := HALF.x
	var hz := HALF.y
	s.box("floor", Vector3(hx * 2 + 1, 0.2, hz * 2 + 1), Vector3(0, -0.1, 0))
	s.box("floor", Vector3(26, 0.2, 14), Vector3(hx + 13.5, -0.11, DOOR_Z))  # outside the big door
	for x in 7:
		s.box("line", Vector3(0.1, 0.012, hz * 2 - 1), Vector3(-15 + x * 5, 0.004, 0)) if x in [0, 6] else null
	s.box("line", Vector3(hx * 2 - 2, 0.012, 0.1), Vector3(0, 0.004, 4.0))
	s.box("wall", Vector3(hx * 2, HEIGHT, 0.2), Vector3(0, HEIGHT / 2, -hz - 0.1))
	s.box("wall", Vector3(0.2, HEIGHT, hz * 2), Vector3(-hx - 0.1, HEIGHT / 2, 0))
	# The right wall with the hole of the big door.
	var a := DOOR_Z - DOOR_WIDE
	var b := DOOR_Z + DOOR_WIDE
	s.box("wall", Vector3(0.2, HEIGHT, a + hz), Vector3(hx + 0.1, HEIGHT / 2, (a - hz) / 2))
	s.box("wall", Vector3(0.2, HEIGHT, hz - b), Vector3(hx + 0.1, HEIGHT / 2, (b + hz) / 2))
	s.box("wall", Vector3(0.2, HEIGHT - 4.2, DOOR_WIDE * 2), Vector3(hx + 0.1, 4.2 + (HEIGHT - 4.2) / 2, DOOR_Z))
	for i in 13:
		s.box("rib", Vector3(0.16, HEIGHT, 0.16), Vector3(-hx + i * 3.0, HEIGHT / 2, -hz + 0.06))
	for i in 9:
		s.box("rib", Vector3(0.16, HEIGHT, 0.16), Vector3(-hx + 0.06, HEIGHT / 2, -hz + 1 + i * 3.0))
	for i in 5:  # high windows with the night behind
		s.box("moon", Vector3(3.0, 1.0, 0.05), Vector3(-13.5 + i * 6.7, 5.7, -hz + 0.03))
		s.box("dark", Vector3(0.07, 1.0, 0.07), Vector3(-13.5 + i * 6.7, 5.7, -hz + 0.05))
	s.box("dark", Vector3(1.2, 2.2, 0.08), Vector3(14.0, 1.1, -hz + 0.05))  # the small door
	s.box("go", Vector3(0.7, 0.16, 0.05), Vector3(14.0, 2.45, -hz + 0.08))
	s.box("steel", Vector3(0.14, 0.6, 0.45), Vector3(hx - 0.1, 1.35, SWITCH.z))  # the switch
	s.box("go", Vector3(0.05, 0.16, 0.16), Vector3(hx - 0.19, 1.42, SWITCH.z))
	_add(s)
	# The low wall towards the camera (its upper part is left out).
	var f := D18Shapes.new()
	f.box("wall", Vector3(hx * 2, 0.5, 0.2), Vector3(0, 0.25, hz + 0.1))
	_add(f)
	var d := D18Shapes.new()
	for i in 11:
		d.box("steel" if i % 2 == 0 else "rib", Vector3(0.12, 0.385, DOOR_WIDE * 2), Vector3(0, 0.19 + i * 0.385, 0))
	_shutter = _add(d, Vector3(hx + 0.05, 0, DOOR_Z))
	# The chair.
	var c := D18Shapes.new()
	c.box("wood", Vector3(0.46, 0.05, 0.46), Vector3(0, 0.44, 0))
	c.box("wood", Vector3(0.46, 0.5, 0.05), Vector3(0, 0.75, 0.22))
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]:
			c.box("wood2", Vector3(0.05, 0.44, 0.05), Vector3(x, 0.22, z))
	var chair := _add(c, CHAIR + Vector3(-0.12, 0, 0))
	chair.rotation.y = -PI / 2.0


func _thing(t: Array) -> void:
	var s := D18Shapes.new()
	var hw: float = t[2]
	var hd: float = t[3]
	var h: float = t[4]
	match t[5]:
		"blue", "red", "green", "top":
			var skin: String = "green" if t[5] == "top" else t[5]
			var up := 2.6 if t[5] == "top" else 0.0
			s.box(skin, Vector3(hw * 2 - 0.08, h - 0.1, hd * 2 - 0.08), Vector3(0, up + h / 2, 0))
			var along := maxf(hw, hd)
			for i in int(along * 2 / 0.4):  # the waves of the sheet
				var at := -along + 0.3 + i * 0.4
				if hw > hd:
					s.box(skin, Vector3(0.18, h - 0.24, hd * 2), Vector3(at, up + h / 2, 0))
				else:
					s.box(skin, Vector3(hw * 2, h - 0.24, 0.18), Vector3(0, up + h / 2, at))
			for y: float in [0.06, h - 0.06]:
				s.box("dark" if y < 1 else "rib", Vector3(hw * 2 + 0.02, 0.12, hd * 2 + 0.02), Vector3(0, up + y, 0))
		"crates":
			var n := maxi(int(roundf(maxf(hw, hd) / 0.6)), 1)
			for i in n:
				var size := maxf(hw, hd) * 2 / n
				var at := (i - (n - 1) / 2.0) * size
				var w := Vector3(size - 0.05, h - 0.03 * i, hd * 2) if hw >= hd else Vector3(hw * 2, h - 0.03 * i, size - 0.05)
				var p := Vector3(at, w.y / 2, 0) if hw >= hd else Vector3(0, w.y / 2, at)
				s.box("wood", w - Vector3(0.05, 0.05, 0.05), p)
				for y: float in [0.06, w.y / 2, w.y - 0.06]:
					s.box("wood2", Vector3(w.x, 0.09, w.z), Vector3(p.x, y, p.z))
		"drums":
			for p: Vector2 in [Vector2(-0.34, -0.3), Vector2(0.34, -0.26), Vector2(0.0, 0.34)]:
				s.cyl("drum", 0.31, h, Vector3(p.x, h / 2, p.y), "y", 14)
				s.cyl("dark", 0.32, 0.04, Vector3(p.x, h * 0.66, p.y), "y", 14)
		"desk":
			s.box("wood", Vector3(hw * 2, 0.06, hd * 2), Vector3(0, h - 0.03, 0))
			for x: float in [-1.0, 1.0]:
				s.box("steel", Vector3(0.5, h - 0.06, hd * 1.8), Vector3(x * (hw - 0.3), (h - 0.06) / 2, 0))
			s.box("paper", Vector3(0.3, 0.02, 0.42), Vector3(0.2, h + 0.01, 0.1))
			s.box("dark", Vector3(0.55, 0.36, 0.06), Vector3(-0.7, h + 0.24, -0.2))
			s.box("lamp", Vector3(0.24, 0.07, 0.16), Vector3(0.9, h + 0.45, -0.2))
			s.cyl("dark", 0.015, 0.45, Vector3(0.9, h + 0.22, -0.3), "y", 6)
		"locker", "shelf":
			s.box("steel", Vector3(hw * 2, h, hd * 2), Vector3(0, h / 2, 0))
			for y: float in [0.5, 1.05, 1.6]:
				s.box("dark", Vector3(hw * 2 - 0.1, 0.03, hd * 2 + 0.02), Vector3(0, y, 0))
			if t[5] == "shelf":
				for i in 5:
					s.box("wood" if i % 2 else "red", Vector3(0.42, 0.34, 0.3), Vector3(-1.2 + i * 0.6, 0.72 + 0.55 * (i % 3) - (0.55 if i % 3 == 2 else 0.0), hd - 0.02))
	var m := _add(s, Vector3(t[0], 0, t[1]))
	if h > 1.2:
		_boxes.append([m, AABB(Vector3(t[0] - hw, 2.6 if t[5] == "top" else 0.0, t[1] - hd), Vector3(hw * 2, h, hd * 2))])


func _cage() -> void:
	var s := D18Shapes.new()
	var a := CAGE.position
	var b := CAGE.end
	var bar := func(x: float, z: float) -> void: s.cyl("steel", 0.022, 2.4, Vector3(x, 1.2, z), "y", 6)
	var x := a.x
	while x <= b.x + 0.01:
		bar.call(x, b.y)
		x += 0.27
	var z := a.y
	while z <= b.y + 0.01:
		if absf(z - CAGE_DOOR.z) > 0.55:
			bar.call(b.x, z)
		z += 0.27
	for y: float in [0.05, 1.2, 2.4]:
		s.box("steel", Vector3(CAGE.size.x, 0.05, 0.05), Vector3(a.x + CAGE.size.x / 2, y, b.y))
		for part: Array in [[a.y, CAGE_DOOR.z - 0.55], [CAGE_DOOR.z + 0.55, b.y]]:
			s.box("steel", Vector3(0.05, 0.05, part[1] - part[0]), Vector3(b.x, y, (part[0] + part[1]) / 2))
	_add(s, Vector3.ZERO, false)
	var d := D18Shapes.new()
	for i in 5:
		d.cyl("steel", 0.022, 2.3, Vector3(0, 1.2, 0.05 + i * 0.25), "y", 6)
	for y: float in [0.08, 1.2, 2.32]:
		d.box("steel", Vector3(0.05, 0.05, 1.08), Vector3(0, y, 0.54))
	d.box("drum", Vector3(0.09, 0.13, 0.1), Vector3(0.04, 1.1, 1.02))
	_cage_door = _add(d, Vector3(b.x, 0, CAGE_DOOR.z - 0.54), false)


func open_cage() -> void:
	solids = solids.filter(func(s: Array) -> bool: return s[5] != "cage")
	_make_grid()
	create_tween().tween_property(_cage_door, "rotation:y", deg_to_rad(105.0), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close_cage() -> void:
	_cage_door.rotation.y = 0.0
	if not solids.any(func(s: Array) -> bool: return s[5] == "cage"):
		var c := CAGE.get_center()
		solids.append([c.x, c.y, CAGE.size.x / 2.0, CAGE.size.y / 2.0, 0.0, "cage"])
		_make_grid()


func _lorry() -> void:
	lorry = Node3D.new()
	if D27Traffic.on():   # Draft 27: an open lorry made in Blender
		var real := D27Traffic.make("truck")
		real.visibility_range_end = 0.0
		lorry.add_child(real)
		add_child(lorry)
		lorry.position = LORRY
		lorry.rotation.y = -PI / 2.0
		return
	var m := MeshInstance3D.new()
	var parts := VehicleShapes.lorry(Color(0.75, 0.3, 0.08), Color(0.2, 0.34, 0.25))
	parts.remove_at(6)
	parts.remove_at(5)  # an open back, so that one sees who sits on it
	var side := Color(0.2, 0.34, 0.25)
	parts.append(VehicleShapes._box(side, Vector3(2.4, 0.12, 5.3), Vector3(0, 1.0, 0.9)))
	for x: float in [-1.17, 1.17]:
		parts.append(VehicleShapes._box(side, Vector3(0.07, 0.75, 5.3), Vector3(x, 1.4, 0.9)))
		parts.append(VehicleShapes._box(Color(0.75, 0.3, 0.08), Vector3(0.1, 0.1, 5.32), Vector3(x, 1.8, 0.9)))
	parts.append(VehicleShapes._box(side, Vector3(2.4, 1.1, 0.07), Vector3(0, 1.55, -1.7)))
	m.mesh = VehicleShapes.to_mesh(parts)
	lorry.add_child(m)
	add_child(lorry)
	lorry.position = LORRY
	lorry.rotation.y = -PI / 2.0  # (its front to the big door)


func _lamps() -> void:
	var low := D19Detail.low()
	var s := D18Shapes.new()
	var places := [Vector3(-13.6, 5.4, 7.8), Vector3(-4.0, 5.4, 3.2), Vector3(9.4, 5.4, 5.8), Vector3(-14.4, 5.4, -9.6), Vector3(1.0, 5.4, -6.0), Vector3(11.5, 5.4, -8.4)]
	for i in places.size():
		var p: Vector3 = places[i]
		s.cyl("dark", 0.32, 0.22, p + Vector3.UP * 0.1, "y", 14, 0.1)
		s.cyl("lamp", 0.26, 0.03, p - Vector3.UP * 0.02, "y", 14)
		s.cyl("dark", 0.012, HEIGHT - p.y, p + Vector3.UP * (HEIGHT - p.y) / 2, "y", 5)
		var l := SpotLight3D.new()
		l.position = p
		l.rotation_degrees.x = -90
		l.spot_range = 9.5
		l.spot_angle = 56.0
		l.spot_angle_attenuation = 0.7
		l.light_color = Color(1.0, 0.83, 0.58)
		l.light_energy = D21Hangar._f("lamp_energy")
		l.shadow_enabled = not low and i in [0, 1, 4]
		add_child(l)
	shades = _add(s, Vector3.ZERO, false)


## The big door: 0 shut .. 1 open.
func open_door(k: float) -> void:
	_open = clampf(k, 0.0, 1.0)
	_shutter.position.y = 4.1 * _open


# --- walking ---------------------------------------------------------------------------------------------

func _make_grid() -> void:
	grid.region = Rect2i(-36, -26, 73, 53)
	grid.cell_size = Vector2(0.5, 0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-36, 37):
		for z in range(-26, 27):
			grid.set_point_solid(Vector2i(x, z), not clear(Vector3(x * 0.5, 0, z * 0.5), 0.38))


func clear(p: Vector3, r: float) -> bool:
	if absf(p.x) > HALF.x - r or absf(p.z) > HALF.y - r:
		return false
	for s: Array in solids:
		if absf(p.x - s[0]) < s[2] + r and absf(p.z - s[1]) < s[3] + r:
			return false
	return true


## `p` (with radius `r`) moved out of whatever it is in.
func push_out(p: Vector3, r: float) -> Vector3:
	for s: Array in solids:
		var near := Vector2(clampf(p.x, s[0] - s[2], s[0] + s[2]), clampf(p.z, s[1] - s[3], s[1] + s[3]))
		var off := Vector2(p.x, p.z) - near
		if off.length_squared() >= r * r:
			continue
		if off.length() > 0.001:
			off = off.normalized() * r
			p.x = near.x + off.x
			p.z = near.y + off.y
		else:  # inside: out over the nearest side
			var dx: float = s[2] + r - absf(p.x - s[0])
			var dz: float = s[3] + r - absf(p.z - s[1])
			if dx < dz:
				p.x += dx * (1.0 if p.x >= s[0] else -1.0)
			else:
				p.z += dz * (1.0 if p.z >= s[1] else -1.0)
	p.x = clampf(p.x, -HALF.x + r, HALF.x - r)
	p.z = clampf(p.z, -HALF.y + r, HALF.y - r)
	return p


func cell(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0))
	c = c.clamp(Vector2i(-35, -25), Vector2i(35, 25))
	if not grid.is_point_solid(c):
		return c
	var best := c
	var least := INF
	for x in range(-4, 5):
		for z in range(-4, 5):
			var o := c + Vector2i(x, z)
			if grid.is_in_boundsv(o) and not grid.is_point_solid(o):
				var d := Vector2(o.x * 0.5 - p.x, o.y * 0.5 - p.z).length()
				if d < least:
					least = d
					best = o
	return best


## Corner points from `a` to `b` round everything (without `a`).
func way(a: Vector3, b: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ids := grid.get_id_path(cell(a), cell(b))
	var from := a
	var i := 0
	while i < ids.size():  # only the corners: as far as one can go straight
		var far := i
		for k in range(ids.size() - 1, i, -1):
			if _straight(from, Vector3(ids[k].x * 0.5, 0, ids[k].y * 0.5)):
				far = k
				break
		from = Vector3(ids[far].x * 0.5, 0, ids[far].y * 0.5)
		out.append(from)
		i = far + 1
	return out


func _straight(a: Vector3, b: Vector3) -> bool:
	for s: Array in solids:
		if _hits(a, b, s, 0.36) < 1.0:
			return false
	return true


# --- looking ------------------------------------------------------------------------------------------------

## Where the line a -> b (0 .. 1) goes into the box `s` widened by `r`; 1 = not at all.
static func _hits(a: Vector3, b: Vector3, s: Array, r := 0.0) -> float:
	var t0 := 0.0
	var t1 := 1.0
	var dx := b.x - a.x
	var dz := b.z - a.z
	var lo: float = s[0] - s[2] - r - a.x
	var hi: float = s[0] + s[2] + r - a.x
	if absf(dx) < 0.00001:
		if lo > 0.0 or hi < 0.0:
			return 1.0
	else:
		var p := lo / dx
		var q := hi / dx
		t0 = maxf(t0, minf(p, q))
		t1 = minf(t1, maxf(p, q))
	lo = s[1] - s[3] - r - a.z
	hi = s[1] + s[3] + r - a.z
	if absf(dz) < 0.00001:
		if lo > 0.0 or hi < 0.0:
			return 1.0
	else:
		var p := lo / dz
		var q := hi / dz
		t0 = maxf(t0, minf(p, q))
		t1 = minf(t1, maxf(p, q))
	return t0 if t0 < t1 else 1.0


## Nothing as high as `over` between the two?
func sees(a: Vector3, b: Vector3, over: float) -> bool:
	for s: Array in solids:
		if s[4] >= over and _hits(a, b, s) < 1.0:
			return false
	return true


## How far one sees from `a` to `b` over things lower than `over`, 0 .. 1.
func reach(a: Vector3, b: Vector3, over: float) -> float:
	var k := 1.0
	for s: Array in solids:
		if s[4] >= over:
			k = minf(k, _hits(a, b, s))
	return k


## Whatever stands between the camera and Player 1 becomes glass.
func see_through(from: Vector3, to: Vector3) -> void:
	for b: Array in _boxes:
		var hit: bool = (b[1] as AABB).intersects_segment(from, to) != null
		(b[0] as MeshInstance3D).material_override = _ghost if hit else null
		(b[0] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

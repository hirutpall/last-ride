class_name D33Rooms
extends Node3D
## Draft 33: what stands in the rooms of the school and who is in them. Every room is one drawing that is there only while Player 1 is
## in it or near its door. In a room: u = along the wall with the board, v = away from it.
##   _class, _dining, _staff, _office, _sports, _library, _computer, _lab, _art, _music, _sick       `kind` of D33Building.rooms
##   _prayer (auditorium), _outside (galleries, courts, playing field)

var home: D33School
var tris := 0
var _r := {}
var _s: D29Shapes
var _t := Transform3D()
var _w := 0.0
var _l := 0.0
var _i := 0
var _shown: Array[Node3D] = []
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


func build(h: D33School) -> void:
	home = h
	_rng.seed = 3301
	var all := home.building.rooms
	for i in all.size():
		_i = i
		_r = all[i]
		if _r["name"] in ["DINING HALL", "LIBRARY", "PHYSICS ROOM", "BIOLOGY ROOM"]:
			_r["board"] = "e"
		elif _r["name"] in ["SPORTS ROOM", "COMPUTER ROOM", "CHEMISTRY ROOM", "MATHS ROOM"]:
			_r["board"] = "w"
		_frame()
		_s = D29Shapes.new().paints(D29School.COL).paints(D33Building.INSIDE).paints({"white2": Color(0.86, 0.86, 0.83, 1), "chalk": Color(0.8, 0.82, 0.78, 1), "books1": Color(0.45, 0.14, 0.12, 1), "books2": Color(0.14, 0.26, 0.42, 1), "books3": Color(0.55, 0.45, 0.2, 1), "screen": Color(0.12, 0.2, 0.26, 1), "ball": Color(0.72, 0.32, 0.1, 1), "steel": Color(0.45, 0.46, 0.48, 1), "table": Color(0.08, 0.3, 0.26, 1)})
		_s.frame = _t
		for k in maxi(2, int(_l / 4.0)):      # lamps under the ceiling
			_s.block("tube", Vector3(minf(_w * 0.5, 4.0), 0.05, 0.14), Vector3(0, 3.22, _l * (k + 0.5) / maxi(2, int(_l / 4.0))))
		call("_" + str(_r["kind"]))
		tris += _s._i.size() / 3
		var m := _s.node(0.0, false)
		m.name = "Room%d" % i
		m.layers = D33Building.IN
		m.visible = false
		add_child(m)
		_shown.append(m)
		if i % 6 == 5:
			await get_tree().process_frame
	_prayer()
	_outside()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or home == null or home.crowd == null or home.crowd.walk == null:
		return
	_wait = 0.2
	for i in _shown.size():
		_shown[i].visible = home.crowd.room_seen(home.building.rooms[i], home.crowd.walk.at)


func _frame() -> void:
	var x := (float(_r["x0"]) + float(_r["x1"])) / 2
	var z := (float(_r["z0"]) + float(_r["z1"])) / 2
	var lx: float = _r["x1"] - _r["x0"]
	var lz: float = _r["z1"] - _r["z0"]
	var o := Vector3(x, float(_r["y"]) + 0.01, z)
	var v := Vector3.FORWARD
	_w = lx
	_l = lz
	match str(_r["board"]):
		"n":
			o.z = _r["z1"]
		"w":
			o.x = _r["x0"]
			v = Vector3.RIGHT
		"e":
			o.x = _r["x1"]
			v = Vector3.LEFT
	if v.x != 0.0:
		_w = lz
		_l = lx
	_t = Transform3D(Basis(Vector3.UP.cross(v), Vector3.UP, v), o)


## Drawn and solid.
func _hard(mat: String, size: Vector3, at: Vector3) -> void:
	_s.block(mat, size, at)
	home.solid(size, _t * at, _t.basis)


## v = 0: his back to the board, 1: he looks at it; `turn`: degrees more.
func _who(look: int, u: float, v: float, clip: String, to_board := true, turn := 0.0, size := 1.0) -> void:
	var way := _t.basis * (Vector3(0, 0, -1.0 if to_board else 1.0).rotated(Vector3.UP, deg_to_rad(turn)))
	home.crowd.add(_t * Vector3(u, 0, v), atan2(way.x, way.z), look, clip, _i, size)


func _pupil() -> int:
	return D33Crowd.BOY if _rng.randf() < 0.52 else D33Crowd.GIRL


func _grown() -> int:
	return [D33Crowd.SIR, D33Crowd.MADAM, D33Crowd.SAREE][_i % 3]


func _free(u: float, v: float, r: float) -> bool:
	var d := _t.affine_inverse() * (_r["door"] as Vector3)
	return Vector2(d.x - u, d.z - v).length() > r


func _words(s: String, u: float, y: float, v: float, size := 40, c := Color(0.86, 0.88, 0.82)) -> void:
	var l := Label3D.new()
	l.text = s
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = c
	l.outline_size = 0
	l.double_sided = false
	l.transform = _t * Transform3D(Basis(), Vector3(u, y, v))
	l.visibility_range_end = 18.0
	add_child(l)


func _board(words := "") -> void:
	var w := minf(_w - 2.0, 4.6)
	_s.block("wood", Vector3(w + 0.16, 1.36, 0.05), Vector3(0, 1.75, 0.04))
	_s.block("green", Vector3(w, 1.2, 0.06), Vector3(0, 1.75, 0.05))
	_s.block("wood", Vector3(w, 0.05, 0.12), Vector3(0, 1.08, 0.1))
	if words == "":
		var all: Array = Config.value("d33_school", "boards")
		words = all[_i % all.size()]
	_words(words, 0, 1.8, 0.09)


func _teacher_table(u := 1.7) -> void:
	_hard("wood", Vector3(1.3, 0.06, 0.65), Vector3(u, 0.76, 1.35))
	for s: float in [-0.58, 0.58]:
		_s.block("wood2", Vector3(0.06, 0.73, 0.55), Vector3(u + s, 0.37, 1.35))
	home.solid(Vector3(1.3, 0.7, 0.65), _t * Vector3(u, 0.4, 1.35), _t.basis)
	_s.block("books2", Vector3(0.24, 0.07, 0.18), Vector3(u - 0.35, 0.82, 1.35))
	_s.block("books1", Vector3(0.22, 0.05, 0.17), Vector3(u + 0.3, 0.81, 1.3), 0.3)


## A desk for two with its bench; k: how large.
func _desk(u: float, v: float, k: float) -> void:
	_s.block("wood", Vector3(1.24, 0.05, 0.42) * Vector3(1, 1, k), Vector3(u, 0.72 * k, v))
	_s.block("wood", Vector3(1.24, 0.045, 0.3), Vector3(u, D33Crowd.seat() * k - 0.06, v + 0.62 * k))
	for s: float in [-0.56, 0.56]:
		_s.block("wood2", Vector3(0.05, 0.7 * k, 0.36), Vector3(u + s, 0.35 * k, v))
		_s.block("wood2", Vector3(0.05, 0.4 * k, 0.26), Vector3(u + s, 0.2 * k, v + 0.62 * k))
	for s: float in [-0.3, 0.3]:
		_s.block("chalk", Vector3(0.21, 0.015, 0.28), Vector3(u + s, 0.72 * k + 0.03, v + 0.02))
	home.solid(Vector3(1.24, 0.72 * k, 0.42 + 0.72 * k), _t * Vector3(u, 0.36 * k, v + 0.31 * k), _t.basis)


func _class(words := "") -> void:
	_board(words)
	_teacher_table()
	var name_: String = _r["name"]
	var k := 1.0
	if name_.begins_with("KINDER"):
		k = 0.72
	elif name_.begins_with("CLASS"):
		k = clampf(0.76 + 0.03 * name_.to_int(), 0.78, 1.0)
	_who(_grown(), -0.7, 1.15, "teach", false)
	var cols := int((_w - 0.9) / 2.0)
	var step := 1.55 * k
	var v := 3.0
	while v < _l - 1.0:
		for c in cols:
			var u := (c - (cols - 1) / 2.0) * 2.0
			if not _free(u, v, 1.75) or not _free(u, v + 0.6, 1.6):
				continue
			_desk(u, v, k)
			for s: float in [-0.31, 0.31]:
				if _rng.randf() < 0.14:
					continue
				var luck := _rng.randf()
				_who(_pupil(), u + s, v + 0.62 * k, "write" if luck < 0.55 else "hear" if luck < 0.94 else "hand", true, 0.0, k)
		v += step
	_shelf(-_w / 2 + 0.7, 0.35)


func _shelf(u: float, v: float, w := 1.1) -> void:
	_hard("wood2", Vector3(w, 1.7, 0.36), Vector3(u, 0.85, v))
	for y in 4:
		_s.block(["books1", "books2", "books3", "chalk"][(y + _i) % 4], Vector3(w - 0.12, 0.26, 0.03), Vector3(u, 0.25 + y * 0.4, v + 0.185))


func _table(u: float, v: float, w: float, l: float, h := 0.75, top := "wood") -> void:
	_s.block(top, Vector3(w, 0.05, l), Vector3(u, h, v))
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			_s.block("wood2", Vector3(0.07, h, 0.07), Vector3(u + a * (w / 2 - 0.08), h / 2, v + b * (l / 2 - 0.08)))
	home.solid(Vector3(w, h, l), _t * Vector3(u, h / 2, v), _t.basis)


## A stool or chair and who sits on it, looking along `turn` degrees (0 = towards the board).
func _seat(look: int, u: float, v: float, clip: String, turn := 0.0, back := false) -> void:
	_s.block("wood", Vector3(0.4, 0.045, 0.4), Vector3(u, D33Crowd.seat() - 0.06, v))
	for a: float in [-0.16, 0.16]:
		for b: float in [-0.16, 0.16]:
			_s.block("wood2", Vector3(0.04, 0.4, 0.04), Vector3(u + a, 0.2, v + b))
	if back:
		var o := Vector3(0, 0, 0.2).rotated(Vector3.UP, deg_to_rad(turn))
		_s.block("wood", Vector3(0.4, 0.4, 0.04), Vector3(u, 0.72, v) + o, deg_to_rad(turn))
	home.solid(Vector3(0.42, 0.9, 0.42), _t * Vector3(u, 0.45, v), _t.basis)
	if look >= 0:
		_who(look, u, v, clip, true, turn)


func _dining() -> void:
	for a in 3:
		var u := (a - 1) * _w * 0.29
		for b in 2:
			var v := 3.4 + b * 5.0
			if not _free(u, v, 3.0):
				continue
			_table(u, v, 0.9, 3.8)
			for s: float in [-1.0, 1.0]:
				_s.block("wood", Vector3(0.34, 0.045, 3.7), Vector3(u + s * 0.78, D33Crowd.seat() - 0.06, v))
				_s.block("wood2", Vector3(0.24, 0.4, 0.08), Vector3(u + s * 0.78, 0.2, v - 1.6))
				_s.block("wood2", Vector3(0.24, 0.4, 0.08), Vector3(u + s * 0.78, 0.2, v + 1.6))
				home.solid(Vector3(0.4, 0.9, 3.8), _t * Vector3(u + s * 0.78, 0.45, v), _t.basis)
				for k in 4:
					_s.block("steel", Vector3(0.28, 0.02, 0.28), Vector3(u + s * 0.24, 0.79, v - 1.35 + k * 0.9))
					if _rng.randf() < 0.6:
						_who(_pupil(), u + s * 0.78, v - 1.35 + k * 0.9, "hear", true, 90.0 * s)
	_hard("dado", Vector3(5.0, 0.95, 0.6), Vector3(0, 0.48, 0.5))      # the counter
	for k in 4:
		_s.post("steel", 0.2, 0.26, Vector3(-1.8 + k * 1.2, 0.96, 0.5), 10)
	_words(str(Config.value("d33_school", "menu")), 0, 1.9, 0.05, 44, Color(0.3, 0.2, 0.12))


func _staff() -> void:
	_table(0, _l / 2, 1.6, _l - 5.0)
	var n := int((_l - 5.0) / 1.1)
	for i in n:
		for s: float in [-1.0, 1.0]:
			var there := _rng.randf() < 0.6
			_seat([D33Crowd.SIR, D33Crowd.MADAM, D33Crowd.SAREE][_rng.randi() % 3] if there else -1, s * 1.15, 2.5 + (i + 0.5) * (_l - 5.0) / n, "write" if i % 2 else "hear", 90.0 * s, true)
	for k in 3:
		_shelf(-_w / 2 + 1.2 + k * 1.3, 0.25)
	_board("STAFF MEETING\nFriday 3 pm")


func _office() -> void:
	_table(0, 2.4, 2.0, 0.9)
	_s.block("books2", Vector3(0.3, 0.1, 0.22), Vector3(-0.6, 0.83, 2.4))
	_s.block("chalk", Vector3(0.21, 0.02, 0.3), Vector3(0.1, 0.79, 2.5))
	_seat(D33Crowd.FATHER if _r["name"] == "PRINCIPAL" else D33Crowd.MADAM, 0, 1.55, "write", 180.0, true)
	for s: float in [-0.6, 0.6]:
		_seat(D33Crowd.SIR if s > 0 and _r["name"] != "PRINCIPAL" else -1, s, 3.4, "hear", 0.0, true)
	for k in 3:
		_shelf(-_w / 2 + 0.9 + k * 1.2, 0.25)
	_s.block("curtain", Vector3(3.0, 0.02, 2.4), Vector3(0, 0.02, 5.0))
	for s: float in [-1.0, 1.0]:
		_s.post("pot", 0.2, 0.4, Vector3(s * (_w / 2 - 0.5), 0, 0.6), 10)
		_s.turned("leaf", Vector3(s * (_w / 2 - 0.5), 0.4, 0.6), [[0.08, 0], [0.34, 0.35], [0.28, 0.7], [0.02, 1.0]], 8)


func _sports() -> void:
	for a in 2:
		var u := (a - 0.5) * _w * 0.46
		var v := _l * 0.46
		_table(u, v, 1.52, 2.74, 0.76, "table")
		_s.block("white2", Vector3(1.7, 0.15, 0.02), Vector3(u, 0.86, v))
		_s.block("white2", Vector3(0.02, 0.01, 2.7), Vector3(u, 0.792, v))
		_who(_pupil(), u, v - 2.0, "talk", false)
		_who(_pupil(), u, v + 2.0, "talk", true)
	_hard("wood2", Vector3(4.0, 1.1, 0.5), Vector3(0, 0.55, 0.4))
	for k in 8:
		_s.turned("ball" if k % 2 else "white2", Vector3(-1.7 + k * 0.48, 1.12, 0.4), [[0.01, 0], [0.09, 0.04], [0.12, 0.12], [0.09, 0.2], [0.01, 0.24]], 8)


func _library() -> void:
	for a in 4:
		var u := (a - 1.5) * _w * 0.23
		for v: float in [2.0, 4.4]:
			_hard("wood2", Vector3(0.5, 2.0, 1.9), Vector3(u, 1.0, v))
			for y in 4:
				for s: float in [-1.0, 1.0]:
					_s.block(["books1", "books2", "books3", "chalk"][(y + a + int(v)) % 4], Vector3(0.03, 0.3, 1.75), Vector3(u + s * 0.255, 0.35 + y * 0.46, v))
	for a in 3:
		var u := (a - 1) * _w * 0.28
		var v := _l - 4.4
		if not _free(u, v, 2.4):
			continue
		_table(u, v, 1.5, 2.4)
		for s: float in [-1.0, 1.0]:
			for k in 2:
				_seat(_pupil() if _rng.randf() < 0.85 else -1, u + s * 1.05, v - 0.6 + k * 1.2, "write", 90.0 * s)
	_who(D33Crowd.SAREE, 0.0, 6.6, "talk", false)


func _computer() -> void:
	_board("COMPUTERS\nHow a loop works")
	for b in 3:
		var v := 3.2 + b * 2.4
		for a in 4:
			var u := (a - 1.5) * _w * 0.23
			if not _free(u, v, 1.9):
				continue
			_table(u, v, 1.5, 0.65)
			_s.block("dark", Vector3(0.52, 0.34, 0.04), Vector3(u, 1.05, v - 0.12))
			_s.block("screen", Vector3(0.47, 0.29, 0.045), Vector3(u, 1.05, v - 0.115))
			_s.block("dark", Vector3(0.06, 0.12, 0.06), Vector3(u, 0.84, v - 0.14))
			_s.block("dark", Vector3(0.42, 0.02, 0.15), Vector3(u, 0.79, v + 0.14))
			_seat(_pupil() if _rng.randf() < 0.85 else -1, u, v + 0.62, "write")
	_who(D33Crowd.SIR, -0.8, 1.2, "teach", false)


func _lab() -> void:
	_board({"PHYSICS ROOM": "PHYSICS\nLight in a prism", "CHEMISTRY ROOM": "CHEMISTRY\nAcids and bases"}.get(_r["name"], "BIOLOGY\nThe parts of a leaf"))
	for a in 3:
		var u := (a - 1) * _w * 0.3
		var v := _l * 0.55
		if not _free(u, v + 1.0, 2.0):
			v -= 1.2
		_table(u, v, 1.1, 3.4, 0.92, "slab")
		for k in 5:
			var w := v - 1.3 + k * 0.65
			_s.post(["glass", "mint", "sun", "lilac", "blue"][(k + a) % 5], 0.05, 0.2, Vector3(u + 0.12 * (k % 2), 0.945, w), 8, 0.03)
		for k in 3:
			for s: float in [-1.0, 1.0]:
				if _rng.randf() < 0.72:
					_who(_pupil(), u + s * 0.92, v - 1.1 + k * 1.1, "talk" if k % 2 else "teach", true, 90.0 * s)
	_who(_grown(), -0.6, 1.2, "teach", false)
	_shelf(_w / 2 - 0.8, 0.25)


func _art() -> void:
	_board("ART\nDraw what you see from the window")
	for b in 2:
		for a in 4:
			var u := (a - 1.5) * _w * 0.23
			var v := 3.6 + b * 2.6
			if not _free(u, v, 1.8):
				continue
			_s.bar("wood2", Vector3(u - 0.3, 0, v), Vector3(u, 1.6, v - 0.15), 0.05)
			_s.bar("wood2", Vector3(u + 0.3, 0, v), Vector3(u, 1.6, v - 0.15), 0.05)
			_s.block("white2", Vector3(0.62, 0.8, 0.03), Vector3(u, 1.15, v))
			_s.block(["sun", "mint", "lilac", "blue"][(a + b) % 4], Vector3(0.5, 0.3, 0.035), Vector3(u, 1.02, v + 0.002))
			home.solid(Vector3(0.65, 1.6, 0.3), _t * Vector3(u, 0.8, v - 0.05), _t.basis)
			_who(_pupil(), u, v + 0.62, "teach", true)
	_who(D33Crowd.MADAM, 0.5, 1.4, "teach", false)


func _music() -> void:
	_board("MUSIC\nSa Re Ga Ma Pa Dha Ni")
	_hard("dark", Vector3(1.5, 1.1, 0.6), Vector3(-2.6, 0.55, 1.2))
	_s.block("white2", Vector3(1.3, 0.03, 0.18), Vector3(-2.6, 0.8, 1.58))
	for k in 3:
		_s.post("curtain", 0.26, 0.4, Vector3(2.0 + k * 0.7, 0.0, 1.0), 12)
		_s.post("white2", 0.25, 0.03, Vector3(2.0 + k * 0.7, 0.4, 1.0), 12)
	for b in 3:
		for a in 5:
			if _free((a - 2) * 1.2, 4.2 + b * 1.2, 1.4):
				_who(_pupil(), (a - 2) * 1.2, 4.2 + b * 1.2, "talk", true)
	_who(D33Crowd.MADAM, 0.3, 2.0, "teach", false)


func _sick() -> void:
	for a in 3:
		var v := 2.0 + a * 2.6
		_hard("white2", Vector3(2.0, 0.5, 0.95), Vector3(-_w / 2 + 1.4, 0.3, v))
		_s.block("mint", Vector3(1.4, 0.06, 0.98), Vector3(-_w / 2 + 1.6, 0.57, v))
		_s.block("white2", Vector3(0.35, 0.12, 0.6), Vector3(-_w / 2 + 0.6, 0.6, v))
	_table(2.0, 1.6, 1.4, 0.7)
	_seat(D33Crowd.SAREE, 2.0, 0.8, "write", 180.0, true)
	_shelf(0.0, 0.3)
	_s.block("green", Vector3(0.5, 0.16, 0.04), Vector3(0, 2.3, 0.03))
	_s.block("green", Vector3(0.16, 0.5, 0.04), Vector3(0, 2.3, 0.03))


# --- the prayer in the auditorium: nothing is shown or said of it, they stand with folded hands -------------------------------------------

func _prayer() -> void:
	var c := home.crowd
	for r in int(D33Crowd.pair("prayer_rows")):
		for s: float in [-1.0, 1.0]:
			for k in 6:
				c.add(Vector3(-43.6 + r * 1.35, 0.03, -75.0 + s * (1.5 + k * 0.92) + _rng.randf_range(-0.05, 0.05)), -PI / 2, D33Crowd.BOY if s < 0 else D33Crowd.GIRL, "pray", -1, _rng.randf_range(0.9, 1.0), true)
	c.add(Vector3(-50.35, 1.11, -77.6), PI / 2, D33Crowd.FATHER, "pray", -1, 1.0, true)
	c.add(Vector3(-50.3, 1.11, -73.6), PI / 2, D33Crowd.FATHER, "pray", -1, 0.98, true)
	c.add(Vector3(-50.3, 1.11, -71.6), PI / 2, D33Crowd.SAREE, "pray", -1, 1.0, true)
	c.add(Vector3(-41.0, 0.03, -67.2), -PI / 2, D33Crowd.SIR, "pray", -1, 1.0, true)
	c.add(Vector3(-36.0, 0.03, -67.2), -PI / 2, D33Crowd.MADAM, "pray", -1, 1.0, true)


# --- outside the rooms ----------------------------------------------------------------------------------------------------------------------

func _pair(at: Vector3, turn: float, a: int, b: int) -> void:
	var o := Vector3(0, 0, 0.55).rotated(Vector3.UP, turn)
	home.crowd.add(at - o, turn, a, "talk")
	home.crowd.add(at + o, turn + PI, b, "talk")


func _outside() -> void:
	var c := home.crowd
	var B := D33Crowd.BOY
	var G := D33Crowd.GIRL
	_pair(Vector3(-9, 0.05, 6), 0.4, B, B)
	_pair(Vector3(12, 0.05, 8), 1.9, G, G)
	_pair(Vector3(-11.5, 0.05, -28.5), 0.2, B, B)
	_pair(Vector3(16.3, 0.05, -56), 1.2, G, G)
	_pair(Vector3(-8, 0.05, -68), 2.0, B, B)
	_pair(Vector3(9, 0.05, -72), 0.9, G, B)
	_pair(Vector3(7, 0.05, 4), 2.6, D33Crowd.FATHER, D33Crowd.SIR)
	for q: Array in [[Vector3(-3, 0, -49), 2.3], [Vector3(3.5, 0, -54), -0.6], [Vector3(-8, 0, -53), 1.4], [Vector3(9, 0, -50.5), -1.6]]:      # on the second court
		c.add((q[0] as Vector3) + Vector3.UP * 0.04, q[1], B, "teach" if q[1] > 0.0 else "talk")
	for k in 3:
		_pair(Vector3(-52.0 - k * 13.0, 0.02, -20.0 - k * 13.0), 0.7 * k, B, B)
	for k in range(1, 4):      # in the galleries of every storey
		var y := k * D29School.H
		_pair(Vector3(19.6, y, -39.0 - k * 5.0), PI / 2 + PI / 2, G if k % 2 else B, G if k % 2 else B)
		_pair(Vector3(-8.0 + k * 3.0, y, -22.3), PI / 2, B, B)
		c.walker(PackedVector3Array([Vector3(18.9, y, -62), Vector3(18.9, y, -26)]), [D33Crowd.SIR, D33Crowd.FATHER, D33Crowd.SAREE][k - 1])
		c.walker(PackedVector3Array([Vector3(-17.0, y, -26), Vector3(-17.0, y, -62)]), [G, B, D33Crowd.MADAM][k - 1], true)
		c.walker(PackedVector3Array([Vector3(0.9, y, -4.5), Vector3(0.9, y, -19.5)]), [B, G, B][k - 1], true)
	c.walker(PackedVector3Array([Vector3(1.4, 0.05, 9), Vector3(1.4, 0.05, -23)]), B)
	c.walker(PackedVector3Array([Vector3(-1.4, 0.05, -24), Vector3(-1.4, 0.05, 8), Vector3(-14, 0.05, 9)]), G)
	c.walker(PackedVector3Array([Vector3(18.9, 0.06, -62), Vector3(18.9, 0.06, -26)]), D33Crowd.FATHER)
	c.walker(PackedVector3Array([Vector3(-17.4, 0.06, -26), Vector3(-17.4, 0.06, -66)]), D33Crowd.MADAM)
	c.walker(PackedVector3Array([Vector3(-13.6, 0.05, -65.5), Vector3(14, 0.05, -65.5)]), B)

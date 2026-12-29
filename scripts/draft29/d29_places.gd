class_name D29Places
extends Node3D
## Draft 29: the places of Gauhati, all of our own design (nothing measured, traced or copied; what is guessed stands in the log):
##   _ghat        Uzan Bazar: steps to the river, promenade, fish market, boats, the ferry to look at
##   _latasil     the ground: Bihu stage, gate, stalls, lights; `stage`, `ring` for D29Bihu
##   _tank        Dighalipukhuri     _temple, _mosque   from outside only: a solid block stands in them, up into the air, so that nobody
##                gets in, on top or fights there     _court, _planetarium  background
##   _market, _under   Ganeshguri: the market, the vendors under the flyover, the small temple
##   _mall        "Sheher Centre", outside and plaza     _zoo  the wall and the green edge
## `stands` = where people stand: [place, look, what]. `parked` = vehicles for D29Drive. Numbers: [d29_places].

var city: D29City
var stands: Array = []
var parked: Array = []
var stage := Transform3D()
var ring := Vector3.ZERO
var ghat := Transform3D()
var dome := Transform3D()     # the middle of the planetarium; z = its front (D29Centre)
var sunflower := Transform3D()     # the doors of the restaurant in Panbazar (D29Sunflower)
var cafe := Transform3D()     # the doors of the house with the cafe; z = out of it (D29Cafe)
var mall := Transform3D()     # the doors of the mall (D29Mall); z = out of it
var spots := {}            # name -> place in front of it (map, tests)
var _rng := RandomNumberGenerator.new()

const COL := {
	"white": Color(0.86, 0.84, 0.78, 1.0), "cream": Color(0.83, 0.76, 0.6, 1.0), "red": Color(0.55, 0.13, 0.1, 1.0), "brick": Color(0.5, 0.26, 0.19, 0.4), "stone": Color(0.62, 0.6, 0.55, 0.25), "dark": Color(0.08, 0.09, 0.1, 1.0), "window": Color(0.08, 0.1, 0.12, D29Look.GLASS),
	"wood": Color(0.36, 0.24, 0.15, 0.55), "bamboo": Color(0.62, 0.5, 0.28, 1.0), "tin": Color(0.55, 0.57, 0.58, 0.7), "tin_red": Color(0.48, 0.17, 0.12, 0.7), "tin_green": Color(0.2, 0.36, 0.28, 0.7), "gold": Color(0.82, 0.6, 0.16, 1.0),
	"blue": Color(0.13, 0.3, 0.5, 1.0), "tarp": Color(0.12, 0.33, 0.55, 1.0), "orange": Color(0.78, 0.4, 0.1, 1.0), "green": Color(0.14, 0.38, 0.2, 1.0), "yellow": Color(0.84, 0.66, 0.16, 1.0), "pink": Color(0.72, 0.24, 0.4, 1.0),
	"leaf": Color(0.24, 0.38, 0.13, D29Look.LEAF), "fish": Color(0.55, 0.6, 0.62, 1.0), "ice": Color(0.8, 0.86, 0.88, 1.0), "straw": Color(0.75, 0.62, 0.36, 0.55), "glowing": Color(1.0, 0.8, 0.45, 0.1), "rust": Color(0.42, 0.24, 0.15, 0.7), "steel": Color(0.6, 0.62, 0.64, 1.0),
	"fresh": Color(0.75, 0.15, 0.1, 1.0), "soil": Color(0.3, 0.2, 0.13, 0.25), "terra": Color(0.62, 0.32, 0.2, 0.25), "pale": Color(0.72, 0.72, 0.7, 0.25)}


static func p_(key: String) -> float:
	return float(Config.value("d29_places", key))


func shapes() -> D29Shapes:
	return D29Shapes.new().paints(COL)


func put(g: D29Shapes, n: String, far := 0.0) -> void:
	var m := g.node(far)
	m.name = n
	add_child(m)


static func frame_of(s: Dictionary) -> Transform3D:
	var z := Vector3(s["out"][0], 0, s["out"][1]).normalized()
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(s["c"][0], 0, s["c"][1]))


## In the frame `f` a solid block; `shut` = up into the air: nobody can climb it.
func hard(f: Transform3D, size: Vector3, at: Vector3, shut := false) -> void:
	if shut:
		at.y += (24.0 - size.y) / 2
		size.y = 24.0
		city.shut_block(f, size, at)      # (nor come down on it from the air)
	city.solid(size, f * at, f.basis)


func stand(f: Transform3D, at: Vector3, look: Vector3, what: String) -> void:
	stands.append([f * at, (f.basis * look).normalized(), what])


func build(c: D29City) -> void:
	city = c
	_rng.seed = 13
	for part: Callable in [_ghat, _latasil, _tank, _temple, _mosque, _court, _planetarium, _centre, _market, _bazaar, _under, _mall, _cafe, _sunflower, _zoo, _school, _views, _commerce, _parks, _open_places]:
		var t := Time.get_ticks_msec()
		part.call()
		if Time.get_ticks_msec() - t > 150:
			print("[D29Places] %s: %d ms" % [part.get_method(), Time.get_ticks_msec() - t])
		await get_tree().process_frame


# --- Uzan Bazar ---------------------------------------------------------------------------------------------------------------------

func _ghat() -> void:
	var s := D29Plan.site("ghat")
	var f := frame_of(s)      # z = towards the river
	ghat = f
	var half := D29City.c_("ghat_half")
	var low := D29City.c_("river")
	var g := shapes()
	g.frame = f
	var n := 9
	for i in n:
		var y := -(i + 1) * 0.27
		g.block("stone", Vector3(half * 2, 1.4, 0.62), Vector3(0, y - 0.7, i * 0.55 + 0.28))
	var end := n * 0.55
	city.solid_points(PackedVector3Array([f * Vector3(-half, 0, -0.2), f * Vector3(half, 0, -0.2), f * Vector3(-half, -n * 0.27, end), f * Vector3(half, -n * 0.27, end), f * Vector3(-half, -5, -0.2), f * Vector3(half, -5, -0.2), f * Vector3(-half, -5, end), f * Vector3(half, -5, end)]))
	hard(f, Vector3(half * 2 + 3, 12, 0.4), Vector3(0, 3, end - 0.5))
	for x: float in [-1.0, 1.0]:
		g.block("stone", Vector3(1.4, 5.6, end + 1.0), Vector3(x * (half + 0.7), -2.0, end / 2))
		hard(f, Vector3(1.4, 14, end + 1.0), Vector3(x * (half + 0.7), 3.0, end / 2))
		g.post("white", 0.28, 3.4, Vector3(x * (half + 0.7), 0.8, 0.4), 10)
		g.turned("white", Vector3(x * (half + 0.7), 4.2, 0.4), [[0.42, 0.0], [0.42, 0.12], [0.3, 0.2], [0.34, 0.45], [0.2, 0.68], [0.0, 0.86]], 12)
	g.bar("white", Vector3(-half - 0.7, 4.0, 0.4), Vector3(half + 0.7, 4.0, 0.4), 0.22)
	g.board(2, Vector3(3.2, 4.15, 0.3), Vector3(-3.2, 4.15, 0.3), 1.9)
	g.board(2, Vector3(-3.2, 4.15, 0.5), Vector3(3.2, 4.15, 0.5), 1.9)
	hard(f, Vector3(6.4, 1.9, 0.3), Vector3(0, 5.1, 0.4))
	# Benches and lamps along the promenade.
	for x in range(-3, 4):
		if x == 0:
			continue
		var at := Vector3(x * 7.4, 0, -3.4)
		g.block("wood", Vector3(1.7, 0.07, 0.42), at + Vector3.UP * 0.45)
		g.block("stone", Vector3(0.14, 0.45, 0.4), at + Vector3(-0.6, 0.22, 0))
		g.block("stone", Vector3(0.14, 0.45, 0.4), at + Vector3(0.6, 0.22, 0))
		hard(f, Vector3(1.7, 0.48, 0.42), at + Vector3.UP * 0.24)
		g.post("green", 0.06, 3.6, at + Vector3(1.6, 0, 0), 6)
		g.turned("white", at + Vector3(1.6, 3.6, 0), [[0.05, 0.0], [0.2, 0.1], [0.2, 0.3], [0.0, 0.42]], 8)
	# The fish market: an open hall with tin roofs.
	for k: float in [-1.0, 1.0]:
		var m := Vector3(k * 11.5, 0, -14.5)
		g.frame = f * Transform3D(Basis(Vector3.UP, PI / 2), m)
		g.gable("tin_red" if k < 0 else "tin", "tin", 9.0, 17.0, 3.7, 1.7, 0.9)
		g.block("stone", Vector3(9.6, 0.24, 17.6), Vector3(0, 0.04, 0))
		for z in 5:
			for x: float in [-4.3, 4.3]:
				g.post("steel", 0.08, 3.7, Vector3(x, 0, -8.0 + z * 4.0), 6)
		g.frame = f
		for x: float in [-6, -2, 2, 6]:
			for z: float in [-2.3, 1.9]:
				_fish(g, m + Vector3(x, 0.14, z), f)
	g.board(2, Vector3(-3.4, 2.6, -10.2), Vector3(3.4, 2.6, -10.2), 1.6)
	g.sign_(15, Vector3(-19.5, 3.0, -9.05), Vector3(-15.5, 3.0, -9.05), 1.0)
	g.sign_(15, Vector3(3.5, 3.0, -9.05), Vector3(7.5, 3.0, -9.05), 1.0)
	for x: float in [-3.5, 3.5]:
		g.post("bamboo", 0.07, 4.3, Vector3(x, 0, -10.25), 6)
	put(g, "Ghat", 420.0)
	for q: Array in [[Vector3(-17, 0, -10.2), Vector3(0, 0, -1), "talk"], [Vector3(-17, 0, -11.6), Vector3(0, 0, 1), "talk"], [Vector3(-9, 0, -14.4), Vector3(0, 0, 1), "stand"], [Vector3(6, 0, -14.4), Vector3(0, 0, 1), "stand"], [Vector3(14, 0, -14.4), Vector3(0, 0, 1), "stand"], [Vector3(16, 0, -10.0), Vector3(0, 0, -1), "stand"],
			[Vector3(4, 0, -1.2), Vector3(0, 0, 1), "stand"], [Vector3(-6, 0, -1.2), Vector3(0, 0, 1), "smoke"], [Vector3(9, 0, -1.4), Vector3(0.3, 0, 1), "phone"], [Vector3(-15, 0, -1.5), Vector3(0, 0, 1), "stand"]]:
		stand(f, q[0], q[1], q[2])
	# Boats: long wooden ones, and the ferry to the river island.
	var b := shapes()
	for q: Array in [[-half + 3.0, 9.0, 0.12, 8.4, "tin_green"], [-half + 7.0, 8.0, -0.1, 7.2, ""], [half - 5.0, 8.4, 0.2, 9.0, "tarp"], [half + 9.0, 10.0, 0.5, 8.0, ""], [-half - 12.0, 9.5, -0.35, 9.5, "tin"], [-half - 24.0, 12.0, -0.2, 8.0, ""], [half + 22.0, 9.0, 0.3, 9.0, "tarp"]]:
		b.frame = f * Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], low + 0.02, q[1]))
		_boat(b, q[3], q[4])
	b.frame = f * Transform3D(Basis(Vector3.UP, PI / 2 + 0.06), Vector3(2.0, low, 20.0))
	_ferry(b)
	put(b, "Boats", 500.0)
	for x: float in [-24, 24]:
		city.tree(f * Vector3(x, 0, -4.6))
	spots["ghat"] = f * Vector3(0, 0.05, -5.5)
	parked.append([f * Vector3(-3, 0.05, -27.0), f.basis.get_euler().y + PI / 2, "auto"])
	parked.append([f * Vector3(3, 0.05, -27.0), f.basis.get_euler().y + PI / 2, "scooter"])


func _fish(g: D29Shapes, at: Vector3, f: Transform3D) -> void:
	g.block("wood", Vector3(2.4, 0.08, 1.1), at + Vector3.UP * 0.72)
	g.block("wood", Vector3(2.2, 0.64, 0.9), at + Vector3.UP * 0.36)
	g.block("ice", Vector3(2.2, 0.05, 0.95), at + Vector3.UP * 0.78)
	hard(f, Vector3(2.4, 0.8, 1.1), at + Vector3.UP * 0.4)
	var keep := g.frame
	for i in 9:
		var l := _rng.randf_range(0.28, 0.55)
		g.frame = keep * Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.4, 0.4)) * Basis(Vector3.RIGHT, PI / 2), at + Vector3(-0.95 + i * 0.235, 0.84, _rng.randf_range(-0.15, 0.15)))
		g.turned("fish" if i % 3 else "pale", Vector3(0, -l / 2, 0), [[0.0, 0.0], [0.05, l * 0.2], [0.07, l * 0.45], [0.035, l * 0.8], [0.012, l * 0.86], [0.07, l]], 6)
	g.frame = keep
	g.turned("bamboo", at + Vector3(1.6, 0, 0.2), [[0.24, 0.0], [0.34, 0.28], [0.36, 0.3], [0.3, 0.27], [0.0, 0.24]], 10)


func _boat(g: D29Shapes, l: float, roof: String) -> void:
	var n := 8
	var rim: Array = []
	for i in n + 1:
		var t := float(i) / n * 2.0 - 1.0
		var w := 0.85 * sqrt(maxf(1.0 - pow(absf(t), 2.4), 0.0)) + 0.06
		rim.append([Vector3(-w, 0.42 + 0.55 * t * t, t * l / 2), Vector3(-w * 0.55, -0.12 + 0.35 * t * t, t * l / 2 * 0.93), Vector3(w * 0.55, -0.12 + 0.35 * t * t, t * l / 2 * 0.93), Vector3(w, 0.42 + 0.55 * t * t, t * l / 2)])
	for i in n:
		for k in 3:
			g.quad("wood", rim[i][k], rim[i][k + 1], rim[i + 1][k + 1], rim[i + 1][k], true)
		if i % 2 == 1:
			g.bar("wood", rim[i][0], rim[i][3], 0.12, 0.05)
	if roof != "":
		for k in 5:
			var a0 := PI * k / 5.0
			var a1 := PI * (k + 1) / 5.0
			g.quad(roof, Vector3(cos(a0) * 0.85, 0.5 + sin(a0) * 0.95, 1.3), Vector3(cos(a0) * 0.85, 0.5 + sin(a0) * 0.95, -1.3), Vector3(cos(a1) * 0.85, 0.5 + sin(a1) * 0.95, -1.3), Vector3(cos(a1) * 0.85, 0.5 + sin(a1) * 0.95, 1.3), true)


func _ferry(g: D29Shapes) -> void:
	for s: Array in [["blue", 0.0, 0.75, 2.3, 9.4], ["white", 0.75, 1.0, 2.5, 9.7]]:
		var p := PackedVector2Array()
		for q: Vector2 in [Vector2(-1, 0.72), Vector2(-1, -0.8), Vector2(-0.6, -0.96), Vector2(0.6, -0.96), Vector2(1, -0.8), Vector2(1, 0.72), Vector2(0.45, 0.92), Vector2(0, 1.02), Vector2(-0.45, 0.92)]:
			p.append(q * Vector2(s[3], s[4]))
		g.extrude(s[0], "wood", p, s[1] - 0.6, s[2])
	for z in 8:
		for x: float in [-2.2, 2.2]:
			g.post("white", 0.06, 2.3, Vector3(x, 1.0, -7.4 + z * 2.0), 6)
	for y: float in [1.5, 1.95]:
		for x: float in [-2.25, 2.25]:
			g.bar("green", Vector3(x, y, -7.4), Vector3(x, y, 6.6), 0.06)
	g.block("tin_green", Vector3(5.2, 0.12, 15.4), Vector3(0, 3.35, -0.4))
	g.block("white", Vector3(2.4, 1.9, 2.4), Vector3(0, 4.35, 4.6))
	g.block("dark", Vector3(2.44, 0.7, 2.0), Vector3(0, 4.7, 4.62))
	g.block("tin_red", Vector3(2.8, 0.1, 2.9), Vector3(0, 5.35, 4.6))
	for x: float in [-1, 1]:
		for k in 5:
			g.block("wood", Vector3(1.3, 0.08, 0.4), Vector3(x * 1.2, 1.45, -5.8 + k * 1.8))


# --- Latasil -----------------------------------------------------------------------------------------------------------------------------

func _latasil() -> void:
	var a: Dictionary = {}
	for e: Dictionary in D29Plan.d["areas"]:
		if e["k"] == "latasil":
			a = e
	var poly := D29Plan.flat(a["p"])
	var c := Vector2(-38, -4)
	var x := (poly[0] - poly[1]).normalized()        # along its northern side
	if x.x < 0.0:
		x = -x
	var f := Transform3D(Basis(Vector3(x.x, 0, x.y), Vector3.UP, Vector3(x.x, 0, x.y).cross(Vector3.UP)), Vector3(c.x, 0, c.y))   # z = south
	var g := shapes()
	# A low wall with bamboo on it round the ground, open at the gates.
	for i in poly.size():
		var p := Vector3(poly[i].x, 0, poly[i].y)
		var q := Vector3(poly[(i + 1) % poly.size()].x, 0, poly[(i + 1) % poly.size()].y)
		var n := maxi(1, roundi(p.distance_to(q) / 3.0))
		for k in n:
			var s := p.lerp(q, float(k) / n)
			var t := p.lerp(q, float(k + 1) / n)
			var m := f.affine_inverse() * ((s + t) / 2)
			if absf(m.x) < 5.0:
				continue
			var way := (t - s).normalized()
			var b := Basis(way, Vector3.UP, way.cross(Vector3.UP))
			if D29Centre.on():
				D29Centre.fence(g, s, t, b)
				city.solid(Vector3(s.distance_to(t), 1.65, 0.24), (s + t) / 2 + Vector3.UP * 0.82, b)
				continue
			g.box("cream", Vector3(s.distance_to(t) + 0.02, 0.7, 0.2), (s + t) / 2 + Vector3.UP * 0.35, b)
			g.box("red", Vector3(s.distance_to(t) + 0.02, 0.09, 0.28), (s + t) / 2 + Vector3.UP * 0.74, b)
			g.bar("steel", s + Vector3.UP * 1.25, t + Vector3.UP * 1.25, 0.05)
			g.bar("steel", s + Vector3.UP * 0.78, s + Vector3.UP * 1.25, 0.05)
			city.solid(Vector3(s.distance_to(t), 1.2, 0.24), (s + t) / 2 + Vector3.UP * 0.6, b)
	g.frame = f
	if D29Stage.on():      # Draft 29.3: the big one, like that of a concert
		stage = f * Transform3D(Basis(Vector3.UP, PI), Vector3(-2.0, 0, 36.5))
		ring = stage * Vector3(0, D29Stage.UP, 2.6)
		var big := D29Stage.new()
		add_child(big)
		big.build(self, stage)
	else:
		_small_stage(g, f)
	g.frame = f
	# The gate in the north: bamboo towers, a beam with the name, big jaapis.
	g.frame = f
	for z0: float in [-43.0 if D29Grounds.on() else -45.5]:
		for s: float in [-1.0, 1.0]:
			for dx: float in [0.0, 1.2]:
				for dz: float in [0.0, 1.0]:
					g.bar("bamboo", Vector3(s * (4.0 + dx), 0, z0 + dz), Vector3(s * (4.0 + dx * 0.8), 6.0, z0 + dz), 0.13)
			for y in 5:
				g.bar("bamboo", Vector3(s * 4.0, 0.6 + y * 1.1, z0), Vector3(s * 5.2, 1.7 + y * 1.0, z0), 0.07)
				g.bar("bamboo", Vector3(s * 5.2, 0.6 + y * 1.1, z0), Vector3(s * 4.0, 1.7 + y * 1.0, z0), 0.07)
			hard(f, Vector3(1.5, 6, 1.2), Vector3(s * 4.6, 3, z0 + 0.5))
			_jaapi(g, Vector3(s * 4.6, 6.7, z0 - 0.1), 0.95, PI)
			g.gamosa(Vector3(s * 4.95, 5.2, z0 - 0.12), Vector3(s * 4.2, 5.2, z0 - 0.12), 2.2)
		g.block("fresh", Vector3(8.2, 1.7, 0.16), Vector3(0, 5.5, z0 + 0.5))
		g.board(0, Vector3(3.6, 4.7, z0 + 0.4), Vector3(-3.6, 4.7, z0 + 0.4), 1.6)
		g.board(4, Vector3(-3.6, 4.7, z0 + 0.6), Vector3(3.6, 4.7, z0 + 0.6), 1.6)
		hard(f, Vector3(8.2, 1.7, 0.3), Vector3(0, 5.5, z0 + 0.5))
	# Stalls on both sides, people before them.
	var kinds := ["sweets", "gamosa", "toys", "tea", "hats", "sweets"]
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var t := Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * 45.0, 0, -27.0 + k * 7.4 + s * 1.5))
			if not Geometry2D.is_point_in_polygon(Vector2((f * t.origin).x, (f * t.origin).z), poly):
				continue
			stall(g, f, t, kinds[(k + (3 if s > 0 else 0)) % 6], ["fresh", "yellow", "green", "blue", "orange", "pink"][(k * 2 + (1 if s > 0 else 0)) % 6])
			var w := f * t
			stand(w, Vector3(0.6, 0, 2.6), Vector3(0, 0, -1), "stand")
			if k % 2 == 0:
				stand(w, Vector3(-0.9, 0, 3.0), Vector3(1, 0, 0), "talk")
				stand(w, Vector3(0.3, 0, 3.6), Vector3(-1, 0, 0.3), "talk")
	# Lights on poles, all across the ground.
	for x_ in range(-2, 3):
		for z in range(-1, 2):
			var p := Vector3(x_ * 20.0, 0, z * 21.0 - 9.0)
			if x_ == 0 and z != -1 or z == 1 and absi(x_) < 2:
				continue
			g.bar("bamboo", p, p + Vector3.UP * 6.2, 0.11)
			hard(f, Vector3(0.16, 6, 0.16), p + Vector3.UP * 3)
			for q: Vector3 in [Vector3(20, 0, 0), Vector3(0, 0, 21)]:
				var a_ := p + Vector3.UP * 6.1
				var b_ := p + q + Vector3.UP * 6.1
				if p.x + q.x > 41.0 or p.z + q.z > 13.0:
					continue
				g.wire("dark", a_, b_, 0.55, 0.012, 8)
				for i in 11:
					var u := (i + 1) / 12.0
					var at := a_.lerp(b_, u) + Vector3.DOWN * (0.55 * 4.0 * u * (1.0 - u) + 0.08)
					if i % 2:
						g.block("glowing", Vector3.ONE * 0.1, at)
					else:
						g.tri(["fresh", "yellow", "green", "white"][i / 2 % 4], at + Vector3(-0.17, 0.06, 0), at + Vector3(0, -0.34, 0), at + Vector3(0.17, 0.06, 0))
						g.tri(["fresh", "yellow", "green", "white"][i / 2 % 4], at + Vector3(0.17, 0.06, 0), at + Vector3(0, -0.34, 0), at + Vector3(-0.17, 0.06, 0))
	put(g, "Latasil", 420.0)
	if D29Stage.on():      # those who watch: rows round the runway, back to the sound desk
		for row in 7:
			for k in 9:
				var p := Vector3((k - 4) * 2.3 + _rng.randf_range(-0.7, 0.7), 0, D29Stage.DEEP + 12.6 + row * 2.0 + _rng.randf_range(-0.5, 0.5))
				if row < 3 and k < 4:
					p = Vector3((1.0 if k % 2 else -1.0) * (5.6 + k * 2.4 + row * 1.4), 0, D29Stage.DEEP + 4.4 + row * 2.2)
				if absf(p.x - 9.5) < 3.4 and p.z > D29Stage.DEEP + 21.0:
					continue
				stand(stage, p, Vector3(-p.x * 0.4, 0, 1.0 - p.z), "phone" if (row * 9 + k) % 5 == 0 else "stand")
	for k in 0 if D29Stage.on() else 14:
		var w := lerpf(-1.25, 1.25, k / 13.0)
		var r := 11.5 + (k % 3) * 1.1
		var p := Vector3(sin(w) * r, 0, 9.0 - cos(w) * r)
		stand(f, p, Vector3(0, 0, 9.0) - p, "stand" if k % 4 else "phone")
	if D29Grounds.on():      # Draft 30: as it is there
		D29Grounds.new().hold(self).latasil(self, f, poly)
	for k in 0 if D29Grounds.on() else 14:
		var p := poly[k % poly.size()].lerp(poly[(k + 1) % poly.size()], 0.5)
		var o := (p - c).normalized() * -5.0
		if poly[k % poly.size()].distance_to(poly[(k + 1) % poly.size()]) > 14.0:
			for u: float in [0.12, 0.34, 0.66, 0.88]:
				var q := poly[k % poly.size()].lerp(poly[(k + 1) % poly.size()], u) + o * 0.6
				var own := f.affine_inverse() * Vector3(q.x, 0, q.y)
				if absf(own.x) > (27.0 if D29Stage.on() and own.z > 15.0 else 9.0):
					city.tree(Vector3(q.x, 0, q.y))
	spots["latasil"] = f * Vector3(0, 0.05, -38.0)
	parked.append([f * Vector3(9, 0.05, -50.5), atan2(-f.basis.x.x, -f.basis.x.z), "auto"])
	parked.append([f * Vector3(13.5, 0.05, -50.4), atan2(-f.basis.x.x, -f.basis.x.z), "motorbike"])


## The hat: straw with a red pattern and a point.
func _jaapi(g: D29Shapes, at: Vector3, r: float, turn := 0.0) -> void:
	var keep := g.frame
	g.frame = keep * Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI / 2), at)
	g.turned("bamboo", Vector3.ZERO, [[r, 0.0], [r * 0.93, 0.05], [r * 0.4, 0.14]], 18)
	g.turned("fresh", Vector3.ZERO, [[r * 0.98, 0.035], [r * 0.9, 0.065], [r * 0.82, 0.07]], 18)
	g.turned("fresh", Vector3(0, 0.13, 0), [[r * 0.42, 0.0], [r * 0.3, 0.12 * r], [r * 0.16, 0.42 * r], [0.0, 0.62 * r]], 12)
	for k in 8:
		var d := Vector3(cos(TAU * k / 8), 0, sin(TAU * k / 8))
		var s := d.cross(Vector3.UP) * r * 0.08
		var y := Vector3.UP
		g.quad("green" if k % 2 else "fresh", d * r * 0.76 + y * 0.095, d * r * 0.62 - s + y * 0.12, d * r * 0.48 + y * 0.14, d * r * 0.62 + s + y * 0.12, true)
	g.frame = keep


## A stall: table, roof of cloth on bamboo, goods. Its front looks along z of `t` (in the frame `f`).
func stall(g: D29Shapes, f: Transform3D, t: Transform3D, kind: String, cloth: String) -> void:
	var keep := g.frame
	g.frame = f * t
	for x: float in [-1.45, 1.45]:
		g.bar("bamboo", Vector3(x, 0, -0.95), Vector3(x, 2.35, -0.95), 0.08)
		g.bar("bamboo", Vector3(x, 0, 0.95), Vector3(x, 2.75, 0.95), 0.08)
	g.quad(cloth, Vector3(-1.75, 2.7, 1.5), Vector3(1.75, 2.7, 1.5), Vector3(1.75, 2.33, -1.2), Vector3(-1.75, 2.33, -1.2), true)
	for k in 7:
		g.quad(cloth if k % 2 else "white", Vector3(-1.75 + k * 0.5, 2.44, 1.52), Vector3(-1.25 + k * 0.5, 2.44, 1.52), Vector3(-1.25 + k * 0.5, 2.7, 1.5), Vector3(-1.75 + k * 0.5, 2.7, 1.5), true)
	g.block("wood", Vector3(2.8, 0.06, 1.0), Vector3(0, 0.86, 0.35))
	g.block(cloth, Vector3(2.76, 0.8, 0.04), Vector3(0, 0.44, 0.83))
	g.block("wood", Vector3(2.7, 0.8, 0.8), Vector3(0, 0.42, 0.36))
	city.solid(Vector3(2.8, 0.92, 1.0), f * t * Vector3(0, 0.46, 0.35), f.basis * t.basis)
	match kind:
		"sweets", "veg", "fruit":
			for k in 8:
				var at := Vector3(-1.15 + (k % 4) * 0.76, 0.89, 0.1 + (k / 4) * 0.45)
				g.turned("steel" if kind == "sweets" else "bamboo", at, [[0.2, 0.0], [0.27, 0.07], [0.24, 0.06], [0.0, 0.05]], 10)
				var col: String = (["straw", "white", "orange", "terra", "yellow", "wood"] if kind == "sweets" else ["green", "fresh", "orange", "leaf", "yellow", "pink"])[k % 6]
				g.turned(col, at + Vector3.UP * 0.05, [[0.22, 0.0], [0.16, 0.09], [0.07, 0.17], [0.0, 0.19]], 8)
		"gamosa":
			for k in 6:
				g.gamosa(Vector3(-1.25 + k * 0.44, 2.25, -0.85), Vector3(-0.9 + k * 0.44, 2.25, -0.85), 1.15)
				g.block("white", Vector3(0.36, 0.05 + 0.05 * (k % 3), 0.5), Vector3(-1.15 + k * 0.46, 0.93 + 0.025 * (k % 3), 0.35))
				g.block("fresh", Vector3(0.36, 0.06 + 0.05 * (k % 3), 0.07), Vector3(-1.15 + k * 0.46, 0.93 + 0.025 * (k % 3), 0.5))
		"tea":
			g.turned("steel", Vector3(-0.8, 0.89, 0.3), [[0.2, 0.0], [0.24, 0.15], [0.2, 0.32], [0.08, 0.36], [0.0, 0.4]], 12)
			g.turned("dark", Vector3(-0.1, 0.89, 0.3), [[0.17, 0.0], [0.19, 0.2], [0.1, 0.27], [0.0, 0.29]], 12)
			for k in 10:
				g.turned("terra", Vector3(0.45 + (k % 5) * 0.16, 0.89, 0.15 + (k / 5) * 0.2), [[0.03, 0.0], [0.045, 0.09], [0.035, 0.085], [0.0, 0.07]], 7)
			g.block("wood", Vector3(2.2, 0.05, 0.3), Vector3(0, 0.44, 2.0))
			g.block("wood", Vector3(0.08, 0.42, 0.26), Vector3(-0.9, 0.21, 2.0))
			g.block("wood", Vector3(0.08, 0.42, 0.26), Vector3(0.9, 0.21, 2.0))
			city.solid(Vector3(2.2, 0.46, 0.3), f * t * Vector3(0, 0.23, 2.0), f.basis * t.basis)
		"hats":
			for k in 5:
				_jaapi(g, Vector3(-1.1 + k * 0.55, 1.75, -0.9), 0.25)
			for k in 3:
				_jaapi(g, Vector3(-0.8 + k * 0.8, 1.12, 0.3), 0.3)
		"toys":
			for k in 12:
				var at := Vector3(-1.2 + (k % 6) * 0.48, 0.89, 0.12 + (k / 6) * 0.42)
				g.block(["fresh", "yellow", "blue", "green"][k % 4], Vector3(0.2, 0.13, 0.12), at + Vector3.UP * 0.1)
				g.turned(["yellow", "blue", "pink", "white"][k % 4], at + Vector3.UP * 0.16, [[0.06, 0.0], [0.08, 0.08], [0.0, 0.16]], 7)
			for k in 5:
				g.turned(["fresh", "yellow", "blue", "green", "pink"][k], Vector3(-1.5, 2.6 + (k % 3) * 0.32, 1.1 + (k % 2) * 0.3), [[0.0, 0.0], [0.12, 0.08], [0.17, 0.22], [0.1, 0.36], [0.0, 0.4]], 9)
	g.frame = keep


## The first stage of Draft 29: bamboo and thatch.
func _small_stage(g: D29Shapes, f: Transform3D) -> void:
	# The stage in the south, looking north.
	var st := f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 25.0))     # its z = towards the people
	stage = st
	ring = f * Vector3(0, 0, 9.0)
	g.frame = st
	g.block("wood", Vector3(16, 1.1, 9), Vector3(0, 0.55, 0))
	g.block("fresh", Vector3(16.1, 1.0, 0.06), Vector3(0, 0.52, 4.53))
	hard(st, Vector3(16, 1.1, 9), Vector3(0, 0.55, 0))
	for k in 4:
		g.block("wood", Vector3(2.0, 0.28, 0.4), Vector3(-6.6, 0.14 + k * 0.27, 6.0 - k * 0.4))
	city.solid_points(PackedVector3Array([st * Vector3(-7.6, 0, 6.3), st * Vector3(-5.6, 0, 6.3), st * Vector3(-7.6, 1.1, 4.5), st * Vector3(-5.6, 1.1, 4.5), st * Vector3(-7.6, 0, 4.5), st * Vector3(-5.6, 0, 4.5)]))
	g.block("straw", Vector3(15.4, 5.0, 0.2), Vector3(0, 3.6, -4.2))
	hard(st, Vector3(15.4, 5.0, 0.3), Vector3(0, 3.6, -4.2))
	g.board(0, Vector3(-4.6, 2.5, -4.05), Vector3(4.6, 2.5, -4.05), 2.7)
	for x_: float in [-7.8, 7.8]:
		for z: float in [-4.2, 4.2]:
			g.bar("bamboo", Vector3(x_, 0, z), Vector3(x_, 6.4, z), 0.16)
			hard(st, Vector3(0.2, 6.4, 0.2), Vector3(x_, 3.2, z))
	g.frame = st * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
	g.gable("straw", "straw", 9.4, 16.4, 6.3, 2.0, 0.7)     # thatch over the whole stage, its ridge along the front
	g.frame = st
	for k in 7:
		var x_ := -6.6 + k * 2.2
		_jaapi(g, Vector3(x_, 5.55, -4.0), 0.36 if k % 2 else 0.48)
		if k < 6:
			g.gamosa(Vector3(x_ + 0.85, 6.15, 4.3), Vector3(x_ + 1.35, 6.15, 4.3), 0.95)
	for x_: float in [-7.0, 7.0]:
		g.block("window", Vector3(0.9, 1.7, 0.7), Vector3(x_, 1.95, 3.8))
		g.block("steel", Vector3(0.7, 0.6, 0.04), Vector3(x_, 2.3, 4.17))
		hard(st, Vector3(0.9, 1.7, 0.7), Vector3(x_, 1.95, 3.8))


# --- the tank ------------------------------------------------------------------------------------------------------------------------------------

func _tank() -> void:
	for e: Dictionary in D29Plan.d["areas"]:
		if not e["k"] in ["tank", "pond"]:
			continue
		var p := D29Plan.flat(e["p"])
		city.water(p, -1.15, Config.value("d29_city", "tank_color"), Vector2(0.004, 0.003), 0.25).name = "Dighalipukhuri" if e["k"] == "tank" else "Jorpukhuri"
		var g := shapes()
		var clock := Geometry2D.is_polygon_clockwise(p)
		var since := 0.0
		for i in p.size():
			var a := Vector3(p[i].x, 0, p[i].y)
			var b := Vector3(p[(i + 1) % p.size()].x, 0, p[(i + 1) % p.size()].y)
			var l := a.distance_to(b)
			var way := (b - a).normalized()
			g.quad("stone", a + Vector3.DOWN * 3, b + Vector3.DOWN * 3, b, a, true)
			var bas := Basis(way, Vector3.UP, way.cross(Vector3.UP))
			city.solid(Vector3(l + 0.2, 1.1, 0.24), (a + b) / 2 + Vector3.UP * 0.55, bas)
			var in_ := way.cross(Vector3.UP) * (1.0 if clock else -1.0)
			city.solid(Vector3(l + 0.2, 9.0, 0.24), (a + b) / 2 + Vector3.UP * 5.6 - in_ * 0.3, bas)
			if D29Centre.on():      # Draft 29.7: bricks, grey pillars, black bars
				D29Centre.railing(g, a, b, bas, "brick", "stone", "dark", 2.6)
			else:
				g.box("cream", Vector3(l + 0.05, 0.4, 0.26), (a + b) / 2 + Vector3.UP * 0.2, bas)
			for y: float in ([] if D29Centre.on() else [0.7, 1.05]):
				g.bar("green", a + Vector3.UP * y, b + Vector3.UP * y, 0.05)
			var n := maxi(1, int(l / 2.4))
			for k in (0 if D29Centre.on() else n):
				g.bar("green", a.lerp(b, float(k) / n) + Vector3.UP * 0.4, a.lerp(b, float(k) / n) + Vector3.UP * 1.05, 0.06)
			since += l
			if l > 30.0:
				for k in int(l / 19.0):
					var q := a.lerp(b, (k + 0.6) / int(l / 19.0))
					for s: float in [2.6, -2.6]:
						var o := q + way.cross(Vector3.UP) * s
						if not Geometry2D.is_point_in_polygon(Vector2(o.x, o.z), p) and city.on_road(o) < -1.0 and D29Plan.deck_height(o, 3.0) < 0.0:
							city.tree(o)
							stands.append([o + way * 2.4, (q - o).normalized(), ["stand", "phone", "smoke"][k % 3]])
		put(g, "Tank", 420.0)


# --- temples and mosque: seen from the street, shut -------------------------------------------------------------------------------------------------

func _temple() -> void:
	_shrine(D29Plan.site("temple"), 1.0, "Temple")
	_shrine(D29Plan.site("shrine"), 0.52, "Shrine")


## A beehive tower over a small hall with a sloping roof, in white and red; no figures, no writing.
func _shrine(s: Dictionary, k: float, n: String) -> void:
	if s.is_empty():
		return
	var f := frame_of(s)
	var g := shapes()
	g.frame = Transform3D(f.basis.scaled(Vector3.ONE * k), f.origin)
	g.block("stone", Vector3(13, 0.7, 16), Vector3(0, 0.35, -0.8))
	for i in 3:
		g.block("stone", Vector3(4, 0.24, 0.5), Vector3(0, 0.12 + i * 0.22, 8.4 - i * 0.4))
	g.block("white", Vector3(6.4, 4.2, 6.4), Vector3(0, 2.8, -4.6))
	for y: float in [0.95, 4.75]:
		g.block("red", Vector3(6.8, 0.35, 6.8), Vector3(0, y, -4.6))
	for x in 3:
		g.block("red", Vector3(0.3, 3.6, 6.6), Vector3(-2.4 + x * 2.4, 2.8, -4.6))
	g.turned("white", Vector3(0, 4.9, -4.6), [[3.1, 0.0], [3.2, 0.7], [3.05, 1.8], [2.6, 3.1], [1.9, 4.3], [1.05, 5.2], [0.6, 5.5]], 16)
	for i in 8:
		var d := Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8))
		var line := [[3.24, 0.4], [3.08, 1.8], [2.64, 3.1], [1.94, 4.3], [1.1, 5.2]]
		for j in 4:
			g.bar("red", Vector3(0, 4.9 + line[j][1], -4.6) + d * line[j][0], Vector3(0, 4.9 + line[j + 1][1], -4.6) + d * line[j + 1][0], 0.16)
	g.turned("gold", Vector3(0, 10.3, -4.6), [[0.75, 0.0], [0.8, 0.15], [0.35, 0.3], [0.5, 0.65], [0.3, 0.95], [0.12, 1.1], [0.2, 1.3], [0.05, 1.6], [0.0, 2.1]], 12)
	# The hall before it: open pillars, a red tin roof.
	for x: float in [-3.4, 3.4]:
		for z in 4:
			g.post("white", 0.22, 3.1, Vector3(x, 0.7, -0.6 + z * 2.4), 10)
			g.block("red", Vector3(0.6, 0.25, 0.6), Vector3(x, 0.82, -0.6 + z * 2.4))
			g.block("red", Vector3(0.6, 0.2, 0.6), Vector3(x, 3.7, -0.6 + z * 2.4))
	g.gable("tin_red", "white", 7.4, 8.6, 3.85, 2.0, 0.6, Vector3(0, 0, 3.0))
	g.block("dark", Vector3(1.9, 2.7, 0.1), Vector3(0, 2.05, -1.36))
	for x: float in [-1.1, 1.1]:
		g.block("gold", Vector3(0.14, 2.8, 0.16), Vector3(x, 2.1, -1.34))
	for i in 9:      # marigold strings over the entrance
		g.turned("orange", Vector3(-3.0 + i * 0.75, 3.35 - 0.25 * sin(PI * fposmod(i * 0.5, 1.0)), 7.1), [[0.0, 0.0], [0.13, 0.1], [0.13, 0.2], [0.0, 0.3]], 7)
	for x: float in [-1.0, 1.0]:       # a low wall, a gateway
		g.block("cream", Vector3(5.4, 1.1, 0.22), Vector3(x * 5.7, 0.55, 9.4))
		g.block("cream", Vector3(0.22, 1.1, 18.0), Vector3(x * 8.4, 0.55, 0.4))
		g.block("white", Vector3(0.7, 3.0, 0.7), Vector3(x * 2.9, 1.5, 9.4))
		g.turned("red", Vector3(x * 2.9, 3.0, 9.4), [[0.5, 0.0], [0.4, 0.3], [0.15, 0.55], [0.0, 0.8]], 10)
	put(g, n, 420.0)
	hard(f, Vector3(17.0, 1.1, 0.3) * k, Vector3(0, 0.55, 9.4) * k)
	hard(f, Vector3(13.4, 8, 17) * k, Vector3(0, 4, 0.4) * k, true)
	spots[n.to_lower()] = f * Vector3(0, 0.05, 10.8 * k + 0.6)
	stand(f, Vector3(-2.2, 0, 10.4 * k), Vector3(0, 0, -1), "stand")
	stand(f, Vector3(3.4, 0, 10.6 * k), Vector3(-1, 0, 0), "talk")
	stand(f, Vector3(2.2, 0, 10.6 * k), Vector3(1, 0, 0), "talk")


func _mosque() -> void:
	var s := D29Plan.site("mosque")
	if s.is_empty():
		return
	var f := frame_of(s)
	var g := shapes()
	g.frame = f
	g.block("stone", Vector3(19, 0.5, 15), Vector3(0, 0.25, -2))
	g.block("white", Vector3(17, 6.4, 12), Vector3(0, 3.7, -3))
	g.block("green", Vector3(17.4, 0.3, 12.4), Vector3(0, 6.9, -3))
	g.block("green", Vector3(17.2, 0.16, 12.2), Vector3(0, 3.9, -3))
	for i in 5:      # pointed arches
		var x := -6.4 + i * 3.2
		var top := 3.1 if i != 2 else 3.6
		g.block("window", Vector3(1.7, top - 0.9, 0.1), Vector3(x, 0.5 + (top - 0.9) / 2, 3.03))
		for e: float in [-1.0, 1.0]:
			g.quad("window", Vector3(x - 0.85, top - 0.4, 3.08), Vector3(x + 0.85, top - 0.4, 3.08), Vector3(x + 0.02, top + 0.55, 3.08), Vector3(x - 0.02, top + 0.55, 3.08))
			g.bar("green", Vector3(x + e * 0.98, 0.5, 3.1), Vector3(x + e * 0.98, top - 0.4, 3.1), 0.14)
			g.bar("green", Vector3(x + e * 0.98, top - 0.4, 3.1), Vector3(x, top + 0.75, 3.1), 0.14)
		g.block("window", Vector3(1.0, 1.3, 0.1), Vector3(x, 5.5, 3.03))
	for i in 12:
		g.turned("white", Vector3(-8.2 + i * 1.49, 7.05, 2.9), [[0.3, 0.0], [0.3, 0.3], [0.14, 0.55], [0.0, 0.75]], 6)
	g.post("white", 3.1, 1.4, Vector3(0, 7.0, -3), 20)
	var dome := [[3.1, 0.0], [3.45, 0.7], [3.4, 1.6], [2.8, 2.7], [1.7, 3.6], [0.6, 4.2], [0.0, 4.5]]
	g.turned("green", Vector3(0, 8.3, -3), dome, 20)
	g.turned("gold", Vector3(0, 12.7, -3), [[0.18, 0.0], [0.28, 0.3], [0.08, 0.55], [0.16, 0.8], [0.03, 1.1], [0.0, 1.8]], 8)
	for x: float in [-9.3, 9.3]:
		g.post("white", 1.05, 13.0, Vector3(x, 0.4, 2.0), 12, 0.85)
		for y: float in [5.0, 9.2, 13.2]:
			g.post("green", 1.4, 0.3, Vector3(x, y, 2.0), 12)
		g.post("white", 0.7, 2.2, Vector3(x, 13.4, 2.0), 10)
		g.turned("green", Vector3(x, 15.6, 2.0), [[0.85, 0.0], [0.95, 0.3], [0.7, 0.9], [0.0, 1.6]], 12)
	for x: float in [-1.0, 1.0]:
		g.block("white", Vector3(7.8, 1.3, 0.24), Vector3(x * 6.9, 0.65, 8.6))
		g.block("green", Vector3(7.8, 0.12, 0.34), Vector3(x * 6.9, 1.34, 8.6))
	put(g, "Mosque", 460.0)
	hard(f, Vector3(21.4, 1.4, 0.3), Vector3(0, 0.7, 8.6))
	hard(f, Vector3(21, 8, 15), Vector3(0, 4, -1.6), true)
	spots["mosque"] = f * Vector3(0, 0.05, 10.0)


# --- background ----------------------------------------------------------------------------------------------------------------------------------------

func _area(k: String) -> PackedVector2Array:
	for e: Dictionary in D29Plan.d["areas"]:
		if e["k"] == k:
			return D29Plan.flat(e["p"])
	return PackedVector2Array()


## A big house over a polygon: storeys with bays, bands between them. Nobody gets in or on it.
func _big(g: D29Shapes, p: PackedVector2Array, floors: int, high: float, wall: String, band: String, bay: float, lid := "stone") -> void:
	var top := floors * high
	g.extrude(wall, lid, p, 0.0, top)
	for e: Array in D29City._edges(p):
		var a: Vector3 = e[0]
		var way: Vector3 = e[1]
		var out: Vector3 = e[2]
		var n := maxi(1, roundi(float(e[3]) / bay))
		var w: float = e[3] / n
		var b := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		for y in floors + 1:
			g.box(band, Vector3(float(e[3]) + 0.5, 0.35, 0.5), a + way * float(e[3]) / 2 + Vector3.UP * (y * high if y > 0 else 0.4) + out * 0.1, b)
		g.box(wall, Vector3(e[3], 1.0, 0.25), a + way * float(e[3]) / 2 + Vector3.UP * (top + 0.5) - out * 0.12, b)
		for i in n:
			var m := a + way * (i + 0.5) * w
			g.box(band, Vector3(0.45, top, 0.4), a + way * i * w + Vector3.UP * top / 2 + out * 0.12, b)
			for y in floors:
				if w > 2.0:
					g.box("window", Vector3(w * 0.5, high * 0.52, 0.08), m + Vector3.UP * (y * high + high * 0.52) + out * 0.02, b)
					g.box("white", Vector3(w * 0.5, 0.06, 0.12), m + Vector3.UP * (y * high + high * 0.52) + out * 0.04, b)
					g.box("white", Vector3(0.06, high * 0.52, 0.12), m + Vector3.UP * (y * high + high * 0.52) + out * 0.04, b)
	for q: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(p):
		var pts := PackedVector3Array()
		for v in q:
			pts.append(Vector3(v.x, 0, v.y))
			pts.append(Vector3(v.x, 26, v.y))
		city.solid_points(pts)


## The corner of the story (Rajgarh Road, Commerce Point, the railway) and the two parks (Draft 29.5).
func _commerce() -> void:
	var c := D29Commerce.new()
	c.name = "Commerce"
	add_child(c)
	c.build(self)


func _parks() -> void:
	var c := D29Parks.new()
	c.name = "Parks"
	add_child(c)
	c.build(self)
	if D42Park.there():      # Draft 42
		var d := D42Park.new()
		d.name = "LuitGarden"
		add_child(d)
		d.build(self)


## Sarania Hill with the Gandhi Mandap, Belle View Point (Draft 29.4).
func _views() -> void:
	var v := D29Views.new()
	v.name = "Views"
	add_child(v)
	v.build(self)


func _court() -> void:
	var p := _area("court")
	if p.is_empty():
		return
	if Config.has_value("d29_places", "after_photos") and bool(Config.value("d29_places", "after_photos")):
		D29Facades.court(self, p)
		return
	var g := shapes()
	_big(g, p, 3, 4.4, "cream", "terra", 4.2)
	put(g, "Court", 500.0)


## Draft 29.7: the grounds of the planetarium and what stands round it and round the field.
func _centre() -> void:
	if D29Centre.on() and dome != Transform3D():
		var c := D29Centre.new()
		c.name = "Centre"
		add_child(c)
		c.build(self)


## Draft 29.7: the house with the cafe before Ganeshguri.
func _cafe() -> void:
	var s := D29Plan.site("times")
	if D29Cafe.on() and not s.is_empty():
		D29Cafe.build(self, frame_of(s))


## Draft 30: the restaurant in Panbazar.
func _sunflower() -> void:
	var s := D29Plan.site("sunflower")
	if D29Sunflower.on() and not s.is_empty():
		D29Sunflower.build(self, frame_of(s))


func _planetarium() -> void:
	var p := _area("planetarium")
	if p.is_empty():
		return
	var g := shapes()
	var mid := Vector2.ZERO
	var round_ := Rect2(p[0], Vector2.ZERO)
	for q in p:
		round_ = round_.expand(q)
	mid = round_.get_center()
	var c := Vector3(mid.x + 1.0, 0, mid.y + 8.0)
	for i in (0 if D29Centre.on() else p.size()):
		var a := Vector3(p[i].x, 0, p[i].y)
		var b := Vector3(p[(i + 1) % p.size()].x, 0, p[(i + 1) % p.size()].y)
		var way := (b - a).normalized()
		var bas := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		g.box("cream", Vector3(a.distance_to(b), 1.5, 0.2), (a + b) / 2 + Vector3.UP * 0.75, bas)
		g.box("terra", Vector3(a.distance_to(b), 0.12, 0.34), (a + b) / 2 + Vector3.UP * 1.55, bas)
		city.solid(Vector3(a.distance_to(b), 24, 0.24), (a + b) / 2 + Vector3.UP * 12, bas)
	if Config.has_value("d29_places", "after_photos") and bool(Config.value("d29_places", "after_photos")):
		if not g.empty():
			put(g, "PlanetariumWall", 420.0)
		dome = Transform3D(Basis(), c + Vector3(0, 0, -6))
		D29Facades.planetarium(self, dome)
		return
	g.post("cream", 13.0, 5.4, c, 32)
	g.post("terra", 13.6, 0.5, c + Vector3.UP * 5.3, 32)
	g.post("terra", 13.4, 0.6, c, 32)
	for i in 24:
		var d := Vector3(cos(TAU * i / 24), 0, sin(TAU * i / 24))
		g.post("white", 0.3, 5.3, c + d * 14.2, 8)
		g.box("window", Vector3(1.5, 2.6, 0.1), c + d.rotated(Vector3.UP, TAU / 48) * 13.0 + Vector3.UP * 2.6, Basis(Vector3.UP, -TAU * i / 24 + PI / 2 + TAU / 48))
	g.post("cream", 14.8, 0.45, c + Vector3.UP * 5.1, 32)
	var line: Array = []
	for k in 10:
		var t := k / 9.0 * PI / 2
		line.append([11.5 * cos(t), 11.0 * sin(t)])
	g.turned("pale", c + Vector3.UP * 5.6, line, 32)
	for i in 12:
		for k in 8:
			var d := Vector3(cos(TAU * i / 12), 0, sin(TAU * i / 12))
			g.bar("steel", c + d * float(line[k][0]) + Vector3.UP * (5.62 + line[k][1]), c + d * float(line[k + 1][0]) + Vector3.UP * (5.62 + line[k + 1][1]), 0.1)
	put(g, "Planetarium", 500.0)
	for q: Vector3 in [c + Vector3(-8, 0, -40), c + Vector3(4, 0, -48), c + Vector3(20, 0, 18), c + Vector3(-14, 0, 28)]:
		city.tree(q)


# --- Ganeshguri ------------------------------------------------------------------------------------------------------------------------------------------

func _market() -> void:
	_halls("market", 3)


## The market of Uzan Bazar, two streets behind the ghat.
func _bazaar() -> void:
	_halls("bazaar", 2)


## The school of Panbazar (Draft 29.2).
func _school() -> void:
	if D29School.on():
		var s := D29School.new()
		add_child(s)
		s.build(self)


func _halls(n: String, name_: int) -> void:
	var s := D29Plan.site(n)
	if s.is_empty():
		return
	var f := frame_of(s)
	var g := shapes()
	g.frame = f
	for x: float in [-6.4, 6.4]:       # two halls, a lane between them
		g.frame = f * Transform3D(Basis(), Vector3(x, 0, -1.0))
		g.gable("tin_green" if x < 0 else "tin", "tin", 9.4, 16.0, 3.8, 1.8, 0.8)
		for z in 5:
			for e: float in [-4.5, 4.5]:
				g.post("steel", 0.08, 3.8, Vector3(e, 0, -7.6 + z * 3.8), 6)
		g.frame = f
		for z in 4:
			for e: float in [-1.0, 1.0]:
				var t := Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3(x + e * 1.2, 0, -7.2 + z * 4.0))
				_heap(g, f, t, ["veg", "fruit", "betel", "veg"][(z + int(e > 0)) % 4])
	for k in 3:
		stand(f, Vector3(0.7 - k * 0.2, 0, -5.0 + k * 5.0), Vector3(1 if k % 2 else -1, 0, 0), ["stand", "talk", "stand"][k])
	stand(f, Vector3(-0.6, 0, 0.3), Vector3(1, 0, 0), "talk")
	stand(f, Vector3(-2.0, 0, 9.6), Vector3(1, 0, 0.2), "talk")
	stand(f, Vector3(-0.8, 0, 9.8), Vector3(-1, 0, 0), "talk")
	for x: float in [-3.2, 3.2]:
		g.bar("steel", Vector3(x, 0, 9.4), Vector3(x, 5.0, 9.4), 0.14)
	g.board(name_, Vector3(-3.1, 3.4, 9.5), Vector3(3.1, 3.4, 9.5), 1.7)
	put(g, n.capitalize(), 300.0)
	spots[n] = f * Vector3(0, 0.05, 12.0)


## Goods on the ground on a sheet, or on a low table, before the vendor.
func _heap(g: D29Shapes, f: Transform3D, t: Transform3D, kind: String) -> void:
	var keep := g.frame
	g.frame = f * t
	g.block("wood", Vector3(2.7, 0.4, 1.5), Vector3(0, 0.2, 0.2))
	g.block("tarp", Vector3(2.8, 0.03, 1.6), Vector3(0, 0.42, 0.2))
	city.solid(Vector3(2.7, 0.44, 1.5), f * t * Vector3(0, 0.22, 0.2), f.basis * t.basis)
	for k in 8:
		var at := Vector3(-1.05 + (k % 4) * 0.7, 0.43, -0.15 + (k / 4) * 0.7)
		if k % 3 == 0:
			g.turned("bamboo", at, [[0.2, 0.0], [0.3, 0.16], [0.27, 0.15], [0.0, 0.12]], 10)
			at.y += 0.12
		var col: String = {"veg": ["green", "leaf", "fresh", "pink", "orange", "white"], "fruit": ["yellow", "orange", "green", "fresh", "yellow", "leaf"], "betel": ["leaf", "orange", "leaf", "terra", "green", "orange"]}[kind][k % 6]
		for i in 7:
			var o := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.0 if i == 0 else 0.16)
			g.turned(col, at + o + Vector3.UP * (0.1 if i == 0 else 0.0), [[0.0, 0.0], [0.085, 0.05], [0.08, 0.12], [0.0, 0.17]], 6)
	g.block("wood", Vector3(0.45, 0.3, 0.45), Vector3(0.2, 0.15, -1.0))
	g.frame = keep


## Under the flyover: vendors, a few things thrown away, puddles nobody dries up.
func _under() -> void:
	var g := shapes()
	var n := 0
	for r: Dictionary in D29Plan.d["roads"]:
		if not r["deck"] or not str(r["name"]).begins_with("Kalaguru") and str(r["name"]) != "Ganeshguri Flyover":
			continue
		var p := D29Plan.line(r)
		var since := 0.0
		for i in range(1, p.size()):
			since += p[i].distance_to(p[i - 1])
			if since < 5.4 or p[i].y < 4.6:
				continue
			var way := ((p[i] - p[i - 1]) * Vector3(1, 0, 1)).normalized()
			var foot := Vector3(p[i].x, 0, p[i].z)
			for s: float in [1.6, -1.6, 0.0]:
				var at := foot + way.cross(Vector3.UP) * s
				if city.on_road(at) > -1.7 or city.on_road(at + way * 2) > -1.0 or city.on_road(at - way * 2) > -1.0:
					continue
				since = 0.0
				n += 1
				var f := Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), at)
				if n % 3 == 0:
					stall(g, f, Transform3D(), ["tea", "fruit", "sweets"][n / 3 % 3], ["tarp", "orange", "green"][n / 3 % 3])
				else:
					_heap(g, f, Transform3D(), ["veg", "betel", "fruit"][n % 3])
				if n % 2 == 0:
					stand(f, Vector3(0.6, 0, 2.2), Vector3(0, 0, -1), "stand")
				for k in 6:
					g.frame = Transform3D(Basis(Vector3.UP, _rng.randf() * 6.0), f * Vector3(_rng.randf_range(-3, 3), 0.012, _rng.randf_range(-2.2, 2.2)))
					g.block(["white", "blue", "straw", "pink"][k % 4], Vector3(_rng.randf_range(0.06, 0.22), 0.015, _rng.randf_range(0.05, 0.16)), Vector3.ZERO)
				g.frame = Transform3D()
				if n == 2:
					spots["under"] = f * Vector3(0, 0.05, 2.6)
				break
	if not g.empty():
		put(g, "UnderFlyover", 200.0)
	print("[D29Places] %d vendors under the flyovers (d29_places.gd _under)" % n)


# --- the mall --------------------------------------------------------------------------------------------------------------------------------------------------

func _mall() -> void:
	var p := _area("mall")
	if p.is_empty():
		return
	var g := shapes()
	var glass := shapes()
	var high := 5.0
	var floors := 4
	var top := high * floors
	# The entrance: the short side towards Zoo Road.
	var best := {}
	var east := -INF
	for e: Array in D29City._edges(p):
		var m: Vector3 = e[0] + e[1] * float(e[3]) / 2
		if float(e[3]) > 25.0 and float(e[3]) < 60.0 and m.x > east:
			east = m.x
			best = {"a": e[0], "way": e[1], "out": e[2], "l": e[3]}
	var f := Transform3D(Basis(best["way"], Vector3.UP, (best["way"] as Vector3).cross(Vector3.UP)), best["a"] + best["way"] * float(best["l"]) / 2)
	if f.basis.z.dot(best["out"]) < 0.0:
		f.basis = Basis(-(best["way"] as Vector3), Vector3.UP, -(best["way"] as Vector3).cross(Vector3.UP))
	mall = f
	var walk_in := D29Mall.on()
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	for i in p.size():
		var a := Vector3(p[i].x, 0, p[i].y)
		var b := Vector3(p[(i + 1) % p.size()].x, 0, p[(i + 1) % p.size()].y)
		if walk_in and ((a + b) / 2).distance_to(f.origin) < 0.5:      # with a hole for the doors
			var ia := f.affine_inverse() * a
			var ib := f.affine_inverse() * b
			var s := signf(ia.x)
			g.frame = f
			g.quad("pale", ib, Vector3(-s * 5.2, 0, 0), Vector3(-s * 5.2, 4.4, 0), ib + Vector3.UP * 4.4, true)
			g.quad("pale", Vector3(s * 5.2, 0, 0), ia, ia + Vector3.UP * 4.4, Vector3(s * 5.2, 4.4, 0), true)
			g.quad("pale", ib + Vector3.UP * 4.4, ia + Vector3.UP * 4.4, ia + Vector3.UP * top, ib + Vector3.UP * top, true)
			g.frame = Transform3D()
		else:
			g.quad("pale", b, a, a + Vector3.UP * top, b + Vector3.UP * top)
	g.cover("stone", p, top)
	for part: PackedVector2Array in (Geometry2D.clip_polygons(p, D29Mall.hall(f)) if walk_in else [p]):
		for q: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(part):
			var pts := PackedVector3Array()
			for v in q:
				pts.append(Vector3(v.x, 0, v.y))
				pts.append(Vector3(v.x, 28, v.y))
			city.solid_points(pts)
	if walk_in:
		D29Mall.solids(self, f)
	for e: Array in D29City._edges(p):
		var a: Vector3 = e[0]
		var way: Vector3 = e[1]
		var out: Vector3 = e[2]
		var l: float = e[3]
		var b := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		var n := maxi(1, roundi(l / 3.6))
		var w := l / n
		for i in n:
			var c := a + way * i * w
			if l > 6.0:
				var door: bool = walk_in and absf((f.affine_inverse() * (c + way * w / 2)).z) < 1.0 and absf((f.affine_inverse() * (c + way * w / 2)).x) < 5.2 + w / 2
				for y in floors:
					if door and y == 0:
						continue
					var y0 := y * high + (0.35 if y == 0 else 0.7)
					glass.quad("blue", c + way * 0.2 + out * 0.06 + Vector3.UP * y0, c + way * (w - 0.2) + out * 0.06 + Vector3.UP * y0, c + way * (w - 0.2) + out * 0.06 + Vector3.UP * ((y + 1) * high - 0.35), c + way * 0.2 + out * 0.06 + Vector3.UP * ((y + 1) * high - 0.35), true)
				# terracotta fins, every second one longer: they hang before the glass like a woven cloth
				var long := top - 6.0 - 3.0 * ((i * 5) % 3)
				g.box("terra", Vector3(0.18, long, 0.7), c + out * 0.42 + Vector3.UP * (top - long / 2), b)
				g.box("steel", Vector3(0.08, top - (5.0 if door else 0.0), 0.14), c + way * w / 2 + out * 0.1 + Vector3.UP * (top + (5.0 if door else 0.0)) / 2, b)
		for y in range(1, floors + 1):
			g.box("white" if y < floors else "terra", Vector3(l + 0.6, 0.5 if y < floors else 1.2, 0.8), a + way * l / 2 + out * 0.2 + Vector3.UP * (y * high), b)
	# The entrance: a high canopy, the name, the frames of the doors.
	g.frame = f
	g.block("white", Vector3(13, 0.5, 5.2), Vector3(0, 5.6, 2.6))
	g.block("terra", Vector3(13.2, 1.0, 0.3), Vector3(0, 5.7, 5.2))
	for x: float in [-5.8, 5.8]:
		g.post("steel", 0.22, 5.4, Vector3(x, 0, 4.6), 10)
		hard(f, Vector3(0.44, 5.4, 0.44), Vector3(x, 2.7, 4.6))
	g.board(1, Vector3(-5.4, 9.2, 0.95), Vector3(5.4, 9.2, 0.95), 4.3)
	for x in 4:
		g.block("steel", Vector3(0.12, 4.4, 0.2), Vector3([-5.15, -2.6, 2.6, 5.15][x], 2.2, 0.1))
	for x: float in [-1.0, 1.0]:
		for k in 3:
			g.block("terra", Vector3(1.5, 0.6, 1.5), Vector3(x * (8.5 + k * 4.0), 0.3, 7.0))
			g.turned("leaf", Vector3(x * (8.5 + k * 4.0), 0.55, 7.0), [[0.55, 0.0], [0.75, 0.4], [0.6, 0.9], [0.0, 1.3]], 9)
			hard(f, Vector3(1.5, 1.6, 1.5), Vector3(x * (8.5 + k * 4.0), 0.8, 7.0))
	for i in 6:
		g.block("pale", Vector3(3.2, 1.8, 2.4), Vector3(0, top + 0.9, -70.0 - i * 14.0))
	put(g, "Mall", 600.0)
	var gl := glass.node(600.0, false)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.1, 0.16, 0.19)
	gm.metallic = 0.75
	gm.roughness = 0.08
	gl.material_override = gm
	gl.name = "MallGlass"
	add_child(gl)
	for q: Array in [[Vector3(-3, 0, 7.5), Vector3(1, 0, 0), "talk"], [Vector3(-1.8, 0, 7.5), Vector3(-1, 0, 0), "talk"], [Vector3(4, 0, 8.5), Vector3(0, 0, -1), "phone"], [Vector3(6.4, 0, 6.6), Vector3(-0.6, 0, 1), "stand"], [Vector3(-7, 0, 9.4), Vector3(0.6, 0, 1), "phone"]]:
		stand(f, q[0], q[1], q[2])
	spots["mall"] = f * Vector3(0, 0.05, 11.0)


# --- the zoo ----------------------------------------------------------------------------------------------------------------------------------------------------

## Only its wall and the trees behind it: the green edge of Zoo Road.
func _zoo() -> void:
	var s := D29Plan.site("zoo")
	if s.is_empty():
		return
	var out := Vector3(s["out"][0], 0, s["out"][1])
	var g := shapes()
	var l: Array = s["line"]
	for i in range(1, l.size()):
		var a := Vector3(l[i - 1][0], 0, l[i - 1][1])
		var b := Vector3(l[i][0], 0, l[i][1])
		var way := (b - a).normalized()
		var bas := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		g.box("cream", Vector3(a.distance_to(b) + 0.05, 2.3, 0.24), (a + b) / 2 + Vector3.UP * 1.15, bas)
		g.box("green", Vector3(a.distance_to(b) + 0.05, 0.5, 0.28), (a + b) / 2 + Vector3.UP * 0.3, bas)
		g.box("terra", Vector3(a.distance_to(b) + 0.05, 0.12, 0.4), (a + b) / 2 + Vector3.UP * 2.34, bas)
		g.box("cream", Vector3(0.42, 2.7, 0.42), a + Vector3.UP * 1.35, bas)
		for k in 3:
			g.bar("steel", a + Vector3.UP * (2.6 + k * 0.17), b + Vector3.UP * (2.6 + k * 0.17), 0.02)
		city.solid(Vector3(a.distance_to(b) + 0.1, 12, 0.3), (a + b) / 2 + Vector3.UP * 6, bas)
		if i % 2 == 0:
			city.tree(a - out * _rng.randf_range(3.5, 6.0))
		if i % 3 == 0:
			city.tree(a - out * _rng.randf_range(10.0, 14.0))
			city.bananas.append(Transform3D(Basis(Vector3.UP, i * 1.7), a - out * 2.2))
		if i % 4 == 1:
			city.palms.append(Transform3D(Basis(Vector3.UP, i * 1.1), a - out * 7.5))
	put(g, "Zoo", 420.0)
	var mid: Array = l[l.size() / 2]
	spots["zoo"] = Vector3(mid[0], 0.05, mid[1]) + out * 1.6


# --- fields, stadium, station, colleges (Draft 30) ----------------------------------------------------------------------------------------------------

func _open_places() -> void:
	if D29Grounds.on():
		D29Grounds.new().hold(self).build(self)

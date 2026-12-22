class_name D18Stores
extends RefCounted
## Draft 18: the new fronts at the wedding stops ([d18_stores] in
## data/draft4.cfg), one mesh each: "clothes" (a big wedding-wear showroom),
## "flowers" (an open flower stall), "wine" (a wine shop with an MRP board),
## "toilet" (a tiled public toilet). RoadBuilder keeps its own collision boxes.
## Local space: x = 0 is the counter's front edge and +x the road; the
## building's face is at x = -1, its back at x = -7; z along the road.


static func _c(key: String) -> Variant:
	return Config.value("d18_stores", key)


## The kind of store at stop `index` ("" = the usual Draft 9 shop front).
static func kind(index: int) -> String:
	if not D18Stops.on() or not bool(_c("enabled")):
		return ""
	var kinds: Array = _c("kinds")
	return str(kinds[index]) if index < kinds.size() else ""


static func build(what: String, d: float, counter_side: float) -> Node3D:
	var o := Node3D.new()
	o.name = "Store_" + what
	o.position = Track.point(d, counter_side)
	var s := D18Shapes.new()
	match what:
		"clothes":
			_clothes(s, o)
		"flowers":
			_flowers(s, o)
		"wine":
			_wine(s, o)
		"toilet":
			_toilet(s, o)
	var mats := materials()
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh(mats)
	o.add_child(mi)
	return o


## The stores' materials by colour name.
static func materials() -> Dictionary:
	var mats := {}
	var colors: Dictionary = _c("colors")
	for k: String in colors:
		mats[k] = D18Shapes.material(colors[k], 0.7)
	for k: String in ["gold", "steel"]:
		(mats[k] as StandardMaterial3D).metallic = 0.7
		(mats[k] as StandardMaterial3D).roughness = 0.3
	for k: String in ["light", "warm"]:
		mats[k] = D18Shapes.material(colors[k], 0.5, 0.0, 0.8)
	var glass := D18Shapes.material(colors["glass"], 0.04, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats["glass"] = glass
	if colors.has("glass_up"):
		mats["glass_up"] = D18Shapes.material(colors["glass_up"], 0.12, 0.35)
	return mats


static func _sign(o: Node3D, text: String, at: Vector3, pixel: float, color: Color, kannada := false) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 0
	l.position = at
	l.rotation.y = PI / 2.0
	l.double_sided = false
	var font := SystemFont.new()
	font.font_names = Config.value("env_shops", "kannada_fonts" if kannada else "latin_fonts")
	font.font_weight = 700
	l.font = font
	o.add_child(l)


## A tailor's dummy in a suit, facing the road.
static func _dummy(s: D18Shapes, at: Vector3, suit: String) -> void:
	s.cyl("gold", 0.16, 0.04, at + Vector3(0, 0.02, 0), "y", 14)
	for z: float in [-0.08, 0.08]:
		s.box(suit, Vector3(0.13, 0.78, 0.13), at + Vector3(0, 0.44, z))
	s.box(suit, Vector3(0.22, 0.6, 0.4), at + Vector3(0, 1.1, 0))
	for z: float in [-0.25, 0.25]:
		s.box(suit, Vector3(0.12, 0.6, 0.1), at + Vector3(0, 1.08, z))
	s.box("white", Vector3(0.02, 0.42, 0.12), at + Vector3(0.112, 1.17, 0))
	s.box("red", Vector3(0.02, 0.36, 0.04), at + Vector3(0.12, 1.17, 0))
	s.cyl("skin", 0.05, 0.1, at + Vector3(0, 1.45, 0), "y", 10)
	s.ball("skin", 0.11, at + Vector3(0, 1.6, 0), 12)


static func _clothes(s: D18Shapes, o: Node3D) -> void:
	var w := 10.0
	s.box("cream", Vector3(4.6, 9.6, w), Vector3(-4.7, 4.8, 0))
	s.box("cream", Vector3(1.4, 6.2, w), Vector3(-1.7, 6.5, 0))
	s.box("warm", Vector3(0.08, 3.2, w - 0.4), Vector3(-2.36, 1.75, 0))  # the lit showroom wall
	s.box("wood", Vector3(1.5, 0.15, w), Vector3(-1.75, 0.07, 0))
	for z: float in [-3.1, 3.1]:  # the two display windows
		s.box("glass", Vector3(0.05, 2.9, 3.2), Vector3(-1.02, 1.75, z))
		s.box("gold", Vector3(0.12, 0.1, 3.4), Vector3(-1.0, 3.2, z))
		s.box("gold", Vector3(0.12, 0.1, 3.4), Vector3(-1.0, 0.25, z))
		for e: float in [-1.65, 1.65]:
			s.box("gold", Vector3(0.12, 3.0, 0.1), Vector3(-1.0, 1.72, z + e))
		_dummy(s, Vector3(-1.6, 0.15, z - 0.9), "navy")
		_dummy(s, Vector3(-1.6, 0.15, z), "maroon" if z < 0 else "black")
		_dummy(s, Vector3(-1.6, 0.15, z + 0.9), "cloth")
		for i in 3:
			s.cyl("light", 0.08, 0.05, Vector3(-1.5, 3.2, z - 1.0 + i), "y", 10)
	for i in 14:  # suits on a rail behind the door
		s.box(["navy", "black", "maroon", "cloth"][i % 4], Vector3(0.3, 0.75, 0.07), Vector3(-2.1, 1.35, -0.75 + 0.115 * i))
	s.cyl("steel", 0.02, 1.8, Vector3(-2.1, 1.78, 0), "z", 8)
	# The sales desk.
	s.box("wood", Vector3(0.9, 0.95, 2.9), Vector3(-0.5, 0.48, 0))
	s.box("marble", Vector3(1.0, 0.06, 3.0), Vector3(-0.5, 0.98, 0))
	s.box("gold", Vector3(0.02, 0.05, 2.9), Vector3(-0.03, 0.75, 0))
	s.box("navy", Vector3(0.42, 0.06, 0.55), Vector3(-0.45, 1.04, 0.7))
	s.box("white", Vector3(0.1, 0.065, 0.2), Vector3(-0.36, 1.05, 0.7))
	# Sign, upper windows, posters, roof line.
	s.box("navy", Vector3(0.25, 1.25, w), Vector3(-0.95, 4.05, 0))
	s.box("gold", Vector3(0.3, 0.07, w + 0.1), Vector3(-0.93, 3.4, 0))
	s.box("gold", Vector3(0.3, 0.07, w + 0.1), Vector3(-0.93, 4.7, 0))
	for y: float in [6.0, 8.1]:
		for i in 5:
			s.box("dark", Vector3(0.06, 1.35, 1.35), Vector3(-0.99, y, -3.8 + 1.9 * i))
			s.box("gold", Vector3(0.1, 0.06, 1.5), Vector3(-0.97, y - 0.72, -3.8 + 1.9 * i))
	s.box("gold", Vector3(0.35, 0.3, w + 0.2), Vector3(-0.95, 9.6, 0))
	_sign(o, str(_c("clothes_kn")), Vector3(-0.8, 4.4, 0), 0.0042, Color(1, 0.86, 0.5), true)
	_sign(o, str(_c("clothes_name")), Vector3(-0.8, 3.85, 0), 0.0052, Color(1, 0.86, 0.5))


static func _flowers(s: D18Shapes, o: Node3D) -> void:
	var w := 8.0
	s.box("mint", Vector3(6.0, 6.2, w), Vector3(-4.0, 3.1, 0))
	s.box("dark", Vector3(0.04, 2.7, w - 0.8), Vector3(-0.99, 1.45, 0))
	var kinds := ["red", "yellow", "pink", "white", "orange", "violet"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Three stepped shelves of buckets either side of the counter, full of flowers.
	for side: float in [-1.0, 1.0]:
		for row in 3:
			var x := 0.15 - 0.4 * row
			s.box("wood", Vector3(0.42, 0.3 + 0.32 * row, 2.2), Vector3(x, 0.15 + 0.16 * row, side * 2.75))
			for i in 5:
				var at := Vector3(x, 0.3 + 0.32 * row, side * 2.75 - 0.88 + 0.44 * i)
				s.cyl("steel", 0.1, 0.22, at + Vector3(0, 0.11, 0), "y", 10, 0.14)
				var k: String = kinds[(i + row * 2 + int(side)) % 6]
				for f in 8:
					s.ball(k, 0.055, at + Vector3(rng.randf_range(-0.13, 0.13), rng.randf_range(0.34, 0.5), rng.randf_range(-0.14, 0.14)), 6)
				s.ball("leaf", 0.13, at + Vector3(0, 0.27, 0), 8)
	# The counter with loose bouquets.
	s.box("wood", Vector3(0.95, 0.85, 3.0), Vector3(-0.5, 0.43, 0))
	s.box("white", Vector3(1.0, 0.05, 3.05), Vector3(-0.5, 0.87, 0))
	for i in 5:
		var at := Vector3(-0.45, 0.98, -1.15 + 0.57 * i)
		s.cyl("paper", 0.03, 0.34, at + Vector3(-0.12, 0, 0), "x", 8, 0.11)
		for f in 7:
			s.ball(kinds[(i * 2 + f % 2) % 6], 0.05, at + Vector3(0.1 + rng.randf_range(0, 0.06), rng.randf_range(-0.05, 0.1), rng.randf_range(-0.1, 0.1)), 6)
	# Garlands hanging in the opening.
	for i in 17:
		var z := -3.4 + 0.425 * i
		if absf(z) < 0.7:
			continue
		for b in 11:
			s.ball(["orange", "yellow", "white"][i % 3], 0.045, Vector3(-0.75, 2.75 - 0.085 * b, z), 6)
	# Striped awning, sign, upper windows.
	for i in 16:
		s.box("leaf" if i % 2 else "white", Vector3(1.5, 0.04, 0.5), Vector3(-0.35, 3.05, -3.75 + 0.5 * i), Basis(Vector3.BACK, -0.38))
	s.box("pink", Vector3(0.16, 0.95, w - 0.3), Vector3(-0.92, 3.95, 0))
	for z: float in [-2.4, 0.0, 2.4]:
		s.box("dark", Vector3(0.05, 1.1, 1.2), Vector3(-0.98, 5.3, z))
		s.box("white", Vector3(0.3, 0.07, 1.4), Vector3(-0.9, 4.68, z))
	_sign(o, str(_c("flowers_kn")), Vector3(-0.82, 4.2, 0), 0.0036, Color.WHITE, true)
	_sign(o, str(_c("flowers_name")), Vector3(-0.82, 3.76, 0), 0.0042, Color.WHITE)


static func _wine(s: D18Shapes, o: Node3D) -> void:
	var w := 9.0
	s.box("ochre", Vector3(6.0, 7.2, w), Vector3(-4.0, 3.6, 0))
	s.box("dark", Vector3(0.04, 3.0, w - 0.6), Vector3(-0.99, 1.65, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for row in 5:  # walls of bottles
		var y := 0.75 + 0.48 * row
		s.box("wood", Vector3(0.24, 0.04, w - 0.8), Vector3(-0.88, y, 0))
		for i in 40:
			var z := -4.0 + 0.205 * i
			var k: String = ["bottle", "amber", "red", "glass_b", "amber", "white"][rng.randi() % 6]
			var bh := rng.randf_range(0.2, 0.27)
			s.cyl(k, 0.042, bh, Vector3(-0.86, y + 0.02 + bh / 2.0, z), "y", 7)
			s.cyl(k, 0.016, 0.1, Vector3(-0.86, y + bh + 0.05, z), "y", 6)
	# The counter behind a steel grille, crates beside it.
	s.box("red", Vector3(0.95, 0.95, 3.0), Vector3(-0.5, 0.48, 0))
	s.box("steel", Vector3(1.0, 0.05, 3.05), Vector3(-0.5, 0.97, 0))
	for i in 13:
		if absf(-1.5 + 0.25 * i) > 0.4:
			s.cyl("steel", 0.012, 1.7, Vector3(-0.12, 1.85, -1.5 + 0.25 * i), "y", 6)
	s.box("steel", Vector3(0.04, 0.04, 3.05), Vector3(-0.12, 2.7, 0))
	for z: float in [-3.0, 3.0]:
		for k in 3:
			s.box(["red", "yellow", "leaf"][k], Vector3(0.45, 0.3, 0.65), Vector3(-0.4, 0.16 + 0.31 * k, z + 0.05 * k))
			for b in 6:
				s.cyl("bottle", 0.035, 0.12, Vector3(-0.52 + 0.24 * (b % 2), 0.35 + 0.31 * k, z - 0.2 + 0.2 * (b / 2) + 0.05 * k), "y", 6)
	# The sign, tube lights, and the big MRP board.
	s.box("red", Vector3(0.2, 1.3, w), Vector3(-0.92, 3.95, 0))
	s.box("yellow", Vector3(0.24, 0.09, w + 0.05), Vector3(-0.9, 3.27, 0))
	s.box("yellow", Vector3(0.24, 0.09, w + 0.05), Vector3(-0.9, 4.63, 0))
	s.box("light", Vector3(0.06, 0.06, 3.4), Vector3(-0.7, 3.15, 0))
	s.box("yellow", Vector3(0.12, 1.5, 2.6), Vector3(0.1, 5.6, 2.6))
	s.box("red", Vector3(0.1, 1.62, 2.72), Vector3(0.07, 5.6, 2.6))
	for z: float in [1.5, 3.7]:
		s.box("steel", Vector3(1.1, 0.05, 0.05), Vector3(-0.5, 5.6, z))
	for z: float in [-3.0, -1.0]:
		s.box("dark", Vector3(0.05, 1.2, 1.2), Vector3(-0.98, 5.7, z))
		s.box("white", Vector3(0.3, 0.07, 1.4), Vector3(-0.9, 5.05, z))
	_sign(o, str(_c("wine_kn")), Vector3(-0.8, 4.25, 0), 0.0042, Color(1, 0.9, 0.3), true)
	_sign(o, str(_c("wine_name")), Vector3(-0.8, 3.68, 0), 0.0055, Color(1, 0.9, 0.3))
	_sign(o, "MRP", Vector3(0.18, 5.78, 2.6), 0.0105, Color(0.75, 0.04, 0.03))
	_sign(o, str(_c("mrp_small")), Vector3(0.18, 5.1, 2.6), 0.0026, Color(0.75, 0.04, 0.03))


static func _toilet(s: D18Shapes, o: Node3D) -> void:
	var w := 8.0
	s.box("tile", Vector3(6.0, 3.5, w), Vector3(-4.0, 1.75, 0))
	s.box("blue", Vector3(0.05, 1.1, w), Vector3(-0.98, 0.55, 0))
	for i in 20:  # tile lines
		s.box("grout", Vector3(0.012, 1.1, 0.012), Vector3(-0.95, 0.55, -3.8 + 0.4 * i))
	for y: float in [0.37, 0.74, 1.11]:
		s.box("grout", Vector3(0.012, 0.012, w), Vector3(-0.95, y, 0))
	s.box("white", Vector3(1.9, 0.14, w + 0.4), Vector3(-0.5, 3.0, 0))
	s.box("grey", Vector3(1.0, 0.12, w), Vector3(-0.5, 0.05, 0))
	for z: float in [-1.7, 1.7]:
		s.box("dark", Vector3(0.05, 2.15, 1.05), Vector3(-0.96, 1.17, z))
		s.box("blue" if z < 0 else "pink", Vector3(0.05, 2.05, 0.95), Vector3(-0.93, 1.15, z))
		s.box("steel", Vector3(0.05, 0.04, 0.14), Vector3(-0.89, 1.1, z + 0.33))
		s.box("white", Vector3(0.03, 0.5, 0.42), Vector3(-0.89, 1.72, z))
		s.ball("dark", 0.055, Vector3(-0.87, 1.88, z), 10)
		s.box("dark", Vector3(0.02, 0.2, 0.13 if z < 0 else 0.2), Vector3(-0.865, 1.71, z))
		s.box("dark", Vector3(0.02, 0.13, 0.1), Vector3(-0.865, 1.56, z))
	for i in 3:  # air bricks
		s.box("dark", Vector3(0.04, 0.22, 0.5), Vector3(-0.97, 2.6, -3.0 + 3.0 * i))
	# A wash basin with a tap.
	s.box("white", Vector3(0.42, 0.16, 0.6), Vector3(-0.72, 0.85, 0))
	s.cyl("steel", 0.015, 0.16, Vector3(-0.85, 1.0, 0), "y", 8)
	# Sign and the black water tank.
	s.box("blue", Vector3(0.12, 1.15, 5.6), Vector3(0.3, 3.68, 0))
	s.cyl("dark", 0.75, 1.3, Vector3(-4.0, 4.3, 2.2), "y", 16, 0.7)
	_sign(o, str(_c("toilet_kn")), Vector3(0.38, 3.95, 0), 0.0046, Color.WHITE, true)
	_sign(o, str(_c("toilet_name")), Vector3(0.38, 3.42, 0), 0.0046, Color.WHITE)

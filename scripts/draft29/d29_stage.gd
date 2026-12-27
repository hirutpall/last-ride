class_name D29Stage
extends Node3D
## Draft 29.3: the big stage of Rongali Bihu on the ground of Latasil, built like that of a concert: a deck of 30 x 14 m, 1.6 m high, with a
## runway into the crowd, truss towers with a round roof, a wall of screens (shaders/d29_led), hanging loudspeakers, lamps with
## moving beams (shaders/d29_beam), barriers, a tent for the sound desk; and big jaapis and gamosas, for it is Bihu. The dancers (D29Bihu)
## dance on it. Frame: z = towards those who watch, y = 0 on the ground. [d29_bihu] concert = false: the small bamboo stage.

const HALF := 15.0
const DEEP := 7.0       # half of it
const UP := 1.6
const TOP := 11.0
const COL := {"deck": Color(0.13, 0.12, 0.12, 0.55), "black": Color(0.045, 0.045, 0.05, 1), "steel": Color(0.62, 0.64, 0.66, 1), "grey": Color(0.3, 0.31, 0.33, 1), "red": Color(0.6, 0.06, 0.06, 1), "white": Color(0.86, 0.84, 0.78, 1), "gold": Color(0.82, 0.6, 0.16, 1), "tarp": Color(0.1, 0.1, 0.12, 1),
	"straw": Color(0.78, 0.65, 0.38, 0.55), "bamboo": Color(0.62, 0.5, 0.28, 1), "glow": Color(1.0, 0.86, 0.55, 0.1), "glow2": Color(1.0, 0.35, 0.2, 0.1), "green": Color(0.14, 0.38, 0.2, 1)}


static func on() -> bool:
	return Config.has_value("d29_bihu", "concert") and bool(Config.value("d29_bihu", "concert"))


## A square truss from a to b.
static func _truss(g: D29Shapes, a: Vector3, b: Vector3, w := 0.42) -> void:
	var y := (b - a).normalized()
	var x := (y.cross(Vector3.UP) if absf(y.y) < 0.9 else Vector3.RIGHT).normalized() * w / 2
	var z := x.cross(y).normalized() * w / 2
	var c := [x + z, x - z, -x - z, -x + z]
	for q: Vector3 in c:
		g.bar("steel", a + q, b + q, 0.05)
	var n := maxi(1, roundi(a.distance_to(b) / 0.9))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var o := a.lerp(b, float(i + 1) / n)
		for k in 4:
			if (i + k) % 2 == 0:
				g.bar("steel", p + c[k], o + c[(k + 1) % 4], 0.025)


func build(pl: D29Places, st: Transform3D) -> void:
	var g := pl.shapes().paints(COL)
	g.frame = st
	# The deck, black cloth before it with a line of light and the red band of a gamosa; the runway with its round end.
	g.block("deck", Vector3(HALF * 2, 0.2, DEEP * 2), Vector3(0, UP - 0.1, 0))
	g.block("black", Vector3(HALF * 2 - 0.1, UP - 0.2, DEEP * 2 - 0.1), Vector3(0, UP / 2 - 0.1, 0))
	pl.hard(st, Vector3(HALF * 2, UP, DEEP * 2), Vector3(0, UP / 2, 0))
	g.block("deck", Vector3(4.4, 0.2, 7.0), Vector3(0, UP - 0.1, DEEP + 3.5))
	g.block("black", Vector3(4.3, UP - 0.2, 7.0), Vector3(0, UP / 2 - 0.1, DEEP + 3.45))
	pl.hard(st, Vector3(4.4, UP, 7.0), Vector3(0, UP / 2, DEEP + 3.5))
	g.post("deck", 3.0, UP, Vector3(0, 0, DEEP + 7.6), 24)
	pl.hard(st, Vector3(4.6, UP, 4.6), Vector3(0, UP / 2, DEEP + 7.6))
	g.block("glow", Vector3(HALF * 2 - 4.4, 0.07, 0.05), Vector3(0, UP - 0.12, DEEP + 0.03))
	for s: float in [-1.0, 1.0]:
		g.block("glow", Vector3(0.05, 0.07, 6.0), Vector3(s * 2.22, UP - 0.12, DEEP + 3.0))
		for i in 13:
			g.gamosa(Vector3(s * (2.7 + i * 0.95), UP - 0.2, DEEP + 0.05), Vector3(s * (2.7 + i * 0.95) + 0.7, UP - 0.2, DEEP + 0.05), 1.25)
	for i in 24:
		var a := TAU * i / 24.0
		if cos(a) > -0.55:
			g.block("glow2" if i % 2 else "glow", Vector3(0.5, 0.09, 0.05), Vector3(sin(a) * 3.02, UP - 0.16, DEEP + 7.6 + cos(a) * 3.02), a)
	# Steps on both sides.
	for s: float in [-1.0, 1.0]:
		for k in 6:
			g.block("grey", Vector3(0.42, 0.09, 2.4), Vector3(s * (HALF + 2.3 - k * 0.42), 0.22 + k * 0.26, -3.0))
		for z: float in [-4.2, -1.8]:
			g.bar("steel", Vector3(s * (HALF + 2.5), 1.0, z), Vector3(s * HALF, UP + 1.0, z), 0.05)
			g.bar("steel", Vector3(s * (HALF + 2.5), 0, z), Vector3(s * (HALF + 2.5), 1.0, z), 0.05)
		var p := PackedVector3Array()
		for z: float in [-4.2, -1.8]:
			p.append_array([st * Vector3(s * (HALF + 2.6), 0, z), st * Vector3(s * HALF, UP, z), st * Vector3(s * HALF, 0, z)])
		pl.city.solid_points(p)
	# The step for the band.
	g.block("black", Vector3(12, 0.6, 3.0), Vector3(0, UP + 0.3, -3.9))
	g.block("glow2", Vector3(12, 0.06, 0.04), Vector3(0, UP + 0.52, -2.38))
	pl.hard(st, Vector3(12, 0.6, 3.0), Vector3(0, UP + 0.3, -3.9))
	# Towers, beams, the round roof.
	for x: float in [-HALF - 0.9, HALF + 0.9]:
		for z: float in [DEEP - 0.4, -DEEP]:
			_truss(g, Vector3(x, 0, z), Vector3(x, TOP, z), 0.6)
			g.block("grey", Vector3(1.5, 0.3, 1.5), Vector3(x, 0.15, z))
			pl.hard(st, Vector3(0.8, TOP, 0.8), Vector3(x, TOP / 2, z))
			g.bar("steel", Vector3(x, TOP * 0.6, z), Vector3(x + signf(x) * 3.0, 0, z + (1.5 if z > 0 else -1.0)), 0.05)
		_truss(g, Vector3(x, TOP, -DEEP), Vector3(x, TOP, DEEP - 0.4))
	var n := 14
	for z: float in [DEEP - 0.4, 0.0, -DEEP]:
		_truss(g, Vector3(-HALF - 0.9, TOP - 0.4, z), Vector3(HALF + 0.9, TOP - 0.4, z), 0.55)
		for i in n:
			var a := PI * i / n
			var b := PI * (i + 1) / n
			g.bar("steel", Vector3(-cos(a) * (HALF + 0.9), TOP + sin(a) * 4.0, z), Vector3(-cos(b) * (HALF + 0.9), TOP + sin(b) * 4.0, z), 0.12)
			if i > 0:
				g.bar("steel", Vector3(-cos(a) * (HALF + 0.9), TOP, z), Vector3(-cos(a) * (HALF + 0.9), TOP + sin(a) * 4.0, z), 0.05)
	for i in n:
		var a := PI * i / n
		var b := PI * (i + 1) / n
		g.quad("tarp", Vector3(-cos(a) * (HALF + 1.0), TOP + sin(a) * 4.1, DEEP + 1.2), Vector3(-cos(b) * (HALF + 1.0), TOP + sin(b) * 4.1, DEEP + 1.2), Vector3(-cos(b) * (HALF + 1.0), TOP + sin(b) * 4.1, -DEEP - 0.6), Vector3(-cos(a) * (HALF + 1.0), TOP + sin(a) * 4.1, -DEEP - 0.6), true)
		g.quad("red", Vector3(-cos(a) * (HALF + 1.0), TOP + sin(a) * 4.1, DEEP + 1.22), Vector3(-cos(b) * (HALF + 1.0), TOP + sin(b) * 4.1, DEEP + 1.22), Vector3(-cos(b) * (HALF + 0.2), TOP + sin(b) * 3.45, DEEP + 1.22), Vector3(-cos(a) * (HALF + 0.2), TOP + sin(a) * 3.45, DEEP + 1.22), true)
	pl.hard(st, Vector3(HALF * 2, 3.4, DEEP * 2), Vector3(0, TOP + 1.9, 0))
	# The arch in front: thatch, in its middle a jaapi of 4 m, the words under it.
	for i in 5:
		var x := (i - 2) * 4.6
		pl._jaapi(g, Vector3(x, TOP + [0.5, 1.0, 1.35, 1.0, 0.5][i], DEEP + 1.35), [0.9, 1.15, 1.7, 1.15, 0.9][i])
	g.block("red", Vector3(HALF * 2 + 1.8, 0.9, 0.12), Vector3(0, TOP - 0.4, DEEP + 0.05))
	for i in 25:
		g.gamosa(Vector3(-14.7 + i * 1.2, TOP - 0.8, DEEP + 0.14), Vector3(-14.7 + i * 1.2 + 0.62, TOP - 0.8, DEEP + 0.14), 1.5 + 0.8 * absf(i - 12.0) / 12.0)
	# Behind: black cloth, the frame of the screens; the two tall ones beside the stage.
	g.block("black", Vector3(HALF * 2 + 1, TOP - UP, 0.12), Vector3(0, (TOP + UP) / 2, -DEEP + 0.3))
	pl.hard(st, Vector3(HALF * 2 + 1, TOP, 0.4), Vector3(0, TOP / 2, -DEEP + 0.3))
	g.block("grey", Vector3(20.4, 7.3, 0.3), Vector3(0, UP + 1.0 + 3.6, -DEEP + 0.75))
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * (HALF + 5.2), 0, DEEP - 2.5)
		for x: float in [-2.7, 2.7]:
			_truss(g, at + Vector3(x, 0, -0.5), at + Vector3(x, 9.4, -0.5), 0.45)
			pl.hard(st, Vector3(0.7, 9, 0.7), at + Vector3(x, 4.5, -0.5))
		_truss(g, at + Vector3(-2.7, 9.2, -0.5), at + Vector3(2.7, 9.2, -0.5), 0.45)
		g.block("black", Vector3(5.2, 6.8, 0.25), at + Vector3(0, 5.4, 0))
		# Loudspeakers: a curved row of ten hangs from the tower, bass boxes stand below.
		var q := Vector3(s * (HALF - 1.2), TOP - 1.0, DEEP + 0.7)
		var lean := 0.0
		for k in 10:
			var bas := Basis(Vector3.RIGHT, lean)
			g.frame = st * Transform3D(bas, q)
			g.block("black", Vector3(1.35, 0.36, 0.7), Vector3(0, -0.2, 0))
			g.block("grey", Vector3(1.2, 0.26, 0.02), Vector3(0, -0.2, 0.36))
			q += bas * Vector3(0, -0.4, 0)
			lean += 0.02 + k * 0.006
		g.frame = st
		for k in 3:
			for y in 2:
				var o := Vector3(s * (5.0 + k * 3.4), 0.5 + y * 0.62, DEEP + 1.0)
				if y == 1:
					continue
				g.block("black", Vector3(2.6, 0.95, 0.9), o)
				for e: float in [-0.65, 0.65]:
					g.block("grey", Vector3(1.05, 0.78, 0.03), o + Vector3(e, 0, 0.46))
				pl.hard(st, Vector3(2.6, 0.95, 0.9), o)
		for k in 3:      # wedges on the edge of the deck
			g.block("black", Vector3(0.75, 0.34, 0.5), Vector3(s * (4.2 + k * 3.6), UP + 0.17, DEEP - 0.5))
		# Barriers.
		var line := [Vector3(s * 20.5, 0, DEEP + 3.2), Vector3(s * 4.4, 0, DEEP + 3.2), Vector3(s * 4.4, 0, DEEP + 11.6), Vector3(0, 0, DEEP + 11.6)]
		for i in 3:
			var a: Vector3 = line[i]
			var b: Vector3 = line[i + 1]
			var way := (b - a).normalized()
			var l := a.distance_to(b)
			for y: float in [0.12, 1.12]:
				g.bar("steel", a + Vector3.UP * y, b + Vector3.UP * y, 0.05)
			for k in int(l / 0.42):
				g.bar("steel", a + way * k * 0.42 + Vector3.UP * 0.12, a + way * k * 0.42 + Vector3.UP * 1.12, 0.018)
			pl.city.solid(Vector3(l, 1.3, 0.12), st * ((a + b) / 2 + Vector3.UP * 0.65), st.basis * Basis(way, Vector3.UP, way.cross(Vector3.UP)))
	# The tent of the sound desk.
	var t := Vector3(9.5, 0, DEEP + 24.0)
	g.frame = st * Transform3D(Basis(), t)
	g.gable("tarp", "tarp", 5.0, 4.0, 3.0, 1.0, 0.4)
	for x: float in [-2.4, 2.4]:
		for z: float in [-1.9, 1.9]:
			g.bar("steel", Vector3(x, 0, z), Vector3(x, 3.0, z), 0.07)
	g.block("black", Vector3(4.0, 0.95, 1.0), Vector3(0, 0.48, -1.0))
	g.block("grey", Vector3(2.4, 0.08, 0.8), Vector3(-0.5, 0.99, -1.0))
	for k in 22:
		g.block("glow" if k % 5 == 0 else "white", Vector3(0.03, 0.03, 0.08), Vector3(-1.6 + k * 0.1, 1.05, -1.0 + (k % 3) * 0.12))
	g.block("black", Vector3(0.9, 0.55, 0.06), Vector3(1.3, 1.35, -1.2))
	g.frame = st
	pl.hard(st, Vector3(4.0, 1.1, 1.0), t + Vector3(0, 0.55, -1.0))
	pl.stand(st, t + Vector3(-0.4, 0, -0.1), Vector3(0, 0, -1), "stand")
	# Lamps on the beams.
	var lamps: Array = []
	for z: float in [DEEP - 0.4, 0.0]:
		for i in 12:
			var x := -13.2 + i * 2.4
			if absf(x) > 12.8 and z > 1.0:
				continue
			g.block("black", Vector3(0.36, 0.3, 0.36), Vector3(x, TOP - 0.85, z))
			g.post("black", 0.17, 0.5, Vector3(x, TOP - 1.4, z), 8)
			g.block("glow" if i % 2 else "glow2", Vector3(0.24, 0.04, 0.24), Vector3(x, TOP - 1.42, z))
			lamps.append([Vector3(x, TOP - 1.4, z), [Color(1.0, 0.75, 0.3), Color(1.0, 0.25, 0.15), Color(0.95, 0.9, 0.8), Color(0.3, 0.85, 0.45)][i % 4], i / 12.0 + z * 0.05])
	var m := g.node(520.0)
	m.name = "BihuStage"
	add_child(m)
	_screen(st, Vector3(0, UP + 1.0 + 3.6, -DEEP + 0.92), Vector2(20, 7), 1.0)
	for s: float in [-1.0, 1.0]:
		_screen(st, Vector3(s * (HALF + 5.2), 5.4, DEEP - 2.36), Vector2(5, 6.6), 0.0)
	_beams(st, lamps if not D19Detail.low() else lamps.slice(0, 10))
	print("[D29Stage] %d triangles (d29_stage.gd; [d29_bihu] concert)" % (g._i.size() / 3))


func _screen(st: Transform3D, at: Vector3, size: Vector2, words: float) -> void:
	var q := QuadMesh.new()
	q.size = size
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d29_led.gdshader")
	m.set_shader_parameter("cloth", load("res://assets/textures/gauhati/cloth.res"))
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("words", words)
	m.set_shader_parameter("beat", D29Bihu.BEAT)
	var mi := MeshInstance3D.new()
	mi.name = "Screen"
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = st * Transform3D(Basis(), at)
	mi.visibility_range_end = 520.0
	add_child(mi)


func _beams(st: Transform3D, lamps: Array) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var n := 10
	for e: Array in lamps:
		var o: Vector3 = e[0]
		for i in n:
			var p: Array = []
			for k: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
				var a := TAU * k.x / n
				var r := 0.12 if k.y == 0.0 else 1.25
				s.set_color(e[1])
				s.set_uv(Vector2(k.x / n, k.y))
				s.set_uv2(Vector2(o.x, o.z))
				s.set_custom(0, Color(o.y, e[2], 0, 0))
				s.set_normal(Vector3(cos(a), 0.14, sin(a)).normalized())
				s.add_vertex(o + Vector3(cos(a) * r, -8.0 * k.y, sin(a) * r))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d29_beam.gdshader")
	var mi := MeshInstance3D.new()
	mi.name = "Beams"
	mi.mesh = s.commit()
	mi.material_override = m
	mi.transform = st
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 220.0
	mi.extra_cull_margin = 4.0
	add_child(mi)

class_name D22Lake
extends D19Pool
## Draft 22: the small lake in the garden on the roof of D22Fort: a hole with a sloping
## bank, water, stones, reeds. Water, splash, foam and bubbles are those of the parkour scene's pool
## (D19Pool); the picture of the water: shaders/d22_lake.gdshader. Who comes down here or walks in: D22Dive.
##   D22Lake.HOLE         that part of the ground is made here
##   share(p)             0 in the middle .. 1 at the shore .. more outside
##   ground(p)            height of the bank or the bed there
## Numbers: [d22_lake].

const TOP := 3 * D22Plan.STORY  # the height of the shore
const MID := Vector3(0, TOP, -2)
const HALF := Vector2(7.4, 10.6)
const HOLE := Rect2(-9.5, -15.5, 19, 27)
const SURFACE := TOP - 0.35
const BED := -4.3  # under TOP
const ROUND := 48
const STONES := [[0.3, 1.1, 1.2], [1.25, 1.08, 0.9], [2.5, 1.12, 1.3], [3.6, 1.07, 0.8], [4.35, 1.1, 1.1], [5.5, 1.09, 1.0]]  # turn, share, size

var walk: D22Walk
var _own := []       # rings in the water, as D19Pool._rings
var _turn := 0


static func _l(key: String) -> float:
	return float(Config.value("d22_lake", key))


static func on_() -> bool:
	return Config.has_value("d22_lake", "enabled") and bool(Config.value("d22_lake", "enabled"))


## How far out the shore is at `a` (round the stretched circle).
static func _shore(a: float) -> float:
	return 1.0 + 0.075 * sin(a * 3.0 + 1.0) + 0.045 * sin(a * 5.0 + 0.4)


static func share(p: Vector3) -> float:
	var q := Vector2(p.x - MID.x, p.z - MID.z) / HALF
	return q.length() / _shore(q.angle())


static func over(p: Vector3) -> bool:
	return share(p) < 1.0 and p.y > TOP + BED - 1.0


static func point(a: float, k: float) -> Vector3:
	var r := _shore(a) * k
	return MID * Vector3(1, 0, 1) + Vector3(cos(a) * HALF.x * r, 0, sin(a) * HALF.y * r)


## The angle of the shore nearest to `p`.
static func angle(p: Vector3) -> float:
	return (Vector2(p.x - MID.x, p.z - MID.z) / HALF).angle()


static func ground(k: float) -> float:
	var d := 1.0 - k
	if d <= 0.0:
		return TOP
	if d < 0.2:
		return TOP - 1.0 * d / 0.2
	return TOP - 1.0 + (BED + 1.0) * smoothstep(0.2, 0.62, d)


func make(palace: D22Palace) -> void:
	name = "Lake"
	palace.add_child(self)
	_make_bank(palace)
	var plane := _sheet()
	_water = ShaderMaterial.new()
	_water.shader = load("res://shaders/d22_lake.gdshader")
	_water.set_shader_parameter("deep", Config.value("d22_lake", "deep"))
	_water.set_shader_parameter("bright", Config.value("d22_lake", "bright"))
	_water.set_shader_parameter("glow", _l("glow"))
	plane.surface_set_material(0, _water)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position = Vector3(MID.x, SURFACE, MID.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	for i in 6:
		_own.append(Vector4(0, 0, 99.0, 0))
	_make_drops()


func _make_bank(palace: D22Palace) -> void:
	var rows := [1.0, 0.9, 0.8, 0.66, 0.55, 0.38, 0.0]
	var flat := SurfaceTool.new()
	var grass := SurfaceTool.new()
	var bank := SurfaceTool.new()
	for st: SurfaceTool in [flat, grass, bank]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := SurfaceTool.new()
	var reed := SurfaceTool.new()
	for st: SurfaceTool in [stone, reed]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)  # every face flat
	_rocks(stone)
	_reeds(reed)
	var solid := PackedVector3Array()
	var quad := func(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:  # seen from above
		for t: Array in [[a, b, c], [a, c, d]]:
			var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0])
			if n.length() < 0.0001:
				continue
			var tri: Array = t if n.y > 0.0 else [t[0], t[2], t[1]]
			for v: Vector3 in tri:
				st.add_vertex(v)
				solid.append(v)
	var rim := func(a: float) -> Vector3:  # where the hole in the paving ends
		var d := Vector2(cos(a), sin(a))
		d /= maxf(absf(d.x), absf(d.y))
		return Vector3(HOLE.get_center().x + d.x * HOLE.size.x / 2, TOP, HOLE.get_center().y + d.y * HOLE.size.y / 2)
	for i in ROUND:
		var a := TAU * i / ROUND
		var b := TAU * (i + 1) / ROUND
		var up := Vector3.UP * TOP
		quad.call(flat, rim.call(a), rim.call(b), point(b, 1.16) + up, point(a, 1.16) + up)
		quad.call(grass, point(a, 1.16) + up, point(b, 1.16) + up, point(b, 1.0) + up, point(a, 1.0) + up)
		for r in rows.size() - 1:
			var up0 := Vector3.UP * ground(rows[r])
			var up1 := Vector3.UP * ground(rows[r + 1])
			quad.call(bank, point(a, rows[r]) + up0, point(b, rows[r]) + up0, point(b, rows[r + 1]) + up1, point(a, rows[r + 1]) + up1)
	var mesh := ArrayMesh.new()
	for e: Array in [[flat, "pave"], [grass, "grass"], [bank, "sand"], [stone, "stone"], [reed, "leaf"]]:
		(e[0] as SurfaceTool).generate_normals()
		(e[0] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, palace._mats[e[1]] if e[0] != reed else D18Shapes.material(Color(0.2, 0.34, 0.12), 0.8, 0.0, 0.12))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.layers = 1 | 4
	add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = D22Palace.LAYER
	body.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(solid)
	c.shape = s
	body.add_child(c)
	add_child(body)
	# The stones are solid: one can hide behind them. Lily pads.
	for e: Array in STONES:
		var p := point(e[0], e[1]) + Vector3.UP * TOP
		var w: float = e[2]
		palace._box("", p + Vector3(-0.62 * w, 0, -0.5 * w), p + Vector3(0.62 * w, 0.85 * w, 0.5 * w), "")
	for i in 16:
		var a := fmod(i * 1.9 + 0.5, TAU)
		palace._out.cyl("leaf", 0.24 + 0.1 * (i % 3), 0.02, point(a, 0.72 + 0.12 * (i % 3) * 0.5) + Vector3.UP * (SURFACE + 0.025), "y", 9)


## Boulders with edges: a big one and a small one leaning on it.
func _rocks(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for e: Array in STONES:
		for k in 2:
			var w: float = e[2] * (1.0 if k == 0 else 0.55)
			var at: Vector3 = point(e[0], e[1]) + Vector3.UP * TOP + (Vector3.ZERO if k == 0 else Vector3(cos(e[0] * 5.0), 0, sin(e[0] * 5.0)) * 0.62 * e[2])
			var rows: Array = []
			for r in 5:
				var line: Array = []
				var up := -0.25 + 1.1 * r / 4.0
				for i in 7:
					var a := TAU * (i + 0.5 * (r % 2)) / 7.0
					var out: float = [0.62, 0.66, 0.6, 0.4, 0.0][r] * rng.randf_range(0.82, 1.12)
					line.append(at + Vector3(cos(a) * out, up * rng.randf_range(0.9, 1.05) if r < 4 else 0.86, sin(a) * out * 0.85) * w)
				rows.append(line)
			for r in 4:
				for i in 7:
					var j := (i + 1) % 7
					var q: Array = [rows[r][i], rows[r][j], rows[r + 1][j], rows[r + 1][i]]
					for v: int in [0, 1, 2, 0, 2, 3]:
						st.add_vertex(q[v])


## Tufts of long leaves in the water by the shore; not everywhere: elsewhere one gets out.
func _reeds(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 26:
		var a := TAU * i / 26.0 + 0.1
		if sin(a * 2.0 + 0.6) < 0.1:
			continue
		var foot := point(a, rng.randf_range(0.88, 0.96)) + Vector3.UP * (SURFACE - 0.1)
		for b in 11:
			var way := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
			var side := way.cross(Vector3.UP) * rng.randf_range(0.025, 0.045)
			var h := rng.randf_range(0.7, 1.55)
			var p0 := foot + way * rng.randf_range(0.0, 0.22)
			var p1 := p0 + way * 0.12 * h + Vector3.UP * h * 0.62
			var p2 := p0 + way * rng.randf_range(0.3, 0.55) * h + Vector3.UP * h
			for v: Vector3 in [p0 - side, p0 + side, p1 + side, p0 - side, p1 + side, p1 - side, p1 - side, p1 + side, p2]:
				st.add_vertex(v)
			for v: Vector3 in [p0 + side, p0 - side, p1 + side, p1 + side, p0 - side, p1 - side, p1 + side, p1 - side, p2]:
				st.add_vertex(v)


func _sheet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in ROUND:
		var a := (point(TAU * i / ROUND, 1.0) - MID) * Vector3(1, 0, 1)
		var b := (point(TAU * (i + 1) / ROUND, 1.0) - MID) * Vector3(1, 0, 1)
		for v: Vector3 in [Vector3.ZERO, a, b]:
			st.add_vertex(v)
	return st.commit()


## Something goes into (or comes out of) the water; `size` 1 = the dive of the parkour scene, 1.6 = heavier.
func splash(p: Vector3, size: float) -> void:
	_own[_turn] = Vector4(p.x - MID.x, p.z - MID.z, 0.0, minf(size, 1.4))
	_turn = (_turn + 1) % _own.size()
	var at := Vector3(p.x, SURFACE + 0.05, p.z)
	var heavy := size > 0.9
	for n in (2 if size > 1.2 else 1):
		var big := 1.5 if heavy else 1.0
		var d: CPUParticles3D = _drops.pop_front()
		_drops.append(d)
		d.position = at
		d.spread = 40.0 + 14.0 * n
		d.amount = maxi(int(D19Detail.value("parkour_splash") * clampf(size * 0.9, 0.12, 1.0)), 3)
		d.initial_velocity_min = 2.5 * size
		d.initial_velocity_max = 11.0 * size * big
		var f: CPUParticles3D = _foam.pop_front()
		_foam.append(f)
		f.position = at
		f.spread = 24.0 * big * big + 12.0 * n
		f.scale_amount_min = 0.7 * big * maxf(size, 0.6 if heavy else 0.22)
		f.scale_amount_max = 1.9 * big * maxf(size, 0.6 if heavy else 0.22)
		f.initial_velocity_min = 1.5 * size
		f.initial_velocity_max = 8.0 * size * big
		f.restart()
		d.restart()
	if heavy:  # the hole closes: a high column
		get_tree().create_timer(0.22, false).timeout.connect(_column.bind(at))
	if size > 1.2:
		get_tree().create_timer(0.4, false).timeout.connect(_column.bind(at))


func _process(delta: float) -> void:
	if _water == null:
		return
	for i in _own.size():
		_own[i].z += delta
	_water.set_shader_parameter("rings", _own)
	if walk == null:
		return
	var wet := over(walk.at) and walk.at.y + 0.95 < SURFACE
	_bubbles.emitting = wet
	_bubbles.visible = wet
	_bubbles.position = walk.at + Vector3.UP

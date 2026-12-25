class_name D27Road
extends RefCounted
## Draft 27, step 4: the street from photos ([d27_real] road, numbers in [d27_road]; false = the
## flat coloured road from before). One surface for tar, paint, repairs, broken edge and dirt
## shoulder, painted kerb stones with rounded edges, paver footpaths, grass with bare places.
##   D27Road.surface(builder, D27Road.straight(-10.0, 1750.0), Vector4(4, 8, 0, 1))   # RoadBuilder._build_env_road
##   D27Road.kerb(builder, frames, side, width, height)
##   D27Road.look("footpath")      # the material of a flat piece (null: not one of these)
##   D27Road.rain(0.5)             # EnvRain: how wet everything is
## Shaders: shaders/d27_road, d27_flat, d27_kerb (+ _low), pictures w_* (make_real_models.gd,
## from blender_real/road_tiles.py). Heights and everything you can bump into stay as they were.

const KINDS := {"footpath": "paver", "bg_forecourt": "paver", "grass": "ground", "ground": "ground", "lane_dust": "dirt", "traffic_asphalt": "tar", "lonely_dust": "dirt"}

static var _made := {}
static var _wet := 0.0


static func on() -> bool:
	return D27Real.on("road") and ResourceLoader.exists("res://assets/textures/real/w_damage.res")


static func v(key: String) -> Variant:
	return Config.value("d27_road", key)


static func look(key: String) -> ShaderMaterial:
	return _flat(KINDS[key]) if on() and KINDS.has(key) else null


static func rain(t: float) -> void:
	_wet = t
	D27Kit.rain(t)
	D27People.rain(t)
	D27Traffic.rain(t)
	for m: ShaderMaterial in _made.values():
		m.set_shader_parameter("wet", t)


static func _new(key: String, shader: String, pictures: Dictionary, numbers: Dictionary) -> ShaderMaterial:
	var id := key + ("_low" if D19Detail.low() else "")
	if _made.has(id):
		return _made[id]
	var m := ShaderMaterial.new()
	_made[id] = m
	m.shader = load("res://shaders/d27_%s%s.gdshader" % [shader, "_low" if D19Detail.low() else ""])
	pictures.merge({"noise": "w_noise", "dirt_color": "w_dirt_color", "dirt_normal": "w_dirt_normal"})
	for p: String in pictures:
		if not (D19Detail.low() and p.ends_with("_normal")):
			m.set_shader_parameter(p, D27Real.picture(pictures[p]))
	numbers.merge({"dirt_tint": _rgb("dirt_tint"), "puddles": v("puddles"), "wet": _wet})
	for p: String in numbers:
		m.set_shader_parameter(p, numbers[p])
	return m


## Colours here are plain factors, not pictures' colours.
static func _rgb(key: String) -> Vector3:
	var c: Color = v(key)
	return Vector3(c.r, c.g, c.b)


static func _flat(kind: String) -> ShaderMaterial:
	var f: Dictionary = (v("flat") as Dictionary)[kind]
	return _new(kind, "flat", {"top_color": f.picture + "_color", "top_normal": f.picture + "_normal"},
			{"top_size": f.size, "top_tint": Vector3(f.tint.r, f.tint.g, f.tint.b), "dirty": f.dirty, "seam": f.seam})


## `shape`: half width of the tar, how far left the dirt goes, 1 = broken on both sides (a lane),
## 1 = lane paint.
static func _tar(shape: Vector4) -> ShaderMaterial:
	var r := func(key: String) -> float: return float(Config.value("env_road", key))
	return _new("road %s" % shape, "road", {"tar_color": "w_asphalt_color", "tar_normal": "w_asphalt_normal", "damage": "w_damage"},
			{"tar_tint": _rgb("tar_tint"), "paint_color": _rgb("paint"), "half_width": shape.x, "outer": shape.y, "both": shape.z, "paint": shape.w,
			"ragged": v("ragged"), "worn": v("worn"), "dash": Vector4(r.call("dash_every"), r.call("dash_length"), r.call("dash_width"), 0.0),
			"edge": Vector4(r.call("edge_inset"), r.call("edge_width"), 0.0, 0.0)})


# --- Ways: a list of [point in the middle, towards its left side, metres along] ---

static func straight(d0: float, d1: float) -> Array:
	var way := []
	var n := maxi(ceili((d1 - d0) / float(v("piece"))), 1)
	for i in n + 1:
		var d := lerpf(d0, d1, float(i) / n)
		way.append([Track.point(d, 0.0), Track.point(0.0, 1.0), d])
	return way


## Round a bend: centre (distance, side), radius of the road's middle, from angle to angle.
static func bend(cd: float, cs: float, r: float, t0: float, t1: float, along: float, steps := 24) -> Array:
	var way := []
	for i in steps + 1:
		var t := lerpf(t0, t1, float(i) / steps)
		way.append([Track.point(cd + r * cos(t), cs + r * sin(t)), Track.point(-cos(t), -sin(t)), along + r * absf(t - t0)])
	return way


## A new scene starts dry: the materials outlive the old one (RoadBuilder._build_ground_and_road).
static func dry() -> void:
	rain(0.0)


## The profile `line` ([side, height, metres round it, painted]) drawn along the way.
static func _sweep(way: Array, line: Array, lift: float, caps: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(f: Array, q: Array, n: Vector3) -> void:
		st.set_normal(n)
		st.set_uv(Vector2(q[2], f[2]))
		st.set_uv2(Vector2(q[1], q[3]))
		st.add_vertex(f[0] + f[1] * q[0] + Vector3.UP * (q[1] + lift))
	for i in way.size() - 1:
		var a: Array = way[i]
		var b: Array = way[i + 1]
		for k in line.size() - 1:
			var p: Array = line[k]
			var q: Array = line[k + 1]
			var na: Vector3 = (Vector3.UP * (q[0] - p[0]) - a[1] * (q[1] - p[1])).normalized()
			var nb: Vector3 = (Vector3.UP * (q[0] - p[0]) - b[1] * (q[1] - p[1])).normalized()
			for x: Array in [[a, p, na], [b, q, nb], [b, p, nb], [a, p, na], [a, q, na], [b, q, nb]]:
				put.call(x[0], x[1], x[2])
	if caps:
		for e: Array in [[way[0], way[1], false], [way[-1], way[-2], true]]:
			var n: Vector3 = (e[0][0] - e[1][0]).normalized()
			for k in range(1, line.size() - 1):
				for j: int in ([0, k + 1, k] if e[2] else [0, k, k + 1]):
					put.call(e[0], line[j], n)
	return st.commit()


static func _show(to: Node3D, called: String, mesh: ArrayMesh, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi, true)


## Tar and shoulder in one piece: from `right` (metres left of the middle, so mostly minus) to shape.y.
static func surface(to: Node3D, way: Array, shape: Vector4, lift := 0.0, right := INF) -> void:
	var r := -shape.x if right == INF else right
	var under := float(Config.value("env_roadside", "kerb_width"))  # (dirt also where the kerb is open)
	var line := [[r, 0.0, r, 0.0], [shape.x - 0.3, 0.0, shape.x - 0.3, 0.0], [shape.x + 0.2, 0.01, shape.x + 0.2, 0.0], [shape.y + under, 0.01, shape.y + under, 0.0]]
	if shape.z > 0.5:
		line = [[r, 0.0, r, 0.0], [shape.y, 0.0, shape.y, 0.0]]
	var cut := 8  # (pieces, so that what is behind the camera is left out)
	var i := 0
	while i < way.size() - 1:
		_show(to, "Street", _sweep(way.slice(i, i + cut + 1), line, lift, false), _tar(shape))
		i += cut


## Kerb stones; `side`: the edge nearer the road's middle, `out` 1 = left of the road, -1 = right.
static func kerb(to: Node3D, way: Array, side: float, out: float, width: float, height: float, lift := 0.0) -> void:
	var b := float(v("kerb_round"))
	var line := [[0.0, -0.03], [0.0, height - b], [b * 0.4, height - b * 0.3], [b, height], [width - b * 0.5, height], [width, height - b * 0.5], [width, -0.03]]
	var full := []
	var u := 0.0
	for k in line.size():
		if k > 0:
			u += Vector2(line[k][0] - line[k - 1][0], line[k][1] - line[k - 1][1]).length()
		full.append([side + line[k][0] * out, line[k][1], u, 1.0])
	if out < 0.0:
		full.reverse()
	_show(to, "Kerb", _sweep(way, full, lift, true), _new("kerb", "kerb", {"stone": "w_kerb_color"},
			{"block": float(Config.value("env_roadside", "kerb_block")), "black": _rgb("kerb_black"), "white": _rgb("kerb_white")}))

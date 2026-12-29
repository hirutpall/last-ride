class_name D42Park
extends D29Parks
## Draft 42: the riverside garden of Gauhati, from the ghat along the whole bank to the foot of Belle View Point ([d42_park]; switch
## `enabled`). Of our own design and with a name of our own: after the idea of such a park (promenade, lawns, pergolas, lamps), no gate,
## sign or building of the real one is copied. Built in pieces of `piece` metres, far ones are left out.
##   _line      the bank as a line; at(s, d): `s` metres along it, `d` metres inland; `deep` how wide the garden is there
##   build      promenade, winding path, lawns, lamps, trees; then by turns: _gate, _pergola, _pavilion, _gym, _play, _beds

var _pts := PackedVector3Array()
var _at := PackedFloat32Array()
var _long := 0.0
var _f := Transform3D()

const MORE := {"lawn": Color(0.3, 0.43, 0.16, 0.85), "tile": Color(0.66, 0.62, 0.57, D29Look.PAVE), "band": Color(0.36, 0.33, 0.32, 0.85), "bamboo": Color(0.7, 0.55, 0.28, 1), "teal": Color(0.09, 0.36, 0.36, 1),
	"ochre": Color(0.78, 0.5, 0.16, 1), "white": Color(0.88, 0.85, 0.8, 1), "vine": Color(0.2, 0.38, 0.12, D29Look.LEAF), "pink": Color(0.86, 0.3, 0.45, 1), "yellow": Color(0.92, 0.7, 0.18, 1), "stone": Color(0.5, 0.47, 0.44, 0.85), "steel": Color(0.32, 0.34, 0.36, 1)}


static func there() -> bool:
	return Config.has_value("d42_park", "enabled") and bool(Config.value("d42_park", "enabled"))


static func n(key: String) -> float:
	return float(Config.value("d42_park", key))


func at(s: float, d: float, up := 0.0) -> Vector3:
	s = clampf(s, 0.0, _long - 0.01)
	var i := clampi(_at.bsearch(s, false), 1, _pts.size() - 1)
	var p := _pts[i - 1].lerp(_pts[i], (s - _at[i - 1]) / maxf(_at[i] - _at[i - 1], 0.001))
	return p + _in(s) * d + Vector3.UP * up


func _in(s: float) -> Vector3:      # (inland, over some metres, so that corners are round)
	var a := _place(s - 9.0)
	var b := _place(s + 9.0)
	return -(b - a).normalized().cross(Vector3.UP) * -1.0


func _place(s: float) -> Vector3:
	s = clampf(s, 0.0, _long - 0.01)
	var i := clampi(_at.bsearch(s, false), 1, _pts.size() - 1)
	return _pts[i - 1].lerp(_pts[i], (s - _at[i - 1]) / maxf(_at[i] - _at[i - 1], 0.001))


## x = along, z = to the river.
func frame(s: float, d: float) -> Transform3D:
	var z := -_in(s)
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), at(s, d))


func deep(s: float) -> float:
	return lerpf(n("deep"), 6.5, smoothstep(n("narrow") - 40.0, n("narrow"), _place(s).x))


func _new() -> void:
	var c := D29Places.COL.duplicate()
	c.merge(COL, true)
	c.merge(MORE, true)
	g = D29Shapes.new().paints(c)


func build(p: D29Places) -> void:
	pl = p
	_rng.seed = 4242
	var t := Time.get_ticks_msec()
	for q in D29City.bank():
		if q.x > n("from") and q.x < n("to"):
			_pts.append(Vector3(q.x, 0, q.y))
			_long += _pts[-1].distance_to(_pts[-2]) if _pts.size() > 1 else 0.0
			_at.append(_long)
	var kinds := ["_gate", "_beds", "_pergola", "_gym", "_pavilion", "_beds", "_pergola", "_play", "_gate", "_pergola", "_beds", "_pavilion"]
	var piece := n("piece")
	var k := 0
	var s := 0.0
	while s < _long - 4.0:
		var e := minf(s + piece, _long)
		_new()
		_ways(s, e)
		if deep(s) > 20.0 and deep(e) > 20.0:
			_f = frame((s + e) / 2, 0.0)
			g.frame = _f
			call(kinds[k % kinds.size()], (s + e) / 2)
			g.frame = Transform3D()
		var m := g.node(n("seen_low") if D19Detail.low() else n("seen"))
		m.name = "Garden%d" % k
		add_child(m)
		s = e
		k += 1
	pl.spots["garden"] = at(60.0, 4.0, 0.05)
	print("[D42Park] %.0f m of riverside garden, %d pieces, %d ms (d42_park.gd; [d42_park])" % [_long, k, Time.get_ticks_msec() - t])


## The promenade, the lawn, the winding path, lamps, benches, trees from `a` to `b`.
func _ways(a: float, b: float) -> void:
	var step := 4.0
	var s := a
	while s < b - 0.1:
		var e := minf(s + step, b)
		var w := deep(s)
		var x := deep(e)
		var wide := minf(n("promenade"), w - 1.2)
		var u := at(s, 0.7, 0.07)
		var v := at(e, 0.7, 0.07)
		g.quad("tile", at(s, 0.7 + wide, 0.07), u, v, at(e, 0.7 + minf(n("promenade"), x - 1.2), 0.07), true)
		if int(s / step) % 2 == 0:      # (dark bands across it)
			g.quad("band", at(s, 0.7 + wide, 0.085), at(s, 0.7, 0.085), at(s + 0.5, 0.7, 0.085), at(s + 0.5, 0.7 + wide, 0.085), true)
		if w > 14.0:
			var in_ := 0.7 + n("promenade")
			g.quad("lawn", at(s, w, 0.05), at(s, in_, 0.05), at(e, in_, 0.05), at(e, x, 0.05), true)
			g.bar("stone", at(s, in_, 0.12), at(e, in_, 0.12), 0.2, 0.24)
			g.bar("stone", at(s, w, 0.12), at(e, x, 0.12), 0.2, 0.24)
			var p := _wind(s)
			var q := _wind(e)
			g.quad("path", at(s, p + 1.2, 0.075), at(s, p - 1.2, 0.075), at(e, q - 1.2, 0.075), at(e, q + 1.2, 0.075), true)
		s = e
	# Lamps: tall thin ones that glow over half their height along the river, low ones at the path.
	s = ceilf(a / 14.0) * 14.0
	while s < b:
		var p := at(s, 1.3)
		g.post("steel", 0.07, 5.2, p, 6)
		g.block("glowing", Vector3(0.16, 2.3, 0.16), p + Vector3.UP * 3.9)
		pl.hard(Transform3D(Basis(), p), Vector3(0.18, 5.0, 0.18), Vector3.UP * 2.5)
		if deep(s) > 14.0:
			_bench(Transform3D(), at(s + 7.0, 0.7 + n("promenade") + 0.7), atan2(-_in(s).x, -_in(s).z))
			var o := at(s + 5.0, deep(s) - 2.2)
			if absf(fposmod(s, n("piece")) - n("piece") / 2) > 9.0:
				pl.city.tree(o, int(s) % 3 == 0)
		s += 14.0
	s = ceilf(a / 7.0) * 7.0
	while s < b:
		if deep(s) > 14.0:
			var p := at(s, _wind(s) + (1.6 if int(s / 7.0) % 2 else -1.6))
			g.post("steel", 0.08, 0.72, p, 6)
			g.block("glowing", Vector3(0.17, 0.16, 0.17), p + Vector3.UP * 0.78)
		s += 7.0


func _wind(s: float) -> float:
	return 15.5 + sin(s / 17.0) * 3.4


func _bush(p: Vector3, r: float, flowers := "") -> void:
	g.turned("vine", p, [[r * 0.8, 0.0], [r, r * 0.5], [r * 0.6, r * 1.0], [0.0, r * 1.15]], 7)
	if flowers != "":
		for k in 5:
			var a := TAU * k / 5.0 + p.x
			g.block(flowers, Vector3(0.12, 0.1, 0.12), p + Vector3(cos(a) * r * 0.72, r * 0.85, sin(a) * r * 0.72), a)


# --- what stands in it (x along the river, z = minus metres inland) ---------------------------------------------------------------------

## A gate towards the town: two teal towers with woven bands, a bamboo roof bent like a boat, a bell-metal bowl on top; a path to the road.
func _gate(_s: float) -> void:
	var z := -deep(_s) + 0.6
	for x: float in [-3.1, 3.1]:
		g.block("teal", Vector3(1.2, 4.6, 1.2), Vector3(x, 2.3, z))
		for y: float in [0.5, 1.5, 2.5, 3.5]:
			g.block("ochre", Vector3(1.26, 0.16, 1.26), Vector3(x, y, z))
			for k in 3:
				g.block("white", Vector3(0.16, 0.3, 1.28), Vector3(x - 0.36 + k * 0.36, y + 0.5, z), 0.0)
		g.block("white", Vector3(1.5, 0.22, 1.5), Vector3(x, 4.7, z))
		pl.hard(_f, Vector3(1.2, 4.8, 1.2), Vector3(x, 2.4, z))
	for i in 10:
		var a := -5.0 + i
		var h := func(v: float) -> float: return 5.0 + 0.045 * v * v
		for d: float in [-1.0, 1.0]:
			g.quad("bamboo", Vector3(a, h.call(a), z + d * 1.5), Vector3(a, h.call(a) + 0.75, z), Vector3(a + 1, h.call(a + 1) + 0.75, z), Vector3(a + 1, h.call(a + 1), z + d * 1.5), true)
	g.turned("ochre", Vector3(0, 5.7, z), [[0.12, 0.0], [0.34, 0.08], [0.12, 0.3], [0.1, 0.5], [0.5, 0.82], [0.55, 0.95], [0.0, 1.0]], 12)
	g.block("teal", Vector3(5.0, 0.85, 0.2), Vector3(0, 4.35, z))
	for d: float in [-1.0, 1.0]:
		_text(_f * Transform3D(Basis(Vector3.UP, 0.0 if d > 0 else PI), Vector3(0, 4.35, z + d * 0.12)), str(Config.value("d42_park", "name")), 0.62, Color(1.0, 0.88, 0.6))
	g.quad("path", Vector3(-2.2, 0.08, z), Vector3(2.2, 0.08, z), Vector3(2.2, 0.08, -5.0), Vector3(-2.2, 0.08, -5.0), true)
	# (out to the road, as far as it is)
	var out := 0.0
	while out < 34.0 and pl.city.on_road(_f * Vector3(0, 0, z - out)) > 0.4 and pl.city.on_path(_f * Vector3(0, 0, z - out)) > 0.2:
		out += 1.0
	if out < 34.0:
		g.quad("path", Vector3(-2.2, 0.07, z - out), Vector3(2.2, 0.07, z - out), Vector3(2.2, 0.07, z), Vector3(-2.2, 0.07, z), true)
	for x: float in [-4.6, 4.6]:
		for k in 4:
			_bush(Vector3(x, 0, z + 2.0 + k * 1.7), 0.5, "pink" if k % 2 else "yellow")
	pl.stand(_f, Vector3(1.4, 0, z + 2.5), Vector3(-1, 0, 0), "talk")
	pl.stand(_f, Vector3(0.4, 0, z + 2.5), Vector3(1, 0, 0), "talk")


## Over the promenade: posts of bamboo, beams, vines and hanging flower pots.
func _pergola(_s: float) -> void:
	for i in 5:
		var x := -8.0 + i * 4.0
		for z: float in [-1.0, -5.6]:
			g.post("bamboo", 0.11, 3.0, Vector3(x, 0, z), 7)
			pl.hard(_f, Vector3(0.24, 3.0, 0.24), Vector3(x, 1.5, z))
			for k in 4:
				g.ball("vine", 0.24 + 0.05 * (k % 2), g.frame * Vector3(x + 0.1 * sin(k * 2.0), 0.5 + k * 0.75, z + 0.08 * cos(k * 3.0)), 6)
		g.bar("bamboo", Vector3(x, 3.05, -0.5), Vector3(x, 3.05, -6.1), 0.12)
		if i < 4:
			for k in 3:
				g.bar("vine", Vector3(x + 1.0 * k, 3.18, -0.7), Vector3(x + 1.0 * k + 0.6, 3.2, -5.9), 0.4, 0.22)
			g.post("terra", 0.15, 0.2, Vector3(x + 2.0, 2.35, -1.0), 7)
			g.ball("pink" if i % 2 else "yellow", 0.17, g.frame * Vector3(x + 2.0, 2.62, -1.0), 6)
			g.block("glowing", Vector3(0.14, 0.2, 0.14), Vector3(x + 2.0, 2.72, -5.6))
	for z: float in [-1.0, -5.6]:
		g.bar("bamboo", Vector3(-8.3, 3.0, z), Vector3(8.3, 3.0, z), 0.13)
	pl.stand(_f, Vector3(3.0, 0, -1.6), Vector3(0, 0, 1), "phone")


## A round house without walls; its roof is a big woven sun hat (japi).
func _pavilion(_s: float) -> void:
	var c := Vector3(0, 0, -15.5)
	g.turned("stone", c, [[4.7, 0.0], [4.7, 0.18], [0.0, 0.19]], 20)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var p := c + Vector3(cos(a) * 3.7, 0.18, sin(a) * 3.7)
		g.post("bamboo", 0.13, 2.9, p, 7)
		pl.hard(_f, Vector3(0.28, 3.0, 0.28), p + Vector3.UP * 1.5)
		if k % 2 == 0:
			_bench(_f, c + Vector3(cos(a + 0.39) * 3.2, 0.18, sin(a + 0.39) * 3.2), -(a + 0.39) - PI / 2)
	g.turned("bamboo", c + Vector3.UP * 3.0, [[5.2, 0.0], [5.0, 0.1], [2.4, 0.95], [1.3, 1.6], [0.5, 2.35], [0.0, 2.6]], 24)
	for q: Array in [[4.6, 0.26, "red"], [3.3, 0.68, "teal"], [1.7, 1.42, "red"]]:
		g.turned(q[2], c + Vector3.UP * (3.0 + float(q[1])), [[float(q[0]) + 0.1, 0.0], [float(q[0]), 0.09], [float(q[0]) - 0.25, 0.12]], 24)
	g.block("glowing", Vector3(0.4, 0.3, 0.4), c + Vector3.UP * 2.9)
	pl.stand(_f, c + Vector3(0.6, 0.18, 0), Vector3(-1, 0, 0), "talk")
	pl.stand(_f, c + Vector3(-0.5, 0.18, 0), Vector3(1, 0, 0), "talk")


func _beds(_s: float) -> void:
	for x: float in [-13.0, 0.0, 13.0]:
		_bed(Vector3(x, 0, -9.2), 3.6, 1.1, ["pink", "yellow", "red"], 14)
	for k in 9:
		_bush(Vector3(-16.0 + k * 4.0, 0, -deep(_s) + 1.0), 0.62)
	pl.stand(_f, Vector3(5.5, 0, -1.6), Vector3(0, 0, 1), "stand")


## Bars for training in the open air.
func _gym(_s: float) -> void:
	var z := -9.6
	g.block("stone", Vector3(12.0, 0.1, 5.0), Vector3(0, 0.05, z))
	for q: Array in [[-4.4, 2.4], [-2.6, 2.1], [-0.8, 1.2]]:
		for d: float in [-0.8, 0.8]:
			g.post("teal", 0.05, q[1], Vector3(q[0], 0.1, z + d), 6)
			pl.hard(_f, Vector3(0.14, q[1], 0.14), Vector3(q[0], float(q[1]) / 2, z + d))
		g.bar("steel", Vector3(q[0], q[1], z - 0.8), Vector3(q[0], q[1], z + 0.8), 0.05)
	for d: float in [-0.3, 0.3]:
		g.bar("ochre", Vector3(1.4, 1.15, z + d), Vector3(4.0, 1.15, z + d), 0.05)
		for x: float in [1.6, 3.8]:
			g.post("teal", 0.05, 1.1, Vector3(x, 0.1, z + d), 6)
	pl.hard(_f, Vector3(2.6, 1.2, 0.7), Vector3(2.7, 0.6, z))
	pl.stand(_f, Vector3(5.0, 0.1, z), Vector3(-1, 0, 0), "stand")


## For the children: a slide, two swings.
func _play(_s: float) -> void:
	var z := -9.8
	g.block("ochre", Vector3(13.0, 0.08, 5.6), Vector3(0, 0.04, z))
	for q: Vector2 in [Vector2(-4.6, -0.5), Vector2(-3.4, -0.5), Vector2(-4.6, 0.5), Vector2(-3.4, 0.5)]:
		g.post("teal", 0.06, 1.7, Vector3(q.x, 0, z + q.y), 6)
	g.block("teal", Vector3(1.4, 0.08, 1.2), Vector3(-4.0, 1.6, z))
	g.quad("yellow", Vector3(-3.3, 1.65, z - 0.4), Vector3(-3.3, 1.65, z + 0.4), Vector3(-0.8, 0.25, z + 0.4), Vector3(-0.8, 0.25, z - 0.4), true)
	pl.hard(_f, Vector3(1.4, 1.7, 1.2), Vector3(-4.0, 0.85, z))
	for x: float in [2.0, 5.6]:
		for d: float in [-0.9, 0.9]:
			g.bar("pink", Vector3(x, 0, z + d), Vector3(x, 2.5, z), 0.09)
		pl.hard(_f, Vector3(0.2, 2.5, 1.4), Vector3(x, 1.25, z))
	g.bar("pink", Vector3(2.0, 2.5, z), Vector3(5.6, 2.5, z), 0.09)
	for x: float in [3.0, 4.5]:
		for d: float in [-0.22, 0.22]:
			g.bar("steel", Vector3(x + d, 2.5, z), Vector3(x + d, 0.6, z), 0.02)
		g.block("yellow", Vector3(0.5, 0.05, 0.24), Vector3(x, 0.6, z))

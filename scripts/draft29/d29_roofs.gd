class_name D29Roofs
extends Node3D
## Draft 30: the flat roofs of the houses in Gauhati can be walked on ([d30_roofs] in data/draft4.cfg). On each stands the little
## house of the stairs, or a hatch where there is no room; now and then a line with washing. Drawn with the near houses
## (`draw`, from D29City._near, on another thread); parapet, stair house and water tank are solid only close to him while he is
## up there or flies (`_solid`), so that the runs up the low houses go as before.
## At the door: GO DOWN to the street. Places for D29Treasure: `box_at`. D24Jet asks `stand_at` where to put his feet.

const HUT := 2.0
const RIM := 0.8

var city: D29City
var walk: D22Walk
var jet: D24Jet
var _bodies := {}      # Vector2i of a square, number of the house -> StaticBody3D
var _t := 0.0


static func on() -> bool:
	return Config.has_value("d30_roofs", "enabled") and bool(Config.value("d30_roofs", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d30_roofs", key))


static func flat(h: Dictionary) -> bool:
	return not h["k"] in ["assam", "college"]


## Has it a water tank in its middle?
static func tank(h: Dictionary) -> bool:
	return flat(h) and not h["back"] and (int(h["seed"]) / 7) % 10 < 6


## A corner of the roof with room for `size`: its middle as [x, z] in the frame of the house, `which` = the first corner to try.
static func _corner(h: Dictionary, f: Array, size: float, which: int) -> Vector2:
	var half := Vector2(f[1], f[2]) / 2.0 - Vector2.ONE * (size / 2.0 + 0.45)
	if half.x < 0.0 or half.y < 0.0:
		return Vector2.INF
	for i in 4:
		var k := (which + i) % 4
		var c := Vector2(half.x * (1 if k in [0, 3] else -1), half.y * (1 if k < 2 else -1))
		var fits := true
		for e: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			var q: Vector3 = f[0] * Vector3(c.x + e.x * (size / 2 + 0.2), 0, c.y + e.y * (size / 2 + 0.2))
			fits = fits and Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), h["poly"])
		var m: Vector3 = f[0] * Vector3(c.x, 0, c.y)
		if fits and (not tank(h) or Vector2(m.x, m.z).distance_to(h["mid"]) > size / 2 * 1.42 + 1.75):
			return c
	return Vector2.INF


## The house of the stairs: {t: its frame on the roof (its door looks along -x), hut: or only a hatch, corner}; {} = none.
static func door(h: Dictionary) -> Dictionary:
	if not flat(h):
		return {}
	var f := D29City._assam_frame(h)
	var hut := true
	var c := _corner(h, f, HUT, int(h["seed"]) % 4)
	if c == Vector2.INF:
		hut = false
		c = _corner(h, f, 1.0, int(h["seed"]) % 4)
	if c == Vector2.INF:
		return {}
	var t: Transform3D = f[0]
	t.origin = t * Vector3(c.x, h["top"], c.y)
	if c.x < 0.0:
		t.basis = t.basis * Basis(Vector3.UP, PI)
	return {"t": t, "hut": hut}


## Where a token box stands: a corner away from the stairs.
static func box_at(h: Dictionary) -> Vector3:
	var f := D29City._assam_frame(h)
	var d := door(h)
	if d.is_empty():
		return Vector3.INF
	for i in 4:
		var c := _corner(h, f, 1.3, (int(h["seed"]) + 2 + i) % 4)
		if c == Vector2.INF:
			return Vector3.INF
		var p: Vector3 = f[0] * Vector3(c.x, h["top"] + 0.02, c.y)
		if p.distance_to((d["t"] as Transform3D).origin) > 3.2:
			return p
	return Vector3.INF


## (another thread)
static func draw(g: D29Shapes, h: Dictionary) -> void:
	if not on():
		return
	var t: Color = h["tint"]
	if h["back"]:      # (the houses of the second row have only the outside of their rim)
		g.paints({"rim": Color(t, D24Boxes.PLASTER)})
		for e: Array in D29City._edges(h["poly"]):
			var a: Vector3 = e[0] + Vector3.UP * (h["top"] + RIM)
			var b: Vector3 = a + e[1] * e[3]
			var in_: Vector3 = -e[2] * 0.15
			g.quad("rim", a, b, b + in_, a + in_)
			g.quad("rim", b + in_ + Vector3.DOWN * RIM, a + in_ + Vector3.DOWN * RIM, a + in_, b + in_)
	var d := door(h)
	if d.is_empty():
		return
	g.paints({"hut": Color(t, D24Boxes.PLASTER), "hut_lid": Color(0.52, 0.5, 0.47, D24Boxes.ROOF), "hut_door": Color([Color(0.16, 0.3, 0.26), Color(0.32, 0.16, 0.1), Color(0.17, 0.25, 0.36)][int(h["seed"]) % 3], D24Boxes.TIN)})
	var old := g.frame
	g.frame = d["t"]
	if d["hut"]:
		g.block("hut", Vector3(HUT, 2.2, HUT), Vector3(0, 1.1, 0))
		g.block("hut_lid", Vector3(HUT + 0.35, 0.12, HUT + 0.35), Vector3(-0.05, 2.26, 0))
		g.block("hut_door", Vector3(0.06, 1.9, 0.85), Vector3(-HUT / 2 - 0.02, 0.97, 0))
	else:
		g.block("hut_lid", Vector3(1.0, 0.22, 1.0), Vector3(0, 0.11, 0))
		g.block("hut_door", Vector3(0.84, 0.05, 0.84), Vector3(0, 0.24, 0))
	var f := D29City._assam_frame(h)
	if int(h["seed"]) % 5 < 2 and f[1] > 7.0 and f[2] > 7.0 and not h["real"]:      # the washing, along the ridge
		g.frame = f[0]
		var x: float = f[1] / 2 - 0.9 if (g.frame.affine_inverse() * (d["t"] as Transform3D).origin).x < 0.0 else -f[1] / 2 + 0.9
		var y: float = h["top"]
		var l: float = f[2] / 2 - 2.2
		for z: float in [-l, l]:
			g.block("pole", Vector3(0.05, 1.9, 0.05), Vector3(x, y + 0.95, z))
		g.block("wire", Vector3(0.015, 0.015, l * 2), Vector3(x, y + 1.85, 0))
		var colours := [Color(0.78, 0.2, 0.16), Color(0.86, 0.84, 0.78), Color(0.2, 0.36, 0.55), Color(0.85, 0.65, 0.2)]
		for i in 4:
			g.paints({"wash%d" % i: Color(colours[(i + int(h["seed"])) % 4], D24Boxes.PLAIN)})
			g.block("wash%d" % i, Vector3(0.02, 0.75, minf(0.6, l * 0.3)), Vector3(x, y + 1.46, l * (-0.66 + 0.44 * i)))
	g.frame = old


func begin(c: D29City, w: D22Walk, j: D24Jet) -> void:
	city = c
	walk = w
	jet = j
	c.roofs = self
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}


func _flies() -> bool:
	return jet != null and jet.on()


func _physics_process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.15
		_solid()


## The houses whose middle is not further than `far`: [key, number, house].
func _round(p: Vector3, far: float) -> Array:
	var out := []
	var lo := (Vector2(p.x - far, p.z - far) / D29City.CELL).floor()
	var hi := (Vector2(p.x + far, p.z + far) / D29City.CELL).floor()
	for x in range(int(lo.x), int(hi.x) + 1):
		for z in range(int(lo.y), int(hi.y) + 1):
			var k := Vector2i(x, z)
			var hs: Array = city.cell(k)["houses"]
			for i in hs.size():
				if flat(hs[i]) and (hs[i]["mid"] as Vector2).distance_to(Vector2(p.x, p.z)) < far:
					out.append([k, i, hs[i]])
	return out


func _solid() -> void:
	var up := walk.at.y > 3.0 or _flies()
	var near := _f("solid")
	var want := {}
	if up:
		for e: Array in _round(walk.at, near):
			if walk.at.y > e[2]["top"] - 4.0 and walk.at.y < e[2]["top"] + 45.0:
				want[[e[0], e[1]]] = e[2]
	for key: Array in want:
		if not _bodies.has(key):
			_bodies[key] = _make(want[key])
	for key: Array in _bodies.keys():
		var b: StaticBody3D = _bodies[key]
		if not want.has(key) and (not up or b.get_meta("mid").distance_to(Vector2(walk.at.x, walk.at.z)) > near + 12.0):
			b.queue_free()
			_bodies.erase(key)


func _make(h: Dictionary) -> StaticBody3D:
	var b := city.body("Roof")
	var top: float = h["top"]
	for e: Array in D29City._edges(h["poly"]):
		if e[3] < 0.2:
			continue
		var m: Vector3 = e[0] + e[1] * e[3] / 2 - e[2] * 0.075
		D29City._put(b, Vector3(e[3], RIM, 0.15), Transform3D(Basis(e[1], Vector3.UP, (e[1] as Vector3).cross(Vector3.UP)), m + Vector3.UP * (top + RIM / 2)))
	if tank(h):
		D29City._put(b, Vector3(1.2, 1.78, 1.2), Transform3D(Basis(), Vector3(h["mid"].x, top + 0.89, h["mid"].y)))
	var d := door(h)
	if not d.is_empty():
		var t: Transform3D = d["t"]
		D29City._put(b, Vector3(HUT, 2.32, HUT) if d["hut"] else Vector3(1.0, 0.26, 1.0), t * Transform3D(Basis(), Vector3(0, 1.16 if d["hut"] else 0.13, 0)))
	D38Houses.solid(b, h)
	b.set_meta("mid", h["mid"])
	add_child(b)
	return b


## The house on whose roof this is, {} = none.
func house_at(p: Vector3, off := 1.0) -> Dictionary:
	for e: Array in _round(p, 40.0):
		if absf(p.y - e[2]["top"]) < off and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), e[2]["poly"]):
			return e[2]
	return {}


## Somebody comes down at `p`: the nearest place on that roof where there is room for him (Vector3.INF: no roof under him).
func stand_at(p: Vector3) -> Vector3:
	var h := {}
	var high := -INF
	for e: Array in _round(p, 40.0):
		if e[2]["top"] < p.y + 2.5 and e[2]["top"] > high and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), e[2]["poly"]):
			h = e[2]
			high = h["top"]
	if h.is_empty() or city.jet_under(p) < high - 0.3:
		return Vector3.INF
	_make_sure(h)
	var foot := Vector3(p.x, high, p.z)
	for ring in 14 if D38Houses.tin(h).is_empty() else 44:      # (from under a tin roof it is farther to the open sky)
		for k in 1 if ring == 0 else 12:
			var q := foot + Vector3(ring * 0.3, 0, 0).rotated(Vector3.UP, TAU * k / 12.0)
			if Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), h["poly"]) and _free(q, h):
				return q
	return Vector3.INF


func _make_sure(h: Dictionary) -> void:
	for b: StaticBody3D in _bodies.values():
		if b.get_meta("mid") == h["mid"]:
			return
	_solid()


## Room for a man: away from the rim, the tank, the stairs.
static func _free(q: Vector3, h: Dictionary) -> bool:
	var p := Vector2(q.x, q.z)
	var poly: PackedVector2Array = h["poly"]
	for i in poly.size():
		if Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]).distance_to(p) < 0.62:
			return false
	if tank(h) and p.distance_to(h["mid"]) < 1.35:
		return false
	if D38Houses.under(q, h):      # (below the tin roof)
		return false
	var d := door(h)
	if not d.is_empty():
		var l: Vector3 = (d["t"] as Transform3D).affine_inverse() * q
		var half := (HUT if d["hut"] else 1.0) / 2 + 0.45
		if absf(l.x) < half and absf(l.z) < half:
			return false
	return true


# --- down to the street ------------------------------------------------------------------------------------------------------------

func _offer() -> Dictionary:
	if walk.at.y < 3.0 or _flies():
		return {}
	var h := house_at(walk.at, 0.5)
	if not h.is_empty():
		var l := _leap(h)
		if not l.is_empty():
			return l
	if walk.run_on:
		return {}
	var bare := jet == null or jet.kind == "" and D24Jet.owned_now == 0
	if h.is_empty():
		if not bare or not walk._ray(walk.at + Vector3.UP * 1.9, walk.at + Vector3.UP * 40.0).is_empty():
			return {}
		var n := D29Plan.near(walk.at)      # (on another roof, and nothing to fly away with)
		if absf((n["at"] as Vector3).y - walk.at.y) < 4.0 or n["off"] > 160.0:
			return {}
	else:
		var d := door(h)
		if not d.is_empty() and (walk.at - (d["t"] as Transform3D) * Vector3(-HUT / 2 - 0.5 if d["hut"] else 0.0, 0, 0)).length() > (1.1 if d["hut"] else 1.6):
			return {}
	return {"kind": "do", "text": str(Config.value("d30_roofs", "text")), "do": go_down.bind(h)}


var _look := 0
var _seen := {}


## At the rim, looking at another roof he can reach: a foot on the rim, and over ([d30_roofs] far, low, high). {} = none.
func _leap(h: Dictionary) -> Dictionary:
	var now := Time.get_ticks_msec()
	if now < _look:
		return _seen
	_look = now + 100
	_seen = {}
	var d := walk.facing
	var at := walk.at
	var poly: PackedVector2Array = h["poly"]
	var edge := INF
	for i in poly.size():
		var q: Variant = Geometry2D.segment_intersects_segment(Vector2(at.x, at.z), Vector2(at.x + d.x * 1.9, at.z + d.z * 1.9), poly[i], poly[(i + 1) % poly.size()])
		if q != null:
			edge = minf(edge, (q as Vector2).distance_to(Vector2(at.x, at.z)))
	if edge == INF:
		return {}
	var off := at + d * maxf(edge - 0.08, 0.0)
	off.y = h["top"] + RIM
	var others := _round(at, 32.0).filter(func(e: Array) -> bool:
		return e[2]["mid"] != h["mid"] and e[2]["top"] > h["top"] - _f("low") and e[2]["top"] < h["top"] + _f("high"))
	if others.is_empty():
		return {}
	for turn: float in [0.0, 0.15, -0.15, 0.32, -0.32]:
		var way := d.rotated(Vector3.UP, turn)
		var tries := 0
		for i in range(3, int(_f("far") / 0.3) + 1):
			var p := off + way * i * 0.3
			for e: Array in others:
				var o: Dictionary = e[2]
				if not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), o["poly"]):
					continue
				var to := Vector3(p.x, o["top"], p.z)
				if tries < 6 and _free(to, o) and walk._fits(to + Vector3.UP * 0.03):
					tries += 1
					if _clear(off, to):
						_seen = {"kind": "do", "text": str(Config.value("d30_roofs", "text_jump")), "do": leap.bind(off, to, way)}
						return _seen
	return {}


## Nothing in his way through the air, neither at his feet nor at his head.
func _clear(a: Vector3, b: Vector3) -> bool:
	var t := D22Parkour.air_time(a, b)
	for up: float in [0.12, 1.0, 1.75]:
		var last := a + Vector3.UP * up
		for i in range(1, 11):
			var q := D22Parkour.throw(a, b, t, i / 10.0) + Vector3.UP * up
			if not walk._ray(last, q).is_empty():
				return false
			last = q
	return true


func leap(off: Vector3, to: Vector3, way: Vector3) -> void:
	_seen = {}
	var t := D22Parkour.air_time(off, to)
	var list: Array = [{"clip": "gather", "secs": 0.3, "to": off},
		{"clip": "leap", "secs": t, "to": to, "cue": "dash_whoosh", "way": func(k: float) -> Vector3: return D22Parkour.throw(off, to, t, k)}]
	list.append_array(walk.parkour._down(to, way, off.y - to.y > 2.2, "leap"))
	await walk.parkour.play(list, way)


## Before the house, on the street.
func street(h: Dictionary) -> Vector3:
	if not h.is_empty():
		for front: bool in [true, false]:
			for e: Array in D29City._edges(h["poly"]):
				if bool(h["shops"][e[4]]) != front:
					continue
				for off: float in [1.6, 2.4, 3.4, 5.0]:
					var q: Vector3 = e[0] + e[1] * e[3] / 2 + e[2] * off + Vector3.UP * 0.4
					var y := walk._floor(q, 0.6, 1.2)
					if y > -INF and city.may_stand(q.x, q.z) and walk._fits(Vector3(q.x, y, q.z)):
						return Vector3(q.x, y, q.z)
	return city.landing_near(walk.at)


func go_down(h: Dictionary) -> void:
	AudioCues.play("cloth_change", 0.8)
	var l := CanvasLayer.new()
	l.layer = 60
	add_child(l)
	var dark := ColorRect.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0, 0, 0, 0)
	l.add_child(dark)
	var tw := create_tween()
	tw.tween_property(dark, "color:a", 1.0, 0.35)
	await tw.finished
	var to := street(h)
	var away := to - walk.at
	walk.put(to, atan2(-away.x, -away.z))
	walk.busy = true
	await get_tree().create_timer(0.35, false).timeout
	walk.busy = false
	tw = create_tween()
	tw.tween_property(dark, "color:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)

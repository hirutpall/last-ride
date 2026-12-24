class_name D23Hunt
extends Node3D
## Draft 23: the guards behind them in event 2 (D23Escape). Three guards (h0 h1 h2) run after them, vault what a guard can
## vault, stop where he cannot go on, aim, and fire all the time; further on others come (the same three men, out of
## sight for a moment). Every bullet passes close by and never hits: its line is measured against the bodies.
##   ways(film)            their three tracks, on the clock of D23Escape.way
##   step(film, delta)     fires, if the step has "guns": who may fire; "quiet": [[from, to], ...] in it
## Numbers: [d23_hunt].

const BONES := ["Head", "Spine2", "Hips", "LeftHand", "RightHand", "LeftForeArm", "RightForeArm", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]
const AIM := "pal/aim2"
const FIRE_RUN := "jl/runaim"
const LANE := [-0.75, 0.15, 0.85]

var tracks: Array[D23Track] = []
var close_ones := 0     # fired; how near the nearest one came (tests)
var nearest := 99.0
var _trails: Array[D22Trail] = []
var _next := 0
var _wait := 0.4
var _flash: Array[MeshInstance3D] = []
var _dim: Array[float] = []


static func _h(key: String) -> float:
	var x: Variant = Config.value("d23_hunt", key)
	return float((x as Array)[0 if D19Detail.low() else 1]) if x is Array else float(x)


static func on() -> bool:
	return Config.has_value("d23_hunt", "enabled") and bool(Config.value("d23_hunt", "enabled"))


func make() -> void:
	for i in int(_h("trails")):
		var tr := D22Trail.new()
		tr.top_level = true
		add_child(tr)
		_trails.append(tr)
	var g := Gradient.new()
	g.offsets = [0.0, 0.2, 0.5, 1.0]
	g.colors = [Color(1, 0.95, 0.75, 1), Color(1, 0.75, 0.3, 0.7), Color(1, 0.45, 0.1, 0.18), Color(1, 0.3, 0, 0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = t
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.7
	q.material = m
	for i in 3:
		var f := MeshInstance3D.new()
		f.mesh = q
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visible = false
		add_child(f)
		_flash.append(f)
		_dim.append(0.0)


# --- where they run -----------------------------------------------------------------------------------------------------------

func ways(film: D23Escape) -> void:
	var w := film.way
	tracks.clear()
	for i in 3:
		tracks.append(_way(film, w, i))


func _way(_film: D23Escape, w: D23Track, i: int) -> D23Track:
	var E := D23EscapePlace
	var g := D23Track.new(Vector3(0, 0, 5.2), w.reach)
	var gap := _h("behind") + 0.4 * i
	# 1. From the first corridor to the edge of the lab.
	g.wait(w.when("smash") + 0.9 + 0.3 * i, "jl/stand")
	for z: float in [-14.9, -19.3, E.DIVE]:
		_to(g, w, z + 1.4, gap)
		g.speed = 8.8
		g.over("vault", z, 0.85, 0.8)
	_to(g, w, -29.8, gap)
	g.leap(Vector3(0, 0, -37.4), 0.85)
	_to(g, w, -74.0, gap)
	_to(g, w, -110.0, gap)
	_to(g, w, -136.6, gap)
	g.leap(Vector3(0, 0, -145.6), 0.95)
	for k in E.BENCHES.size():
		var z: float = E.BENCHES[k]
		var deep := 1.5 if k == 5 else 0.9
		_to(g, w, z + (deep / 2 + 1.35) * 0.72 + 0.1, gap)
		g.speed = 8.8
		g.over("vault", z, 1.4 if k == 5 else 1.0, deep)
	_to(g, w, -197.6 + 0.5 * i, gap)
	g.wait(0.1, AIM)
	# 2. In the yard others run in below the shaft and fire up it.
	_until(g, w.when("clock") + 1.9)
	g.jump_to(Vector3(0, E.Y1, -219.0))
	_to(g, w, -243.5 + 0.6 * i, 1.0 + 0.2 * i)
	g.wait(0.1, AIM)
	# 3. Up the shaft behind them; up the high step; they fire from the balcony.
	_until(g, maxf(w.passes(-256.0) + 2.3 + 0.45 * i, w.when("high") + 0.5))
	g.jump_to(Vector3(0, E.Y3, -254.8))
	_to(g, w, -270.8, gap)
	g.up_wall(Vector3(0, E.Y4, -272.0))
	_to(g, w, -282.9, gap)
	g.wait(0.1, AIM)
	# 4. Out from behind the stair house on the high roof, to its end; down on the crane as far as the hole.
	_until(g, w.when("away") + 1.35 + 0.35 * i)
	g.jump_to(Vector3(-7.4, E.YR, -304.6))
	g.go(Vector3(-4.6, E.YR, -306.6), 0.42, FIRE_RUN, 0.0, 0.0)
	g.go(Vector3(0, E.YR, -311.5), 0.8, FIRE_RUN, 0.0, 0.0)
	g.speed = 8.8
	g.over("hurdle", -314.1, 0.45, 0.3)
	_to(g, w, -334.7, gap)
	g.go(Vector3(0, E.YR + E.WALL_H, -335.8), 0.42, "pk/stepon", 0.15, 0.7)
	g.leap(Vector3(0, E.YJ, -342.0), 0.95)
	g.go(g.at + Vector3(0, 0, -1.6), 0.3, "pk/recover")
	_to(g, w, -369.4 + 0.95 * i, gap)
	g.wait(0.1, AIM)
	# 5. (Nobody sees them come to the end of the arm.) From there onto the glass roof and the flight.
	_until(g, w.when("slide") - 0.3)
	g.jump_to(Vector3(0, E.YJ, -423.2 + 0.95 * i))
	g.wait(0.1, AIM)
	# 6. On the half floor of the hall, at the broken fence; then below, at the broken glass front.
	_until(g, w.when("lounge") + 2.4)  # late: the glass roof has cost them time
	g.jump_to(Vector3(0, E.YH, -510.0 + 0.8 * i))
	g.go(Vector3(0, E.YH, -520.9), 1.25, FIRE_RUN, 0.0, 0.0)
	g.wait(0.1, AIM)
	_until(g, w.when("canopy") + 0.1)
	g.jump_to(Vector3(0, E.YL, -540.8 - 0.4 * i))
	g.go(Vector3(0, E.YL, -547.2), 0.75, FIRE_RUN, 0.0, 0.0)
	g.wait(30.0, AIM)
	return g


## To z, there `gap` seconds after Player 1 was (never faster than a man runs), firing on the way.
static func _to(g: D23Track, w: D23Track, z: float, gap: float) -> void:
	var far := absf(g.at.z - z)
	if far < 0.05:
		return
	var secs := maxf(w.passes(z) + gap - g.t, far / 11.5)
	if secs > far / 5.0:  # he has time: he stops and aims, then runs on
		g.wait(secs - far / 8.8, AIM)
		secs = far / 8.8
	g.go(Vector3(g.at.x, g.at.y, z), secs, FIRE_RUN, 0.0, 0.0, clampf(far / secs / 8.6, 0.7, 1.3))


static func _until(g: D23Track, when_: float) -> void:
	if when_ > g.t:
		g.wait(when_ - g.t)


## Their part of the step that begins at t0.
func crowd(t0: float, named: String) -> Dictionary:
	var out := {}
	for i in 3:
		var l: float = LANE[i]
		var lanes := [[1000, l], [-74, l], [-79, -2.75 + 0.5 * i], [-104, -2.75 + 0.5 * i], [-110, l], [-190, l], [-196, l * 1.7], [-219, l * 2.6], [-254, l * 2.6], [-255, l * 0.6], [-272, l * 0.6], [-282, l * 1.6], [-304, 0.0], [-311, l], [-330, l * 1.6], [-336, l * 0.6], [-342, l * 0.45], [-424, l * 0.45], [-508, l * 2.5], [-554, l * 1.6]]
		out["h%d" % i] = tracks[i].slice(t0, 0.0, lanes)
	if named in ["clock"]:
		return {}
	return out


# --- the shooting --------------------------------------------------------------------------------------------------------------

func rest() -> void:
	for f: MeshInstance3D in _flash:
		f.visible = false


func step(film: D23Escape, delta: float) -> void:
	for i in 3:
		_dim[i] -= delta
		if _dim[i] <= 0.0:
			_flash[i].visible = false
	var b: Dictionary = film.beats[film.n]
	var guns: Array = b.get("guns", [])
	if guns.is_empty() or film.ask.open:
		return
	for q: Array in b.get("quiet", []):
		if film.t >= q[0] and film.t < q[1]:
			return
	_wait -= delta
	if _wait > 0.0:
		return
	var every: Array = Config.value("d23_hunt", "every")
	_wait = randf_range(every[0], every[1])
	var who: String = guns[randi() % guns.size()]
	var man: D23Film.Man = film.men[who]
	var whom: String = "p" if randf() < 0.6 else ["k", "v", "s"][randi() % 3]
	if not (b["men"] as Dictionary).has(whom):
		whom = "p"
	var gun := D23Jailer._gun(man.rig)
	var from := film.to_local(gun.global_transform * Vector3(0, 0.045, -0.36))
	var aim := film.b_at(whom, "Spine2")
	var far := from.distance_to(aim)
	if far < 3.5 or far > _h("reach"):
		return
	if not man.rig.current() in [AIM, FIRE_RUN]:
		return  # both hands on the wall, or in the air
	_shoot(film, who, whom, from, aim)


func _shoot(film: D23Escape, who: String, whom: String, from: Vector3, aim: Vector3) -> void:
	var way := (aim - from).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way)
	var spots: Array = []
	for m: String in ["p", "k", "v", "s", "a"]:
		if (film.beats[film.n]["men"] as Dictionary).has(m):
			for bone: String in BONES:
				spots.append(film.b_at(m, bone))
	var floor_ := film.men[whom].rig.current() in [D23Track.RUN, "jl/hurtup", "jl/hurtback", "jl/crushed", "jl/skate", "pk/roll", "ten/diveroll"] as bool
	for attempt in 9:
		var to: Vector3
		var hits := floor_ and randf() < 0.4
		if hits:  # into the floor beside his feet
			to = film.at(whom) + side * randf_range(0.45, 1.3) * (1.0 if randf() < 0.5 else -1.0) + way * Vector3(1, 0, 1) * randf_range(0.3, 3.0)
		else:
			var a := randf() * TAU
			to = aim + (side * cos(a) + up * sin(a)) * randf_range(_h("past_min"), _h("past_max"))
		var dir := (to - from).normalized()
		var near := 99.0
		for p: Vector3 in spots:
			var u := maxf((p - from).dot(dir), 0.0)
			near = minf(near, (from + dir * u).distance_to(p))
		if near < _h("past_min") * 0.8:
			continue
		nearest = minf(nearest, near)
		close_ones += 1
		var tr := _trails[_next]
		_next = (_next + 1) % _trails.size()
		tr.fly(film.to_global(from), film.to_global(to if hits else to + dir * randf_range(12.0, 26.0)))
		var f := _flash[_next % 3]
		f.position = from
		f.scale = Vector3.ONE * randf_range(0.7, 1.3)
		f.visible = true
		_dim[_next % 3] = 0.05
		AudioCues.play("car_crash_2", randf_range(2.0, 2.5))
		if near < 0.6 and randf() < 0.5:
			AudioCues.play("near_miss", randf_range(1.0, 1.5))
		if hits:
			var spot := to
			get_tree().create_timer(minf(from.distance_to(to) / 95.0, 0.3)).timeout.connect(func() -> void:
				if is_instance_valid(film) and film.running:
					film.rush.chips(spot, "stone", 0.35))
		return

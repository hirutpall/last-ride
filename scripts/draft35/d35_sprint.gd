class_name D35Sprint
extends Node3D
## Draft 35: SUPER SPRINT, sold by JETPACK ROBOTICS (D24Robotics, saved in D24Save "super_sprint"). The round button under the jetpack's
## (L) turns it on and off. On, he runs as soon as the stick is pushed far enough: `step` takes the place of D22Walk's own walking.
##   RUN     over the ground: quick start, turns, finds his way past people, vehicles and poles by himself (`_weave`)
##   HOP     over a railing or a low wall, onto the river, down from a wall
##   WALL    up the wall of a house (`_climbable`: never temples, church, mosque, court, landmarks, campuses) and onto its roof
##   WATER   over the river (Gauhati); over the sea of the island he goes in RUN. He must keep running there, or he is back on the shore
## Every frame's way is gone in short pieces (`_go`), so nothing thin is ever jumped over; the solids are loaded far ahead
## (D29City._solid_stream). People and traffic are slowed a little meanwhile (`world`). Effects: D35Flash. Fights: D35Flurry.
## By itself off: in vehicles, in the air with a jetpack, indoors, in scenes and fights (`can`). Numbers: [d35_sprint].

enum M { RUN, HOP, WALL, WATER }

static var world := 1.0      # how fast the time of the others goes (D24People, D29Crowd, D24Garage, D29Metors)

var watch: D24Watch
var walk: D22Walk
var city: D29City            # null: the island
var flash: D35Flash
var on := false
var has := false
var mode := M.RUN
var v := 0.0                 # m/s
var dir := Vector3.FORWARD
var stick_test := false
# tests:
var most := 0.0
var longest := 0.0           # the longest piece he went at once
var hops := 0
var walls := 0
var said := ""

var _icon: Control
var _aside := 0.0
var _aim := 0.0
var _look := 0.0
var _in := 0.0               # so long under a roof
var _roof_t := 0.0
var _dry := Vector3.INF
var _fall := 0.0
var _hop := {}
var _wall := {}
var _steep := 0.0            # 0 upright .. 1 on the wall
var _tilt := Basis()
var _pass := 0.0
var _burst := false
var _bank := 0.0
var _shore: Array[RID] = []


static func allowed() -> bool:
	return Config.has_value("d35_sprint", "enabled") and bool(Config.value("d35_sprint", "enabled"))


static func f(key: String) -> float:
	var x: Variant = Config.value("d35_sprint", key)
	return float(x[0 if D19Detail.low() else 1]) if x is Array else float(x)


static func s(key: String) -> String:
	return str(Config.value("d35_sprint", key))


static func owned() -> bool:
	return bool(D24Save.value("super_sprint", false))


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	walk.super_ = self
	city = walk.palace as D29City
	if city == null and walk.palace is D24Island:
		_shore = [(walk.palace as D24Island).shore.get_rid()]
	flash = D35Flash.new()
	add_child(flash)
	flash.begin(self)
	_icon = D35Icon.make(walk, "super_sprint", _draw_icon, toggle)
	look_again()


## Bought just now, or the save has been changed.
func look_again() -> void:
	has = owned()
	_icon.visible = has
	_icon.queue_redraw()


var _disc: D42Glass


func _draw_icon() -> void:
	var c := _icon.size / 2
	var col := Color(0.25, 0.62, 1.0) if on else Color(0.62, 0.67, 0.72)
	if _disc == null:
		_disc = D42Glass.behind(_icon)      # Draft 42: glass
	if _disc:
		_disc.put(c, 94.0, col)
	else:
		_icon.draw_circle(c, 46.0, Color(0, 0, 0, 0.55))
		_icon.draw_arc(c, 46.0, 0, TAU, 40, col, 4.0, true)
	# Three lines of speed and a chevron: his own sign.
	for k in 3:
		var y := c.y - 14.0 + k * 14.0
		_icon.draw_line(Vector2(c.x - 30.0 + absf(k - 1) * 8.0, y), Vector2(c.x - 2.0, y), col, 5.0, true)
	_icon.draw_polyline(PackedVector2Array([c + Vector2(4, -22), c + Vector2(27, 0), c + Vector2(4, 22)]), col, 8.0, true)


# --- on and off ------------------------------------------------------------------------------------------------------------------

func can() -> bool:
	return has and walk.ui != null and walk.ui.visible and not walk.filmed and not walk.flying and not walk.on_ladder and not walk.scoped and not watch.sniper._down \
		and watch.garage.driving == null and not (watch.jet and watch.jet.on()) and watch.get("arena") == null and not (watch.story != null and watch.story.talking) and _in < 0.35


func toggle() -> void:
	if on:
		if mode != M.RUN or _on_sea():
			_say("not_now")
			return
		off()
		return
	if not has:
		return
	if not can() or walk.busy:
		AudioCues.play("reply_timeout", 1.0)
		_say("indoors" if _in >= 0.35 else "not_now")
		return
	on = true
	v = walk._speed
	dir = walk.facing
	mode = M.RUN
	_burst = false
	if walk.cover.on:
		walk.cover.leave()
	for r in _shore:
		walk.body.add_collision_exception_with((walk.palace as D24Island).shore)
	AudioCues.play("sc_nitro_end", 1.5)
	_say("on_text")
	_icon.queue_redraw()
	print("[D35Sprint] on (d35_sprint.gd toggle; [d35_sprint])")


func off() -> void:
	if not on:
		return
	on = false
	world = 1.0
	mode = M.RUN
	walk.far_view = 0.0
	walk._speed = minf(v, 5.0)
	v = 0.0
	_steep = 0.0
	_aside = 0.0
	walk._fall_from = -INF
	walk.rig.in_air = false
	walk.body.velocity = Vector3.ZERO
	walk.rig.basis = Basis(Vector3.UP, atan2(-walk.facing.x, -walk.facing.z))
	for r in _shore:
		walk.body.remove_collision_exception_with((walk.palace as D24Island).shore)
	_icon.queue_redraw()


func _say(key: String) -> void:
	said = key
	watch.sniper.say(s(key))


func _unhandled_key_input(event: InputEvent) -> void:
	if walk and walk.ui and walk.keyboard and has and event.pressed and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_L:
		toggle()


func _physics_process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_roof_t -= delta
	if has and _roof_t <= 0.0:
		_roof_t = 0.1
		_in = _in + 0.1 if _under_a_roof() else 0.0
	if on and not can():
		if (mode == M.WATER or _on_sea()) and watch.get("arena") == null and not watch.sniper._down:
			_back_ashore(false)
		off()
	if on and mode == M.RUN and v < 3.0:
		world = move_toward(world, 1.0, delta * 2.0)


func _under_a_roof() -> bool:
	if mode != M.RUN or walk.at.y > 60.0:
		return false
	var h := walk._ray(walk.at + Vector3.UP * 1.7, walk.at + Vector3.UP * 7.5)
	if h.is_empty():
		return false
	return city == null or D29Plan.deck_height(walk.at) < walk.at.y + 1.0      # (under a flyover he is outside)


# --- every frame, in D22Walk's place ------------------------------------------------------------------------------------------------

## true: he has been moved; false: he stands, or walks as always.
func step(delta: float) -> bool:
	if not on:
		return false
	match mode:
		M.HOP:
			_step_hop(delta)
			return true
		M.WALL:
			_step_wall(delta)
			return true
	if walk.gun and walk.gun.aiming or walk.cover.on:
		return false
	var way := walk._wish()
	var push := way.length()
	if push < 0.55 and v < 5.0:
		if v > 0.0:
			walk._speed = v
			v = 0.0
			walk.far_view = 0.0
			_burst = false
			_steep = 0.0
		if _on_sea() or mode == M.WATER:
			_back_ashore(true)
			return true
		if push < 0.55:
			return false
	if v == 0.0:
		dir = way.normalized() if walk._speed < 1.0 else walk.facing
		v = maxf(walk._speed, 1.0)
	_steer(way, push, delta)
	if mode == M.WATER:
		_step_water(delta)
	else:
		_step_run(delta)
	_show(delta)
	return true


func _steer(way: Vector3, push: float, delta: float) -> void:
	var top := f("top")
	var turn := dir.signed_angle_to(way, Vector3.UP) if push > 0.1 else 0.0
	var want := top * clampf(push, 0.0, 1.0) if push >= 0.55 else 0.0
	if absf(turn) > 1.9 and v > 9.0:
		want = 0.0                       # (first he brakes, then he turns)
	else:
		want *= lerpf(1.0, f("bend"), clampf((absf(turn) - 0.25) / 1.2, 0.0, 1.0))
	if want > v:
		v = minf(v + top / f("start") * delta * clampf(1.25 - v / top * 0.5, 0.4, 1.25), want)
	else:
		v = maxf(v - f("brake") * delta, want)
	var rate := lerpf(10.0, f("turn"), clampf(v / 30.0, 0.0, 1.0)) * delta
	if want > 0.0 or absf(turn) < 1.9:
		dir = dir.rotated(Vector3.UP, clampf(turn, -rate, rate)).normalized()
	_bank = lerpf(_bank, clampf(turn, -0.5, 0.5) * clampf(v / 25.0, 0.0, 1.0), 1.0 - exp(-7.0 * delta))
	most = maxf(most, v)
	world = move_toward(world, f("others") if v > 14.0 else 1.0, delta * 3.0)
	if v > 9.0 and not _burst:
		_burst = true
		flash.burst()
		AudioCues.play("dash_whoosh", 0.72)
		AudioCues.play("sc_nitro_start", 1.35, -6.0)


func _step_run(delta: float) -> void:
	var go := _weave(delta)
	if _ahead(go):
		return
	_go(go, delta)


## His way of this frame in pieces no longer than [d35_sprint] piece.
func _go(go: Vector3, delta: float) -> void:
	var body := walk.body
	var from := walk.at
	var n := maxi(1, ceili(v * delta / f("piece")))
	var ground := body.is_on_floor() or _on_sea()
	_fall = -1.0 if ground else maxf(_fall - D22Walk.GRAVITY * 1.4 * delta, -30.0)
	var hard := _fall
	for i in n:
		var before := walk.at
		body.velocity = (go * v + Vector3.UP * _fall * (1.0 if _fall < -1.5 else float(n))) / n
		body.move_and_slide()
		longest = maxf(longest, before.distance_to(walk.at))
		if body.is_on_wall() and Vector2(walk.at.x - before.x, walk.at.z - before.z).length() < v * delta / n * 0.6:
			_up_a_step(go)
	if city == null and _on_sea():
		var low := maxf(D24Island._deep(walk.at.x, walk.at.z), f("sea"))
		if walk.at.y < low:
			walk.at.y = low
			_fall = -1.0
		if walk.palace.out_there(walk.at.x, walk.at.z) > f("sea_far"):
			walk.at = Vector3(from.x, walk.at.y, from.z)
			dir = (Vector3.ZERO - walk.at).slide(Vector3.UP).normalized()
			_aside = 0.0
			_say("too_far")
	elif body.is_on_floor():
		if hard < -9.0:
			walk.touch_down(minf(-hard, 9.0))
			_dust(true)
		_dry = walk.at
	var went := Vector2(walk.at.x - from.x, walk.at.z - from.z).length() / delta
	if went < v * 0.7:      # (something is in his way: he does not run on the spot)
		v = maxf(went, v - f("brake") * 2.0 * delta)
	walk._fall_from = -INF


func _dust(big: bool) -> void:
	D28Puff.at(walk, walk.body.global_position + Vector3.UP * 0.04, Vector3.UP, big, false)


func _up_a_step(go: Vector3) -> void:
	var y := walk._floor(walk.at + go * 0.45, 0.62, 0.0)
	if y < walk.at.y + 0.03 or y == -INF or not walk._fits(Vector3(walk.at.x, y, walk.at.z) + go * 0.1):
		return
	walk._lifted += walk.at.y - y
	walk.at = Vector3(walk.at.x, y + 0.01, walk.at.z) + go * 0.1


func _on_sea() -> bool:
	return city == null and walk.palace is D24Island and D24Island.share(walk.at.x, walk.at.z) > 0.955 and walk.at.y < 0.4


# --- past everything --------------------------------------------------------------------------------------------------------------------

func _weave(delta: float) -> Vector3:
	_look -= delta
	if _look <= 0.0:
		_look = 0.05
		_aim = _best_way() if v > 6.0 and not _means_it() else 0.0
	_aside = move_toward(_aside, _aim, delta * 5.5)
	dir = dir.rotated(Vector3.UP, _aside * f("follow") * delta).normalized()      # (a bend of the road carries him round)
	return dir.rotated(Vector3.UP, _aside)


## He runs straight at the river, or squarely at a wall he can run up: that is where he wants to go.
func _means_it() -> bool:
	if v < f("wall_from") or absf(dir.signed_angle_to(walk._wish(), Vector3.UP)) > 0.35 and walk._wish().length() > 0.2:
		return false
	var far := clampf(v * 0.6, 4.0, 26.0)
	if city and walk.at.y < 3.0 and dir.z < -0.55 and walk.at.z + dir.z * far < city._bank_z(walk.at.x + dir.x * far) + 1.0:
		return true
	var h := walk._ray(walk.at + Vector3.UP * 1.25, walk.at + Vector3.UP * 1.25 + dir * far)
	return not h.is_empty() and dir.dot(-(h["normal"] as Vector3)) > 0.86 and not _climbable(h, dir).is_empty()


## So many radians beside straight on: the way with the most room.
func _best_way() -> float:
	var far := clampf(v * f("see"), 5.0, 36.0)
	var who := _who_is_there(far)
	var best := 0.0
	var worth := -INF
	for a: float in [0.0, 0.09, -0.09, 0.18, -0.18, 0.3, -0.3, 0.45, -0.45, 0.65, -0.65]:
		var room := _room(dir.rotated(Vector3.UP, a), far, who)
		var w := room - absf(a) * far * 0.4 - absf(a - _aim) * 1.5
		if w > worth + 0.01:
			worth = w
			best = a
		if a == 0.0 and room >= far:
			return 0.0
	return best


func _room(d: Vector3, far: float, who: Array) -> float:
	var side := d.cross(Vector3.UP)
	var at := walk.at + Vector3.UP * 0.75
	var room := far
	var space := walk.get_world_3d().direct_space_state
	for k: float in [0.0, 0.21, -0.21, 0.42, -0.42]:
		var q := PhysicsRayQueryParameters3D.create(at + side * k, at + side * k + d * far, D22Palace.LAYER, _shore)
		var h := space.intersect_ray(q)
		if not h.is_empty() and h["normal"].y < 0.6:
			room = minf(room, at.distance_to(h["position"]))
	for e: Array in who:      # [place, its speed, half its width]
		var to: Vector3 = e[0] - walk.at
		var t := clampf(to.dot(d) / maxf(v, 1.0), 0.0, 1.0)
		to += e[1] * t
		var on_ := to.dot(d)
		if on_ > -0.3 and on_ < room and absf(to.y) < 1.8 and absf(to.dot(side)) < e[2] + 0.55:
			room = maxf(on_, 0.0)
	return room


func _who_is_there(far: float) -> Array:
	var out: Array = []
	var mid := walk.at + dir * far * 0.5
	var r := far * 0.6 + 2.0
	var people := watch.garage.people
	if people:
		for p: Vector3 in people.near(mid, r):
			out.append([p, Vector3.ZERO, 0.35])
		if people is D29People and (people as D29People).crowd:
			for p: Vector3 in (people as D29People).crowd.on_the_road(mid, r):
				out.append([p, Vector3.ZERO, 0.35])
	if watch.garage is D29Drive and (watch.garage as D29Drive).metors:
		for p: Vector3 in (watch.garage as D29Drive).metors.on_road(mid, r):
			out.append([p, Vector3.ZERO, 0.6])
	for g in watch.guards:
		if g.alive() and g.position.distance_squared_to(mid) < r * r:
			out.append([g.position, Vector3.ZERO, 0.35])
	for c in watch.garage.town:
		if c.visible and c.position.distance_squared_to(mid) < (r + 6.0) * (r + 6.0):
			var size: Vector3 = c.spec["size"]
			var along := -c.basis.z
			for k: float in [-0.35, 0.0, 0.35]:
				out.append([c.position + along * size.z * k, along * c.speed * world, size.x / 2 + 0.15])
	_pass = maxf(_pass - 0.05, 0.0)
	if v > 20.0 and _pass <= 0.0:
		for e: Array in out:
			var to: Vector3 = e[0] - walk.at
			if to.length() < 3.0 and absf(to.dot(dir)) < 1.6:
				_pass = 0.45
				AudioCues.play("dash_whoosh", randf_range(1.15, 1.35), -9.0)
				break
	return out


# --- what is right before him ------------------------------------------------------------------------------------------------------------

## true: he hops, or runs up a wall, from now on.
func _ahead(go: Vector3) -> bool:
	if not walk.body.is_on_floor():
		return false
	var lead := maxf(v * 0.1, 0.5) + 0.7
	if city and _to_the_river(go, lead + 1.0):
		return true
	var up := walk._ray(walk.at + Vector3.UP * 1.25, walk.at + Vector3.UP * 1.25 + go * lead)
	if not up.is_empty() and v > f("wall_from"):
		var w := _climbable(up, go)
		if not w.is_empty():
			_begin_wall(w)
			return true
	if not up.is_empty():
		return false
	var low := walk._ray(walk.at + Vector3.UP * 0.62, walk.at + Vector3.UP * 0.62 + go * lead)
	if low.is_empty() or absf(low["normal"].y) > 0.5 or walk.tame:
		return false
	return _over(low, go)


## Over a railing, a bench, a low wall, if there is room behind it.
func _over(low: Dictionary, go: Vector3) -> bool:
	var top := walk._floor(low["position"] + go * 0.12, 0.9, 0.3)
	if top == -INF or top > walk.at.y + 1.35:
		return false
	for far: float in [2.4, 3.4, 5.0, 7.0]:
		var p: Vector3 = low["position"] + go * far
		p.y = walk.at.y
		var y := walk._floor(p, 1.2, 2.5)
		if y == -INF:
			continue
		p.y = y
		var high := top - walk.at.y + 0.35
		if walk._fits(p) and _free_hop(walk.at, p, high):
			_begin_hop(p, high, M.RUN)
			return true
	return false


func _free_hop(a: Vector3, b: Vector3, high: float) -> bool:
	var was := a + Vector3.UP * 0.5
	for i in range(1, 9):
		var k := i / 8.0
		var q := a.lerp(b, k) + Vector3.UP * (high * 4.0 * k * (1.0 - k) + 0.5)
		for y: float in [0.0, 1.0]:
			if not walk._ray(was + Vector3.UP * y, q + Vector3.UP * y).is_empty():
				return false
		was = q
	return true


func _begin_hop(to: Vector3, high: float, then: M) -> void:
	hops += 1
	mode = M.HOP
	var far := walk.at.distance_to(to)
	_hop = {"from": walk.at, "to": to, "high": high, "t": 0.0, "secs": clampf(far / maxf(v, 9.0), 0.16, 1.1), "then": then, "tilt": _steep}
	walk.rig.play("pk/leap", 1.6, 0.08)
	AudioCues.play("dash_whoosh", 1.2, -5.0)


func _step_hop(delta: float) -> void:
	_hop["t"] += delta
	var k := clampf(_hop["t"] / _hop["secs"], 0.0, 1.0)
	walk.at = (_hop["from"] as Vector3).lerp(_hop["to"], k) + Vector3.UP * _hop["high"] * 4.0 * k * (1.0 - k)
	_steep = lerpf(_hop["tilt"], 0.0, smoothstep(0.0, 0.5, k))
	var way := ((_hop["to"] as Vector3) - (_hop["from"] as Vector3)) * Vector3(1, 0, 1)
	if way.length() > 0.5:
		walk.facing = way.normalized()
		dir = walk.facing
	_place(delta)
	if k < 1.0:
		return
	mode = _hop["then"]
	walk.body.velocity = Vector3.ZERO
	_fall = -1.0
	if mode == M.WATER:
		flash.splash(walk.at, 1.6)
		AudioCues.play("step_land_gravel", 1.5)
	else:
		walk.touch_down(4.0)
		_dust(false)
		_dry = walk.at


# --- up a wall ---------------------------------------------------------------------------------------------------------------------------------

func _climbable(h: Dictionary, go: Vector3) -> Dictionary:
	var n: Vector3 = h["normal"]
	if absf(n.y) > 0.1 or walk.tame:
		return {}
	n = (n * Vector3(1, 0, 1)).normalized()
	if go.dot(-n) < 0.72:
		return {}
	var p: Vector3 = h["position"]
	var foot := walk.at.y
	var top := -INF
	var house := {}
	var x := n.cross(Vector3.UP)
	if city:
		for shut: PackedVector2Array in city._shut:
			if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z) - Vector2(n.x, n.z) * 0.5, shut):
				return {}
		house = _house(p - n * 0.4)
		if house.is_empty() or not D29Roofs.flat(house):
			return {}
		top = house["top"]
		var key := Vector2i((Vector2(p.x, p.z) / D29City.CELL).floor())
		for near in [key, key + Vector2i.LEFT, key + Vector2i.RIGHT, key + Vector2i.UP, key + Vector2i.DOWN]:      # beside a balcony, not through it
			for j: Array in city.cell(near).get("juts", []):
				var to: Vector3 = p - j[0]
				var off := to.dot(j[1])
				if (j[2] as Vector3).dot(n) > 0.95 and absf(to.dot(j[2])) < 0.6 and absf(off) < float(j[3]) + 0.55:
					p += (j[1] as Vector3) * ((float(j[3]) + 0.6) * (1.0 if off >= 0.0 else -1.0) - off)
		if _house(p - n * 0.4) != house:
			return {}
	else:
		var i := walk.palace as D24Island
		if h["collider"] == i.shore or h["collider"] == i.air_body or i.holy.has_point(Vector2(p.x, p.z)):
			return {}
		top = walk._floor(p - n * 0.25, 45.0 - 1.25, 0.0)
	var high := top - foot
	if top == -INF or high < 2.3 or high > f("wall_most"):
		return {}
	# Nothing solid in his way up there.
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = walk._shape
	q.transform.origin = Vector3(p.x, foot + minf(high * 0.5, 3.2) + D22Walk.TALL / 2, p.z) + n * 0.55
	q.motion = Vector3.UP * (top + 0.4 - foot - minf(high * 0.5, 3.2))
	q.collision_mask = D22Palace.LAYER
	var space := walk.get_world_3d().direct_space_state
	if not space.intersect_shape(q, 1).is_empty() or space.cast_motion(q)[0] < 1.0:
		return {}
	return {"p": Vector3(p.x, 0, p.z), "n": n, "x": x, "top": top, "house": house}


func _house(p: Vector3) -> Dictionary:
	var key := Vector2i((Vector2(p.x, p.z) / D29City.CELL).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			for h: Dictionary in city.cell(key + Vector2i(x, z))["houses"]:
				if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), h["poly"]):
					return h
	return {}


func _begin_wall(w: Dictionary) -> void:
	walls += 1
	mode = M.WALL
	_wall = w
	var high: float = w["top"] - walk.at.y
	# He leaps to where the shop signs and awnings end, or half way up a low house.
	_wall["from"] = walk.at
	_wall["at"] = Vector3(w["p"].x, walk.at.y + minf(high * 0.5, 4.3), w["p"].z)
	_wall["t"] = 0.0
	_wall["secs"] = clampf(walk.at.distance_to(_wall["at"]) / maxf(v * 0.6, 12.0), 0.18, 0.4)
	_wall["y"] = (_wall["at"] as Vector3).y
	AudioCues.play("dash_whoosh", 0.95, -3.0)
	walk.rig.play("pk/leap", 1.6, 0.06)


func _step_wall(delta: float) -> void:
	var n: Vector3 = _wall["n"]
	walk.facing = -n
	dir = -n
	var way := walk._wish()
	if _wall["t"] < _wall["secs"]:
		_wall["t"] += delta
		var k := clampf(_wall["t"] / _wall["secs"], 0.0, 1.0)
		walk.at = (_wall["from"] as Vector3).lerp((_wall["at"] as Vector3) + n * 0.5, k) + Vector3.UP * sin(k * PI) * 0.8
		_steep = smoothstep(0.35, 1.0, k)
		_place(delta)
		return
	_steep = 1.0
	_wall["y"] += f("wall_speed") * delta
	walk.at = Vector3(_wall["p"].x, _wall["y"], _wall["p"].z) + n * 0.5
	v = maxf(v - 3.0 * delta, 12.0)
	_place(delta)
	if way.length() < 0.3 or way.dot(n) > 0.35:
		_let_go()
		return
	if _wall["y"] < float(_wall["top"]) + 0.35:
		return
	var to := Vector3.INF
	var on_roof := Vector3(_wall["p"].x, float(_wall["top"]), _wall["p"].z) - n * 1.7
	if city:
		to = city.roofs.stand_at(on_roof + Vector3.UP * 0.4) if city.roofs else Vector3.INF
	else:
		for deep: float in [1.7, 1.2, 0.8, 0.5]:
			var q := Vector3(_wall["p"].x, float(_wall["top"]), _wall["p"].z) - n * deep
			var y := walk._floor(q, 0.8, 1.6)
			if y > -INF and walk._fits(Vector3(q.x, y, q.z)):
				to = Vector3(q.x, y, q.z)
				break
	if to == Vector3.INF or to.distance_to(on_roof) > 5.0:
		_let_go()
		return
	v = minf(v, 14.0)
	_begin_hop(to, 1.0, M.RUN)


## Off the wall, back down to the street.
func _let_go() -> void:
	var n: Vector3 = _wall["n"]
	for far: float in [5.0, 3.5, 2.2, 1.2]:
		var p := walk.at + n * far
		var y := walk._floor(p, 0.0, 60.0)
		if y == -INF or not walk._ray(walk.at, p).is_empty() or not walk._fits(Vector3(p.x, y, p.z)):
			continue
		v = 9.0
		var down := Vector3(p.x, y, p.z)
		_begin_hop(down, 0.6, M.RUN)
		_hop["secs"] = maxf(sqrt(2.0 * maxf(walk.at.y - y, 0.5) / 24.0), 0.3)
		return
	v = 9.0
	_begin_hop(_wall["from"], 0.5, M.RUN)


# --- the river of Gauhati -----------------------------------------------------------------------------------------------------------------------

func _to_the_river(go: Vector3, lead: float) -> bool:
	if go.z > -0.3 or walk.at.y > 3.0 or v < f("water_from") or walk.at.z > city._bank_z(walk.at.x) + 60.0:
		return false
	var way := lead / maxf(-go.z, 0.3)
	var q := walk.at + go * way
	var b := city._bank_z(q.x)
	if walk.at.z + go.z * lead > b + 0.8:
		return false
	var to := walk.at + go * ((walk.at.z - b + (13.0 if _at_ghat(q.x) else 3.5)) / maxf(-go.z, 0.3))
	to.y = _river()
	_begin_hop(to, 2.6, M.WATER)
	return true


func _river() -> float:
	return D29City.c_("river") + 0.02


func _at_ghat(x: float) -> bool:
	return absf(x - float(D29Plan.site("ghat")["c"][0])) < D29City.c_("ghat_half") + 4.0


func _step_water(delta: float) -> void:
	_aside = 0.0
	var a := D29Plan.area()
	var p := walk.at + dir * v * delta
	p.x = clampf(p.x, a.position.x + 6.0, a.end.x - 6.0)
	var b := city._bank_z(p.x)
	if p.z < b - f("river_wide"):
		p.z = b - f("river_wide")
		if said != "too_far":
			_say("too_far")
	var rim := 12.0 if _at_ghat(p.x) else 1.6
	if p.z > b - rim:
		if dir.z > 0.25:
			for deep: float in [2.4, 3.6, 5.0]:
				var q := Vector3(p.x + dir.x * 2.0, 0.0, b + deep)
				var y := walk._floor(q, 1.5, 1.5)
				if y > -INF and walk._fits(Vector3(q.x, y, q.z)):
					walk.at = Vector3(p.x, _river(), minf(walk.at.z, b - rim))
					_begin_hop(Vector3(q.x, y, q.z), 3.6, M.RUN)
					return
		p.z = b - rim
		v = maxf(v - 20.0 * delta, 9.0) if v > 9.0 else v
	p.y = _river()
	walk.at = p
	if v < f("water_least"):
		_back_ashore(true)


## He stood still on the water, or the power went off there.
func _back_ashore(tell: bool) -> void:
	flash.splash(walk.at, 2.0)
	AudioCues.play("step_land_gravel", 0.9)
	mode = M.RUN
	v = 0.0
	_steep = 0.0
	walk.rig.in_air = false
	if _dry != Vector3.INF:
		walk.put(_dry, walk.yaw)
	if tell:
		_say("sunk")
		off()


# --- how he looks ----------------------------------------------------------------------------------------------------------------------------------

func _show(delta: float) -> void:
	walk.facing = dir.rotated(Vector3.UP, _aside)
	var air := mode == M.RUN and not walk.body.is_on_floor() and _fall < -4.0 and not _on_sea()
	_play("pk/leap" if air else "d35/super" if v > 7.5 else D35Moves.jog())
	_steep = 0.0
	_place(delta)
	if (mode == M.WATER or _on_sea()) and v > 8.0:
		flash.wake(walk.at, dir)


func _play(clip: String) -> void:
	var rig := walk.rig
	if rig.current() != clip and not (clip == "pk/leap" and rig.anim.assigned_animation == clip):
		if clip == "pk/leap":
			rig.play(clip, 1.0, 0.3)
		else:
			rig.play(clip)
	var pace: float = {"d35/super": D35Moves.f("super_pace"), D35Moves.jog(): D35Moves.jog_pace()}.get(clip, 0.0)
	rig.anim.speed_scale = clampf(v / pace, 0.5, f("legs")) if pace > 0.0 else 1.0


## The figure, the camera's wishes and the steps.
func _place(delta: float) -> void:
	walk.running = true
	walk.fast = false
	walk.quick = false
	walk.sprints = true
	walk.bent = false
	walk.run_on = true
	walk._speed = v
	walk._air = 0.0
	walk._fall_from = -INF
	walk.far_view = lerpf(maxf(walk.far_view, 3.0), f("back"), 1.0 - exp(-3.0 * delta))
	walk.action = {}
	walk.rig.in_air = _steep > 0.001      # (D4Rig would lift him off the "ground" there)
	walk._lifted = lerpf(walk._lifted, 0.0, 1.0 - exp(-14.0 * delta))
	if mode == M.WALL and _steep >= 1.0:
		_play("d35/super")
	var flat := Basis(Vector3.UP, atan2(-walk.facing.x, -walk.facing.z)) * Basis(Vector3.BACK, _bank * 0.45)
	var rig := walk.rig
	if _steep > 0.001 and not _wall.is_empty():
		var n: Vector3 = _wall["n"]
		var on_wall := Basis(n.cross(Vector3.DOWN), n, Vector3.DOWN)
		rig.basis = Basis(flat.get_rotation_quaternion().slerp(on_wall.get_rotation_quaternion(), _steep))
		var foot := walk.at - n * 0.46 if mode == M.WALL else walk.at + Vector3.UP * 0.5 * _steep
		rig.position = walk.at.lerp(foot, _steep)
	else:
		rig.basis = flat
		rig.position = walk.at + Vector3.UP * walk._lifted
	if TouchControls.looking:
		_untouched = 0.0
	_untouched += delta
	if _untouched > 0.35:      # the camera turns after him, quicker than when he walks
		walk.yaw = lerp_angle(walk.yaw, atan2(-walk.facing.x, -walk.facing.z), 1.0 - exp(-f("camera") * delta))
		walk.pitch = lerpf(walk.pitch, deg_to_rad(f("tilt_wall") if mode == M.WALL else f("tilt")), 1.0 - exp(-3.0 * delta))
	if mode == M.HOP or mode == M.RUN and not walk.body.is_on_floor() and not _on_sea():
		return
	var side := walk.feet.seen(rig, v * delta, delta) if _steep == 0.0 else _wall_step(delta)
	if side >= 0:
		if mode == M.WATER or _on_sea():
			AudioCues.play("step_gravel_" + D34Steps.SIDES[side], randf_range(1.3, 1.5), -4.0)
		else:
			D34Steps.step(D34Steps.under(walk.at) if _steep == 0.0 else "concrete", side, true, f("step_pitch"))


var _untouched := 9.0
var _ws := 0.0
var _wn := 0


func _wall_step(delta: float) -> int:
	_ws -= delta
	if _ws > 0.0:
		return -1
	_ws = 0.13
	_wn = 1 - _wn
	return _wn


## 0 .. 1 of the full power (D35Flash, the camera's angle).
func much() -> float:
	return clampf((v - 8.0) / (f("top") - 8.0), 0.0, 1.0) if on else 0.0


## So many degrees wider the camera sees (D22Walk._process).
func wide() -> float:
	return f("wide") * much()


func _exit_tree() -> void:
	world = 1.0

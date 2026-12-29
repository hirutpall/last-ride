class_name D42Crash
extends Node3D
## Draft 42: accidents on the island and in Gauhati ([d42_crash] in data/draft4.cfg). A child of D24Garage, `now` while there is one.
##   met(c, want)      D24Car.drive: Player 1's vehicle has touched something: both get their share of the blow by their weight (`mass`)
##   shove(c, v, ...)  another vehicle is pushed away: it slides, turns, rocks, pushes the next one; bikes fall over, their riders fly off
##   felt(c, hard)     D24Garage._crash: so hard that Player 1 flies out (`fling`): he falls loosely (D19Ragdoll), is hurt, gets up
## Afterwards the townspeople's vehicles wait a moment and drive on, riders get up and mount again; the metors do that themselves
## (D29Metors._crash with `hard`, _slide). Vehicles that slide: `loose`. The people on foot still jump aside (D24People.make_way).

static var now: D42Crash

class Loose:
	var c: D24Car
	var v := Vector3.ZERO
	var spin := 0.0          # round the upright axis (rad/s)
	var t := 0.0
	var still := 0.0
	var rock := 0.0          # how much it rocks
	var two := false
	var tilt := 0.0          # a bike: 0 stands, 1 lies on its side
	var side := 1.0
	var town := false
	var rider: D4Rig
	var stand: Node3D        # carries him while he is off it
	var r_t := 0.0
	var r_state := ""        # "", "lies", "up", "walks"

var garage: D24Garage
var walk: D22Walk
var loose: Array[Loose] = []
var counts := {"met": 0, "pushed": 0, "riders": 0, "flung": 0}      # tests
var flying := false          # Player 1 is in the air or lies
var _want := Vector3.ZERO    # how fast his vehicle was just before
var _spin := 0.0
var _heard := 0.0


static func allowed() -> bool:
	return Config.has_value("d42_crash", "enabled") and bool(Config.value("d42_crash", "enabled"))


static func n(key: String) -> float:
	return float(Config.value("d42_crash", key))


static func of(g: D24Garage) -> void:
	if allowed():
		now = D42Crash.new()
		now.name = "Accidents"
		now.garage = g
		now.walk = g.walk
		g.add_child(now)


func _exit_tree() -> void:
	if now == self:
		now = null


static func mass(c: D24Car) -> float:
	return float((Config.value("d42_crash", "mass") as Dictionary).get(c.kind, 1000.0))


func holds(c: D24Car) -> bool:
	return loose.any(func(l: Loose) -> bool: return l.c == c)


func _of(c: D24Car) -> Loose:
	for l in loose:
		if l.c == c:
			return l
	return null


# --- the blow -------------------------------------------------------------------------------------------------------------------------------------

## After every step of Player 1's vehicle; `want`: how fast it was going (flat).
func met(c: D24Car, want: Vector3, delta: float) -> void:
	_want = want
	c.rotation.y += _spin * delta
	_spin *= exp(-3.0 * delta)
	for i in c.get_slide_collision_count():
		var h := c.get_slide_collision(i)
		var out := h.get_normal() * Vector3(1, 0, 1)
		if out.length() < 0.5:
			continue
		out = out.normalized()
		var o := h.get_collider() as D24Car
		if o == null:
			var into := -want.dot(out)
			if into > n("bounce_from"):      # a wall: a little back
				c.velocity += out * into * n("bounce")
				_turned(c, h.get_position(), out * into * 0.4)
			return
		if _blow(c, want, o, out, h.get_position()):
			return


func _blow(c: D24Car, want: Vector3, o: D24Car, out: Vector3, at: Vector3) -> bool:
	var l := _of(o)
	var his := l.v if l else -o.basis.z * o.speed
	var into := (his - want).dot(out)
	if into < 0.3:
		return false
	var a := mass(c)
	var b := mass(o)
	var j := (1.0 + n("spring")) * into * a * b / (a + b)
	c.velocity = Vector3(want.x, c.velocity.y, want.z) + out * j / a
	_turned(c, at, out * j / a)
	counts.met += 1
	shove(o, his - out * j / b, at, into)
	return true


func _turned(c: D24Car, at: Vector3, dv: Vector3) -> void:
	var r := at - c.global_position
	_spin = clampf(_spin + _turn_by(c, r, dv), -2.0, 2.0)


## The turn a blow gives a vehicle that is hit at `r` from its middle.
static func _turn_by(c: D24Car, r: Vector3, dv: Vector3) -> float:
	var s: Vector3 = c.spec["size"]
	return clampf((r.z * dv.x - r.x * dv.z) / ((s.x * s.x + s.z * s.z) / 12.0) * 0.45, -5.0, 5.0)


## `c` goes on with speed `v` from now; `hard`: how fast they met.
func shove(c: D24Car, v: Vector3, at: Vector3, hard: float) -> void:
	if c.driven:
		return
	v.y = 0.0
	var metors: D29Metors = (garage as D29Drive).metors if garage is D29Drive else null
	if metors:
		for m in metors.them:
			if m.car == c and is_instance_valid(m.rig) and m.rig.get_parent() == c._view:
				if hard > n("rider_from"):
					metors._crash(m, v * n("metor"), garage.driving != null, true)
				return
	var l := _of(c)
	if l == null:
		l = Loose.new()
		l.c = c
		l.two = bool(c.spec.get("two", false)) or c.kind == "cycle" and hard > 7.0
		l.town = c in garage.town
		l.side = signf(randf() - 0.5)
		l.tilt = float(c.get_meta("fell", 0.0))
		loose.append(l)
		_put_rider(l, v, hard)
	elif l.rider == null and l.town:
		_put_rider(l, v, hard)
	l.v = Vector3(v.x, l.v.y, v.z)
	if l.two and hard > n("rider_from"):
		l.v.y = minf(v.length() * n("bike_up"), 4.5)
		l.side = signf(v.dot(c.basis.x) + 0.01) * -1.0
	elif hard > 9.0:
		l.v.y = minf((hard - 9.0) * 0.12, 1.6)
	l.spin = clampf(l.spin + _turn_by(c, at - c.global_position, v), -5.0, 5.0)
	l.rock = maxf(l.rock, clampf(hard * 0.012, 0.0, 0.16))
	l.t = 0.0
	l.still = 0.0
	c.set_meta("free", false)
	if hard > 2.0:
		counts.pushed += 1
	if hard > 2.0 and _heard <= 0.0:
		_heard = 0.25
		AudioCues.play("car_crash_1" if hard > 9.0 else "car_crash_2", randf_range(0.85, 1.1))
		if garage.watch.pistol:
			garage.watch.pistol.puff(at + Vector3.UP * 0.3, Vector3.UP, Color(1.0, 0.75, 0.35), int(6 + hard), 0.4, 4.0, true)
		if garage.people:
			garage.people.scare(c.position, 7.0, hard > 6.0)


# --- vehicles that slide -------------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	delta *= D35Sprint.world
	_heard -= delta
	for l: Loose in loose.duplicate():
		if not is_instance_valid(l.c):
			loose.erase(l)
			continue
		_slide(l, delta)
		_rider(l, delta)


func _slide(l: Loose, delta: float) -> void:
	var c := l.c
	l.t += delta
	var flat := Vector3(l.v.x, 0, l.v.z)
	var high := walk._floor(c.position, 1.0, 40.0)
	if high == -INF:
		high = c.position.y
	var up := c.position.y - high
	var flies := up > 0.06 or l.v.y > 0.0
	if flat.length() > 0.05:
		# (a little over the ground, so that it does not hang on it)
		c.global_position.y += 0.18
		var h := c.move_and_collide(flat * delta, false, 0.02)
		c.global_position.y -= 0.18
		if h:
			var out := h.get_normal() * Vector3(1, 0, 1)
			if out.length() > 0.4:
				out = out.normalized()
				var into := -flat.dot(out)
				var o := h.get_collider() as D24Car
				if into > 0.3:
					if o and not o.driven:
						var other := _of(o)
						var his := other.v if other else -o.basis.z * o.speed
						var rel := (his - flat).dot(out)
						if rel > 0.3:
							var a := mass(c)
							var b := mass(o)
							var j := (1.0 + n("spring")) * rel * a * b / (a + b)
							l.v += out * j / a
							shove(o, his - out * j / b, h.get_position(), rel)
					else:
						l.v += out * into * (1.0 + n("bounce"))
						l.spin += _turn_by(c, h.get_position() - c.global_position, out * into) * 0.5
						if into > 3.0 and _heard <= 0.0:
							_heard = 0.25
							AudioCues.play("car_crash_2", 1.1)
		if garage.people and Engine.get_physics_frames() % 4 == 0 and flat.length() > 2.0:
			garage.people.make_way(c.position, flat.normalized(), flat.length(), c.spec["size"])
		_at_him(l, flat)
	l.v.y -= 9.8 * delta
	var y := c.position.y + l.v.y * delta
	if y <= high:
		y = high
		l.v.y = -l.v.y * 0.25 if l.v.y < -2.5 else 0.0
	elif not flies:
		y = high
		l.v.y = 0.0
	c.position.y = y
	if not flies or up < 0.06:
		var stop := n("slide_bike") if l.two else n("slide")
		var s := Vector3(l.v.x, 0, l.v.z).move_toward(Vector3.ZERO, stop * delta)
		l.v = Vector3(s.x, l.v.y, s.z)
		l.spin = move_toward(l.spin, 0.0, (1.5 + absf(l.spin)) * 1.6 * delta)
	c.rotation.y += l.spin * delta
	c.speed = 0.0
	if l.two:
		if l.r_state != "mounts" and c.kind != "":
			l.tilt = move_toward(l.tilt, 1.0, delta * 3.4)
			c.set_meta("fell", l.tilt)
			lay(c, l.tilt, l.side)
	else:
		l.rock *= exp(-2.6 * delta)
		c._view.rotation.z = l.rock * sin(l.t * 13.0)
		c._view.position.y = absf(l.rock * sin(l.t * 13.0)) * (c.spec["size"] as Vector3).x * 0.4
	if Vector3(l.v.x, 0, l.v.z).length() < 0.15 and up < 0.1 and absf(l.spin) < 0.15:
		l.still += delta
	if c.position.y < -30.0:
		forget(c)
	elif l.still > (n("waits") if l.town else 0.6) and l.r_state == "":
		_done(l)


## D29Metors: his bike lies to the side it says there.
func lies_as(c: D24Car) -> void:
	var l := _of(c)
	if l:
		l.side = float(c.get_meta("side", 1.0))
		l.two = true


## A bike between standing (0) and lying on its side (1), as D29Metors._lay.
static func lay(c: D24Car, tilt: float, side: float) -> void:
	c._view.rotation.z = side * tilt * 1.32
	c._view.position.y = 0.26 * tilt


## Upright again (somebody gets on, it is parked somewhere else).
static func upright(c: D24Car) -> void:
	if float(c.get_meta("fell", 0.0)) > 0.0:
		c.set_meta("fell", 0.0)
		c._view.rotation.z = 0.0
		c._view.position.y = 0.0


func _done(l: Loose) -> void:
	var c := l.c
	loose.erase(l)
	if not l.two:
		c._view.rotation.z = 0.0
		c._view.position.y = 0.0
	if not l.town:
		return
	upright(c)
	if l.rider == null and randf() < 0.6 and c.position.distance_to(walk.at) < 40.0:
		AudioCues.play("fin_car_horn", randf_range(0.95, 1.4))
	if c is D29Car:      # on from where it is now
		var lane := (c as D29Car).lane
		var best := 0
		for i in lane.size():
			if lane[i].distance_squared_to(c.position) < lane[best].distance_squared_to(c.position):
				best = i
		(c as D29Car).lane = lane.slice(mini(best + 1, maxi(lane.size() - 1, 0)))
		(c as D29Car).blocked = 0.0


## It is set down somewhere else.
func forget(c: D24Car) -> void:
	upright(c)
	var l := _of(c)
	if l == null:
		return
	loose.erase(l)
	c._view.rotation.z = 0.0
	c._view.position.y = 0.0
	if l.rider:
		_mount(l)


# --- riders of the town --------------------------------------------------------------------------------------------------------------------------

func _put_rider(l: Loose, v: Vector3, hard: float) -> void:
	var c := l.c
	if not l.town or not l.two or c.rider == null or hard < n("rider_from") or c.rider.get_parent() != c._view:
		return
	counts.riders += 1
	l.rider = c.rider
	D27Traffic.let_bar(l.rider)
	var g := l.rider.global_transform.orthonormalized()
	l.stand = Node3D.new()
	add_child(l.stand)
	l.stand.global_transform = Transform3D(Basis(Vector3.UP, c.global_rotation.y), Vector3(g.origin.x, c.global_position.y, g.origin.z))
	l.rider.reparent(l.stand, true)
	l.r_state = "lies"
	l.r_t = 0.0
	var fly := (v * 0.9).limit_length(n("fly")) + Vector3.UP * (1.8 + v.length() * n("fly_up"))
	if D19Ragdoll.fall(l.rider, l.stand, fly, 0.0, c.global_position.y, 1.1):
		l.rider.ragdoll.gets_up = true
	else:
		l.rider.play("knockdown", 1.3)
	l.rider.position.y = 0.0
	AudioCues.play("npc_hit", randf_range(0.95, 1.15))


func _rider(l: Loose, delta: float) -> void:
	if l.rider == null:
		return
	l.r_t += delta
	var c := l.c
	match l.r_state:
		"lies":
			if l.r_t > n("lies") and l.still > 0.0:
				var y := walk._floor(l.stand.position, 1.5, 6.0)
				if y > -INF:
					l.stand.position.y = y
				if l.rider.ragdoll:
					l.rider.ragdoll.floor_y = l.stand.global_position.y
				l.rider.play("get_up", 1.2)
				l.r_state = "up"
				l.r_t = 0.0
		"up":
			if l.r_t > l.rider.length_of("get_up") / 1.2:
				l.r_state = "walks"
				l.r_t = 0.0
				l.rider.position = Vector3.ZERO
				l.rider.rotation = Vector3.ZERO
				l.rider.play("run")
		"walks":
			var to := (c.global_position - l.stand.global_position) * Vector3(1, 0, 1)
			if to.length() > 0.75 and l.r_t < 14.0:
				l.stand.rotation.y = lerp_angle(l.stand.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-8.0 * delta))
				l.stand.position += to.normalized() * 3.0 * delta
				l.stand.position.y = c.position.y
			else:
				if l.rider.current() != "idle":
					l.rider.play("idle")
				l.r_state = "mounts"
		"mounts":
			l.tilt = move_toward(l.tilt, 0.0, delta * 1.4)
			c.set_meta("fell", l.tilt)
			lay(c, l.tilt, l.side)
			if l.tilt <= 0.0:
				_mount(l)
				_done(l)


func _mount(l: Loose) -> void:
	var r := l.rider
	var c := l.c
	l.rider = null
	l.r_state = ""
	if r.ragdoll:
		r.ragdoll.stop()
	r.reparent(c._view, false)
	r.scale = Vector3.ONE
	r.sit("drive")
	r.position = (c.spec["seats"][0] as Vector3) - Vector3.UP * r.seated_hip_height()
	r.rotation = Vector3.ZERO
	D27Traffic.hold_bar(r, c._view, c.kind)
	if is_instance_valid(l.stand):
		l.stand.queue_free()


# --- Player 1 -----------------------------------------------------------------------------------------------------------------------------------------

## A vehicle that slides runs into him while he is on foot.
func _at_him(l: Loose, flat: Vector3) -> void:
	if garage.driving or flying or walk.busy or walk.flying or l.t < 0.1 or flat.length() < 3.0:
		return
	var p := l.c.to_local(walk.at)
	var s: Vector3 = l.c.spec["size"]
	if absf(p.y) < 1.4 and absf(p.x) < s.x / 2 + 0.3 and absf(p.z) < s.z / 2 + 0.3 and flat.dot(walk.at - l.c.position) > 0.0:
		fling(flat * 0.7 + Vector3.UP * 2.2, walk.at, flat.length())


## True: he flies out of it.
func felt(c: D24Car, hard: float) -> bool:
	if flying or garage is D29Drive and (garage as D29Drive).passenger:
		return false
	var from := n("out_two") if bool(c.spec.get("two", false)) or c.kind == "cycle" else n("out_open") if c.open() else n("out_closed")
	if hard < from:
		return false
	AudioCues.play("car_crash_1", randf_range(0.9, 1.05))
	AudioCues.play("glass_break", 1.0)
	if garage.watch.pistol:
		garage.watch.pistol.puff(c.position + Vector3.UP * 0.9, Vector3.UP, Color(1.0, 0.8, 0.45), 26, 0.5, 5.0, true)
	var v := _want
	var seat := c.seat(0)
	garage.driving.velocity = Vector3.ZERO
	garage._leave(c, c.position)
	fling(v * n("out_speed") + Vector3.UP * (2.2 + hard * n("out_up")), seat, hard)
	shove(c, v * 0.25, c.position - v.normalized(), 3.0)
	return true


## He flies from `at` (his hips) with speed `v`, lies, gets up. (As D29Metors._throw_him, but he also falls down from a height.)
func fling(v: Vector3, at: Vector3, hard: float) -> void:
	flying = true
	counts.flung += 1
	var watch := garage.watch
	walk.busy = true
	walk.cover.leave()
	watch.sniper.hurt(clampf((hard - 4.0) * n("hurt"), 0.1, n("hurt_most")), "shot_text")
	if watch.sniper._down:
		flying = false
		return
	print("[D42Crash] Player 1 flies: blow %.1f m/s, speed %.1f m/s (d42_crash.gd fling; [d42_crash] out_*)" % [hard, v.length()])
	var from := walk.at
	var ground := walk._floor(at + Vector3.UP * 0.3, 0.5, 40.0)
	if ground == -INF:
		ground = from.y
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = Vector3(at.x, ground, at.z)
	walk.rig.position = Vector3(at.x, maxf(at.y - 0.55, ground), at.z)
	D17GameSpeed.slow("d42_crash", n("slow"))
	var free := D19Ragdoll.fall(walk.rig, holder, v, 0.0, ground, 1.3)
	if free:
		walk.rig.ragdoll.gets_up = true
	else:
		walk.rig.play("knockdown", 1.2)
	var t := 0.0
	var real := 0.0
	var good := Vector3.INF
	while t < n("he_lies") and is_instance_valid(walk.rig):
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		t += get_physics_process_delta_time()
		real += get_physics_process_delta_time() / maxf(Engine.time_scale, 0.05)
		if real > n("slow_seconds"):
			D17GameSpeed.clear("d42_crash")
		if free and walk.rig.ragdoll.state in ["fall", "rest"]:
			var h := walk.rig.ragdoll.hips()
			var y := walk._floor(Vector3(h.x, h.y, h.z), 0.3, 40.0)
			if y > -INF:
				walk.rig.ragdoll.floor_y = y
				var p := Vector3(h.x, y, h.z)
				walk.at = p      # (the camera goes along)
				if walk._fits(p + Vector3.UP * 0.05) and walk._ray(at + Vector3.UP * 0.3, p + Vector3.UP * 0.6).is_empty():
					good = p
	D17GameSpeed.clear("d42_crash")
	holder.queue_free()
	if good == Vector3.INF or walk.at.distance_to(good) > 1.2 or not walk._fits(walk.at + Vector3.UP * 0.05):
		walk.at = good if good != Vector3.INF else from + Vector3.UP * 0.05
		if not walk._fits(walk.at + Vector3.UP * 0.05):
			walk.at += walk.out_of_walls(walk.at + Vector3.UP * 0.9, 0.35)
	if watch.sniper._down:
		flying = false
		return
	if walk.rig.ragdoll:
		walk.rig.ragdoll.body = null
	walk.rig.position = walk.at
	walk.rig.play("get_up", 1.5)
	AudioCues.play("player_hurt", 0.95)
	await get_tree().create_timer(walk.rig.length_of("get_up") / 1.5, false).timeout
	flying = false
	walk._after()

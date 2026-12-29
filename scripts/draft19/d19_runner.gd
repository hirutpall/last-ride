class_name D19Runner
extends RefCounted
## Draft 19 parkour: one person on the way over the rooftops (D19Course): the
## player, a friend or somebody who chases them. He runs by himself towards
## larger s; what is in the way starts a move: a row of phases, each
##   {clip, secs, to, arc, path, hands, cue, slow, turn}
## to = where he is at its end (x, y, s); arc = metres up in the middle; path =
## how he gets there (lin, soft, mantle, leap); hands = func(k) -> D19Grip.holds.
##   steer -1..1, want = metres a second: set by D19Parkour each frame

const GRAVITY := 14.0  # every jump is a real throw: with his speed and this pull
const SPIN_ROOM := 1.15  # so far from the middle of the alley his straight legs miss the walls
const CATCH := Vector3(0, 0.16, 0)  # so much higher he gets hold of a ledge, then his weight pulls him down

signal phase_began(phase: Dictionary)
signal landed(hard: bool)
signal stepped  # down from a box
signal kicked(at: Vector3)  # a foot against a wall

var rig: D4Rig
var course: D19Course
var loose: D19Loose  # his weight: what swings on
var grip: D19Grip
var muscles: D19Muscles  # (null = none)
var p := Vector3.ZERO  # x, y, s
var v := 0.0
var want := 0.0
var steer := 0.0
var pace := 1.0  # how fast his moves go
var tricks := []  # his own clips for jumps ([] = the clip of the jump)
var plain := false  # no flips (the chasers)
var climbed := 0.0  # metres of walls behind him
var phases: Array[Dictionary] = []
var paused := false  # he hangs or stands on a ledge and waits
var can_jump := true  # false: he runs into the gap (the button was missed)
var column := Vector2.ZERO  # friends: which part of the brick wall is his (middle, side); side 0 = as it comes
var wall := Vector2.ZERO  # the part of the brick wall he really went up (0, 0: not there yet)
var pool_x := INF  # where he comes down in the pool (INF = as he jumps)
var fell := false
var jumps := 0
var k := 0.0  # how far the phase is, 0..1
var _t := 0.0
var _from := Vector3.ZERO
var _base := 0.0  # height where the climb began
var _climbing := false
var _reach := 1.93
var _clip := ""
var _turn := 0.0
var _knee := 0  # ahead at the end of the last move: 0 left, 1 right
var _side := 0


func _init(r: D4Rig, c: D19Course, strong := true) -> void:
	rig = r
	course = c
	loose = D19Loose.of(r)
	grip = D19Grip.of(r)
	D19Body.add(r, strong)
	muscles = D19Muscles.of(r)
	D19Moves.give(r)
	_reach = D19Moves.reach(r) * r.scale.y


func place(at: Vector3) -> void:
	p = at
	v = 0.0
	phases.clear()
	climbed = 0.0
	jumps = 0
	paused = false
	can_jump = true
	column = Vector2.ZERO
	wall = Vector2.ZERO
	fell = false
	_climbing = false
	_turn = 0.0
	_clip = ""
	feel(true)
	grip.holds = []
	rig.anim.speed_scale = 1.0
	show()


## Weight and muscles on or off.
func feel(yes: bool) -> void:
	loose.amount = D19Parkour._f("weight") if yes else 0.0
	loose.start()
	if muscles:
		muscles.amount = 1.0 if yes else 0.0


func show() -> void:
	rig.visible = true
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	put(p, _turn)
	rig._last_position = rig.global_position


## Places the figure; `turn` = radians to his left of straight on.
func put(at: Vector3, turn: float) -> void:
	rig.position = course.transform * D19Course.at(at)
	rig.rotation.y = course.transform.basis.get_euler().y + turn


func busy() -> bool:
	return not phases.is_empty()


## How far he is on the whole way, walls counted too.
func gone() -> float:
	return p.z + climbed + (maxf(p.y - _base, 0.0) if _climbing else 0.0)


func play(clip: String, speed := 1.0, from := -1.0) -> void:
	if clip != _clip:
		_clip = clip
		rig.play(clip, speed, from)
	else:
		rig.anim.speed_scale = 1.0
		if rig.anim.is_playing():
			rig.anim.play(clip, -1, speed)


func step(delta: float) -> void:
	if busy():
		_step_phase(delta)
	else:
		_step_run(delta)
	rig.in_air = busy() and not phases[0].get("roll", false)
	put(p, _turn)


# --- running ------------------------------------------------------------------------------------------

func _step_run(delta: float) -> void:
	v = move_toward(v, want, (16.0 if want > v else 11.0) * delta)
	var before := p.z
	p.z += v * delta
	var side := steer * minf(v, 5.0) * 0.85
	var f := D19Course.floor_of(p)
	var lo := -99.0 if f.is_empty() else float(f.x0)
	var hi := 99.0 if f.is_empty() else float(f.x1)
	# Close to a jump with only some good places he drifts towards one.
	var j := D19Course.jump_after(p.z)
	if not j.is_empty() and p.z > float(j.s) - 14.0:
		var to := D19Course.lane(j, p.x) - p.x
		if absf(to) > 0.05:
			side = clampf(to * 5.0, -8.0, 8.0)
	if p.z > 77.0 and p.z < 84.5 and p.y < -7.0:  # room for his legs in the spin over the crates
		var to := clampf(p.x, -SPIN_ROOM, SPIN_ROOM) - p.x
		if absf(to) > 0.03:
			side = clampf(to * 5.0, -5.0, 5.0)
	var strip: Array = D19Course.STRIP
	if p.z > float(strip[0]) - 15.0 and p.z < float(strip[1]):  # on to the edge, and along it
		var to := clampf(p.x, strip[2], strip[3]) - p.x
		if absf(to) > 0.03:
			side = clampf(to * 6.0, -8.0, 8.0)
	if v > 0.4:
		p.x += side * delta
	p.x = clampf(p.x, lo, hi)
	_turn = lerp_angle(_turn, -atan2(side, maxf(v, 2.5)) if v > 0.4 else 0.0, 1.0 - exp(-9.0 * delta))
	_things(before)
	if busy():
		return
	if v > 4.2:
		# (Out of a move he runs on with the knee ahead that is ahead already.)
		play("pk/sprint", v / 5.6, D19Moves.stride(_knee) if _clip == "" else -1.0)
	elif v > 2.3:
		play("run", v / 4.4)
	elif v > 0.3:
		play("walk", v / 1.4)
	else:
		play("fight_idle")


## What is in his way?
func _things(before: float) -> void:
	for f: Dictionary in D19Course.FEATURES:
		match str(f.k):
			"over", "block", "climb":
				if absf(float(f.y) - p.y) > 0.3 or p.z > float(f.s1) + 0.3:
					continue
				var in_way := p.x > float(f.x0) - 0.28 and p.x < float(f.x1) + 0.28
				var from := float(f.s0) - _lead(f)
				if in_way and p.z >= from and before < float(f.s0) - 0.2:
					if f.k == "over":
						_over(f)
						return
					if f.k == "climb":
						_hut(f)
						return
				if in_way and p.z > float(f.s0) - (0.5 if f.k == "block" else 0.3):  # beside it: it stops him
					var here := D19Course.floor_of(p)
					var left := p.x < (float(f.x0) + float(f.x1)) / 2.0
					if not here.is_empty():  # not into the side of the roof
						if float(f.x1) + 0.28 > float(here.x1):
							left = true
						elif float(f.x0) - 0.28 < float(here.x0):
							left = false
					p.x = float(f.x0) - 0.28 if left else float(f.x1) + 0.28
			"drop":
				if absf(float(f.y) - p.y) < 0.3 and p.z >= float(f.s) and p.z < float(f.s) + 3.0:
					_jump(f)
					return
			"jump":
				if p.z >= float(f.s) and p.z < float(f.edge[0]) + 1.0:
					if can_jump:
						_jump(f)
					else:
						_miss(f)
					return


static func _lead(f: Dictionary) -> float:
	if f.k == "climb":
		return 1.3
	if f.k == "block":
		return 0.5
	return {"vault": 1.25, "hurdle": 1.5, "kong": 1.7, "stepon": 1.3, "dive": 2.0, "boxspin": 1.5}[f.how]


# --- the moves -------------------------------------------------------------------------------------------

func start(list: Array) -> void:
	phases.assign(list)
	_begin()


func _begin() -> void:
	var m := phases[0]
	_t = 0.0
	k = 0.0
	_from = p
	if m.get("clip", "") != "":
		_clip = m.clip
		_knee = int(m.get("knee", 0))
		rig.play(_clip, rig.length_of(_clip) / float(m.secs) if not m.get("loop", false) else float(m.get("speed", 1.0)), 0.0)
	phase_began.emit(m)


func _step_phase(delta: float) -> void:
	var m := phases[0]
	if m.get("rest", false) and paused:
		if _clip != "pk/hang":
			play("pk/hang")
		return
	var quick := pace * (D19Parkour._f("climb_pace") if _climbing else 1.0)
	rig.anim.speed_scale = quick
	_t += delta * quick
	k = clampf(_t / float(m.secs), 0.0, 1.0)
	var to: Vector3 = m.to
	var a := k
	var b := k
	match str(m.get("path", "lin")):
		"soft":
			a = smoothstep(0.0, 1.0, k)
			b = a
		"mantle":  # up first, then forward over the edge
			a = smoothstep(0.08, 0.72, k)
			b = smoothstep(0.5, 0.92, k)
		"heave":  # his whole weight: up a bit, he sinks back, then over the edge
			if k < 0.3:
				a = 0.36 * smoothstep(0.08, 0.3, k)
			elif k < 0.42:
				a = 0.36 - 0.08 * smoothstep(0.3, 0.42, k)
			else:
				a = 0.28 + 0.72 * smoothstep(0.42, 0.84, k)
			b = smoothstep(0.64, 0.95, k)
		"drop":  # his weight falls into his arms
			a = 1.0 - exp(-7.0 * k) * cos(8.0 * k)
			b = a
		"leap":  # he bends his knees first
			a = smoothstep(0.34, 0.86, k)
			b = a
		"fling":
			a = smoothstep(0.38, 0.92, k)
			b = a
		"slip":
			a = k * k
	p = Vector3(lerpf(_from.x, to.x, b), lerpf(_from.y, to.y, a), lerpf(_from.z, to.z, b))
	var air := k if m.get("path", "lin") == "lin" else a
	p.y += float(m.get("arc", 0.0)) * 4.0 * air * (1.0 - air)
	if m.has("way"):  # a way of its own
		p = (m.way as Callable).call(k)
	grip.holds = (m.hands as Callable).call(k) if m.has("hands") else []
	if m.has("turn"):
		_turn = lerp_angle(_turn, float(m.turn), 1.0 - exp(-10.0 * delta))
	else:
		_turn = lerp_angle(_turn, 0.0, 1.0 - exp(-8.0 * delta))
	if k < 1.0:
		return
	p = to
	if m.has("done"):
		(m.done as Callable).call()
	if phases.is_empty():
		return
	phases.pop_front()
	if busy():
		_begin()
	else:
		grip.holds = []
		rig.anim.speed_scale = 1.0
		_clip = ""


func _p(x: float, y: float, s: float) -> Vector3:
	return course.transform * D19Course.at(Vector3(x, y, s))


func _over(f: Dictionary) -> void:
	var how := str(f.how)
	_side = 1 - _side if absf(steer) < 0.3 else (0 if steer > 0.0 else 1)  # the hand on that side
	var y := p.y
	var end := float(f.s1) + float({"vault": 1.35, "hurdle": 1.5, "kong": 1.9, "stepon": 2.0, "dive": 2.0, "boxspin": 2.8}[how])
	var go := maxf(v * D19Parkour._f("over_speed"), 4.4)  # nobody goes over a box quite at full speed
	var h := float(f.h)
	var mid := (float(f.s0) + float(f.s1)) / 2.0
	var m := {"clip": "pk/" + how, "secs": (end - p.z) / go, "to": Vector3(p.x, y, end), "arc": maxf(h - 0.58, 0.28), "how": how, "cue": "dash_whoosh"}
	var x := p.x
	match how:
		"vault":  # one hand low on it, the legs pass on the other side
			var right := _side == 0
			if not right:
				m.clip = "pk/vault_r"
				m.knee = 1
			var hand := _p(x + (0.42 if right else -0.42), y + h, lerpf(float(f.s0), mid, 0.7))
			m.hands = func(q: float) -> Array:
				var on := 1.0 if q > 0.2 and q < 0.55 else 0.0
				return [null, hand, 0.0, on] if right else [hand, null, on, 0.0]
		"hurdle":
			m.knee = 1
			if _side == 1:
				m.clip = "pk/hurdle_r"
				m.knee = 0
		"dive":  # flat over it, both hands on its far side
			m.arc = maxf(h - 0.3, 0.42)
			var s := lerpf(mid, float(f.s1), 0.4)
			m.hands = func(q: float) -> Array:
				var on := 1.0 if q > 0.34 and q < 0.6 else 0.0
				return [_p(x - 0.2, y + h, s), _p(x + 0.2, y + h, s), on, on]
		"kong":  # both hands on it, the knees come through between the arms
			m.arc = maxf(h - 0.4, 0.38)
			m.hands = func(q: float) -> Array:
				var on := 1.0 if q > 0.26 and q < 0.52 else 0.0
				return [_p(x - 0.24, y + h, mid), _p(x + 0.24, y + h, mid), on, on]
		"boxspin":  # Anime, 0:00.6: over the crate and under the beam, rolling like the hand of a clock
			m.secs = D19Parkour._f("spin_seconds")
			var low := _p(x - 0.12, y + h, mid - 0.35)  # the left hand, then the right one
			var high := _p(x + 0.05, y + h, mid + 0.45)
			# His way: [part, up, on]
			var keys := [[0.0, 0.0, p.z], [0.08, 0.2, lerpf(p.z, mid, 0.3)], [0.16, 0.66, mid - 0.45], [0.28, 0.8, mid + 0.1], [0.48, 0.78, mid + 0.95],
					[0.62, 0.62, mid + 1.6], [0.74, 0.36, mid + 2.2], [0.83, 0.14, mid + 2.65], [0.92, 0.0, mid + 3.05], [1.0, 0.0, end]]
			m.way = func(q: float) -> Vector3:
				var i := 0
				while i < keys.size() - 2 and q > float(keys[i + 1][0]):
					i += 1
				var part := (q - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0]))
				var out := []
				for c in [1, 2]:
					out.append(cubic_interpolate(keys[i][c], keys[i + 1][c], keys[maxi(i - 1, 0)][c], keys[mini(i + 2, keys.size() - 1)][c], part))
				return Vector3(x, y + maxf(float(out[0]), 0.0), out[1])
			m.hands = func(q: float) -> Array:
				return [low, high, 1.0 if q > 0.13 and q < 0.31 else 0.0, 1.0 if q > 0.41 and q < 0.54 else 0.0]
		"stepon":
			m.arc = h + 0.02
			if _side == 1:
				m.clip = "pk/stepon_r"
				m.knee = 1
			m.secs = (end - p.z) / maxf(go * 0.95, 4.4)
	var list := [m]
	if f.get("roll", false):
		list.append(_roll_phase(Vector3(x, y, end)))
	else:
		m.done = func() -> void: stepped.emit()
	start(list)


func _roll_phase(at: Vector3) -> Dictionary:
	return {"clip": "pk/roll", "secs": 0.48, "to": at + Vector3(0, 0, 3.7), "roll": true, "cue": "pk_roll"}


## The landing: down deep, a low step to catch himself, and on.
func _recover_phase(at: Vector3) -> Dictionary:
	return {"clip": "pk/recover", "secs": 0.3, "to": at + Vector3(0, 0, 2.3), "roll": true}


func _jump(f: Dictionary) -> void:
	jumps += 1
	var before := _gather(f)
	if f.has("up"):
		_climb(f)
		if not before.is_empty():
			phases.push_front(before)
			_begin()
		return
	if f.get("pool", false):
		_dive_in(f, before)
		return
	var land := Vector3(D19Course.lane(f, p.x), f.land[0], f.land[1])
	var clip := str(f.clip)
	if clip != "crash" and f.k == "jump":
		if plain:
			clip = "leap"
		elif not tricks.is_empty():
			clip = tricks[jumps % tricks.size()]
	var off := p if before.is_empty() else before.to as Vector3
	var far := land.z - off.z
	var secs := float(f.get("secs", maxf(far / clampf(v * 0.86, 4.8, 8.4), 0.62)))
	if f.get("beam", false) and p.y < float(D19Course.floor_named("site").y) + 0.2:
		p.y += 0.28
	var m := {"clip": "pk/" + clip, "secs": secs, "to": land, "arc": GRAVITY * secs * secs / 8.0, "slow": f.get("slow", false), "air": true, "jump": f, "cue": "dash_whoosh",
			"done": func() -> void: landed.emit(land.y < off.y - 0.8)}
	if f.get("shed", false):  # it breaks under him
		var down := Vector3(land.x, f.down[0], f.down[1])
		var deep := land.y - down.y
		var falls := [m, {"clip": "pk/impact", "secs": 0.13, "to": land + Vector3(0, -0.12, 0.35), "roll": true, "breaks": 2},
				{"clip": "pk/plunge", "secs": sqrt(2.0 * deep / GRAVITY), "to": down, "path": "slip", "plunge": true, "slow": true, "breaks": 4, "air": true,
					"done": func() -> void: landed.emit(true)}, _roll_phase(down)]
		if not before.is_empty():
			falls.push_front(before)
		start(falls)
		return
	var list := [m]
	if clip == "fly":
		var out := _roll_phase(land)
		out.clip = "pk/rollout"
		list.append(out)
	elif f.get("hero", false) and not plain:
		list.append({"clip": "pk/hero", "secs": 0.8, "to": land + Vector3(0, 0, 2.2), "roll": true})
	elif f.get("roll", false):
		list.append(_roll_phase(land))
	elif f.k == "jump":
		list.append(_recover_phase(land))
	if not before.is_empty():
		list.push_front(before)
	start(list)


## Out of the window, 44 m down and into the hotel's pool (D19Pool): one long throw; the
## water stops him deep down; he swims to the far side and comes up slowly on the way, so
## that he is at the top when he reaches the edge; out with both hands.
func _dive_in(f: Dictionary, before: Dictionary) -> void:
	var off := p if before.is_empty() else before.to as Vector3
	var secs := float(f.secs)
	var x := D19Course.lane(f, p.x)
	var land := Vector3(x if pool_x == INF else pool_x, f.land[0], f.land[1])
	var at := func(t: float) -> Vector3:
		var u := t / secs
		return Vector3(lerpf(x, land.x, smoothstep(0.12, 1.0, u)), lerpf(off.y, land.y, u) + GRAVITY * secs * secs / 2.0 * u * (1.0 - u), lerpf(off.z, land.z, u))
	var first := 0.5
	var way := "pencil"  # all of them come down feet first, straight and pointed
	if not plain and pool_x != INF and jumps % 2 == 0:
		way = "pencilflip"
	var deep := D19Pool.WATER - 1.0 - D19Parkour._f("pool_sink")
	var low := Vector3(land.x, deep, land.z + 3.0)
	var sink := func(q: float) -> Vector3:  # fast in, and the water brakes him
		return Vector3(land.x, lerpf(land.y, low.y, (1.0 - exp(-4.4 * q)) / (1.0 - exp(-4.4))), lerpf(land.z, low.z, (1.0 - exp(-2.2 * q)) / (1.0 - exp(-2.2))))
	var edge := D19Pool.S1
	var up := Vector3(land.x, D19Pool.WATER - 1.05, edge - 0.55)
	var long := (up.z - low.z) / D19Parkour._f("swim_speed")
	var strokes := maxf(roundf(long / 0.95), 1.0)
	var swim := func(q: float) -> Vector3:  # a push with every stroke
		var push := -sin(TAU * strokes * q - 0.6) * 0.16 - 0.09
		return Vector3(land.x, lerpf(low.y, up.y, pow(q, 1.25)), lerpf(low.z, up.z, q) + push * sin(PI * q))
	var out := _pull(land.x, D19Pool.DECK, edge, edge + 1.0, 0.95)
	out.erase("rest")
	out["wet"] = true
	out.done = func() -> void: v = minf(want, 4.5)
	var grab := _grab(land.x, D19Pool.DECK, edge, 0.24)
	grab.erase("rest")
	grab["wet"] = true
	var list := [{"clip": "pk/crashout", "secs": first, "to": at.call(first), "way": func(q: float) -> Vector3: return at.call(q * first), "slow": true, "air": true, "jump": f, "dive": true, "cue": "dash_whoosh"},
			{"clip": "pk/" + way, "secs": secs - first, "to": land, "way": func(q: float) -> Vector3: return at.call(first + q * (secs - first)), "air": true, "dive": true},
			{"clip": "pk/dunk", "secs": 1.05, "to": low, "way": sink, "splash": 1.0, "sunk": true},
			{"clip": "pk/swim", "loop": true, "speed": strokes / long, "secs": long, "to": up, "way": swim, "sunk": true, "strokes": strokes},
			grab, out]
	if not before.is_empty():
		list.push_front(before)
	start(list)


## The last step before a jump: he sinks, the arms go back ({} = no room for it).
func _gather(f: Dictionary) -> Dictionary:
	if not f.has("edge") or f.get("beam", false):
		return {}
	var way := float(f.edge[0]) - 0.3 - p.z
	if way < 0.35:
		return {}
	return {"clip": "pk/gather", "secs": maxf(way / maxf(v * 0.85, 4.0), 0.13), "to": Vector3(D19Course.lane(f, p.x), p.y, p.z + way), "roll": true, "cue": "footstep"}


## The button was missed: over the edge, and down between the houses.
func _miss(f: Dictionary) -> void:
	fell = true
	var hole := (float(f.edge[0]) + float(f.edge[1])) / 2.0
	var start_y := p.y
	var ground := maxf(start_y - 44.0, -47.5 - (D19Course.DIG if p.z > 269.0 else 0.0))
	start([{"clip": "pk/slip", "secs": 0.55, "to": Vector3(p.x, start_y - 0.9, lerpf(p.z, hole, 0.85)), "path": "slip", "arc": 0.0, "fall": true},
			{"clip": "pk/fall", "loop": true, "secs": 2.6 * sqrt((start_y - ground) / 44.0), "to": Vector3(p.x, ground, hole), "path": "slip", "speed": 0.9}])


# --- climbing ---------------------------------------------------------------------------------------------

func _both(x: float, y: float, s: float, from := 0.0, till := 1.0) -> Callable:
	return func(q: float) -> Array:
		var on := 1.0 if q >= from and q <= till else 0.0
		return [_p(x - 0.24, y, s), _p(x + 0.24, y, s), on, on]


## Hangs with both hands on an edge at height `y` whose front is at `s`.
func _hang(x: float, y: float, s: float) -> Vector3:
	return Vector3(x, y - _reach, s - 0.3)


func _done_climbing(top: float) -> Callable:
	return func() -> void:
		climbed += top - _base
		_climbing = false
		v = minf(want, 3.5)


func _grab(x: float, y: float, s: float, secs := 0.35) -> Dictionary:
	return {"clip": "pk/grab", "secs": secs, "to": _hang(x, y, s), "path": "drop", "hands": _both(x, y, s), "rest": true, "cue": "climb_grunt"}


func _pull(x: float, y: float, s: float, stand: float, secs := 1.35) -> Dictionary:
	return {"clip": "pk/mantle", "secs": secs, "to": Vector3(x, y, stand), "path": "heave", "hands": _both(x, y, s + 0.08, 0.0, 0.7), "cue": "hit_cloth", "rest": true}


## One hand first, the other one after it.
func _one_two(x: float, y: float, s: float, first: float, then: float, left := true) -> Callable:
	return func(q: float) -> Array:
		return [_p(x - 0.24, y, s), _p(x + 0.24, y, s), 1.0 if q >= (first if left else then) else 0.0, 1.0 if q >= (then if left else first) else 0.0]


func _hop(x: float, y: float, s: float) -> Dictionary:
	return {"clip": "pk/ledgeleap", "secs": 0.85, "to": _hang(x, y, s) + CATCH, "path": "leap", "hands": _one_two(x, y, s, 0.52, 0.84), "cue": "dash_whoosh", "rest": true}


func _hut(f: Dictionary) -> void:
	if f.up == "alley":
		_alley(f)
		return
	_climbing = true
	_base = p.y
	var x := p.x
	var top := float(f.top)
	var s := float(f.s0) - 0.2
	var up := _pull(x, top, s, s + 1.3, 0.95)
	if not plain:
		up.clip = "pk/rollup"
		up.hands = _both(x, top, s + 0.08, 0.0, 0.36)
	up.path = "mantle"
	up.done = _done_climbing(top)
	start([{"clip": "pk/wallrun", "secs": 0.5, "to": _hang(x, top, s), "path": "lin", "hands": _both(x, top, s, 0.82), "cue": "dash_whoosh"}, _grab(x, top, s, 0.2), up])


func _climb(f: Dictionary) -> void:
	_climbing = true
	_base = p.y
	if f.up == "tall":
		_tall()
	else:
		_last_wall()


## Videos "climb 1" and "climb 2": a leap to the first ledge, up on it, a hop to the
## next with one hand first, along it, a leap sideways to the piece beside it, up,
## again a hop, up a drain pipe, the last ledge, the edge.
func _tall() -> void:
	var w := D19Course.TALL
	var l: Array = D19Course.LEDGES
	var mid := clampf(roundf(p.x / 5.0), -1.0, 1.0) * 5.0
	var x := mid + clampf(p.x - mid, -0.25, 0.25)
	var d := signf(steer) if absf(steer) > 0.3 else (1.0 if p.x >= mid else -1.0)
	if column.y != 0.0:
		mid = column.x
		d = column.y
		x = mid + d * 0.2
	wall = Vector2(mid, d)
	var r := "_r" if d > 0.0 else ""
	var x2 := mid + d * 0.85
	var x3 := mid + d * 2.5
	var f := w - D19Course.DEEP
	var stand := w - 0.2
	var along := func(q: float) -> Array:  # hand over hand: one moves while the other one holds
		var way := x2 - x
		var lead := x + way * smoothstep(0.05, 0.45, q)
		var trail := x + way * smoothstep(0.55, 0.95, q)
		var left := (trail if d > 0.0 else lead) - 0.24
		var right := (lead if d > 0.0 else trail) + 0.24
		return [_p(left, l[1], f + 0.05), _p(right, l[1], f + 0.05), 1.0, 1.0]
	var from_l := _p(x2 - 0.24, l[1], f + 0.05)
	var from_r := _p(x2 + 0.24, l[1], f + 0.05)
	var fling := func(q: float) -> Array:  # both hold while he swings back, then the near hand reaches over
		if q < 0.4:
			return [from_l, from_r, 1.0, 1.0]
		var near := 1.0 if q > 0.74 else 0.0
		var after := 1.0 if q > 0.92 else 0.0
		return [_p(x3 - 0.24, l[2], f + 0.05), _p(x3 + 0.24, l[2], f + 0.05), near if d > 0.0 else after, after if d > 0.0 else near]
	var swing := _grab(x3, l[2], f, 0.75)
	swing.clip = "pk/swing" + r
	var over := _pull(x3, l[5], w - 0.3, w + 0.75)
	over.done = _done_climbing(l[5])
	start([
		{"clip": "pk/walljump", "secs": 0.6, "to": _hang(x, l[0], f) + CATCH, "arc": GRAVITY * 0.36 / 8.0, "hands": _one_two(x, l[0], f, 0.8, 0.9), "cue": "dash_whoosh", "air": true},
		_grab(x, l[0], f, 0.55), _pull(x, l[0], f, stand),
		_hop(x, l[1], f), _grab(x, l[1], f, 0.4),
		{"clip": "pk/shimmy" + r, "loop": true, "speed": 0.7, "secs": 0.7, "to": _hang(x2, l[1], f), "hands": along, "rest": true},
		{"clip": "pk/sideleap" + r, "secs": 0.95, "to": _hang(x3, l[2], f), "arc": 0.12, "path": "fling", "hands": fling, "cue": "dash_whoosh", "slow": true, "air": true, "rest": true},
		swing, _pull(x3, l[2], f, stand),
		_hop(x3, l[3], f), _grab(x3, l[3], f, 0.35), _pull(x3, l[3], f, stand),
		{"clip": "pk/pipe", "loop": true, "speed": 1.0, "secs": 1.35, "to": Vector3(x3, float(l[4]) - _reach - 0.15, w - 0.5), "rest": true, "cue": "climb_grunt"},
		_grab(x3, l[4], f, 0.35), _pull(x3, l[4], f, stand),
		_hop(x3, l[5], w - 0.3), _grab(x3, l[5], w - 0.3, 0.3), over])


func _last_wall() -> void:
	var w := D19Course.LAST
	var f := w - D19Course.DEEP
	var x := clampf(p.x, -8.5, 8.5)
	var y := D19Course.LAST_LEDGE
	var top := float(D19Course.floor_named("last").y)
	var over := _pull(x, top, w - 0.3, w + 0.75)
	over.done = _done_climbing(top)
	start([
		{"clip": "pk/walljump", "secs": 0.55, "to": _hang(x, y, f) + CATCH, "arc": GRAVITY * 0.3 / 8.0, "hands": _one_two(x, y, f, 0.78, 0.9), "cue": "dash_whoosh", "air": true},
		_grab(x, y, f, 0.35), _pull(x, y, f, w - 0.2),
		_hop(x, top, w - 0.3),
		_grab(x, top, w - 0.3, 0.3), over])


## Anime, 0:01.8 to 0:04.2: a leap to the side wall, off it on to the awning, up and off
## the wall again, both hands on the edge, the legs swing up, over the edge like a log,
## up with a hand on the ground.
func _alley(f: Dictionary) -> void:
	_climbing = true
	_base = p.y
	var d := -1.0 if p.x <= 0.35 else 1.0  # (made for the left wall)
	var r := "" if d < 0.0 else "_r"
	var t := D19Parkour._f("climb_pace")  # these times are the video's own
	var y := p.y
	var top := float(f.top)
	var wall := (float(D19Course.ALLEY[2]) - 0.34) * d
	var front := float(D19Course.ALLEY[1]) - 0.2
	var hx := d * 1.05
	var foot := _p(wall + d * 0.3, y + 1.3, 100.9)
	start([
		{"clip": "pk/towall" + r, "secs": 0.36 * t, "to": Vector3(wall, y + 1.0, 100.9), "arc": 0.25, "cue": "dash_whoosh", "air": true, "alley": true,
				"done": func() -> void: kicked.emit(foot)},
		{"clip": "pk/offwall" + r, "secs": 0.3 * t, "to": Vector3(d * 1.5, y + 2.5, 102.35), "arc": 0.22, "cue": "footstep", "air": true, "alley": true,
				"done": func() -> void: stepped.emit()},
		{"clip": "pk/upwall" + r, "secs": 0.42 * t, "to": Vector3(wall, y + 2.75, 102.35), "arc": 0.25, "path": "leap", "cue": "dash_whoosh", "alley": true, "air": true,
				"done": func() -> void: kicked.emit(foot)},
		{"clip": "pk/toedge" + r, "secs": 0.28 * t, "to": _hang(hx, top, front) + CATCH, "arc": 0.12, "hands": _one_two(hx, top, front, 0.72, 0.9, d > 0.0), "air": true, "alley": true},
		_quick_grab(hx, top, front, 0.16 * t),
		{"clip": "pk/logup" + r, "secs": 0.42 * t, "to": Vector3(hx * 0.8, top + 0.12, front + 0.55), "path": "mantle", "hands": _both(hx, top, front + 0.08, 0.0, 0.5), "cue": "climb_grunt", "alley": true},
		{"clip": "pk/logroll" + r, "secs": 0.44 * t, "to": Vector3(hx * 0.4, top, front + 2.7), "roll": true, "cue": "pk_roll", "front": true,
				"done": _done_climbing(top)},
		{"clip": "pk/situp" + r, "secs": 0.4, "to": Vector3(0.2 * d, top, front + 4.6), "roll": true, "front": true}])


func _quick_grab(x: float, y: float, s: float, secs: float) -> Dictionary:
	var g := _grab(x, y, s, secs)
	g["rest"] = false
	g["alley"] = true
	return g

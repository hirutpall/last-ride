class_name D24Crew
extends D22Story
## Draft 24: the rebels who follow Player 1 (the trail, the copying of his jumps, the taking down of two at once are
## D22Story's; their shooting is D24Squad's). `join` = a new one. Talking with somebody: `converse`.

class Squad extends D23Roofs:
	func _process(_delta: float) -> void:
		pass

	## They leave something for Player 1 to do.
	func shoot(delta: float) -> void:
		super(delta * D24Watch._g("friends") * (D41Fight.f("shoots") if D41Fight.on() else 1.0))


func town(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	w.story = self
	var s := Squad.new()
	s.name = "Squad"
	s.story = self
	s.watch = w
	s.walk = walk
	add_child(s)
	roofs = s
	D28Downed.start(self)
	_was = walk.at


func join(m: D22Mate) -> void:
	m.take_gun()
	roofs._wait[m] = 1.0 + 0.7 * mates.size()
	_join(m)
	place_mates()
	var jet := (watch as D24Watch).jet
	if jet and jet.wing and jet.state == D24Jet.State.NONE:     # Draft 28: the same jetpack as Player 1
		jet.wing.dress(jet.kind)
	print("[D24Crew] %s follows, now %d (d24_crew.gd join)" % [m.name, mates.size()])


## Draft 36: who gets about by himself (D36Runner) stays where he is, or comes down on a roof with his jetpack.
func place_mates() -> void:
	var was := mates.map(func(m: D22Mate) -> Vector3: return m.position)
	super()
	if not D36Runner.on():
		return
	var jet := (watch as D24Watch).jet
	var flew := jet != null and jet.wing != null and not jet.wing.men.is_empty()
	for i in mates.size():
		var r := (mates[i] as D24Rebel).runner if mates[i] is D24Rebel else null
		if r == null:
			continue
		r._drop_all()
		var p := r._find(false) if flew else Vector3.INF
		if p != Vector3.INF:
			mates[i].position = p
			r.goal = p
		elif not flew and D36Runner.flat(was[i], walk.at) > D36Runner.f("near") and D36Runner.flat(was[i], walk.at) < D36Runner.f("lost") and walk._floor(was[i], 0.3, 0.3) > -INF:
			mates[i].position = was[i]


## They do not appear beside him for a shot, and do not shoot through walls.
func _shoot(m: D22Mate, g: D22Sentry) -> void:
	if m is D24Rebel and (m as D24Rebel).runner and not watch.ray(m.position + Vector3.UP * 1.45, g.position + Vector3.UP * 1.3).is_empty():
		if g.alive():
			g.held = false
		return
	await super(m, g)


var quiet := false


func _process(delta: float) -> void:
	super(delta)
	if quiet:
		for m in mates:
			m.rig.visible = false


func _mind_the_sniper() -> void:
	pass


## The face of him who speaks, past the shoulder of the other; where most room is.
func _face_of(cam: Camera3D, a: Vector3, b: Vector3) -> void:
	var d := (b - a) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
	var eye := a + Vector3.UP * 1.5
	var best := eye + d
	var most := 0.0
	for q: float in [0.6, -0.6, 0.85, -0.85, 1.15, -1.15, 1.5, -1.5]:
		var way := d.rotated(Vector3.UP, q) * 1.75 + Vector3.UP * 0.08
		var far := way.length() * walk._ball_way(eye, way)
		if far > most + 0.12:
			most = far
			best = eye + way.normalized() * maxf(far - 0.05, 0.3)
	cam.make_current()
	cam.global_position = best
	cam.look_at(a + Vector3.UP * 1.42)
	walk.lights_at = Vector3.INF


## At talking distance: not in him, not far off, where there is room for the camera too.
func _stand_before(m: D22Mate) -> void:
	var d := (walk.at - m.position) * Vector3(1, 0, 1)
	if d.length() > 1.15 and d.length() < 1.9 and absf(walk.at.y - m.position.y) < 0.3:
		return
	d = d.normalized() if d.length() > 0.5 else m.ahead()
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var p := m.position + d.rotated(Vector3.UP, a) * 1.45
		var y := walk._floor(p + Vector3.UP * 0.5, 0.6, 1.0)
		if y == -INF or absf(y - m.position.y) > 0.3:
			continue
		p.y = y
		if walk._fits(p) and walk._ray(m.position + Vector3.UP, p + Vector3.UP).is_empty():
			var was := walk.busy
			walk.put(p, atan2(p.x - m.position.x, p.z - m.position.z))
			walk.busy = was
			return


## Lines [[who, words, seconds], ...]; "YOU" = Player 1. The camera over the shoulder of the one who listens.
func converse(m: D22Mate, lines: Array) -> void:
	talking = true
	solo = true
	var was_blind := watch.blind
	watch.blind = true
	walk.ui.visible = false
	var eye := walk.cam.global_transform
	var cam := Camera3D.new()
	cam.environment = walk.cam.environment
	cam.far = walk.cam.far
	cam.near = 0.08
	cam.fov = 46.0
	add_child(cam)
	var box := D18Box.new()
	add_child(box)
	await get_tree().process_frame
	for o in mates:    # (nobody stands before the camera)
		o.rig.visible = false
	quiet = true
	_stand_before(m)
	var d := (walk.at - m.position) * Vector3(1, 0, 1)
	if d.length() > 0.1:
		m.look(d.normalized())
		walk._face(-d.normalized())
	D22Doings.hold(m.rig, "")
	for l: Array in lines:
		var mine := str(l[0]) == "YOU"
		_face_of(cam, walk.at if mine else m.position, m.position if mine else walk.at)
		walk.rig.play("do/talk" if mine else "pal/tall")
		m.rig.play("pal/tall" if mine else "do/talk")
		box.say(str(l[0]), str(l[1]), float(l[2]))
		await box.done
	box.queue_free()
	walk.rig.play("idle")
	m.rig.play("idle")
	walk.ui.visible = true
	D22Glide.fly(walk, eye, walk.cam, 0.5)
	cam.queue_free()
	talking = false
	quiet = false
	solo = false
	watch.blind = was_blind

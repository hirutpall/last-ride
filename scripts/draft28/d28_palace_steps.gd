class_name D28PalaceSteps
extends RefCounted
## Draft 28: the palace in steps (D22WalkTest / D23PalaceScene): where he is (`now`, `data`), back to there (`restore`), and
## SKIP AREA (`skip`): the cell -> Arjun is free -> Kiran is free -> the foot of the tower -> its roof, the sniper is dead ->
## the jailer -> the escape -> over the roofs -> the island. Numbers and words: [d28_checkpoint].

static func _film(s: Node) -> D23Jailer:
	for c in s.get_children():
		if c is D23Jailer and not c.is_queued_for_deletion():
			return c
	return null


static func now(s: Node) -> Dictionary:
	if not s.ready_ or s.story == null or s.watch == null:
		return {}
	var wake: D23Wake = s.get("wake")
	if wake and wake.running:
		return {"id": "cell", "key": "cell"}
	var film := _film(s)
	if film:
		var id := "flight" if film is D23Escape else "jailer"
		return {"id": id, "key": id}
	if s.story.roofs:
		var r: D23Roofs = s.story.roofs
		return {"id": "roofs", "key": "roofs%d" % r.at} if r.running and not r.leaving and not r._safe else {}
	if s.story.ended:
		return {}
	# Every goal is one, and every so many metres of the last quiet place (D22Watch.safe).
	var at: Vector3 = s.watch.safe.at
	var far := D28Checkpoint._f("palace_metres")
	return {"id": "palace", "key": "palace %s %s" % [str(s.guide.done.keys()), str((at / Vector3(far, D22Plan.STORY, far)).round())]}


static func data(s: Node) -> Dictionary:
	if s.story == null or s.watch == null:
		return {}
	var out := {"done": s.guide.done.keys(), "at": s.watch.safe.at, "yaw": s.watch.safe.yaw, "free": s.story.mates.map(func(m: D22Mate) -> int: return m.who)}
	var p: D22Pistol = s.watch.pistol
	if p and p.has:
		out.merge({"loaded": p.loaded, "spare": p.spare})
	if s.story.roofs:
		out["roof"] = s.story.roofs.at
	return out


static func _kill_sniper(s: Node) -> void:
	var sn: D22Sniper = s.watch.sniper
	if sn == null or not sn.man.alive():
		return
	var p := sn.man.position
	sn.man.held = false
	sn.man.vanish()
	sn.man.mode = D22Sentry.Mode.DOWN
	if sn.chute:
		sn.chute.lay(p)


static func _on_tower(s: Node) -> void:
	_kill_sniper(s)
	s.walk.put(D22Tower.spot(D22Tower.ROOF_SIDE, D22Tower.PIPE, D22Tower.OUT - 1.0, D22Tower.top()), -PI / 2)
	s.story.place_mates()


## D23PalaceScene: the black curtain still hangs; `wake` has begun and stands ready.
static func restore(s: Node, p: Dictionary) -> void:
	var d: Dictionary = p.data
	var story: D22Story = s.story
	var watch: D22Watch = s.watch
	if s.get("wake"):
		s.wake.skip()
	await s.get_tree().process_frame
	if watch.pistol and d.has("loaded"):
		watch.pistol.take(false)
		watch.pistol.loaded = int(d.loaded)
		watch.pistol.spare = int(d.spare)
	if p.id == "palace":
		for i: int in d.get("done", []):
			if story.held.has(i):
				story.free_one(i)
			elif D22Plan.GOALS[i][3] != "sniper":
				s.guide.done[i] = true
		s.guide._show()
		if story._goal("sniper") in d.get("done", []):
			_on_tower(s)
		else:
			s.walk.put(d.get("at", s.walk.at), d.get("yaw", 0.0))
			watch.safe = {"at": s.walk.at, "yaw": s.walk.yaw}
		story.place_mates()
		await s.get_tree().process_frame
		await s.get_tree().process_frame
		return
	# Through the door on the roof.
	story.free_all()
	_kill_sniper(s)
	story.first_film = ["jailer", "flight", "roofs"].find(p.id)
	story._end()
	while s.is_inside_tree():
		await s.get_tree().process_frame
		var film := _film(s)
		if p.id != "roofs" and film and film.running or story.roofs and story.roofs.running:
			break
	if p.id == "roofs" and int(d.get("roof", 0)) > 0:
		await _to_roof(s, d)


## On to the roof he had reached; nobody is left behind him.
static func _to_roof(s: Node, d: Dictionary) -> void:
	var r: D23Roofs = s.story.roofs
	while s.walk.busy:
		await s.get_tree().process_frame
	for g in r.men:
		if D23Roofs.ROUTE.slice(0, int(d.roof)).has(g.house):
			g.vanish()
			g.mode = D22Sentry.Mode.DOWN
	s.walk.put(d.at, d.yaw)
	s.watch.safe = {"at": d.at, "yaw": d.yaw}
	r.at = int(d.roof)
	r._calm = 2.0
	r._fill()
	s.story.place_mates()


# --- SKIP AREA --------------------------------------------------------------------------------------------------------------------------

static var _busy := false

static func skip(s: Node) -> void:
	if _busy or not s.ready_ or s.story == null:
		return
	var story: D22Story = s.story
	var watch: D22Watch = s.watch
	var wake: D23Wake = s.get("wake")
	if wake and wake.running:
		wake.skip()
		return
	var film := _film(s)
	if film:
		if film.running:
			film.stop()
		return
	if story.roofs:
		if story.roofs.running and D24Scene.on():
			D24Scene.go(s.get_tree())
		return
	if story.ended or watch.sniper._down:
		return
	_busy = true
	if watch.shootout:       # the fight is over
		watch.shootout.drop()
		watch.blind = false
	if watch.arena:
		watch.arena.state = "lost"
		watch.arena.retry()
	var t := 0.0
	while (s.walk.busy or s.walk.flying or story.solo) and t < 40.0:     # (his move, his flight to its end)
		await s.get_tree().process_frame
		if not is_instance_valid(s) or not s.is_inside_tree():
			_busy = false
			return
		t += s.get_process_delta_time()
	_busy = false
	if story.ended or watch.sniper._down or s.walk.busy:
		return
	for g in watch.guards:
		if g.alive():
			g.reset()
	var open: Array[int] = s.guide.open()
	var what := str(D22Plan.GOALS[open[0]][3]) if not open.is_empty() else "door"
	print("[D28PalaceSteps] SKIP AREA: %s (d28_palace_steps.gd skip)" % what)
	match what:
		"friend":
			var h: Dictionary = story.held[open[0]]
			var at: Vector3 = h["at"]
			for k in 16:       # beside the chair
				var q := at + Vector3(1.4, 0, 0).rotated(Vector3.UP, TAU * k / 16.0)
				if watch.watch_free(D22Routes.level_of(at.y), q) and story.free_from(q, at + (q - at).normalized() * 0.7):
					at = q
					break
			s.walk.put(at, 0.0)
			story.free_one(open[0])
			story.place_mates()
			watch.sniper.say(D28Checkpoint._s("skip_free") % str(D22Plan.GOALS[open[0]][4]))
		"tower":
			s.walk.put(D22Climb.start(0) - Vector3(1.6, 0, 0), -PI / 2)
			story.place_mates()
			s.guide.reach(open[0])
		"sniper":
			_on_tower(s)
		"door":
			story._end()
		_:
			s.guide.reach(open[0])
	watch.safe = {"at": s.walk.at, "yaw": s.walk.yaw}

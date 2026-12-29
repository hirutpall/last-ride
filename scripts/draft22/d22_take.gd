class_name D22Take
extends Node3D
## Draft 22, step 4: take downs (F, red button): from behind, out of cover (a guard who comes round
## the corner or stands beyond a low thing is pulled in), and from above: he drops on a guard below
## a roof, balcony or gallery. `victim` is looked for a few times a second and marked on the screen
## (D22Marks). With the pistol the four close kills of D22Rush, by where he stands to the man. Numbers: [d22_takedown], [d22_player] reach, takedown_speed.

signal taken(guard: D22Sentry, how: String)

var watch: D22Watch
var walk: D22Walk
var victim: D22Sentry
var how := ""        # "behind", "cover", "drop", "power" (out of cover at whom he aims near)
var power := false   # earned with a shot in the head, until Arjun is free
var second: D22Sentry # the one beside him: Arjun takes him at the same time (D22Story)
var at_it := false

var _button: TouchButton
var _text: Label
var _sword := false
var _wait := 0.0
var _way_for: D22Sentry
var _way_at := 0
var _way_ok := false


static func _f(key: String) -> float:
	return float(Config.value("d22_takedown", key))


static func on() -> bool:
	return Config.has_value("d22_takedown", "enabled") and bool(Config.value("d22_takedown", "enabled"))


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	_button = walk._button(str(Config.value("d22_player", "takedown_text")), 170.0, Color(0.75, 0.16, 0.12), Vector2(-232, -462), press)
	_text = _button.find_children("*", "Label", true, false)[0]
	var m := D22Marks.new()
	m.take = self
	walk.ui.add_child(m)
	if D28Ring.on():
		var r := D28Ring.new()
		r.take = self
		add_child(r)


func _physics_process(delta: float) -> void:
	if walk == null or _button == null:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.06
	if power and not _alone():
		power = false
	_look()
	var tower := watch.sniper.offer() if watch.sniper else ""
	var sword := tower == "" and watch.katana != null and watch.katana.takes_over()     # Draft 28: the button is the katana's
	if sword != _sword:
		_sword = sword
		_button.recolour(Config.value("d28_katana", "button_colour") if sword else Color(0.75, 0.16, 0.12))
	if sword:
		victim = null
		second = null
		how = ""
		_text.text = D28Katana.s("text")
		_button.scale = Vector2.ONE
		_button.modulate.a = 1.0 if watch.katana.target else 0.6
		return
	if tower == "" and watch.pistol and how != "power":
		tower = watch.pistol.offer()
	var two := tower == "" and victim == null and watch.calls and watch.calls.pair_spot != Vector2.INF
	if two:
		tower = str(Config.value("d22_story", "chain_text"))
	_button.modulate.a = 1.0 if victim or tower != "" else 0.55 if power else 0.3
	_button.pivot_offset = _button.size / 2
	_button.scale = Vector2.ONE * (1.0 + 0.07 * sin(Time.get_ticks_msec() * 0.01) if how == "power" and tower == "" else 1.0)
	if tower == "" and power and (victim == null or how == "power"):
		_text.text = str(Config.value("d22_takedown", "power_text"))
		return
	_text.text = tower if tower != "" else str(Config.value("d22_story", "chain_text")) if second else str(Config.value("d22_takedown", "drop_text")) if how == "drop" else str(Config.value("d22_disarm", "text" if how == "disarm" else "text_hit")) if how in ["disarm", "fist"] and victim else str(Config.value("d22_player", "takedown_text"))


func _look() -> void:
	victim = null
	second = null
	how = ""
	if not on() or walk.busy or watch.blind and watch.arena or not (walk.body.is_on_floor() or walk.cover.on):
		return
	var least := INF
	for g in watch.guards:
		if not g.alive() or g.held or g.mode == D22Sentry.Mode.SEEN or g.lying():
			continue
		var to := g.position - walk.at
		var flat := Vector3(to.x, 0, to.z)
		var d := flat.length()
		if d > 6.0:
			continue
		var h := ""
		if g.mode == D22Sentry.Mode.SHOOT:  # in a shoot-out: whoever comes too close
			if absf(to.y) < 0.8 and d < D22Walk._p("reach") * 1.15 and _free(g):
				h = "cover"
		elif absf(to.y) < 0.8:
			if d < _f("behind_reach") and (g.ahead().dot(flat.normalized()) > 0.15 or g.doing() == "doze") and _free(g):
				h = "behind"
			elif walk.cover.on and d < _f("cover_reach") and _free(g):
				h = "cover"
			elif walk.cover.on and walk.cover.tall and d < _f("door_reach") and corner(g) != Vector3.INF:
				h = "cover"  # round the frame of the doorway beside which he stands
		elif to.y < -2.0 and to.y > -_f("drop_deep") and d < _f("drop_reach") and _way_down(g):
			h = "drop"
		var worth := d + (0.0 if h != "drop" else 2.0)
		if h != "" and worth < least:
			least = worth
			victim = g
			how = h
	if watch.pistol and watch.pistol.disarm and watch.pistol.bare() and how in ["", "cover"] and (victim == null or victim.mode == D22Sentry.Mode.SHOOT):
		var x := watch.pistol.disarm.target()
		if x:
			victim = x
			how = "disarm" if x.armed else "fist"
			return
	if power and walk.cover.on and (victim == null or watch.pistol.aiming):
		var g := _aimed()
		if g:
			victim = g
			how = "power"
			return
	if victim and watch.story:
		second = watch.story.partner(victim)


## Nobody helps him yet: Arjun, the first friend, is not free.
func _alone() -> bool:
	return watch.story == null or not watch.story.mates.any(func(m: D22Mate) -> bool: return m.who == 0)


## A shot in the head of a guard (D22Pistol.strike): one take down out of cover.
func earn() -> void:
	if power or not _alone() or not _gun() or not bool(Config.value("d22_takedown", "power")):
		return
	power = true
	AudioCues.play("fin_powerup", 1.2)
	watch.sniper.say(str(Config.value("d22_takedown", "power_hint")))
	print("[D22Take] gun take down earned (d22_take.gd earn; [d22_takedown] power)")


## The guard nearest to where he aims, when there is a way to him.
func _aimed() -> D22Sentry:
	var p := watch.pistol
	if p.lesson or watch.arena or p.shield and p.shield.guard:
		return null
	var a := walk.cam.position
	var d := -walk.cam.basis.z
	var best: D22Sentry = null
	var least := deg_to_rad(_f("power_degrees"))
	for g in watch.guards:
		if not g.alive() or g.held or not g.shown or g.rig == null or g is D22SniperMan or g.mode == D22Sentry.Mode.SEEN:
			continue
		if absf(g.position.y - walk.at.y) > 0.8 or g.position.distance_to(walk.at) > _f("power_far"):
			continue
		var c := D22Pistol.chest(g)
		var off := minf(d.angle_to(c - a), d.angle_to(D22Pistol.head(g) - a))
		if off < least and (watch.ray(a, c).is_empty() or watch.ray(a, D22Pistol.head(g)).is_empty()):
			least = off
			best = g
	if best == null:
		return null
	var now := Time.get_ticks_msec()
	if best != _way_for or now > _way_at:  # (finding a way costs time)
		_way_for = best
		_way_at = now + 400
		var w := watch.way(walk.level(), walk.at, best.level, best.position)
		_way_ok = not w.is_empty() and D22Routes.length(w) < _f("power_far") * 1.4 and (not D41Gap.on() or not watch.pistol.rush._path(best).is_empty()) or best.position.distance_to(walk.at) < 1.5
	return best if _way_ok else null


## Nothing but a low thing between the two.
func _free(g: D22Sentry) -> bool:
	return watch.ray(walk.at + Vector3.UP * 1.45, g.position + Vector3.UP * 1.45).is_empty()


## Room for his shoulders on the straight way.
func _wide(a: Vector3, b: Vector3) -> bool:
	var side := ((b - a) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * 0.24
	return watch.ray(a + side + Vector3.UP, b + side + Vector3.UP).is_empty() and watch.ray(a - side + Vector3.UP, b - side + Vector3.UP).is_empty()


## With his back to a wall: the place at its end from where he can grab him (INF: none).
func corner(g: D22Sentry) -> Vector3:
	var n := walk.cover.normal
	var up := Vector3.UP * 1.45
	var a := walk.at + n * 0.1
	for s: float in [1.0, -1.0]:
		for i in range(2, 9):
			var p := a + walk.cover.right() * s * i * 0.25
			if not watch.ray(a + up, p + up).is_empty() or not watch.ray(a + Vector3.UP * 0.5, p + Vector3.UP * 0.5).is_empty():
				break
			if p.distance_to(g.position) < 1.9 and _wide(p, g.position) and watch.ray(p + up, g.position + up).is_empty() and watch.ray(p + Vector3.UP * 0.5, g.position + Vector3.UP * 0.5).is_empty() and walk._floor(p, 0.4, 0.4) > -INF:
				return p
	return Vector3.INF


## Over the edge and down on him without touching anything.
func _way_down(g: D22Sentry) -> bool:
	var a := walk.at
	var edge := _edge(g)
	var last := a + Vector3.UP * 1.0
	for i in range(1, 8):
		var p := _arc(a, edge, g.position, i / 7.0) + Vector3.UP * 1.0
		if not watch.ray(last, p).is_empty():
			return false
		last = p
	return true


func _edge(g: D22Sentry) -> Vector3:
	var to := g.position - walk.at
	return walk.at + Vector3(to.x, 0, to.z) * 0.75 + Vector3.UP * 0.9


static func _arc(a: Vector3, mid: Vector3, b: Vector3, k: float) -> Vector3:
	return a.lerp(mid, k).lerp(mid.lerp(b, k), k)


# --- doing it ----------------------------------------------------------------------------------------------------------

func press() -> void:
	if walk.ui == null or not walk.ui.visible:
		return
	if watch.sniper and watch.sniper.press():
		return
	if watch.katana and watch.katana.takes_over():
		watch.katana.slash()
		return
	_look()
	if how != "power" and watch.pistol and watch.pistol.press():
		return
	_look()
	if victim == null:
		if watch.calls:  # two together, a few steps away
			watch.calls.kill_both()
		return
	var g := victim
	var h := how
	var other := second
	if h in ["disarm", "fist"]:
		victim = null
		second = null
		how = ""
		watch.pistol.disarm.go(g)
		return
	_do(g, h, other)


## The button over two guards (D22Calls): he runs to the one, a friend to the other, both at the same moment.
func both(g: D22Sentry, other: D22Sentry) -> void:
	_look()
	_do(g, how if victim == g and how in ["behind", "cover"] else "pair", other)


func _do(g: D22Sentry, h: String, other: D22Sentry) -> void:
	victim = null
	second = null
	at_it = true
	if watch.first:
		for id: String in [{"cover": "pull", "pair": ""}.get(h, h), "chain" if other else ""]:
			if id != "":
				watch.first.done(id)
	walk.busy = true
	walk.running = false
	g.held = true
	if g.rig == null:
		g.make()
	g.show_him(true)
	walk.rig.anim.speed_scale = 1.0
	g.rig.anim.speed_scale = 1.0
	if other:
		watch.story.go_now = h != "pair"
		watch.story.chain(other, h == "drop")
	if h == "pair":
		print("[D22Take] with a friend: %s and %s, %.1f m (d22_take.gd both; [d22_calls] pair_far)" % [g.name, other.name, g.position.distance_to(walk.at)])
		await _run_up(g)
		watch.story.go_now = true
		if watch.sniper and watch.sniper._down:
			watch.pistol.rush.dashing = false
			g.held = false
			at_it = false
			return
	elif h in ["cover", "behind"] and walk.cover.on and walk.cover.tall and not (_free(g) and _wide(walk.at, g.position)):
		var p := corner(g)
		if p != Vector3.INF:
			walk.cover.leave()
			walk._face((p - walk.at).normalized())
			walk.rig.play("rush/rush" if _gun() else "hg/run", 1.2)
			await walk._glide(p, clampf(walk.at.distance_to(p) / 7.0, 0.06, 0.3), 0.0)
	if h == "power":
		power = false
		print("[D22Take] out of cover to %s, %.1f m (d22_take.gd press; [d22_takedown] power_*)" % [g.name, g.position.distance_to(walk.at)])
		await watch.pistol.rush.dash(g)
		if not is_instance_valid(g) or g.alive():  # (he could not get there)
			power = true
			if is_instance_valid(g):
				g.held = false
			at_it = false
			if not watch.sniper._down:
				walk._after()
			return
	var gun := {}
	if h != "drop" and h != "power" and _gun():
		gun = watch.pistol.rush.choose(g)
	if not gun.is_empty():  # one of the four close kills; kept pressed: the human shield
		await _step_to(g)
		if watch.pistol.shield and watch.pistol.shield.wanted():
			gun = {}
	if h == "power":
		pass
	elif h == "drop":
		await _drop(g)
	elif not gun.is_empty():
		await watch.pistol.rush.take(g, gun)
		watch.hear(g.position, _f("gun_heard"))
	else:
		await _choke(g, h == "cover")
	if g.alive():
		g.put_down()
		g.rig.play("hg/asleep")
	var first_gun := watch.pistol != null and not watch.pistol.has and not D22Pistol.in_library()
	if first_gun:  # his first take down: this man's gun is his now
		g.arm(false)
	elif watch.pistol:
		watch.pistol.leave_ammo(g)
	at_it = false
	watch.pistol.rush.dashing = false
	taken.emit(g, h)
	if watch.sniper and watch.sniper._down:  # (shot down with him in his arm)
		return
	D41Gap.rescue(walk)
	walk._after()
	if first_gun and watch.arena == null:
		print("[D22Take] the first take down: he has the pistol (d22_take.gd press; [d22_pistol] in_library)")
		watch.pistol.take()


## With the pistol the close kills of the gun taunt (D22Rush.take).
func _gun() -> bool:
	return watch.pistol != null and watch.pistol.has and not watch.pistol.thrown and watch.pistol.rush != null and Config.has_value("d22_takedown", "gun") and bool(Config.value("d22_takedown", "gun"))


## To a man some steps away, round corners and through doors. The others do not notice it.
func _run_up(g: D22Sentry) -> void:
	var p := watch.pistol
	p._unlock()
	D22Reload.of(walk.rig).stop()
	var way := watch.way(walk.level(), walk.at, g.level, g.position)
	way.append([g.level, g.position])
	walk.cover.leave()
	if walk.at.distance_to(g.position) > 1.8:
		D22Rush.give(walk.rig)
		p.rush._yaw = walk.yaw
		p.rush.solo = true
		p.rush.dashing = true
		if not (D41Gap.on() and (way.size() < 2 or (way[-2][1] as Vector3).distance_to(g.position) > 1.6) and await D41Gap.over(walk, g, 1.2)):      # Draft 41: the way ends on this roof
			await p.rush._go(way, 1.6)
		p.rush.solo = false


## The first quick step; so long the button must be kept pressed for the human shield.
func _step_to(g: D22Sentry) -> void:
	var p := watch.pistol
	p._unlock()
	if p.aiming:
		p._stop()
	D22Reload.of(walk.rig).stop()
	walk.cover.leave()
	var to := (g.position - walk.at) * Vector3(1, 0, 1)
	var secs := _f("gun_tap")
	D22Rush.give(walk.rig)
	walk._face(to.normalized())
	walk.rig.play("rush/rush", 1.0, 0.08)
	AudioCues.play("dash_whoosh", 1.2)
	var tw := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var spot := walk.at + to.normalized() * maxf(to.length() - 1.2, 0.0)
	tw.tween_property(walk, "at", spot, secs)
	tw.tween_property(walk.rig, "position", spot, secs)
	await get_tree().create_timer(secs).timeout


## Behind him, an arm round his neck. Out of cover he pulls him in to himself first.
func _choke(g: D22Sentry, pull: bool) -> void:
	var stay := walk.at
	walk.cover.leave()
	var way := g.ahead()
	if pull:
		way = (stay - g.position)
		way.y = 0.0
		way = way.normalized()
	D22Doings.hold(g.rig, "")
	if not pull and not watch.ray(g.position + Vector3.UP, g.position - way * 0.75 + Vector3.UP).is_empty():
		way = -way  # (a wall behind him: from the other side)
	var spot := g.position - way * 0.4
	if pull:
		way = -way  # (he is turned round while he is pulled)
		spot = stay
	walk._face(way)
	var tw := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(walk, "at", spot, 0.14)
	tw.tween_property(walk.rig, "position", spot, 0.14)
	tw.tween_method(func(k: float) -> void: g.rotation.y = lerp_angle(g.rotation.y, atan2(-way.x, -way.z), k), 0.2, 1.0, 0.14)
	if pull:
		tw.tween_property(g, "position", spot + way * 0.4, 0.17)
	AudioCues.play("dash_whoosh", 1.2)
	var fast := D22Walk._p("takedown_speed")
	walk.rig.play("hg/choke", fast, 0.0)
	g.rig.play("hg/choked", fast, 0.0)
	await get_tree().create_timer(0.14).timeout
	AudioCues.play("fin_grab")
	await get_tree().create_timer(0.5 / fast).timeout
	AudioCues.play("grab_grunt", 0.75)
	if watch.pistol and watch.pistol.shield and watch.pistol.shield.wanted():
		await watch.pistol.shield.hold(g)
		if watch.sniper and watch.sniper._down:
			return
		if g.has_meta("d22_shot"):  # the others hit him
			g.remove_meta("d22_shot")
			g.rig.play("hg/choked", 2.2, 1.05)
			await get_tree().create_timer(0.6).timeout
			return
		walk.rig.anim.speed_scale = 1.0
		g.rig.anim.speed_scale = 1.0
		walk.rig.play("hg/choke", fast, 1.1)
		g.rig.play("hg/choked", fast, 1.1)
	await get_tree().create_timer(1.35 / fast).timeout
	AudioCues.play("knockdown", 0.6)
	watch.hear(g.position, _f("heard"))
	await get_tree().create_timer(0.5 / fast).timeout


func _drop(g: D22Sentry) -> void:
	var a := walk.at
	var mid := _edge(g)
	var to := g.position
	var way := Vector3(to.x - a.x, 0, to.z - a.z)
	way = way.normalized() if way.length() > 0.1 else walk.facing
	walk.cover.leave()
	walk._face(way)
	var t := 0.34 + (a.y - to.y) * 0.05
	walk.rig.play("pk/leap", 0.8 / t, 0.1)
	AudioCues.play("dash_whoosh", 0.85)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float) -> void:
		walk.at = _arc(a, mid, to + Vector3.UP * 0.7, k * k * 0.6 + k * 0.4)
		walk.rig.position = walk.at, 0.0, 1.0, t)
	await tw.finished
	g.rotation.y = atan2(-way.x, -way.z)
	D22Doings.hold(g.rig, "")
	AudioCues.play("knockdown", 0.75)
	AudioCues.play("pk_land", 0.8)
	walk.jolt(_f("jolt"), 3.0)
	g.rig.play("hg/choked", 2.2, 0.72)  # from where his knees give way
	walk.rig.play("hg/choke", 1.25, 0.72)
	watch.hear(to, _f("heard"))
	var down := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	down.tween_method(func(p: Vector3) -> void:
		walk.at = p
		walk.rig.position = p, walk.at, to - way * 0.35, 0.12)
	await down.finished
	await get_tree().create_timer(0.6).timeout


func _unhandled_key_input(event: InputEvent) -> void:
	if walk and walk.keyboard and event.is_action_pressed("attack", false, true):
		press()

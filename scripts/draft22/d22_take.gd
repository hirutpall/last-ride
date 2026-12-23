class_name D22Take
extends Node3D
## Draft 22, step 4: take downs (F, red button): from behind, out of cover (a guard who comes round
## the corner or stands beyond a low thing is pulled in), and from above: he drops on a guard below
## a roof, balcony or gallery. `victim` is looked for a few times a second and marked on the screen
## (D22Marks). Numbers: [d22_takedown], [d22_player] reach, takedown_speed.

signal taken(guard: D22Sentry, how: String)

var watch: D22Watch
var walk: D22Walk
var victim: D22Sentry
var how := ""        # "behind", "cover", "drop"
var second: D22Sentry # the one beside him: Arjun takes him at the same time (D22Story)
var at_it := false

var _button: TouchButton
var _text: Label
var _wait := 0.0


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


func _physics_process(delta: float) -> void:
	if walk == null or _button == null:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.06
	_look()
	var tower := watch.sniper.offer() if watch.sniper else ""
	if tower == "" and watch.pistol:
		tower = watch.pistol.offer()
	_button.modulate.a = 1.0 if victim or tower != "" else 0.3
	_text.text = tower if tower != "" else str(Config.value("d22_story", "chain_text")) if second else str(Config.value("d22_takedown", "drop_text")) if how == "drop" else str(Config.value("d22_player", "takedown_text"))


func _look() -> void:
	victim = null
	second = null
	how = ""
	if not on() or walk.busy or watch.blind and watch.arena or not (walk.body.is_on_floor() or walk.cover.on):
		return
	var least := INF
	for g in watch.guards:
		if not g.alive() or g.held or g.mode == D22Sentry.Mode.SEEN:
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
			if d < D22Walk._p("reach") and (g.ahead().dot(flat.normalized()) > 0.15 or g.doing() == "doze") and _free(g):
				h = "behind"
			elif walk.cover.on and d < _f("cover_reach") and _free(g):
				h = "cover"
		elif to.y < -2.0 and to.y > -_f("drop_deep") and d < _f("drop_reach") and _way_down(g):
			h = "drop"
		var worth := d + (0.0 if h != "drop" else 2.0)
		if h != "" and worth < least:
			least = worth
			victim = g
			how = h
	if victim and watch.story:
		second = watch.story.partner(victim)


## Nothing but a low thing between the two.
func _free(g: D22Sentry) -> bool:
	return watch.ray(walk.at + Vector3.UP * 1.45, g.position + Vector3.UP * 1.45).is_empty()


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
	if watch.pistol and watch.pistol.press():
		return
	_look()
	if victim == null:
		return
	var g := victim
	var h := how
	var other := second
	victim = null
	second = null
	at_it = true
	walk.busy = true
	walk.running = false
	g.held = true
	if g.rig == null:
		g.make()
	g.show_him(true)
	walk.rig.anim.speed_scale = 1.0
	g.rig.anim.speed_scale = 1.0
	if other:
		watch.story.chain(other, h == "drop")
	if h == "drop":
		await _drop(g)
	else:
		await _choke(g, h == "cover")
	g.put_down()
	g.rig.play("hg/asleep")
	if watch.pistol:
		watch.pistol.leave_ammo(g)
	at_it = false
	taken.emit(g, h)
	if watch.sniper and watch.sniper._down:  # (shot down with him in his arm)
		return
	walk._after()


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

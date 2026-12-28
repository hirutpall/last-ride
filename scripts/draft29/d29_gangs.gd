class_name D29Gangs
extends Node3D
## Draft 31: metors who hang about in groups at the roadside, all over Gauhati: their bikes stand in a row, they smoke, talk and throw their
## rubbish on the road. Who comes close is asked what he wants; if he does nothing they start a fight (D29Brawl, with the call for friends).
##   _settle       a new group, out of sight, where a vehicle could park (D29Drive.places_)
##   _step         hang -> warn (they come up to him) -> fight;  chant -> calm (8 of 10 times) or fight;  calm: only a PUSH begins one
##   exclaim       Player 1 calls something out;  the round button (key Y): the chant before a group, the shout after metors who race past
##                 (D29Metors.mock: they stop, run back and fight)
## The men are D29Metors.Metor in the state GANG (`gang` = theirs). Numbers and texts: [d31_gangs] in data/draft4.cfg.

class Gang extends RefCounted:
	var men: Array = []        # D29Metors.Metor
	var at := Vector3.ZERO     # the middle of them
	var mood := "hang"         # hang, warn, chant, calm, start
	var t := 0.0
	var left := 0.0            # warn: seconds until they start
	var rest := 0.0            # hang: so long they leave him alone
	var second := false
	var place := -1
	var litter: MultiMeshInstance3D
	var many := 0
	var fly: Array = []        # [number, from, to, seconds gone]

const PIECES := 22

var metors: D29Metors
var walk: D22Walk
var gangs: Array[Gang] = []
var button: TouchButton
var ui: CanvasLayer
var word: Label3D
var said := -1.0
var chance := -1.0             # tests: 0 / 1 = the chant never / always works
var counts := {"groups": 0, "warned": 0, "chants": 0, "calmed": 0, "refused": 0, "fights": 0, "shouts": 0, "litter": 0}   # tests
var _rng := RandomNumberGenerator.new()
var _wait := 2.0
var _shows := ""               # "", "chant", "shout"
var _look := 0
static var _paper: Mesh


static func n_(key: String) -> float:
	return float(Config.value("d31_gangs", key))


static func s_(key: String) -> String:
	return str(Config.value("d31_gangs", key))


static func pair(key: String) -> float:
	return float((Config.value("d31_gangs", key) as Array)[0 if D19Detail.low() else 1])


static func on() -> bool:
	return Config.has_value("d31_gangs", "enabled") and bool(Config.value("d31_gangs", "enabled"))


func begin(m: D29Metors) -> void:
	name = "Gangs"
	metors = m
	walk = m.walk
	_rng.randomize()
	word = m.people.word()
	word.reparent(self, false)
	word.pixel_size = 0.0034
	ui = CanvasLayer.new()
	ui.layer = 39
	add_child(ui)
	button = TouchButton.new()
	button.setup(s_("chant_button"), n_("button_size"), Config.value("d31_gangs", "button_colour"))
	for side: String in ["left", "right", "top", "bottom"]:
		button.set("anchor_" + side, 1.0)
	var at_: Vector2 = Config.value("d31_gangs", "button_at")
	button.offset_left = at_.x
	button.offset_top = at_.y
	button.offset_right = at_.x + n_("button_size")
	button.offset_bottom = at_.y + n_("button_size")
	var l := button.find_children("*", "Label", true, false)[0] as Label
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", int(n_("button_font")))
	button.pressed.connect(press)
	button.visible = false
	ui.add_child(button)


## Can Player 1 speak and fight just now?
func _free() -> bool:
	var w := metors.watch
	return metors.brawl == null and w.arena == null and walk.ui != null and not walk.filmed and not walk.flying and not w.sniper._down and not (w.jet and w.jet.on())


func _physics_process(delta: float) -> void:
	if metors == null or walk == null or walk.ui == null:
		return
	if said >= 0.0:
		said += delta
		D19Street.show_word(word, metors.him() + Vector3.UP * (0.45 if metors.garage.driving else 0.0), said, n_("say_seconds"))
		if said > n_("say_seconds"):
			said = -1.0
	_look += 1
	if _look % 5 == 0:
		_offer_button()
	for g: Gang in gangs.duplicate():
		_papers(g, delta)
		if metors.brawl == null:
			_step(g, delta)
	if metors.brawl or metors.quiet:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = n_("wait")
		for g: Gang in gangs.duplicate():
			if g.at.distance_to(metors.him()) > n_("gone") and (g.at.distance_to(metors.him()) > n_("gone") * 2.0 or not metors._seen(g.at)):
				_away(g)
		if gangs.size() < int(pair("most")):
			_settle()


# --- they come and go -----------------------------------------------------------------------------------------------------------------------

func _settle() -> void:
	var places: Array = metors.garage.places_
	var p := metors.him()
	var near := []
	for i in places.size():
		var d := (places[i][0] as Vector3).distance_squared_to(p)
		if d > n_("from_min") * n_("from_min") and d < n_("from_max") * n_("from_max"):
			near.append(i)
	near.shuffle()
	for i: int in near.slice(0, 12):
		if _good(i, places[i][0]) and not metors._seen(places[i][0]):
			settle_at(i)
			return


func _good(i: int, rim: Vector3) -> bool:
	var g := metors.garage
	var spots: Dictionary = metors.city.places.spots
	for n: String in Config.value("d31_gangs", "not_at"):
		if spots.has(n) and (spots[n] as Vector3).distance_to(rim) < n_("not_near"):
			return false
	if float(g.places_[i][3]) < n_("road") or g._stands.has(i) or not metors._may_fight(rim) or g._walked(i):
		return false
	if gangs.any(func(o: Gang) -> bool: return o.at.distance_to(rim) < n_("apart")):
		return false
	if g.cars.any(func(c: D24Car) -> bool: return c.position.distance_to(rim) < 5.0 + (c.spec["size"] as Vector3).z / 2) or g.town.any(func(c: D24Car) -> bool: return c.position.distance_to(rim) < 6.0):
		return false
	var to: Vector3 = g.places_[i][2]
	var way := to.cross(Vector3.UP)
	for k: float in [-2.4, -1.5, 0.4, 1.4, 2.4, 3.4]:
		if not walk._fits(rim + to * 0.8 + way * k + Vector3.UP * 0.1):
			return false
	return true


## A group at the parking place `i`: the men at one end, the bikes beside them, noses to the footpath.
func settle_at(i: int) -> Gang:
	var rim: Vector3 = metors.garage.places_[i][0]
	var to: Vector3 = metors.garage.places_[i][2]
	var way := to.cross(Vector3.UP)
	var g := Gang.new()
	g.place = i
	g.at = rim + to * 0.8 - way * 1.8
	g.at.y = metors._ground(g.at)
	var n := int(pair("men"))
	for k in n:
		var m := metors._make(0, 0.0)
		m.state = D29Metors.S.GANG
		m.gang = g
		m.v = 0.0
		m.hum.stop()
		var q := rim + to * 0.95 + way * (0.35 + k * 0.95)
		q.y = metors._ground(q) + 0.02
		var nose := (-to * 0.85 + way * 0.5).normalized()
		m.car.position = q
		m.car.rotation = Vector3(0, atan2(-nose.x, -nose.z), 0)
		m.car.speed = 0.0
		m.car._view.transform = Transform3D()
		metors._off(m)
		var a := TAU * k / n + 0.5
		m.home = g.at + Vector3(sin(a), 0, cos(a)) * (0.62 if n < 4 else 0.74)
		m.home.y = metors._ground(m.home)
		m.stand.position = m.home
		m.rig.transform = Transform3D()
		m.does = ["smoke", "litter", "smoke", "talk"][k % 4]
		m.rig.add_to_group(D28People.GROUP)      # (Player 1 does not walk through him)
		_look_to(m, g.at, 1.0)
		_idle(m)
		m.next = _rng.randf_range(1.5, 5.0)
		g.men.append(m)
	metors.garage._stands[i] = g.men[0].car
	g.litter = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _paper_mesh()
	mm.instance_count = PIECES
	mm.visible_instance_count = 0
	g.litter.multimesh = mm
	g.litter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.litter.visibility_range_end = 40.0
	g.litter.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 4, 10))
	add_child(g.litter)
	g.litter.position = g.at
	for k in 7:      # (they have been here for a while)
		_drop(g, Vector3.INF)
	gangs.append(g)
	counts.groups += 1
	return g


func _away(g: Gang) -> void:
	gangs.erase(g)
	if metors.garage._stands.get(g.place) == g.men[0].car:
		metors.garage._stands.erase(g.place)
	for m: D29Metors.Metor in g.men:
		if m in metors.them:
			metors._remove(m)
	g.litter.queue_free()


## The fight has begun with some of them: the group is no more (D29Metors.brawl_with).
func fought(g: Gang) -> void:
	if g not in gangs:
		return
	gangs.erase(g)
	metors.garage._stands.erase(g.place)
	metors.left_behind.append([g.litter])
	counts.fights += 1
	for m: D29Metors.Metor in g.men:
		m.gang = null


# --- what they do ------------------------------------------------------------------------------------------------------------------------------

func _look_to(m: D29Metors.Metor, p: Vector3, k: float) -> void:
	var d := (p - m.stand.position) * Vector3(1, 0, 1)
	if d.length() > 0.05:
		m.stand.rotation.y = lerp_angle(m.stand.rotation.y, atan2(-d.x, -d.z), k)


func _play(m: D29Metors.Metor, clip: String, speed := 1.0) -> void:
	if m.rig.current() != clip:
		m.rig.play(clip, speed)


func _idle(m: D29Metors.Metor) -> void:
	var clip := "do/smoke" if m.does == "smoke" else "do/talk"
	if m.rig.current() == clip:
		return
	m.rig.play(clip, _rng.randf_range(0.9, 1.1))
	m.rig.anim.seek(_rng.randf() * 3.0, true)
	D22Doings.hold(m.rig, "smoke" if m.does == "smoke" else "")


func _step(g: Gang, delta: float) -> void:
	g.t += delta
	g.rest = maxf(g.rest - delta, 0.0)
	var men := g.men.filter(func(m: D29Metors.Metor) -> bool: return m.state == D29Metors.S.GANG)
	_run_over(g, men)
	if men.is_empty():
		if g.men.all(func(m: D29Metors.Metor) -> bool: return m not in metors.them):
			_away(g)
		return
	var p := walk.at
	var flat := Vector2(p.x - g.at.x, p.z - g.at.z).length()
	var here := _free() and metors.garage.driving == null and absf(p.y - g.at.y) < 1.6
	match g.mood:
		"hang", "calm":
			for m: D29Metors.Metor in men:
				_hang(g, m, delta)
			if g.mood == "hang" and g.rest <= 0.0 and here and flat < n_("near") and metors._may_fight(p) and walk._ray(g.at + Vector3.UP * 1.4, p + Vector3.UP * 1.4).is_empty():
				_mood(g, "warn")
				g.left = n_("patience")
				g.second = false
				counts.warned += 1
				metors._say(_nearest(men), "ask", "d31_gangs")
				AudioCues.play("driver_yell", _rng.randf_range(0.95, 1.1))
				_hint("gang_hint")
		"warn":
			if not here or flat > n_("lose"):
				_mood(g, "hang")
				g.rest = n_("rest")
				metors._say(_nearest(men), "jeer", "d31_gangs")
				return
			_close_in(men, delta)
			g.left -= delta
			if not g.second and g.left < n_("patience") * 0.5:
				g.second = true
				metors._say(men[_rng.randi() % men.size()], "threat", "d31_gangs")
			if g.left <= 0.0:
				_start(g, men)
		"chant":
			_close_in(men, delta)
		"start":
			_close_in(men, delta)
			if not here or flat > n_("lose") * 1.6:
				_mood(g, "hang")
				g.rest = n_("rest")
			elif g.t > 0.6:
				_start(g, men)


func _mood(g: Gang, mood: String) -> void:
	g.mood = mood
	g.t = 0.0


func _nearest(men: Array) -> D29Metors.Metor:
	var best: D29Metors.Metor = men[0]
	for m: D29Metors.Metor in men:
		if m.stand.position.distance_squared_to(walk.at) < best.stand.position.distance_squared_to(walk.at):
			best = m
	return best


## At his place: smokes, talks, throws something away.
func _hang(g: Gang, m: D29Metors.Metor, delta: float) -> void:
	if m.stand.position.distance_to(m.home) > 0.3:
		if m.t < 14.0:
			D22Doings.hold(m.rig, "")
			metors._afoot(m, m.home, 1.4, 0.28, delta)
			return
		m.home = m.stand.position      # (something stands in his way: he stays here)
	m.t = 0.0
	if m.rig.current() in ["do/toss", "do/chant"] and m.next > 0.0:
		m.next -= delta
		return
	_look_to(m, g.at, 1.0 - exp(-5.0 * delta))
	_idle(m)
	m.next -= delta
	if m.next <= 0.0:
		m.next = _rng.randf_range(n_("litter_min"), n_("litter_max")) * (1.0 if m.does == "litter" else 2.5)
		if g.at.distance_to(metors.him()) < 45.0:
			_toss(g, m)


func _toss(g: Gang, m: D29Metors.Metor) -> void:
	var again := m.next
	D22Doings.hold(m.rig, "")
	m.rig.play("do/toss", 1.0)
	m.next = 1.0
	await get_tree().create_timer(0.55, false).timeout
	if g in gangs and m.state == D29Metors.S.GANG and is_instance_valid(m.stand):
		_drop(g, m.stand.position + Vector3.UP * 1.25 - m.stand.basis.z * 0.45)
		await get_tree().create_timer(0.5, false).timeout
	if m.state == D29Metors.S.GANG:
		m.next = again


## They come up to Player 1, in a half circle.
func _close_in(men: Array, delta: float) -> void:
	var n := men.size()
	for k in n:
		var m: D29Metors.Metor = men[k]
		if m.rig.current() == "do/chant" and m.next > 0.0:
			m.next -= delta
			_look_to(m, walk.at, 1.0 - exp(-7.0 * delta))
			continue
		D22Doings.hold(m.rig, "")
		var g: Gang = m.gang
		var from := ((g.at - walk.at) * Vector3(1, 0, 1)).normalized()
		var goal := walk.at + from.rotated(Vector3.UP, (k - (n - 1) / 2.0) * 0.72) * n_("ring")
		m.t = 0.0
		if (m.stand.position - goal).length() < 0.35 or m.stand.position.distance_to(walk.at) < n_("ring") * 0.85 or metors._afoot(m, goal, n_("comes"), 0.3, delta):
			_look_to(m, walk.at, 1.0 - exp(-7.0 * delta))
			_play(m, "do/talk" if k == 0 else "fight_idle" if m.gang.mood == "start" else "idle")


func _start(g: Gang, men: Array) -> void:
	if walk.busy or not walk.body.is_on_floor() or not _free():
		return
	var m := _nearest(men)
	if m.stand.position.distance_to(walk.at) > n_("reach"):
		return
	metors.brawl_with(m)


## Player 1 drives into them: who is hit falls, and all are after him.
func _run_over(g: Gang, men: Array) -> void:
	var c := metors.garage.driving
	if c == null or metors.garage.passenger or absf(c.speed) < 2.5 or c.position.distance_to(g.at) > 9.0:
		return
	var size: Vector3 = c.spec["size"]
	var hit := false
	for m: D29Metors.Metor in men:
		var l := c.to_local(m.stand.position)
		if absf(l.x) > size.x / 2 + 0.3 or absf(l.z) > size.z / 2 + 0.4 or absf(l.y) > 1.5:
			continue
		hit = true
		var v := -c.basis.z * c.speed
		D22Doings.hold(m.rig, "")
		if D19Ragdoll.fall(m.rig, m.stand, v.limit_length(metors.n_("fly")) + Vector3.UP * metors.n_("fly_up"), 0.0, m.stand.position.y, 1.2):
			m.rig.ragdoll.gets_up = true
		else:
			m.rig.play("knockdown", 1.3)
		AudioCues.play("npc_hit", 1.0)
		m.angry = true
		metors._go(m, D29Metors.S.LIE)
	if hit:
		for m: D29Metors.Metor in men:
			if m.state == D29Metors.S.GANG:
				D22Doings.hold(m.rig, "")
				metors._go(m, D29Metors.S.ANGRY)
			m.far = n_("mock_far") * 1.6
			m.patience = 30.0
		metors._say(_nearest(men), "words_angry")


# --- PUSH, chant, shout ---------------------------------------------------------------------------------------------------------------------------

## PUSH on the blue button (D29Metors.offer), before the group is angry, too; the only way to fight one that is calm.
func offer() -> Dictionary:
	for g in gangs:
		if g.mood in ["chant", "start"] or g.at.distance_to(walk.at) > 7.0 or not metors._may_fight(walk.at):
			continue
		for m: D29Metors.Metor in g.men:
			if m.state == D29Metors.S.GANG and m.stand.position.distance_to(walk.at) < n_("push_near") and (walk.facing as Vector3).dot(((m.stand.position - walk.at) * Vector3(1, 0, 1)).normalized()) > 0.2:
				return {"kind": "do", "text": str(Config.value("d29_metors", "text_push")), "do": push.bind(g, m)}
	return {}


func push(g: Gang, m: D29Metors.Metor) -> void:
	var to := ((m.stand.position - walk.at) * Vector3(1, 0, 1)).normalized()
	walk._face(to)
	walk.rig.play(str(Config.value("d29_metors", "push_clip")), 1.5)
	AudioCues.play("hit_cloth", 0.9)
	await get_tree().create_timer(0.16, false).timeout
	if g not in gangs or m.state != D29Metors.S.GANG:
		return
	D22Doings.hold(m.rig, "")
	m.rig.play("hit_heavy")
	AudioCues.play("driver_yell", 1.1)
	metors._say(m, "words_angry")
	_mood(g, "start")
	await get_tree().create_timer(0.3, false).timeout


func _offer_button() -> void:
	var what := ""
	if _free() and said < 0.0:
		if gangs.any(func(g: Gang) -> bool: return g.mood == "warn"):
			what = "chant"
		elif not metors.racing_by(n_("shout_before"), n_("shout_after")).is_empty():
			what = "shout"
			_hint("shout_hint")
	if what == _shows:
		return
	_shows = what
	button.visible = what != ""
	if what != "":
		(button.find_children("*", "Label", true, false)[0] as Label).text = s_(what + "_button")
	else:
		button.let_go()


func _hint(key: String) -> void:
	if bool(D29Save.value(key, false)):
		return
	D29Save.put({key: true})
	metors.watch.sniper.say(s_(key))


func _unhandled_key_input(event: InputEvent) -> void:
	if walk and walk.keyboard and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_Y and _shows != "":
		press()


func press() -> void:
	match _shows:
		"chant":
			for g in gangs:
				if g.mood == "warn":
					_chant(g)
					return
		"shout":
			_shout()


## The words over Player 1's head; on foot he raises his arm.
func exclaim(text: String, clip: String) -> void:
	word.text = text
	word.pixel_size = 0.0034 if text.length() < 20 else 0.0022      # (long words fit on the screen)
	said = 0.0
	_offer_button()
	AudioCues.play("driver_yell", 1.2)
	if metors.garage.driving or walk.busy or not walk.body.is_on_floor() or walk.gun and walk.gun.aiming:
		return
	walk.busy = true
	walk.cover.leave()
	walk.rig.anim.speed_scale = 1.0
	walk.rig.play(clip, 1.15)
	await get_tree().create_timer(0.95, false).timeout
	if metors.brawl == null and not metors.watch.sniper._down:
		walk.rig.play("idle")
		walk._after()


func _chant(g: Gang) -> void:
	counts.chants += 1
	_mood(g, "chant")
	walk._face(((g.at - walk.at) * Vector3(1, 0, 1)).normalized())
	exclaim(s_("chant"), "do/chant")
	await get_tree().create_timer(1.1, false).timeout
	if g not in gangs or g.mood != "chant":
		return
	var men := g.men.filter(func(m: D29Metors.Metor) -> bool: return m.state == D29Metors.S.GANG)
	if men.is_empty():
		return
	if _rng.randf() < (n_("chant_works") if chance < 0.0 else chance):
		counts.calmed += 1
		for m: D29Metors.Metor in men:
			m.word.text = s_("chant")
			m.said = 0.0
			m.rig.play("do/chant", _rng.randf_range(0.95, 1.15))
			m.next = 1.9
			AudioCues.play("driver_yell", _rng.randf_range(0.85, 1.15))
			await get_tree().create_timer(_rng.randf_range(0.08, 0.22), false).timeout
		await get_tree().create_timer(1.8, false).timeout
		if g in gangs and g.mood == "chant":
			_mood(g, "calm")
			metors._say(_nearest(men), "good", "d31_gangs")
	else:
		counts.refused += 1
		metors._say(_nearest(men), "refuse", "d31_gangs")
		_mood(g, "start")


func _shout() -> void:
	counts.shouts += 1
	exclaim(s_("shout"), "do/chant")
	var them := metors.racing_by(n_("shout_before") + 12.0, n_("shout_after") + 12.0)
	await get_tree().create_timer(0.35, false).timeout
	metors.mock(them)


# --- rubbish -------------------------------------------------------------------------------------------------------------------------------------------

## A piece from `from` (city) to the ground near them; Vector3.INF: it lies there already.
func _drop(g: Gang, from: Vector3) -> void:
	var i := g.many % PIECES
	g.many += 1
	var mm := g.litter.multimesh
	mm.visible_instance_count = mini(g.many, PIECES)
	var colours: Array = Config.value("d31_gangs", "litter_colours")
	mm.set_instance_color(i, colours[_rng.randi() % colours.size()])
	var to := Vector3(_rng.randf_range(-1.5, 1.5), 0.012, _rng.randf_range(-1.5, 1.5))
	to.y += metors._ground(g.at + to) - g.at.y
	if from == Vector3.INF:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), to))
		return
	counts.litter += 1
	g.fly = g.fly.filter(func(e: Array) -> bool: return e[0] != i)
	g.fly.append([i, from - g.at, to, 0.0])


func _papers(g: Gang, delta: float) -> void:
	for e: Array in g.fly.duplicate():
		e[3] = float(e[3]) + delta
		var k := minf(float(e[3]) / 0.6, 1.0)
		var p := (e[1] as Vector3).lerp(e[2], k)
		p.y = lerpf((e[1] as Vector3).y, (e[2] as Vector3).y, k * k)
		g.litter.multimesh.set_instance_transform(e[0], Transform3D(Basis(Vector3.UP, k * 5.0) * Basis(Vector3.RIGHT, (1.0 - k) * 7.0), p))
		if k >= 1.0:
			g.fly.erase(e)


## A crumpled paper packet (no brand, no words).
static func _paper_mesh() -> Mesh:
	if _paper == null:
		var b := BoxMesh.new()
		b.size = Vector3(0.11, 0.022, 0.075)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.85
		b.material = m
		_paper = b
	return _paper

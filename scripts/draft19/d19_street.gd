class_name D19Street
extends Node3D
## Draft 19 M8: people in the street ([d19_street] in data/draft4.cfg), added by
## main.gd _add_street. The same few people are used again and again: who is far
## behind the player's auto comes back far ahead of it. They walk on the footpaths,
## round parked bikes, and turn round before the shops. Some on the left wave at the
## player's auto (no effect on the game). In the fight yard a few of them walk behind
## the parked autos. The reckless auto is D19Reckless, a child of this.
## Places are (metres along the road, metres left of its middle), like Track.

const LEFT := 9.5
const RIGHT := -5.15
const LEFT_ROUND := 11.0  # past parked bikes
const RIGHT_ROUND := -7.5
const SHOP := 14.0  # nobody this near to a shop (the player walks there)

var main: Node
var auto: AutoRickshaw
var people: Array[Dictionary] = []
var reckless: D19Reckless
var things: Array[Vector2] = []
var place := ""  # "", "road", "yard"
var hailed := 0  # how many waved (tests read it)
var _shops: Array = []
var _end := 1700.0
var _yard := Vector2(3, 166)  # from .. to where they walk in the yard
var _auto_was := Vector3.ZERO  # (its place in the last frame)
var _step := 1.0  # metres of one second of the walk clip at speed 1
var _ready_all := false
var _rng := RandomNumberGenerator.new()


static func on() -> bool:
	return Config.has_value("d19_street", "enabled") and bool(Config.value("d19_street", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_street", key)


func setup(m: Node) -> void:
	main = m
	auto = m.auto
	_rng.randomize()
	_shops = (Config.value("road", "shop_positions") as Array).duplicate()
	if D27Hotel.on():  # Draft 27: nobody walks across the hotel's drive
		_shops.append(D27Hotel.at())
	_end = float(Config.value("road", "length")) - 40.0
	var road := main.get_node("Road")
	things = road.street_things
	var walk := D4Animations.library().get_animation("walk")
	var slid: Variant = walk.get_meta("root_motion", 0.0)
	var far: float = (slid as Vector3).length() if slid is Vector3 else absf(float(slid))
	_step = far / walk.length if far > 0.3 else 1.35
	var most := maxi(int(D19Detail.value("street_people")), int(D19Detail.value("street_yard")))
	for i in most:
		people.append(_person(i))
		await get_tree().process_frame
	if bool(Config.value("d19_reckless", "enabled")):
		reckless = D19Reckless.new()
		reckless.name = "Reckless"
		add_child(reckless)
		await reckless.setup(self)
	_ready_all = true


## Draft 27: which people belong here (D24People: the island).
func _who() -> String:
	return "street"


## A new body: shirt or long kurta, some with a bag.
func body(i: int) -> D4Rig:
	if D27People.on():
		return _real_body(i)
	var shirts: Array = _c("shirts")
	var legs: Array = _c("trousers")
	var bags: Array = _c("bags")
	var skins: Array = Config.value("d19_friends", "skins")
	var shirt: Color = shirts[i % shirts.size()]
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, shirt, false, legs[(i * 3 + 1) % legs.size()])
	var old: Color = Config.value("humanoid", "skin_color")
	var skin := D18Shapes.material(skins[(i * 3 + i / 4) % skins.size()], 0.8)
	for p: MeshInstance3D in r._pieces:
		var m := p.material_override as StandardMaterial3D
		if m and m.albedo_color.is_equal_approx(old):
			p.material_override = skin
	var hip := r._rest("Hips").y
	var trousers: Color = legs[(i * 3 + 1) % legs.size()]
	if D19Clothes.of(r):  # by turns: shirt in the trousers, kurta, shirt over them
		D19Clothes.outfit(r, ["tucked", "kurta", "shirt"][i % 3], {"shirt": shirt, "trousers": trousers, "belt": Color(0.12, 0.08, 0.05)}, true)
	elif i % 3 == 1:  # a kurta over the trousers
		r._box(r.joints["hips"], Vector3(0.38, 0.34, 0.27), Vector3(0, hip - 0.1, 0), r._material(shirt))
	if i % 4 == 2:  # a bag on his back
		var chest := r._rest("Spine2").y
		r._box(r.joints["chest"], Vector3(0.3, 0.38, 0.16), Vector3(0, chest + 0.03, -0.2), r._material(bags[i % bags.size()]))
	elif i % 4 == 0:  # one in his hand
		var hand := r._rest("LeftHand")
		r._box(r.joints["l_wrist"], Vector3(0.3, 0.08, 0.24), hand + Vector3(0.24, 0, 0), r._material(bags[i % bags.size()]))
	add_child(r)
	D19Body._join(r)
	D19Moves.give_street(r)
	r.scale = Vector3.ONE * [1.0, 0.94, 1.03, 0.9, 0.97][i % 5]
	if D19Detail.value("street_shadows") < 0.5:
		for p in r._pieces:
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sleep(r, true)
	r.add_to_group(D28People.GROUP)
	return r


## Draft 27: a real man or woman (D27People) on the same skeleton, with the same moves.
func _real_body(i: int) -> D4Rig:
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, Color.WHITE, false)
	add_child(r)
	D19Body._join(r)
	D19Moves.give_street(r)
	D27People.dress(r, i, _who())
	sleep(r, true)
	r.add_to_group(D28People.GROUP)
	return r


static func sleep(r: D4Rig, yes: bool) -> void:
	r.visible = not yes
	r.process_mode = Node.PROCESS_MODE_DISABLED if yes else Node.PROCESS_MODE_INHERIT


func _person(i: int) -> Dictionary:
	return {"rig": body(i), "word": word(), "said": 0.0, "d": 0.0, "s": 0.0, "home": 0.0, "way": 1.0, "speed": 1.3, "does": "off", "t": 0.0, "wants": false, "yaw": 0.0}


## A shout over somebody's head.
func word() -> Label3D:
	var l := Label3D.new()
	l.font_size = 84
	l.pixel_size = 0.0075
	l.outline_size = 28
	l.modulate = Color(1, 0.95, 0.4)
	l.outline_modulate = Color(0.05, 0.03, 0.02)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.visible = false
	add_child(l)
	return l


## The word pops up at `at` and fades; k = seconds since, of `long`.
static func show_word(l: Label3D, at: Vector3, k: float, long: float) -> void:
	l.visible = k >= 0.0 and k < long
	if l.visible:
		l.position = at + Vector3.UP * (2.15 + 0.25 * k / long)
		l.scale = Vector3.ONE * (1.0 + 0.3 * exp(-k * 7.0) * cos(k * 22.0)) * smoothstep(-0.02, 0.1, k)
		l.modulate.a = smoothstep(long, long - 0.4, k)
		l.outline_modulate.a = l.modulate.a


func at(d: float, s: float) -> Vector3:
	if place == "yard":
		return (main.get_node("FightYard") as Node3D).to_global(Track.point(d, s))
	return Track.point(d, s)


## Which way he looks: `along` the road and to its `left`.
func yaw(along: float, left: float) -> float:
	return atan2(left, along) + (PI if place == "yard" else 0.0)


# --- where they are -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _ready_all:
		return
	if main.alley or main.drive or main.escape and main.escape.state == "done":
		queue_free()  # (the lane scene: the streets are far behind)
		return
	var want := place
	var yard := main.get_node_or_null("FightYard") as Node3D
	if not (main.get_node("Road") as Node3D).visible:
		want = "yard" if yard and yard.visible else ""
	elif main.d4 and not main.confrontation.in_yard:
		want = ""  # a fight on the main road: nobody walks through it
	elif auto.driving:
		want = "road"
	if want != place:
		_go_to(want)
	if place == "":
		return
	if place == "yard":
		# The ride auto is put into the yard a moment after the yard shows: they come along.
		if auto.global_position.distance_to(_auto_was) > 10.0:
			_go_to("yard")
		_auto_was = auto.global_position
	for p in people:
		if p.does != "off":
			_step_person(p, delta)
	if place == "road":
		_come_back()


func _go_to(where: String) -> void:
	place = where
	if where == "yard":  # near the fight
		_auto_was = auto.global_position
		var d := -(main.get_node("FightYard") as Node3D).to_local(auto.global_position).z
		var reach := float(_c("yard_reach"))
		d = clampf(d, 3.0 + reach, 166.0 - reach)
		_yard = Vector2(d - reach, d + reach)
	if reckless and where != "road":
		reckless.stop()
	var count := int(D19Detail.value("street_people")) if where == "road" else (int(D19Detail.value("street_yard")) if where == "yard" else 0)
	for i in people.size():
		var p := people[i]
		p.does = "off"
		(p.word as Label3D).visible = false
		sleep(p.rig, i >= count)
		if i >= count:
			continue
		if where == "yard":
			var sides: Array = _c("yard_side")
			_put(p, lerpf(_yard.x, _yard.y, (i + _rng.randf_range(0.2, 0.8)) / count), float(sides[i % sides.size()]))
		else:
			_spread(p, i, auto.distance + 34.0 + (i + _rng.randf()) * (float(_c("near")) - 34.0) / count)


func _spread(p: Dictionary, i: int, d: float) -> void:
	var left := i % 5 < 3
	for tries in 12:
		if d > _end:
			break
		if not (_by_shop(d) if left else _closed(d, RIGHT)):
			_put(p, d, LEFT + _rng.randf_range(-0.35, 0.35) if left else RIGHT)
			p.wants = left and _rng.randf() < float(_c("hail_share"))
			return
		d += 6.0
	p.does = "off"
	sleep(p.rig, true)


func _put(p: Dictionary, d: float, s: float) -> void:
	p.d = d
	p.s = s
	p.home = s
	p.way = 1.0 if _rng.randf() < 0.45 else -1.0
	var speeds: Array = _c("walk")
	p.speed = _rng.randf_range(float(speeds[0]), float(speeds[1])) * lerpf(1.0, float(D27People.walk_of(p.rig)[1]), 0.7)
	p.wants = false
	p.said = -1.0
	p.t = 0.0
	p.yaw = yaw(p.way, 0.0)
	var r: D4Rig = p.rig
	sleep(r, false)
	_walk(p)
	r.anim.seek(_rng.randf() * r.anim.current_animation_length, true)
	_stand(p)


## Where the reckless auto comes to the footpath: nobody else walks there.
func _closed(d: float, s: float) -> bool:
	return s < 0.0 and reckless != null and reckless.does != "" and absf(d - reckless.goal - 2.0) < 18.0


## The reckless auto is coming: who walks at its place (far ahead, not to be seen) goes elsewhere.
func clear_way() -> void:
	for p in people:
		if p.does != "off" and _closed(p.d, p.home):
			p.does = "off"
			(p.word as Label3D).visible = false
			sleep(p.rig, true)


func _by_shop(d: float) -> bool:
	for s: float in _shops:
		if absf(d - s) < SHOP:
			return true
	return false


## Who is far behind comes back far ahead (only while the player drives).
func _come_back() -> void:
	if auto.current_speed < 3.0:
		return
	for i in people.size():
		var p := people[i]
		if i < int(D19Detail.value("street_people")) and (p.does == "off" or p.d < auto.distance - float(_c("behind"))):
			_spread(p, i, auto.distance + float(_c("near")) + _rng.randf_range(0.0, 30.0))


# --- what they do -----------------------------------------------------------------------------------

func _walk(p: Dictionary) -> void:
	p.does = "walk"
	var r: D4Rig = p.rig
	var w := D27People.walk_of(r)
	r.play(w[0], float(p.speed) / (_step * r.scale.y * r.skeleton.motion_scale * float(w[1])))


func _stand(p: Dictionary) -> void:
	var r: D4Rig = p.rig
	r.global_position = at(p.d, p.s)
	r.rotation.y = p.yaw


func _step_person(p: Dictionary, delta: float) -> void:
	var r: D4Rig = p.rig
	var look: float = p.yaw
	p.t += delta
	if p.said >= 0.0:
		p.said += delta
		show_word(p.word, r.position, p.said, float(_c("word_seconds")))
		if p.said > float(_c("word_seconds")):
			p.said = -1.0
	var ahead: float = p.d - auto.distance if place == "road" else 999.0
	match p.does:
		"walk":
			var to: float = p.d + p.way * p.speed * delta
			if place == "yard":
				if to < _yard.x and p.way < 0.0 or to > _yard.y and p.way > 0.0:
					p.way = -p.way
			elif p.home > 0.0 and _by_shop(to) and not _by_shop(p.d) or _closed(to, p.home) and not _closed(p.d, p.home) or to < 2.0 or to > _end + 30.0:
				p.way = -p.way
			else:
				p.d = to
			var side := _side(p)
			var was: float = p.s
			p.s = move_toward(was, side, delta * 0.9)
			look = yaw(p.way, (p.s - was) / maxf(p.speed * delta, 0.0001))
			if p.wants and ahead < float(_c("hail_from")) and ahead > 14.0 and auto.current_speed > 5.0 and _free(p.d, p.home, 2.2):
				p.does = "hail"
				p.wants = false
				p.t = 0.0
				hailed += 1
				_say(p, "hail_words")
				r.play("st/hail", randf_range(0.95, 1.2))
		"hail":
			p.s = move_toward(p.s, 8.55, delta * 1.1)
			var to_auto := Vector2(auto.distance - p.d, auto.side - p.s)
			look = yaw(to_auto.x, to_auto.y)
			if ahead < -2.0 or p.t > 9.0 or auto.current_speed < 1.0:
				p.does = "late"
				p.t = 0.0
				if ahead < 0.0:
					_say(p, "late_words")
				r.play("st/giveup")
		"late":
			look = yaw(auto.distance - p.d, auto.side - p.s)
			if p.t > 1.3:
				_walk(p)
	p.yaw = lerp_angle(p.yaw, look, 1.0 - exp(-7.0 * delta))
	_stand(p)


func _say(p: Dictionary, key: String) -> void:
	var words: Array = _c(key)
	(p.word as Label3D).text = str(words[_rng.randi() % words.size()])
	p.said = 0.0


## Nothing parked at this place of the footpath?
func _free(d: float, s: float, room: float) -> bool:
	for t in things:
		if absf(t.x - d) < room and absf(t.y - s) < 2.5:
			return false
	return true


## His way past what is parked there.
func _side(p: Dictionary) -> float:
	if place == "yard" or _free(p.d + p.way * 1.2, p.home, 2.4):
		return p.home
	return LEFT_ROUND if p.home > 0.0 else RIGHT_ROUND

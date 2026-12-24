class_name D22SniperMan
extends D22Sentry
## Draft 22: the man on the roof of the tower (D22Tower). He goes from side to side and scans the
## palace with his searchlight; the light follows whom he finds, then he shoots. He sees little of
## what is close to him, and nothing right below. D22Sniper has the light and the shots.

enum Eye { SCAN, FOLLOW, SEEK }

var eye_mode := Eye.SCAN
var spot := Vector3.ZERO     # where his light falls (the palace's metres)
var aim := 0.0               # 0 .. 1: at 1 he shoots
var post := 0

var _from := Vector3.ZERO
var _to_ := Vector3.ZERO
var _k := 1.0
var _left := 0.0
var _lost := 0.0
var _near := 0.0
var _shots := 0


static func _s(key: String) -> float:
	return float(Config.value("d22_sniper", key))


func begin(w: D22Watch) -> void:
	watch = w
	number = 1
	lamp = false
	name = "Sniper"
	_level0 = 2
	level = 2
	_round = []
	for i in 4:
		_round.append([D22Tower.spot(i, 1.2 if i % 2 else -1.0, D22Tower.OUT - 0.65, D22Tower.top()), 14.0, D22Tower.way_out(i), "stand"])
	post = 2
	reset()


func reset() -> void:
	super()
	post = 2
	position = _round[post][0]
	eye_mode = Eye.SCAN
	aim = 0.0
	_near = 0.0
	_left = 9.0
	spot = position + _round[post][2] * 40.0 - Vector3.UP * position.y
	_k = 1.0


func make() -> void:
	super()
	var gun := rig.find_child("Pistol", true, false)
	if gun:
		gun.queue_free()
	D22Sniper.give_rifle(rig)
	if D22Chute.allowed():
		D22Chute.give_pack(rig)
	_torch.visible = false


func puzzle(_p: Vector3) -> void:
	pass


func hunt(_p: Vector3, _seconds: float) -> void:
	pass


func gun() -> Vector3:
	return position + Vector3.UP * 1.5 + ahead() * 0.7


func step(delta: float) -> void:
	if mode == Mode.DOWN or held:
		aim = 0.0
		return
	_t += delta
	if _torch:
		_torch.visible = false
	if mode == Mode.SEEN:
		_face(_to(watch.walk.at), delta, 9.0)
		return
	if not watch.blind and _close(delta):
		return
	_left -= delta
	match eye_mode:
		Eye.SCAN:
			_scan(delta)
		Eye.FOLLOW:
			_follow(delta)
		Eye.SEEK:
			_k += delta
			spot = _to_ + Vector3(cos(_k * 1.3), 0, sin(_k * 1.9)) * 5.0
			if _k > _s("seek"):
				eye_mode = Eye.SCAN
				_k = 1.0
			_find(delta)
	if mode == Mode.ROUND and position.distance_to(_round[post][0]) < 0.1:
		_face(_to(spot), delta, 4.0)
		_clip("alert")


## Somebody is up here with him.
func _close(delta: float) -> bool:
	var w := watch.walk
	if absf(w.at.y - position.y) > 1.0:
		_near = maxf(_near - delta, 0.0)
		return false
	var to := w.at - position
	var ahead_ := ahead().dot(to.normalized())
	if ahead_ > 0.35 and watch.sees_player(eye()) or w.running and to.length() < 5.0:
		_near += delta / lerpf(0.5, _s("near_seconds"), clampf(to.length() / 9.0, 0.0, 1.0))
		_show("?", Color(1.0, 0.7, 0.2), 0.7 + 0.6 * _near)
		if _near >= 1.0:
			mode = Mode.SEEN
			_show("!", Color(1.0, 0.12, 0.08), 1.4)
			_clip("alert")
			watch.spotted(self)
			return true
	else:
		_near = maxf(_near - delta * 0.4, 0.0)
		if _icon:
			_icon.visible = false
	return false


## Along his side of the roof the light goes from place to place.
func _scan(delta: float) -> void:
	if position.distance_to(_round[post][0]) > 0.1:
		_stroll(delta)
		return
	if _left <= 0.0:
		_left = _s("side_seconds")
		post = (post + [1, 1, 3][number_of_walk() % 3]) % 4
		return
	_k += delta / 3.4
	if _k >= 1.0:
		_from = spot
		_k = 0.0
		var side: Vector3 = _round[post][2]
		for i in 6:
			var d := side.rotated(Vector3.UP, randf_range(-0.8, 0.8))
			var far := randf_range(16.0, 95.0)
			_to_ = Vector3(position.x, 0, position.z) + d * far
			if D22Plan.AREA.grow(-3.0).has_point(Vector2(_to_.x, _to_.z)):
				break
	spot = _from.lerp(_to_, smoothstep(0.0, 1.0, minf(_k * 1.25, 1.0)))
	_find(delta)

var _walks := 0


func number_of_walk() -> int:
	_walks += 1
	return _walks


func _stroll(delta: float) -> void:
	# round the little house in the middle: over the corners
	var goal: Vector3 = _round[post][0]
	var way := goal - position
	if watch.ray(position + Vector3.UP * 0.5, goal + Vector3.UP * 0.5).is_empty() == false:
		var c := (position + goal) / 2 - D22Tower.AT
		c.y = 0.0
		var corner := D22Tower.AT + Vector3(signf(c.x + 0.01) * 4.8, position.y, signf(c.z + 0.01) * 4.8)
		if position.distance_to(corner) > 0.4:
			way = corner - position
	way.y = 0.0
	var go := D22Guard._f("walk") * 1.2 * delta
	if way.length() <= go:
		position = Vector3(goal.x, position.y, goal.z)
		return
	_face(atan2(-way.x, -way.z), delta, 6.0)
	position += way.normalized() * go
	_clip("round", 1.1)
	spot = spot.lerp(Vector3(position.x, 0, position.z) + ahead() * 45.0, 1.0 - exp(-1.5 * delta))


## Is Player 1 in the light, and nothing between?
func _find(_delta: float) -> void:
	if watch.can_be_seen() and watch.sniper.shine(watch.walk.at) > 0.4 and watch.sees_player(gun()):
		eye_mode = Eye.FOLLOW
		aim = 0.0
		_lost = 0.0
		AudioCues.play("heavy_warning", 1.25)


func _follow(delta: float) -> void:
	var w := watch.walk
	var sees := watch.can_be_seen() and w.at.y < position.y - 1.0 and watch.sees_player(gun())
	if sees:
		_lost = 0.0
		_to_ = w.at
		spot = spot.move_toward(w.at, _s("follow_speed") * delta * (1.0 + spot.distance_to(w.at) * 0.15))
		if spot.distance_to(w.at) < _s("light_radius"):
			aim += delta / _s("aim_seconds")
		if aim >= 1.0:
			aim = -_s("reload") / _s("aim_seconds")
			watch.sniper.shoot_player()
			_shots += 1
			var full := _shots % int(D22Reload._f("rifle_shots")) == 0
			if full:
				aim = minf(aim, -D22Reload._f("rifle") / _s("aim_seconds"))
			if rig:
				D22Reload.of(rig).start("rifle" if full else "bolt", rig.find_child("Rifle", true, false), D22Reload._f("rifle" if full else "bolt"))
	else:
		aim = maxf(aim - delta, minf(aim, 0.0))
		_lost += delta
		if _lost > _s("lose_seconds") or watch.blind:
			eye_mode = Eye.SEEK
			_k = 0.0
			aim = 0.0

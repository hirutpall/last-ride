class_name D20Friend
extends D5Ally
## Draft 20 step 3: one of Player 1's four friends in the rooftop fight ([d20_friends]).
## D20Friends gives him one enemy (`foe`), who then fights him and nobody else
## (D20Enemy.foe). By himself he goes there (over low things too), strikes in short
## combos, blocks some blows, bleeds, and never dies: a hard blow sends him down on one
## knee for a while. Bare-handed he picks up a stick near him; it breaks as Player 1's does.
##  - His blows count for `damage` (half) of one of Player 1's: D20Enemy.take_friend_blow.
##  - Who is ready for the finisher he leaves to Player 1.
##  - He goes as slowly as his enemy does in every slow motion.

enum Act { FREE, STRIKE, HURT, BLOCK, KNEE, TAKE, HOLD }  # HOLD: D20Team moves him

const LIB := "fd"
const POSES := {
	"fd_knee": {"spine": Vector3(0.05, 1, 0.6), "chest": Vector3(0.05, 1, 0.85), "neck": Vector3(0, 0.75, 0.8), "arm": [Vector3(0.35, -0.75, 0.6), Vector3(0.2, -0.95, 0.3)], "fore": [Vector3(-0.1, -0.75, 0.65), Vector3(-0.75, 0.1, 0.65)],
			"thigh": [Vector3(0.28, -0.2, 1), Vector3(0.18, -1, -0.02)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -0.12, -1)]},
	"fd_breath": {"spine": Vector3(0.05, 1, 0.5), "chest": Vector3(0.05, 1, 0.68), "neck": Vector3(0, 0.85, 0.6), "arm": [Vector3(0.35, -0.75, 0.6), Vector3(0.2, -0.95, 0.3)], "fore": [Vector3(-0.1, -0.7, 0.7), Vector3(-0.75, 0.12, 0.65)],
			"thigh": [Vector3(0.28, -0.2, 1), Vector3(0.18, -1, -0.02)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -0.12, -1)]},
}
const KNEE := [[0.0, "push", [0, 0, 0]], [0.12, "push", [-10, 12, 0]], [0.36, "fd_knee", [6, 8, 0]], [0.8, "fd_breath", [2, 4, 0]], [1.25, "fd_knee", [4, 4, 0]], [1.7, "fd_breath", [2, 4, 0]], [2.15, "fd_knee", [4, 4, 0]], [2.55, "fd_breath", [2, 2, 0]], [3.0, "push", [0, 0, 0]]]

static var _lib: AnimationLibrary

var roof: D20Roof
var team: D20Friends
var number := 0
var foe: D20Enemy
var act := Act.FREE
var stick: D20Stick
var stick_hits := 0
var stick_blocks := 0
## For tests.
var counts := {"strikes": 0, "landed": 0, "hurt": 0, "blocked": 0, "knees": 0, "sticks": 0, "vaults": 0}

var _over: D20Vault
var _over_wait := 0.0
var _kept := {}  # which way round something (D20Roof.way_round)
var _time := 0.0  # in this act
var _act_long := 0.0
var _clip := ""
var _blow_at := 0.0
var _blow_landed := false
var _combo := 0
var _round := {}      # Draft 42: on which side he goes round somebody
var _rest := 0.0  # until the next combo
var _turn := 0
var _slow := 1.0
var _speed := 1.0  # of his clip, before the slow motion
var _home: Node  # where his body was before the fight
var _parts: Array = []


static func _v(key: String) -> float:
	return float(Config.value("d20_friends", key))


## `body` = the friend who has stood there until now.
func enter(t: D20Friends, r: D20Roof, f: D4Fight, body: D4Rig, i: int) -> void:
	team = t
	roof = r
	fight = f
	number = i
	letter = "F%d" % (i + 1)
	name = "Friend%d" % (i + 1)
	rig = body
	var at := body.global_transform
	_home = body.get_parent()
	fight.add_child(self)
	global_position = Vector3(at.origin.x, 0.0, at.origin.z)
	rotation.y = at.basis.get_euler().y
	body.reparent(self, false)
	body.transform = Transform3D.IDENTITY
	collision_layer = 0
	collision_mask = 0
	D28Solid.person(self, D28Solid.FRIENDS)
	give(rig)
	D19Moves.give(rig)
	_rest = randf_range(0.1, 0.8)
	_loop("fight_idle", 1.0)


static func give(r: D4Rig) -> void:
	if D19Moves._lib:
		D19Moves.give(r)
	if D20Weapon.on():
		D20Moves.give(r)
	if _lib == null:
		for p: String in POSES:
			D19Moves.extra[p] = POSES[p]
		_lib = AnimationLibrary.new()
		_lib.add_animation("knee", D19Moves._clip(r, KNEE, false))
	D4Animations.more[LIB] = _lib
	if not r.anim.has_animation_library(LIB):
		r.anim.add_animation_library(LIB, _lib)


## His body goes back to where it was (RETRY: it is needed again).
func leave() -> void:
	_drop_stick()
	if foe:
		foe.set_foe(null)
		foe = null
	if _over:
		_over.land()
	if rig and is_instance_valid(rig):
		rig.anim.speed_scale = 1.0
		rig.position.y = 0.0
		if is_instance_valid(_home):
			rig.reparent(_home, true)
	rig = null


func over_it() -> bool:
	return _over != null


func on_knee() -> bool:
	return act == Act.KNEE


func armed() -> bool:
	return stick != null


# --- every frame ------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if fight == null or rig == null:
		return
	if fight.finisher_running:  # everybody holds still for it
		velocity = Vector3.ZERO
		if act != Act.KNEE and _over == null:
			_set_act(Act.FREE)
			_loop("fight_idle", 1.0)
		return
	delta *= _slow_now(delta)
	_time += delta
	_rest = maxf(_rest - delta, 0.0)
	_over_wait = maxf(_over_wait - delta, 0.0)
	if _over:
		if _over.step(delta):
			_over = null
			_over_wait = 1.2
		return
	var still := fight.over or stood_down or not fight.brain.enabled
	match act:
		Act.STRIKE:
			_step_strike(delta)
		Act.HURT, Act.BLOCK, Act.KNEE, Act.TAKE:
			velocity = Vector3.ZERO
			if _time >= _act_long:
				_set_act(Act.FREE)
		Act.FREE:
			if still:
				velocity = Vector3.ZERO
				_loop(_idle_clip(), 1.0)
			elif foe:
				_fight_him(delta)
			else:
				_wait(delta)
	global_position.y = 0.0


func _slow_now(delta: float) -> float:
	var want := minf(fight.others_slow, fight.taunt_slow)
	if foe and is_instance_valid(foe):
		want = minf(want, foe.slow)
	_slow = move_toward(_slow, want, delta * 6.0)
	rig.anim.speed_scale = _speed * _slow
	return _slow


func _set_act(a: Act, long := 0.0) -> void:
	act = a
	_time = 0.0
	_act_long = long


func _do(clip: String, speed: float, from := 0.0) -> void:
	_speed = 1.0
	rig.anim.speed_scale = _slow
	rig.play(clip, speed, from)


func _loop(clip: String, speed: float) -> void:
	if rig.current() != clip:
		rig.play(clip)
	_speed = speed
	rig.anim.speed_scale = speed * _slow


func _idle_clip() -> String:
	return "stick/idle" if armed() else "fight_idle"


# --- fighting ---------------------------------------------------------------------------------------

func _fight_him(delta: float) -> void:
	var to := foe.global_position - global_position
	to.y = 0.0
	var d := to.length()
	var reach := _v("reach_stick" if armed() else "reach")
	if not armed() and foe.is_down() and _look_for_stick(delta):
		return
	if foe.is_down() or not foe.can_be_hit():  # he waits for him to get up
		_ring(to, _v("wait_radius"), delta)
	elif _rest > 0.0 and d < reach + 0.9:
		_ring(to, reach + 0.45, delta)
	elif d <= reach:
		_combo = randi_range(int(_v("combo_min")), int(_v("combo_max")))
		_strike()
	elif not armed() and d > 2.5 and _look_for_stick(delta):
		return
	else:
		_go(to, _v("run_speed"), delta)


func _strike() -> void:
	var list: Array = Config.value("d20_friends", "moves_stick" if armed() else "moves")
	_turn += 1
	_clip = str(list[(_turn + number) % list.size()])
	_combo -= 1
	_blow_landed = false
	_blow_at = _v("windup")
	velocity = Vector3.ZERO
	counts.strikes += 1
	var hit := D4Animations.hit_time(_clip)
	var speed := hit / _blow_at
	_set_act(Act.STRIKE, _blow_at + _v("after_blow"))
	_do(_clip, speed)
	if armed() and _near():
		AudioCues.play("stick_swing", randf_range(0.8, 1.0))


func _step_strike(delta: float) -> void:
	velocity = Vector3.ZERO
	var good := foe != null and is_instance_valid(foe) and foe.can_be_hit() and not foe.is_down()
	if good:
		var to := foe.global_position - global_position
		to.y = 0.0
		_face(to, delta * 14.0)
		if not _blow_landed and to.length() > 1.0:  # he steps into it
			D28Solid.push(self, to.normalized() * minf(to.length() - 1.0, delta * 3.2))
	if not _blow_landed and _time >= _blow_at:
		_blow_landed = true
		if good and D4Player.flat_distance(foe.global_position, global_position) <= _v("reach_stick" if armed() else "reach") + 0.35:
			_land_blow()
	if _time >= _act_long:
		if _combo > 0 and good and not fight.over:
			_strike()
		else:
			_rest = randf_range(_v("rest_min"), _v("rest_max"))
			_set_act(Act.FREE)
			if good and randf() < _v("answer"):  # now it is the other one's turn
				foe.answer()
				_rest = maxf(_rest, _v("answer_rest"))


func _land_blow() -> void:
	counts.landed += 1
	var with_stick := armed()
	foe.take_friend_blow(self, _clip, _v("damage"))
	team.show_blow(foe, _clip, with_stick, foe.parrying)
	if _near():
		AudioCues.play("stick_hit" if with_stick else "npc_hit", randf_range(0.85, 1.0))
	if with_stick:
		stick_hits += 1
		if stick_hits >= int(float(Config.value("d20_stick", "hits_to_break"))):
			_break_stick()


## His enemy's blow (D4Driver, attack_target). True: it hurt him.
func take_hit(from: Node3D, _damage := 0.0) -> bool:
	if act == Act.KNEE or _over or fight.over or fight.finisher_running:
		return false
	var hard: bool = from is D20Enemy and (from as D20Enemy).hard
	hits_taken += 1
	_face(from.global_position - global_position, 1.0)
	velocity = Vector3.ZERO
	if (armed() or not hard) and act != Act.HURT and randf() < _v("block"):
		counts.blocked += 1
		if armed():
			_do("stick/blocked", 1.0)
			team.show_block(self)
			stick_blocks += 1
			if stick_blocks >= int(float(Config.value("d20_stick", "blocks_to_break"))):
				_break_stick()
		else:
			_do("driver_block", 1.5)
		if _near():
			AudioCues.play("stick_block" if armed() else "driver_block", randf_range(0.9, 1.0))
		_set_act(Act.BLOCK, 0.5)
		return false
	counts.hurt += 1
	fight.body_hit.emit(self, from, "jab", hard, 0.0)  # (the blood: D6Blood, only if it is on)
	hit.emit(self)
	if hard:
		counts.knees += 1
		var long := _v("knee_seconds")
		_do(LIB + "/knee", rig.length_of(LIB + "/knee") / long)
		_set_act(Act.KNEE, long)
	else:
		_do("hit_head" if randf() < 0.6 else "hit_body", 1.2)
		_set_act(Act.HURT, _v("hurt_seconds"))
	return true


func _near() -> bool:
	return D4Player.flat_distance(global_position, fight.player.global_position) < _v("hear")


# --- walking ----------------------------------------------------------------------------------------

## Round his enemy at `radius`, looking at him.
func _ring(to: Vector3, radius: float, delta: float) -> void:
	var way := to.normalized() if to.length() > 0.05 else -global_basis.z
	var side := way.cross(Vector3.UP) * (1.0 if number % 2 == 0 else -1.0)
	_move(way * clampf((to.length() - radius) * 2.5, -2.2, 2.5) + side * 0.55, way, delta)


## No enemy for him: he keeps near the fight, but out of Player 1's way.
func _wait(delta: float) -> void:
	if team.watching:
		_watch(delta)
		return
	if not armed() and _look_for_stick(delta):
		return
	var p := fight.player.global_position - global_position
	p.y = 0.0
	var near := fight.nearest_driver(global_position)
	var look := near.global_position - global_position if near else p
	look.y = 0.0
	var off := p.length() - _v("spare_distance")
	var v := p.normalized() * clampf(off, -2.5, 3.0) if absf(off) > 1.0 else Vector3.ZERO
	if v.length() > 2.4:
		_go(p, _v("run_speed") * 0.7, delta)
	else:
		_move(v, look, delta)


## The duel (step 6): out of the way of both, looking at them.
func _watch(delta: float) -> void:
	var far := float(Config.value("d20_duel", "watch_from")) + number * 0.4
	var away := Vector3.ZERO
	var look := Vector3.ZERO
	for o: Node3D in [fight.player, fight.nearest_driver(fight.player.global_position)]:
		if o == null:
			continue
		var off := global_position - o.global_position
		off.y = 0.0
		look -= off
		if off.length() < far and off.length() > 0.05:
			away += off.normalized() * (far - off.length())
	if away.length() > (0.4 if velocity.length() > 0.3 else 1.4):
		var room := 1.2  # (not into the wall: along it)
		for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
			var way := away.normalized().rotated(Vector3.UP, turn)
			if roof.clear(global_position + way * room):
				away = way * away.length()
				break
		if away.length() > 2.5:
			_go(away, _v("run_speed") * 0.7, delta)
		else:
			_move(away.limit_length(1.6), look, delta)
	else:
		_move(Vector3.ZERO, look, delta)


## Runs to a place `to` metres away: over what lies in between, or round it.
func _go(to: Vector3, speed: float, delta: float) -> void:
	var way := to.normalized()
	if D20Parkour.on() and _over_wait <= 0.0:
		_over = D20Vault.start(self, rig, roof, way, to.length() - 0.6, armed())
		if _over:
			counts.vaults += 1
			return
	way = roof.way_round(global_position, way, 1.0 if number % 2 == 0 else -1.0, _kept)
	_move(way * speed, way, delta)


func _move(v: Vector3, look: Vector3, delta: float) -> void:
	if D20Parkour.on() and v.length() > 0.3:
		if v.length() > 0.6 and _over_wait <= 0.0 and v.normalized().dot(-global_basis.z) > -0.3:
			_over = D20Vault.start(self, rig, roof, v.normalized(), 9.0, armed())
			if _over:
				counts.vaults += 1
				return
		v = roof.way_round(global_position, v, 1.0 if number % 2 == 0 else -1.0, _kept)
	v += _apart()
	velocity = v * _slow
	D28Solid.push(self, v * delta, _round)
	_face(look, delta * 9.0)
	var speed := v.length()
	if speed < 0.25:
		_loop(_idle_clip(), 1.0)
		return
	var pace := speed / float(Config.value("d4_brain", "clip_speed"))
	var ahead := v.dot(look.normalized()) / speed if look.length() > 0.01 else 1.0
	if speed > 2.4:
		_loop("stick/run" if armed() else "run", clampf(speed / _v("clip_run"), 0.6, 1.8))
	elif armed():
		_loop("stick/walk", clampf(pace, 0.5, 2.0))
	elif ahead > 0.6:
		_loop("walk", clampf(pace, 0.5, 2.0))
	elif ahead < -0.6:
		_loop("step_back", clampf(pace, 0.5, 2.0))
	else:
		_loop("strafe_right" if v.dot(global_basis.x) > 0.0 else "strafe_left", clampf(pace, 0.5, 2.0))


## Not into the others.
func _apart() -> Vector3:
	var push := Vector3.ZERO
	for o: Node3D in team.list + fight.drivers + [fight.player]:
		if o == self or o == foe or not is_instance_valid(o) or (o is D4Driver and (o as D4Driver).out):
			continue
		var away := global_position - o.global_position
		away.y = 0.0
		var gap := _v("player_gap") if o == fight.player else 1.1
		var d := away.length()
		if d < gap and d > 0.01:
			push += away / d * (1.0 - d / gap) * 3.0
	return push


# --- a stick ----------------------------------------------------------------------------------------

## Bare-handed, a stick near by, not too many friends with one: he goes and takes it.
func _look_for_stick(delta: float) -> bool:
	var w := roof.session.weapon
	if w == null or not D20Weapon.on() or team.sticks() >= int(_v("sticks")):
		return false
	var best := []
	var near := _v("stick_far")
	for s: Array in w.spots:
		var d := D4Player.flat_distance(s[0], global_position)
		if s[1] and d < near and D4Player.flat_distance(s[0], fight.player.global_position) > 3.0:
			near = d
			best = s
	if best.is_empty():
		return false
	if near < 0.8:
		take_stick(best)
	else:
		_go((best[0] as Vector3 - global_position) * Vector3(1, 0, 1), _v("run_speed"), delta)
	return true


func take_stick(spot: Array) -> void:
	spot[1].queue_free()
	spot[1] = null
	spot[2] = INF
	stick = D20Stick.new()
	stick.hold(rig)
	stick.set_meta("spot", spot)
	stick_hits = 0
	stick_blocks = 0
	counts.sticks += 1
	velocity = Vector3.ZERO
	var speed := float(Config.value("d20_stick", "take_speed"))
	_do("stick/take", speed)
	_set_act(Act.TAKE, rig.length_of("stick/take") / speed)
	if _near():
		AudioCues.play("stick_take", 0.9)


func _break_stick() -> void:
	if stick == null:
		return
	roof.session.weapon.snap(stick, -global_basis.z, _near())
	stick = null


func _drop_stick() -> void:
	if stick and is_instance_valid(stick):
		stick.let_go()
	stick = null

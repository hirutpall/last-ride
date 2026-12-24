class_name D20Parkour
extends Node
## Draft 20: the parkour in Player 1's rooftop fight ([d20_parkour]). The clips are the ones
## of the run over the rooftops (D19Moves, "pk/..."), plus a few of its own ("fr/...").
##   running with nobody near      the parkour sprint
##   running at a low obstacle     over it by himself: hurdle, vault, kong or a step on top
##   Dash at a low obstacle        a dive over it, or the roll over the crate
##   Dash forward / back                 a roll / a back flip
##   Dash to a side                      the plain quick dash (the side flip was taken out: side_flip)
##   Dash at a high wall (stair house, water tanks)    two steps up it and a back flip off it
##   Attack on a man behind an obstacle  over it, then the blow
##   Attack on a man far away      a flying kick, or a spinning one (with a stick: a leap)
## Every dash and vault is D4Player's state DASH: he can't be hit, and an Attack pressed on
## the way comes out as he lands. The hooks in D4Player: `parkour` in dash(), _process_free(),
## _start_strike(), _begin_dash_in() and _physics_process(). In the yard (D5Session.upgrade) there is no roof: no vaults.

const LEAD := {"hurdle": 1.5, "vault": 1.25, "kong": 1.7, "stepon": 1.3, "dive": 2.0, "boxspin": 1.5}
const AFTER := {"hurdle": 1.3, "vault": 1.2, "kong": 1.6, "stepon": 1.6, "dive": 1.8, "boxspin": 2.5}
const POSES := {
	"fr_kick": {"hip": 1.0, "spine": Vector3(0, 1, -0.3), "chest": Vector3(0.05, 1, -0.25), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.9, 0.1, 0.35), Vector3(0.8, -0.35, -0.5)], "fore": [Vector3(0.1, 0.6, 0.8), Vector3(0.4, 0.2, 0.7)],
			"thigh": [Vector3(0.3, -0.25, 1), Vector3(0.05, 0.12, 1)], "shin": [Vector3(0, -1, -0.85), Vector3(0.0, 0.08, 1)]},
}
const CLIPS := {
	"flykick": [[0.0, "load", [4, 0, 0]], [0.13, "shot", [8, 0, 0]], [0.27, "drive", [0, 0, 0]], [0.4, "fr_kick", [-8, 0, 0]], [0.52, "fr_kick", [-10, 0, 0]], [0.7, "reach", [0, 0, 0]], [0.84, "land", [0, 0, 0]], [1.05, "push", [2, 0, 0]]],
	"spinheel": [[0.0, "load", [0, -10, 0]], [0.11, "up", [0, 60, 0]], [0.24, "kneekick", [-4, 190, 0]], [0.36, "fr_kick", [-8, 325, 0]], [0.44, "fr_kick", [-8, 366, 0]], [0.56, "kneekick", [-4, 392, 0]], [0.74, "reach", [0, 366, 0]], [0.88, "land", [0, 360, 0]], [1.08, "push", [2, 360, 0]]],
	"backflip": [[0.0, "load", [-4, 0, 0]], [0.14, "up", [-16, 0, 0]], [0.32, "tuck", [-112, 0, 0]], [0.5, "tuck", [-212, 0, 0]], [0.66, "unfold", [-284, 0, 0]], [0.82, "reach", [-336, 0, 0]], [1.0, "land", [-360, 0, 0]]],
	"wallback": [[0.0, "push", [4, 0, 0]], [0.17, "wall1", [-10, 0, 0]], [0.34, "-wall1", [-16, 0, 0]], [0.46, "up", [-40, 0, 0]], [0.6, "tuck", [-140, 0, 0]], [0.74, "tuck", [-240, 0, 0]], [0.86, "open", [-318, 0, 0]], [0.94, "reach", [-346, 0, 0]], [1.0, "land", [-360, 0, 0]]],
}
const HIT := 0.42  # when the flying kicks land

static var _lib: AnimationLibrary

var player: D4Player
var roof: D20Roof
var grip: D19Grip
## What he did, for tests.
var counts := {}
var _m := {}  # the move under way
var _t := 0.0
var _from := Vector3.ZERO
var _turn := 0
var _run_time := 0.0
var _lifted := false
var _fly := 0.0  # how high this lunge goes


static func on() -> bool:
	return Config.has_value("d20_parkour", "enabled") and bool(Config.value("d20_parkour", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d20_parkour", key))


## The clips for `rig` (D19Moves has to be ready: D20Roof.prepare).
static func give(rig: D4Rig) -> void:
	D19Moves.give(rig)
	if _lib == null:
		for p: String in POSES:
			D19Moves.extra[p] = POSES[p]
		_lib = AnimationLibrary.new()
		for k: String in CLIPS:
			var clip := D19Moves._clip(rig, CLIPS[k], false)
			if k in ["flykick", "spinheel"]:
				clip.set_meta("hit_time", HIT)
				clip.set_meta("reach", 0.95)
			_lib.add_animation(k, clip)
		_lib.add_animation("sideflip_r", D19Moves._clip(rig, (D19Moves.CLIPS["sideflip"] as Array).map(D19Moves._other_way), false))
	D4Animations.more["fr"] = _lib
	if not rig.anim.has_animation_library("fr"):
		rig.anim.add_animation_library("fr", _lib)


## `r` null: the yard. Nothing to vault there; his body stops at walls as in the old dash.
func watch(p: D4Player, r: D20Roof) -> void:
	player = p
	roof = r
	give(p.rig)
	grip = D19Grip.of(p.rig)
	var clothes := D19Clothes.of(p.rig)
	if clothes and grip.get_index() > clothes.get_index():
		p.rig.skeleton.move_child(grip, clothes.get_index())
	p.parkour = self


func moving() -> bool:
	return not _m.is_empty()


## In the air over an obstacle (D20Roof lets him through it).
func over_it() -> bool:
	return moving() and _m.has("box")


func _armed() -> bool:
	return player.weapon != null and player.weapon.armed()


func _note(what: String) -> void:
	counts[what] = int(counts.get(what, 0)) + 1


# --- hooks of D4Player ---------------------------------------------------------------------------------

## Free and the stick is moved: true if this took over (a vault) or set his run.
## Locked on to a man (D4Player._lock_on): no sprint, but he still goes over what lies in his way.
func over_things(dir: Vector3, running: bool, delta: float) -> bool:
	if not running or roof == null:
		_run_time = 0.0
		return false
	_run_time = minf(_run_time + delta, 0.3)
	if _run_time <= 0.12:
		return false
	var way := dir.normalized()
	var o := roof.obstacle(player.global_position, way, 1.8)
	if o.is_empty():
		return false
	var how := _which(o, false)
	return float(o.near) <= float(LEAD[how]) and _vault(o, way, how)


func on_run(dir: Vector3, running: bool, delta: float) -> bool:
	if roof == null and (player.fight.over or player.fight.escaping):
		return false
	if not running:
		_run_time = 0.0
		return false
	_run_time += delta
	var way := dir.normalized()
	if roof and _run_time > 0.12:
		var o := roof.obstacle(player.global_position, way, 1.8)
		if not o.is_empty():
			var how := _which(o, false)
			if float(o.near) <= float(LEAD[how]) and _vault(o, way, how):
				return true
	if _run_time > _f("sprint_after") and _nearest() > _f("sprint_clear"):
		player.velocity = way * _f("sprint_speed") * player.hurry
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-way.x, -way.z), clampf(player._n.turn_speed * delta, 0.0, 1.0))
		var clip := "stick/run" if _armed() else "pk/sprint"
		if player.rig.current() != clip:
			player.rig.play(clip, _f("sprint_clip_speed"))
			_note("sprint")
		return true
	return false


## The Dash button, `dir` = where to. False: the old dash.
func dash(dir: Vector3) -> bool:
	if roof == null and (player.fight.over or player.fight.escaping):
		return false
	var at := player.global_position
	var o := roof.obstacle(at, dir, 2.6) if roof else {}
	if not o.is_empty() and _vault(o, dir, _which(o, true)):
		return true
	var reach := _f("dash_length")
	var wall := roof.wall_ahead(at, dir, 2.0) if roof else 0.0
	if roof == null:
		var hit := KinematicCollision3D.new()
		if player.test_move(player.global_transform, dir * reach, hit):
			reach = hit.get_travel().length() - 0.05
		if reach < 1.2:
			return false  # (no room: the old dash)
	if wall > 0.0:
		_turn_to(dir)
		_go({"clip": "fr/wallback", "secs": _f("wall_seconds"), "to": at - dir * 1.6, "wall": at + dir * maxf(wall - 0.42, 0.0), "name": "wall flip"})
		return true
	var ahead := -player.global_transform.basis.z
	var a := rad_to_deg(ahead.signed_angle_to(dir, Vector3.UP))
	if absf(a) <= 50.0:
		_turn_to(dir)
		_go({"clip": "pk/roll", "secs": _f("roll_seconds"), "to": at + dir * reach, "name": "roll", "cue": "pk_roll"})
	elif absf(a) >= 130.0:
		_turn_to(-dir)
		_go({"clip": "fr/backflip", "secs": _f("flip_seconds"), "to": at + dir * reach, "arc": _f("flip_height"), "name": "back flip"})
	elif not bool(Config.value("d20_parkour", "side_flip")):
		return false  # (D4Player: the plain dash)
	else:
		var left := a > 0.0
		_turn_to(dir.rotated(Vector3.UP, -PI / 2.0 if left else PI / 2.0))
		_go({"clip": "pk/sideflip" if left else "fr/sideflip_r", "secs": _f("flip_seconds"), "to": at + dir * reach, "arc": _f("flip_height"), "name": "side flip"})
	return true


## Attack on `target` far away: if an obstacle is between them he goes over it first, and
## the blow follows as he lands.
func across(target: Node3D) -> bool:
	if roof == null:
		return false
	var to := target.global_position - player.global_position
	to.y = 0.0
	var o := roof.obstacle(player.global_position, to.normalized(), minf(to.length(), 3.2))
	if o.is_empty() or float(o.far) > to.length():
		return false
	var how := _which(o, true)
	player.state = D4Player.State.DASH
	player.state_time = 0.0
	player.velocity = Vector3.ZERO
	if not _vault(o, to.normalized(), how):
		player.state = D4Player.State.FREE
		return false
	player._buffered_attack = true
	_note("over, then the blow")
	return true


## The blow of a lunge over `travel` metres: every other one is a flying kick.
func lunge_move(move: String, travel: float) -> String:
	_fly = 0.0
	if travel < _f("fly_from"):
		return move
	_fly = _f("fly_height")
	_turn += 1
	if _armed():
		_note("leap with the stick")
		return move
	var kick: String = ["fr/flykick", "fr/spinheel"][_turn % 2]
	_note(kick)
	return kick


## Every physics frame of a lunge: `k` 0..1 of the way.
func lift(k: float) -> void:
	if _fly > 0.0:
		_up(_fly * 4.0 * k * (1.0 - k))


# --- the moves --------------------------------------------------------------------------------------------

func _which(o: Dictionary, dashing: bool) -> String:
	var low := float(o.high) <= 0.55
	if low:
		return "hurdle"
	if _armed():  # (both hands are on the stick)
		return "stepon" if float(o.far) - float(o.near) > 0.8 else "hurdle"
	if dashing:
		return ["boxspin", "dive"][_turn % 2] if float(o.far) - float(o.near) < 1.5 else "dive"
	return ["vault", "kong", "stepon"][_turn % 3] if float(o.far) - float(o.near) > 0.8 else ["vault", "kong"][_turn % 2]


func _vault(o: Dictionary, dir: Vector3, how: String) -> bool:
	var at := player.global_position
	var end := at + dir * (float(o.far) + float(AFTER[how]))
	if not roof.clear(end):
		return false
	_turn += 1
	_turn_to(dir)
	player.state = D4Player.State.DASH
	player.state_time = 0.0
	player.velocity = Vector3.ZERO
	var high := float(o.high)
	var mid := (float(o.near) + float(o.far)) / 2.0
	var long := float(o.far) + float(AFTER[how])
	var m := {"clip": "pk/" + how, "secs": long / _f("over_speed"), "to": end, "box": o, "name": how, "hands": [], "cue": "dash_whoosh"}
	var side := dir.cross(Vector3.UP)  # to his right
	match how:
		"vault":
			var right := _turn % 2 == 0
			if not right:
				m.clip = "pk/vault_r"
			m.arc = maxf(high - 0.58, 0.28)
			m.hands = [_hand(at, dir, lerpf(float(o.near), mid, 0.7), high, side * (0.42 if right else -0.42)), 1 if right else 0, 0.2, 0.55]
		"kong":
			m.arc = maxf(high - 0.4, 0.38)
			m.hands = [_hand(at, dir, mid, high, side * 0.24), 1, 0.26, 0.52, _hand(at, dir, mid, high, side * -0.24)]
		"dive":
			m.arc = maxf(high - 0.3, 0.42)
			var d := lerpf(mid, float(o.far), 0.4)
			m.hands = [_hand(at, dir, d, high, side * 0.2), 1, 0.34, 0.6, _hand(at, dir, d, high, side * -0.2)]
		"stepon":
			m.arc = high + 0.02
			if _turn % 2 == 0:
				m.clip = "pk/stepon_r"
		"hurdle":
			m.arc = maxf(high - 0.4, 0.3)
			if _turn % 2 == 0:
				m.clip = "pk/hurdle_r"
		"boxspin":  # as in the alley (D19Runner._over): [part, up, on]
			m.secs = _f("spin_seconds")
			m.keys = [[0.0, 0.0, 0.0], [0.08, 0.2, mid * 0.3], [0.16, 0.66, mid - 0.45], [0.28, 0.8, mid + 0.1], [0.48, 0.78, mid + 0.95], [0.62, 0.62, mid + 1.5], [0.74, 0.36, mid + 2.0], [0.83, 0.14, mid + 2.4], [0.92, 0.0, maxf(mid + 2.7, long - 0.3)], [1.0, 0.0, long]]
			m.way = dir
			m.hands = [_hand(at, dir, mid + 0.45, high, side * 0.05), 1, 0.41, 0.54, _hand(at, dir, mid - 0.35, high, side * -0.12), 0.13, 0.31]
	_go(m)
	return true


func _hand(at: Vector3, dir: Vector3, d: float, high: float, off: Vector3) -> Vector3:
	return at + dir * d + off + Vector3.UP * high


func _turn_to(dir: Vector3) -> void:
	player._face(dir)


func _go(m: Dictionary) -> void:
	_m = m
	_t = 0.0
	_from = player.global_position
	_note(m.name)
	player.rig.play(m.clip, player.rig.length_of(m.clip) / float(m.secs), 0.0)
	if m.has("cue"):
		AudioCues.play(m.cue, randf_range(0.95, 1.08))


## One physics frame of the move; true when it is over.
func step(delta: float) -> bool:
	_t += delta
	var k := clampf(_t / float(_m.secs), 0.0, 1.0)
	var to: Vector3 = _m.to
	var p := _from.lerp(to, k)
	var up := float(_m.get("arc", 0.0)) * 4.0 * k * (1.0 - k)
	if _m.has("wall"):
		if k < 0.4:
			p = _from.lerp(_m.wall, smoothstep(0.0, 0.17, k))
			up = _f("wall_height") * smoothstep(0.05, 0.4, k)
		else:
			var q := (k - 0.4) / 0.6
			p = (_m.wall as Vector3).lerp(to, q)
			up = _f("wall_height") * (1.0 - q) + 1.7 * q * (1.0 - q)
	elif _m.has("keys"):
		var keys: Array = _m.keys
		var i := 0
		while i < keys.size() - 2 and k > float(keys[i + 1][0]):
			i += 1
		var part := (k - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0]))
		var got := []
		for c in [1, 2]:
			got.append(cubic_interpolate(keys[i][c], keys[i + 1][c], keys[maxi(i - 1, 0)][c], keys[mini(i + 2, keys.size() - 1)][c], part))
		up = maxf(got[0], 0.0)
		p = _from + (_m.way as Vector3) * float(got[1])
	if roof:
		player.global_position = Vector3(p.x, 0.0, p.z)
	else:  # the yard: he stops at a man, a wall or an auto
		var way := Vector3(p.x, 0.0, p.z) - player.global_position
		way.y = 0.0
		player.move_and_collide(way)
		player.global_position.y = 0.0
	_up(up)
	_hold(k)
	if k < 1.0:
		return false
	AudioCues.play("pk_land" if up_most() > 0.5 else "pk_step", randf_range(0.95, 1.05))
	stop()
	return true


## The hands on the obstacle: [place, hand (0 left, 1 right), from, to, the other's place, from, to].
func _hold(k: float) -> void:
	var h: Array = _m.get("hands", [])
	if h.is_empty():
		grip.holds = []
		return
	var at := [null, null]
	var on := [0.0, 0.0]
	var first := int(h[1])
	at[first] = player.to_local(h[0])
	on[first] = 1.0 if k > float(h[2]) and k < float(h[3]) else 0.0
	if h.size() > 4:
		at[1 - first] = player.to_local(h[4])
		var a := float(h[5]) if h.size() > 6 else float(h[2])
		var b := float(h[6]) if h.size() > 6 else float(h[3])
		on[1 - first] = 1.0 if k > a and k < b else 0.0
	grip.holds = [at[0], at[1], on[0], on[1]]


func up_most() -> float:
	return 1.0 if _m.has("wall") or _m.has("keys") else float(_m.get("arc", 0.0))


func stop() -> void:
	_m = {}
	grip.holds = []


func _up(y: float) -> void:
	player.rig.position.y = y
	_lifted = true


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var flying := player.state == D4Player.State.DASH or player.state == D4Player.State.DASH_IN
	if player.state != D4Player.State.DASH and moving():
		stop()  # (something else took him: beaten, a finisher)
	if _lifted and not flying:
		player.rig.position.y = move_toward(player.rig.position.y, 0.0, delta * 6.0)
		_lifted = player.rig.position.y > 0.0


func _nearest() -> float:
	var d := player.fight.nearest_driver(player.global_position) as Node3D
	return D4Player.flat_distance(d.global_position, player.global_position) if d else 99.0

class_name D22Walk
extends Node3D
## Draft 22, steps 1 and 2: Player 1 goes about in the palace (D22Palace): sneaking, sprinting,
## stairs, ladders and pipes, vaulting, climbing on things, jumping from roof to roof, falling.
## One button does what fits the place: `_find_action`. Camera as in D22Stealth ([d22_camera]).
## Numbers: [d22_walk], [d22_player]. Test scene: scenes/test/palace_walk.tscn (F6).

signal acting(action: Dictionary)          # just before he climbs, jumps, goes over something
signal fell                                 # deeper than anybody survives ([d22_walk] deadly)
signal noise(at: Vector3, metres: float)  # a landing the guards can hear

const R := 0.3
const TALL := 1.6
const GRAVITY := 17.0

var palace: D22Palace
var rig: D4Rig
var cam: Camera3D
var body: CharacterBody3D
var at: Vector3:
	get:
		return body.position
	set(v):
		body.position = v
var running := false
var run_on := false     # Draft 28: RUN is pressed: all parkour by himself (the stick pushed right through only sprints)
var busy := false       # on a ladder, over a thing, in a jump
var light := 0.0
var action := {}        # what the button would do: {kind, text, ...}
var stick := Vector2.ZERO  # tests
var keyboard := true
var sprint := false     # tests
var facing := Vector3(0, 0, -1)
var yaw := 0.0
var pitch := 0.0
var ui: CanvasLayer
var cover: D22Cover
var parkour: D22Parkour
var dive: D22Dive        # into the lake (null = no lake)
var chute: D22Chute      # the sniper's parachute (null = none)
var dodge: D22Dodge      # out of the way of bullets (null = off)
var streak: D22Streak
var enemies: Array = []  # guards (Node3D); near one of them he goes bent low by himself
var bent := false
var sprints := false     # Draft 28: RUN, or the stick (nearly) right through: ends the survival instinct (D22Instinct)
var fast := false        # at full speed on a roof or in the open, with RUN: parkour by himself
var quick := false       # Draft 28: the same speed, also by the stick alone: nothing by himself, JUMP does it
var hint: Label
var health := 1.0        # 0 .. 1; comes back after some seconds without a hit
var lights_at := Vector3.INF  # D22Sniper: the lamps there are the ones that shine
var tame := false        # Draft 33: in the school he climbs and vaults nowhere
var filmed := false      # D22Dive has the camera
var flying := false      # D22Chute: in the air, nobody sees him there
var far_view := 0.0      # the camera so far behind him (0 = as always)
var set_pieces := Callable()  # Draft 24 (D24Moves): ready-made parkour here; called with (does he do it by himself)
var extra := Callable()  # one more thing the blue button can do here: gives an action or {}
var scoped := false      # D22Sniper has the camera
var gun: D22Pistol        # null = there is none
var on_ladder := false   # (no light trails there)
var climb: D22Climb      # the moves up the tower, some with the friends (null = none)
var lift := 1.0           # Draft 24 (D24Jet): the boosters push him along when he runs
var super_: D35Sprint      # Draft 35: SUPER SPRINT (null = the store does not sell it here)
var fighting := false    # a shoot-out (D22Shootout): he does not bend low by himself

var _back := 3.0
var _up := 1.65
var _pivot := Vector3.ZERO
var _speed := 0.0
var posture: D28Posture      # Draft 28: how he carries himself
var _grip := 0.0             # Draft 28: how hard he pushes off (m/s2): grows, so that he does not start like a machine
var _punch := D28View.Punch.new()
var _peek := 0.0             # Draft 28: metres the camera goes outwards from the wall his hand is on
var _side := 0.5
var _open := false
var _jolt := 0.0
var _jolt_v := 0.0
var _pinch := 0.0
var _fov := 50.0
var _fall_from := -INF  # height where he left the ground
var _air := 0.0
var _noise := 0.0
var feet := D34Steps.Feet.new()      # Draft 34: when one of his feet comes down
var _scuffed := 0.0
var _untouched := 9.0
var _look_for := 0.0
var _straight := 0.0    # seconds he runs straight on at full speed
var _lights := 0.0
var _shape := CapsuleShape3D.new()
var _ball := SphereShape3D.new()
var _touch: TouchControls
var _act: TouchButton
var _act_text: Label
var _run: TouchButton
var _by_stick := false  # Draft 28: the wish comes from the stick on the screen
var limbs: D28Limbs     # Draft 28: hands on walls, feet on steps
var _lifted := 0.0      # Draft 28: metres the figure still is below (or above) him after a step
var _at_it := 0.0       # Draft 28: so long he walks against something low
var _rest := 0.0        # seconds the stick has been let go


static func _w(key: String) -> float:
	return float(Config.value("d22_walk", key))


static func _c(key: String) -> float:
	return float(Config.value("d22_camera", key))


static func _p(key: String) -> float:
	return float(Config.value("d22_player", key))


func begin(p: D22Palace, start: Vector3, look_yaw: float) -> void:
	palace = p
	cam = Camera3D.new()
	cam.environment = palace.air()
	cam.near = 0.08
	cam.far = _w("far_low" if D19Detail.low() else "far")
	cam.fov = _c("fov")
	add_child(cam)
	cam.make_current()
	body = CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = D22Palace.LAYER
	body.floor_max_angle = deg_to_rad(48.0)
	body.floor_snap_length = 0.35
	body.safe_margin = 0.02
	D28Solid.firm(body)      # Draft 42
	_shape.radius = R
	_shape.height = TALL
	_ball.radius = 0.17
	var c := CollisionShape3D.new()
	c.shape = _shape
	c.position.y = TALL / 2
	body.add_child(c)
	add_child(body)
	D28People.follow(body, self, func() -> bool: return busy or ui == null)
	rig = D4Rig.new()
	rig.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"), false, Config.value("humanoid", "player_trouser_color"))
	add_child(rig)
	D18Suit.wear(rig)
	D21Moves.give(rig)
	D22Moves.give(rig)
	await D19Moves.prepare(rig, get_tree())
	D19Moves.give(rig)
	D35Moves.give(rig)
	palace.shape_light(rig)
	_build_ui()
	parkour = D22Parkour.new()
	add_child(parkour)
	parkour.walk = self
	streak = D22Streak.on(self, rig, func() -> bool:
		return not on_ladder and (fast and _speed > D22Streak._k("from_speed") or busy and rig.current().begins_with("pk/")))
	cover = D22Cover.new()
	add_child(cover)
	cover.begin(self)
	D34Steps.ground = palace
	D34Steps.walker = self
	if palace.lake:
		dive = D22Dive.new()
		add_child(dive)
		dive.begin(self)
	limbs = D28Limbs.of(rig, body, D28Solid.TOUCH, D28Solid.STAND, _calm, func() -> Vector3: return facing * _speed)
	D28Gaze.crowd(self, rig, _calm)
	posture = D28Posture.of(rig, body, func() -> bool: return _calm() and not bent and not (gun and gun.carries()))
	put(start, look_yaw)


## Draft 28: he only walks or stands: no fight, no ladder, no jump, no cover, no gun in front of his eye.
func _calm() -> bool:
	return ui != null and not (super_ and super_.on and super_.v > 0.0 or busy or fighting or flying or filmed or scoped or on_ladder or cover.on or gun and gun.aiming)


## Draft 28: something low before him: up on it without breaking his stride ([d28_over] step).
func _step_up(go: Vector3) -> void:
	var d := go.normalized()
	var y := _floor(at + d * (R + 0.12), float(Config.value("d28_over", "step")) + 0.05, 0.0)
	if y < at.y + 0.03 or y > at.y + float(Config.value("d28_over", "step")) or not _fits(Vector3(at.x, y, at.z) + d * 0.08):
		return
	_lifted += at.y - y
	at = Vector3(at.x, y + 0.01, at.z) + d * 0.08


## Draft 28: he walks against a box or a railing up to his waist, with room behind it: over it by himself ([d28_over] vault).
func _low_thing(delta: float) -> Dictionary:
	if tame:
		return {}
	var wants := _wish()
	if not Config.has_value("d28_over", "enabled") or not bool(Config.value("d28_over", "enabled")) or not _calm() or bent or not body.is_on_floor() or _speed < 0.5 or wants.length() < 0.5 or wants.normalized().dot(facing) < 0.92:
		_at_it = 0.0
		return {}
	var h := _ray(at + Vector3.UP * 0.4, at + Vector3.UP * 0.4 + facing * (R + 0.32))
	if h.is_empty():
		_at_it = 0.0
		return {}
	_at_it += delta
	if _at_it < float(Config.value("d28_over", "after")) / (2.0 if running else 1.0):
		return {}
	_at_it = 0.0
	var o := _thing()
	var most: Array = Config.value("d28_over", "vault")
	if o.get("kind", "") != "vault" or o["top"] - at.y < float(most[0]) or o["top"] - at.y > float(most[1]) or absf((o["to"] as Vector3).y - at.y) > 0.6 or parkour.window_ahead(at, facing):
		return {}
	o["calm"] = not running      # (from a walk: a hand on it and over, nothing for show)
	return o


## Puts him somewhere at once.
func put(p: Vector3, look_yaw: float) -> void:
	at = p
	body.velocity = Vector3.ZERO
	yaw = look_yaw
	pitch = deg_to_rad(_c("tilt"))
	facing = Vector3.FORWARD.rotated(Vector3.UP, yaw)
	_pivot = at + Vector3.UP * _c("up")
	_fall_from = -INF
	_air = 0.0
	busy = false
	on_ladder = false
	_straight = 0.0
	cover.leave()
	rig.position = at
	rig.basis = Basis(Vector3.UP, yaw)


func level() -> int:
	return D22Routes.level_of(at.y)


# --- walking ----------------------------------------------------------------------------------------------------

static func level_of(p: Vector3) -> int:
	return clampi(roundi(p.y / D22Plan.STORY), 0, 2)


func _physics_process(delta: float) -> void:
	if ui == null:
		return
	light = move_toward(light, palace.light_at(at), delta * 5.0)
	if busy:
		if fighting and _run.latch and _run.held and _run._touch == -1 and gun and (gun.rush and gun.rush.on or gun.env and gun.env.on or gun.disarm and gun.disarm.on):
			_run.let_go()   # (after a kill he walks again, calm, until SPRINT is pressed anew)
		return
	if super_ and super_.step(delta):      # Draft 35: he goes by its rules
		return
	if gun and gun.aiming:
		gun.step(delta, _wish())
		return
	if cover.on:
		cover.step(delta, _wish())
	else:
		_step_walk(delta)
	if busy:
		return
	if fast and not tame and _speed > 6.0 and body.is_on_floor():  # at full speed over things by himself
		var o := parkour.over(2.4)
		if not o.is_empty() and D22Parkour.ripe(o) and parkour.outside(o["to"]):  # (never into a house by himself)
			busy = true
			await parkour.go_over(o)
			_after()
			return
	var by_himself := _automatic(delta)
	if by_himself.is_empty():
		by_himself = _low_thing(delta)
	if by_himself.is_empty():      # Draft 42
		by_himself = D42Solid.over(self, delta)
	if not by_himself.is_empty():
		_do(by_himself)
		return
	if limbs and limbs.mode == "":
		_anticipate()
	_look_for -= delta
	if _look_for <= 0.0:
		_look_for = 0.08
		_open = parkour.outside(at)
		_mind_guards()
		action = _find_action() if body.is_on_floor() or cover.on else {}
		cover.look_out()
		_act_text.text = str(action.get("text", "JUMP"))
		_act.visible = not (tame and action.is_empty())
		_act.modulate.a = 1.0 if not action.is_empty() else 0.3


## Draft 28: his hand is on its way to the ledge, the ladder or the door before he gets there ([d28_touch] early: seconds).
func _anticipate() -> void:
	if not Config.has_value("d28_touch", "early") or not _calm() or bent or _speed < 0.6 or action.is_empty():
		return
	var p := D28Ring.place(self, action)
	if p == Vector3.INF:
		return
	var to := (p - at) * Vector3(1, 0, 1)
	var near := facing.dot(to.normalized()) * _speed
	var t := (to.length() - R) / maxf(near, 0.01)
	if near < 0.5 or t > float(Config.value("d28_touch", "early")):
		return
	limbs.reach_out(get_parent_node_3d().to_global(p), action["kind"] in ["vault", "climb"], 1.0 - clampf(t / float(Config.value("d28_touch", "early")), 0.0, 1.0) * 0.6)


## What he does without a press while he sprints straight at it: over a gap to a roof, a balcony or a
## window, through a window, up on a thing, the moves of the tower ([d22_parkour] auto_*). {} = nothing.
func _automatic(delta: float) -> Dictionary:
	if tame:
		return {}
	var v := body.get_real_velocity()
	var wish := _wish()
	if not run_on or gun and not gun.fetch.is_empty() or not body.is_on_floor() or not D22Parkour.auto() or Vector2(v.x, v.z).length() < 3.6 and _straight == 0.0 and not (climb and climb.on_ledge()) or wish.length() < 0.7 or wish.normalized().dot(facing) < 0.95:
		_straight = 0.0
		return {}
	_straight += delta
	if _straight < D22Parkour._k("auto_after"):
		return {}
	if climb:
		var c := climb.offer(true)
		if not c.is_empty():
			return c
	if set_pieces.is_valid():
		var s: Dictionary = set_pieces.call(true)
		if not s.is_empty():
			return s
	if parkour.window_ahead(at, facing):
		var o := parkour.over(2.2)
		if not o.is_empty() and D22Parkour.ripe(o):
			return o
	if not fast:
		return {}
	if _floor(at + facing * 1.0, 0.6, 1.0) == -INF or _floor(at + facing * 1.45, 0.6, 1.0) == -INF:
		var g := parkour.gap()
		if parkour.sure(g):
			return g
	var t := _thing()
	if t.get("kind", "") == "climb" and (t["dir"] as Vector3).dot(facing) > 0.9 and at.distance_to(t["wall"]) < 0.85 and parkour.outside(t["to"]):
		return t
	return D37Rim.offer(self)


## Bent low only while a guard is close (and until he is a bit further away again).
func _mind_guards() -> void:
	var near := _p("crouch_near") + (_p("crouch_more") if bent else 0.0)
	bent = false
	if fighting:
		return
	for g: Variant in enemies:
		if is_instance_valid(g) and absf(g.position.y - at.y) < 3.0 and g.position.distance_to(at) < near:
			bent = true
			return


func _after() -> void:
	body.velocity = Vector3.ZERO
	_fall_from = -INF
	_air = 0.0
	busy = false


func _wish() -> Vector3:
	var v := stick
	_by_stick = v == Vector2.ZERO and _touch.move_vector != Vector2.ZERO
	if v == Vector2.ZERO:
		v = _touch.move_vector
	if v == Vector2.ZERO and keyboard:
		v = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if gun and not gun.fetch.is_empty():  # (on his way to ammunition that was tapped)
		if v == Vector2.ZERO:
			return gun.fetch_wish()
		gun.fetch = {}
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw).limit_length(1.0)


func _step_walk(delta: float) -> void:
	var way := _wish()
	var fetching := gun != null and not gun.fetch.is_empty()
	var ground := body.is_on_floor()
	_rest = _rest + delta if way.length() < 0.2 else 0.0
	if _run.latch and _run.held and _rest > 0.4 and _run._touch == -1:
		_run.let_go()
	run_on = (sprint or _run.held or (keyboard and Input.is_key_pressed(KEY_SHIFT)) or fetching and fighting and _p("fetch_runs") > 0.0) and way.length() > 0.2
	var push := D28Stick.push(way.length()) if _by_stick and not fetching else 0.0   # 0 = walks, 1 = sprints
	running = run_on or push > D28Stick.JOG
	sprints = run_on and not fetching or push >= 0.95
	fast = run_on and _open and not fetching
	quick = running and _open and not fetching
	var calm := _p("sneak") if bent else _p("walk")
	var want := (D22Parkour.speed() * D35Moves.f("open") if quick else _p("sprint")) if running else calm
	if running:
		want *= lift
	if _by_stick and D28Stick.on():     # Draft 28: so far pushed, so quick ([d28_stick])
		var length := maxf(way.length(), 0.05)
		want = want / length if run_on or push >= 1.0 else lerpf(calm, want if running else calm, push) / length if push > 0.0 else calm * maxf(length / D28Stick.f("walk_below"), 0.4) / length
	if dodge:
		want *= lerpf(1.0, D22Dodge._f("limp_run" if running else "limp_walk"), dodge.limps)
	var goal := want * way.length()
	if D28Posture.on():
		_grip = move_toward(_grip, 16.0 if quick else 14.0, D28Posture.f("jerk") * delta) if goal > _speed + 0.05 else D28Posture.f("push_off")
		_speed = move_toward(_speed, goal, delta * (_grip if goal > _speed else 16.0))
	else:
		_speed = move_toward(_speed, goal, delta * (16.0 if quick else 14.0))
	var brakes := false
	_scuffed -= delta
	var sharp := ground and _speed > 3.0 and _air == 0.0 and (way.length() < 0.12 or way.normalized().dot(facing) < -0.2)
	if sharp and _scuffed <= 0.0 and D34Steps.on():      # Draft 34: a sharp stop or turn
		_scuffed = 0.9
		D34Steps.scuff(at)
	var clip := "pal/low" if bent else "idle"
	if way.length() > 0.12:
		var k := 1.0 - exp(-(9.0 if running else 11.0) * delta)
		facing = Vector3.FORWARD.rotated(Vector3.UP, lerp_angle(atan2(-facing.x, -facing.z), atan2(-way.x, -way.z), k))
		clip = ("pk/sprint" if fast or _speed > 6.0 else D35Moves.jog()) if running else "pal/creep" if bent else "walk"
	elif D28Posture.on() and ground and _speed > 0.3 and not fighting:      # Draft 28: he needs a step to stop
		_speed = move_toward(_speed, 0.0, delta * maxf(D28Posture.f("stop"), _speed / 0.16))
		brakes = true
	else:
		_speed = 0.0
	var go := (facing if brakes else way.normalized()) * _speed
	if ground and go != Vector3.ZERO:
		go = _mind_the_edge(D42Solid.round_(self, go))
	if dodge:
		go += dodge.push(delta)
	body.velocity.x = go.x
	body.velocity.z = go.z
	if ground:
		body.velocity.y = -1.0
	else:
		body.velocity.y = maxf(body.velocity.y - GRAVITY * delta, -16.0)
	var before := at
	body.move_and_slide()
	_lifted = lerpf(_lifted, 0.0, 1.0 - exp(-11.0 * delta)) if absf(_lifted) > 0.002 else 0.0
	if ground and go != Vector3.ZERO and body.is_on_wall() and Config.has_value("d28_over", "enabled") and bool(Config.value("d28_over", "enabled")):
		_step_up(go)
	if dive and _in_the_lake():
		return
	var fallen := 0.0
	if body.is_on_floor():
		fallen = _fall_from - at.y if _fall_from > -INF else 0.0
		_fall_from = -INF
		_air = 0.0
	else:
		_fall_from = maxf(_fall_from, before.y)
		_air += delta
	if fallen > _w("deadly"):
		rig.position = at
		AudioCues.play("pk_land_heavy", 0.8)
		fell.emit()
		return
	if fallen > _w("roll_from"):
		rig.position = at
		_land(fallen)
		return
	if fallen > 0.6:
		D28Puff.at(self, body.global_position + Vector3.UP * 0.04, Vector3.UP, fallen > 1.5, false)
	if fallen > 0.25:
		touch_down(sqrt(2.0 * GRAVITY * fallen))
	if gun and _speed < 0.3 and gun.blind_clip() != "":
		clip = gun.blind_clip()
		facing = Vector3.FORWARD.rotated(Vector3.UP, gun.blind_yaw())
	elif gun and gun.face and gun.face.whole():      # (Draft 41: he shoots behind him: round, and backwards on)
		facing = Vector3.FORWARD.rotated(Vector3.UP, lerp_angle(atan2(-facing.x, -facing.z), gun.blind_yaw(), 1.0 - exp(-18.0 * delta)))
		clip = "pal/aim_go"
	if _air > 0.15:
		clip = "pk/leap"
	var went := Vector2(at.x - before.x, at.z - before.z).length()
	_noise -= went
	if D34Steps.on():
		var side := feet.seen(rig, went, delta) if _speed > 0.4 and _air == 0.0 else -1
		if side >= 0 and not bent:
			D34Steps.step(D34Steps.under(at), side, running)
	elif not bent and _noise <= 0.0 and _air == 0.0 and _speed > 0.5:
		_noise = 1.9 if quick else 1.15 if running else 0.78
		step_sound(1.12 if quick else 1.0)
	if fighting and gun and gun.rush and not gun.bare():
		clip = D22Rush.stance(clip)
	if rig.current() != clip:
		if clip != "pk/leap":
			rig.play(clip)
		elif rig.anim.assigned_animation != clip:  # (it plays once and stays)
			rig.play(clip, 1.0, 0.3)
	var pace: float = {"pk/sprint": D35Moves.f("sprint_pace"), D35Moves.jog(): D35Moves.jog_pace(), "pal/creep": D22Moves.PACE["creep"], "walk": 1.4, "rush/fight_go": D22Rush.PACE["fight_go"], "rush/rush": D22Rush.PACE["rush"]}.get(clip, 0.0)
	rig.anim.speed_scale = maxf(_speed / pace, 0.4) if pace > 0.0 else 1.0
	if clip == "pal/aim_go":
		rig.anim.speed_scale = -minf(_speed / float(D22Moves.PACE["aim_go"]), 2.4)
	rig.position = at + Vector3.UP * _lifted
	rig.rotation.y = atan2(-facing.x, -facing.z)


## Fell or walked into the lake: he swims out by himself.
func _in_the_lake() -> bool:
	if at.y > D22Lake.SURFACE or not D22Lake.over(at):
		return false
	var hard := body.velocity.y < -5.0
	if not hard and at.y > D22Lake.SURFACE - 0.7:
		return false
	busy = true
	if hard:
		_wet(dive.plunge.bind(clampf(-body.velocity.y / 16.0, 0.5, 1.0)))
	else:
		_wet(dive.wade)
	return true


func _wet(what: Callable) -> void:
	await what.call()
	_after()


## Bent low he stops at every edge; running only where it is too deep to jump down.
func _mind_the_edge(go: Vector3) -> Vector3:
	var deep := _w("deepest") if run_on and not (climb and climb.on_ledge()) else 1.0
	var d := go.normalized() * 0.42
	if _floor(at + d, 0.5, deep) > -INF:
		return go
	for part: Vector3 in [Vector3(go.x, 0, 0), Vector3(0, 0, go.z)]:  # along the edge
		if part.length() > 0.3 and _floor(at + part.normalized() * 0.42, 0.5, deep) > -INF:
			return part
	return Vector3.ZERO


## Low and dull ([d22_walk] step_pitch: lower = deeper).
static func step_sound(more := 1.0) -> void:
	if D34Steps.on():
		D34Steps.any(Vector3.INF, 1.0, more > 1.05)
		return
	AudioCues.play("footstep", _w("step_pitch") * more * randf_range(0.94, 1.06))


func _land(fallen: float) -> void:
	busy = true
	var hard := fallen > _w("hard_from")
	D28Puff.at(self, body.global_position + Vector3.UP * 0.04, Vector3.UP, true, false)
	_punch.hit(1.0 if hard else 0.6)
	rig.anim.speed_scale = 1.0
	AudioCues.play("pk_land_heavy" if hard else "pk_roll", randf_range(0.93, 1.06))
	D34Steps.land(at, sqrt(2.0 * GRAVITY * fallen))
	noise.emit(at, _w("land_heard") * (1.6 if hard else 1.0))
	rig.play("pk/roll", 1.15, 0.0)
	await _glide(at + facing * _room(at, facing, 2.6), 0.75, 0.0)
	busy = false


# --- feeling the place --------------------------------------------------------------------------------------------

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, D22Palace.LAYER)
	return get_world_3d().direct_space_state.intersect_ray(q)


## The height of the floor under `p`, at most `up` above and `down` below it; -INF = none.
func _floor(p: Vector3, up: float, down: float) -> float:
	var h := _ray(p + Vector3.UP * up, p + Vector3.DOWN * down)
	return h["position"].y if not h.is_empty() and h["normal"].y > 0.6 else -INF


var _chest: SphereShape3D
var _nudge := Vector3.ZERO
var _head_bone := -1


## Can he stand here?
func _fits(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform.origin = p + Vector3.UP * (TALL / 2 + 0.06)
	q.collision_mask = D22Palace.LAYER
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## So far (flat) somebody who stands at `p` must go to be out of the walls and frames; `wide` = half his body.
func out_of_walls(p: Vector3, wide := 0.24) -> Vector3:
	if _chest == null:
		_chest = SphereShape3D.new()
	_chest.radius = wide
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _chest
	q.collision_mask = D22Palace.LAYER
	var gone := Vector3.ZERO
	for i in 3:
		var pushed := false
		for y: float in [0.95, 1.45]:
			var c := p + gone + Vector3.UP * y
			q.transform.origin = c
			var h := get_world_3d().direct_space_state.get_rest_info(q)
			if h.is_empty():
				continue
			var d: Vector3 = (c - h["point"]) * Vector3(1, 0, 1)
			var n: Vector3 = h["normal"] * Vector3(1, 0, 1)
			if n.length() < 0.3:
				continue
			gone += n.normalized() * clampf(wide - d.length() + 0.005, 0.0, wide)
			pushed = true
		if not pushed:
			break
	return gone


## How far he can go that way on this height.
func _room(p: Vector3, d: Vector3, far: float) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform.origin = p + Vector3.UP * (TALL / 2 + 0.1)
	q.motion = d * far
	q.collision_mask = D22Palace.LAYER
	var k := get_world_3d().direct_space_state.cast_motion(q)
	var free: float = far * k[0] - 0.05
	while free > 0.1 and _floor(p + d * free, 0.6, 0.8) == -INF:  # (and not over an edge)
		free -= 0.2
	return maxf(free, 0.0)


func _find_action() -> Dictionary:
	if tame:
		return extra.call() if extra.is_valid() else {}
	if cover.on:  # out of cover only over it
		return _thing(-cover.normal)
	if climb:
		var c := climb.offer(false)
		if not c.is_empty():
			return c
	if set_pieces.is_valid():
		var s: Dictionary = set_pieces.call(false)
		if not s.is_empty():
			return s
	var a := _ladder()
	var rush := fast and Vector2(body.get_real_velocity().x, body.get_real_velocity().z).length() > 4.0
	if rush and a.get("kind", "") == "ladder" and not a["up"]:  # at full speed he jumps
		a = {}
	if a.is_empty() and extra.is_valid():
		a = extra.call()
	if a.is_empty() and quick:
		a = parkour.over(2.6)
		if not a.is_empty():
			a["text"] = str(Config.value("d22_walk", "text_over"))
		else:
			a = parkour.gap()
	if a.is_empty():
		a = _thing()
	if a.is_empty():
		a = _gap()
	if a.is_empty():      # the low wall of a roof with a deep drop behind it
		a = D37Rim.offer(self)
	if a.is_empty() and quick:
		a = parkour.hop()
	return a


func _ladder() -> Dictionary:
	for l: Dictionary in palace.ladders:
		var p: Vector3 = l["at"]
		if absf(p.x - at.x) > 1.6 or absf(p.z - at.z) > 1.6:
			continue
		var out: Vector3 = l["out"]
		var foot := p + out * 0.6
		var head := p - out * 0.6
		if absf(at.y - l["y0"]) < 0.8 and Vector2(at.x - foot.x, at.z - foot.z).length() < 1.0:
			return {"kind": "ladder", "text": str(Config.value("d22_walk", "text_up")), "ladder": l, "up": true}
		if absf(at.y - l["y1"]) < 0.8 and Vector2(at.x - head.x, at.z - head.z).length() < 1.0 and facing.dot(out) > -0.5:
			return {"kind": "ladder", "text": str(Config.value("d22_walk", "text_down")), "ladder": l, "up": false}
	return {}


## Something before him to go over or up on: a crate, a window, a low wall.
func _thing(ahead := facing) -> Dictionary:
	var hit := {}
	for h: float in [0.4, 0.75, 1.3]:
		hit = _ray(at + Vector3.UP * h, at + Vector3.UP * h + ahead * _w("feel"))
		if not hit.is_empty() and absf(hit["normal"].y) < 0.3:
			break
		hit = {}
	if hit.is_empty():
		return {}
	var d := -(hit["normal"] as Vector3)
	d.y = 0.0
	d = d.normalized()
	if d.dot(ahead) < 0.5:
		return {}
	var wall := Vector3(hit["position"].x, at.y, hit["position"].z)
	var top := _floor(wall + d * 0.12, _w("climb"), 0.0)
	if top == -INF or top < at.y + 0.3:
		return {}
	var high := top - at.y
	# Over it, when it is thin and there is a place behind.
	if high < 1.4:
		for far: float in [0.75, 1.0, 1.35, 1.7]:
			var over := wall + d * far
			var y := _floor(over, 0.5, _w("deepest"))
			if y == -INF:
				continue
			if y < at.y - 0.3 and D37Rim.on(self) and not parkour._wide(Vector3(over.x, y, over.z), d):      # (not down on a thin beam)
				continue
			if y < top - 0.25 and _fits(Vector3(over.x, maxf(y, at.y), over.z)) and _ray(Vector3(wall.x, top + 0.35, wall.z) - d * 0.3, Vector3(over.x, top + 0.35, over.z)).is_empty():
				return {"kind": "vault", "text": str(Config.value("d22_walk", "text_over")), "to": Vector3(over.x, maxf(y, at.y), over.z), "top": top, "dir": d, "wall": wall}
	var on := Vector3(wall.x, top, wall.z) + d * 0.42
	if _floor(on, 0.3, 0.3) > -INF and _fits(on):
		return {"kind": "climb", "text": str(Config.value("d22_walk", "text_up")), "to": on, "dir": d, "wall": wall, "high": high}
	return {}


## A gap before him, and the best place beyond it; or a way down.
func _gap() -> Dictionary:
	var edge := INF
	for i in range(1, 9):
		if _floor(at + facing * i * 0.3, 0.6, 1.0) == -INF:
			edge = i * 0.3
			break
	if edge == INF:
		if running and not quick and _room(at, facing, 3.2) > 3.0:
			return {"kind": "jump", "text": str(Config.value("d22_walk", "text_jump")), "to": at + facing * 2.9, "flat": true}
		return {}
	if not _ray(at + Vector3.UP * 1.0, at + Vector3.UP * 1.0 + facing * (edge + 0.3)).is_empty():
		return {}
	var best := {}
	var worth := -INF
	for turn: float in [0.0, 0.2, -0.2, 0.42, -0.42]:
		var d := facing.rotated(Vector3.UP, turn)
		var deep := INF
		for i in range(2, int(_w("jump") / 0.25) + 1):
			var p := at + d * i * 0.25
			var y := _floor(p, 1.0, _w("deepest"))
			deep = minf(deep, y)
			if y == -INF or y < at.y - 1.5 and deep > y - 1.0:  # (what lies right under the edge is no other side)
				continue
			if deep > at.y - 1.0:
				continue
			var to := Vector3(p.x, y, p.z) + d * 0.45
			var v := (y - at.y) * 2.0 - i * 0.25 * 0.6 - absf(turn) * 3.0
			if v > worth and y > at.y - 4.9 and _floor(to, 0.3, 0.3) > -INF and _fits(to) and _clear_arc(at, to) and (not D37Rim.on(self) or parkour._wide(to, d)):      # (not on a thin beam)
				worth = v
				best = {"kind": "jump", "text": str(Config.value("d22_walk", "text_jump")), "to": to, "flat": false}
	if not best.is_empty() and (running or at.y - (best["to"] as Vector3).y < 2.0):
		return best
	var y := _floor(at + facing * (edge + 0.35), 0.0, _w("deepest"))
	if y > -INF and _fits(Vector3(at.x, y, at.z) + facing * (edge + 0.35)):
		return {"kind": "jump", "text": str(Config.value("d22_walk", "text_drop")), "to": Vector3(at.x, y, at.z) + facing * (edge + 0.35), "flat": false}
	return best


func _clear_arc(a: Vector3, b: Vector3) -> bool:
	var last := a + Vector3.UP * 0.9
	for i in range(1, 7):
		var q := _arc(a, b, i / 6.0) + Vector3.UP * 0.9
		if not _ray(last, q).is_empty():
			return false
		last = q
	return true


## A real throw: only its beginning and the pull of the ground decide the way.
static func _arc(a: Vector3, b: Vector3, k: float) -> Vector3:
	return D22Parkour.throw(a, b, _airborne(a, b), k)


## So long he is in the air.
static func _airborne(a: Vector3, b: Vector3) -> float:
	var up := b.y - a.y
	var t := maxf(Vector2(b.x - a.x, b.z - a.z).length() / 6.4, 0.56)
	if up > 0.0:
		return maxf(t, 0.3 + sqrt(2.0 * up / D22Parkour.PULL))
	return maxf(t, 0.18 + sqrt(-2.0 * up / D22Parkour.PULL))


## Down on his feet at so many m/s: the knees give way (D22Legs), the picture sinks a little.
func touch_down(speed: float) -> void:
	D22Legs.of(self).take(speed)
	jolt(clampf(speed * 0.02, 0.0, 0.16))
	D34Steps.land(at, speed)


# --- the moves ----------------------------------------------------------------------------------------------------

func act() -> void:
	if busy or ui == null or not (body.is_on_floor() or cover.on):
		return
	if gun and gun.aiming:
		if gun.shield and gun.shield.guard:
			return
		gun.aim(false)
		if busy:
			return
	action = _find_action()
	if not action.is_empty():
		_do(action)


func _do(a: Dictionary) -> void:
	action = a
	cover.leave()
	busy = true
	_straight = 0.0
	acting.emit(a)
	rig.anim.speed_scale = 1.0
	if dive and a["kind"] in ["jump", "leap"] and D22Lake.share(a["to"]) < 1.12 and at.y > D22Lake.TOP + 2.0 and not a.get("window", {}).has("at"):  # from a roof into the lake, where it is deep
		var to: Vector3 = a["to"]
		while D22Lake.share(to) > 0.62:
			to = to.move_toward(D22Lake.MID, 0.2)
		await dive.fall(to)
		_after()
		return
	match a["kind"]:
		"ladder":
			await _climb_ladder(a["ladder"], a["up"])
		"vault":
			await _vault(a)
		"climb":
			await _climb(a)
		"jump":
			await _jump(a)
		"leap":
			await parkour.leap(a)
		"over":
			await parkour.go_over(a)
		"chute", "do":
			await (a["do"] as Callable).call()
	_speed = maxf(_speed, D22Parkour.speed() * 0.85 if quick else 0.0) if running else 0.0
	_after()


func _face(d: Vector3) -> void:
	facing = d
	var tw := create_tween()
	var goal := atan2(-d.x, -d.z)
	tw.tween_method(func(k: float) -> void: rig.rotation.y = lerp_angle(rig.rotation.y, goal, k), 0.2, 1.0, 0.15)


## Moves him in `t` seconds; `bow` = so much higher in the middle.
func _glide(to: Vector3, t: float, bow: float) -> void:
	var from := at
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float) -> void:
		at = from.lerp(to, k) + Vector3.UP * bow * 4.0 * k * (1.0 - k)
		rig.position = at, 0.0, 1.0, t)
	await tw.finished


func _climb_ladder(l: Dictionary, up: bool) -> void:
	var out: Vector3 = l["out"]
	var on: Vector3 = l["at"] + out * _w("ladder_off")
	var low := Vector3(on.x, l["y0"] + 0.05, on.z)
	var high := Vector3(on.x, l["y1"] - 1.0, on.z)
	var top: Vector3 = Vector3(l["at"].x, l["y1"], l["at"].z) - out * 0.75
	AudioCues.play("hit_cloth", 1.1)
	on_ladder = true
	streak.clear()
	_face(-out)
	if up:
		await _glide(low, 0.2, 0.0)
	else:
		rig.play("pk/hang")
		await _glide(Vector3(on.x, l["y1"], on.z), 0.35, 0.1)
		rig.play("pk/pipe")
		await _glide(high, 0.3, 0.0)
	rig.play("pk/pipe", _w("ladder_speed") / 1.9)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var a := at
	var b := high if up else low
	var step := [0.0]
	tw.tween_method(func(k: float) -> void:
		at = a.lerp(b, k)
		rig.position = at
		if absf(at.y - step[0]) > 0.62:
			step[0] = at.y
			step_sound(1.15), 0.0, 1.0, absf(b.y - a.y) / _w("ladder_speed"))
	await tw.finished
	if up:
		rig.play("pk/mantle", 1.0, 0.55)
		await _glide(Vector3(at.x, l["y1"], at.z), 0.22, 0.0)
		await _glide(top, 0.24, 0.0)
	else:
		await _glide(Vector3(l["at"].x, l["y0"], l["at"].z) + out * 0.7, 0.15, 0.0)
		AudioCues.play("pk_land", 1.0)
	on_ladder = false


func _vault(a: Dictionary) -> void:
	var d: Vector3 = a["dir"]
	_face(d)
	var wall: Vector3 = a["wall"]
	var fast := running
	var o := {} if a.get("calm", false) else parkour.over(1.6)
	if o.get("how", "on") != "on":
		await parkour.go_over(o)
		return
	await _glide(Vector3(wall.x, at.y, wall.z) - d * 0.45, 0.06 if fast else 0.14, 0.0)
	rig.play("pk/vault", 1.7 if fast else 1.35, 0.1)
	AudioCues.play("hit_cloth", 1.05)
	var over := Vector3(wall.x, maxf(a["top"] - 0.35, at.y), wall.z) + d * 0.15
	var t := 0.24 if fast else 0.32
	if limbs:      # a hand on it
		limbs.pivot(Vector3(wall.x, a["top"], wall.z) + d * 0.1 + d.cross(Vector3.UP) * 0.2, t * 1.25)
	await _glide(over, t, 0.0)
	await _glide(a["to"], t, 0.0)
	touch_down(3.4)


func _climb(a: Dictionary) -> void:
	var d: Vector3 = a["dir"]
	var to: Vector3 = a["to"]
	_face(d)
	await _glide(Vector3(a["wall"].x, at.y, a["wall"].z) - d * 0.42, 0.1, 0.0)
	var big: bool = a["high"] > 1.45
	rig.play("pk/mantle", 1.25, 0.27 if big else 0.6)
	AudioCues.play("grab_grunt" if big else "hit_cloth", 1.0)
	await _glide(Vector3(at.x, to.y - 0.1, at.z), 0.42 if big else 0.2, 0.0)
	await _glide(to, 0.22, 0.05)


func _jump(a: Dictionary) -> void:
	var from := at
	var to: Vector3 = a["to"]
	var d := Vector3(to.x - from.x, 0, to.z - from.z)
	var far := d.length()
	_face(d.normalized())
	var down := from.y - to.y
	var t := _airborne(from, to)
	if not running:  # from standing he sinks into his knees first
		rig.play("pk/gather", 1.6, 0.0)
		await get_tree().create_timer(0.14).timeout
	var skip := 0.12 if running else 0.0   # (the clip ends when he is down)
	rig.play("pk/leap", (rig.length_of("pk/leap") - skip) / t, skip)
	AudioCues.play("dash_whoosh", 1.0)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float) -> void:
		at = _arc(from, to, k)
		rig.position = at, 0.0, 1.0, t)
	await tw.finished
	if down > _w("roll_from"):
		AudioCues.play("pk_roll", 1.0)
		noise.emit(at, _w("land_heard"))
		rig.play("pk/roll", 1.25, 0.0)
		await _glide(at + facing * _room(at, facing, 2.4), 0.7, 0.0)
	else:
		AudioCues.play("pk_land", randf_range(0.93, 1.06))
		touch_down(D22Parkour.PULL * t / 2.0 + down / t)
		var on := minf(_room(at, facing, 1.5), 1.5) if running else 0.0
		if on > 0.5:  # and on he runs out of it
			rig.play("pk/recover", rig.length_of("pk/recover") / 0.34, 0.0)
			await _glide(at + facing * on, on / 5.2, 0.0)


func jolt(much: float, pinch := 0.0) -> void:
	_jolt_v += much * 22.0
	_pinch = maxf(_pinch, pinch)
	if much > 0.1:
		_punch.hit(clampf(much * 2.5, 0.3, 1.0))


# --- the camera ------------------------------------------------------------------------------------------------------

func look(d: Vector2) -> void:
	if gun:
		d *= gun.calm()
		_untouched = 0.0
		if gun.face and d.length() > 1.5:
			gun.face.let_go()
		if gun.nudge(d * _c("drag")):
			return
	yaw -= d.x * _c("drag")
	pitch = clampf(pitch - d.y * _c("drag"), deg_to_rad(-60.0), deg_to_rad(32.0))
	_untouched = 0.0


## How much of the way the camera (a small ball) gets.
func _ball_way(a: Vector3, move: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _ball
	q.transform.origin = a
	q.motion = move
	q.collision_mask = D22Palace.LAYER
	return get_world_3d().direct_space_state.cast_motion(q)[0]


## His head bends forward: at a wall his body is drawn so far back that it does not go in. He himself stays where he is.
func _head_off_the_wall(delta: float) -> void:
	if busy or flying or on_ladder or cover.on or not body.is_on_floor():
		_nudge = Vector3.ZERO
		return
	var want := Vector3.ZERO
	var sk := rig.skeleton
	if _head_bone < 0:
		_head_bone = sk.find_bone(D4Rig.B + "Head")
	var head := (sk.global_transform * sk.get_bone_global_pose(_head_bone)).origin - rig.global_position
	var flat := Vector3(head.x, 0, head.z)
	if flat.length() > 0.12:
		var d := flat.normalized()
		var from := at + Vector3.UP * head.y
		var h := _ray(from, from + d * (flat.length() + 0.14))
		if not h.is_empty():
			want = -d * minf(flat.length() + 0.14 - from.distance_to(h["position"]), 0.3)
	_nudge = _nudge.lerp(want, 1.0 - exp(-18.0 * delta))
	if want == Vector3.ZERO and _nudge.length() < 0.004:
		_nudge = Vector3.ZERO
	else:
		rig.position = at + _nudge + Vector3.UP * _lifted


func _process(delta: float) -> void:
	if ui == null or scoped or filmed:
		return
	_head_off_the_wall(delta)
	if gun and gun.env and gun.env.on:  # (the world is slowed, he and the camera are not)
		delta /= maxf(Engine.time_scale, 0.02)
	delta = minf(delta, 0.1)
	_untouched += delta
	var aim := gun.blend if gun else 0.0
	if D28View.on() and (TouchControls.looking or bent or cover.on):      # (a thumb rests on the right side; he sneaks, peeks)
		_untouched = 0.0
	if _untouched > (D28View.f("recenter") if D28View.on() else _c("alone")) and _speed > 0.5 and not busy and aim == 0.0:
		var off := wrapf(atan2(-facing.x, -facing.z) - yaw, -PI, PI)
		if absf(off) < 2.4:
			yaw += clampf(off * 1.6, -1.0, 1.0) * deg_to_rad(_c("follow")) * (2.0 if fast else 1.0) * delta
		pitch = move_toward(pitch, deg_to_rad(_c("tilt")), delta * 0.25)
	_up = lerpf(_up, cover.eye() if cover.on else _c("up_bent") if bent and not running and not busy else _c("up"), 1.0 - exp(-5.0 * delta))
	var turn := Basis(Vector3.UP, yaw)
	var mid := gun.face.k if gun and gun.face else 0.0      # (Draft 41: behind him, a little higher, so that one sees both)
	var up := (lerpf(_up, gun.up(), aim) if gun else _up) + 0.35 * mid * (1.0 - aim)
	_pivot = _pivot.lerp(at + Vector3.UP * up, 1.0 - exp(-_c("soft") * (4.0 if super_ and super_.on else 1.0) * delta))
	if aim > 0.0:  # (in slow motion too he is there in a third of a second)
		_pivot.y = lerpf(_pivot.y, at.y + up, aim)
	# From inside his own body outwards, so that it never starts behind a wall.
	var from := at + Vector3.UP * minf(up, 1.3)
	from += (_pivot - from) * _ball_way(from, _pivot - from)
	var beside := _c("side")
	if D28View.on():
		var out := 0.0
		if limbs:      # his hand is on a wall: the camera looks out past him
			out = (float(limbs.hand[0]) - float(limbs.hand[1])) * D28View.f("peek") * (1.0 - limbs.brace) + signf(D28View.shoulder) * limbs.brace * D28View.f("peek")
		_peek = lerpf(_peek, out, 1.0 - exp(-4.0 * delta))
		beside = beside * D28View.shoulder + _peek
	_side = lerpf(_side, cover.side() if cover.on else beside, 1.0 - exp(-5.0 * delta))
	var side := turn.x * (lerpf(_side, gun.side() * (D28View.shoulder if D28View.on() and not cover.on else 1.0), aim) if gun else _side) * (1.0 - gun.pick_k if gun else 1.0) * (1.0 - (D41Face.f("middle") * mid * (1.0 - aim) if mid > 0.0 else 0.0))
	from += side * _ball_way(from, side)
	var all := Basis.from_euler(Vector3(pitch, yaw, 0))
	var far := fast and running
	var long := _c("fast_back") if far else _c("back") * (_c("run_back") if running else 1.0)
	if far_view > 0.0:
		long = far_view
	var free := maxf(long * _ball_way(from, all.z * long), 0.02)
	_back = free if free < _back else lerpf(_back, free, 1.0 - exp(-4.0 * delta))
	var behind := _back
	if aim > 0.0:
		var near := gun.back()
		behind = lerpf(_back, maxf(near * _ball_way(from, all.z * near), 0.02), aim)
	cam.position = from + all.z * behind
	rig.visible = behind > 0.5
	palace.rim.basis = Basis.from_euler(Vector3(deg_to_rad(-14.0), yaw + 1.9, 0))
	# A landing or a snap into cover pushes it; it swings back.
	var left := minf(delta, 0.1)
	while left > 0.0:  # (in small steps: in one long one the spring would fly off)
		var s := minf(left, 0.008)
		_jolt_v += (-_jolt * 260.0 - _jolt_v * 19.0) * s
		_jolt += _jolt_v * s
		left -= s
	_pinch = move_toward(_pinch, 0.0, delta * 28.0)
	cam.position.y -= _jolt * minf(_back, 1.0)
	cam.basis = all * Basis(Vector3.BACK, _jolt * 0.16)
	if gun and gun.recoil:
		cam.basis *= Basis(Vector3.RIGHT, gun.recoil.nod())
	if D28View.on():
		var knock := _punch.turn()
		cam.basis *= Basis(Vector3.RIGHT, knock.x) * Basis(Vector3.BACK, knock.y)
		_fov = lerpf(_fov, _c("fast_fov") if flying else _c("fov") + D28View.fov_add(clampf(_speed / 6.5, 0.0, 1.0) if running else 0.0, bent or _speed > 0.3 and not running), 1.0 - exp(-D28View.f("fov_quick") * delta))
	else:
		_fov = lerpf(_fov, _c("fast_fov") if far or flying else _c("fov") + (_c("run_fov") if running else 0.0), 1.0 - exp(-4.0 * delta))
	cam.fov = _fov - _pinch + (super_.flash._k * D35Sprint.f("wide") if super_ else 0.0)
	if aim > 0.0:
		cam.fov = rad_to_deg(2.0 * atan(lerpf(tan(deg_to_rad(_fov / 2.0)), tan(deg_to_rad(gun.fov() / 2.0)), aim)))
	_lights += delta
	if _lights > 0.05:
		palace.step_lights(lights_at if lights_at != Vector3.INF else at + turn * Vector3(0, 0, -5.0), _lights)
		_lights = 0.0


# --- the screen --------------------------------------------------------------------------------------------------------

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 38
	add_child(ui)
	_touch = TouchControls.new()
	ui.add_child(_touch)
	_touch.look_dragged.connect(look)
	_act = _button("JUMP", 190.0, Color(0.2, 0.42, 0.62), Vector2(-270, -270), act)
	_act_text = _act.find_children("*", "Label", true, false)[0]
	_run = _button(str(Config.value("d22_player", "sprint_text")), 140.0, Color(0.2, 0.5, 0.28), Vector2(-440, -200), func() -> void: pass)
	_run.latch = bool(Config.value("d22_player", "sprint_stays"))
	D28View.Swap.on_screen(ui)
	hint = Label.new()
	AudioCues.hints(hint)
	hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = 40
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 30)
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 8)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hint)


func _button(text: String, size: float, color: Color, offset: Vector2, on_press: Callable) -> TouchButton:
	var b := TouchButton.new()
	b.setup(text, size, color)
	for side: String in ["left", "right", "top", "bottom"]:
		b.set("anchor_" + side, 1.0)
	b.offset_left = offset.x
	b.offset_top = offset.y
	b.offset_right = offset.x + size
	b.offset_bottom = offset.y + size
	b.pressed.connect(on_press)
	ui.add_child(b)
	return b


func _unhandled_key_input(event: InputEvent) -> void:
	if scoped:
		return
	if keyboard and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_SPACE:
		act()
	elif keyboard and event.pressed and not event.echo and event.is_action_pressed("block"):
		cover.press()  # (with the pistol raised: D22Cover lowers it first)

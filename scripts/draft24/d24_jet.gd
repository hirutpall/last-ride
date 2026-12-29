class_name D24Jet
extends Node3D
## Draft 24: flying with what JETPACK ROBOTICS sells (D24Robotics): "pack" = JETPACK (a big one on his back), "advanced" =
## ADVANCED JETPACK (nothing on his back, boosters in palms and soles, very fast). JET (J) starts and lands.
##   hover   upright; stick = where to, UP / DOWN
##   boost   (held, SHIFT) head first where he looks; stick left/right turns, UP / DOWN climb and dive, stick back brakes
##   TRICK   (F) flying parkour: corkscrew, barrel rolls, loop, flips, kick off a wall (`_trick`); low over the ground by himself
##   land    from high up he drops and comes down on one knee and a fist
## Head first at full speed into the ground: `_splat`, GAME OVER. No higher than a little over the tower of the sniper.
## In the air he is a ball (R) round his waist, so whatever way up he is nothing of him goes into a wall.
## On foot with the advanced one: small blasts at the parkour moves, not while he only runs (`_on_foot`, `pushed_off`).
## Numbers and words: [d24_jet], one list per kind [pack, advanced].

signal started
signal landed(hard: bool)
signal died

enum State { NONE, RISE, AIR, DOWN, SLAM, DEAD }

const SKY := 1 << 14        # what is only solid for somebody who flies (D24Island.air_body)
const R := 0.92
const WAIST := 0.95

var watch: D24Watch
var walk: D22Walk
var island: D24Island
var _wear_b: Control       # on / off, under the instinct
var kind := ""              # what he wears: "", "pack", "advanced"
var state := State.NONE
var v := Vector3.ZERO
var dir := Vector3.FORWARD  # where his head goes
var boosting := false
var trick := ""             # the move he does now
var last_trick := ""        # tests
var last_hit := 0.0
var fire: D24Fire
var rush: D23Rush
var ui: CanvasLayer
# tests:
var stick := Vector2.ZERO
var hold_boost := false
var hold_up := false
var hold_down := false

var homing := Vector3.INF     # Draft 30: LAND over the sea or outside the town: there he flies by himself

var _home_t := 0.0
var _home_most := 0.0
var _home_fine := false
var _parts: Array = []
var _touch: TouchControls
var _boost: TouchButton
var _up: TouchButton
var _down: TouchButton
var _trick_b: TouchButton
var _jet_b: TouchButton       # on the walking screen (Draft 28: UP, on the left; [d28_jet] left = false: JET on the right)
var wing: D28Wing             # Draft 28: the rebels fly with him
# Draft 28: a trial ([d28_jet] trial_*): worn without having bought it; the clock runs from the first lift-off.
var trial := ""
var trial_left := 0.0
var _trial_on := false
var _trial_out := 0.0         # so long he has been brought down already
var _trial_ui: CanvasLayer
var _trial_text: Label
var _info: Label
var _alarm: Label
var _big: Label
var _small: Label
var _glow: Control
var _t := 0.0
var _trick_t := 0.0
var _trick_len := 1.0
var _axis := Vector3.ZERO
var _roll := 0.0
var _q := Quaternion.IDENTITY
var _ball := SphereShape3D.new()
var _shape: CollisionShape3D
var _cam_at := Vector3.ZERO
var _fov := 60.0
var _bank := 0.0
var _calm := 9.0            # seconds since he turned the picture
var _was_boost := false
var _hurt_t := 0.0
var _puff := 0.0
var _wall := {}
var _was_v := Vector3.ZERO
var _thrust := 0.0
var _slam_from := 0.0
var _drop_from := 0.0
var _clip := ""
var _warn := 0.0
var _shake := 0.0
var _show := ""             # the move that is explained just now
var _show_t := 0.0
var _limit_said := 0.0
var _trick_text: Label
var _aside := 0.0            # how far the camera is in the view of the wall kick
var _side_view := Basis()
var _rested := 0.0           # until the next explanation (real seconds)
var _shown := {}             # move -> how often it was explained since he put it on


func f(key: String) -> float:
	var x: Variant = Config.value("d24_jet", key)
	return float(x[1 if kind == "advanced" else 0]) if x is Array else float(x)


static func _s(key: String) -> String:
	return str(Config.value("d24_jet", key))


static func allowed() -> bool:
	return Config.has_value("d24_jet", "enabled") and bool(Config.value("d24_jet", "enabled"))


## As high as his feet may come.
static func ceiling() -> float:
	return D22Tower.top() + float(Config.value("d24_jet", "above_tower"))


static var owned_now := 0    # how many he has (D24Map asks every frame)

static func owned() -> Array:
	var a: Array = D24Save.value("jets", [])
	owned_now = a.size()
	return a


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	island = w.island
	w.jet = self
	D24JetPoses.give(walk.rig)
	_ball.radius = R
	_shape = CollisionShape3D.new()
	_shape.shape = _ball
	_shape.position.y = WAIST
	_shape.disabled = true
	walk.body.add_child(_shape)
	rush = D23Rush.new()
	add_child(rush)
	rush.make(walk.rig)
	rush._lamp.visible = false
	rush.hide_all()
	_make_ui()
	if D28Wing.on() and watch.story:
		wing = D28Wing.new()
		add_child(wing)
		wing.begin(self)
	walk.acting.connect(func(a: Dictionary) -> void:
		if kind == "advanced" and str(a.get("kind", "")) in ["jump", "leap", "climb", "vault", "over"]:
			_foot_blast())
	var k := str(D24Save.value("jet", ""))
	if k in owned():
		wear(k)


static func left_on() -> bool:
	return Config.has_value("d28_jet", "left") and bool(Config.value("d28_jet", "left"))


static func trials() -> bool:
	return Config.has_value("d28_jet", "trials") and bool(Config.value("d28_jet", "trials"))


## Has he had his one try with this kind?
static func tried(k: String) -> bool:
	return k in (D24Save.value("jets_tried", []) as Array)


## The store: put on for one try; not his, not kept when the game is closed.
func try_out(k: String) -> bool:
	if not trials() or tried(k) or k in owned() or state != State.NONE:
		return false
	wear(k, true)
	print("[D24Jet] trial of %s (d24_jet.gd try_out; [d28_jet] trial_seconds)" % k)
	return true


## "" = takes it off.
func wear(k: String, as_trial := false) -> void:
	if state != State.NONE:
		return
	trial = k if as_trial else ""
	trial_left = float(Config.value("d28_jet", "trial_seconds")) if as_trial else 0.0
	_trial_on = false
	_trial_out = 0.0
	if _trial_ui:
		_trial_ui.visible = false
	if wing:     # (the rebels always wear the same as he)
		wing.dress(k)
	D24JetModels.off(_parts)
	_parts = []
	if fire:
		fire.queue_free()
		fire = null
	kind = k
	owned()
	if not as_trial:
		D24Save.put("jet", k)
		if k != "":
			D24Save.put("jet_last", k)
	if _wear_b:
		_wear_b.queue_redraw()
	walk.lift = 1.0
	_jet_b.visible = k != ""
	if k == "":
		return
	_parts = D24JetModels.on(walk.rig, k)
	fire = D24Fire.new()
	add_child(fire)
	fire.make(walk.rig, k == "advanced", _parts[0] if k == "pack" else null)
	_jet_b.modulate = Color(1, 1, 1, 1)
	if k == "advanced":
		walk.lift = f("foot_speed")
	print("[D24Jet] he wears: %s (d24_jet.gd wear; [d24_jet])" % k)


func on() -> bool:
	return state != State.NONE


## How high his feet are over what is below him (INF: nothing within 150 m).
func height() -> float:
	var y := _under(walk.at)
	return walk.at.y - y if y > -INF else INF


# --- off and down --------------------------------------------------------------------------------------------------------------

func can_start() -> bool:
	return kind != "" and state == State.NONE and not walk.busy and not walk.filmed and walk.ui.visible and not walk.on_ladder and not walk.scoped and not watch.sniper._down and not _talking() and watch.garage.driving == null and not get_tree().paused


## Draft 27: the round button under the survival instinct: takes the jetpack off and puts it on again (the one worn last;
## the store changes to the other). Only there when he owns one.
func change() -> void:
	var has := owned()
	if has.is_empty() or state != State.NONE or walk.busy or walk.filmed or watch.sniper._down or watch.garage.driving:
		AudioCues.play("reply_timeout", 1.0)
		return
	var last := str(D24Save.value("jet_last", has[-1]))
	AudioCues.play("cloth_change", 1.1)
	wear("" if kind != "" else last if last in has else str(has[-1]))
	watch.sniper.say(_s("on_text") if kind != "" else _s("off_text"))


func _make_wear() -> void:
	_wear_b = D35Icon.new()
	_wear_b.name = "WearJet"
	var s := D22Map._m("size")
	_wear_b.position = D35Icon.at(walk, "jet", Vector2(40 + s + 6, 40 + s * 0.62 + 108))
	_wear_b.size = Vector2.ONE * 104.0
	_wear_b.draw.connect(_draw_wear)
	_wear_b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
			_wear_b.accept_event()
			change())
	walk.ui.add_child(_wear_b)


## Two tanks with a flame under them; orange = on his back, grey = off.
func _draw_wear() -> void:
	var c := _wear_b.size / 2
	var yes := kind != ""
	var col := Color(1.0, 0.55, 0.14) if yes else Color(0.62, 0.67, 0.72)
	_wear_b.draw_circle(c, 46.0, Color(0, 0, 0, 0.55))
	_wear_b.draw_arc(c, 46.0, 0, TAU, 40, col, 4.0, true)
	for x: float in [-11.0, 11.0]:
		var m := c + Vector2(x, -6)
		_wear_b.draw_line(m + Vector2(0, -13), m + Vector2(0, 11), col, 15.0)
		_wear_b.draw_circle(m + Vector2(0, -13), 7.5, col)
		if yes:
			_wear_b.draw_colored_polygon(PackedVector2Array([m + Vector2(-7, 15), m + Vector2(7, 15), m + Vector2(0, 33)]), Color(1.0, 0.86, 0.4))
	if not yes:
		_wear_b.draw_line(c + Vector2(-27, 27), c + Vector2(27, -27), Color(1.0, 0.3, 0.2), 5.0, true)


## (Draft 29: in Gauhati there is no story and nobody goes with him.)
func _talking() -> bool:
	return watch.story != null and watch.story.talking


func _mates() -> Array:
	return watch.story.mates if watch.story else []


## The JET button.
func press() -> void:
	if state == State.NONE:
		if can_start():
			start()
	elif state == State.AIR:
		land()


func start() -> void:
	if _cast(walk.at + Vector3.UP * 0.9, Vector3.UP * f("room"), 0.3) < 0.98:
		watch.sniper.say(_s("no_room"))
		AudioCues.play("reply_timeout", 1.0)
		return
	var running := walk.running and walk._speed > 4.0 and walk.body.is_on_floor()
	walk.busy = true
	walk.cover.leave()
	if walk.gun:
		walk.gun.drop_all()
	if watch.instinct:
		watch.instinct.off()
	if walk.streak:
		walk.streak.clear()
	walk.rig.position = walk.at
	walk.rig.in_air = true       # (D4Rig would push him "out of the ground", whatever way his head points)
	state = State.RISE
	_t = 0.0
	dir = walk.facing
	v = walk.facing * walk._speed if running else Vector3.ZERO
	_was_boost = false
	boosting = false
	trick = ""
	_thrust = 0.0
	_q = Quaternion(Basis(Vector3.UP, atan2(-walk.facing.x, -walk.facing.z)))
	_roll = 0.0
	_bank = 0.0
	_calm = 9.0
	_warn = 0.0
	_hurt_t = 0.0
	_cam_at = walk.cam.position
	_fov = walk.cam.fov
	walk.filmed = true
	walk.ui.visible = false
	ui.visible = true
	for b: TouchButton in [_boost, _up, _down]:
		b.let_go()
	var b := walk.body
	b.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	b.collision_mask = D22Palace.LAYER | SKY
	if island.shore:
		b.add_collision_exception_with(island.shore)
	_ball.radius = 0.32
	_shape.disabled = false
	(b.get_child(0) as CollisionShape3D).disabled = true
	if wing:
		wing.start()
	else:
		for m in _mates():
			m.begin_script()
			m.rig.play("idle")
	if trial != "" and not _trial_on:
		_trial_on = true
		var had: Array = (D24Save.value("jets_tried", []) as Array).duplicate()
		had.append(trial)
		D24Save.put("jets_tried", had)
	_keep_finger.call_deferred()
	_play("rise" if running else "load", 1.0)
	AudioCues.play("jet_start", 0.8 if kind == "advanced" else 1.05)
	AudioCues.play("jet_loop", 0.7)
	AudioCues.play("sc_wind", 0.6)
	_sound()
	if running:                      # out of the run: straight up and ahead
		_t = f("load")
		v += Vector3.UP * 4.0
		_kick_off()
	if watch.garage.people:
		watch.garage.people.scare(walk.at, 7.0, false)
	started.emit()
	print("[D24Jet] off with %s at %s (d24_jet.gd start; [d24_jet] load, rise)" % [kind, str(walk.at.snapped(Vector3.ONE * 0.1))])


func _kick_off() -> void:
	_play("rise", 1.0)
	fire.burst([0, 1, 2, 3], 1.5)
	fire.ring(walk.at + Vector3.UP * 0.15, Vector3.UP, f("ring") * 1.2, 0.55)
	rush.hit(0.8 if kind == "advanced" else 0.4)
	rush.puff(walk.at, 1.6 if kind == "advanced" else 1.1)
	AudioCues.play("pool_boom" if kind == "advanced" else "dash_whoosh", 0.8)


## Goes down here; over the sea and too close to the shore there is nothing to stand on.
func land() -> void:
	if state != State.AIR or trick != "":
		return
	if homing != Vector3.INF:      # (pressed again: he steers himself)
		homing = Vector3.INF
		return
	if not _solid_below() or not island.is_town(walk.at):
		_bring_home()
		return
	state = State.DOWN
	_t = 0.0
	_drop_from = height()
	boosting = false
	_done_show("land")


## Draft 30: nothing to stand on here: by himself to the nearest road, over the houses, and down there ([d24_jet] home_*).
func _bring_home() -> void:
	homing = island.landing_near(walk.at)
	_home_t = 0.0
	_home_fine = false
	_home_most = Vector2(homing.x - walk.at.x, homing.z - walk.at.z).length() / f("home_speed") * 1.6 + 16.0
	boosting = false
	_boost.let_go()
	watch.sniper.say(_s("home_text"))
	_done_show("land")
	print("[D24Jet] to the nearest road at %s, %.0f m (d24_jet.gd _bring_home; [d24_jet] home_speed)" % [str(homing.snapped(Vector3.ONE * 0.1)), homing.distance_to(walk.at)])


## A free place on that road (its houses, lamps, vehicles are only solid when he is near).
func _spot(p: Vector3) -> Vector3:
	for ring in 11:
		for k in 1 if ring == 0 else 8:
			var q := p + Vector3(ring * 1.6, 0, 0).rotated(Vector3.UP, TAU * k / 8.0)
			var y := _under(Vector3(q.x, maxf(walk.at.y, p.y + 12.0), q.z))
			if absf(y - p.y) < 1.2 and _well_inside(q) and walk._fits(Vector3(q.x, y, q.z)):
				return Vector3(q.x, y, q.z)
	return p


## (and two steps round it too: he does not come down to the centimetre)
func _well_inside(q: Vector3) -> bool:
	for d: Vector2 in [Vector2(0, 0), Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5)]:
		if island.out_there(q.x + d.x, q.z + d.y) >= 0.93:
			return false
	return true


func _home(delta: float) -> void:
	_home_t += delta
	var to := (homing - walk.at) * Vector3(1, 0, 1)
	var far := to.length()
	if _home_t > _home_most:      # (caught somewhere: where he stood last)
		print("[D24Jet] did not get to the road (d24_jet.gd _home)")
		throw_out()
		return
	if far < 70.0 and not _home_fine:
		_home_fine = true
		homing = _spot(homing)
		return
	if far < 1.0:
		state = State.DOWN
		_t = 0.0
		_drop_from = height()
		boosting = false
		return
	var way := to / far
	var free := _cast(_middle(), way * minf(clampf(v.length() * 1.5, 8.0, 70.0), far), R * 1.15)
	var fast := clampf(far * 0.75, 2.0, f("home_speed"))
	var up := 0.0
	if free < 1.0:
		up = f("climb") * 2.0
		fast *= clampf(free - 0.15, 0.0, 1.0)
	elif walk.at.y < f("home_high") and far > 40.0:
		up = f("climb") * 1.4
	if walk.at.y > ceiling() - 1.0:
		up = minf(up, 0.0)
	v = v.lerp(way * fast + Vector3.UP * up, 1.0 - exp(-3.0 * delta))
	boosting = far > 90.0 and free >= 1.0 and v.length() > f("hover") * 1.2
	_was_boost = boosting
	dir = _towards(dir, way, 3.0 * delta)
	_thrust = 0.8
	if far > 5.0 and _calm > 1.0:
		walk.yaw = lerp_angle(walk.yaw, atan2(-way.x, -way.z), 1.0 - exp(-2.5 * delta))
		walk.pitch = lerpf(walk.pitch, -0.12, 1.0 - exp(-2.0 * delta))
	_was_v = v
	_move(delta)


func _solid_below() -> bool:
	return island.out_there(walk.at.x, walk.at.z) < 0.935 and _under(walk.at) > -0.3


## At once, wherever he is (shot down, a scene begins): he stands on what is below him, else at the last safe place.
func throw_out() -> void:
	if state == State.NONE:
		return
	var p := walk.at
	var y := _under(p)
	if y > -INF and island.out_there(p.x, p.z) < 0.935:
		p.y = y
	else:
		p = watch.safe["at"]
	_stop(p)


func _stop(p: Vector3) -> void:
	state = State.NONE
	homing = Vector3.INF
	trick = ""
	boosting = false
	v = Vector3.ZERO
	var b := walk.body
	b.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	b.collision_mask = D22Palace.LAYER
	if island.shore:
		b.remove_collision_exception_with(island.shore)
	_shape.disabled = true
	(b.get_child(0) as CollisionShape3D).disabled = false
	fire.power = 0.0
	fire.trail = 0.0
	rush.hide_all()
	rush._lamp.visible = false
	ui.visible = false
	_end_show()
	D17GameSpeed.clear("d24_jet")
	for cue: String in ["jet_loop", "sc_wind", "sc_eng_low"]:
		AudioCues.stop(cue)
	walk.ui.visible = true
	walk.filmed = false
	walk.rig.anim.speed_scale = 1.0
	walk.rig.in_air = false
	walk.put(p, walk.yaw)
	walk.rig.play("idle")
	island.fog(0.0)
	walk.cam.far = D22Walk._w("far_low" if D19Detail.low() else "far")
	for m in _mates():
		m.scripted = false
	if watch.story:
		watch.story.place_mates()
	if wing:
		wing.land()


# --- every step ------------------------------------------------------------------------------------------------------------------

func _wish() -> Vector2:
	if _trial_on and trial_left <= 0.0 and state == State.AIR:    # (brought back over land)
		var home: Vector3 = Basis(Vector3.UP, walk.yaw).inverse() * ((watch.safe["at"] as Vector3) - walk.at)
		return Vector2(home.x, home.z).normalized()
	var s := stick
	if s == Vector2.ZERO:
		s = _touch.move_vector
	if s == Vector2.ZERO and walk.keyboard:
		s = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return s


func _key(k: Key) -> bool:
	return walk.keyboard and Input.is_key_pressed(k)


func _physics_process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	if _trial_on:
		_step_trial(delta)
	if state == State.NONE:
		_wear_b.visible = owned_now > 0
		_on_foot(delta)
		return
	if state in [State.DEAD]:
		return
	_t += delta
	walk._fall_from = -INF
	match state:
		State.RISE:
			_rise(delta)
		State.AIR:
			_fly(delta)
		State.DOWN:
			_go_down(delta)
		State.SLAM:
			_slam(delta)
	if state in [State.NONE, State.DEAD]:
		return
	_ram()
	_dust(delta)
	_pose(delta)


func _rise(delta: float) -> void:
	_ball.radius = move_toward(_ball.radius, R, delta * 1.6)
	if _t < f("load"):
		_thrust = _t / f("load")
		_shake = 0.6 * _thrust
		v = Vector3.ZERO
		return
	if _clip == "load":
		_kick_off()
	_thrust = 1.4
	var k := (_t - f("load")) / f("rise_seconds")
	v = v.lerp(Vector3.UP * f("rise") + dir * v.dot(dir) * 1.0, 1.0 - exp(-5.0 * delta))
	_move(delta)
	if k >= 1.0:
		state = State.AIR
		_t = 0.0
		_explain("boost")


func _fly(delta: float) -> void:
	var s := _wish()
	var up := (1.0 if hold_up or _up.held or _key(KEY_SPACE) else 0.0) - (1.0 if hold_down or _down.held or _key(KEY_Q) else 0.0)
	var want := hold_boost or _boost.held or _key(KEY_SHIFT)
	if _trial_on and trial_left <= 0.0:
		want = false
		up = 0.4 if not _solid_below() and walk.at.y < 12.0 else 0.0
	if homing != Vector3.INF:
		if want:      # (BOOST: he steers himself again)
			homing = Vector3.INF
		else:
			_home(delta)
			return
	if s.y > 0.75 and boosting and trick == "":        # stick pulled back: he brakes
		want = false
		_boost.let_go()
	_hurt_t = maxf(_hurt_t - delta, 0.0)
	if _hurt_t > 0.0:
		want = false
	boosting = want
	if boosting and not _was_boost:
		_begin_boost()
	elif not boosting and _was_boost and v.length() > f("hover") * 1.3:
		AudioCues.play("jet_end", 0.9)
		_shake = 0.7
	_was_boost = boosting
	if trick != "":
		_step_trick(delta)
	elif boosting:
		walk.yaw -= s.x * deg_to_rad(f("steer")) * delta
		walk.pitch = clampf(walk.pitch + up * deg_to_rad(f("nose")) * delta, deg_to_rad(-84.0), deg_to_rad(80.0))
		if absf(s.x) > 0.2 or up != 0.0:
			_calm = 0.0
		elif _calm > f("level_after"):
			walk.pitch = move_toward(walk.pitch, 0.0, deg_to_rad(12.0) * delta)
		var look := _look()
		dir = _towards(dir, look, deg_to_rad(f("turn")) * delta)
		var top := f("top") * (1.0 + f("dive_more") * maxf(-dir.y, 0.0) - 0.25 * maxf(dir.y, 0.0))
		var fast := move_toward(maxf(v.dot(dir), 0.0), top, f("push") * delta * (2.2 if v.length() < top * 0.5 else 1.0))
		var aside := v - dir * v.dot(dir)      # (what is left of the old way: he drifts)
		v = dir * fast + aside * exp(-f("grip") * delta)
		_thrust = 1.0
		_done_show("boost")
	else:
		var turn := Basis(Vector3.UP, walk.yaw)
		var goal := turn * Vector3(s.x, 0, s.y) * f("hover") + Vector3.UP * up * f("climb")
		v = v.lerp(goal, 1.0 - exp(-(f("brake") if v.length() > f("hover") * 1.2 else f("soft")) * delta))
		dir = _towards(dir, turn * Vector3.FORWARD, 5.0 * delta)
		_thrust = 0.42 + 0.3 * maxf(up, 0.0) + 0.12 * s.length()
	_edges(delta)
	_was_v = v
	_move(delta)
	_see_walls()
	_mind_the_ground(delta)
	if state == State.AIR and not boosting and trick == "" and up < 0.0 and height() < 0.35 and _solid_below():   # (DOWN until his feet touch)
		_down_softly()


func _look() -> Vector3:
	return Basis.from_euler(Vector3(walk.pitch, walk.yaw, 0)) * Vector3.FORWARD


static func _towards(a: Vector3, b: Vector3, most: float) -> Vector3:
	var x := a.angle_to(b)
	if x < 0.0001:
		return b
	if x > 3.1:
		b = b.rotated(Vector3.UP, 0.2)
	return a.slerp(b, minf(most / x, 1.0)).normalized()


func _begin_boost() -> void:
	_t = 1.0
	dir = _look()
	fire.burst([0, 1, 2, 3], 1.5)
	fire.ring(_middle() - dir * 0.6, dir, f("ring"), 0.5)
	rush.hit(f("jolt"))
	if kind == "advanced":
		rush.wave(_middle(), 5.0)
	v += dir * f("top") * f("shove")
	_shake = 1.0
	AudioCues.play("jet_start", 0.75 if kind == "advanced" else 1.0)
	AudioCues.play("dash_whoosh", 0.6)


## Up to the ceiling, not far out over the sea, never under water.
func _edges(delta: float) -> void:
	_limit_said = maxf(_limit_said - delta, 0.0)
	var roof := ceiling()
	if walk.at.y > roof - 6.0 and v.y > 0.0:
		var k := clampf((roof - walk.at.y) / 6.0, 0.0, 1.0)
		v.y = minf(v.y, f("top") * k)
		if dir.y > 0.1 and boosting:
			walk.pitch = lerpf(walk.pitch, 0.0, 1.0 - exp(-4.0 * (1.0 - k) * delta))
		if k < 0.35 and _limit_said <= 0.0:
			_limit_said = 8.0
			watch.sniper.say(_s("too_high"))
	if walk.at.y > roof:
		walk.at.y = roof
	var far := island.out_there(walk.at.x, walk.at.z)
	if far > f("sea"):
		var home := ((island.middle() - walk.at) * Vector3(1, 0, 1)).normalized()
		var k := clampf((far - f("sea")) * 8.0, 0.0, 1.0)
		var out := -v.dot(home)
		if out > 0.0:
			v += home * out * k
		walk.yaw = lerp_angle(walk.yaw, atan2(-home.x, -home.z), 1.0 - exp(-3.0 * k * delta))
		if _limit_said <= 0.0:
			_limit_said = 8.0
			watch.sniper.say(_s("too_far"))
	if far > 0.98:
		var low := f("over_sea") + 0.35
		if walk.at.y < low + 3.0 and v.y < 0.0:
			if v.y < -f("top") * 0.55 and walk.at.y < low + v.y * -0.03:
				_splash(-v.y)
			v.y *= clampf((walk.at.y - low) / 3.0, 0.0, 1.0)
			if boosting and walk.pitch < 0.0:
				walk.pitch = lerpf(walk.pitch, 0.04, 1.0 - exp(-6.0 * delta))
		if walk.at.y < low:
			walk.at.y = low


## Into the sea head first: it is water, but at this speed it hurts.
func _splash(speed: float) -> void:
	if _hurt_t > 0.0:
		return
	_hurt_t = 0.8
	rush.hit(1.4)
	AudioCues.play("pool_splash", 0.8)
	AudioCues.play("pool_boom", 0.9)
	for k in 3:
		rush.puff(walk.at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 2.2)
	v = Vector3(v.x * 0.2, f("climb"), v.z * 0.2)
	walk.pitch = 0.1
	_boost.let_go()
	watch.sniper.hurt(0.25, "shot_text")
	last_hit = speed


func _move(delta: float) -> void:
	var b := walk.body
	b.velocity = v
	b.move_and_slide()
	for i in b.get_slide_collision_count():
		var c := b.get_slide_collision(i)
		for n in c.get_collision_count():
			_touched(c.get_position(n), c.get_normal(n), c.get_collider(n))
			if state == State.DEAD:
				return
	v = b.velocity if b.get_slide_collision_count() > 0 else v


func _touched(at: Vector3, n: Vector3, _what: Object) -> void:
	var into := -_was_v.dot(n)
	if state != State.AIR or into < 1.0 or trick == "kick" or homing != Vector3.INF:
		return
	last_hit = into
	if n.y > 0.6 and boosting and _was_v.length() > f("top") * f("deadly_speed") and dir.dot(Vector3.DOWN) > f("deadly_nose"):
		_splat(at, n)
		return
	if into < f("top") * 0.22 or _hurt_t > 0.0:
		return
	# He scrapes along, or bounces off with a blow.
	_hurt_t = f("dazed")
	trick = ""
	_boost.let_go()
	rush.hit(1.0)
	rush.chips(at, "stone", 1.0)
	rush.puff(at, 1.2)
	AudioCues.play("car_crash_2", 1.2)
	_shake = 1.0
	v = (_was_v - n * _was_v.dot(n)) * 0.25 + n * 5.0 + Vector3.UP * 2.0
	_start_trick("tumble", f("dazed"))
	watch.sniper.hurt(clampf(into / f("top") * f("bump"), 0.05, 0.4), "shot_text")


## In time to the ground he is told to pull up.
func _mind_the_ground(delta: float) -> void:
	_warn = maxf(_warn - delta, 0.0)
	if not boosting or trick == "loop" or v.y > -4.0 or island.out_there(walk.at.x, walk.at.z) > 1.0:
		return
	var way := v * f("warn")
	var k := _cast(_middle(), way, R * 0.8)
	if k < 1.0 and dir.y < -f("deadly_nose") * 0.8:
		if _warn <= 0.0:
			AudioCues.play("heavy_warning", 1.5)
		_warn = 0.3


## The nearest wall beside or before him, for the kick.
func _see_walls() -> void:
	if trick != "":
		return
	_wall = {}
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	var m := _middle()
	var least := f("wall_reach")
	for a: float in [0.0, 0.7, -0.7, PI / 2, -PI / 2]:
		var d := flat.rotated(Vector3.UP, a)
		var h := _hit(m, m + d * f("wall_reach") * (1.6 if a == 0.0 else 1.0))
		if not h.is_empty() and absf(h["normal"].y) < 0.35 and m.distance_to(h["position"]) < least * (1.6 if a == 0.0 else 1.0):
			# (it must be a wall, not a post)
			var up := _hit(m + Vector3.UP * 0.7, m + Vector3.UP * 0.7 + d * f("wall_reach") * 1.8)
			var low := _hit(m - Vector3.UP * 0.7, m - Vector3.UP * 0.7 + d * f("wall_reach") * 1.8)
			if up.is_empty() or low.is_empty():
				continue
			var mid := m.distance_to(h["position"])      # (and flat, or his feet would be in it)
			if absf((m + Vector3.UP * 0.7).distance_to(up["position"]) - mid) > 0.1 or absf((m - Vector3.UP * 0.7).distance_to(low["position"]) - mid) > 0.1:
				continue
			least = m.distance_to(h["position"]) / (1.6 if a == 0.0 else 1.0)
			_wall = h
	_trick_text.text = _s("text_kick") if not _wall.is_empty() else _s("text_trick")
	if not _wall.is_empty():
		_explain("kick")


func _down_softly() -> void:
	state = State.SLAM
	_t = 0.0
	_slam_from = 0.0
	walk.at.y = _under(walk.at)
	var better: Vector3 = island.stand_at(walk.at)      # (not on the rim of a roof)
	if better != Vector3.INF and better.distance_to(walk.at) < 1.6:
		walk.at = better
	_touch_down(false)


func _go_down(delta: float) -> void:
	var h := height()
	if h == INF or not _solid_below():
		if homing != Vector3.INF:      # (he is over the road already: down there)
			_stop(homing)
			return
		state = State.AIR
		watch.sniper.say(_s("no_ground"))
		return
	var hard := kind == "advanced" and _drop_from > f("slam_from")
	var s := _wish()
	var flat := Basis(Vector3.UP, walk.yaw) * Vector3(s.x, 0, s.y) * f("hover") * 0.6
	var foot := homing      # Draft 30: over a roof he comes down beside tank, stairs and rim
	if foot == Vector3.INF and h < 9.0:
		foot = island.stand_at(walk.at)
	if foot != Vector3.INF:
		flat = flat * (0.0 if homing != Vector3.INF or h < 4.0 else 0.6) + ((foot - walk.at) * Vector3(1, 0, 1) * 3.0).limit_length(5.0)
	var down := -f("drop") if hard else -minf(f("sink"), 1.2 + h * 1.6)
	if foot != Vector3.INF and h < 3.0 and island is D29City and D38Houses.on() and ((foot - walk.at) * Vector3(1, 0, 1)).length() > 1.0:
		down = 0.0      # (over a tin roof: first beside it)
	v = v.lerp(Vector3(flat.x, down, flat.z), 1.0 - exp(-(2.6 if hard else 4.0) * delta))
	_thrust = (0.1 if hard and h > 7.0 else 1.5) if hard else 0.75
	_was_v = v
	_move(delta)
	if state != State.DOWN:
		return
	if height() < 0.2 + absf(v.y) * delta or walk.body.get_slide_collision_count() > 0 and _t > 0.3 and walk.at.y - _under(walk.at) < 1.2:
		var y := _under(walk.at)
		walk.at = Vector3(walk.at.x, y, walk.at.z)
		var better: Vector3 = island.stand_at(walk.at)
		if better != Vector3.INF and better.distance_to(walk.at) < 1.6:
			walk.at = better
		state = State.SLAM
		_t = 0.0
		_slam_from = 1.0 if hard else 0.0
		_touch_down(hard)
	elif _t > 12.0 + _drop_from / f("sink"):
		homing = Vector3.INF
		state = State.AIR


func _touch_down(hard: bool) -> void:
	v = Vector3.ZERO
	dir = Basis(Vector3.UP, walk.yaw) * Vector3.FORWARD
	_q = Quaternion(Basis(Vector3.UP, walk.yaw))
	AudioCues.play("jet_end")      # Draft 34: the engines go out
	D34Steps.land(walk.at, 12.0 if hard else 0.0)
	if not hard:
		_play("load", -1.0)
		walk.rig.anim.play("jet/load", 0.12, 1.4)
		walk.rig.anim.seek(0.24)
		AudioCues.play("pk_land", 0.9)
		rush.puff(walk.at, 1.0)
		rush.hit(0.25)
		return
	walk.rig.anim.play("jet/slam", 0.04, 1.0)
	_clip = "slam"
	AudioCues.play("pool_boom", 0.7)
	AudioCues.play("pk_land_heavy", 0.6)
	rush.hit(2.0)
	rush.wave(walk.at + Vector3.UP * 0.4, 9.0)
	fire.ring(walk.at + Vector3.UP * 0.12, Vector3.UP, 13.0, 0.7, Color(1.0, 0.75, 0.45))
	fire.burst([0, 2, 3], 1.4)
	for a in 4:
		rush.puff(walk.at + Vector3(1.1, 0, 0).rotated(Vector3.UP, a * PI / 2), 1.7)
	rush.chips(walk.at + Vector3.UP * 0.1, "stone", 1.5)
	_crack(walk.at)
	walk.noise.emit(walk.at, 25.0)
	if watch.garage.people:
		watch.garage.people.scare(walk.at, 12.0, false)
	for g in watch.guards:
		if g.alive() and not g.held and g.position.distance_to(walk.at) < f("slam_reach"):
			_throw(g)


func _slam(_delta: float) -> void:
	_thrust = 0.0
	var hard := _slam_from > 0.0
	if _t > (1.0 if hard else 0.3):
		var p := walk.at
		_stop(p)
		landed.emit(hard)
		print("[D24Jet] down at %s, %s (d24_jet.gd _slam; [d24_jet] drop, sink, slam_from)" % [str(p.snapped(Vector3.ONE * 0.1)), "hard" if hard else "softly"])


## Cracks in the ground where the fist came down; they fade.
func _crack(at: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in 11:
		var a := TAU * k / 11.0 + randf_range(-0.2, 0.2)
		var p := Vector3.ZERO
		var w := 0.07
		for j in 4:
			var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(0.25, 0.6)
			var s := (q - p).cross(Vector3.UP).normalized()
			var w2 := w * 0.6 if j < 3 else 0.0
			for x: Vector3 in [p - s * w, q - s * w2, p + s * w, p + s * w, q - s * w2, q + s * w2]:
				st.add_vertex(x)
			p = q
			w = w2
			a += randf_range(-0.5, 0.5)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.01, 0.01, 0.012, 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at + Vector3.UP * 0.02
	add_child(m)
	var tw := m.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(mat, "albedo_color:a", 0.0, 2.0)
	tw.tween_callback(m.queue_free)


func _throw(g: D22Sentry) -> void:
	if g.rig == null:
		g.make()
	g.show_him(true)
	AudioCues.play("fin_grab", 0.8)
	watch.pistol.kill(g, false)


## Mafia men he flies into.
func _ram() -> void:
	if v.length() < f("ram"):
		return
	for g in watch.guards:
		if g.alive() and not g.held and g.position.distance_squared_to(walk.at) < 4.0 and absf(g.position.y - walk.at.y) < 1.7:
			_throw(g)
			rush.hit(0.7)
			AudioCues.play("car_crash_2", 1.5)


# --- the moves -------------------------------------------------------------------------------------------------------------------------

func do_trick() -> void:
	if state != State.AIR or trick != "" or _hurt_t > 0.0:
		return
	var s := _wish()
	if not _wall.is_empty():
		_kick()
	elif boosting:
		if absf(s.x) > 0.45:
			_start_trick("barrel_r" if s.x > 0.0 else "barrel_l", 0.62)
		elif s.y > 0.3 and _room_for_loop():
			_start_trick("loop", TAU * f("loop") / maxf(v.length(), f("top") * 0.6))
			_axis = dir.cross(Vector3.UP).normalized()
		else:
			_start_trick("corkscrew", 0.85)
	elif absf(s.x) > 0.45:
		_start_trick("side_r" if s.x > 0.0 else "side_l", 0.75)
	else:
		_start_trick("back" if s.y > 0.3 else "front", 0.7)
	_done_show("trick")


func _start_trick(what: String, secs: float) -> void:
	trick = what
	last_trick = what
	_trick_t = 0.0
	_trick_len = secs
	if what == "tumble":
		return
	fire.burst([0, 1, 2, 3], 1.4)
	fire.ring(_middle(), dir if boosting else Vector3.UP, f("ring") * 0.8, 0.4)
	rush.hit(0.45)
	AudioCues.play("dash_whoosh", 0.8)
	AudioCues.play("jet_start", 1.2)
	var side := Basis(Vector3.UP, walk.yaw).x
	match what:
		"barrel_r", "barrel_l":
			v += side * f("dodge") * (1.0 if what == "barrel_r" else -1.0)
		"side_r", "side_l":
			v += side * f("dodge") * 0.8 * (1.0 if what == "side_r" else -1.0) + Vector3.UP * 3.0
		"front", "back":
			v += Vector3.UP * 6.5 + dir * (3.0 if what == "front" else -3.0)
		"corkscrew":
			v += dir * f("top") * 0.18


func _room_for_loop() -> bool:
	var r := f("loop")
	return walk.at.y + 2.0 * r < ceiling() - 2.0 and _cast(_middle(), Vector3.UP * 2.0 * r, R) > 0.98 and _cast(_middle() + dir * r, Vector3.UP * 2.0 * r, R) > 0.98 and _cast(_middle(), dir * r * 1.2, R) > 0.98


## Feet to the wall, down on them, and off again: away from the wall and on.
func _kick() -> void:
	var n: Vector3 = _wall["normal"]
	var at: Vector3 = _wall["position"]
	_axis = n
	_start_trick("kick", 0.95)
	var spot := at + n * (R + 0.03) - Vector3.UP * WAIST
	_wall = {"from": walk.at, "spot": spot, "n": n, "along": (v - n * v.dot(n)).limit_length(f("top"))}
	_done_show("kick")


func _step_trick(delta: float) -> void:
	_trick_t += delta
	var k := clampf(_trick_t / _trick_len, 0.0, 1.0)
	_thrust = 1.35
	match trick:
		"loop":
			dir = dir.rotated(_axis, TAU / _trick_len * delta)
			v = dir * maxf(v.length(), f("top") * 0.6)
		"kick":
			var n: Vector3 = _wall["n"]
			if k < 0.2:
				var goal := (_wall["from"] as Vector3).lerp(_wall["spot"], smoothstep(0.0, 1.0, k / 0.2))
				v = (goal - walk.at) / maxf(delta, 0.001)
				v = v.limit_length(f("top"))
				if k + delta / _trick_len >= 0.2:
					AudioCues.play("pk_land_heavy", 1.0)
					rush.hit(0.9)
					rush.chips(walk.at + Vector3.UP * WAIST - n * R, "stone", 0.8)
			elif k < 0.42:
				v = Vector3.ZERO
				_thrust = 0.3
			else:
				if _thrust > 0.0 and v.length() < 1.0:
					dir = ((_wall["along"] as Vector3).normalized() * 0.55 + n * 0.75 + Vector3.UP * 0.35).normalized()
					v = dir * f("top") * 0.8
					fire.burst([0, 1, 2, 3], 1.5)
					fire.ring(_middle() - n * 0.5, n, f("ring") * 1.3, 0.5)
					rush.hit(1.3)
					_shake = 1.0
					AudioCues.play("pool_boom", 1.1)
					walk.yaw = atan2(-dir.x, -dir.z)
					walk.pitch = asin(clampf(dir.y, -1.0, 1.0)) * 0.6
					_calm = 0.0
		"tumble":
			v = v.lerp(Vector3.ZERO, 1.0 - exp(-3.0 * delta))
			_thrust = 0.2 + 0.4 * randf()
		"corkscrew":
			dir = _towards(dir, _look(), deg_to_rad(f("turn")) * 0.6 * delta)
			v = v.lerp(dir * f("top") * 1.3, 1.0 - exp(-4.0 * delta))
		"barrel_l", "barrel_r":
			v = v.lerp(dir * f("top"), 1.0 - exp(-2.2 * delta))
		_:
			v = v.lerp(Vector3.ZERO, 1.0 - exp(-2.0 * delta))
	if k >= 1.0:
		if trick == "loop":
			walk.pitch = clampf(asin(clampf(dir.y, -1.0, 1.0)), -1.2, 1.2)
		trick = ""
		_trick_t = 0.0


# --- how he looks -------------------------------------------------------------------------------------------------------------------------

func _middle() -> Vector3:
	return walk.at + Vector3.UP * WAIST


func _play(clip: String, speed := 1.0) -> void:
	if _clip == clip:
		return
	_clip = clip
	if speed > 0.0:
		walk.rig.anim.play("jet/" + clip, 0.16, speed)


func _pose(delta: float) -> void:
	var rig := walk.rig
	var pack := kind == "pack"
	var fast := clampf(v.length() / f("top"), 0.0, 1.0)
	var head := Basis(Vector3.UP, atan2(-dir.x, -dir.z))
	var goal: Basis
	var quick := 7.0
	if state in [State.RISE, State.SLAM]:
		goal = head
		if state == State.RISE and _clip == "rise":
			goal = head * Basis(Vector3.RIGHT, -0.5 * minf(Vector2(v.x, v.z).length() / 8.0, 1.0))
	elif state == State.DOWN:
		goal = head * Basis(Vector3.RIGHT, 0.12)
		_play("pack" if pack else "rise" if height() > 5.0 and _drop_from > f("slam_from") else "brake")
	elif boosting or trick in ["loop", "corkscrew", "barrel_l", "barrel_r"]:
		var nose := asin(clampf(dir.y, -1.0, 1.0))
		var lean := lerpf(f("lean"), 0.0, 0.0)
		goal = Basis(Vector3.UP, _heading()) * Basis(Vector3.RIGHT, (nose - PI / 2) * lean)
		if trick == "loop":
			goal = _along(dir)
		var low := height() < f("skim") and absf(dir.y) < 0.25
		_play("packfly" if pack else "dart" if trick in ["corkscrew", "barrel_l", "barrel_r"] else "skim" if low else "fly")
		quick = 6.5
	else:
		# Upright; leaning into the way he goes, back while he brakes.
		var want := head.inverse() * v / f("top")
		var brake := v.length() > f("hover") * 1.4
		var tilt := Vector2(clampf(want.z * (2.2 if not brake else -1.3), -0.7, 0.6), clampf(-want.x * 2.0, -0.5, 0.5))
		goal = head * Basis(Vector3.RIGHT, tilt.x) * Basis(Vector3.BACK, tilt.y)
		_play("pack" if pack else "brake" if brake else "hover")
		quick = 5.0
	_q = _q.slerp(Quaternion(goal.orthonormalized()), 1.0 - exp(-quick * delta))
	var b := Basis(_q)
	# Into the curve.
	var off := wrapf(walk.yaw - atan2(-dir.x, -dir.z), -PI, PI) + _wish().x * -0.35
	_bank = lerpf(_bank, clampf(-off * 2.2, -1.1, 1.1) if boosting and trick == "" else 0.0, 1.0 - exp(-4.5 * delta))
	b = b * Basis(Vector3.UP, _bank)
	var k := clampf(_trick_t / _trick_len, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, k)
	match trick:
		"corkscrew":
			b = b * Basis(Vector3.UP, TAU * 2.0 * e)
		"barrel_r":
			b = b * Basis(Vector3.UP, TAU * e)
		"barrel_l":
			b = b * Basis(Vector3.UP, -TAU * e)
		"front":
			b = b * Basis(Vector3.RIGHT, -TAU * e)
			_play("ball" if k > 0.1 and k < 0.75 else "star" if k >= 0.75 else "rise")
		"back":
			b = b * Basis(Vector3.RIGHT, TAU * e)
			_play("ball" if k > 0.1 and k < 0.75 else "star" if k >= 0.75 else "rise")
		"side_r":
			b = b * Basis(Vector3.BACK, -TAU * e)
			_play("star")
		"side_l":
			b = b * Basis(Vector3.BACK, TAU * e)
			_play("star")
		"tumble":
			b = b * Basis(Vector3(1, 0.4, 0.3).normalized(), -TAU * e)
			_play("ball")            # (drawn in: he is right at the wall)
		"kick":
			var n: Vector3 = _wall["n"]
			var x := n.cross(Vector3.UP).normalized()
			var on_wall := Basis(x, n, x.cross(n))
			if k < 0.45:
				_q = Quaternion(b.orthonormalized()).slerp(Quaternion(on_wall.orthonormalized()), 1.0 - exp(-18.0 * delta))
				b = Basis(_q)
				_play("plant")
			else:
				_play("dart")
				goal = _along(dir)
				_q = _q.slerp(Quaternion(goal.orthonormalized()), 1.0 - exp(-12.0 * delta))
				b = Basis(_q) * Basis(Vector3.UP, TAU * smoothstep(0.42, 1.0, k))
	var tremble := _shake * 0.02 + (0.008 if boosting else 0.003) * (1.0 if kind == "advanced" else 1.6)
	var m := _middle()
	if state == State.SLAM or state == State.RISE and _clip == "load":
		rig.basis = Basis(Vector3.UP, atan2(-dir.x, -dir.z))
		rig.position = walk.at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.012 * _thrust
	else:
		rig.basis = b.orthonormalized()
		var hip := 1.0
		if trick == "kick" and k > 0.12 and k < 0.45:
			hip = R + 0.03          # (his soles on the wall)
		rig.position = m - rig.basis.y * hip + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * tremble
	walk.facing = Basis(Vector3.UP, _heading()) * Vector3.FORWARD
	rig.anim.speed_scale = 1.0 + 0.6 * fast if _clip in ["fly", "packfly"] else 1.0
	fire.power = move_toward(fire.power, _thrust * (1.0 if state != State.SLAM else 0.0), delta * 5.0)
	fire.trail = move_toward(fire.trail, clampf(fast * 1.3 - 0.25, 0.0, 1.0) if state == State.AIR else 0.0, delta * 2.5)
	_shake = move_toward(_shake, 0.0, delta * 1.5)


func _heading() -> float:
	return atan2(-dir.x, -dir.z) if Vector2(dir.x, dir.z).length() > 0.05 else walk.yaw


## Head along `d`, the belly down (over the top of a loop: up).
func _along(d: Vector3) -> Basis:
	var x := _axis if trick == "loop" else d.cross(Vector3.UP).normalized() if absf(d.y) < 0.98 else Basis(Vector3.UP, walk.yaw).x
	return Basis(x, d, x.cross(d))


## Dust from the ground, spray from the sea below him.
func _dust(delta: float) -> void:
	_puff -= delta
	if _puff > 0.0:
		return
	var fast := v.length() / f("top")
	_puff = 0.07 if fast > 0.5 else 0.16
	var wet := island.out_there(walk.at.x, walk.at.z) > 1.0
	var y := -0.55 if wet else _under(walk.at)
	var h := walk.at.y - y
	if y == -INF or h > 5.5 or state == State.SLAM:
		return
	var p := Vector3(walk.at.x, y, walk.at.z) - dir * fast * 1.0
	rush.puff(p, lerpf(1.5, 0.5, clampf(h / 5.5, 0.0, 1.0)) * (0.7 + 0.8 * fast))
	if fast > 0.6 and h < f("skim") and not wet:
		rush.chips(p, "stone", 0.7)


func _sound() -> void:
	var fast := clampf(v.length() / f("top"), 0.0, 1.2)
	AudioCues.set_pitch("jet_loop", (0.55 if kind == "advanced" else 0.85) + 0.35 * _thrust + 0.25 * fast)
	AudioCues.set_volume_db("jet_loop", lerpf(-16.0, -5.0, clampf(_thrust, 0.0, 1.0)))
	AudioCues.set_pitch("sc_wind", 0.5 + 0.8 * fast)
	AudioCues.set_volume_db("sc_wind", lerpf(-26.0, -4.0, minf(fast, 1.0)))


func look(d: Vector2) -> void:
	walk.yaw -= d.x * D22Walk._c("drag")
	walk.pitch = clampf(walk.pitch - d.y * D22Walk._c("drag"), deg_to_rad(-84.0), deg_to_rad(80.0))
	_calm = 0.0


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_jet_b.modulate.a = 1.0 if can_start() else 0.35
	if state == State.NONE:
		return
	var real := minf(delta / maxf(Engine.time_scale, 0.02), 0.1)
	delta = minf(delta, 0.1)
	_calm += delta
	_step_show(real)
	if state == State.DEAD:
		return
	_sound()
	# The camera: behind him, thrown back when he shoots off, wide and shaking at speed.
	var adv := kind == "advanced"
	var fast := clampf(v.length() / f("top"), 0.0, 1.3)
	var all := Basis.from_euler(Vector3(walk.pitch, walk.yaw, 0))
	if trick == "loop":        # (it stays behind and below and watches him go round)
		all = Basis.from_euler(Vector3(0.1, atan2(-_axis.cross(Vector3.UP).x, -_axis.cross(Vector3.UP).z) + PI, 0))
	if trick == "kick":        # (for the kick from beside, so that one sees his feet on the wall; then behind him again)
		var kk := _trick_t / _trick_len
		var side := (-(_wall["along"] as Vector3).normalized() * 2.4 + (_wall["n"] as Vector3) * 2.2 + Vector3.UP * 0.5).normalized()
		_aside = move_toward(_aside, 1.0 if kk < 0.44 else 0.0, delta * (9.0 if kk < 0.44 else 3.5))
		_side_view = Basis.looking_at(-side, Vector3.UP)
	else:
		_aside = move_toward(_aside, 0.0, delta * 3.5)
	if _aside > 0.0:
		all = Basis(Quaternion(all.orthonormalized()).slerp(Quaternion(_side_view), smoothstep(0.0, 1.0, _aside)))
	var up := (0.75 + f("over_fast") * minf(fast, 1.0)) * (1.0 - 0.7 * _aside)
	var from := _middle()
	var over := Vector3.UP * up * _cast(from, Vector3.UP * up, 0.2)
	var long := lerpf(f("back"), f("back_fast"), fast) * (1.8 if trick == "loop" else 1.0)
	var way := over + all.z * long
	var goal := from + over + all.z * long * _cast(from + over, all.z * long, 0.2)
	var k := 1.0 - exp(-(f("cam_soft") + 9.0 * fast) * delta)
	_cam_at = _cam_at + v * delta if fast > 0.02 else _cam_at      # (it flies along, and swings after him)
	_cam_at = _cam_at.lerp(goal, k)
	_cam_at = goal + (_cam_at - goal).limit_length(f("cam_lag"))
	var line := _cam_at - from
	var free := _cast(from, line, 0.2)
	var cam := walk.cam
	cam.position = from + line * maxf(free, 0.05)
	var t := Time.get_ticks_msec() * 0.001
	var quake := f("quake") * (fast * fast * (1.0 if boosting else 0.4) + _shake * 1.6 + (0.5 * _thrust if state == State.RISE else 0.0)) + rush.jolt * 0.05
	cam.position += (all.x * sin(t * 71.0) + all.y * sin(t * 83.0 + 1.0)) * quake
	cam.position.y += rush.dip
	cam.basis = all * Basis(Vector3.BACK, -_bank * f("cam_bank") + sin(t * 61.0) * quake * 0.35)
	if trick == "loop":
		cam.look_at(from.lerp(cam.position + all * Vector3.FORWARD * 8.0, 0.25))
	_fov = lerpf(_fov, lerpf(f("fov"), f("fov_fast"), minf(fast, 1.0)) + (8.0 if trick == "corkscrew" else 0.0), 1.0 - exp(-3.5 * delta))
	cam.fov = clampf(_fov - rush.punch * 7.0, 30.0, 115.0)
	walk.rig.visible = cam.position.distance_to(from) > 0.9
	cam.far = maxf(cam.far, f("far"))
	island.fog(clampf((walk.at.y - 6.0) / 60.0, 0.0, 1.0))
	rush._lamp.visible = true
	rush.light(walk.at, cam.position)
	rush.step(delta, real, cam, clampf(fast * 1.25 - 0.15, 0.0, 1.3) * f("blur"), 1.0 if trick != "" else 0.5 * fast * f("blur"), false)
	walk._pivot = walk.at + Vector3.UP * D22Walk._c("up")
	walk._untouched = 0.0
	island.rim.basis = Basis.from_euler(Vector3(deg_to_rad(-14.0), walk.yaw + 1.9, 0))
	walk._lights += delta
	if walk._lights > 0.05:
		island.step_lights(Vector3(walk.at.x, minf(walk.at.y, 6.0), walk.at.z) + v * 0.25, walk._lights)
		walk._lights = 0.0
	var h := height()
	_info.text = "%d km/h    %d m" % [roundi(v.length() * 3.6), roundi(walk.at.y)]
	_alarm.visible = _warn > 0.0 and fmod(t, 0.2) < 0.13
	_down.modulate.a = 1.0
	_trick_b.modulate.a = 1.0 if trick == "" and state == State.AIR else 0.4
	if state == State.AIR and trick == "" and _t > 4.0 and boosting and h > 12.0:
		_explain("trick")
	if state == State.AIR and trick == "" and _t > 11.0:
		_explain("land")


# --- on foot with the advanced one -----------------------------------------------------------------------------------------------------------

## A short blast from palms and soles whenever he pushes himself off.
func _blast(which: Array, much: float) -> void:
	if fire and f("foot_fire") > 0.0:
		fire.burst(which, much * f("foot_fire"))


var _last_clip := ""
var _last_blast := 0

## Draft 27: at a parkour move only a short puff at the soles, and not at each one ([d24_jet] foot_every).
func _foot_blast() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_blast < f("foot_every") * 1000.0:
		return
	_last_blast = now
	_blast([2, 3], 1.0)



## A step on a wall (D24Moves.pushed): that foot and the hand on the other side.
func pushed_off(foot: int) -> void:
	if f("foot_wall") > 0.0 and kind == "advanced" and state == State.NONE:
		_blast([2 + foot], 1.1)
		_blast([1 - foot], 0.7)


func _on_foot(delta: float) -> void:
	if kind == "" or fire == null:
		return
	fire.power = 0.0
	if kind != "advanced" or watch.garage.driving or watch.sniper._down or walk.filmed:
		fire.trail = 0.0
		return
	var clip := String(walk.rig.anim.assigned_animation)
	var moves := walk.busy and clip.begins_with("pk/")
	if clip == "pk/sprint" or clip == "pk/recover" or clip == "pk/climbrun":   # (the run-up is a run: no fire; up a wall: D24Moves.pushed)
		_last_clip = clip
		moves = moves and clip == "pk/climbrun"
	fire.trail = move_toward(fire.trail, f("foot_trail") if moves else 0.0, delta * 3.0)
	if moves:
		if clip != _last_clip:
			_foot_blast()
	_last_clip = clip if walk.busy else ""


# --- the end ----------------------------------------------------------------------------------------------------------------------------

func _splat(at: Vector3, n: Vector3) -> void:
	state = State.DEAD
	trick = ""
	boosting = false
	_boost.let_go()
	died.emit()
	watch.sniper._down = true
	watch.blind = true
	var speed := v.length()
	v = Vector3.ZERO
	fire.power = 0.0
	fire.trail = 0.0
	fire.clear()
	_end_show()
	ui.visible = false
	_alarm.visible = false
	for cue: String in ["jet_loop", "sc_wind"]:
		AudioCues.stop(cue)
	print("[D24Jet] head first into the ground at %d km/h (d24_jet.gd _splat; [d24_jet] deadly_speed, deadly_nose)" % roundi(speed * 3.6))
	AudioCues.play("car_crash_1", 0.8)
	AudioCues.play("pool_boom", 0.6)
	AudioCues.play("pk_land_heavy", 0.5)
	AudioCues.play("hit_cloth", 0.5)
	var yaw := _heading()
	var p := Vector3(at.x, at.y, at.z)
	walk.at = p
	var rig := walk.rig
	rig.anim.play("jet/splat", 0.0)
	rig.basis = Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1.12, 0.62, 1.05))
	rig.position = p + n * 0.02
	rig.visible = true
	rush.wave(p + n * 0.5, 9.0)
	fire.ring(p + n * 0.1, Vector3.UP, 12.0, 0.6, Color(0.9, 0.5, 0.4))
	for a in 5:
		rush.puff(p + Vector3(1.2, 0, 0).rotated(Vector3.UP, a * TAU / 5), 2.0)
	rush.chips(p + n * 0.1, "stone", 1.8)
	_crack(p)
	if D23Gore.on():
		AudioCues.gore()
		var g := D23Gore.new()
		add_child(g)
		for a in 5:
			g._burst(p + n * 0.25, (Vector3(1, 0, 0).rotated(Vector3.UP, a * TAU / 5) + Vector3.UP * 0.9).normalized(), 26, 42.0, 2.0, 11.0, 0.02, 1.8, 0.95)
		g._burst(p + n * 0.3, Vector3.UP, 18, 70.0, 0.6, 3.0, 0.16, 1.8, 0.3)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Config.value("d23_gore", "pool_colour")
		mat.roughness = 0.12
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in 46:
			var a := rng.randf() * TAU
			var far := pow(rng.randf(), 0.7) * 4.2
			var q := p + Vector3(cos(a), 0, sin(a)) * far
			var y := walk._floor(q + Vector3.UP * 0.5, 0.5, 1.2)
			if y == -INF:
				continue
			var m := g._blot(rng, mat, rng.randf_range(0.05, 0.34) * (1.4 - far * 0.2))
			m.position = Vector3(q.x, y + 0.014 + i * 0.0005, q.z)
			m.scale = Vector3(1.0, 1.0, 1.0 + far * 0.35)
			m.rotation.y = -a - PI / 2
		var pool := g._blot(rng, mat, 1.5)
		pool.position = p + Vector3.UP * 0.045
		pool.scale = Vector3.ONE * 0.25
		pool.create_tween().tween_property(pool, "scale", Vector3.ONE, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_mess = g
	D17GameSpeed.slow("d24_jet", 0.25)
	# The camera stands a little way off and looks at it.
	var cam := walk.cam
	var back := (Basis(Vector3.UP, yaw) * Vector3(0.6, 0, 1)).normalized()
	var eye := p + Vector3.UP * 0.6 + (back * 3.4 + Vector3.UP * 1.9) * _cast(p + Vector3.UP * 0.6, back * 3.4 + Vector3.UP * 1.9, 0.2)
	cam.position = eye
	cam.look_at(p + Vector3.UP * 0.1)
	cam.fov = 62.0
	var base := cam.transform
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		var x := 1.0 - (Time.get_ticks_msec() - t0) / 1500.0
		cam.transform = base.translated_local(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.09 * x * x)
		rush.step(0.016, 0.016, cam, 0.0, 0.0, false)
		await get_tree().process_frame
	rush.hide_all()
	D17GameSpeed.clear("d24_jet")
	_card()


var _mess: Node
var card: CanvasLayer


## GAME OVER; TRY AGAIN puts him where the game was saved last.
func _card() -> void:
	card = CanvasLayer.new()
	card.layer = 75
	card.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(card)
	var dark := ColorRect.new()
	dark.color = Color(0.05, 0, 0, 0.0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(dark)
	card.create_tween().tween_property(dark, "color:a", 0.72, 0.6)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(mid)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	mid.add_child(box)
	for e: Array in [[_s("over_title"), 96, Color(0.85, 0.06, 0.04)], [_s("over_text"), 30, Color.WHITE]]:
		var l := Label.new()
		l.text = e[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", e[1])
		l.add_theme_color_override("font_color", e[2])
		l.add_theme_constant_override("outline_size", 12)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		box.add_child(l)
	var b := Button.new()
	b.text = _s("again")
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(420, 100)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 36)
	b.pressed.connect(again)
	box.add_child(b)


func again() -> void:
	if card == null:
		return
	card.queue_free()
	card = null
	if is_instance_valid(_mess):
		_mess.queue_free()
	walk.rig.basis = Basis()
	watch.sniper._down = false
	watch.blind = false
	walk.health = 1.0
	var p: Dictionary = watch.auto.place() if watch.auto else {"at": watch.safe["at"], "yaw": watch.safe["yaw"]}
	walk.yaw = p["yaw"]
	walk.pitch = 0.0
	if watch.shootout:
		watch.shootout._end(true)
	_stop(p["at"])


# --- the first time --------------------------------------------------------------------------------------------------------------------------------

## A new thing he can do: slow motion, words at the top, its button glows (as D22First), once per move for ever.
func _explain(id: String) -> void:
	if _show != "" or _rested > 0.0 or int(_shown.get(id, 0)) >= 3 or D22First.knows("jet_" + id) or not D22First.allowed():
		return
	_show = id
	_shown[id] = int(_shown.get(id, 0)) + 1
	_show_t = 0.0
	D17GameSpeed.slow("d24_jet", f("lesson_pace"))
	_big.text = _s("new_" + id)
	_small.text = _s("new_" + id + "_how")
	_glow.visible = true
	AudioCues.play("counter_success", 1.2)


func _step_show(real: float) -> void:
	_rested -= real
	if _show == "":
		return
	_show_t += real
	_glow.queue_redraw()
	if _show_t > f("lesson_seconds"):
		D17GameSpeed.clear("d24_jet")
		if _show_t > f("lesson_seconds") + 3.0:
			_end_show()


func _done_show(id: String) -> void:
	D22First.learn("jet_" + id)
	if _show == id:
		_end_show()


func _end_show() -> void:
	if _show != "":
		_rested = 5.0
	_show = ""
	_big.text = ""
	_small.text = ""
	_glow.visible = false
	D17GameSpeed.clear("d24_jet")


# --- feeling --------------------------------------------------------------------------------------------------------------------------------------

func _hit(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, D22Palace.LAYER | SKY)
	q.exclude = _not()
	return get_world_3d().direct_space_state.intersect_ray(q)


func _not() -> Array[RID]:
	return [walk.body.get_rid(), island.shore.get_rid()] if island.shore else [walk.body.get_rid()]


func _under(p: Vector3) -> float:
	var h := _hit(p + Vector3.UP * 0.9, p + Vector3.DOWN * 150.0)
	return h["position"].y if not h.is_empty() else -INF


var _probe := SphereShape3D.new()

## How much of `way` a ball of `r` gets.
func _cast(a: Vector3, way: Vector3, r: float) -> float:
	_probe.radius = r
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probe
	q.transform.origin = a
	q.motion = way
	q.collision_mask = D22Palace.LAYER | SKY
	q.exclude = _not()
	return get_world_3d().direct_space_state.cast_motion(q)[0]


# --- the screen ---------------------------------------------------------------------------------------------------------------------------------------

func _make_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 38
	ui.visible = false
	add_child(ui)
	_touch = TouchControls.new()
	ui.add_child(_touch)
	_touch.look_dragged.connect(look)
	_boost = _button(ui, _s("text_boost"), 210.0, Color(0.75, 0.3, 0.06), Vector2(-270, -290), func() -> void: pass)
	_boost.latch = true
	_trick_b = _button(ui, _s("text_trick"), 170.0, Color(0.2, 0.42, 0.62), Vector2(-470, -240), do_trick)
	_trick_text = _trick_b.find_children("*", "Label", true, false)[0]
	_up = _button(ui, _s("text_up"), 130.0, Color(0.2, 0.5, 0.28), Vector2(-190, -590), func() -> void: pass)
	_down = _button(ui, _s("text_down"), 130.0, Color(0.32, 0.36, 0.45), Vector2(-190, -440), func() -> void: pass)
	if left_on():      # Draft 28: above the stick
		_to_left(_up, "up_at")
		_to_left(_down, "down_at")
	_button(ui, _s("text_land"), 120.0, Color(0.5, 0.14, 0.12), Vector2(-350, -430), press)
	if left_on():      # (on foot UP takes off)
		_jet_b = _button(walk.ui, _s("text_up"), 130.0, Color(0.2, 0.5, 0.28), Vector2.ZERO, press)
		_to_left(_jet_b, "up_at")
	else:
		_jet_b = _button(walk.ui, _s("text_jet"), 130.0, Color(0.75, 0.3, 0.06), Vector2(-600, -190), press)
	_jet_b.visible = false
	_make_wear()
	_info = _label(ui, Control.PRESET_BOTTOM_WIDE, -86, 36, Color.WHITE)
	_alarm = _label(ui, Control.PRESET_CENTER_TOP, 190, 74, Color(1.0, 0.12, 0.06))
	_alarm.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_alarm.offset_top = 190
	_alarm.text = _s("pull_up")
	_alarm.visible = false
	_glow = Control.new()
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	_glow.draw.connect(_draw_glow)
	ui.add_child(_glow)
	_big = _label(ui, Control.PRESET_TOP_WIDE, 26, 58, Color(1.0, 0.82, 0.3))
	_small = _label(ui, Control.PRESET_TOP_WIDE, 100, 30, Color.WHITE)


## Left and up from the lower left corner of the screen ([d28_jet] up_at, down_at).
func _to_left(b: TouchButton, key: String) -> void:
	var p: Array = Config.value("d28_jet", key)
	b.anchor_left = 0.0
	b.anchor_right = 0.0
	b.offset_left = p[0]
	b.offset_right = p[0] + 130.0
	b.offset_top = -float(p[1])
	b.offset_bottom = -float(p[1]) + 130.0


## The finger that has pressed UP on the ground goes on pressing UP in the air.
func _keep_finger() -> void:
	for id: int in TouchFingers.down:
		if state != State.NONE and not _up.held and _up.get_global_rect().has_point(TouchFingers.down[id][1]):
			_up._press(id)


# --- the trial (Draft 28) --------------------------------------------------------------------------------------------------------

## The clock of the trial; at its end he is brought down (from over the sea first back over land), then it is gone.
func _step_trial(delta: float) -> void:
	if _trial_ui == null:
		_trial_ui = CanvasLayer.new()
		_trial_ui.layer = 39
		add_child(_trial_ui)
		_trial_text = _label(_trial_ui, Control.PRESET_TOP_WIDE, 150, 64, Color.WHITE)
	if state == State.DEAD or state == State.NONE and (walk.filmed or walk.busy or _talking()):
		return
	trial_left = maxf(trial_left - delta, 0.0)
	_trial_ui.visible = true
	_trial_text.text = str(Config.value("d28_jet", "trial_clock")) % ceili(trial_left) if trial_left > 0.0 else str(Config.value("d28_jet", "trial_down"))
	_trial_text.modulate = Color(1.0, 0.25, 0.15) if trial_left <= 10.0 else Color(1.0, 0.85, 0.4)
	if trial_left > 0.0:
		return
	if state == State.NONE:
		var name_ := D24Robotics._s("name_" + trial)
		var cost := D24Robotics.price(trial)
		wear("")
		AudioCues.play("jet_end", 0.7)
		watch.sniper.say(str(Config.value("d28_jet", "trial_over")) % [name_, cost])
		print("[D24Jet] the trial is over (d24_jet.gd _step_trial; [d28_jet])")
		return
	_trial_out += delta
	if state == State.AIR and trick == "":
		boosting = false
		_boost.let_go()
		if homing == Vector3.INF:
			if _solid_below() and _under(walk.at) < 2.5:      # (not on a roof: he has nothing left to fly down with)
				land()
			else:
				_bring_home()
	if _trial_out > float(Config.value("d28_jet", "trial_bring")):
		throw_out()


func _label(on_: Node, preset: int, top: float, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.set_anchors_preset(preset)
	l.offset_top = top
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on_.add_child(l)
	return l


func _draw_glow() -> void:
	var b: TouchButton = {"boost": _boost, "trick": _trick_b, "kick": _trick_b}.get(_show, null)
	if b == null:
		return
	var m := b.position + b.size / 2
	var k := 0.5 + 0.5 * sin(_show_t * 9.0)
	for i in 3:
		_glow.draw_arc(m, b.size.x / 2 + 8.0 + i * 9.0 * (0.6 + k), 0, TAU, 48, Color(1.0, 0.8, 0.25, 0.9 - i * 0.28), 7.0 - i * 1.6, true)


func _button(on_: Node, text: String, size: float, color: Color, offset: Vector2, on_press: Callable) -> TouchButton:
	var b := TouchButton.new()
	b.setup(text, size, color)
	for side: String in ["left", "right", "top", "bottom"]:
		b.set("anchor_" + side, 1.0)
	b.offset_left = offset.x
	b.offset_top = offset.y
	b.offset_right = offset.x + size
	b.offset_bottom = offset.y + size
	b.pressed.connect(on_press)
	on_.add_child(b)
	return b


func _unhandled_key_input(event: InputEvent) -> void:
	if walk == null or walk.ui == null or not walk.keyboard or not event.pressed or event.is_echo():
		return
	var k := (event as InputEventKey).physical_keycode
	if k == KEY_J:
		press()
	elif k == KEY_G and state == State.NONE:
		change()
	elif k == KEY_F and state == State.AIR:
		do_trick()


func _exit_tree() -> void:
	D17GameSpeed.clear("d24_jet")
	for cue: String in ["jet_loop", "sc_wind"]:
		AudioCues.stop(cue)

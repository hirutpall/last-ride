class_name D6Combo
extends Node
## Draft 6 Milestone 5: the driver combo and the blue spark (GDD "Driver
## combo and the blue spark block").
##  - When a driver counters or blocks one of Player 1's ordinary strikes
##    (D4Fight strike_countered / strike_blocked: never after finishers,
##    counter chains or the chain dodge's block-and-counter), he has a
##    [d6_combo] chance (20%) of following up with a combo. One at a time.
##  - At once a blue spark shows above his head for `window` seconds (0.6),
##    and Player 1 is held (D4Player.held: he can't dash out, strike or
##    counter-strike).
##  - Pressing Counter inside the window (D4Player.counter_pressed) blocks
##    the whole combo: he raises his guard for each punch. No counter
##    strike follows.
##  - The punches: `punches` (3) of the driver's punch, the first landing
##    as the window ends, then every `gap` seconds, each at `damage_share`
##    (half) of the driver's normal damage (Fat 7.5, Normal 5, Thin 3.5).
##    Missed: each one lands (a hit reaction). The combo can't be countered
##    or chained (it raises no attack icon).
##  - The driver gives up if he is struck, knocked down or put out
##    meanwhile, or the fight ends; Player 1 is let go.
## Numbers: [d6_combo]. Signals for the audio and tests.

signal combo_started(driver: Node3D)
signal combo_blocked(driver: Node3D)
signal punch_landed(driver: Node3D, damage: float)
signal punch_blocked(driver: Node3D)
signal combo_ended(driver: Node3D)

var fight: D4Fight
## The running combo's driver (null: none), and whether it is blocked.
var driver: D4Driver = null
var blocked := false
## Draft 7 (D7CounterBack): the running combo is a counter: not blocked in
## its window, it becomes the finisher blow and throw instead of punches.
var d7_punish := false
## Draft 7: the combo node, for D7CounterBack.
static var instance: D6Combo = null
## For tests.
var combos := 0
var blocks := 0
## Debug / tests: forces the roll (-1: use [d6_combo] chance).
var force_chance := -1.0
var _t := 0.0
var _next := 0
var _spark: Node3D
## Designer change: Player 1's head slip (a D5Reach on his skeleton), the
## side of each slip ("Left" / "Right"), the head point the punch aims at,
## and the blur's timer.
var camera: D4Camera
## Designer change: the blocked combo's slow motion is on; the time scale
## before it; bystanders' and allies' animation speeds before it.
var focused := false
var _speed_before := 1.0
var _anim_before := {}
var _slip: D5Reach
var _sides: Array = []
var _aim := Vector3.ZERO
var _blur_t := 0.0
## Draft 7: the blow whose head-slip wind has played (-1: none yet).
var _wind_blow := -1
## For tests: at each blow, [the fist's distance to the aimed point, to the
## head where it is then].
var aim_misses: Array = []
## The fist and head as last drawn (bent poses can only be read when the
## skeleton has updated: Skeleton3D.skeleton_updated).
var _seen_fist := Vector3.ZERO
var _seen_head := Vector3.ZERO


func watch(f: D4Fight) -> void:
	instance = self  # Draft 7: D7CounterBack starts combos
	fight = f
	f.strike_countered.connect(func(d: Node3D) -> void: _maybe(d))
	f.strike_blocked.connect(func(d: Node3D) -> void: _maybe(d))
	f.player.counter_pressed.connect(_on_counter)
	_spark = _make_spark()
	add_child(_spark)
	_spark.visible = false
	_slip = D5Reach.new()
	_slip.name = "Slip"
	f.player.rig.skeleton.add_child(_slip)  # after D4Pose: bends his final pose
	f.player.rig.skeleton.skeleton_updated.connect(func() -> void:
		if f.player.is_inside_tree():  # (not while the scene closes)
			_seen_head = _head(f.player))


func _f(key: String) -> float:
	return float(Config.value("d6_combo", key))


func _maybe(d: Node3D) -> void:
	if driver != null or not (d is D4Driver) or d.is_npc or fight.over or fight.finisher_running or fight.player.charge_lock:
		return
	var chance := force_chance if force_chance >= 0.0 else _f("chance")
	if randf() >= chance:
		return
	start(d)


## Starts a combo by `d` now (also tests and debugging).
func start(d: D4Driver) -> void:
	driver = d
	blocked = false
	_t = 0.0
	_next = 0
	combos += 1
	var first := "Left" if randf() < 0.5 else "Right"
	var other := "Right" if first == "Left" else "Left"
	_sides = [first, other, first, other, first, other]
	if not d.rig.skeleton.skeleton_updated.is_connected(_on_driver_drawn):
		d.rig.skeleton.skeleton_updated.connect(_on_driver_drawn)
	fight.player.held = true
	# He stays busy (no other attack) until the last punch has recovered.
	d._set_state(D4Driver.State.REACT)
	d._state_length = INF
	_spark.visible = true
	combo_started.emit(d)


## The Counter button: inside the window, the whole combo is blocked.
func _on_counter() -> void:
	if driver == null or blocked or _t > _f("window"):
		return
	blocked = true
	blocks += 1
	_spark.visible = false
	if not d7_punish:
		_focus_on()  # (Draft 7: a counter-combo, countered, has no close-up)
	combo_blocked.emit(driver)


func _physics_process(delta: float) -> void:
	if driver == null:
		return
	var d := driver
	if not is_instance_valid(d) or d.out or d.state != D4Driver.State.REACT or fight.over:
		_end()  # struck, knocked down, out, or the fight is over
		return
	_t += delta
	var p := fight.player
	d._face(p.global_position - d.global_position)
	_spark.global_position = d.global_position + Vector3.UP * _f("spark_height")
	if _t > _f("window"):
		_spark.visible = false
	var windup := _f("windup")
	var n := int(_f("punches"))
	if _next < n:
		var blow_at := _f("window") + _next * _f("gap")
		var start_at := blow_at - windup
		if _t >= start_at and _t - delta < start_at:
			# the punch starts: its blow lands at blow_at
			d._play("driver_punch", D4Animations.hit_time("driver_punch") / windup, 0.0)
			_close_in(d, p)
			_aim = _head(p)  # where his head is now: the fist goes there
			if blocked and _next == 0:
				p.rig.play("fight_idle")  # no guard: he slips with his head
		if _t >= blow_at:
			_next += 1
			_blow(d, p)
	_aim_fist(d)
	_slip_head(p, delta)
	# Draft 7: a counter-combo not countered: all its punches landed, then at
	# once the finisher blow and throw (D7CounterBack.punish)
	if d7_punish and not blocked and _next >= n and _t >= _f("window") + (n - 1) * _f("gap") + float(Config.value("d7_counter_back", "finisher_after")):
		d7_punish = false
		_end()
		D7CounterBack.punish(d, p)
		return
	if _next >= n and _t >= _f("window") + (n - 1) * _f("gap") + _f("recover"):
		_end()


## He steps in to punching distance for each punch.
func _close_in(d: D4Driver, p: D4Player) -> void:
	var to := d.global_position - p.global_position
	to.y = 0.0
	if to.length() <= _f("reach"):
		return
	var at := p.global_position + to.normalized() * _f("reach")
	d._stop_tween()
	d._tween = d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	d._tween.tween_property(d, "global_position", at, _f("windup") * 0.8)


func _blow(d: D4Driver, p: D4Player) -> void:

	aim_misses.append([_seen_fist.distance_to(_aim), _seen_fist.distance_to(_seen_head)])
	if blocked:
		punch_blocked.emit(d)
		return
	var damage := D4Builds.damage(d.build) * _f("damage_share")
	p.held = false  # (take_hit's reaction must play)
	p.take_hit(d, damage, true)
	p.held = true
	punch_landed.emit(d, damage)


func _end() -> void:
	var d := driver
	driver = null
	d7_punish = false
	_focus_off()
	_spark.visible = false
	if fight and fight.player:
		fight.player.held = false
	if _slip:
		_slip.side_lean = {}
		_slip.lean = {}
	if is_instance_valid(d) and d.rig.skeleton.skeleton_updated.is_connected(_on_driver_drawn):
		d.rig.skeleton.skeleton_updated.disconnect(_on_driver_drawn)
	if is_instance_valid(d) and d.rig.get("reach"):
		d.rig.reach.hand_targets.erase("Left")
		d.rig.reach.hand_weight.erase("Left")
	if is_instance_valid(d) and d.state == D4Driver.State.REACT and not d.out:
		d._set_state(D4Driver.State.IDLE)
		d._set_mind(D4Driver.Mind.RETREATING)
	combo_ended.emit(d)


## The blue spark: a bright blue diamond with a soft halo, spinning.
func _make_spark() -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Config.value("d6_combo", "spark_color")
	var core := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * _f("spark_size")
	box.material = mat
	core.mesh = box
	core.rotation_degrees = Vector3(45, 0, 45)
	root.add_child(core)
	var halo_mat := mat.duplicate() as StandardMaterial3D
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var c: Color = Config.value("d6_combo", "spark_color")
	c.a = 0.35
	halo_mat.albedo_color = c
	var halo := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = _f("spark_size") * 1.4
	ball.height = _f("spark_size") * 2.8
	ball.material = halo_mat
	halo.mesh = ball
	root.add_child(halo)
	return root


func _process(delta: float) -> void:
	if _spark and _spark.visible:
		_spark.rotate_y(delta * 6.0)
		var s := 1.0 + 0.25 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 4.0)
		_spark.scale = Vector3.ONE * s


# --- Designer change: head slips, punches aimed at the head, head blur -------
# Each combo punch (driver_punch throws the left fist) is aimed at Player 1's
# head: the driver's D5Reach takes his left wrist to the head as it was when
# the punch started, pulled back fist_length metres so the knuckles reach it.
# The aim blends in over the wind-up and out over aim_out seconds after the
# blow. He steps in to `reach` metres so the arm can get there.
# Blocked: no guard. Player 1 slips each punch with his head, alternating
# left and right (the first side random): his upper spine, neck and head tip
# sideways from the waist up (slip_degrees, split by waist_share /
# spine_share / neck_share / head_share)
# with a little bend forward (slip_duck), starting slip_lead seconds before
# the blow and back slip_back seconds after it. While slipping, fading
# see-through copies of his head (blur_alpha, gone in blur_life seconds, one
# every blur_every seconds) smear behind it: a little blur.
# Numbers: [d6_combo].

## The middle of Player 1's head (world).
func _head(p: D4Player) -> Vector3:
	var sk := p.rig.skeleton
	var i := sk.find_bone("mixamorig_Head")
	return sk.global_transform * sk.get_bone_global_pose(i).origin + Vector3.UP * _f("head_lift")


## The driver's left wrist (world).
func _fist(d: D4Driver) -> Vector3:
	var sk := d.rig.skeleton
	var i := sk.find_bone("mixamorig_LeftHand")
	return sk.global_transform * sk.get_bone_global_pose(i).origin


## [0..1, punch index] around the nearest blow: rises over `before`
## seconds to the blow, falls over `after` seconds after it.
func _around_blow(before: float, after: float) -> Array:
	var best := 0.0
	var idx := 0
	for k in int(_f("punches")):
		var blow := _f("window") + k * _f("gap")
		var w := 0.0
		if _t >= blow - before and _t <= blow:
			w = (_t - (blow - before)) / before
		elif _t > blow and _t <= blow + after:
			w = 1.0 - (_t - blow) / after
		if w > best:
			best = w
			idx = k
	return [best, idx]


func _aim_fist(d: D4Driver) -> void:
	if not d.rig.get("reach"):
		return
	var r: D5Reach = d.rig.reach
	var w: float = _around_blow(_f("windup"), _f("aim_out"))[0]
	if w <= 0.0:
		r.hand_targets.erase("Left")
		return
	var back := d.global_position - _aim
	back.y = 0.0
	r.hand_targets["Left"] = _aim + back.normalized() * _f("fist_length")
	r.hand_weight["Left"] = smoothstep(0.0, 1.0, w)


func _slip_head(p: D4Player, delta: float) -> void:
	if not blocked:
		return
	var a: Array = _around_blow(_f("slip_lead"), _f("slip_back"))
	var w := smoothstep(0.0, 1.0, float(a[0]))
	if w <= 0.0:
		_slip.side_lean = {}
		_slip.lean = {}
		_wind_blow = -1
		return
	# + tips towards his right: a slip to the right is +, to the left -
	var deg := _f("slip_degrees") * w * (1.0 if _sides[int(a[1])] == "Right" else -1.0)
	_slip.side_lean = {"Spine": deg * _f("waist_share"), "Spine2": deg * _f("spine_share"), "Neck": deg * _f("neck_share"), "Head": deg * _f("head_share")}
	_slip.lean = {"Spine1": _f("slip_duck") * w}
	# Draft 7 designer change: a rush of wind past his head, once per slip.
	if w > 0.15 and int(a[1]) != _wind_blow:
		_wind_blow = int(a[1])
		AudioCues.play("dodge_wind")
	_blur_t -= delta
	if w > 0.15 and _blur_t <= 0.0:
		_blur_t = _f("blur_every")
		_ghost_head(p)


## One fading see-through copy of Player 1's head where it is now.
func _ghost_head(p: D4Player) -> void:
	var head: Node3D = p.rig.joints.get("head")
	if head == null:
		return
	var ghost := Node3D.new()
	ghost.name = "HeadBlur"
	fight.add_child(ghost)
	var mats: Array = []
	for m in head.get_children():
		if not (m is MeshInstance3D):
			continue
		var mi := m as MeshInstance3D
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var src := mi.get_active_material(0) as BaseMaterial3D
		var col: Color = src.albedo_color if src else Color.WHITE
		col.a = _f("blur_alpha")
		mat.albedo_color = col
		copy.material_override = mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(copy)
		copy.global_transform = mi.global_transform
		mats.append(mat)
	var tw := ghost.create_tween().set_parallel(true)
	for mat: StandardMaterial3D in mats:
		tw.tween_property(mat, "albedo_color:a", 0.0, _f("blur_life"))
	tw.chain().tween_callback(ghost.queue_free)


func _on_driver_drawn() -> void:
	if driver and is_instance_valid(driver):
		_seen_fist = _fist(driver)


# --- Designer change: the blocked combo in slow motion -----------------------
# From the successful block until the combo ends: game time runs at
# focus_speed (60%) for Player 1 and his attacker; every other driver and
# hostile NPC runs at focus_others_speed of that (D4Fight.focus_pair ->
# D4Driver._update_slow), and bystanders' and allies' animations too. The
# camera zooms in to focus_distance metres on Player 1's head (focus_lift up),
# seen from behind the driver's shoulder (focus_angle degrees off the line),
# at the real pace (D4Camera.dodge_focus). Numbers: [d6_combo].

func _focus_on() -> void:
	if focused or fight == null or fight.finisher_running:
		return
	focused = true
	_speed_before = Engine.time_scale
	Engine.time_scale = _speed_before * _f("focus_speed")
	D17SlowSound.enter(_f("focus_speed"))
	fight.focus_pair = [driver]
	fight.focus_others_speed = _f("focus_others_speed")
	if camera:
		camera.dodge_focus = driver
	_anim_before.clear()
	for o: Node in _bystanders_and_allies():
		var r: Variant = o.get("rig")
		if r and is_instance_valid(r) and r.anim:
			_anim_before[o] = r.anim.speed_scale
			r.anim.speed_scale *= _f("focus_others_speed")


func _focus_off() -> void:
	if not focused:
		return
	focused = false
	Engine.time_scale = _speed_before
	D17SlowSound.leave(_f("focus_speed"))
	if fight:
		fight.focus_pair = []
		fight.focus_others_speed = 1.0
	if camera:
		camera.dodge_focus = null
	for o: Node in _anim_before.keys():
		if is_instance_valid(o) and o.get("rig") and o.rig.anim:
			o.rig.anim.speed_scale = _anim_before[o]
	_anim_before.clear()


func _bystanders_and_allies() -> Array:
	var out: Array = []
	var crowd: Variant = get_parent().get("crowd")
	if crowd:
		out.append_array(crowd.bystanders)
	var joins: Variant = get_parent().get("joins")
	if joins:
		out.append_array(joins.allies_fighting())
	return out

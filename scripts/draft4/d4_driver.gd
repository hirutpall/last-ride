class_name D4Driver
extends CharacterBody3D
## A driver in the Draft 4 fight.
##  - Milestone 2: his stance, and his reactions to Player 1's strikes (a
##    head or body flinch with a small push back; a bigger stagger on the
##    chain's big hit). He counts every strike that lands.
##  - Milestone 4: the driver brain (GDD "Driver behaviour"). D4Brain gives
##    him an attacker slot or not; he then runs four states (`mind`):
##      CIRCLING   (slot) sideways around Player 1, stepping in and out;
##      IDLE       (no slot) waits on the outer ring;
##      ATTACKING  walks up and punches when his swing is due;
##      RETREATING steps back to the ring after the punch, then circles.
##    The punch: a wind-up set by his build (Fat slowest), then the blow
##    for his build's damage if Player 1 is in reach and can be hit.
##    A strike that lands on him during his wind-up interrupts the punch.
##  - Knockdowns (core, built early): his strikes count towards his next
##    knockdown (6, 5, 4, 3); then he lies 4 s and gets up in 1 s. A
##    countered heavy completes the count at once (designer change).
##  - Milestone 5: the counter icon shows over his head for the last 0.6 s
##    of his wind-up (`counter_open()`); a dodged punch hits nothing; as the
##    third driver of a chain he may block (`block_strike()`), as the
##    fourth he may block and hit back (`counter_back()`).
##  - Milestone 6: he may counter (30%) or block (20%) Player 1's ordinary
##    strikes (`defend_roll()`), with no warning.
##  - Designer change: his attacks are heavy (the "!", counterable and
##    chainable; the brain starts heavy waves) or light (a glowing spark
##    near his head; quicker, 70% damage, counterable alone).
## `swing()` makes him punch at once (debug key).
## Numbers: [d4_brain], [d4_reactions], [d4_builds] in the data file.

enum State { IDLE, REACT, SWING, DOWN }
enum Mind { CIRCLING, IDLE, ATTACKING, RETREATING }

var fight: D4Fight
var rig: D4Rig
var build: int = D4Builds.Build.NORMAL
## "A" to "F".
var letter := "A"
## What his body is doing (stance and moving, reacting, punching, down).
var state := State.IDLE
var state_time := 0.0
## What the brain wants (only followed while `state` is IDLE).
var mind := Mind.IDLE
var mind_time := 0.0
## Set by D4Brain: he is one of the (at most three) attackers.
var has_slot := false
## Strikes that landed on him (never reset).
var strikes_taken := 0
## Knockdowns so far (0 to 4; after 4 he needs the finisher), and the
## strikes counted towards the next one (both never reset otherwise).
var knockdowns := 0
var count := 0
## The last reaction he played (for tests).
var last_reaction := ""
## For tests: punches thrown, punches that hit Player 1, punches cut short.
var punches := 0
var punches_landed := 0
var punches_interrupted := 0
## Milestone 5: Player 1 has dodged his current punch (counter or chain
## dodge): the blow hits nothing.
var dodged := false
## The counter icon above his head.
var icon: Label3D
## Designer change: his current (or last) attack is heavy (the "!",
## counterable and chainable) or light (the spark: quicker, weaker,
## counterable alone).
var heavy := true
## For tests: heavy and light attacks started (the walk-up counts).
var heavies := 0
var lights := 0
## The glowing spark near his head that warns of a light attack.
var spark: MeshInstance3D

var _n := {}
var _swing_clock := 0.0
var _swing_due := 0.0
var _circle_dir := 1.0
var _turn_left := 0.0
var _phase := 0.0
var _state_length := 0.0
var _swing_hit_at := 0.0
var _swing_done := false
var _windup := 0.65
var _icon_time := 0.6
var _light_windup := 0.45
var _light_damage := 0.7
var _needed: Array = [6, 5, 4, 3]
var _getup_len := 1.0
## His own speed (1 = normal; [d4_slow] slow_speed while slowed) and the
## animation speed before it is applied.
var slow := 1.0
var _anim_speed := 1.0
var _tween: Tween


## Call before adding him to the scene.
func setup(driver_letter: String, driver_build: int, trousers: Color, towel: bool) -> void:
	letter = driver_letter
	build = driver_build
	rig = D4Rig.new()
	rig.build = build
	rig.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"), towel, trousers)
	add_child(rig)


func _ready() -> void:
	for key: String in ["reaction_speed", "knockback", "heavy_knockback", "knockback_time", "driver_punch_reach"]:
		_n[key] = float(Config.value("d4_reactions", key))
	for key: String in ["circle_distance", "wait_distance", "circle_speed", "step_in_out", "step_period",
			"wait_speed", "approach_speed", "punch_distance", "give_up", "punch_recover", "retreat_speed",
			"retreat_min", "separation", "separation_speed", "turn_speed", "clip_speed"]:
		_n[key] = float(Config.value("d4_brain", key))
	_n.turn_around = Config.value("d4_brain", "turn_around")
	_windup = float(Config.value("d4_brain", "punch_windup")[build])
	_icon_time = Config.value("d4_counter", "icon_time")
	_light_windup = float(Config.value("d4_attacks", "light_windup")[build])
	_light_damage = Config.value("d4_attacks", "light_damage")
	_needed = Config.value("d4_knockdown", "strikes_needed")
	_build_icon()
	_build_spark()
	_circle_dir = 1.0 if randf() < 0.5 else -1.0
	_turn_left = randf_range(_n.turn_around[0], _n.turn_around[1])
	_phase = randf() * TAU
	collision_layer = 1 | D4Fight.DRIVER_LAYER
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32 * float(D4Builds.shape(build).width)
	capsule.height = rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone("mixamorig_Head")).origin.y + 0.25
	shape.shape = capsule
	shape.position.y = capsule.height / 2.0
	add_child(shape)
	rig.play("fight_idle")


func can_be_hit() -> bool:
	return state != State.DOWN


## Able to hold an attacker slot (not down; stunned comes with Milestone 8).
func can_fight() -> bool:
	return state != State.DOWN


func is_down() -> bool:
	return state == State.DOWN


func is_out() -> bool:
	return false


## True while his punch is being prepared (Milestone 5 shows the counter
## icon then).
func is_winding_up() -> bool:
	return state == State.SWING and not _swing_done


## Called by D4Brain when he gets an attacker slot (`attack_now`: the extra
## chain attacker, who attacks straight away).
func take_slot(attack_now := false) -> void:
	has_slot = true
	# His first swing comes a little sooner than a full rhythm.
	_swing_clock = 0.0
	_swing_due = 0.0 if attack_now else _interval() * randf_range(0.3, 1.0)


## A Player 1 strike lands. `heavy`: the chain's big hit. It counts towards
## his next knockdown; `knock_out_count` (a countered heavy, designer
## change) completes that count at once.
func take_strike(from: Node3D, move: String, heavy: bool, knock_out_count := false) -> void:
	strikes_taken += 1
	if is_winding_up():
		punches_interrupted += 1
	if knockdowns < _needed.size():
		count = int(_needed[knockdowns]) if knock_out_count else count + 1
		if count >= int(_needed[knockdowns]):
			_knocked_down(from)
			return
	var body_moves: Array = Config.value("d4_freeflow", "body_moves")
	last_reaction = "hit_heavy" if heavy else ("hit_body" if body_moves.has(move) else "hit_head")
	_play(last_reaction, _n.reaction_speed, 0.0)
	_set_state(State.REACT)
	_state_length = rig.length_of(last_reaction) / _n.reaction_speed
	velocity = Vector3.ZERO
	# Pushed back, away from the striker.
	var away := global_position - from.global_position
	away.y = 0.0
	if away.length() < 0.01:
		away = global_transform.basis.z
	_face(-away)
	_stop_tween()
	var to: Vector3 = global_position + away.normalized() * (_n.heavy_knockback if heavy else _n.knockback)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "global_position", to, _n.knockback_time * (2.0 if heavy else 1.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## One punch at Player 1 right now, heavy or light (`heavy`): debug keys,
## and the brain's attacks when he reaches Player 1.
func swing() -> void:
	if state != State.IDLE:
		return
	if not heavy and fight:
		fight.brain.note_light()
	_set_state(State.SWING)
	_swing_done = false
	var windup := _windup if heavy else _light_windup
	_swing_hit_at = windup
	dodged = false
	velocity = Vector3.ZERO
	punches += 1
	_face_player(1.0)
	# The clip is slowed or sped so its blow lands after the wind-up.
	_play("driver_punch", D4Animations.hit_time("driver_punch") / windup, 0.0)
	if fight:
		fight.driver_attack_started.emit(self, windup)


## Down for `time` seconds (default: [d4_knockdown] down_time + getup_time),
## getting up in the last `getup` seconds. He gives up his slot, and can't
## attack, defend or be struck meanwhile. (Also the arena's K debug key.)
func knock_down(time := -1.0, getup := -1.0) -> void:
	if getup < 0.0:
		getup = Config.value("d4_knockdown", "getup_time")
	if time < 0.0:
		time = float(Config.value("d4_knockdown", "down_time")) + getup
	_stop_tween()
	_set_state(State.DOWN)
	_state_length = time
	_getup_len = getup
	velocity = Vector3.ZERO
	_play("knockdown", 1.0, 0.0)


## His count is complete: a knockdown (the next one needs fewer strikes).
func _knocked_down(from: Node3D) -> void:
	count = 0
	knockdowns += 1
	last_reaction = "knockdown"
	knock_down()
	var away := global_position - from.global_position
	away.y = 0.0
	if away.length() > 0.01:
		_face(-away)
		_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_tween.tween_property(self, "global_position", global_position + away.normalized() * _n.heavy_knockback, _n.knockback_time * 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if fight:
		fight.driver_knocked_down.emit(self, knockdowns)


## Strikes still needed for his next knockdown (0 once he needs the
## finisher).
func strikes_to_knockdown() -> int:
	return int(_needed[knockdowns]) - count if knockdowns < _needed.size() else 0


## Four knockdowns done: only the finisher (Milestone 8) puts him out.
func needs_finisher() -> bool:
	return knockdowns >= _needed.size()


func _physics_process(delta: float) -> void:
	delta = _update_slow(delta)
	state_time += delta
	mind_time += delta
	_swing_clock += delta
	match state:
		State.REACT:
			if state_time >= _state_length * 0.8:
				_set_state(State.IDLE)
				if mind == Mind.ATTACKING:
					_set_mind(Mind.RETREATING)  # his punch was cut short
		State.SWING:
			var p := fight.player if fight else null
			if not _swing_done and state_time >= _swing_hit_at:
				_swing_done = true
				# A light blow during a heavy counter chain is harmless (designer change).
				var harmless: bool = not heavy and p != null and p.heavy_chain_running()
				if p and not dodged and not harmless and D4Player.flat_distance(p.global_position, global_position) <= _n.driver_punch_reach:
					if p.take_hit(self, D4Builds.damage(build) * (1.0 if heavy else _light_damage)):
						punches_landed += 1
			if _swing_done and state_time >= _swing_hit_at + _n.punch_recover:
				_set_state(State.IDLE)
				_set_mind(Mind.RETREATING)
		State.DOWN:
			if state_time >= _state_length - _getup_len and rig.current() == "knockdown":
				_play("get_up", rig.length_of("get_up") / _getup_len, 0.0)
			if state_time >= _state_length:
				_set_state(State.IDLE)
				_set_mind(Mind.IDLE)
		State.IDLE:
			_think(delta)
	global_position.y = 0.0
	_update_icon()
	_update_spark()


## The four brain states, while he is free to move.
func _think(delta: float) -> void:
	var p := fight.player if fight else null
	if p == null or not fight.brain.enabled:
		velocity = Vector3.ZERO
		if p:
			_face_player(delta)
		_loop("fight_idle", 1.0)
		return
	var to := p.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var toward := to / dist if dist > 0.01 else -global_transform.basis.z
	var side := toward.cross(Vector3.UP)
	var v := Vector3.ZERO
	match mind:
		Mind.IDLE:
			if has_slot:
				_set_mind(Mind.CIRCLING)
			v = _ring(toward, dist, _n.wait_distance, _n.wait_speed, side, delta)
		Mind.CIRCLING:
			if not has_slot:
				_set_mind(Mind.IDLE)
			elif _swing_clock >= _swing_due:
				_attack()
			else:
				_phase += delta * TAU / _n.step_period
				var ring: float = _n.circle_distance + sin(_phase) * _n.step_in_out
				v = _ring(toward, dist, ring, _n.circle_speed, side, delta)
		Mind.ATTACKING:
			if dist <= _n.punch_distance + 0.1:
				# Light wind-ups come at least light_gap apart (designer change):
				# too soon after another, he holds until the gap has passed.
				if heavy or fight.brain.light_free():
					swing()
					return
			elif mind_time > _n.give_up:
				_set_mind(Mind.RETREATING)
			else:
				v = toward * _n.approach_speed
		Mind.RETREATING:
			if has_slot and mind_time >= _n.retreat_min and _swing_clock >= _swing_due:
				_attack()
			elif dist >= _n.circle_distance - 0.1:
				_set_mind(Mind.CIRCLING if has_slot else Mind.IDLE)
			else:
				v = -toward * _n.retreat_speed
	v += _separation()
	velocity = v * slow
	move_and_slide()
	_face_player(delta)
	_animate()


## Movement on a ring `radius` metres from Player 1: in or out to the ring,
## and sideways at `speed`, turning around now and then.
func _ring(toward: Vector3, dist: float, radius: float, speed: float, side: Vector3, delta: float) -> Vector3:
	_turn_left -= delta
	if _turn_left <= 0.0:
		_turn_left = randf_range(_n.turn_around[0], _n.turn_around[1])
		if randf() < 0.5:
			_circle_dir = -_circle_dir
	var radial := clampf((dist - radius) * 2.0, -_n.approach_speed, _n.approach_speed)
	return toward * radial + side * _circle_dir * speed


## A push away from drivers who are too close.
func _separation() -> Vector3:
	var push := Vector3.ZERO
	for other: Node3D in fight.drivers:
		if other == self or not is_instance_valid(other):
			continue
		var away := global_position - other.global_position
		away.y = 0.0
		var d := away.length()
		if d < _n.separation and d > 0.001:
			push += away / d * (1.0 - d / _n.separation)
	return push * _n.separation_speed


func _attack() -> void:
	# During a heavy counter chain no light attack starts (designer change):
	# if the roll says light, he waits a moment and tries again.
	# Waiting for Player 1's counter-strike: no new attack yet.
	if fight.player and fight.player.is_queued(self):
		_swing_due = _swing_clock + 0.3
		return
	# Planned to follow a heavy wave: he waits for his turn.
	if fight.brain.in_wave_plan(self):
		_swing_due = _swing_clock + 0.2
		return
	var paused := _lights_off()
	var is_heavy: bool = fight.brain.choose_heavy(self, paused)
	if paused and not is_heavy:
		_swing_due = _swing_clock + 0.3
		return
	_begin_attack(is_heavy)


## Starts an attack (walks up, then punches): heavy or light.
func _begin_attack(is_heavy: bool) -> void:
	heavy = is_heavy
	if heavy:
		heavies += 1
	else:
		lights += 1
	_set_mind(Mind.ATTACKING)
	_swing_clock = 0.0
	_swing_due = _interval()


## Seconds until his next swing: his build's rhythm, randomised.
func _interval() -> float:
	return D4Builds.swing_interval(build) * randf_range(
			Config.value("freeflow_driver", "attack_interval_min"), Config.value("freeflow_driver", "attack_interval_max"))


## Picks the walking clip from how he moves relative to where he faces.
func _animate() -> void:
	var v := velocity
	v.y = 0.0
	var speed := v.length()
	if speed < 0.15:
		_loop("fight_idle", 1.0)
		return
	var forward := v.dot(-global_transform.basis.z)
	var right := v.dot(global_transform.basis.x)
	var clip := ""
	if absf(right) > absf(forward):
		clip = "strafe_right" if right > 0.0 else "strafe_left"
	else:
		clip = "walk" if forward > 0.0 else "step_back"
	_loop(clip, clampf(speed / _n.clip_speed, 0.5, 2.5))


func _loop(clip: String, speed: float) -> void:
	if rig.current() != clip:
		rig.play(clip)
	_anim_speed = speed
	rig.anim.speed_scale = speed * slow


func _play(clip: String, speed: float, from: float) -> void:
	_anim_speed = 1.0
	rig.anim.speed_scale = slow
	rig.play(clip, speed, from)


func _face_player(delta: float) -> void:
	var p := fight.player if fight else null
	if p == null:
		return
	var to := p.global_position - global_position
	to.y = 0.0
	if to.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(_n.turn_speed * delta, 0.0, 1.0))


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0


func _set_mind(m: Mind) -> void:
	mind = m
	mind_time = 0.0


func _stop_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null


func _face(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)


## Seconds until his punch's blow (0 if he isn't winding up).
func time_to_blow() -> float:
	return maxf(_swing_hit_at - state_time, 0.0) if is_winding_up() else 0.0


## The counter icon shows (heavy attacks only): the last icon_time seconds
## of his wind-up, until Player 1 dodges the punch.
func counter_open() -> bool:
	return heavy and is_winding_up() and not dodged and time_to_blow() <= _icon_time


## He blocks one of Player 1's strikes and hits back (an ordinary strike,
## Milestone 6, or the fourth chained counter-strike)
## (the strike doesn't count). Returns his damage.
func counter_back(from: Node3D) -> float:
	_stop_tween()
	_set_state(State.REACT)
	_set_mind(Mind.RETREATING)
	velocity = Vector3.ZERO
	_face(from.global_position - global_position)
	last_reaction = "driver_counter"
	var hit := D4Animations.hit_time("driver_counter")
	_play("driver_counter", 1.4, maxf(hit - 0.15, 0.0))
	_state_length = (rig.length_of("driver_counter") - hit) / 1.4 / 0.8
	return D4Builds.damage(build)


func _build_icon() -> void:
	icon = Label3D.new()
	icon.text = "!"
	icon.font_size = 160
	icon.outline_size = 36
	icon.pixel_size = float(Config.value("d4_counter", "icon_size")) / 160.0
	icon.modulate = Config.value("d4_counter", "icon_color")
	icon.outline_modulate = Color(0.1, 0.05, 0.0)
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.fixed_size = false
	icon.render_priority = 10
	icon.outline_render_priority = 9
	icon.visible = false
	add_child(icon)


func _update_icon() -> void:
	var show := counter_open()
	icon.visible = show
	if show:
		var head: Node3D = rig.joints.get("head")
		var top: Vector3 = head.global_position if head else global_position + Vector3.UP * 1.7
		icon.global_position = top + Vector3.UP * float(Config.value("d4_counter", "icon_height"))
		# Pulses as the blow comes near.
		icon.scale = Vector3.ONE * (1.0 + 0.25 * (1.0 - time_to_blow() / _icon_time))


## Walking up to punch, or punching.
func is_attacking() -> bool:
	return mind == Mind.ATTACKING or state == State.SWING


## He blocks a strike (no damage to anyone; it doesn't count).
func block_strike(from: Node3D) -> void:
	_stop_tween()
	_set_state(State.REACT)
	if mind == Mind.ATTACKING:
		_set_mind(Mind.RETREATING)
	velocity = Vector3.ZERO
	_face(from.global_position - global_position)
	last_reaction = "driver_block"
	_play("driver_block", 1.5, 0.0)
	_state_length = 0.9


## Milestone 6: his answer to one of Player 1's ordinary strikes, rolled at
## the blow: "counter" (30%), "block" (20%) or "land". He can't defend while
## down or getting up (stunned and being helped come with Milestones 7-8),
## or when the fight's driver defence is switched off.
func defend_roll() -> String:
	if fight == null or not fight.drivers_defend or not can_defend():
		return "land"
	var roll := randf()
	var counter: float = Config.value("d4_defence", "counter_chance")
	if roll < counter:
		return "counter"
	if roll < counter + float(Config.value("d4_defence", "block_chance")):
		return "block"
	return "land"


## Able to block or counter: standing (not down, getting up, stunned or
## being helped).
func can_defend() -> bool:
	return state != State.DOWN


## The brain makes him follow a heavy wave: a heavy attack straight away
## (if he is free to; returns false otherwise). Walking in for a light
## attack, he turns it into the heavy.
func attack_heavy_now() -> bool:
	if not has_slot or (fight.player and fight.player.is_queued(self)):
		return false
	if state == State.IDLE and mind == Mind.ATTACKING and not heavy:
		heavy = true
		lights -= 1
		heavies += 1
		fight.brain.attacks_total -= 1  # the light he gave up isn't counted
		return true
	if state != State.IDLE or mind == Mind.ATTACKING:
		return false
	_begin_attack(true)
	return true


## His heavy attack is under way (walking up or winding up): he can join a
## counter chain.
func heavy_attacking() -> bool:
	return heavy and ((state == State.IDLE and mind == Mind.ATTACKING) or is_winding_up())


## The spark shows: a light attack's whole wind-up, until Player 1 dodges it.
## Counter now counters it alone (no chain).
func light_open() -> bool:
	return not heavy and is_winding_up() and not dodged and not _lights_off()


func _build_spark() -> void:
	spark = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * float(Config.value("d4_attacks", "light_spark_size"))
	quad.material = D4Impact._glow_material(Config.value("d4_attacks", "light_spark_color"), BaseMaterial3D.BILLBOARD_ENABLED)
	spark.mesh = quad
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spark.visible = false
	add_child(spark)


func _update_spark() -> void:
	var show := light_open()
	spark.visible = show
	if show:
		var head: Node3D = rig.joints.get("head")
		var top: Vector3 = head.global_position if head else global_position + Vector3.UP * 1.7
		# Beside his head, towards Player 1's side, flickering.
		spark.global_position = top + Vector3.UP * 0.15 + global_transform.basis.x * 0.22
		spark.scale = Vector3.ONE * (0.8 + 0.4 * absf(sin(state_time * 40.0)))


## Player 1 is in a heavy counter chain: light attacks are harmless, show
## no spark and don't start.
func _lights_off() -> bool:
	return fight != null and fight.player != null and fight.player.heavy_chain_running()


## Designer change: outside a heavy counter chain while it runs, he slows
## down. Eases `slow` towards its target and returns his slowed delta.
func _update_slow(delta: float) -> float:
	var want := 1.0
	if fight and fight.is_slowed(self):
		want = Config.value("d4_slow", "slow_speed")
	var blend: float = Config.value("d4_slow", "slow_blend")
	slow = move_toward(slow, want, delta * (1.0 - float(Config.value("d4_slow", "slow_speed"))) / maxf(blend, 0.01))
	rig.anim.speed_scale = _anim_speed * slow
	if _tween and _tween.is_valid():
		_tween.set_speed_scale(slow)
	return delta * slow

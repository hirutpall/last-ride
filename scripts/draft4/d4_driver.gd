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

enum State { IDLE, REACT, SWING, DOWN, STUNNED, CALLING }
enum Mind { CIRCLING, IDLE, ATTACKING, RETREATING, HELPING }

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
## Milestone 7: out for good (the finisher, Milestone 8; the arena's J key
## for now). He stays on the ground and no one helps him.
var out := false
## Draft 20 (D20Feel): how much further a blow throws him (1 = as in the yard).
var thrown := 1.0
## Milestone 7 helpers: the downed driver he is helping, and the driver
## helping him (while he is down).
var helping: D4Driver = null
var helper: D4Driver = null
## The knockdown-stage circle above his head (Draft 3's DriverMarkers).
var markers: DriverMarkers
## Milestone 10 (Driver A): hit back with a heavy, then make the phone call.
signal call_started(driver: Node3D)
signal call_ended(driver: Node3D)
var _lunge_pending := false
var _call_pending := false
var _call_time := 2.0
## Milestone 10: getting unstuck around the parked autos.
var _stuck_at := Vector3.ZERO
var _stuck_time := 0.0
## For tests: unstuck nudges so far.
var nudges := 0
## For tests: helps given (pulls begun) and helps stopped by Player 1.
var helps := 0
var helps_stopped := 0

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
## Draft 5 (D5Reckless, the taunt's effect): his heavies hit for heavy_scale
## times his build's damage. A swing keeps the damage and icon time it
## started with.
var heavy_scale := 1.0
var _swing_scale := 1.0
var _swing_icon := 0.6
var _light_windup := 0.45
var _light_damage := 0.7
var _needed: Array = [6, 5, 4, 3]
var _getup_len := 1.0
## His own speed (1 = normal; [d4_slow] slow_speed while slowed) and the
## animation speed before it is applied.
var slow := 1.0
var _anim_speed := 1.0
## Being pulled up by his helper (the short time on the ground applies).
var _helped := false
## Player 1 stopped his helper: no more help until his next knockdown.
var _help_refused := false
## Helping: he has reached the downed driver and is pulling.
var _pulling := false
var _speed_loss := 0.07
var _tween: Tween


## Draft 5: the rig class to build (null: D4Rig). The Draft 5 arena uses
## D5Rig, whose arms can reach (pulling a downed driver by the wrists).
var rig_script: Script
## Draft 5 (D5Brain formation): his place on a ring round Player 1, an angle
## (radians, NAN = none: the Draft 4 sideways wander) at formation_radius.
var formation_angle := NAN
var formation_radius := 0.0
## Draft 6 (designer change, D5Spacing): his spot round Player 1 while he
## attacks, an angle as formation_angle (NAN = none: straight in, Draft 4).
## He goes round to it at punching distance and swings only there.
var attack_angle := NAN
## Draft 5: a hostile NPC fighting as a driver (D5Enemy): not counted in
## "Drivers left", never helps or is helped.
var is_npc := false
## Draft 5: who his current attack goes at (null: Player 1). The brain sends
## some attacks at an ally NPC (anything with take_hit(from, damage) and
## is_out()). Cleared when the attack ends.
var attack_target: Node3D
## Draft 6 Milestone 6 (D6Attacks): his attack's special kind: "" (a punch),
## "charge" (Fat heavy) or "grab" (rare light). (The double jab was removed.)
var special := ""
## Draft 6: no "!", no spark and no counter chain for this attack.
var _no_counter := false
## Draft 6: the next blow's damage instead of his own (-1: his own).
var _damage_override := -1.0


## Call before adding him to the scene.
func setup(driver_letter: String, driver_build: int, trousers: Color, towel: bool) -> void:
	letter = driver_letter
	build = driver_build
	rig = rig_script.new() if rig_script else D4Rig.new()
	rig.build = build
	rig.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"), towel, trousers)
	add_child(rig)


func _ready() -> void:
	add_to_group("d19_people")  # (whom a flying body can meet: D6LegStrike)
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
	_speed_loss = Config.value("knockdowns", "speed_loss_per_knockdown")
	for key: String in ["helped_down_time", "help_run_speed", "help_reach", "last_down_time"]:
		_n[key] = float(Config.value("d4_help", key))
	markers = DriverMarkers.new()
	add_child(markers)
	markers.phone = rig.phone
	markers.head = rig.joints.get("head")
	_build_icon()
	_build_spark()
	_circle_dir = 1.0 if randf() < 0.5 else -1.0
	_turn_left = randf_range(_n.turn_around[0], _n.turn_around[1])
	_phase = randf() * TAU
	collision_layer = 1 | D4Fight.DRIVER_LAYER
	D28Solid.driver(self)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32 * float(D4Builds.shape(build).width)
	capsule.height = rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone("mixamorig_Head")).origin.y + 0.25
	shape.shape = capsule
	shape.position.y = capsule.height / 2.0
	add_child(shape)
	rig.play("fight_idle")


## Player 1 can strike him: when he is up, and on the ground too if he is
## the last driver left (Milestone 7).
func can_be_hit() -> bool:
	if out:
		return false
	if state == State.CALLING:
		return false  # Milestone 10: can't be hurt while calling
	return state != State.DOWN or (fight != null and fight.is_last(self))


## Able to hold an attacker slot (not down, out or helping; stunned comes
## with Milestone 8).
func can_fight() -> bool:
	return state != State.DOWN and state != State.CALLING and not out and mind != Mind.HELPING


func is_down() -> bool:
	return state == State.DOWN


func is_out() -> bool:
	return out


func is_helping() -> bool:
	return mind == Mind.HELPING


## Milestone 7: the brain sends him to pull `d` up.
func start_help(d: D4Driver) -> void:
	helping = d
	d.helper = self
	_pulling = false
	has_slot = false
	_set_mind(Mind.HELPING)
	fight.driver_help_started.emit(self)


## He stops helping (done, the driver got up, or Player 1 hit him).
func stop_help() -> void:
	if helping and is_instance_valid(helping) and helping.helper == self:
		helping.lose_helper()
	helping = null
	_pulling = false
	if mind == Mind.HELPING:
		_set_mind(Mind.IDLE)


## His helper has reached him: the time on the ground becomes
## helped_down_time (he gets up at once if that has passed already).
func begin_help() -> void:
	if state != State.DOWN or state_time >= _state_length - _getup_len:
		return  # already getting up on his own
	_helped = true
	_state_length = maxf(_n.helped_down_time, state_time) + _getup_len


## His helper was stopped: his normal time on the ground comes back (unless
## he is already being pulled up).
func lose_helper() -> void:
	_help_refused = true
	helper = null
	if _helped and state == State.DOWN and state_time < _state_length - _getup_len:
		_helped = false
		_state_length = _down_time() + _getup_len


## Seconds on the ground before getting up: [d4_knockdown] down_time, or
## [d4_help] last_down_time for the last driver left.
func _down_time() -> float:
	if fight != null and fight.is_last(self):
		return _n.last_down_time
	return Config.value("d4_knockdown", "down_time")


## Out for good (the finisher in Milestone 8; the arena's J key now): he
## goes down and stays there.
func put_out(clip := "knockdown") -> void:
	if out:
		return
	out = true
	has_slot = false
	if helping:
		stop_help()
	if helper and is_instance_valid(helper):
		helper.stop_help()
	if state != State.DOWN:
		knock_down()
		if clip != "knockdown":
			_play(clip, 1.0, 0.0)  # the finisher's own fall
		_fall_loose(clip, Vector3.ZERO, true)
	elif clip != "knockdown":
		_play(clip, 1.0, rig.length_of(clip))  # already lying: stays down
	_state_length = INF
	if fight:
		fight.driver_out.emit(self)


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
	if d7_opening_guard():
		d7_shrugged += 1
		return  # Draft 7 ([d7_opening]): after the first strike he ignores hits until his call
	if fight:
		fight.body_hit.emit(self, from, move, heavy, 0.0)  # Draft 6: the blood (D6Blood)
	strikes_taken += 1
	if fight and from == fight.player:
		note_player_hit()  # Draft 7: hit lock
	if is_winding_up():
		punches_interrupted += 1
	if mind == Mind.HELPING:
		helps_stopped += 1
		stop_help()  # Player 1 hit the helper: the help stops
	if knockdowns < _needed.size():
		count = needed_now() if knock_out_count else count + 1
		if count >= needed_now():  # (Draft 7: + d7_extra for each return)
			_knocked_down(from)
			return
	if state == State.DOWN:
		return  # the last driver, struck on the ground: it counts, he stays down
	var body_moves: Array = Config.value("d4_freeflow", "body_moves")
	last_reaction = "hit_heavy" if heavy else ("hit_body" if body_moves.has(move) else "hit_head")
	var flinch := D20Hurt.clip(rig, move, last_reaction)  # Draft 21 fixes: where he was hit
	var pace: float = _n.reaction_speed * (float(Config.value("d20_hurt", "heavy_speed")) if heavy and flinch != last_reaction else 1.0)
	_play(flinch, pace, 0.0)
	_set_state(State.REACT)
	_state_length = rig.length_of(flinch) / pace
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
	D28Solid.glide(_tween, self, to, _n.knockback_time * (2.0 if heavy else 1.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## One punch at Player 1 right now, heavy or light (`heavy`): debug keys,
## and the brain's attacks when he reaches Player 1.
func swing() -> void:
	if state != State.IDLE:
		return
	if hit_locked():
		if mind == Mind.ATTACKING:
			_set_mind(Mind.RETREATING)  # Draft 7: hit lock, the attack is called off
		return
	if special != "" and fight and fight.get("specials") and fight.specials.swing(self):
		return  # Draft 6: D6Attacks runs this attack
	if not heavy and fight:
		fight.brain.note_light()
	_set_state(State.SWING)
	_swing_done = false
	var windup := _windup if heavy else _light_windup
	_swing_scale = heavy_scale if heavy else 1.0
	_swing_icon = _icon_time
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
		time = _down_time() + getup
	var was_down := state == State.DOWN
	_help_refused = false
	_stop_tween()
	if mind == Mind.HELPING:
		stop_help()
	_set_state(State.DOWN)
	_state_length = time
	_getup_len = getup
	_helped = false
	velocity = Vector3.ZERO
	if was_down:
		# Knocked down again on the ground (the last driver): he stays lying,
		# with a restarted timer.
		_play("knockdown", 1.0, rig.length_of("knockdown"))
	else:
		_play("knockdown", 1.0, 0.0)


## His count is complete: a knockdown (the next one needs fewer strikes).
func _knocked_down(from: Node3D) -> void:
	count = 0
	d7_extra = 0  # Draft 7: the return penalty ends with the knockdown
	knockdowns += 1
	rig.injury = knockdowns  # slumps and limps more (Milestone 7)
	last_reaction = "knockdown"
	knock_down()
	var away := global_position - from.global_position
	away.y = 0.0
	if away.length() > 0.01:
		_face(-away)
		_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		D28Solid.glide(_tween, self, global_position + away.normalized() * _n.heavy_knockback, _n.knockback_time * 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_fall_loose("knockdown", away)
	if fight:
		fight.driver_knocked_down.emit(self, knockdowns)


## Draft 19 M9: he falls loosely (D19Ragdoll) instead of to the end of `clip`; the ones
## that are not in [d19_ragdoll] clips are staged finishers and stay as they are.
## `away` = where the blow sends him (zero: away from Player 1).
func _fall_loose(clip: String, away: Vector3, dies := false) -> void:
	if not D19Ragdoll.on():
		return
	var clips: Dictionary = Config.value("d19_ragdoll", "clips")
	if not clips.has(clip) or rig.scale != Vector3.ONE:
		return
	if not dies and _state_length - _getup_len < float(Config.value("d19_ragdoll", "least_down")):
		return  # (up again before he could fall)
	if away.length() < 0.01 and fight and fight.player:
		away = global_position - fight.player.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else global_transform.basis.z
	var push := float(Config.value("d19_ragdoll", "push_death" if dies else "push_hit"))
	if D19Ragdoll.fall(rig, self, away * push * thrown + Vector3.UP * float(Config.value("d19_ragdoll", "push_up")), float(clips[clip])):
		rig.ragdoll.gets_up = not dies
		_stop_tween()  # (the push takes him along instead)


## Strikes still needed for his next knockdown (0 once he needs the
## finisher).
func strikes_to_knockdown() -> int:
	return needed_now() - count if knockdowns < _needed.size() else 0


## Four knockdowns done: only the finisher (Milestone 8) puts him out.
func needs_finisher() -> bool:
	return knockdowns >= _needed.size()


func _physics_process(delta: float) -> void:
	_hit_lock = maxf(_hit_lock - delta, 0.0)  # Draft 7 (real time, not slowed)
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
				if has_meta("d7_counter_back"):
					remove_meta("d7_counter_back")  # Draft 7: his counter (D7CounterBack)
					if p and not dodged:
						D7CounterBack.punish(self, p)
					else:
						_damage_override = -1.0
				elif _ally_target_ok():
					if D4Player.flat_distance(attack_target.global_position, global_position) <= _n.driver_punch_reach + 0.2:
						if attack_target.take_hit(self, _blow_damage()):
							punches_landed += 1
				elif p and not dodged and not harmless and not (no_hit_back() and player_on_me()) and D4Player.flat_distance(p.global_position, global_position) <= _n.driver_punch_reach:  # (Draft 7: not while Player 1 is attacking him)
					if p.take_hit(self, _blow_damage()):
						punches_landed += 1
			if _swing_done and state_time >= _swing_hit_at + _n.punch_recover:
				_set_state(State.IDLE)
				_set_mind(Mind.RETREATING)
		State.DOWN:
			# (A finished knockdown clip, current "", still counts: the clip is
			# shorter than his time on the ground.)
			if state_time >= _state_length - _getup_len and (rig.current() == "knockdown" or (rig.current() == "" and rig.anim.assigned_animation == "knockdown")):
				if _helped and helper and is_instance_valid(helper):
					# Pulled up by his helper: both clips together.
					_play("helped_up", rig.length_of("helped_up") / _getup_len, 0.0)
					helper.pull_now(_getup_len)
				else:
					_play("get_up", rig.length_of("get_up") / _getup_len, 0.0)
			if state_time >= _state_length:
				_set_state(State.IDLE)
				_set_mind(Mind.IDLE)
				_helped = false
				if helper and is_instance_valid(helper):
					helper.stop_help()
				helper = null
				fight.driver_got_up.emit(self)  # Milestone 11 (audio)
		State.IDLE:
			if _lunge_pending and mind != Mind.ATTACKING:
				_lunge_pending = false
				if fight.brain.enabled and not fight.over:
					_begin_attack(true)  # Milestone 10: he hits back (a heavy, with the "!")
			if _call_pending and not _lunge_pending and mind != Mind.ATTACKING:
				_start_call()
			elif mind == Mind.HELPING:
				_help(delta)
			else:
				_think(delta)
		State.CALLING:
			velocity = Vector3.ZERO
			_face_player(delta)
			if state_time >= _call_time:
				_set_state(State.IDLE)
				_set_mind(Mind.IDLE)
				call_ended.emit(self)
	global_position.y = 0.0
	_update_icon()
	_update_spark()
	_update_cues(delta)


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
			v = _ring(toward, dist, _n.wait_distance, _n.wait_speed, side, delta) if is_nan(formation_angle) else _formation(p, delta)
		Mind.CIRCLING:
			if not has_slot:
				_set_mind(Mind.IDLE)
			elif _swing_clock >= _swing_due:
				_attack()
			else:
				_phase += delta * TAU / _n.step_period
				var ring: float = _n.circle_distance + sin(_phase) * _n.step_in_out
				v = _ring(toward, dist, ring, _n.circle_speed, side, delta) if is_nan(formation_angle) else _formation(p, delta)
		Mind.ATTACKING:
			if _ally_target_ok():
				var ta := attack_target.global_position - global_position
				ta.y = 0.0
				dist = ta.length()
				toward = ta / dist if dist > 0.01 else toward
			if not _ally_target_ok() and not is_nan(attack_angle) and not _at_attack_spot(p, dist):
				# Draft 6: round to his spot first (spaced from the others).
				if mind_time > _n.give_up:
					_set_mind(Mind.RETREATING)
				else:
					v = _to_attack_spot(p)
			elif special != "" and fight.get("specials") and fight.specials.start_from(self, dist):
				swing()  # Draft 6: the shoulder charge starts from further off
				return
			elif dist <= _n.punch_distance + 0.1:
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
			elif dist >= (_n.circle_distance if is_nan(formation_angle) else formation_radius) - 0.1:
				_set_mind(Mind.CIRCLING if has_slot else Mind.IDLE)
			else:
				v = -toward * _n.retreat_speed
	v = _navigate(v, p, delta)
	if _busy():
		return
	v += _separation()
	if caught():
		v = Vector3.ZERO  # Draft 7: Player 1's strike is coming at him: he holds still
	# Slower with each knockdown (Milestone 7 limp).
	velocity = v * slow * _limp_speed()
	move_and_slide()
	_face_player(delta)
	_animate()


## Draft 20 (D20Enemy): he has just jumped off over something; nothing else moves him now.
func _busy() -> bool:
	return false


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
	if bool(Config.value("d7_spacing", "enabled")):
		return _gap_push()  # Draft 7 Milestone 3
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
	if fight.over:
		return  # Milestone 9: the fight is over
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
	if hit_locked():
		return  # Draft 7: hit lock, no new attack
	heavy = is_heavy
	special = fight.specials.pick(self) if fight and fight.get("specials") else ""  # Draft 6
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
		# Draft 7 designer change: a guarded backpedal (D7StepBackAnim).
		if clip == "step_back" and bool(Config.value("d7_step_back", "enabled")) and rig.anim.has_animation(D7StepBackAnim.NAME):
			var loops := speed / float(Config.value("d7_step_back", "metres_per_loop"))
			var rate := loops * rig.length_of(D7StepBackAnim.NAME)
			_loop(D7StepBackAnim.NAME, clampf(rate, float(Config.value("d7_step_back", "speed_min")), float(Config.value("d7_step_back", "speed_max"))))
			return
		# ... and the other way: a guarded step in towards Player 1 (D7StepBackAnim.IN_NAME).
		if clip == "walk" and _steps_in() and rig.anim.has_animation(D7StepBackAnim.IN_NAME):
			var loops_in := speed / float(Config.value("d7_step_in", "metres_per_loop"))
			_loop(D7StepBackAnim.IN_NAME, clampf(loops_in * rig.length_of(D7StepBackAnim.IN_NAME), float(Config.value("d7_step_in", "speed_min")), float(Config.value("d7_step_in", "speed_max"))))
			return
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
	if _ally_target_ok() and (mind == Mind.ATTACKING or state == State.SWING):
		var at := attack_target.global_position - global_position
		at.y = 0.0
		if at.length() > 0.05:
			rotation.y = lerp_angle(rotation.y, atan2(-at.x, -at.z), clampf(_n.turn_speed * delta, 0.0, 1.0))
		return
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
	if m != Mind.ATTACKING:
		attack_angle = NAN
	if m != Mind.ATTACKING and state != State.SWING:
		attack_target = null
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
	return heavy and is_winding_up() and not dodged and time_to_blow() <= _swing_icon and not _ally_target_ok() and not _no_counter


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
	D42Sign.dress(icon)      # Draft 42: hollow, with a ring


func _update_icon() -> void:
	if has_meta("d7_marked"):
		icon.visible = false  # Draft 7: D7Taunt draws his marker during the taunt
		return
	# Draft 7 designer change: countered (a heavy counter chain has him and his
	# counter-strike has not landed yet): the "!" stays, green ([d7_counter]).
	var countered := heavy and fight != null and fight.player != null and fight.player.chain_heavy and fight.player.is_queued(self) and can_fight()
	if countered:
		var h: Node3D = rig.joints.get("head")
		icon.visible = true
		icon.modulate = Config.value("d7_counter", "icon_ok_color")
		icon.scale = Vector3.ONE
		icon.global_position = (h.global_position if h else global_position + Vector3.UP * 1.7) + Vector3.UP * float(Config.value("d4_counter", "icon_height"))
		return
	icon.modulate = Config.value("d4_counter", "icon_color")
	var show := counter_open()
	icon.visible = show
	if show:
		var head: Node3D = rig.joints.get("head")
		var top: Vector3 = head.global_position if head else global_position + Vector3.UP * 1.7
		icon.global_position = top + Vector3.UP * float(Config.value("d4_counter", "icon_height"))
		# Pulses as the blow comes near.
		icon.scale = Vector3.ONE * (1.0 + 0.25 * (1.0 - time_to_blow() / _swing_icon))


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
		if no_hit_back():
			return "land"  # Draft 7: the one being attacked never hits back
		return "counter"
	if roll < counter + float(Config.value("d4_defence", "block_chance")):
		return "block"
	return "land"


## Able to block or counter: standing (not down, getting up, stunned or
## being helped).
func can_defend() -> bool:
	return state != State.DOWN and state != State.STUNNED and state != State.CALLING


## The brain makes him follow a heavy wave: a heavy attack straight away
## (if he is free to; returns false otherwise). Walking in for a light
## attack, he turns it into the heavy.
func attack_heavy_now() -> bool:
	if not has_slot or (fight.player and fight.player.is_queued(self)):
		return false
	if state == State.IDLE and mind == Mind.ATTACKING and not heavy:
		heavy = true
		special = fight.specials.pick(self) if fight.get("specials") else ""  # Draft 6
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
	return heavy and not _no_counter and special != "charge" and ((state == State.IDLE and mind == Mind.ATTACKING) or is_winding_up())


## The spark shows: a light attack's whole wind-up, until Player 1 dodges it.
## Counter now counters it alone (no chain).
func light_open() -> bool:
	return not heavy and is_winding_up() and not dodged and not _lights_off() and not _ally_target_ok() and not _no_counter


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
		if bool(Config.value("d7_chain_slow", "enabled")):
			want = Config.value("d7_chain_slow", "speed")  # Draft 7 designer change
			var join_speed: float = fight.d7_join_speed(self)
			if join_speed > 0.0:
				want = join_speed  # joining the chain: timed to swing before he is struck
	elif fight and not fight.focus_pair.is_empty() and not fight.focus_pair.has(self):
		want = fight.focus_others_speed  # Draft 6: a blocked combo's slow motion
	elif fight and (fight.taunt_slow < 1.0 or fight.taunt_held.has(self)):
		want = fight.taunt_slow if fight.taunt_slow < 1.0 else fight.taunt_held_speed  # Draft 7: the cigarette taunt's slow motion (D7Taunt)
	if fight and fight.others_slow < 1.0:
		want = minf(want, fight.others_slow)  # Draft 20: Player 1 dances with the stick (D20Weapon.take)
	var blend: float = Config.value("d4_slow", "slow_blend")
	slow = move_toward(slow, want, delta * (1.0 - float(Config.value("d4_slow", "slow_speed"))) / maxf(blend, 0.01))
	rig.anim.speed_scale = _anim_speed * slow
	if _tween and _tween.is_valid():
		_tween.set_speed_scale(slow)
	return delta * slow


## Milestone 7: slower with each knockdown ([knockdowns]
## speed_loss_per_knockdown).
func _limp_speed() -> float:
	return maxf(1.0 - _speed_loss * knockdowns, 0.5)


## Helping: run to the downed driver, then wait beside him until he is
## pulled up (`pull_now()`).
func _help(delta: float) -> void:
	var t := helping
	if t == null or not is_instance_valid(t) or t.state != State.DOWN or t.helper != self or t.out:
		stop_help()
		return
	var to := t.global_position - global_position
	to.y = 0.0
	if not _pulling and to.length() > _n.help_reach and caught():
		velocity = Vector3.ZERO  # Draft 7: Player 1's strike is coming at him: he holds still
		return
	if not _pulling and to.length() > _n.help_reach:
		velocity = to.normalized() * _n.help_run_speed * slow * _limp_speed()
		move_and_slide()
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(_n.turn_speed * delta, 0.0, 1.0))
		_loop("run", clampf(_n.help_run_speed / 4.0, 0.6, 1.6))
		return
	velocity = Vector3.ZERO
	if to.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(_n.turn_speed * delta, 0.0, 1.0))
	if not _pulling:
		_pulling = true
		helps += 1
		t.begin_help()
		if rig.current() != "fight_idle":
			_loop("fight_idle", 1.0)


## The driver he helps starts getting up: the pulling clip, in step.
func pull_now(time: float) -> void:
	_play("help_up", rig.length_of("help_up") / maxf(time, 0.1), 0.0)
	fight.driver_pulled_up.emit(helping)


## The wobble when one strike from a knockdown, and the knockdown-stage
## circle above his head (Milestone 7).
func _update_cues(delta: float) -> void:
	# Designer change: he wobbles once finisher-ready, or once struck while
	# working towards his last (4th) knockdown.
	var last_stage: bool = knockdowns == _needed.size() - 1 and count > 0
	rig.wobble = not out and state != State.DOWN and (finisher_ready() or last_stage)
	var head: Node3D = rig.joints.get("head")
	var top: Vector3 = head.global_position if head else global_position + Vector3.UP * 1.7
	markers.global_position = top + Vector3.UP * (float(Config.value("d4_cues", "circle_above_head")) - float(Config.value("driver_markers", "circle_height")))
	# 0-3: working towards knockdown 1-4; 4: finisher-ready once he is up.
	var stage := knockdowns
	if knockdowns >= _needed.size() and state == State.DOWN:
		stage = _needed.size() - 1
	# (on the roof only two knockdowns: ready is still the green one, not the third colour)
	markers.update_stage(stage if stage < _needed.size() else 4, out, delta)
	markers.show_left(float(strikes_to_knockdown()) / maxf(needed_now(), 1.0) if stage < _needed.size() else 0.0)
	if icon.visible:
		markers.circle.visible = false  # the "!" takes the spot


## Finisher-ready (for the HUD and tests): four knockdowns and up.
func finisher_ready() -> bool:
	return not out and knockdowns >= _needed.size() and state != State.DOWN


## Milestone 8: Player 1 can finish him: finisher-ready (up after his 4th
## knockdown), or the last driver lying down after his 4th.
func finisher_open() -> bool:
	if out or knockdowns < _needed.size():
		return false
	if state == State.CALLING:
		return false  # Milestone 10: can't be hurt while calling
	return state != State.DOWN or (fight != null and fight.is_last(self))


## Milestone 8: the finisher's blow. He falls (`finisher_react`) and is out
## for good; no one helps him.
func take_finisher(from: Node3D) -> void:
	strikes_taken += 1
	if fight and from == fight.player:
		note_player_hit()  # Draft 7: hit lock
	_stop_tween()
	_face(from.global_position - global_position)
	last_reaction = "finisher_react"
	put_out("finisher_react")


## Milestone 8: one of the finisher's blows before the last: he jolts
## (`clip`, played [d4_finisher] blow_reaction_speed x fast, since the blows
## come about 0.1 s apart) and stays where he is, facing Player 1, until the
## last blow fells him. A driver lying down (the last driver) just takes it.
func take_finisher_blow(from: Node3D, clip: String) -> void:
	strikes_taken += 1
	if fight and from == fight.player:
		note_player_hit()  # Draft 7: hit lock
	if out or state == State.DOWN:
		return
	_stop_tween()
	_face(from.global_position - global_position)
	last_reaction = "hit_body" if clip == "hurt/belly" else ("hit_head" if clip.begins_with("hurt/") else clip)
	if clip.begins_with("hurt/"):
		D20Hurt.give(rig)
	_play(clip, float(Config.value("d4_finisher", "blow_reaction_speed")), 0.0)
	_set_state(State.REACT)
	_state_length = INF
	velocity = Vector3.ZERO


## Milestone 8: stunned while Player 1 plays a finisher on another driver
## (`on`), then back to the fight. A punch in progress is cut off harmlessly;
## a driver who is down stays down.
func stun(on: bool) -> void:
	if on:
		if out or state == State.DOWN or state == State.CALLING:
			return
		if state == State.SWING:
			dodged = true  # his punch hits nothing
		_stop_tween()
		velocity = Vector3.ZERO
		_set_state(State.STUNNED)
		_loop("stunned", 1.0)
	elif state == State.STUNNED:
		_set_state(State.IDLE)
		if mind == Mind.ATTACKING:
			_set_mind(Mind.RETREATING)


## Milestone 9: the fight is over. A punch on its way hits nothing and he
## stops attacking (a driver who is down gets up as usual).
func stand_down() -> void:
	if state == State.SWING:
		dodged = true
	if mind == Mind.ATTACKING or mind == Mind.HELPING:
		if mind == Mind.HELPING:
			stop_help()
		_set_mind(Mind.IDLE)


## Milestone 10 (Driver A, GDD "Fight start"): Player 1's first strike sets
## it off. He hits back with a heavy attack (the "!": it can be countered),
## then, as soon as he is free (on his feet again if he was knocked down),
## takes out his phone and calls for [reinforcements] call_time seconds. He
## can't be hurt while calling and the call always completes.
func lunge_back_and_call() -> void:
	_call_time = float(Config.value("reinforcements", "call_time"))
	_lunge_pending = true
	_call_pending = true


func is_calling() -> bool:
	return state == State.CALLING


func _start_call() -> void:
	_call_pending = false
	_stop_tween()
	velocity = Vector3.ZERO
	_set_state(State.CALLING)
	_play("phone_call", rig.length_of("phone_call") / _call_time, 0.0)
	markers.show_bubble(_call_time)
	call_started.emit(self)


## Milestone 10: round the parked autos (D4Navigation). He walks the way the
## shortest path round them goes, at the speed he wanted; walking in to
## punch, the path leads to Player 1, otherwise to a point 1.5 m ahead on
## the way he wanted to go. If he has wanted to move but stayed within
## [d4_navigation] stuck_distance for stuck_time seconds, he is nudged
## nudge_step metres along the path to a clear spot (GDD "Getting unstuck").
func _navigate(v: Vector3, p: Node3D, delta: float) -> Vector3:
	var nav: D4Navigation = fight.nav
	if nav == null or not nav.ready_to_use or v.length() < 0.05:
		_stuck_time = 0.0
		_stuck_at = global_position
		return v
	var goal: Vector3 = p.global_position if mind == Mind.ATTACKING else global_position + v.normalized() * 1.5
	var dir := nav.steer(global_position, goal)
	if dir != Vector3.ZERO:
		v = dir * v.length()
	# Stuck?
	if v.length() > 0.3:
		if global_position.distance_to(_stuck_at) > float(Config.value("d4_navigation", "stuck_distance")):
			_stuck_at = global_position
			_stuck_time = 0.0
		else:
			_stuck_time += delta
			if _stuck_time >= float(Config.value("d4_navigation", "stuck_time")):
				_stuck_time = 0.0
				nudges += 1
				var spot := nav.clear_spot(global_position, goal, float(Config.value("d4_navigation", "nudge_step")))
				_stop_tween()
				_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
				_tween.tween_property(self, "global_position", spot, 0.25)
				_stuck_at = spot
	else:
		_stuck_time = 0.0
		_stuck_at = global_position
	return v


## Draft 5: walks to his formation place (formation_angle on a ring of
## formation_radius round Player 1), round the ring rather than across it:
## he aims at most [d5_circle] max_step_angle ahead along the ring.
func _formation(p: Node3D, _delta: float) -> Vector3:
	var from_p := global_position - p.global_position
	from_p.y = 0.0
	var now := atan2(from_p.z, from_p.x)
	var step := clampf(angle_difference(now, formation_angle), -float(Config.value("d5_circle", "max_step_angle")), float(Config.value("d5_circle", "max_step_angle")))
	var a := now + step
	var goal := p.global_position + Vector3(cos(a), 0.0, sin(a)) * formation_radius
	var v := goal - global_position
	v.y = 0.0
	return v * float(Config.value("d5_circle", "gain")) if v.length() * float(Config.value("d5_circle", "gain")) <= float(Config.value("d5_circle", "speed")) \
			else v.normalized() * float(Config.value("d5_circle", "speed"))


## Draft 5: his attack goes at a standing ally.
func _ally_target_ok() -> bool:
	return attack_target != null and is_instance_valid(attack_target) and not attack_target.is_out()


## Draft 6: at his attack spot: within punching distance and within
## [d6_spacing] swing_within degrees of his angle, or he has tried for
## patience seconds (then he swings from where he is).
func _at_attack_spot(p: Node3D, dist: float) -> bool:
	if dist > _n.punch_distance + 0.1:
		return false
	if mind_time >= float(Config.value("d6_spacing", "patience")):
		return true
	var from_p := global_position - p.global_position
	return absf(angle_difference(atan2(from_p.z, from_p.x), attack_angle)) \
			<= deg_to_rad(float(Config.value("d6_spacing", "swing_within")))


## Draft 6: heads for his attack spot, round Player 1 rather than across:
## aims at most [d5_circle] max_step_angle ahead along a ring at punching
## distance, at the approach speed.
func _to_attack_spot(p: Node3D) -> Vector3:
	var from_p := global_position - p.global_position
	from_p.y = 0.0
	var now := atan2(from_p.z, from_p.x)
	var step_max := float(Config.value("d5_circle", "max_step_angle"))
	var a := now + clampf(angle_difference(now, attack_angle), -step_max, step_max)
	var goal: Vector3 = p.global_position + Vector3(cos(a), 0.0, sin(a)) * _n.punch_distance
	var v: Vector3 = goal - global_position
	v.y = 0.0
	return v.normalized() * _n.approach_speed if v.length() > 0.05 else Vector3.ZERO


## Draft 6: this blow's damage: his own (heavy or light), or D6Attacks'
## override.
func _blow_damage() -> float:
	if _damage_override >= 0.0:
		return _damage_override
	return D4Builds.damage(build) * (_swing_scale if heavy else _light_damage)


# --- Draft 7 Milestone 3: the hit lock and the minimum gap ---------------------

## Seconds left of the hit lock ([d7_hit_lock] lift_after after Player 1's
## last strike, counter or counter-strike on him).
var _hit_lock := 0.0


## Player 1 landed a strike, counter or counter-strike on him.
func note_player_hit() -> void:
	_hit_lock = float(Config.value("d7_hit_lock", "lift_after"))


## He may not start a new attack (Player 1 is hitting him).
func hit_locked() -> bool:
	if d7_opening_guard():
		return false  # Draft 7 ([d7_opening]): nothing stops his opening charge
	return (_hit_lock > 0.0 or player_on_me()) and bool(Config.value("d7_hit_lock", "enabled"))


## Draft 7: another enemy closer than [d7_spacing] min_gap: the one farther
## from Player 1 moves away (the nearer one holds his place).
func _gap_push() -> Vector3:
	var gap := maxf(float(fight.spacing.get("min_gap", Config.value("d7_spacing", "min_gap"))) if fight else 2.0, 0.01)
	var p := fight.player if fight else null
	var mine := D4Player.flat_distance(global_position, p.global_position) if p else 0.0
	var push := Vector3.ZERO
	for other: Node3D in fight.drivers:
		if other == self or not is_instance_valid(other) or other.get("out"):
			continue
		var away := global_position - other.global_position
		away.y = 0.0
		var d := away.length()
		if d >= gap or d <= 0.001:
			continue
		if p and mine + 0.05 < D4Player.flat_distance(other.global_position, p.global_position):
			continue  # I am the nearer one: he moves
		push += away / d * (1.0 - d / gap)
	return push * _n.separation_speed


## Draft 7 designer change: Player 1 has started a strike (or the dash to
## one) at him and its blow hasn't landed yet: he holds still instead of
## walking or retreating out of reach ([d7_catch]). Walking back to his ring
## he moves up to [d5_circle] speed 4 m/s (retreating [d4_brain]
## retreat_speed 2.2 m/s): over Player 1's ~0.4 s wind-up that is 0.9 to
## 1.6 m, past the strike's ~1.6 m reach from where the glide stops.
func caught() -> bool:
	if fight == null or fight.player == null or not bool(Config.value("d7_catch", "enabled")):
		return false
	var p := fight.player
	if p.target != self:
		return false
	return p.state == D4Player.State.DASH_IN or (p.state == D4Player.State.STRIKE and not p._impact_done)


## Draft 7 designer change: walking towards Player 1 (near and in front of
## him), so the guarded step in plays instead of the walk ([d7_step_in]).
func _steps_in() -> bool:
	if not bool(Config.value("d7_step_in", "enabled")) or fight == null or fight.player == null:
		return false
	var to := fight.player.global_position - global_position
	to.y = 0.0
	if to.length() > float(Config.value("d7_step_in", "face_range")) or to.length() < 0.01:
		return false
	return to.normalized().dot(-global_transform.basis.z) > 0.7


## Draft 7 designer change ([d7_hit_lock] no_hit_back): the enemy Player 1
## is attacking never hits him back: no counter when his strike lands
## (defend_roll), no hit-back in a counter chain, and a punch or grab he was
## already winding up hits nothing while Player 1's strike or dash at him
## is under way. (Only other attackers can interrupt Player 1.)
func no_hit_back() -> bool:
	return bool(Config.value("d7_hit_lock", "enabled")) and bool(Config.value("d7_hit_lock", "no_hit_back"))


## Player 1's strike or dash is aimed at him and hasn't landed yet.
func player_on_me() -> bool:
	if fight == null or fight.player == null:
		return false
	var p := fight.player
	if p.target != self:
		return false
	if p.state == D4Player.State.DASH_IN:
		return true
	return p.state == D4Player.State.STRIKE and not p._impact_done


## Draft 7 designer change ([d7_switch] return_extra): extra strikes his
## current knockdown needs, return_extra (2) each time Player 1 comes back to
## him after switching away (D4Player._d7_too_long_on), up to max_extra; back
## to 0 at his knockdown.
var d7_extra := 0


## Strikes his next knockdown needs, with the return penalty.
func needed_now() -> int:
	if knockdowns >= _needed.size():
		return 0
	return int(_needed[knockdowns]) + d7_extra


# --- Draft 7: the opening driver can't be stopped ([d7_opening]) ---------------
# From Player 1's first strike (lunge_back_and_call) until his phone call
# starts (_start_call), strikes don't flinch, push, count or knock him down:
# he does his shoulder charge and makes the call. take_strike returns early;
# D4Player._process_strike skips the block/counter rolls for him.

## Strikes he shrugged off this way (tests and the readout).
var d7_shrugged := 0


func d7_opening_guard() -> bool:
	return _call_pending and bool(Config.value("d7_opening", "unstoppable"))

class_name D4Player
extends CharacterBody3D
## Player 1 in the Draft 4 freeflow fight (GDD "Player 1 moves").
##
##  - Stick: walks or runs (relative to the camera). Its direction also
##    picks the target.
##  - attack(): picks a target (D4Fight.pick_target), glides to him (a Tween)
##    while the strike plays, and the blow counts at the strike's hit moment
##    (set on each Mixamo clip), only on that target. Tapping again chains
##    nine different strikes that loop; a long glide ends in a reaching move
##    (kick, cross, roundhouse). He can't walk while a strike plays.
##  - Switching target (designer change): when attack() picks a different
##    driver than the last strike's, further than a short hop away, he
##    dashes across to him instead (the dash move, can't be hit), snaps to
##    face him on arrival and strikes.
##  - dash(): a short burst in the stick direction; can't be hit meanwhile.
##    Ends facing the nearest driver in front of the camera.
##  - take_hit(): a driver's blow: a flinch, and the combo is broken.
##  - Milestone 6: at each ordinary strike's blow the driver may block it
##    (20%: it doesn't count) or counter it (30%: it doesn't count, and
##    Player 1 takes his damage). Counter-strikes skip that roll.
##  - counter() (Milestone 5): while a counter icon shows, dodge back out of
##    that punch, auto-dodge up to three more attackers in the chain window
##    (0.6 s after the first dodge, 0.4 s after the next ones),
##    then counter-strike each in turn (the third may block it, 50%; the
##    fourth may block and hit back, 50%).
## Milestone 9: health ([d4_health] max_health, 800): each driver blow takes
## its damage, each finisher gives heal back (never above the most); at 0
## he is defeated: he falls, can do nothing more, and the fight ends (the
## police come: D4Ending).
## Numbers: [d4_freeflow], [d4_reactions] and [d4_counter] in the data file.

enum State { FREE, STRIKE, DASH, HIT, DASH_IN, COUNTER, FINISHER, DEFEATED, TAUNT, EXECUTE, BLOCK }

## Draft 6 (D6Combo): the Counter button was pressed (in any state).
signal counter_pressed
## Draft 6 (D6Combo): held in a driver combo: attack, dash and counter do
## nothing (counter_pressed still fires).
var held := false
## Draft 6 (D6Attacks): a shoulder charge is under way: no counter, counter
## chain, finisher or execution may start (the taunt may: it calls the
## charge off).
var charge_lock := false
## Draft 18 (D18Fight): the opening: no stick, no buttons; ATTACK only tells.
signal locked_attack
var locked := false

var fight: D4Fight
## Camera used to turn stick input into a world direction.
var view: Node3D
## Stick input from the touch controls (x right, y down), added to the keys.
var stick := Vector2.ZERO
## Draft 18 (D18Escape): he walks by himself this way (world direction; shorter
## than run_from_stick = walking). ZERO = the player steers.
var auto_walk := Vector3.ZERO
var keyboard_enabled := true

var rig: D4Rig
var state := State.FREE
var state_time := 0.0
## Driver attacked by the current (or last) strike.
var target: Node3D
## The current (or last) strike's animation.
var move := ""
## Strikes in the chain so far (the next strike is chain[chain_step % 9]).
var chain_step := 0
## Strikes landed in a row without being hit (the HUD's combo counter).
var combo := 0
var _pace := 1.0      # Draft 42 (D42Combo): of the strike that runs
## Milestone 9: Player 1's health ([d4_health]).
var health := 800.0
var max_health := 800.0
## For tests and the debug readout.
var stats := {"strikes": 0, "landed": 0, "missed": 0, "dashes": 0, "hits_taken": 0, "lunges": 0, "switch_dashes": 0, "damage_taken": 0.0,
		"counters": 0, "chain_dodges": 0, "counter_strikes": 0, "counters_landed": 0, "counters_blocked": 0, "counters_countered": 0,
		"blocked": 0, "countered": 0, "finishers": 0, "healed": 0.0}

## Draft 20: what he holds (D20Weapon; null everywhere but in the rooftop fight) and its
## hand-to-hand feel (D20Feel: how fast he crosses to a far man, m/s; 0 = [d6_lunge] speed).
var weapon: Node = null
var lunge_pace := 0.0
## Draft 20: his parkour in the rooftop fight (D20Parkour; null in the yard).
var parkour: Node = null
## Draft 21 fixes: puts his fist, foot or weapon on the man at the moment of the blow, and
## keeps him square to him (D20Contact; null = off).
var contact: D20Contact = null
## Standing still he turns to the nearest man within so many metres (0 = no; the roof sets it).
var watch_near := 0.0
## On the roof: the man he is fighting. He keeps facing him (foe()), whoever else hits him.
var _foe: Node3D = null
## Roof: this strike goes on gliding after the man until the blow lands (he may still be pushed back).
var _after_him := false

var _n := {}
var _chain: Array = []
var _lunge_moves: Array = []
var _lunge_turn := 0
var _hit_at := 0.0
## Milestone 8: the finisher's blows in game time, each {at, yaw, dist}:
## when it lands, how far Player 1 turns left of the driver so the limb
## meets him, and how far from the driver's centre he stands.
var _blow_keys: Array = []
var _blow_next := 0
var _blow_glide := 0.0
var _finisher_dir := Vector3.FORWARD
var _impact_done := false
var _heavy := false
var _buffered_attack := false
var _since_last_strike := 99.0
var _dash_dir := Vector3.ZERO
var _dash_ready_in := 0.0
var _tween: Tween
## The driver the last strike went to (a new one means a switch dash).
var _last_target: Node3D
var _dash_in_time := 0.0
## Draft 6 designer change: this dash-in is a shoulder-charge lunge (far
## targets), and whether its blow has landed. [d6_lunge].
var _lunging := false
var _lunge_landed := false
## The strike the attack combo would throw next (the lunge's blow).
var _chain_move := ""
## Milestone 5: the chain being dodged (drivers in order), those still to
## be dodged, what is left of the chain window, and the counter-strikes
## still to come ([driver, place in the chain, heavy chain]).
## A light counter also auto-dodges the other light attacks under way
## (`_light_pending`, designer change); they get no counter-strike.
var chain: Array = []
## The chain started on a heavy attack (others can join); false: a light
## attack, countered alone.
var chain_heavy := true
var _pending: Array = []
var _window_left := 0.0
var _counter_queue: Array = []
## The current strike is a counter-strike (on chain place `_counter_place`).
var _counter_move := false
## Draft 7 Milestone 5: the fist of the next counter-strike ("Left" or
## "Right"; "" = the clip's own right fist). Set by D7FistSparks.
var counter_fist := ""
var _counter_place := 0
var _counter_heavy := true
## Counter-strikes left over from a chain that a new counter cut into: they
## come after the new chain's own (and keep their knockdowns).
var _leftover: Array = []
var _light_pending: Array = []
## Dodges so far in this chain (picks the next chain window).
var _dodges := 0
var _c := {}


func _ready() -> void:
	for key: String in ["walk_speed", "run_speed", "run_from_stick", "turn_speed", "min_reach", "body_gap",
			"lunge_speed", "strike_reach", "windup", "strike_speed", "cooldown", "recovery",
			"chain_window", "long_lunge", "dash_distance", "dash_time", "dash_cooldown",
			"dash_clip_from", "dash_clip_to", "hit_stun", "switch_dash_min", "switch_dash_speed",
			"switch_dash_max_time"]:
		_n[key] = float(Config.value("d4_freeflow", key))
	_n.reaction_speed = float(Config.value("d4_reactions", "reaction_speed"))
	max_health = float(Config.value("d4_health", "max_health"))
	health = max_health
	_chain = Config.value("d4_freeflow", "chain")
	_lunge_moves = Config.value("d4_freeflow", "lunge_moves")
	for key: String in ["dodge_distance", "dodge_time", "dodge_clip_speed", "chain_max",
			"dodge_lead", "third_block_chance", "fourth_counter_chance"]:
		_c[key] = float(Config.value("d4_counter", key))
	_c.chain_windows = Config.value("d4_counter", "chain_windows")
	_c.heavy_counter_knockdowns = Config.value("d4_knockdown", "heavy_counter_knockdowns")

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	add_child(shape)
	D28Solid.player(self)
	rig = D4Rig.new()
	rig.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	D25Hero.put(rig, "casual")  # Draft 25: the figure made in Blender
	D18Suit.dress(rig)  # Draft 18: the navy suit, if he bought it
	add_child(rig)
	rig.play("fight_idle")
	D28Posture.of(rig, self, func() -> bool: return fight != null and fight.over and weapon == null)
	if D20Contact.on():
		contact = D20Contact.of(self)


## True while he can't be hurt (dashing, dashing across to a target, or
## dodging in a counter).
func is_invulnerable() -> bool:
	return state == State.DASH or state == State.DASH_IN or state == State.COUNTER or state == State.FINISHER or state == State.DEFEATED or state == State.EXECUTE


## The Attack button.
func attack() -> void:
	if state == State.EXECUTE and weapon and weapon.dancing:
		_buffered_attack = true  # Draft 20: it comes out when the dance with the stick ends
		weapon.stop_dance()  # Draft 27: at once
		return
	if locked:
		locked_attack.emit()
		return
	if held:
		return  # Draft 6: held in a driver combo (D6Combo)
	if fight and fight.over:
		return  # Milestone 10: the fight has ended (police, defeat)
	match state:
		State.FREE:
			_start_strike()
		State.STRIKE:
			if _impact_done and state_time >= _hit_at + _n.cooldown / _pace:
				_start_strike()
			else:
				_buffered_attack = true
		State.FINISHER:
			pass  # Milestone 8: nothing until the finisher ends
		State.EXECUTE:
			pass  # Draft 6: nothing until the execution ends
		State.TAUNT:
			pass  # Draft 5: nothing until the taunt animation ends
		State.DASH, State.DASH_IN, State.COUNTER, State.BLOCK:
			_buffered_attack = true


## The Dash button.
func dash() -> void:
	if locked:
		return
	if held:
		return  # Draft 6: no dashing out of a driver combo (D6Combo)
	if weapon and weapon.dancing:
		weapon.stop_dance()
	if fight and fight.over:
		return
	if state == State.DASH or state == State.DASH_IN or state == State.HIT or state == State.COUNTER or state == State.FINISHER or state == State.DEFEATED or state == State.TAUNT or state == State.EXECUTE or _dash_ready_in > 0.0:
		return
	if state == State.STRIKE and not _impact_done:
		return  # mid-swing: the blow comes out first
	_stop_tween()
	var dir := move_direction()
	if dir.length() < 0.05:
		dir = global_transform.basis.z  # stick untouched: straight back
	dir.y = 0.0
	_dash_dir = dir.normalized()
	_end_counter()
	state = State.DASH
	state_time = 0.0
	_buffered_attack = false
	var clip: float = _n.dash_clip_to - _n.dash_clip_from
	if not (parkour and parkour.dash(_dash_dir)):
		rig.play("dash", clip / _n.dash_time, _n.dash_clip_from)
	stats.dashes += 1
	fight.dashed.emit()


## A driver's blow connects for `damage`. Returns false if he can't be hit.
func take_hit(from: Node3D, damage := 0.0, force := false) -> bool:
	if state == State.DEFEATED:
		return false
	if state == State.BLOCK and weapon and weapon.stops(from):
		return false  # Draft 20: blocked with the stick, whatever kind of blow
	damage *= float(Config.value("d7_difficulty", "damage_scale"))  # Draft 7: all enemy damage (drivers, NPCs, charges, grabs, combos)
	# Draft 7 (D7Taunt): until the taunt ability ends, hits still hurt but
	# interrupt nothing. A taunt attacker with no registered counter hits
	# even during the chain (when he would otherwise be dodged through).
	if unbreakable and (not is_invulnerable() or force or (from != null and from.get_meta("d7_hits_through", false))):
		return _hit_unbroken(from, damage)
	if is_invulnerable() and not force:
		return false
	_stop_tween()
	state = State.HIT
	state_time = 0.0
	_buffered_attack = false
	chain_step = 0
	combo = 0
	velocity = Vector3.ZERO
	if watch_near <= 0.0 or foe() == null or foe() == from:
		_face(from.global_position - global_position)  # (roof: a blow from the side does not turn him round)
	rig.play("hit_head", _n.reaction_speed, 0.0)
	stats.hits_taken += 1
	stats.damage_taken += damage
	fight.body_hit.emit(self, from, "", false, damage)  # Draft 6: the blood (D6Blood)
	set_health(health - damage)
	if health <= 0.0:
		_end_counter()
		fight.player_hit.emit(from)
		_defeat()
		return true
	_end_counter()
	fight.player_hit.emit(from)
	return true


## Where the stick (or WASD) points, in the world, relative to the camera.
func move_direction() -> Vector3:
	if locked:
		return Vector3.ZERO
	if auto_walk != Vector3.ZERO:
		return auto_walk
	var input := stick
	if keyboard_enabled:
		input += Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input = input.limit_length(1.0)
	if input.length() < 0.05:
		way_held = false
		_way_on = false
		return Vector3.ZERO
	if hold_way and view and not facing_foe:
		return _held_way(input)
	var basis := view.global_transform.basis if view else Basis.IDENTITY
	var forward := -basis.z
	forward.y = 0.0
	var right := basis.x
	right.y = 0.0
	return (right.normalized() * input.x + forward.normalized() * -input.y).limit_length(1.0)


## Roof ([d20_roof] hold_way): the stick to the side or back means a direction in the world, taken
## when he pushes it there: the camera comes behind him while he runs on straight. (Before, "right"
## turned with the camera: he ran in circles, seen from the side.) Forward steers as always.
var hold_way := false
var way_held := false  # read by D4Camera
var _way_on := false
var _way_stick := 0.0
var _way_view := 0.0


func _held_way(input: Vector2) -> Vector3:
	var f := -view.global_basis.z
	var now := atan2(-f.x, -f.z)
	var a := input.angle_to(Vector2.UP)
	if not _way_on or absf(angle_difference(_way_stick, a)) > deg_to_rad(35.0):
		_way_on = true
		_way_stick = a
		_way_view = now
	way_held = absf(_way_stick) > deg_to_rad(60.0)
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, _way_view if way_held else now)


func _physics_process(delta: float) -> void:
	state_time += delta
	if legs != 0.0 and (state != State.FREE or not facing_foe or velocity.length() < 0.1):
		legs = move_toward(lerp_angle(legs, 0.0, 1.0 - exp(-14.0 * delta)), 0.0, delta * 0.3)
	_since_last_strike += delta
	_dash_ready_in = maxf(_dash_ready_in - delta, 0.0)
	_d7_join_running_chain()  # Draft 7: attackers join while the counter-strikes run
	match state:
		State.FREE:
			_process_free(delta)
		State.STRIKE:
			if _after_him:
				_glide_after(delta)
			if contact and target and state_time < _hit_at + 0.12:
				_turn_to(target, 30.0, delta)  # (he moves: the blow follows him)
			_process_strike()
		State.FINISHER:
			_process_finisher()
		State.TAUNT:
			velocity = Vector3.ZERO
			if state_time >= _taunt_length:
				_finish()
		State.EXECUTE:
			velocity = Vector3.ZERO  # Draft 6: D5Execution places him
			if state_time >= _execute_length:
				_finish()
		State.DEFEATED:
			velocity = Vector3.ZERO
		State.DASH:
			var vaulting: bool = parkour != null and parkour.moving()
			var landed: bool = vaulting and parkour.step(delta)
			velocity = Vector3.ZERO if vaulting else _dash_dir * (_n.dash_distance / _n.dash_time)
			if landed or (not vaulting and state_time >= _n.dash_time):
				velocity = Vector3.ZERO
				_dash_ready_in = _n.dash_cooldown
				# End facing the nearest driver in front of the camera.
				var forward := -view.global_transform.basis.z if view else -global_transform.basis.z
				var next := fight.nearest_in_front(global_position, forward)
				if next and not (vaulting and move_direction().length() > 0.3):  # (running on after a vault)
					_face(next.global_position - global_position)
				_finish()
		State.DASH_IN:
			velocity = Vector3.ZERO
			if parkour:
				parkour.lift(clampf(state_time / _dash_in_time, 0.0, 1.0))
			if state_time >= _dash_in_time:
				_arrive()
		State.COUNTER:
			_process_counter(delta)
		State.BLOCK:
			velocity = Vector3.ZERO
			if weapon:                    # (as long as he holds the block he keeps turning to them)
				_turn_to(weapon.threat(), _n.turn_speed, delta)
			if weapon == null or not weapon.blocking():
				_finish()
		State.HIT:
			velocity = Vector3.ZERO
			if watch_near > 0.0 and not held and rig.current().begins_with("hit"):
				_turn_to(foe(), _n.turn_speed, delta)
			elif watch_near > 0.0 and rig.current() == "player_get_up":
				_turn_to(foe(), 4.0, delta)
			if state_time >= _n.hit_stun:
				_finish()
	if state != State.STRIKE and state != State.EXECUTE:  # (Draft 6: the execution places him exactly)
		velocity.y = 0.0
		move_and_slide()
	global_position.y = 0.0


func _process_free(delta: float) -> void:
	if fight and fight.over and not fight.escaping:
		velocity = Vector3.ZERO  # the fight has ended: he stands
		_play_loop("fight_idle")
		return
	var dir := move_direction()
	var running: bool = dir.length() > _n.run_from_stick
	if _lock_on(dir, running, delta):
		dir = move_direction()
		if not (parkour and absf(angle_difference(rotation.y, atan2(-dir.x, -dir.z))) < 0.9 and parkour.over_things(dir, running, delta)):
			_step_round(dir, running, delta)
		return
	if parkour and parkour.on_run(dir, running, delta):
		return  # Draft 20: he sprints, or goes over something
	if fight and dir.length() > 0.05:
		dir = D28View.drawn_to(dir, global_position, fight.drivers.filter(func(d: Node3D) -> bool: return not d.is_down() and not d.is_out()))
	var goes: Vector3 = dir.normalized() * (_n.run_speed if running else _n.walk_speed) if dir.length() > 0.05 else Vector3.ZERO
	velocity = velocity.move_toward(goes, D28Posture.f("fight_push") * delta) if D28Posture.on() else goes
	if dir.length() > 0.05:
		var yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, yaw, clampf(_n.turn_speed * delta, 0.0, 1.0))
		_play_loop("run" if running else "walk")
	else:
		if watch_near > 0.0 and fight:
			_turn_to(foe(), _n.turn_speed, delta)
		_play_loop("fight_idle")


## Roof ([d20_lock]): near a man he always faces him; the stick only makes him step round him, to him
## or back (before, he turned wherever the stick pointed, also with a thumb only resting on it, and
## stood sideways to the man). Pushed away from him for `flee` seconds he turns and runs.
var facing_foe := false
## How far his legs are turned to where he steps (radians); D20Contact turns the hips by it.
var legs := 0.0
var _legs_back := false
var _away := 0.0
var _fled := false


func _lock_on(dir: Vector3, running: bool, delta: float) -> bool:
	if watch_near <= 0.0 or not Config.has_value("d20_lock", "enabled") or not bool(Config.value("d20_lock", "enabled")):
		return false
	var man := foe()
	var far := flat_distance(man.global_position, global_position) if man else INF
	if dir.length() <= 0.05:
		_fled = false
		_away = 0.0
		facing_foe = far < float((Config.value("d20_lock", "leave") as Array)[0])
		return false                  # (he stands: turns to him anyway)
	if man:
		var to := man.global_position - global_position
		var off := absf(angle_difference(atan2(-to.x, -to.z), atan2(-dir.x, -dir.z)))
		var pull := stick + (Input.get_vector("move_left", "move_right", "move_forward", "move_back") if keyboard_enabled else Vector2.ZERO)
		var back := pull.y > 0.6 and absf(pull.x) < pull.y      # (the stick itself, not a camera that is still turning)
		_away = _away + delta if running and back and off > deg_to_rad(110.0) else 0.0
		if _away > float(Config.value("d20_lock", "flee")):
			_fled = true
		elif not back or off < deg_to_rad(60.0):
			_fled = false
	var reach: Array = Config.value("d20_lock", "leave" if facing_foe else "near")
	facing_foe = not _fled and far < float(reach[1 if running else 0])
	return facing_foe


func _step_round(dir: Vector3, running: bool, delta: float) -> void:
	_turn_to(foe(), _n.turn_speed, delta)
	var side := angle_difference(rotation.y, atan2(-dir.x, -dir.z))
	_legs_back = absf(side) > deg_to_rad(80.0 if _legs_back else 110.0)
	var want := clampf(angle_difference(PI, side) if _legs_back else side, -deg_to_rad(80.0), deg_to_rad(80.0))
	legs = lerp_angle(legs, want, 1.0 - exp(-14.0 * delta))
	velocity = dir.normalized() * (_n.run_speed if running else _n.walk_speed) * (float(Config.value("d20_lock", "back_speed")) if _legs_back else 1.0)
	var clip := "run" if running else "walk"
	if weapon:
		clip = weapon.loop_for(clip)
	var pace := -1.0 if _legs_back else 1.0
	if rig.current() != clip or signf(rig.anim.get_playing_speed()) != pace:
		rig.play(clip, pace)


## The man he fights, within `watch_near` metres (0: nobody): the same one until he is down, too
## far away or another is `lock_margin` metres nearer ([d20_roof]).
func foe() -> Node3D:
	if watch_near <= 0.0 or fight == null:
		return null
	var best: Node3D = null
	var least := watch_near
	for d: Node3D in fight.drivers:
		if d.is_out() or d.is_down():
			continue
		var far := flat_distance(d.global_position, global_position) - (float(Config.value("d20_roof", "lock_margin")) if d == _foe else 0.0)
		if far < least:
			least = far
			best = d
	if best == null and is_instance_valid(_foe) and fight.drivers.has(_foe) and not _foe.is_out() and flat_distance(_foe.global_position, global_position) < watch_near:
		return _foe  # (he lies there and nobody else is near)
	_foe = best
	return best


## Turns towards `who` (flat), `speed` = how fast.
func _turn_to(who: Node3D, speed: float, delta: float) -> void:
	if who == null or not is_instance_valid(who):
		return
	var to := who.global_position - global_position
	if Vector2(to.x, to.z).length() > 0.15:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-speed * delta))


func _start_strike() -> void:
	if _since_last_strike > _n.chain_window:
		chain_step = 0
	_stop_tween()
	var dir := move_direction()
	target = fight.pick_target(self, dir, view)
	if watch_near > 0.0 and dir.length() <= 0.05 and not is_instance_valid(fight.forced_target):
		var man := foe()  # the one he faces, not whoever the camera happens to see
		if man and man.can_be_hit():
			target = man
	elif watch_near > 0.0 and not is_instance_valid(fight.forced_target) and (target == null or facing_foe and dir.length() < _n.run_from_stick):
		var man := foe()  # (a thumb resting on the stick, or nobody that way: the man before him)
		if man and man.can_be_hit():
			target = man
	if target == null and fight.nobody_stands():
		state = State.FREE  # Draft 27: he waits in his stance, no blows at the empty air
		state_time = 0.0
		_buffered_attack = false
		return
	if watch_near > 0.0 and target:
		_foe = target
	move = _chain[chain_step % _chain.size()]
	if weapon:
		move = weapon.next_move(move, target)  # Draft 20: with a stick in his hands
	var finishing: bool = target != null and target.finisher_open() and not charge_lock  # (Draft 6: none during a charge)
	if finishing:
		move = "finisher"  # Milestone 8
	var glide := 0.0
	var to := Vector3.ZERO
	if target:
		to = target.global_position - global_position
		to.y = 0.0
		glide = to.length() - _stop_distance(move)
		# Dash across to a new target beyond a short hop, or to any target far
		# away; otherwise glide in while the strike plays.
		_chain_move = move  # (Draft 6: the lunge throws this one)
		var far: bool = glide > _n.long_lunge
		var dash_in: bool = far or (target != _last_target and glide > _n.switch_dash_min)
		if far and not finishing and not (weapon and weapon.armed()):
			move = _lunge_moves[_lunge_turn % _lunge_moves.size()]
			_lunge_turn += 1
			glide = to.length() - _stop_distance(move)
		if dash_in:
			if parkour and parkour.across(target):
				return  # Draft 20: over what is between them, then the blow
			_begin_dash_in(to)
			return
	_begin_strike(dir, to, glide)


## A new target further than a short hop, or any target far away: dash
## across to him (can't be hit), then snap to face him and strike
## (`_arrive`).
func _begin_dash_in(to: Vector3) -> void:
	state = State.DASH_IN
	state_time = 0.0
	_buffered_attack = false
	velocity = Vector3.ZERO
	_face(to)
	var stop: Vector3 = target.global_position - to.normalized() * _stop_distance(move)
	stop.y = 0.0
	var travel := flat_distance(global_position, stop)
	# Draft 6: a far target gets a shoulder-charge lunge that is itself the
	# hit; a near one the old dash (then a strike).
	# (Draft 7 fix: never in a counter chain; a lunge ended the chain, dropping
	# the counter-strikes still owed: the plain dash, then the counter-strike.)
	_lunging = move != "finisher" and not _counter_move and travel >= float(Config.value("d6_lunge", "min_distance"))
	_lunge_landed = false
	if _lunging:
		# the blow is the strike the attack combo would throw next, its clip
		# timed so the blow lands as he arrives at that strike's reach
		if _chain_move != "":
			move = _chain_move
		if parkour:
			move = parkour.lunge_move(move, travel)
		stop = target.global_position - to.normalized() * _stop_distance(move)
		stop.y = 0.0
		travel = flat_distance(global_position, stop)
		_dash_in_time = clampf(travel / (lunge_pace if lunge_pace > 0.0 else float(Config.value("d6_lunge", "speed"))), 0.08, float(Config.value("d6_lunge", "max_time"))) / D42Combo.dash(combo)
		var hit := D4Animations.hit_time(move)
		var rate := clampf(hit / _dash_in_time, float(Config.value("d6_lunge", "clip_speed_min")), float(Config.value("d6_lunge", "clip_speed_max")))
		rig.play(move, rate, maxf(hit - rate * _dash_in_time, 0.0))
		if contact:
			contact.start(move, target, _dash_in_time)
		stats.lunges += 1
	else:
		_dash_in_time = clampf(travel / _n.switch_dash_speed, 0.08, _n.switch_dash_max_time) / D42Combo.dash(combo)
		var clip: float = _n.dash_clip_to - _n.dash_clip_from
		rig.play("dash", clip / _dash_in_time, _n.dash_clip_from)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	D28Solid.glide(_tween, self, stop, _dash_in_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	stats.switch_dashes += 1
	fight.dashed.emit()


## End of the dash across: snap to face the target (he may have moved)
## and strike, with a small glide if he is no longer at striking distance.
func _arrive() -> void:
	if _lunging:
		_arrive_lunge()  # Draft 6
		return
	if target == null or not is_instance_valid(target) or not target.can_be_hit():
		_finish()
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var tapped := _buffered_attack  # a tap during the dash: the next strike
	_begin_strike(Vector3.ZERO, to, to.length() - _stop_distance(move))
	_buffered_attack = tapped


## Plays the chosen strike (`move`) at `target`: faces him, glides `glide`
## metres to striking distance, and the blow lands after the windup.
func _begin_strike(dir: Vector3, to: Vector3, glide: float) -> void:
	if move == "finisher":
		_begin_finisher(to)
		return
	_stop_tween()
	_after_him = false
	_last_target = target
	if _counter_move:
		_heavy = false
		stats.counter_strikes += 1
		fight.counter_strike_started.emit(target)
	else:
		chain_step += 1
		_heavy = chain_step % _chain.size() == 0  # the chain's last strike
	# Cut the clip in so its hit moment lands `windup` seconds from now.
	var hit_time := D4Animations.hit_time(move)
	var slowest: float = _n.windup
	var armed_clip := ""
	if weapon and weapon.armed():
		armed_clip = weapon.clip_for(move)  # Draft 20
		hit_time = D4Animations.hit_time(armed_clip)
		slowest = weapon.windup(armed_clip, slowest)
	_pace = D42Combo.pace(combo)      # Draft 42: a little slower at first, faster with every hit in a row
	var quick: float = _n.strike_speed * _pace
	var windup: float = minf(slowest / _pace, hit_time / quick)
	# Draft 7 Milestone 5: a counter-strike may be thrown with the left fist
	# (D7FistSparks sets counter_fist; the clip is D7MirrorAnim's mirror).
	var clip_name := move
	if move == "counter_strike" and counter_fist == "Left" and rig.anim.has_animation(D7MirrorAnim.NAME):
		clip_name = D7MirrorAnim.NAME
	if armed_clip != "":
		clip_name = armed_clip
	rig.play(clip_name, quick, hit_time - windup * quick)
	state = State.STRIKE
	state_time = 0.0
	_hit_at = windup
	_impact_done = false
	_buffered_attack = false
	velocity = Vector3.ZERO
	stats.strikes += 1
	if target:
		_face(to)
		_after_him = watch_near > 0.0 and bool(Config.value("d20_roof", "glide_after"))
		if _after_him:
			if glide > 0.05:
				stats.lunges += 1
		elif absf(glide) > 0.05:
			# Glide to striking distance (in, or a touch back if he is too close for
			# a kick), arriving before the blow lands.
			var stop: Vector3 = target.global_position - to.normalized() * _stop_distance(move)
			stop.y = 0.0
			var time: float = clampf(absf(glide) / _n.lunge_speed, 0.05, maxf(windup - 0.02, 0.05))
			_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			D28Solid.glide(_tween, self, stop, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if glide > 0.05:
				stats.lunges += 1
	elif dir.length() > 0.05:
		_face(dir)
	if contact and target:
		contact.start(clip_name, target, windup)
	fight.strike_started.emit(target, move)


## Roof: one step of the glide to striking distance from where the man is now.
var _round_whom := {}  # Draft 28: on which side he goes round somebody


func _glide_after(delta: float) -> void:
	var left := _hit_at - state_time
	if not is_instance_valid(target) or left < -delta:
		_after_him = false
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var gap := to.length() - _stop_distance(move)
	if to.length() < 0.05 or absf(gap) < 0.01:
		return
	var part := clampf(delta / maxf(left * 0.6, delta), 0.0, 1.0)
	D28Solid.push(self, to.normalized() * clampf(gap * part, -_n.lunge_speed * delta, _n.lunge_speed * delta * 1.6), _round_whom)


func _process_strike() -> void:
	velocity = Vector3.ZERO
	if not _impact_done and state_time >= _hit_at:
		_impact_done = true
		_since_last_strike = 0.0
		if _counter_move and _target_in_reach():
			_land_counter()
			return
		if _target_in_reach():
			if target is D4Driver and target.d7_opening_guard():
				target.take_strike(self, move, _heavy)  # (shrugged off: no flinch, no count)
				return  # Draft 7 ([d7_opening]): Driver A goes on to his charge and call
			if target is D20Boss and D20BossCounter.try_turn(target, self):
				stats.countered += 1
				return  # Draft 21 fixes: the mini boss turns it round
			# Milestone 6: he may block or counter it (no warning).
			if (target.has_meta("d7_counter_back") and target.state == D4Driver.State.SWING) or target.has_meta("d7_slipping"):
				stats.blocked += 1
				return  # Draft 7 (D7CounterBack): strikes can't interrupt his slip or counter; only Counter can
			if D7CounterBack.try_slip(target, self, _d7_streak_on):
				d7_switch_slips += 1
				_d7_note_return(target)  # (a slipped return still costs the +2)
				_d7_streak_on = target  # (the slip starts his count)
				_d7_streak = 0
				return  # Draft 7: he slipped the first strike after a switch; the combo meter stays
			# Draft 7: too many strikes in a row on him and he counters (D7 [d7_switch])
			match ("counter" if _d7_too_long_on(target) else target.defend_roll()):
				"block":
					target.block_strike(self)
					stats.blocked += 1
					fight.strike_blocked.emit(target)
					return
				"counter":
					var hitter := target
					if D7CounterBack.on() and hitter is D4Driver and not hitter.is_npc:
						stats.countered += 1
						D7CounterBack.start(hitter, self)  # Draft 7: a counterable counter, not an instant hit
						return
					var damage: float = hitter.counter_back(self)
					stats.countered += 1
					fight.strike_countered.emit(hitter)
					take_hit(hitter, damage, true)
					return
			target.take_strike(self, move, _heavy)
			stats.landed += 1
			combo += 1
			fight.strike_landed.emit(target, _heavy)
		else:
			stats.missed += 1
			fight.strike_missed.emit()
	if _counter_move:
		if _impact_done and state_time >= _hit_at + _n.cooldown / _pace:
			if _d7_wait_for_joiner():
				return  # Draft 7: a late joiner is still swinging
			_next_counter()  # the next chained driver, or done
		return
	if _impact_done and _buffered_attack and state_time >= _hit_at + _n.cooldown / _pace:
		_start_strike()
		return
	if _impact_done and state_time >= _hit_at + _n.recovery / _pace:
		_finish()


## The Counter button (GDD "Counter and chain dodge"). Only while a counter
## icon shows above a driver (his heavy punch's last 0.6 s of wind-up) or
## a light attack's spark (countered alone, no chain); otherwise
## nothing happens. He dodges back out of that driver's punch (can't be
## hit), and the chain window opens: any other driver who attacks within
## it is auto-dodged too (up to four in all), and each dodge restarts the
## window. When it closes he counter-strikes each of them in turn.
func counter() -> void:
	if locked:
		return
	counter_pressed.emit()  # Draft 6 (D6Combo): heard in any state
	if weapon and weapon.dancing:
		weapon.stop_dance()
	if held:
		if weapon and weapon.can_block():
			weapon.block()  # Draft 20: a combo is blocked too
		return
	if charge_lock:
		if weapon and weapon.can_block():
			weapon.block()
		return  # Draft 6: not during a shoulder charge
	if fight and fight.over:
		return
	if state == State.HIT or state == State.COUNTER or state == State.DASH or state == State.FINISHER or state == State.DEFEATED or state == State.TAUNT or state == State.EXECUTE:
		return
	var d := _counterable()
	if d == null:
		if weapon and weapon.can_block():
			weapon.block()  # Draft 20: no icon to counter: the stick blocks
		return
	if weapon:
		weapon.note_counter(d, d.time_to_blow())  # Draft 20: at the last moment it takes his weapon
	_stop_tween()
	# Counter-strikes still owed from the chain being cut into wait for the
	# new chain's, keeping their places (and knockdowns).
	var owed: Array = []
	if _counter_move and not _impact_done and is_instance_valid(target):
		owed.append([target, _counter_place, _counter_heavy])
	owed.append_array(_counter_queue)
	owed.append_array(_leftover)
	_end_counter()
	_leftover = owed
	state = State.COUNTER
	state_time = 0.0
	_buffered_attack = false
	velocity = Vector3.ZERO
	chain = [d]
	d.note_player_hit()  # Draft 7: a counter counts for the hit lock
	if bool(Config.value("d7_combo", "enabled")):
		combo += 1  # Draft 7 M4: a successful counter adds to the combo
	chain_heavy = d.heavy
	_dodges = 0
	d.dodged = true
	_dodge_from(d)
	if not chain_heavy:
		_window_left = 0.0  # a light attack is countered alone, but the other
		_add_light_dodges()  # light attacks under way are dodged too
	stats.counters += 1
	fight.counter_started.emit(d)


## The driver whose "!" (heavy) or spark (light) shows with the blow
## nearest, or null.
func _counterable() -> Node3D:
	var best: Node3D = null
	for d: Node3D in fight.drivers:
		if d.counter_open() and (best == null or d.time_to_blow() < best.time_to_blow()):
			best = d
	if best:
		return best  # a heavy "!" comes first (designer change)
	for d: Node3D in fight.drivers:
		if d.light_open() and (best == null or d.time_to_blow() < best.time_to_blow()):
			best = d
	return best


## Light counter: every other light attack under way is dodged in turn.
func _add_light_dodges() -> void:
	for d: Node3D in fight.drivers:
		if not chain.has(d) and not _light_pending.has(d) and d.light_open():
			_light_pending.append(d)
			d.dodged = true


## Driver `d` waits for a counter-strike from Player 1 (in the chain being
## dodged or still owed one): he starts no new attack meanwhile.
func is_queued(d: Node3D) -> bool:
	if state == State.COUNTER and chain.has(d):
		return true
	if _counter_move and target == d and not _impact_done:
		return true
	for e: Array in _counter_queue + _leftover:
		if e[0] == d:
			return true
	return false


## A step back away from `d`, facing him; the window restarts (0.6 s after
## the 1st dodge, 0.4 s after the 2nd and 3rd).
func _dodge_from(d: Node3D) -> void:
	var away := global_position - d.global_position
	away.y = 0.0
	if away.length() < 0.01:
		away = global_transform.basis.z
	_face(-away)
	rig.play("dodge_back", _c.dodge_clip_speed, 0.0)
	_stop_tween()
	var to: Vector3 = global_position + away.normalized() * _c.dodge_distance
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	D28Solid.glide(_tween, self, to, _c.dodge_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var windows: Array = _c.chain_windows
	_window_left = float(windows[mini(_dodges, windows.size() - 1)])
	_dodges += 1


## While dodging: join other attackers to the chain and dodge each just
## before his blow; when the window closes, start the counter-strikes.
func _process_counter(delta: float) -> void:
	velocity = Vector3.ZERO
	# Heavy chains only: another driver who starts a heavy attack (walking up
	# or winding up) while the window is open joins the chain.
	if chain_heavy and _window_left > 0.0:
		for d: Node3D in fight.drivers:
			if chain.size() >= int(_c.chain_max):
				break
			if not chain.has(d) and d.heavy_attacking() and not d.dodged and not (fight and fight.taunt_chain):  # (Draft 7: in the taunt ability only counter presses add to the chain, D7Taunt)
				chain.append(d)
				_pending.append(d)
	for d: Node3D in _pending.duplicate():
		if not is_instance_valid(d) or not d.heavy_attacking():
			# He gave up or was stopped before his blow: out of the chain.
			_pending.erase(d)
			chain.erase(d)
		elif fight != null and fight.taunt_chain:
			# Draft 7 designer change: the taunt chain has no dodges; his punch
			# misses and Player 1 glides in to strike (the counter-strikes).
			_pending.erase(d)
			d.dodged = true
		elif d.is_winding_up() and d.time_to_blow() <= _c.dodge_lead:
			_pending.erase(d)
			d.dodged = true
			_dodge_from(d)
			stats.chain_dodges += 1
			fight.chain_dodged.emit(d)
		elif d.is_winding_up():
			d.dodged = true  # no icon: he is already in the chain
	# Light counters (designer change): other light attacks that start
	# meanwhile are dodged too, each just before his blow; they get no
	# counter-strike.
	if not chain_heavy:
		_add_light_dodges()
	for d: Node3D in _light_pending.duplicate():
		if not is_instance_valid(d) or d.heavy or not d.is_winding_up():
			_light_pending.erase(d)
		elif d.time_to_blow() <= _c.dodge_lead:
			_light_pending.erase(d)
			_dodge_from(d)
			_window_left = 0.0
			stats.chain_dodges += 1
			fight.chain_dodged.emit(d)
	_window_left -= delta
	if _window_left <= 0.0 and state_time >= _c.dodge_time and _light_pending.is_empty():
		_d7_release_pending()  # Draft 7: joiners still winding up join late
	if _pending.is_empty() and _light_pending.is_empty() and _window_left <= 0.0 and state_time >= _c.dodge_time:
		_counter_queue.clear()
		for i in chain.size():
			_counter_queue.append([chain[i], i, chain_heavy])
		_counter_queue.append_array(_leftover)
		_leftover.clear()
		_next_counter()


## The next counter-strike in the chain, or back to normal when done.
func _next_counter() -> void:
	while not _counter_queue.is_empty():
		var next: Array = _counter_queue.pop_front()
		var d: Node3D = next[0]
		if not is_instance_valid(d) or not d.can_be_hit():
			continue
		_counter_move = true
		_counter_place = next[1]
		_counter_heavy = next[2]
		target = d
		move = "counter_strike"
		var to := d.global_position - global_position
		to.y = 0.0
		var glide := to.length() - _stop_distance(move)
		if glide > _n.long_lunge:
			_begin_dash_in(to)
		else:
			_begin_strike(Vector3.ZERO, to, glide)
		return
	var tapped := _buffered_attack
	_end_counter()
	_buffered_attack = tapped
	_finish()


## A counter-strike's blow. The first two chained drivers can't block or
## counter it. Designer change: the third may block it (no damage, the
## strike doesn't count); the fourth may block it and hit back.
func _land_counter() -> void:
	var d := target
	if d != _d7_streak_on:
		_d7_streak_on = null  # Draft 7: a counter-strike on someone else is a switch
		_d7_streak = 0
	if _counter_place == 2 and randf() < _c.third_block_chance and not _taunt_sure():
		d.block_strike(self)
		stats.counters_blocked += 1
		fight.counter_blocked.emit(d)
		return
	if _counter_place >= 3 and randf() < _c.fourth_counter_chance and not _taunt_sure() and not d.no_hit_back():
		var damage: float = d.counter_back(self)
		stats.counters_countered += 1
		fight.counter_countered.emit(d)
		take_hit(d, damage, true)
		return
	# Designer change: a countered heavy knocks the first two of the chain
	# (the one who started it and the next) down at once.
	if weapon:
		weapon.disarm(d)  # Draft 20
	var knock: bool = _counter_heavy and _counter_place < int(_c.heavy_counter_knockdowns)
	d.take_strike(self, move, false, knock)
	stats.landed += 1
	stats.counters_landed += 1
	combo += 1
	fight.strike_landed.emit(d, false)
	fight.counter_landed.emit(d, _counter_place)


## A heavy counter chain is under way (dodging, or its counter-strikes):
## light attacks are harmless and new ones wait (designer change).
func heavy_chain_running() -> bool:
	return chain_heavy and not chain.is_empty() and (state == State.COUNTER or _counter_move)


## Drivers outside the heavy chain are slowed: from the counter until its
## last counter-strike lands (designer change).
func slow_others() -> bool:
	return heavy_chain_running() and not (_counter_move and _impact_done and _counter_queue.is_empty() and _leftover.is_empty())


func _end_counter() -> void:
	chain.clear()
	_pending.clear()
	_counter_queue.clear()
	_leftover.clear()
	_light_pending.clear()
	_counter_move = false


func _target_in_reach() -> bool:
	if target == null or not is_instance_valid(target) or not target.can_be_hit():
		return false
	var to := target.global_position - global_position
	to.y = 0.0
	return to.length() <= _n.strike_reach + (float(Config.value("d20_roof", "reach_more")) if watch_near > 0.0 else 0.0)  # (roof: he had stepped back a little; D20Contact leans after him)


func _finish() -> void:
	state = State.FREE
	state_time = 0.0
	if _buffered_attack:
		_buffered_attack = false
		_start_strike()


func _stop_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null


func _play_loop(anim_name: String) -> void:
	if weapon:
		anim_name = weapon.loop_for(anim_name)  # Draft 20
	if rig.current() != anim_name:
		rig.play(anim_name)


## Turns at once to face `dir` (flat).
func _face(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)


## How far from the target's centre he stops for `strike`: its reach at the
## hit moment (at least min_reach) plus a gap for the target's body.
func _stop_distance(strike: String) -> float:
	var a := D4Animations.clip_of(strike)
	var reach: float = a.get_meta("reach", 0.0) if a else 0.0
	return maxf(reach, _n.min_reach) + _n.body_gap


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Driver `d` leaves the fight: out of the chain and every list.
func forget(d: Node3D) -> void:
	chain.erase(d)
	_pending.erase(d)
	_light_pending.erase(d)
	_counter_queue = _counter_queue.filter(func(e: Array) -> bool: return e[0] != d)
	_leftover = _leftover.filter(func(e: Array) -> bool: return e[0] != d)
	if target == d:
		target = null


## Milestone 8: the finisher on `target` (finisher-ready). One move lasting
## [d4_finisher] duration as the player sees it, in slow motion; he can't be
## hit; the others are stunned; the blows can't be blocked or countered.
## Each of its blows lands on the driver (see _finisher_blows); the last
## fells him.
func _begin_finisher(to: Vector3) -> void:
	if weapon and weapon.finish and weapon.finish.begin(target, to):
		return  # Draft 20: with a stick or a machete (D20Finish)
	_stop_tween()
	_last_target = target
	var game_len := _finisher_length()
	var speed: float = rig.length_of("finisher") / game_len
	rig.play("finisher", speed, 0.0)
	state = State.FINISHER
	state_time = 0.0
	_impact_done = false
	_buffered_attack = false
	velocity = Vector3.ZERO
	stats.strikes += 1
	_finisher_dir = to.normalized()
	_finisher_dir.y = 0.0
	_blow_keys = _finisher_blows(speed)
	_blow_next = 0
	_contact_blow()
	var first: Dictionary = _blow_keys[0]
	_aim_finisher(first.yaw)
	var stop: Vector3 = target.global_position - _finisher_dir * float(first.dist)
	stop.y = 0.0
	_blow_glide = minf(0.15, float(first.at) * 0.8)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "global_position", stop, _blow_glide).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fight.start_finisher(target)
	fight.strike_started.emit(target, move)


## The finisher's blows ([d4_finisher] blows, measured from the clip by
## D4Animations.blows()) in game time, with where Player 1 must be for each
## to land: a blow that lands `left` metres to his side and `forward` ahead
## sits atan2(left, forward) off his facing, so he turns by minus that to
## put it on the driver; it reaches sqrt(forward² + left²) from his centre,
## so he stands that far plus the driver's body radius ([d4_freeflow]
## body_gap), less contact_depth so the limb sinks in.
func _finisher_blows(speed: float) -> Array:
	var hints: Array = Config.value("d4_finisher", "blows")
	var keys := []
	for b: Dictionary in D4Animations.blows("finisher", hints, float(Config.value("d4_finisher", "blow_search"))):
		var reach := Vector2(b.left, b.forward).length()
		keys.append({
			"at": float(b.time) / speed,
			"yaw": -atan2(float(b.left), float(b.forward)) * (float(Config.value("d20_contact", "finisher_yaw")) if contact else 1.0),
			"bone": String(b.bone),
			"dist": reach + _n.body_gap - float(Config.value("d4_finisher", "contact_depth")) + (float(Config.value("d20_contact", "finisher_apart")) if contact else 0.0),
			"clip": "hit_body" if String(b.bone).ends_with("Leg") or String(b.bone).ends_with("Foot") else "hit_head"})
	if keys.is_empty():  # no blows listed: one blow at the clip's hit moment
		keys.append({"at": D4Animations.hit_time("finisher") / speed, "yaw": 0.0, "dist": _stop_distance("finisher"), "clip": "hit_head"})
	return keys


## The limb of the next blow is put on him (D20Contact).
func _contact_blow() -> void:
	if contact and _blow_next < _blow_keys.size() and _blow_keys[_blow_next].has("bone"):
		var key: Dictionary = _blow_keys[_blow_next]
		contact.start_blow(key.bone, target, key.at, _blow_next == _blow_keys.size() - 1, float(key.at) - (float(_blow_keys[_blow_next - 1].at) if _blow_next > 0 else 0.0))


## Faces the driver, turned `yaw` radians to the left.
func _aim_finisher(yaw: float) -> void:
	rotation.y = atan2(-_finisher_dir.x, -_finisher_dir.z) + yaw


func _process_finisher() -> void:
	velocity = Vector3.ZERO
	var valid := is_instance_valid(target)
	# Between blows he eases from one blow's spot and angle to the next, so
	# he is exactly placed as each one lands (and stays put once the driver
	# falls).
	if not _impact_done and valid:
		var key := _blow_at(state_time)
		_aim_finisher(key.yaw)
		if state_time >= _blow_glide:
			var spot: Vector3 = target.global_position - _finisher_dir * float(key.dist)
			global_position = Vector3(spot.x, global_position.y, spot.z)
	while not _impact_done and _blow_next < _blow_keys.size() and state_time >= float(_blow_keys[_blow_next].at):
		var last := _blow_next == _blow_keys.size() - 1
		var key: Dictionary = _blow_keys[_blow_next]
		_blow_next += 1
		_since_last_strike = 0.0
		if not valid:
			continue
		stats.landed += 1
		combo += 1
		if last:
			_impact_done = true
			target.take_finisher(self)
			fight.finisher_landed.emit(target)
		else:
			target.take_finisher_blow(self, _blow_flinch(key))
			fight.strike_landed.emit(target, false)
	if contact and contact.point != Vector3.INF and state_time > contact._at + contact._hold + contact._leave:
		_contact_blow()
	if state_time >= _finisher_length():
		fight.end_finisher()
		stats.finishers += 1
		var heal := float(Config.value("d4_finisher", "heal"))
		stats.healed += minf(heal, max_health - health)
		set_health(health + heal)
		chain_step = 0
		target = null
		_finish()


## How he takes this blow of the finisher (D20Hurt).
func _blow_flinch(key: Dictionary) -> String:
	if not D20Hurt.on() or not key.has("bone"):
		return key.clip
	if key.clip == "hit_body":
		return "hurt/belly"
	return ["hurt/right", "hurt/back", "hurt/up"][_blow_next % 3]


## Where he should be at `t`: the next blow's spot and angle, eased in from
## the one before (smoothstep), so he arrives as it lands.
func _blow_at(t: float) -> Dictionary:
	var keys := _blow_keys
	if t <= float(keys[0].at):
		return keys[0]
	for i in range(1, keys.size()):
		if t < float(keys[i].at):
			var a: Dictionary = keys[i - 1]
			var b: Dictionary = keys[i]
			var w := smoothstep(float(a.at), float(b.at), t)
			return {"yaw": lerpf(a.yaw, b.yaw, w), "dist": lerpf(a.dist, b.dist, w)}
	return keys[keys.size() - 1]


## The finisher's length in game time (the game runs slowly meanwhile).
## Its hit stops (D4Impact) hold the game nearly still for a moment at each
## blow; each costs its length x (1 - stop_speed) of real time, so the move
## is shortened by that much to still last [d4_finisher] duration as seen.
func _finisher_length() -> float:
	var f := func(k: String) -> float: return float(Config.value("d4_finisher", k))
	var blows: int = (Config.value("d4_finisher", "blows") as Array).size()
	var lost: float = (maxi(blows - 1, 0) * f.call("blow_stop") + f.call("final_stop")) * (1.0 - f.call("stop_speed"))
	return maxf(f.call("duration") - lost, 0.5) * f.call("slow_motion")




## Milestone 9: sets his health (0 to max_health) and tells the fight.
func set_health(value: float) -> void:
	health = clampf(value, 0.0, max_health)
	if fight:
		fight.player_health_changed.emit(health, max_health)


func is_defeated() -> bool:
	return state == State.DEFEATED


## Milestone 9: health ran out. He falls ([d4_health] defeat_clip) and
## stays down; nothing he does counts any more; the fight ends.
func _defeat() -> void:
	_stop_tween()
	state = State.DEFEATED
	state_time = 0.0
	_buffered_attack = false
	chain_step = 0
	combo = 0
	target = null
	velocity = Vector3.ZERO
	rig.play(String(Config.value("d4_health", "defeat_clip")), 1.0, 0.0)
	if D19Ragdoll.on():  # Draft 19 M9: he falls loosely, away from the last blow
		D19Ragdoll.fall(rig, self, global_transform.basis.z * D19Ragdoll._f("push_hit"), D19Ragdoll._f("defeat_wait"))
	fight.defeat_player()


## Milestone 10: the fight has ended (the police came, or every driver is
## out): a counter chain or buffered strike is dropped; a strike or
## finisher already playing finishes, then he stands.
func stand_down() -> void:
	_buffered_attack = false
	var how := rig.skeleton.get_node_or_null("Posture") as D28Posture
	if how:
		how.wind_down()
	if state != State.FINISHER and state != State.DEFEATED:
		_end_counter()


## Draft 5 (D5Taunt): plays his taunt clip once; he stands, and attack,
## dash and counter do nothing until it ends. Only from FREE. Returns the
## clip's length (0: he couldn't taunt now).
var _taunt_length := 0.0
func start_taunt(clip := "taunt") -> float:  # Draft 7: D7Taunt plays taunt_cigarette
	if state != State.FREE or (fight and fight.over):
		return 0.0
	_stop_tween()
	velocity = Vector3.ZERO
	state = State.TAUNT
	state_time = 0.0
	_buffered_attack = false
	_taunt_length = rig.length_of(clip)
	rig.play(clip, 1.0, 0.0)
	return _taunt_length


## Draft 6 (D5Execution): the execution move. He plays `clip` once; nothing
## he presses counts and nothing hits him until it ends (D5Execution places
## him). Only from FREE. Returns the clip's length (0: not now).
var hurry := 1.0  # Draft 20 (D20Rage): how much faster he sprints
var _execute_length := 0.0
func start_execute(clip: String) -> float:
	if state != State.FREE or (fight and fight.over):
		return 0.0
	_stop_tween()
	velocity = Vector3.ZERO
	state = State.EXECUTE
	state_time = 0.0
	_buffered_attack = false
	chain_step = 0
	_execute_length = rig.length_of(clip)
	rig.play(clip, 1.0, 0.0)
	return _execute_length


## Draft 6 designer change: the lunge's blow (the next strike of the attack
## combo: punch, kick...) meets the target as the
## dash ends: it always connects (no block or counter) and counts as one
## strike (the combo's last strike is the heavy one). He holds the rest of the clip for
## [d6_lunge] recover seconds, then is free (a tapped attack follows).
func _arrive_lunge() -> void:
	if _lunge_landed:
		_lunging = false
		_finish()
		return
	_lunge_landed = true
	_dash_in_time += float(Config.value("d6_lunge", "recover"))
	if target == null or not is_instance_valid(target) or not target.can_be_hit():
		return
	if flat_distance(global_position, target.global_position) > _stop_distance(move) + float(Config.value("d6_lunge", "reach_spare")):
		stats.missed += 1
		fight.strike_missed.emit()
		return  # he moved away meanwhile
	_last_target = target
	_since_last_strike = 0.0
	chain_step += 1
	_heavy = chain_step % _chain.size() == 0  # (the chain's last strike)
	target.take_strike(self, move, _heavy)
	stats.landed += 1
	combo += 1
	fight.strike_landed.emit(target, _heavy)


# --- Draft 7 (D7Taunt): the cigarette taunt -----------------------------------

## True from the taunt's press until its ability ends ([d7_taunt]
## ability_time): hits hurt but don't interrupt him.
var unbreakable := false
## For tests: hits taken while unbreakable.
var unbroken_hits := 0


## A hit during the taunt ability: damage, blood and the combo reset as usual,
## but he keeps doing what he was doing.
func _hit_unbroken(from: Node3D, damage: float) -> bool:
	if state == State.DEFEATED:
		return false
	combo = 0
	stats.hits_taken += 1
	stats.damage_taken += damage
	unbroken_hits += 1
	fight.body_hit.emit(self, from, "", false, damage)
	set_health(health - damage)
	fight.player_hit.emit(from)
	if health <= 0.0:
		_end_counter()
		_defeat()
	return true


## Starts a heavy counter chain on `list` (the counters registered during the
## cigarette taunt): each is dodged just before his blow, then the
## counter-strikes follow, as in any heavy chain. Only from FREE.
func start_chain(list: Array) -> bool:
	if state != State.FREE or list.is_empty() or (fight and fight.over):
		return false
	_stop_tween()
	_end_counter()
	state = State.COUNTER
	state_time = 0.0
	_buffered_attack = false
	velocity = Vector3.ZERO
	chain = list.duplicate()
	chain_heavy = true
	_dodges = 0
	_window_left = 0.0
	_pending = list.duplicate()
	stats.counters += 1
	fight.counter_started.emit(list[0])
	return true


## Adds `d` to the heavy chain running now (a counter registered late).
func join_chain(d: Node3D) -> bool:
	# Draft 7: in the taunt chain he can join while the counter-strikes are
	# under way: his strike is queued after the others (no dodge).
	if fight and fight.taunt_chain and _counter_move and chain_heavy and not chain.has(d) and chain.size() < int(_c.chain_max):
		chain.append(d)
		d.dodged = true
		_counter_queue.append([d, chain.size() - 1, true])
		return true
	if state != State.COUNTER or not chain_heavy or chain.has(d) or chain.size() >= int(_c.chain_max):
		return false
	chain.append(d)
	_pending.append(d)
	return true



## Draft 7 designer change: in the taunt chain every counter-strike lands
## (no third-driver block, no fourth-driver hit back): [d7_taunt] chain_sure.
func _taunt_sure() -> bool:
	return fight != null and fight.taunt_chain and bool(Config.value("d7_taunt", "chain_sure"))


## Draft 7 designer change ([d7_chain_slow] late_join): attackers still
## winding up to join a heavy chain when its window closes don't hold the
## chain up: their punch is dodged (it hits nothing), they stay in the chain
## (struck last) and the counter-strikes start. D4Fight.d7_join_speed slows
## each one so his swing finishes just before Player 1 turns to strike him.
var late_joiners: Array = []
func _d7_release_pending() -> void:
	if _pending.is_empty() or not chain_heavy or (fight and fight.taunt_chain):
		return
	if not bool(Config.value("d7_chain_slow", "enabled")) or not bool(Config.value("d7_chain_slow", "late_join")):
		return
	late_joiners.clear()
	for d: Node3D in _pending:
		if is_instance_valid(d) and d.heavy_attacking():
			d.dodged = true
			late_joiners.append(d)
			print("[D4Player] %s joins the chain late (still winding up, %.2f s to his blow) (d4_player.gd _d7_release_pending; [d7_chain_slow] late_join)" % [d.name, d.time_to_blow()])
		else:
			chain.erase(d)
	_pending.clear()


## Draft 7 designer change ([d7_chain_slow] late_join): while a heavy
## chain's counter-strikes run, an attacker who starts a heavy swing before
## the hit on the last attacker queued has landed joins the chain: his punch
## is dodged (hits nothing), he is struck last, and D4Fight.d7_join_speed
## slows him so his swing finishes just before Player 1 turns to him.
func _d7_join_running_chain() -> void:
	if not _counter_move or not chain_heavy or (fight and fight.taunt_chain):
		return
	if not bool(Config.value("d7_chain_slow", "enabled")) or not bool(Config.value("d7_chain_slow", "late_join")):
		return
	if _impact_done and _counter_queue.is_empty() and _leftover.is_empty():
		return  # the last hit has landed: too late
	for d: Node3D in fight.drivers:
		if chain.size() >= int(_c.chain_max):
			return
		if chain.has(d) or d.dodged or not d.heavy_attacking():
			continue
		chain.append(d)
		d.dodged = true
		late_joiners.append(d)
		_counter_queue.append([d, chain.size() - 1, true])
		print("[D4Player] %s joins the running chain (%.2f s to his blow) (d4_player.gd _d7_join_running_chain; [d7_chain_slow] late_join)" % [d.name, d.time_to_blow()])


## Draft 7 designer change: the next to be struck is a late joiner still
## winding up (he joined too late to finish his swing in time): Player 1
## holds after his last hit, in the chain's slow motion, until the joiner's
## punch has gone by, then turns to him. At most [d7_chain_slow] max_wait
## game seconds (a safety).
var _joiner_wait := 0.0
func _d7_wait_for_joiner() -> bool:
	if _counter_queue.is_empty():
		return false
	var next: Node3D = _counter_queue[0][0]
	if not late_joiners.has(next) or not is_instance_valid(next) or not next.is_winding_up():
		_joiner_wait = 0.0
		return false
	_joiner_wait += get_physics_process_delta_time()
	if _joiner_wait > float(Config.value("d7_chain_slow", "max_wait")):
		_joiner_wait = 0.0
		return false
	return true


## Draft 7 designer change ([d7_switch]): Player 1 must keep switching. Each
## strike that reaches a driver counts (landed or blocked); striking anyone
## else (a strike or counter-strike) starts the count again. The strike after
## max_in_a_row on the same driver is countered by him, whatever the
## no-hit-back rule ([d7_hit_lock] no_hit_back), unless he is down or
## stunned; then the count starts again. Hostile NPCs never counter.
var _d7_streak_on: Node3D = null
var _d7_streak := 0
var _d7_streak_kd := 0
## For tests: strikes countered by this rule.
var d7_switch_counters := 0
## For tests: first strikes after a switch slipped ([d7_switch_slip]).
var d7_switch_slips := 0


func _d7_too_long_on(t: Node3D) -> bool:
	var kd: int = t.get("knockdowns") if t.get("knockdowns") != null else 0
	if t != _d7_streak_on:
		_d7_note_return(t)
		kd = t.get("knockdowns") if t.get("knockdowns") != null else 0
	if t != _d7_streak_on or kd != _d7_streak_kd:
		_d7_streak_on = t  # a switch, or he was knocked down since: a new run
		_d7_streak_kd = kd
		_d7_streak = 0
	_d7_streak += 1
	if not bool(Config.value("d7_switch", "enabled")) or _d7_streak <= _d7_max_in_a_row(t):
		return false
	if not (t is D4Driver) or t.is_npc or not t.can_defend():
		return false
	_d7_streak = 0
	d7_switch_counters += 1
	print("[D4Player] %s countered: more than %d strikes in a row on him (_d7_too_long_on, [d7_switch] per_knockdown)" % [t.name, _d7_max_in_a_row(t)])
	return true


## Draft 7 designer change ([d7_switch] per_knockdown): the most strikes in a
## row on him before his counter: one less than his next knockdown needs
## ([d4_knockdown] strikes_needed 6/5/4/3 -> 5/4/3/2), so an unbroken run
## never knocks him down: the strike that would is countered. Due his
## finisher: the last knockdown's (2). Off: max_in_a_row.
func _d7_max_in_a_row(t: Node3D) -> int:
	if not bool(Config.value("d7_switch", "per_knockdown")) or not (t is D4Driver):
		return int(Config.value("d7_switch", "max_in_a_row"))
	var d := t as D4Driver
	var needed: Array = d._needed
	if d.knockdowns >= needed.size():
		return maxi(int(needed[needed.size() - 1]) - 1, 1)  # due his finisher
	return maxi(d.needed_now() - 1, 1)  # (with the return penalty)


## Draft 7 designer change ([d7_switch] return_extra): Player 1 comes back to
## a driver he already struck towards this knockdown (count > 0) after
## switching away: that knockdown needs return_extra more strikes (each
## return, up to max_extra).
func _d7_note_return(t: Node3D) -> void:
	if not (t is D4Driver) or t.is_npc or not bool(Config.value("d7_switch", "enabled")):
		return
	var d := t as D4Driver
	if d.count <= 0 or d.knockdowns >= d._needed.size() - 1:
		return  # (not his last knockdown, the one before the finisher: designer)
	var add := mini(int(Config.value("d7_switch", "return_extra")), int(Config.value("d7_switch", "max_extra")) - d.d7_extra)
	if add <= 0:
		return
	d.d7_extra += add
	d7_returns += 1
	print("[D4Player] back to %s: his knockdown needs %d more, %d now (%d struck) (_d7_note_return; [d7_switch] return_extra)" % [d.name, add, d.needed_now(), d.count])


## For tests: returns that added strikes.
var d7_returns := 0

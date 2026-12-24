class_name D20Enemy
extends D4Driver
## Draft 20: one enemy of the rooftop fight ([d20_roof]): a mafia man, a driver or the
## pedestrian. He fights as a yard driver does, but:
##  - he wears the body made for him (D20Roof.make_rig);
##  - [d20_roof] strikes_needed (6, then 4), then he is open for the finisher;
##  - with a stick or machete in his hand his plain blows are cuts with it (the clips
##    "arm/chop" and "arm/cut" of D20Moves), landing at the same moment as a punch.

var kind := "mafia"
## "", "stick" or "machete".
var armed := ""
var held: Node3D
var _cut := 0
var tough := false  # step 6: the mini boss is not out by one throw


func setup_rig(who: String, name_: String, body: D4Rig, weapon: String) -> void:
	kind = who
	letter = name_
	build = D4Builds.Build.NORMAL
	rig = body
	if rig.get_parent():
		rig.reparent(self, false)
	else:
		add_child(rig)
	rig.transform = Transform3D.IDENTITY  # (his full size: a scaled body can't fall loosely)
	rig.visible = true
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	armed = weapon
	if weapon != "":
		held = rig.find_child("Held", true, false)
		if held == null:
			held = D20Roof.give_weapon(rig, weapon)
		D20Moves.give_armed(rig)


func _ready() -> void:
	super()
	_needed = Config.value("d20_roof", "strikes_needed")
	markers.ring = bool(Config.value("d20_roof", "health_ring"))


## Over a low thing between him and the one he fights.
var _over: D20Vault
var _over_wait := 0.0
var vaults := 0  # for tests


func over_it() -> bool:
	return _over != null


func _busy() -> bool:
	return over_it()


func _physics_process(delta: float) -> void:
	if over_it():
		if state != State.IDLE or out:
			_land()  # hit in the air
		else:
			_step_over(_update_slow(delta))
			return
	super(delta)
	_over_wait = maxf(_over_wait - delta, 0.0)
	if D20Parkour.on() and mind == Mind.HELPING and state == State.IDLE and velocity.length() > 0.7 and not fight.over:  # (D4Driver._help runs straight at him)
		if not _jump(velocity):
			global_position += (_roof().way_round(global_position, velocity, _side, _kept) - velocity) * delta


func _roof() -> D20Roof:
	return fight.get_parent().roof


## Something low where he wants to go (`v`, m/s): over it. False: nothing there, or he cannot.
func _jump(v: Vector3) -> bool:
	if _over_wait > 0.0 or state != State.IDLE or v.length() < 0.6 or hit_locked():
		return false
	var to := (foe if foe else fight.player as Node3D).global_position - global_position
	to.y = 0.0
	var way := v.normalized()
	if mind == Mind.HELPING:
		to = way * 9.0
	# Wherever he goes, only not backwards; and not onto the one he walks up to.
	if way.dot(-global_basis.z) < -0.3 and mind != Mind.HELPING:
		return false
	var room := to.length() - 0.6 if way.dot(to.normalized()) > 0.8 else 9.0
	_over = D20Vault.start(self, rig, _roof(), way, room, armed != "")
	if _over == null:
		_over_wait = 0.1
		return false
	vaults += 1
	return true


## Round what he does not jump over (D4Driver._think asks before every step).
var _side := 1.0
var _side_left := 0.0
var _kept := {}


func _navigate(v: Vector3, p: Node3D, delta: float) -> Vector3:
	v = super(v, p, delta)
	_side_left -= delta
	if _side_left <= 0.0:  # (not to and fro)
		_side_left = 2.5
		_side = 1.0 if randf() < 0.5 else -1.0
	if D20Parkour.on() and v.length() > 0.3:
		return Vector3.ZERO if _jump(v) else _roof().way_round(global_position, v, _side, _kept)
	return v


func _step_over(delta: float) -> void:
	var landed := _over.step(delta)
	state_time += delta
	mind_time += delta
	_swing_clock += delta
	_update_icon()
	_update_spark()
	_update_cues(delta)  # (the light goes over it with him)
	if landed:
		_land()


func _land() -> void:
	_over = null
	_over_wait = 0.6
	rig.position.y = 0.0


# --- a friend of Player 1 is his man (D20Friends) ----------------------------------------------------

## While it is set he takes no attacker's place round Player 1 and strikes only at him.
var foe: D20Friend
## The blow he is striking sends a friend down on his knee.
var hard := false
var _duel_wait := 0.0
var _owed := 0.0  # part of a strike the friends have given him


func set_foe(f: D20Friend) -> void:
	foe = f
	_no_counter = f != null
	if f:
		has_slot = false
		if mind != Mind.HELPING:
			_set_mind(Mind.IDLE)
		_duel_wait = randf_range(0.8, 2.0)


## The friend's combo is over: he strikes back at once.
func answer() -> void:
	_duel_wait = 0.0


func can_fight() -> bool:
	return foe == null and super()


## A friend's blow: `share` of one of Player 1's towards the next knockdown.
func take_friend_blow(from: Node3D, move: String, share: float) -> void:
	_owed += share
	if _owed >= 0.999:
		_owed -= 1.0
	elif knockdowns < _needed.size():
		count -= 1  # (take_strike counts one)
	take_strike(from, move, false)


func _think(delta: float) -> void:
	if foe == null or not is_instance_valid(foe) or not fight.brain.enabled or fight.over:
		super(delta)
		return
	var f := func(key: String) -> float: return float(Config.value("d20_friends", key))
	_duel_wait -= delta
	var to := foe.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var toward := to / dist if dist > 0.01 else -global_basis.z
	var side := toward.cross(Vector3.UP)
	var v := Vector3.ZERO
	if _duel_wait <= 0.0 and not foe.on_knee() and not foe.over_it():
		if dist <= _n.punch_distance + 0.15:
			_duel_wait = randf_range(f.call("enemy_every_min"), f.call("enemy_every_max"))
			hard = randf() < f.call("hard_share")
			attack_target = foe
			heavy = true  # (no light spark, and it does not hold up the waves at Player 1)
			special = ""
			_no_counter = true
			_set_mind(Mind.ATTACKING)
			swing()
			return
		v = toward * _n.approach_speed
	else:
		v = _ring(toward, dist, f.call("enemy_radius"), 0.7, side, delta)
	var p := global_position - fight.player.global_position  # the two leave Player 1 room
	p.y = 0.0
	if p.length() < f.call("room") and p.length() > 0.05:
		v += p.normalized() * lerpf(2.6, 0.6, p.length() / f.call("room"))
	for o: D20Friend in foe.team.list:  # and the other pairs too
		if o == foe or o.foe == null or not is_instance_valid(o.foe):
			continue
		var gap := (global_position - o.foe.global_position) * Vector3(1, 0, 1)
		if gap.length() < f.call("pair_room") and gap.length() > 0.05:
			v += gap.normalized() * 2.0 * (1.0 - gap.length() / f.call("pair_room"))
	velocity = (_navigate(v, foe, 0.0 if v.is_zero_approx() else delta) + _separation()) * slow * _limp_speed()
	if over_it():
		return
	if caught():
		velocity = Vector3.ZERO
	move_and_slide()
	_face_player(delta)
	_animate()


func _face_player(delta: float) -> void:
	if foe == null or not is_instance_valid(foe):
		super(delta)
		return
	var to := foe.global_position - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(_n.turn_speed * delta, 0.0, 1.0))


func _steps_in() -> bool:
	return foe != null or super()


## With something in his hand he meets some of the stick's blows with it: sparks (D20Feel),
## and he gives way. The blow counts all the same ([d20_clash] parry).
var parrying := false
var parries := 0  # for tests


func take_strike(from: Node3D, move: String, is_heavy: bool, knock_out_count := false) -> void:
	var s: Variant = fight.get_parent() if fight else null
	if s is D20RoofSession and from == fight.player:
		if s.team and s.team.is_held(self):  # step 5: a friend holds him
			s.team.let_go(true)
			knock_out_count = true
		elif s.rage and s.rage.active and knockdowns < _needed.size() and strikes_to_knockdown() > 1:
			count += 1  # Groom's Rage: this blow counts double
	parrying = bool(Config.value("d20_clash", "enabled")) and not parrying and armed != "" and is_instance_valid(held) and not is_heavy and not is_down() \
			and (move.begins_with("stick/") or move.begins_with("blade/")) and not move.get_slice("/", 1) in ["kick", "low", "reap"] and strikes_to_knockdown() > 1 and randf() < float(Config.value("d20_clash", "parry"))
	if parrying:
		parries += 1
	super(from, move, is_heavy, knock_out_count)


func _play(clip: String, speed: float, from: float) -> void:
	if parrying and (clip in ["hit_head", "hit_body"] or clip.begins_with("hurt/")):
		clip = "arm/parry"
	if clip == "driver_punch" and armed != "" and is_instance_valid(held):
		_cut += 1
		var own := "arm/chop" if heavy or _cut % 2 == 0 else "arm/cut"
		speed *= D4Animations.hit_time(own) / D4Animations.hit_time("driver_punch")
		clip = own
	super(clip, speed, from)

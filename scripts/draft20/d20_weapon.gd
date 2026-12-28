class_name D20Weapon
extends Node3D
## Draft 20: what Player 1 holds in the rooftop fight: "none", "stick" or "machete". Only a scene that adds this node has it; the yard
## fight never does (D4Player.weapon stays null).
##  - Sticks lie in `spots`; bare-handed he picks one up by walking over it. A
##    used one comes back after [d20_stick] return_after seconds.
##  - With a stick every strike is a stick move (`chain`); the blow that knocks a
##    man down is the low sweep. The Counter button becomes BLOCK: with a "!" or a
##    spark showing it still counters, else he holds the stick up (at least
##    [d20_block] time seconds, longer while the button is held) and any kind of blow is stopped, without damage.
##  - It breaks after blocks_to_break blocks, hits_to_break hits, a taunt or a
##    finisher; never while `unbreakable` (Groom's Rage, step 5), then nothing is
##    counted either.
##  - Machetes (step 4, [d20_machete]) come from the enemies: one falls when he goes down for
##    the last time or is out; walking over it bare-handed picks it up. It does not break,
##    Counter counters as with bare hands. Throw: D20Throw; finishers: D20Finish.
##   var w := D20Weapon.new(); add_child(w); w.watch(fight, camera, hud, spots)

signal picked_up
signal blow_stopped(from: Node3D)
signal broke(why: String)

var fight: D4Fight
var player: D4Player
var camera: D4Camera
var hud: D4Hud
var kind := "none"
var katana := false    # Draft 29.5: his own laser katana instead of a machete (D22Arena._blade); it is never thrown away
var stick: D20Stick
var blocks := 0
var hits := 0
var unbreakable := false
var spots: Array = []  # [place, the model or null, seconds until it is back]
## For tests.
var counts := {"picked": 0, "blocked": 0, "broken": 0}

var _block_left := 0.0
var _raised := 0.0
var _low_turn := 0
var _last_from := {}  # attacker -> when his blow was last counted
var _clock := 0.0
var _counter_turn := 0
var _was_state := -1
var _break_soon := ""
var _halves: Array = []  # [node, speed, turning, seconds]
var _button: Label
var dancing := false  # he has just picked one up: everybody else is slow
var onlookers: Array = []  # D4Rigs who are slow too (friends)
var _dance_time := 0.0
var _danced := false  # this try: the whole dance only once ([d20_staff] flourish_once)
var _swished := 0
var _loose: D19Loose
var held := false  # for tests: the button is held
var away := false  # the machete is in the air (D20Throw)
var finish: D20Finish
var thrower: D20Throw
var pick: D20Pick
var lying: Array = []  # machetes on the ground: [model, seconds until he can take it]
var planted: Array = []  # sticks standing in somebody
var _taunted: Variant = null  # the stick he has taunted with: it breaks when the taunt is over
var _timed := {}  # who was countered at the last moment (disarm)
var _takes: Array = []  # weapons on their way into his hand: [model, seconds, from, kind]
var disarmed := 0  # for tests
var _again := false  # Rage: a new one after the finisher


static func on() -> bool:
	return bool(Config.value("d20_stick", "enabled"))


func _f(key: String) -> float:
	return float(Config.value("d20_stick", key))


func watch(f: D4Fight, cam: D4Camera, h: D4Hud, places: Array) -> void:
	fight = f
	player = f.player
	camera = cam
	hud = h
	if not on():
		set_process(false)
		return
	name = "Weapon"
	D20Moves.give(player.rig)
	if D20Staff.on():
		_loose = loosen(player.rig)
	player.weapon = self
	for at: Vector3 in places:
		spots.append([at, null, 0.0])
		_lay(spots[-1])
	f.strike_landed.connect(_on_landed)
	f.strike_started.connect(func(_t: Node3D, _m: String) -> void: _swing())
	f.counter_strike_started.connect(func(_d: Node3D) -> void: _swing())
	f.finisher_ended.connect(func(_d: Node3D, _heal: float) -> void:
		if armed() and finish == null:
			_wear_out("finisher"))
	if D20Machete.on():
		D20Blade.give(player.rig)
		f.driver_knocked_down.connect(func(d: Node3D, _n: int) -> void:
			if d is D20Enemy and d.needs_finisher():
				_drop(d))
		f.driver_out.connect(func(d: Node3D) -> void:
			if d is D20Enemy:
				_drop(d))
		thrower = D20Throw.new()
		add_child(thrower)
		thrower.watch(self)
	if D20Pick.on():
		pick = D20Pick.new()
		add_child(pick)
		pick.watch(self)
	if hud:
		for b: Node in hud._root.get_children():
			if b is TouchButton:
				for l: Node in b.get_children():
					if l is Label and l.text == "COUNTER":
						_button = l


## Weight in his limbs (D19Loose), before the stick and the clothes.
static func loosen(rig: D4Rig) -> D19Loose:
	var l := D19Loose.of(rig)
	var clothes := D19Clothes.of(rig)
	if clothes:
		rig.skeleton.move_child(l, clothes.get_index() - (1 if l.get_index() < clothes.get_index() else 0))
	return l


func armed() -> bool:
	return kind != "none" and not away


func stick_held() -> bool:
	return kind == "stick"


# --- the machete ------------------------------------------------------------------------------------

## His machete falls beside him.
func _drop(d: D20Enemy) -> void:
	if d.armed != "machete" or not is_instance_valid(d.held):
		return
	var at := d.held.global_position
	d.held.queue_free()
	d.held = null
	d.armed = ""
	lay_blade(at + d.global_basis.x * 0.35)
	print("[D20Weapon] %s drops his machete (d20_weapon.gd _drop; [d20_machete])" % d.name)


## Whoever is finished lets go of what he holds: it can be picked up (his stick by its icon, D20Pick).
func let_fall(d: D4Driver) -> void:
	if not d is D20Enemy or not is_instance_valid(d.held):
		return
	if d.armed == "machete" and D20Machete.on():
		_drop(d)
		return
	var m := MeshInstance3D.new()
	m.mesh = D20Roof.weapon_mesh(d.armed)
	fight.add_child(m)
	m.global_position = Vector3(d.held.global_position.x, 0.03, d.held.global_position.z) + d.global_basis.x * 0.45
	m.global_rotation = Vector3(0, randf() * TAU, PI / 2.0)
	if pick:
		pick.fallen.append(m)
	d.held.queue_free()
	d.held = null
	d.armed = ""


func lay_blade(at: Vector3) -> void:
	var m := D20Machete.blade_model()
	add_child(m)
	m.global_position = Vector3(at.x, 0.035, at.z)
	var r: Variant = get_parent().get("roof")
	if r is D20Roof:  # not under the crates or over the edge
		for i in 24:
			if r.clear(m.global_position):
				break
			m.global_position = Vector3(at.x, 0.035, at.z) + Vector3(cos(i * 0.9), 0, sin(i * 0.9)) * 0.14 * i
	m.global_rotation = Vector3(0, fposmod(at.x * 3.1 + at.z * 1.9, TAU), PI / 2.0)  # on its flat side
	lying.append([m, float(Config.value("d20_machete", "lie_first"))])
	AudioCues.play("blade_take", randf_range(0.7, 0.85))


func take_blade(e := []) -> void:
	if kind != "none":
		return
	if not e.is_empty():
		(e[0] as Node).queue_free()
		lying.erase(e)
	kind = "machete"
	away = false
	stick = D28Katana.Blade.new() if katana else D20Machete.new()
	stick.stow_in = D7TauntAnim.NAME
	stick.hold(player.rig)
	stick.set_meta("spot", [])
	counts.picked += 1
	if player.state == D4Player.State.FREE:
		player.rig.play("blade/take", 1.0, 0.0)
	AudioCues.play("blade_take")
	_label()
	picked_up.emit()
	print("[D20Weapon] machete picked up (d20_weapon.gd take_blade; [d20_machete])")


## Out of his hands (thrown for good; the thrower lays it down where it ends).
func lose() -> void:
	if stick:
		stick.let_go()
	stick = null
	kind = "none"
	away = false
	_label()


## The stick is used up by a finisher and comes back to its place later. In Rage he keeps one.
func use_up() -> void:
	var spot: Array = stick.get_meta("spot")
	if unbreakable:
		_again = true
		set_meta("spot", spot)
	elif not spot.is_empty():
		spot[2] = _f("return_after")
	lose()


## It stays standing exactly there (D20Finish).
func plant(at: Transform3D) -> void:
	var m := D20Stick.make_model(_f("long"))
	add_child(m)
	m.global_transform = at
	planted.append(m)
	use_up()


# --- picking up ------------------------------------------------------------------------------------

func _lay(spot: Array) -> void:
	var m := D20Stick.make_model(_f("long"))
	add_child(m)
	m.position = spot[0] + Vector3.UP * _f("thick") * 0.6
	m.rotation.y = fposmod(spot[0].x * 1.7 + spot[0].z * 2.3, TAU)
	spot[1] = m


## The stick into his hands (`spot` = where it lay).
func take(spot := []) -> void:
	if kind != "none":
		return
	if not spot.is_empty() and spot[1]:
		spot[1].queue_free()
		spot[1] = null
		spot[2] = INF
	var again := _again
	_again = false
	kind = "stick"
	blocks = 0
	hits = 0
	_break_soon = ""
	counts.picked += 1
	stick = D20Stick.new()
	stick.hold(player.rig)
	stick.set_meta("spot", spot)
	if again:
		pass
	elif D20Staff.on() and player.state == D4Player.State.FREE and not fight.over and not (_danced and bool(Config.value("d20_staff", "flourish_once"))):
		_dance()
	elif player.state == D4Player.State.FREE and player.velocity.length() < 0.3:
		player.rig.play("stick/take", _f("take_speed"), 0.0)
	AudioCues.play("stick_take", randf_range(0.95, 1.05))
	_label()
	picked_up.emit()
	print("[D20Weapon] stick picked up (d20_weapon.gd take; [d20_stick])")


## Every time: the whole dance of the video, the others slow until it ends ([d20_staff]).
func _dance() -> void:
	if player.start_execute("stick/flourish") <= 0.0:
		return
	var speed := float(Config.value("d20_staff", "flourish_speed"))
	player.rig.play("stick/flourish", speed, 0.0)
	player._execute_length /= speed
	dancing = true
	_danced = true
	_dance_time = 0.0
	_swished = 0
	_slow_others(float(Config.value("d20_staff", "others_speed")))
	AudioCues.play("pk_slow_in")
	AudioCues.play("pk_slow_air")
	var feel := _feel()
	if feel:
		feel.close = float(Config.value("d20_staff", "zoom"))


## Draft 27: the stick, ATTACK, DASH or COUNTER end the dance: before, he turned about in it for four
## seconds and nothing he pressed did anything.
func stop_dance() -> void:
	if not dancing or player.state != D4Player.State.EXECUTE:
		return
	_dance_over()
	player._finish()


func _dance_over() -> void:
	dancing = false
	_slow_others(1.0)
	AudioCues.play("pk_slow_out")
	var feel := _feel()
	if feel:
		feel.close = 0.0


func _slow_others(speed: float) -> void:
	fight.others_slow = speed
	for r: Variant in onlookers:
		if is_instance_valid(r):
			r.anim.speed_scale = speed


func _feel() -> D20Feel:
	return get_parent().get_node_or_null("Feel") as D20Feel


## The swishes of the dances, and the monkey's stick going into the ground.
func _step_dance(delta: float) -> void:
	var now := player.rig.anim.current_animation
	if dancing and (player.state != D4Player.State.EXECUTE or fight.over):
		_dance_over()
	elif dancing and player.stick.length() > float(Config.value("d20_staff", "flourish_stick")) and player.state_time > float(Config.value("d20_staff", "flourish_least")):
		stop_dance()
		return
	if now in ["stick/whirl", "stick/fling", "stick/caught"]:
		_dance_time += delta * player.rig.anim.speed_scale
		if _dance_time > 0.17:
			_dance_time = 0.0
			AudioCues.play("stick_swing", randf_range(1.05, 1.3))
		return
	if not now in ["stick/flourish", "stick/taunt"]:
		_dance_time = 0.0
		return
	var at: float = player.rig.anim.current_animation_position
	var list: Array = D20Staff.SWISH if now == "stick/flourish" else D20Staff.TAUNT_SWISH
	var late := D20Staff.PICK if now == "stick/flourish" else 0.0
	for e: Array in list:
		var t := float(e[0]) + late
		if t > _dance_time and t <= at:
			AudioCues.play("stick_swing", float(e[1]) * randf_range(0.95, 1.05))
	if now == "stick/taunt" and D20Staff.SLAM > _dance_time and D20Staff.SLAM <= at:
		var feel := _feel()
		var spot := stick.tip if stick.tip.y < stick.tail.y else stick.tail
		if feel:
			feel.slam(Vector3(spot.x, player.global_position.y, spot.z))
		AudioCues.play("stick_hit_heavy", 0.8)
		AudioCues.play("pk_land_heavy")
		if camera:
			camera.shake(float(Config.value("d20_staff", "slam_shake")))
	_dance_time = at


## His taunt while he holds one (D7Taunt.press).
func taunt_clip(usual: String) -> String:
	if stick_held() and D20Taunt.throws():
		return "stick/whirl"
	return "stick/taunt" if stick_held() and D20Staff.on() else usual


func _process(delta: float) -> void:
	_clock += delta
	_step_takes(delta)
	_step_dance(delta)
	if _loose:
		_loose.amount = 0.0 if player.state == D4Player.State.DEFEATED or fight.finisher_running else float(Config.value("d20_staff", "loose_stick" if armed() else "loose_fists"))
	for s: Array in spots:
		if s[1] == null and s[2] != INF:
			s[2] -= delta
			if s[2] <= 0.0:
				_lay(s)
	for e: Array in lying:
		e[1] -= delta
	if _again and kind == "none" and player.state == D4Player.State.FREE:
		take(get_meta("spot"))
	if kind == "none" and player.state == D4Player.State.FREE and not fight.over:
		for e: Array in lying:
			if e[1] <= 0.0 and D4Player.flat_distance(e[0].global_position, player.global_position) < _f("pick_reach"):
				take_blade(e)
				return
		for s: Array in spots:
			if s[1] and D4Player.flat_distance(s[0], player.global_position) < _f("pick_reach"):
				take(s)
				break
	if player.state == D4Player.State.BLOCK:
		_block_left -= delta
		_raised += delta
		if holding():  # as long as the button is held
			_block_left = maxf(_block_left, 0.12)
		if _block_left > 0.0 and (player.rig.current() == "" or (player.rig.current() == "stick/block" and _raised > 0.3)):
			player.rig.play("stick/hold")
	if _was_state == D4Player.State.TAUNT and player.state != D4Player.State.TAUNT and stick_held():
		_taunted = stick
	if _taunted and (_taunted != stick or not is_instance_valid(stick)):
		_taunted = null
	elif _taunted and not fight.taunt_chain and player.state in [D4Player.State.FREE, D4Player.State.BLOCK]:
		_taunted = null  # (step 5: its counters still hit with it)
		if bool(Config.value("d20_stick", "taunt_breaks")):
			_wear_out("taunt")
	_was_state = player.state
	if armed() and (player.state == D4Player.State.DEFEATED):
		_break_soon = ""
	_step_halves(delta)


# --- striking --------------------------------------------------------------------------------------

## The next strike of the chain (`usual` = the bare-handed one).
func next_move(usual: String, target: Node3D) -> String:
	if not armed():
		return usual
	var blade := kind == "machete"
	var chain: Array = Config.value("d20_machete" if blade else "d20_stick", "chain")
	var size: int = player._chain.size()
	if target is D4Driver and target.strikes_to_knockdown() == 1:
		_low_turn += 1
		if blade:
			return "blade/low"
		return "stick/reap" if D20Staff.on() and _low_turn % 2 == 0 else "stick/low"  # his legs go
	var step := player.chain_step % size
	return ("blade/" if blade else "stick/") + str(chain[-1 if step == size - 1 else step % chain.size()])


## The clip of a strike: its own, or a stick clip for a counter-strike.
func clip_for(move: String) -> String:
	if move.begins_with("stick/") or move.begins_with("blade/"):
		return move
	var blade := kind == "machete"
	var list: Array = Config.value("d20_machete" if blade else "d20_stick", "counter_moves")
	_counter_turn += 1
	return ("blade/" if blade else "stick/") + str(list[_counter_turn % list.size()])


func windup(clip: String, usual: float) -> float:
	var a := D4Animations.clip_of(clip)
	var own := float(a.get_meta("windup", 0.0)) if a else 0.0
	return own if own > 0.0 else usual


func loop_for(clip: String) -> String:
	if not armed():
		return clip
	if kind == "machete":
		if clip == "fight_idle":
			return player.rig.current() if player.rig.current() in ["blade/take", "blade/catch"] else "blade/idle"
		return "blade/" + clip if clip in ["walk", "run"] else clip
	match clip:
		"fight_idle":
			if player.rig.current() in ["stick/take", "stick/blocked"]:
				return player.rig.current()  # (to its end)
			return "stick/idle"
		"walk", "run":
			return "stick/" + clip
	return clip


func _swing() -> void:
	if armed() and katana:      # Draft 34
		AudioCues.play("katana_swing", randf_range(0.95, 1.05) * (0.92 if player._heavy else 1.0))
	elif armed():
		AudioCues.play("blade_swing" if kind == "machete" else "stick_swing", randf_range(0.85, 1.2) * (0.8 if player._heavy else 1.0))


func _on_landed(d: Node3D, heavy: bool) -> void:
	if not armed():
		return
	if kind == "machete":
		_cut_him(d, heavy)
		return
	if player.move != "stick/kick":
		AudioCues.play("stick_hit_heavy" if heavy or player.move in ["stick/low", "stick/reap"] else "stick_hit", randf_range(0.9, 1.12))
	if unbreakable:
		return
	hits += 1
	_label()
	if hits >= int(_f("hits_to_break")):
		_wear_out("%d hits" % hits)


## The blade opens a wound: more blood than a blow of the fist.
func _cut_him(d: Node3D, heavy: bool) -> void:
	var clip := player.rig.current()
	if clip.begins_with("blade/") and not D20Blade.cuts(clip):
		return
	AudioCues.play("blade_hit", randf_range(0.92, 1.12) * (0.85 if heavy else 1.0))
	var blood: Variant = get_parent().get("blood")
	if d is D4Driver and blood is D6Blood and GoreSettings.blood_on() and not d.get("parrying"):
		var part: Node3D = d.rig.joints.get("chest")
		var off: Vector3 = (d.global_position - player.global_position) * Vector3(1, 0, 1)
		if part and off.length() > 0.05:
			for i in int(Config.value("d20_machete", "bleed_big" if heavy else "bleed")):
				blood._spray(part.global_position, (off.normalized() + player.global_basis.x * randf_range(-0.9, 0.9)).normalized(), 1.0)
			blood._stain(d, part, -off.normalized(), 1.0)


# --- the disarm counter (step 5, [d20_disarm]) ------------------------------------------------------

## The Counter button countered `d`, `before` seconds before his blow (D4Player.counter).
func note_counter(d: Node3D, before: float) -> void:
	_timed[d] = before <= float(Config.value("d20_disarm", "in_time"))


## A counter-strike lands on him (D4Player._land_counter): was it pressed at the last moment, or
## is it one of a taunt, Player 1 takes what he holds. With full hands he only knocks it away.
func disarm(d: Node3D) -> bool:
	var good: bool = fight.taunt_chain or bool(_timed.get(d, false))
	_timed.erase(d)
	if not good or not bool(Config.value("d20_disarm", "enabled")) or not d is D20Enemy or (d.tough and not d is D20Boss) or d.armed == "" or not is_instance_valid(d.held):
		return false
	disarmed += 1
	if d is D20Boss:
		d.offer_blade()  # (the left one first)
	AudioCues.play("blade_clash", randf_range(1.0, 1.15))
	if _feel() and bool(Config.value("d20_clash", "enabled")):
		_feel().clash(d.held.global_position, 0.8)
	print("[D20Weapon] %s loses his %s (d20_weapon.gd disarm; [d20_disarm])" % [d.name, d.armed])
	if kind != "none" or away or not _takes.is_empty() or (d.armed == "machete" and not D20Machete.on()):
		let_fall(d)
		if d is D20Boss:
			d.blade_gone()
		return true
	var m := MeshInstance3D.new()
	m.mesh = D20Roof.weapon_mesh(d.armed)
	fight.add_child(m)
	m.global_transform = d.held.global_transform.orthonormalized()
	_takes.append([m, 0.0, m.global_position, d.armed])
	d.held.queue_free()
	d.held = null
	d.armed = ""
	if d is D20Boss:
		d.blade_gone()
	return true


## It spins over into his right hand.
func _step_takes(delta: float) -> void:
	for t: Array in _takes.duplicate():
		var m: Node3D = t[0]
		t[1] += delta
		var k := clampf(t[1] / float(Config.value("d20_disarm", "fly")), 0.0, 1.0)
		var hand: Node3D = player.rig.joints.get("r_wrist")
		var to: Vector3 = hand.global_position if hand else player.global_position + Vector3.UP * 1.2
		m.global_position = (t[2] as Vector3).lerp(to, k) + Vector3.UP * sin(PI * k) * 0.35
		m.rotate_object_local(Vector3.RIGHT, delta * TAU * 3.0)
		if k < 1.0:
			continue
		_takes.erase(t)
		m.queue_free()
		if kind != "none" or player.is_defeated():
			if t[3] == "machete":
				lay_blade(player.global_position + player.global_basis.x * 0.6)
		elif t[3] == "machete":
			take_blade()
		else:
			_again = true  # (no dance in the middle of the counters)
			take()


## A cut: sprays along `way`, a pool, and the wound stays on that part of him.
func wound(d: D4Driver, at: Vector3, way: Vector3, part: String, sprays: int) -> void:
	var blood: Variant = get_parent().get("blood")
	if not blood is D6Blood or not GoreSettings.blood_on():
		return
	for i in sprays:
		blood._spray(at, (way * (1.0 if i % 2 else -1.0) + Vector3(randf_range(-0.7, 0.7), randf_range(0.0, 0.6), randf_range(-0.7, 0.7))).normalized(), 1.0)
	get_parent().execution._blood(at, float(Config.value("d20_machete", "throw_pool")), int(float(Config.value("d20_machete", "throw_drops"))))
	var j: Node3D = d.rig.joints.get(part)
	if j:
		blood._stain(d, j, -way, 1.0)


# --- blocking --------------------------------------------------------------------------------------

func can_block() -> bool:
	if not stick_held() or not bool(Config.value("d20_block", "enabled")) or fight.over:
		return false
	return player.state in [D4Player.State.FREE, D4Player.State.STRIKE] or (player.state == D4Player.State.BLOCK and _raised > 0.2)


func blocking() -> bool:
	return stick_held() and _block_left > 0.0


func holding() -> bool:
	return held or Input.is_action_pressed("block") or (_button and (_button.get_parent() as TouchButton).held)


## Whom he holds the stick against: who strikes at him now, else the man he fights.
func threat() -> Node3D:
	var least := 3.0
	var best: Node3D = null
	for d: Node3D in fight.drivers:
		if d is D4Driver and d.state == D4Driver.State.SWING and not d._swing_done:
			var far := D4Player.flat_distance(d.global_position, player.global_position)
			if far < least:
				least = far
				best = d
	if best == null:
		best = player.foe()
	if best == null:
		best = fight.nearest_driver(player.global_position)
		if best and D4Player.flat_distance(best.global_position, player.global_position) > 6.0:
			best = null
	return best


func block() -> void:
	player._stop_tween()
	var near := fight.nearest_driver(player.global_position)
	for d: Node3D in fight.drivers:  # he turns to whoever strikes
		if d is D4Driver and d.state == D4Driver.State.SWING and not d._swing_done and D4Player.flat_distance(d.global_position, player.global_position) < 3.0:
			near = d
	if near and D4Player.flat_distance(near.global_position, player.global_position) < 6.0:
		player._face(near.global_position - player.global_position)
	player.state = D4Player.State.BLOCK
	player.state_time = 0.0
	player.velocity = Vector3.ZERO
	player._buffered_attack = false
	_block_left = float(Config.value("d20_block", "time"))
	_raised = 0.0
	player.rig.play("stick/block", 1.0, 0.03)


## A blow meets the raised stick (D4Player.take_hit). True: it is stopped.
func stops(from: Node3D) -> bool:
	if not blocking() or (from is D20Boss and from.red):  # (step 6: nothing stops a red blow)
		return false
	if from:
		player._face(from.global_position - player.global_position)
	player.rig.play("stick/blocked", 1.0, 0.0)
	_block_left = maxf(_block_left, float(Config.value("d20_block", "after")))
	AudioCues.play("stick_block", randf_range(0.92, 1.08))
	if camera:
		camera.shake(float(Config.value("d20_block", "shake")))
	if _feel() and bool(Config.value("d20_clash", "enabled")):
		_feel().clash(stick.place().origin - player.global_basis.z * 0.12, 1.1)
	# Several blows of one attack are one block.
	var new_one := not _last_from.has(from) or _clock - float(_last_from[from]) > float(Config.value("d20_block", "same_attack"))
	_last_from[from] = _clock
	if new_one:
		counts.blocked += 1
		if from is D4Driver and from.can_be_hit():
			_send_back(from)
		if not unbreakable:
			blocks += 1
			_label()
	blow_stopped.emit(from)
	if blocks >= int(_f("blocks_to_break")) and not unbreakable:
		_wear_out("%d blocks" % blocks)
	return true


## His own blow throws him back a step.
func _send_back(d: D4Driver) -> void:
	var away := d.global_position - player.global_position
	away.y = 0.0
	if away.length() < 0.05:
		return
	var tw := d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	D28Solid.glide(tw, d, d.global_position + away.normalized() * float(Config.value("d20_block", "push")), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# --- breaking --------------------------------------------------------------------------------------

func _wear_out(why: String) -> void:
	if unbreakable or not stick_held():
		return
	snap(stick, -player.global_basis.z)
	stick = null
	kind = "none"
	counts.broken += 1
	if player.state == D4Player.State.BLOCK:
		_block_left = 0.0
	_label()
	broke.emit(why)
	print("[D20Weapon] the stick broke: %s (d20_weapon.gd _wear_out; [d20_stick] blocks_to_break, hits_to_break)" % why)


## Any stick on the roof (a friend's too, D20Friend) breaks: two halves, and it comes back later.
func snap(s: D20Stick, ahead: Vector3, near := true) -> void:
	var at := s.place()
	var half := _f("long") * 0.5
	for i in 2:
		var way := 1.0 if i == 0 else -1.0
		var m := D20Stick.make_model(half, 1)
		fight.add_child(m)
		m.global_transform = Transform3D((at.basis.orthonormalized() * Basis(Vector3.UP, PI if i == 0 else 0.0)), at.origin + at.basis.z.normalized() * half * 0.5 * way)
		var push := ahead * 1.2 + at.basis.z.normalized() * 1.8 * way + Vector3.UP * randf_range(2.2, 3.2)
		_halves.append([m, push, Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9)), 0.0])
	_splinters(at.origin)
	if near:
		AudioCues.play("stick_break", randf_range(0.95, 1.08))
	if camera and s == stick:
		camera.shake(_f("break_shake"))
	var spot: Array = s.get_meta("spot")
	if not spot.is_empty():
		spot[2] = _f("return_after")
	s.let_go()


func _splinters(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.012, 0.012, 0.07)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.82, 0.63, 0.38)
	b.material = m
	p.mesh = b
	p.amount = int(_f("splinters"))
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.7
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.5
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.particle_flag_align_y = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fight.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## The two halves fly, bounce once and lie; after a while they sink away.
func _step_halves(delta: float) -> void:
	for h: Array in _halves.duplicate():
		var n: Node3D = h[0]
		h[3] += delta
		if h[1] != Vector3.ZERO:
			h[1] += Vector3.DOWN * 9.8 * delta
			n.global_position += h[1] * delta
			n.global_basis = (Basis.from_euler(h[2] * delta) * n.global_basis).orthonormalized()
			if n.global_position.y < 0.03 and h[1].y < 0.0:
				n.global_position.y = 0.03
				if h[1].y < -1.2:
					h[1] = Vector3(h[1].x * 0.5, -h[1].y * 0.32, h[1].z * 0.5)
					h[2] *= 0.4
					var flat: Vector3 = n.global_basis.z * Vector3(1, 0.15, 1)
					n.global_basis = Basis.looking_at(-flat.normalized(), Vector3.UP)
				else:
					h[1] = Vector3.ZERO
					var lie: Vector3 = n.global_basis.z * Vector3(1, 0, 1)
					if lie.length() > 0.05:
						n.global_basis = Basis.looking_at(-lie.normalized(), Vector3.UP)
		elif h[3] > _f("pieces_stay"):
			n.queue_free()
			_halves.erase(h)


## The button says what it does, and how many blocks are left in the wood.
func _label() -> void:
	if _button == null:
		return
	if not stick_held() or not bool(Config.value("d20_block", "enabled")):
		_button.text = "COUNTER"
		return
	var left := int(_f("blocks_to_break")) - blocks
	_button.text = str(Config.value("d20_block", "button_text")) + "\n" + ("∞" if unbreakable else "I ".repeat(maxi(left, 0)).strip_edges())

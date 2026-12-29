class_name D15PowerL2
extends Node
## Draft 15: the power-up taunt Level 2 ([power_taunt_l2] in data/draft4.cfg).
##
## The unlock: Level 2 is due once `level2_executions_needed` executions have
## happened in this fight (counted from D5Execution.executed) and `unlocked`
## is on (the hook for the upgrades of a later draft). force_level2 (tests)
## makes it always due and charges every ready taunt.
##
## The hand-over: this node takes the taunt's power_strike (the power-up
## taunt's animation is over) from D6LegStrike. If Level 2 is due and there
## is a target, ONE finisher plays on ONE enemy and kills him; the count goes
## back to 0. Otherwise D6LegStrike.start() runs: the Level 1 kicks, exactly
## as before. (No target: the Level 2 charge is kept.)
##
## A finisher (one entry of [power_taunt_l2] finishers, one function
## _fin_<name> each; picked at random, never the same twice in a row, or
## force_finisher):
##  - Player 1 is in the EXECUTE state (nothing hits him, no buttons) for
##    the clip, glides to the victim, and both clips start together;
##  - the victim is held (stun) and kept from helpers and draggers;
##  - everyone else reacts as after an execution (D5Execution._shock);
##  - the countdown holds (D4Fight.countdown_hold) the whole time;
##  - at the key moment the finisher's own effect plays and _kill() puts
##    the victim out: a driver as a finisher would (take_finisher), a
##    hostile NPC as a dead body; finisher_landed is sent for the fight's
##    counters, with no execution window after it; +heal and +personality;
##  - gore = false: no blood, no crushed head, no torn arms: a dark
##    silhouette cut-away over the screen at the key moment instead.
## Signals for the audio and tests: started, killed, ended.

signal started(finisher: String, victim: Node3D)
signal killed(finisher: String, victim: Node3D)
signal ended(finisher: String)

const SHOCK_SHADER := preload("res://shaders/d15_shockwave.gdshader")
const PULSE_SHADER := preload("res://shaders/d17_pulse_wave.gdshader")  # Draft 17

var session: Node
var fight: D4Fight
var taunt: D5Taunt
var leg_strike: D6LegStrike
var execution: D5Execution
var pulling: D5Pulling

## Executions since the last Level 2 (or the fight's start).
var executions := 0
## The finisher running now ("" = none), its victim, its clock.
var running := ""
var victim: D4Driver = null
var last_finisher := ""
## Draft 17: the finisher to play next, "" = random (the tutorial sets it).
var next_finisher := ""
var _finisher_bag := D17FinisherBag.new()  # Draft 17: a new order every playthrough
## For tests: every finisher played, in order; Level 1 hand-overs.
var played: Array = []
var level1_kicks := 0
var _t := 0.0
var _key_done := false
var _fall_done := false
var _hold_countdown := false
var _was_ready := false
## Draft 42 ([d42_combo] taunt_at, finisher_at): a long combo earns the power-up taunt and the FINISHER too, not only two executions.
var by_combo := true          # false in the tutorial
var combo_due := false        # the FINISHER is earned by hits; it stays until it is used
var combo_from := 0           # the combo when the last one was spent: the next is counted from here
var _taunt_given := false
var _badge: Control
var _count_label: Label
var _flash: ColorRect
var _pieces: Array = []
## The flying head pieces (Power Punch), and the slow-mo factor now (1 = none).
var _chunks: Array = []
## G5: the finisher close-up camera.
var closeup: D15CloseUp
## Designer change: the FINISHER button (button mode, [power_taunt_l2]
## finisher_button = true) and, for tests, how often each way was used.
var finisher_button: D15FinisherButton
var button_finishers := 0
## Designer change: the power-up (l2_power_up) before a FINISHER-button
## finisher: "powerup" while it plays, else "". The pulse rings fired so far.
var stage := ""
var _pulses_done := 0
var _via_button := false
var _powerup_light: OmniLight3D
var _bolt_done := false
var pulses: Array = []  # (tests: the pulse rings made)
var _slow := 1.0


static func wanted() -> bool:
	return Config.has_value("power_taunt_l2", "enabled") and bool(Config.value("power_taunt_l2", "enabled"))


func _f(key: String) -> float:
	return float(Config.value("power_taunt_l2", key))


func _b(key: String) -> bool:
	return bool(Config.value("power_taunt_l2", key))


func _s(key: String) -> String:
	return str(Config.value("power_taunt_l2", key))


func watch(s: Node) -> void:
	session = s
	process_physics_priority = 10  # after the drivers (the victim's full speed)
	fight = s.fight
	taunt = s.taunt
	leg_strike = s.leg_strike
	execution = s.execution
	pulling = s.pulling
	# Take the hand-over from Level 1 (it is called from here when due).
	if taunt.power_strike.is_connected(leg_strike.start):
		taunt.power_strike.disconnect(leg_strike.start)
	taunt.power_strike.connect(_on_power_strike)
	execution.executed.connect(func(_d: Node3D) -> void: executions += 1)
	D15FinisherAnim.install(fight.player.rig)
	_build_hud()
	_build_flash()
	closeup = D15CloseUp.new()
	closeup.name = "CloseUp"
	add_child(closeup)
	D42Smooth.warm(self, _effects())
	if D27Traffic.on() and D42Smooth.on("warm"):
		_a_car().free()
	if button_mode():
		_build_finisher_button()
	if s.get("hud") and s.hud.get("_meter"):      # Draft 42
		s.hud._meter.power = self


## Draft 42: hits in a row since the last power move; what they have earned is ready at once (no waiting for the taunt) and is kept when the
## combo breaks. The power-up taunt comes first, then the FINISHER, whether the taunt was used or not; the finisher spends both and the count
## begins anew.
func _earn_by_combo() -> void:
	if not by_combo or not D42Combo.on() or not _b("unlocked") or running != "" or fight.over:
		return
	var now := fight.player.combo
	if now < combo_from:
		combo_from = 0
	if taunt.phase != D5Taunt.Phase.READY:
		return
	var hits := now - combo_from
	if hits >= int(D42Combo.f("taunt_at")) and not _taunt_given:
		_taunt_given = true
		taunt.cooldown_left = 0.0
		if not taunt.charged:
			taunt.charged = true
			taunt.charged_up.emit()
	if hits >= int(D42Combo.f("finisher_at")) and not combo_due:
		combo_due = true      # (does not depend on the taunt: using that costs nothing here)


func _spend_combo() -> void:
	combo_due = false
	_taunt_given = false
	combo_from = fight.player.combo


## Level 2 comes with the next power-up taunt.
func ready_now() -> bool:
	if not _b("unlocked"):
		return false
	return combo_due or _b("force_level2") or executions >= int(_f("level2_executions_needed"))


func _physics_process(delta: float) -> void:
	if fight == null:
		return
	_move_chunks(delta)
	_move_thrown(delta)
	_move_cars(delta)
	_advance_slowed(delta)
	_step_pulse_waves(delta)
	_earn_by_combo()
	if _b("force_level2") and taunt.ready_now() and not taunt.charged and running == "":
		taunt.charged = true  # (tests: every taunt is a power-up)
	# Button mode: Level 2 due and the taunt ready: the Taunt button is charged
	# (its power-up kick is there) and the FINISHER button shows.
	if button_mode() and ready_now() and not combo_due and taunt.ready_now() and not taunt.charged and running == "":
		taunt.charged = true
		taunt.charged_up.emit()
	var r := ready_now()
	if r and not _was_ready:
		AudioCues.play("l2_ready")
	_was_ready = r
	_update_hud()
	if _hold_countdown:
		fight.countdown_hold = true
	if running == "":
		return
	_t += delta
	if is_instance_valid(victim) and not victim.out:
		# The victim moves at full speed whatever slow-mo the others are in
		# (this node runs after the drivers: process_physics_priority).
		victim.slow = 1.0
		victim.rig.anim.speed_scale = victim._anim_speed
	if stage == "powerup":
		_step_powerup(delta)
	else:
		call("_step_" + running, delta)
	if fight.player.state != D4Player.State.EXECUTE and _key_done:
		_end()


# --- The hand-over and the pick ---------------------------------------------------

func _on_power_strike() -> void:
	if button_mode():
		# The Taunt button gives the power-up kick (Level 1) only; it spends
		# the charge, Level 2 count included (kick_keeps_count = false).
		if not _b("kick_keeps_count"):
			executions = 0      # (the hits go on counting to the FINISHER: [d42_combo] finisher_at)
		level1_kicks += 1
		leg_strike.start()
		return
	if ready_now() and running == "":
		var d := pick_target()
		if d:
			var name_ := pick_finisher()
			if name_ != "":
				_start(name_, d)
				return
		print("[D15PowerL2] Level 2 due but no target/finisher: the charge is kept, Level 1 kicks (d15_power_l2.gd _on_power_strike)")
	level1_kicks += 1
	leg_strike.start()


## The nearest hostile enemy standing (driver or hostile NPC; never an ally
## or a bystander, who are not in fight.drivers); one lying down only if
## nobody stands.
func pick_target() -> D4Driver:
	var p := fight.player
	# The red-glow target locked at the press (D7Taunt.power_target) first.
	var locked: Variant = taunt.get("power_target")
	if locked is D4Driver and is_instance_valid(locked) and fight.drivers.has(locked) \
			and not locked.out and locked.state != D4Driver.State.DOWN:
		return locked
	var best: D4Driver = null
	var best_d := INF
	for pass_ in 2:
		for d in fight.drivers:
			if not (d is D4Driver) or not is_instance_valid(d) or d.out or d.get("fleeing"):
				continue
			if pass_ == 0 and d.state == D4Driver.State.DOWN:
				continue
			var dist := D4Player.flat_distance(d.global_position, p.global_position)
			if dist < best_d:
				best_d = dist
				best = d
		if best:
			return best
	return null


## The built finishers (those with a _fin_<name> function).
func available() -> Array:
	var out: Array = []
	if _on_boss():
		return ["power_punch"]  # Draft 20 step 6: he loses a third of his health, nothing else
	if _armed():
		return ["weapon"]  # Draft 20: thrown (D20Finish)
	for n: String in (Config.value("power_taunt_l2", "finishers") if GoreSettings.gore() else Config.value("d18_age", "gore_off_finishers")):
		if has_method("_fin_" + n):
			out.append(n)
	return out


## Random, never the same one twice in a row; or force_finisher.
func pick_finisher() -> String:
	var list := available()
	if next_finisher != "" and list.has(next_finisher):
		return next_finisher  # (the tutorial shows them in turn)
	var forced := _s("force_finisher")
	if forced != "" and list.has(forced):
		return forced
	if list.is_empty():
		return ""
	if D17FinisherBag.on():
		return _finisher_bag.next(list)
	if list.size() > 1 and list.has(last_finisher):
		list.erase(last_finisher)
	return list.pick_random()


## Draft 20 step 6: the mini boss is the only one left.
func _on_boss() -> bool:
	return fight.drivers.any(func(d: Variant) -> bool: return is_instance_valid(d) and d is D20Boss and not d.out)


# --- Running a finisher -----------------------------------------------------------

func _start(name_: String, d: D4Driver) -> void:
	var p := fight.player
	if p.state != D4Player.State.FREE or fight.over:
		return
	running = name_
	victim = d
	if d is D20Boss and p.weapon and p.weapon.stick:
		p.weapon.stick.stow_in = _s("punch_clip")  # (what he holds hangs on his back meanwhile)
	stage = ""
	last_finisher = name_
	played.append(name_)
	executions = 0  # the Level 2 charge is used up
	_spend_combo()
	_t = 0.0
	_key_done = false
	_fall_done = false
	_arm_pieces.clear()
	_arm_targets.clear()
	_arm_next = 0
	_turn = {}
	_hold_countdown = true
	fight.countdown_hold = true
	fight.taunt_held.erase(d)  # (the taunt's hold would keep him slow: he moves at full speed)
	d.slow = 1.0  # (frozen at the taunt's slow speed while he is stunned)
	d.rig.anim.speed_scale = 1.0
	pulling.hold[d] = true
	if "calling_backup" in d and d.calling_backup:
		d._end_backup_call(false)
	d.stun(true)
	if d.mind == D4Driver.Mind.ATTACKING:
		d._set_mind(D4Driver.Mind.RETREATING)
	if _b("shock"):
		execution._shock()
		execution.shocked.erase(d)
		execution.scared.erase(d)
	_bolt_done = false
	if _via_button and _b("powerup_enabled") and p.rig.length_of(_s("powerup_clip")) > 0.0:
		_begin_powerup(d)
		return
	call("_fin_" + name_, d)
	print("[D15PowerL2] Level 2: %s on %s (d15_power_l2.gd _start; [power_taunt_l2])" % [name_, d.name])
	started.emit(name_, d)


## Player 1 plays `clip` and glides to `stand` metres in front of the victim,
## both facing each other.
func _approach(d: D4Driver, clip: String, stand: float) -> void:
	var p := fight.player
	p.start_execute(clip)
	var to := d.global_position - p.global_position
	to.y = 0.0
	if to.length() < 0.05:
		to = -p.global_transform.basis.z
	p._face(to)
	d._face(-to)
	var at: Vector3 = d.global_position - to.normalized() * stand
	at.y = p.global_position.y
	p._tween = p.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	p._tween.tween_property(p, "global_position", at, _f("glide_time")) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The victim dies: out for the rest of the fight (the last driver's end
## follows as for a finisher), no execution window, +heal, +personality.
func _kill(d: D4Driver, clip := "knockdown") -> void:
	if not is_instance_valid(d) or d.out:
		return
	var p := fight.player
	if d.is_npc:
		d.put_out(clip)
	else:
		d.strikes_taken += 1
		d.put_out(clip)
		fight.finisher_landed.emit(d)
		# (no execution window: he is already dead)
		execution.finished.erase(d)
		pulling.timed.erase(d)
		p.stats.finishers += 1
	var heal := _f("heal")
	p.stats.healed += minf(heal, p.max_health - p.health)
	p.set_health(minf(p.health + heal, p.max_health))
	var pers := get_node_or_null("/root/Personality")
	if pers and pers.has_method("_move_to"):
		pers._move_to(mini(int(pers.value) + int(_f("personality")), 99), "power-up level 2")
	killed.emit(running, d)


func _end() -> void:
	var name_ := running
	stage = ""
	_light(false)
	_others_slow(false)
	running = ""
	if fight.player.weapon and fight.player.weapon.stick:
		fight.player.weapon.stick.stow_in = D7TauntAnim.NAME
	_hold_countdown = false
	fight.countdown_hold = false
	if is_instance_valid(victim):
		pulling.hold.erase(victim)
	victim = null
	if _b("shock"):
		execution._shock_left = float(Config.value("d6_execute", "shock_after"))
	ended.emit(name_)


func _gore() -> bool:
	return not victim is D20Boss and _b("gore") and GoreSettings.on("blood")  # (Draft 15: the pause menu's GORE page)


## gore = false: the cut-away (a dark silhouette flash over the screen).
func _silhouette() -> void:
	_flash.color.a = _f("silhouette_alpha")
	var t := create_tween()
	t.tween_property(_flash, "color:a", 0.0, _f("silhouette_time"))


func _shake(amount: float) -> void:
	if closeup and closeup.active:
		closeup.shake(amount)
	var cam := fight.player.view as D4Camera
	if cam:
		cam.shake(amount)


func _head(d: D4Driver) -> Vector3:
	var j: Node3D = d.rig.joints.get("head")
	return j.global_position if j else d.global_position + Vector3.UP * 1.6


# --- Finisher 1: Power Punch --------------------------------------------------------
# Lunge, wind up, one STRAIGHT punch to the head (designer change
# 2026-12-21): the head bursts on impact (_explode_head: hidden, pieces fly,
# a big blood burst), with the bone slow-mo; the body drops.

func _fin_power_punch(d: D4Driver) -> void:
	_approach(d, _s("punch_clip"), _f("punch_stand"))
	d._loop("stunned", float(Config.value("d5_taunt", "stunned_speed")))


func _step_power_punch(_delta: float) -> void:
	if not _bolt_done and _f("spell_bolt_time") > 0.0 and _t >= _f("punch_hit") - _f("spell_bolt_time"):
		_bolt_done = true
		_spell_bolt(victim)
	if _key_done or _t < _f("punch_hit"):
		return
	_key_done = true
	var d := victim
	if not is_instance_valid(d):
		return
	AudioCues.play("fin_punch_crunch")
	_shake(_f("punch_shake"))
	_bone_slowmo(d, ["head", "neck"], ["head"])
	_close(d.rig.joints.get("head"), Vector3.ZERO, d.global_position - fight.player.global_position, "close_punch")
	_shockwave(d, _head(d))
	if _gore():
		_explode_head(d)
	else:
		_silhouette()
	_kill(d, _s("punch_death_clip"))
	_death_slide(d)


## Designer change (2026-12-21): the head bursts on impact: it is hidden,
## head_chunks pieces (skin, hair, red) fly out and land, a big blood burst.
func _explode_head(d: D4Driver) -> void:
	AudioCues.gore()
	var j: Node3D = d.rig.joints.get("head")
	var at := _head(d) + Vector3.UP * 0.12
	if j:
		j.visible = false
	D20Cut.gone(d.rig, "Head")  # Draft 27: a real body is one skin
	# Blood red pieces (designer change: not the head's own skin and hair,
	# whose black hair and a too-dark red read as black in the rain), with a
	# faint glow so they stay red in shade.
	var red := StandardMaterial3D.new()
	red.albedo_color = Config.value("power_taunt_l2", "head_chunk_color")
	red.roughness = 0.35
	red.emission_enabled = true
	red.emission = red.albedo_color
	red.emission_energy_multiplier = _f("head_chunk_glow")
	var mats: Array = [red]
	execution._blood(at, _f("head_blood_pool"), _drops("head_blood_drops"))
	var away := d.global_position - fight.player.global_position
	away.y = 0.0
	away = away.normalized()
	var ground := d.global_position.y + 0.03
	for i in (int(_f("head_chunks")) if GoreSettings.on("head_pieces") else 0):
		var c := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(randf_range(0.04, 0.09), randf_range(0.03, 0.07), randf_range(0.04, 0.09))
		c.mesh = box
		c.material_override = mats[i % mats.size()]
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_tree().current_scene.add_child(c)
		c.global_position = at + Vector3(randf_range(-0.06, 0.06), randf_range(-0.04, 0.06), randf_range(-0.06, 0.06))
		# Mostly away from the punch, spread out and up.
		var dir := (away * 1.2 + Vector3(randf_range(-1, 1), randf_range(0.2, 1.3), randf_range(-1, 1))).normalized()
		_chunks.append({"node": c, "v": dir * _f("chunk_speed") * randf_range(0.6, 1.2), "spin": Vector3(randf(), randf(), randf()) * 12.0, "ground": ground, "life": _f("chunk_life")})


## The head pieces fly (game time: they slow with the slow-mo), land, stay a
## while, then go.
func _move_chunks(delta: float) -> void:
	for i in range(_chunks.size() - 1, -1, -1):
		var ch: Dictionary = _chunks[i]
		var c: MeshInstance3D = ch.node
		if not is_instance_valid(c):
			_chunks.remove_at(i)
			continue
		ch.life -= delta
		if ch.life <= 0.0:
			c.queue_free()
			_chunks.remove_at(i)
			continue
		if c.global_position.y > ch.ground or (ch.v as Vector3).y > 0.0:
			ch.v += Vector3.DOWN * 9.8 * delta
			c.global_position += (ch.v as Vector3) * delta
			c.rotation += (ch.spin as Vector3) * delta
			if c.global_position.y < ch.ground:
				c.global_position.y = ch.ground
				ch.v = Vector3.ZERO


# --- The bone slow-mo (G5 + G6, on every finisher) ------------------------------------
# At the key moment the game slows to slowmo_scale for slowmo_time real
# seconds, then eases back; with cinematic "high" the victim also turns
# X-ray for xray_time: see-through dark body, white bones, the broken ones
# (`broken`: joint names) red. The speed is a factor on top of whatever the
# game speed is (like D7CounterSlow), so nothing else's slow-mo is undone.

func _bone_slowmo(d: D4Driver, broken: Array, cracks: Array = [], xray_time := -1.0) -> void:
	var mode := cinematic()
	if mode == "off":
		return
	AudioCues.play("fin_slowmo_in")
	_set_slow(_f("slowmo_scale"))
	D17SlowSound.tune(["fin_slowmo_in"], _f("slowmo_scale"))
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_interval(_f("slowmo_time"))
	t.tween_callback(func() -> void:
		AudioCues.play("fin_slowmo_out")
		D17SlowSound.tune(["fin_slowmo_out"], _f("slowmo_scale")))
	t.tween_method(_set_slow, _f("slowmo_scale"), 1.0, _f("slowmo_ease"))
	if mode == "high":
		if GoreSettings.on("xray"):
			_xray(d, broken, xray_time)
		if GoreSettings.on("cracks"):
			for jn: String in cracks:
				_crack(d, jn)


## The slow-mo factor now (1 = none), kept by D17GameSpeed ("level2").
func _set_slow(factor: float) -> void:
	_slow = factor
	if factor >= 0.999:
		D17GameSpeed.clear("level2")
	else:
		D17GameSpeed.slow("level2", factor)


## Draft 42: the see-through body, a bone, a broken bone: made once and kept (new ones each time were part of the lag of a finisher).
static var _xray_mats: Array = []
static var _bone_box: BoxMesh


static func _xray_stuff() -> Array:
	if _xray_mats.is_empty():
		for k: String in ["xray_body", "xray_bone", "xray_break"]:
			var m := StandardMaterial3D.new()
			m.albedo_color = Config.value("power_taunt_l2", k)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			if k == "xray_body":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			else:
				m.no_depth_test = true
				m.render_priority = 2
			_xray_mats.append(m)
		_bone_box = BoxMesh.new()
	return _xray_mats


func _xray(d: D4Driver, broken: Array, time := -1.0) -> void:
	var stuff := _xray_stuff()
	var body: StandardMaterial3D = stuff[0]
	var bone: StandardMaterial3D = stuff[1]
	var red: StandardMaterial3D = stuff[2]
	var saved := {}
	var bones: Array = []
	var broken_nodes: Array = []
	for jn: String in broken:
		if d.rig.joints.has(jn):
			broken_nodes.append(d.rig.joints[jn])
	for m: MeshInstance3D in d.rig._pieces:
		if not is_instance_valid(m):
			continue
		saved[m] = m.material_override
		m.material_override = body
		# A bone inside each body piece: thin along its long side.
		var size := m.get_aabb().size
		var long := 0 if size.x >= size.y and size.x >= size.z else (1 if size.y >= size.z else 2)
		var bs := size * 0.22
		bs[long] = size[long] * 0.85
		var b := MeshInstance3D.new()
		b.mesh = _bone_box
		b.scale = bs.max(Vector3.ONE * 0.001)
		b.position = m.get_aabb().get_center()
		b.material_override = red if broken_nodes.has(m.get_parent()) else bone
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(b)
		bones.append(b)
	var cloth := D19Clothes.of(d.rig)  # Draft 19: his clothes are see-through as well
	if cloth:
		for part in cloth.skins():
			part.material_override = body
		if cloth.towel:
			cloth.towel.visible = false
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_interval(_f("xray_time") if time < 0.0 else time)
	t.tween_callback(func() -> void:
		for m: MeshInstance3D in saved:
			if is_instance_valid(m):
				m.material_override = saved[m]
		if is_instance_valid(cloth):
			for part in cloth.skins():
				part.material_override = null
			if cloth.towel:
				cloth.towel.visible = true
		for b: MeshInstance3D in bones:
			if is_instance_valid(b):
				b.queue_free())


# --- Finisher 2: Break Hands --------------------------------------------------------
# Lunge, grab both wrists, a struggle, pull apart: both forearms come away at
# the elbows (the victim's forearm and fist pieces are hidden; copies stay in
# Player 1's hands, then drop), blood at each elbow; he sinks to his knees
# and falls.

func _fin_break_hands(d: D4Driver) -> void:
	_approach(d, _s("hands_clip"), _f("hands_stand"))
	d._play(_s("hands_victim_clip"), 1.0, 0.0)
	AudioCues.play("fin_grab")


func _step_break_hands(_delta: float) -> void:
	var d := victim
	if not is_instance_valid(d):
		_key_done = true
		return
	if not _key_done and _t >= _f("hands_pull"):
		_key_done = true
		AudioCues.play("fin_arm_snap")
		AudioCues.play("fin_arm_tear")
		_shake(_f("hands_shake"))
		AudioCues.play("fin_joint_crack")
		_bone_slowmo(d, ["l_elbow", "r_elbow"], ["l_elbow", "r_elbow"])
		_close(d, Vector3.UP * 1.2, d.global_position - fight.player.global_position, "close_hands")
		_shockwave(d, (d.rig.joints["l_elbow"].global_position + d.rig.joints["r_elbow"].global_position) / 2.0)
		if _gore():
			_tear_arms(d)
		else:
			_silhouette()
	_step_arm_throws()
	if _key_done and not _fall_done and _t >= _f("hands_fall"):
		_fall_done = true
		_kill(d, "knockdown")


func _tear_arms(d: D4Driver) -> void:
	AudioCues.gore()
	var hands := fight.player.rig.joints
	for lr in ["l_", "r_"]:
		var elbow: Node3D = d.rig.joints.get(lr + "elbow")
		if elbow:
			execution._blood(elbow.global_position, _f("hands_blood_pool"), _drops("hands_blood_drops"))
		# His right arm ends in Player 1's left hand (they face each other).
		var holder: Node3D = hands.get(("r_" if lr == "l_" else "l_") + "wrist")
		if D19Clothes.of(d.rig) is D25Hero:  # Draft 27: a real body: the forearm of its one skin
			var real := D20Cut.sever(d.rig, "LeftForeArm" if lr == "l_" else "RightForeArm", get_tree().current_scene)
			if holder:
				real.reparent(holder, true)
			_pieces.append(real)
			continue
		var piece := Node3D.new()
		piece.name = "TornForearm_" + lr
		get_tree().current_scene.add_child(piece)
		for j in [lr + "elbow", lr + "wrist"]:
			var joint: Node3D = d.rig.joints.get(j)
			if joint == null:
				continue
			for m in joint.get_children():
				if m is MeshInstance3D:
					var copy := (m as MeshInstance3D).duplicate() as MeshInstance3D
					piece.add_child(copy)
					copy.global_transform = (m as MeshInstance3D).global_transform
			joint.visible = false
		if holder:
			piece.reparent(holder, true)
		_pieces.append(piece)


# --- HUD: the taunt button's badge and the execution count ---------------------------

func _build_hud() -> void:
	var b: Control = session.get("taunt_button")
	if b == null:
		return
	_badge = Badge.new()
	_badge.name = "Level2Badge"
	_badge.color = Config.value("power_taunt_l2", "badge_color")
	_badge.speed = _f("ring_pulse")
	_badge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(_badge)
	_count_label = Label.new()
	_count_label.name = "Level2Count"
	_count_label.add_theme_font_size_override("font_size", 20)
	_count_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_count_label.add_theme_constant_override("outline_size", 6)
	_count_label.position = Vector2(-62, b.size.y * 0.5 - 14)
	_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(_count_label)


func _update_hud() -> void:
	if _badge == null:
		return
	var r := ready_now()
	_badge.on = r and _b("unlocked") and not button_mode()  # (button mode: the FINISHER button shows it)
	# (button mode: the count stays until the FINISHER button shows, so 2/2
	# is seen while the taunt still recharges)
	_count_label.visible = _b("unlocked") and not (by_combo and D42Combo.on()) and (not finisher_shown() if button_mode() else not r)
	_count_label.text = "%d/%d" % [mini(executions, int(_f("level2_executions_needed"))), int(_f("level2_executions_needed"))]


func _build_flash() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 80
	add_child(layer)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.02, 0.0, 0.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)


## The red ring and "II" on the taunt button when Level 2 is ready.
class Badge extends Control:
	var on := false
	var color := Color.RED
	var speed := 5.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if not on:
			return
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		var pulse := 0.5 + 0.5 * sin(_t * speed)
		var col := color
		col.a = 0.5 + 0.5 * pulse
		draw_arc(c, r + 5.0 + 4.0 * pulse, 0.0, TAU, 48, col, 6.0, true)
		col.a *= 0.4
		draw_arc(c, r + 14.0 + 6.0 * pulse, 0.0, TAU, 48, col, 4.0, true)
		var at := Vector2(size.x - 8.0, 8.0)
		draw_circle(at, 16.0, color)
		draw_string(ThemeDB.fallback_font, at + Vector2(-9, 7), "II", HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color.WHITE)


## Leaving the scene in the middle of a slow-mo: the game speed goes back.
func _exit_tree() -> void:
	if is_instance_valid(_car_kept):      # Draft 42
		_car_kept.free()
	if closeup:
		closeup.stop()
	if not _slowed.is_empty() and fight:
		_others_slow(false)
	if _slow != 1.0 and _slow > 0.0:
		D17GameSpeed.clear("level2")
		_slow = 1.0


## Designer change (2026-12-21): a shockwave on the hit: an air ring from `at`
## facing the line of the hit (Player 1 to the victim), and a ring along the
## ground at the victim's feet; both grow and fade in game time.
func _shockwave(d: D4Driver, at: Vector3) -> void:
	if not (_b("shockwave") and GoreSettings.on("shockwave")):
		return
	var line := d.global_position - fight.player.global_position
	line.y = 0.0
	line = line.normalized() if line.length() > 0.01 else Vector3.FORWARD
	# The air ring stands across the line of the hit (its hole along the line).
	_ring(at, Basis(Quaternion(Vector3.UP, line)), _f("shock_radius"))
	var feet := d.global_position + Vector3.UP * 0.05
	_ring(feet, Basis.IDENTITY, _f("shock_ground_radius"))


func _ring(at: Vector3, basis: Basis, radius: float, blur := -1.0, time_ := -1.0, tint: Variant = null) -> void:
	# Designer change (2026-12-21): a BLUR ring (shaders/d15_shockwave.gdshader).
	var mat := ShaderMaterial.new()
	mat.shader = SHOCK_SHADER
	mat.set_shader_parameter("tint", Config.value("power_taunt_l2", "shock_color") if tint == null else tint)
	mat.set_shader_parameter("blur", _f("shock_blur") if blur < 0.0 else blur)
	mat.set_shader_parameter("bend", _f("shock_bend"))
	mat.set_shader_parameter("fade", 1.0)
	var torus := TorusMesh.new()
	var th := _f("shock_thickness")
	torus.inner_radius = 1.0 - th
	torus.outer_radius = 1.0 + th
	torus.rings = 32
	torus.ring_segments = 6
	var r := MeshInstance3D.new()
	r.mesh = torus
	r.material_override = mat
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(r)
	r.global_transform = Transform3D(basis, at)
	r.scale = Vector3.ONE * 0.15
	var time := _f("shock_time") if time_ < 0.0 else time_
	var t := r.create_tween().set_parallel(true)
	t.tween_property(r, "scale", Vector3(radius, radius * 0.6, radius), time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "shader_parameter/fade", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(r.queue_free)


# --- Break Hands: the torn arms are thrown (designer changes 2026-12-21) ---------------
# The two forearms are thrown ONE BY ONE, one at each of the two nearest
# standing enemies (drivers or hostile NPCs, not the victim) within
# hands_throw_range metres (picked when the first turn starts). Before each
# throw Player 1 turns to face that man over hands_turn_time seconds; the
# piece in his right hand goes first (clip time hands_throw_1), then the one
# in his left (hands_throw_2). Each piece flies in an arc (hands_throw_time,
# hands_throw_arc) to the man's chest; he is knocked back: pushed
# hands_hit_push metres and down for hands_hit_down seconds, then he gets up
# (no strike is counted, nobody dies). A piece with nobody to throw at just
# drops at its throw time. The pieces then lie on the ground chunk_life s.

## Pieces in flight: {node, from, who, t}.
var _thrown: Array = []
## For tests: who was hit by a thrown arm.
var arm_hits: Array = []
## The two pieces (right hand first) and their targets; how far along.
var _arm_pieces: Array = []
var _arm_targets: Array = []
var _arm_next := 0
## Player 1's turn in progress: {from, to, t, len} (directions on the ground).
var _turn := {}


func _step_arm_throws() -> void:
	if _arm_next >= 2:
		_step_turn()
		return
	if _arm_next == 0 and _arm_pieces.is_empty():
		if _pieces.is_empty():
			return  # (gore off: no pieces)
		_arm_pieces = _pieces.duplicate()
		_pieces.clear()
	var at := _f("hands_throw_1") if _arm_next == 0 else _f("hands_throw_2")
	var turn_at := at - _f("hands_turn_time")
	if _t >= turn_at and _turn.get("for", -1) != _arm_next:
		if _arm_next == 0:
			_arm_targets = _throw_targets()
		var who: Variant = _arm_targets[_arm_next] if _arm_next < _arm_targets.size() else null
		if who is D4Driver and is_instance_valid(who):
			_start_turn((who as D4Driver).global_position, _arm_next)
		else:
			_turn = {"for": _arm_next}
	_step_turn()
	if _t >= at:
		_throw_one(_arm_next)
		_arm_next += 1


func _throw_one(i: int) -> void:
	if i >= _arm_pieces.size():
		return
	var piece: Node3D = _arm_pieces[i]
	if not is_instance_valid(piece):
		return
	piece.reparent(get_tree().current_scene, true)
	var who: Variant = _arm_targets[i] if i < _arm_targets.size() else null
	if who is D4Driver and is_instance_valid(who) and not who.out:
		AudioCues.play("fin_throw_whoosh")
		_thrown.append({"node": piece, "from": piece.global_position, "who": who, "t": 0.0})
	else:
		_drop(piece)


func _start_turn(to_pos: Vector3, i: int) -> void:
	var p := fight.player
	var from := -p.global_transform.basis.z
	from.y = 0.0
	var to := to_pos - p.global_position
	to.y = 0.0
	if to.length() < 0.05:
		_turn = {"for": i}
		return
	_turn = {"for": i, "from": from.normalized(), "to": to.normalized(), "t": 0.0, "len": maxf(_f("hands_turn_time"), 0.01)}


func _step_turn() -> void:
	if not _turn.has("to"):
		return
	_turn.t += get_physics_process_delta_time()
	var k := clampf(float(_turn.t) / float(_turn.len), 0.0, 1.0)
	var dir: Vector3 = (_turn.from as Vector3).slerp(_turn.to, smoothstep(0.0, 1.0, k))
	fight.player._face(dir)
	if k >= 1.0:
		_turn.erase("to")


func _throw_targets() -> Array:
	var p := fight.player
	var list: Array = []
	for d in fight.drivers:
		if not (d is D4Driver) or not is_instance_valid(d) or d == victim or d.out or d.get("fleeing"):
			continue
		if d.state == D4Driver.State.DOWN or d.state == D4Driver.State.CALLING:
			continue
		var dist := D4Player.flat_distance(d.global_position, p.global_position)
		if dist <= _f("hands_throw_range"):
			list.append([dist, d])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array = []
	for e: Array in list.slice(0, 2):
		out.append(e[1])
	return out


func _move_thrown(delta: float) -> void:
	for i in range(_thrown.size() - 1, -1, -1):
		var e: Dictionary = _thrown[i]
		var piece: Node3D = e.node
		var who: D4Driver = e.who
		if not is_instance_valid(piece):
			_thrown.remove_at(i)
			continue
		if not is_instance_valid(who):
			_drop(piece)
			_thrown.remove_at(i)
			continue
		e.t += delta
		var k := clampf(float(e.t) / maxf(_f("hands_throw_time"), 0.01), 0.0, 1.0)
		var to := who.global_position + Vector3.UP * 1.2
		piece.global_position = (e.from as Vector3).lerp(to, k) + Vector3.UP * sin(k * PI) * _f("hands_throw_arc")
		piece.rotation += Vector3(14.0, 9.0, 0.0) * delta
		if k >= 1.0:
			_arm_hit(who)
			_drop(piece)
			_thrown.remove_at(i)


## A thrown arm hits him: knocked back and down for a moment.
func _arm_hit(who: D4Driver) -> void:
	if who.out or who.state == D4Driver.State.DOWN:
		return
	arm_hits.append(who)
	AudioCues.play("knockdown")
	var away := who.global_position - fight.player.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	who.knock_down(_f("hands_hit_down") + float(Config.value("d4_knockdown", "getup_time")))
	who._face(-away)
	who._tween = who.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	D28Solid.glide(who._tween, who, who.global_position + away * _f("hands_hit_push"), 0.3) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	who._fall_loose("knockdown", away)
	print("[D15PowerL2] Break Hands: a thrown arm knocks %s back (d15_power_l2.gd _arm_hit; [power_taunt_l2] hands_hit_*)" % who.name)


## A piece falls to the ground and lies there chunk_life seconds.
func _drop(piece: Node3D) -> void:
	var to := piece.global_position
	to.y = fight.player.global_position.y + 0.05
	var t := piece.create_tween()
	t.tween_property(piece, "global_position", to, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(_f("chunk_life"))
	t.tween_callback(piece.queue_free)


# --- Finisher 3: Throw (G4; designer change 2026-12-21: the swing) ------------------
# Lunge, grab him BY THE HAND, swing him round (Player 1 spins on the spot;
# the victim is lifted off his feet and flies round him at arm's length, his
# body stretched out flat, head in, feet out), let go towards the car lane;
# he flies in an arc and lands lying. From the grab to the landing everyone
# else is in slow motion (throw_others_speed): drivers and hostile NPCs
# through D4Fight.focus_pair (the victim is the one left at full speed),
# bystanders and allies by running their animations slowly (manual advance)
# and holding them where they stand. Player 1 and the victim stay at full
# speed. A ghost car (no collision) then comes along the lane from ahead;
# when it reaches him: the crush (bone slow-mo, shockwave, blood pool, the
# body flattened, then removed) and the kill. The car drives on through its
# waypoints and disappears. Bystanders on its path step aside.

var _throw := {}
## The ghost cars driving: {node, pts, i, dir, speed, wait}.
var _cars: Array = []
## For tests: the last car's path (world points) and who stepped aside.
var last_car_path: Array = []
var stepped_aside: Array = []
## The others slowed for the swing: [node, rig AnimationPlayer] (bystanders
## and allies); and the focus slow-mo it replaced.
var _slowed: Array = []
var _focus_before := []
var _focus_speed_before := 1.0


## Draft 20 step 4: with a stick or machete in his hand his Level 2 is the throw.
func _finish_node() -> D20Finish:
	var w: Variant = fight.player.weapon
	return w.finish if w else null


func _armed() -> bool:
	return _finish_node() != null and fight.player.weapon.armed()


func _fin_weapon(d: D4Driver) -> void:
	_finish_node().l2_begin(d, self)


func _step_weapon(delta: float) -> void:
	if not _key_done and _finish_node().l2_step(delta):
		_key_done = true


## Draft 20: on the roof there is no road: over the nearest edge with him.
func _over_edge() -> Vector3:
	var roof: Variant = session.get("roof")
	if not roof is D20Roof or _finish_node() == null:
		return Vector3.INF
	var from := fight.player.global_position + Vector3.UP
	var best := INF
	var land := Vector3.INF
	for i in 24:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
		var w: Dictionary = roof.wall_on(from, dir)
		if not w.high and float(w.far) < best:
			best = w.far
			land = fight.player.global_position + dir * (best + 0.9)
	return land


func _fin_throw(d: D4Driver) -> void:
	_approach(d, _s("throw_clip"), _f("throw_stand"))
	d._loop("stunned", float(Config.value("d5_taunt", "stunned_speed")))
	_throw = {"phase": "approach", "car": null}
	pulling.hold[d] = true  # kept: nobody drags this body


func _place_frame() -> Dictionary:
	var conf: Node = get_tree().current_scene.get("confrontation")
	var c: Vector3 = fight.player.global_position
	var fwd := Vector3.FORWARD
	var yard := false
	if conf and not session.get("roof") is D20Roof:  # (on the roof the yard is long gone)
		c = conf.fight_point()
		fwd = (conf.fight_forward() as Vector3).normalized()
		yard = conf.in_yard
	return {"c": c, "fwd": fwd, "side": fwd.cross(Vector3.UP), "yard": yard}


## The angle (about UP) of a ground direction, as D4Player._face uses it.
func _yaw(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _dir(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func _step_throw(delta: float) -> void:
	var d := victim
	if not is_instance_valid(d):
		_key_done = true
		_others_slow(false)
		return
	var p := fight.player
	match String(_throw.phase):
		"approach":
			if _t >= _f("throw_grab"):
				_throw.phase = "swing"
				AudioCues.play("fin_grab")
				var fr := _place_frame()
				var along := clampf((d.global_position - fr.c).dot(fr.fwd), -_f("throw_along_max"), _f("throw_along_max"))
				var land: Vector3 = fr.c + fr.fwd * along + fr.side * _f("car_lane")
				land.y = d.global_position.y
				var off := _over_edge()
				_throw.off = off != Vector3.INF
				if _throw.off:
					fight.player.weapon.let_fall(d)
					land = off
				_throw.land = land
				_throw.frame = fr
				_throw.centre = p.global_position
				_throw.ground = d.global_position.y
				var to_v := d.global_position - p.global_position
				to_v.y = 0.0
				var to_land := land - p.global_position
				to_land.y = 0.0
				_throw.a0 = _yaw(to_v)
				# Whole turns plus whatever brings him round to face the lane.
				var extra := wrapf(_yaw(to_land) - _yaw(to_v), 0.0, TAU)
				_throw.sweep = extra + TAU * floorf(_f("swing_turns"))
				_throw.r0 = to_v.length()
				_throw.ease = 2.0
				if _throw.off and D20Hurl.on():
					# (Draft 20) As fast as he swings him at the end, so fast he flies.
					_throw.speed = D20Hurl.launch(d.global_position.distance_to(land), _f("swing_height"))
					_throw.ease = clampf((_throw.speed as Vector2).length() * (_f("throw_release") - _f("throw_grab")) / (_f("swing_radius") * maxf(float(_throw.sweep), 1.0)), 1.4, 4.0)
				_throw.skel0 = d.rig.skeleton.transform
				d._stop_tween()
				_others_slow(true)
		"swing":
			var span := _f("throw_release") - _f("throw_grab")
			var k := clampf((_t - _f("throw_grab")) / span, 0.0, 1.0)
			# He speeds up through the swing (ease in), the body rising and
			# stretching out over the first part.
			var a: float = float(_throw.a0) + float(_throw.sweep) * pow(k, float(_throw.ease))
			var up := smoothstep(0.0, _f("swing_rise"), k)
			var dir := _dir(a)
			p._face(dir)
			var r := lerpf(float(_throw.r0), _f("swing_radius"), up)
			var pos: Vector3 = (_throw.centre as Vector3) + dir * r
			pos.y = _throw.ground
			d.global_position = pos
			d._face(-dir)  # faces Player 1: head towards him once laid out
			d.rig.position = Vector3(0, _f("swing_height") * up, 0)
			_lay(d, Basis(Vector3.RIGHT, -PI / 2.0 * up))  # head in towards Player 1's hands
			if k >= 1.0:
				_throw.phase = "flight"
				_throw.ft = 0.0
				_throw.from = d.global_position
				AudioCues.play("fin_throw_whoosh")
				if _throw.off:
					D20Blade.give_victim(d.rig)
					_kill(d, "vic/flown")
					d.set_physics_process(false)
					d._update_spark()
					d._update_icon()
					_close(d, Vector3.UP * 1.0, _throw.land - _throw.from, "close_throw")
					if _throw.has("speed"):
						_finish_node().hurl(d, (_throw.land as Vector3) - (_throw.from as Vector3), _throw.speed, _throw.skel0)
				else:
					_spawn_car(d)
		"flight":
			_throw.ft += delta
			if _throw.has("speed"):  # (Draft 20: D20Finish.hurl flies him)
				if float(_throw.ft) >= D20Hurl.f("watch"):
					_throw.phase = "off"
					_others_slow(false)
					p._execute_length = 0.0
					_key_done = true
				return
			var secs := _f("throw_flight")
			if _throw.off:
				secs = maxf(secs, (_throw.land as Vector3).distance_to(_throw.from) / float(Config.value("d20_finish", "off_speed")))
			var k := clampf(float(_throw.ft) / secs, 0.0, 1.0)
			d.global_position = (_throw.from as Vector3).lerp(_throw.land, k)
			d.rig.position = Vector3(0, lerpf(_f("swing_height"), 0.1, k) + sin(k * PI) * (1.5 if _throw.off else 0.7) + (1.1 * k if _throw.off else 0.0), 0)
			_lay(d, Basis(Vector3.FORWARD, k * PI * 0.6) * Basis(Vector3.RIGHT, -PI / 2.0))
			if k >= 1.0 and _throw.off:
				_throw.phase = "off"
				_others_slow(false)
				var way: Vector3 = (_throw.land as Vector3) - (_throw.from as Vector3)
				_finish_node().fall_off(d, way.normalized() * 5.0 + Vector3.DOWN * 1.0)
				p._execute_length = 0.0
				_key_done = true
			elif k >= 1.0:
				_throw.phase = "lying"
				# Player 1 stays safe (EXECUTE) until the crush: the clip is over
				# before the car comes.
				p._execute_length = INF
				_others_slow(false)
				d.rig.position = Vector3.ZERO
				d.rig.skeleton.transform = _throw.skel0
				d.knock_down(60.0)
				d._play("knockdown", 1.0, d.rig.length_of("knockdown"))
				AudioCues.play("knockdown")
				_shake(0.25)
		"lying":
			var car: Variant = _throw.car
			if car is Dictionary and is_instance_valid(car.node):
				var front := (d.global_position - (car.node as Node3D).global_position).dot(car.dir)
				if front <= _f("close_throw_lead") and not _throw.get("shot", false):
					_throw.shot = true
					_close(d, Vector3.UP * 0.3, car.dir, "close_throw", front / _f("car_speed"))
				if front <= 1.6:
					_crush(d)
			if _t >= _f("throw_release") + _f("throw_timeout") and not _key_done:
				_crush(d)


## Everyone but Player 1 and the victim in slow motion (on), or back (off).
func _others_slow(on: bool) -> void:
	var speed := _f("throw_others_speed")
	if on:
		if not _slowed.is_empty():
			return
		_focus_before = fight.focus_pair.duplicate()
		_focus_speed_before = fight.focus_others_speed
		fight.focus_pair = [victim]
		fight.focus_others_speed = speed
		var crowd: Variant = session.get("crowd")
		var people: Array = []
		if crowd:
			people.append_array(crowd.bystanders)
			people.append_array(crowd.get("allies") if crowd.get("allies") != null else [])
		for n in people:
			if not (n is Node3D) or not is_instance_valid(n) or fight.drivers.has(n):
				continue
			var rig: Variant = n.get("rig")
			if rig == null or not is_instance_valid(rig) or rig.get("anim") == null:
				continue
			var anim: AnimationPlayer = rig.anim
			_slowed.append([n, anim, anim.callback_mode_process, n.is_physics_processing()])
			anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			n.set_physics_process(false)
		print("[D15PowerL2] Throw: others in slow motion x%.2f (%d bystanders/allies) (d15_power_l2.gd _others_slow; [power_taunt_l2] throw_others_speed)" % [speed, _slowed.size()])
	else:
		if _slowed.is_empty() and fight.focus_pair != [victim]:
			return
		if fight.focus_pair.size() == 1 and fight.focus_pair[0] == victim:
			fight.focus_pair = _focus_before
			fight.focus_others_speed = _focus_speed_before
		for e: Array in _slowed:
			if is_instance_valid(e[0]):
				(e[0] as Node).set_physics_process(e[3])
			if is_instance_valid(e[1]):
				(e[1] as AnimationPlayer).callback_mode_process = e[2]
		_slowed.clear()


## The slowed bystanders' and allies' animations move on at the slow speed.
func _advance_slowed(delta: float) -> void:
	var speed := _f("throw_others_speed")
	for e: Array in _slowed:
		if is_instance_valid(e[1]):
			(e[1] as AnimationPlayer).advance(delta * speed)


func _crush(d: D4Driver) -> void:
	_throw.phase = "crushed"
	var p := fight.player
	if p.state == D4Player.State.EXECUTE:
		p._execute_length = p.state_time + _f("throw_free_after")
	_key_done = true
	AudioCues.play("fin_crush")
	AudioCues.gore()
	AudioCues.play("fin_bone_crack")
	_shake(_f("crush_shake"))
	_bone_slowmo(d, ["chest", "spine", "hips", "head", "neck"])
	_shockwave(d, d.global_position + Vector3.UP * 0.3)
	if _gore():
		execution._blood(d.global_position + Vector3.UP * 0.15, _f("crush_blood_pool"), _drops("crush_blood_drops"))
		d.rig.scale = Vector3(1.15, _f("crush_flat"), 1.15)
	else:
		_silhouette()
	_kill(d, "knockdown")
	get_tree().create_timer(_f("crush_hide_after"), false).timeout.connect(func() -> void:
		if is_instance_valid(d):
			d.visible = false)


## Draft 42: the car is built once, when the fight begins (building it in the middle of the throw was a hitch of 40 ms); each throw gets a copy.
static var _car_kept: MeshInstance3D


static func _a_car() -> MeshInstance3D:
	if not is_instance_valid(_car_kept):
		_car_kept = D27Traffic.make("sedan", Config.value("power_taunt_l2", "car_color"))
	return _car_kept.duplicate()


## The ghost car: built from the traffic car's shapes, no collision.
func _spawn_car(d: D4Driver) -> void:
	var fr: Dictionary = _throw.frame
	var along: Array = Config.value("power_taunt_l2", "car_path_yard" if fr.yard else "car_path_road")
	var pts: Array = []
	for a in along:
		var pt: Vector3 = fr.c + fr.fwd * float(a) + fr.side * _f("car_lane")
		pt.y = (fr.c as Vector3).y
		pts.append(pt)
	last_car_path = pts
	var node := Node3D.new()
	node.name = "GhostCar"
	var mesh: MeshInstance3D
	if D27Traffic.on():  # Draft 27
		mesh = _a_car()
	else:
		mesh = MeshInstance3D.new()
		mesh.mesh = VehicleShapes.to_mesh(VehicleShapes.car(Config.value("power_taunt_l2", "car_color")))
	node.add_child(mesh)
	get_tree().current_scene.add_child(node)
	node.global_position = pts[0]
	var dir: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
	node.look_at(node.global_position + dir, Vector3.UP)  # (its front is -Z)
	var car := {"node": node, "pts": pts, "i": 1, "dir": dir, "speed": _f("car_speed"), "wait": 0.0}
	_cars.append(car)
	_throw.car = car
	AudioCues.play("fin_car_horn")
	AudioCues.play("fin_car_pass")
	_clear_path(pts, d)


## Bystanders within car_clear m of the path step aside.
func _clear_path(pts: Array, d: D4Driver) -> void:
	var crowd: Variant = session.get("crowd")
	if crowd == null:
		return
	var clear := _f("car_clear")
	for b in crowd.bystanders:
		if not (b is Node3D) or not is_instance_valid(b) or b == d:
			continue
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var e: Vector3 = pts[i + 1]
			var ab := e - a
			ab.y = 0.0
			var u := clampf((b.global_position - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var near := a + ab * u
			var off: Vector3 = b.global_position - near
			off.y = 0.0
			if off.length() < clear:
				var out := off.normalized() if off.length() > 0.05 else ab.normalized().cross(Vector3.UP)
				var to: Vector3 = near + out * (clear + 1.0)
				to.y = b.global_position.y
				var t := (b as Node3D).create_tween()
				t.tween_property(b, "global_position", to, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				stepped_aside.append(b)
				break


func _move_cars(delta: float) -> void:
	for k in range(_cars.size() - 1, -1, -1):
		var car: Dictionary = _cars[k]
		var node: Node3D = car.node
		if not is_instance_valid(node):
			_cars.remove_at(k)
			continue
		if car.wait > 0.0:
			car.wait -= delta
			continue
		var target: Vector3 = car.pts[car.i]
		var to := target - node.global_position
		var step := float(car.speed) * delta
		if to.length() <= step:
			node.global_position = target
			car.i += 1
			if car.i >= (car.pts as Array).size():
				node.queue_free()
				_cars.remove_at(k)
				continue
			# A turn back (the yard): it stops a moment, then reverses out.
			var nxt: Vector3 = car.pts[car.i]
			car.dir = (nxt - target).normalized()
			car.wait = _f("car_wait")
			car.speed = _f("car_reverse_speed")
			AudioCues.play("fin_car_horn")
		else:
			node.global_position += to.normalized() * step


## The swung body laid out: the skeleton (inside the rig) turned by `turn`
## (in the driver's own frame, about his feet) from where it was at the grab.
## The skeleton, not the whole rig, so the rig's ground fix (D4Rig._process
## lifting its posture "up") keeps measuring along the real up.
func _lay(d: D4Driver, turn: Basis) -> void:
	d.rig.skeleton.transform = Transform3D(turn, Vector3.ZERO) * (_throw.skel0 as Transform3D)


# --- G5: the close-up and the cinematic level -----------------------------------------

## "high" (close-up + slow-mo + X-ray), "low" (close-up + slow-mo) or "off".
## A phone (Android/iOS export) uses cinematic_phone.
func cinematic() -> String:
	if OS.has_feature("mobile"):
		return _s("cinematic_phone")
	return _s("cinematic")


## The close-up on `target` (+ `offset`) from the side of `line`, with the
## [power_taunt_l2] <key> = [distance, height] shot; it holds through the
## bone slow-mo (+ `lead` real seconds before the key moment).
func _close(target: Variant, offset: Vector3, line: Vector3, key: String, lead := 0.0) -> void:
	if cinematic() == "off" or not _b("close_enabled") or closeup == null:
		return
	if not (target is Node3D) or not is_instance_valid(target):
		return
	var shot: Array = Config.value("power_taunt_l2", key)
	var hold := lead + _f("slowmo_time") + _f("slowmo_ease") + _f("close_hold_extra")
	var people: Array = [fight.player]
	people.append_array(fight.drivers)
	var crowd: Variant = session.get("crowd")
	if crowd:
		people.append_array(crowd.bystanders)
		if crowd.get("allies") != null:
			people.append_array(crowd.allies)
	closeup.people = people
	if not closeup.shoot(target, offset, line, float(shot[0]), float(shot[1]), hold):
		print("[D15PowerL2] close-up %s: no clear place, the fight camera stays (d15_closeup.gd _clear_place; [power_taunt_l2] close_angles)" % key)


# --- The FINISHER button (designer change) -----------------------------------------
# finisher_button = true: Level 2 has its own button. The charge-up shows on
# the Taunt button only (the 0/2, 1/2 count; at 2/2 the Taunt button is
# charged). Then the fiery green FINISHER button appears beside it:
#  - FINISHER (or V): the Level 2 finisher at once; it spends everything
#    (the taunt's charge, its cooldown starts, the count back to 0/2);
#  - TAUNT instead: the power-up taunt with its kick (Level 1), which spends
#    the charge too; the next taunt is a normal one until it recharges.
# finisher_button = false: Level 2 comes with the power-up taunt as before.

func button_mode() -> bool:
	return _b("finisher_button")


## The FINISHER button is on screen (Level 2 charged).
func finisher_shown() -> bool:
	if not button_mode() or not _b("unlocked") or fight == null or fight.over:
		return false
	return running != "" or combo_due or (ready_now() and taunt.ready_now() and taunt.charged)


## It can be pressed now (else it shows greyed).
func finisher_ready() -> bool:
	if not finisher_shown() or running != "":
		return false
	return fight.player.state == D4Player.State.FREE and not fight.finisher_running


## The FINISHER button or the finisher key. Returns true if a finisher starts.
func press_finisher() -> bool:
	if not finisher_ready():
		return false
	var d: D4Driver = null
	var g: Variant = session.get("glow")
	if g and g.get("target") is D4Driver:
		var t: D4Driver = g.target
		if is_instance_valid(t) and fight.drivers.has(t) and not t.out and t.state != D4Driver.State.DOWN:
			d = t  # the red-glow target (who he would hit next)
	if d == null:
		d = pick_target()
	var name_ := pick_finisher()
	if d == null or name_ == "":
		print("[D15PowerL2] FINISHER pressed but no target/finisher (d15_power_l2.gd press_finisher)")
		return false
	_via_button = true
	_start(name_, d)
	_via_button = false
	if running == "":
		return false
	# Spends the taunt: its charge goes and it recharges from the start.
	taunt.charged = false
	taunt.cooldown_left = taunt.cooldown()
	button_finishers += 1
	print("[D15PowerL2] FINISHER button: %s on %s; the taunt is spent (d15_power_l2.gd press_finisher; [power_taunt_l2] finisher_button)" % [name_, d.name])
	return true


func _build_finisher_button() -> void:
	add_key()
	var hud: Variant = session.get("hud")
	if hud == null or hud.get("_root") == null:
		return
	finisher_button = D15FinisherButton.new()
	finisher_button.name = "FinisherButton"
	finisher_button.watch(self)
	(hud._root as Control).add_child(finisher_button)


func _unhandled_input(event: InputEvent) -> void:
	if button_mode() and event.is_action_pressed("finisher", false, true):
		press_finisher()
		get_viewport().set_input_as_handled()


## The finisher key (finisher_key, V) as the input action "finisher", so the
## tutorial and the Combat Guide can name it (TutorialUI.label_for).
static func add_key() -> void:
	if InputMap.has_action("finisher"):
		return
	InputMap.add_action("finisher")
	var k := InputEventKey.new()
	k.physical_keycode = OS.find_keycode_from_string(str(Config.value("power_taunt_l2", "finisher_key")))
	InputMap.action_add_event("finisher", k)


# --- The power-up, the spell punch and the death fall (designer change) ------------
# A FINISHER-button finisher starts with the power-up: Player 1 plays
# powerup_clip (Mixamo "Power Up Level 2", l2_power_up) facing the victim
# and gives out pulse rings at powerup_pulses (seconds into it), each
# [time, radius]; the biggest as he pushes out. At powerup_cut the finisher
# itself starts. The Power Punch is now a spell throw (punch_clip =
# l2_spell_punch): he bursts in to punch_stand m from the victim (a short
# glide with a burst), throws at punch_hit and a green bolt meets the head
# (spell_bolt_time s of flight), which bursts; the victim falls with
# punch_death_clip (l2_punch_death), sliding back as the Mixamo move did.

## Draft 42: one material of every kind the finishers draw (D42Smooth.warm).
func _effects() -> Array:
	var shock := ShaderMaterial.new()
	shock.shader = SHOCK_SHADER
	shock.set_shader_parameter("tint", Config.value("power_taunt_l2", "shock_color"))
	shock.set_shader_parameter("blur", _f("shock_blur"))
	shock.set_shader_parameter("bend", _f("shock_bend"))
	shock.set_shader_parameter("fade", 1.0)
	var ring := StandardMaterial3D.new()      # (of a pulse)
	ring.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.albedo_color = Color(1, 1, 1, 0.3)
	ring.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.cull_mode = BaseMaterial3D.CULL_DISABLED
	return [shock, ring] + _xray_stuff()


func _begin_powerup(d: D4Driver) -> void:
	var p := fight.player
	stage = "powerup"
	_pulses_done = 0
	_pulse_hit.clear()
	p.start_execute(_s("powerup_clip"))
	p._execute_length = INF  # (held until the finisher takes over)
	var to := d.global_position - p.global_position
	to.y = 0.0
	if to.length() > 0.05:
		p._face(to)
		d._face(-to)
	d._loop("stunned", float(Config.value("d5_taunt", "stunned_speed")))
	AudioCues.play("fin_powerup")
	_light(true)
	print("[D15PowerL2] power-up %s before %s (d15_power_l2.gd _begin_powerup; [power_taunt_l2] powerup_*)" % [_s("powerup_clip"), running])


func _step_powerup(_delta: float) -> void:
	var p := fight.player
	var d := victim
	if is_instance_valid(d):
		var to := d.global_position - p.global_position
		to.y = 0.0
		if to.length() > 0.05:
			p._face(to)
	var list: Array = Config.value("power_taunt_l2", "powerup_pulses")
	while _pulses_done < list.size() and _t >= float(list[_pulses_done][0]):
		var r := float(list[_pulses_done][1])
		_pulse(p.global_position + Vector3.UP * _f("pulse_height"), r)
		_pulses_done += 1
	if _powerup_light:
		_powerup_light.light_energy = _f("powerup_light_energy") * (0.6 + 0.4 * sin(_t * 18.0))
	if _t >= _f("powerup_cut") or not is_instance_valid(d) or d.out:
		stage = ""
		_t = 0.0
		_light(false)
		p.state = D4Player.State.FREE  # (so the finisher's own clip can start this frame)
		if is_instance_valid(d) and not d.out:
			call("_fin_" + running, d)
		else:
			_key_done = true


## A pulse ring: a glowing green ring flat round `at`, growing to `radius` m
## and fading over pulse_time (game time), with a blur ring behind it.
func _pulse(at: Vector3, radius: float) -> void:
	AudioCues.play("fin_pulse")
	_pulse_waves.append({"at": at, "radius": radius, "t": 0.0})
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.92
	tor.outer_radius = 1.0
	tor.rings = 48
	tor.ring_segments = 6
	ring.mesh = tor
	var m := StandardMaterial3D.new()
	var col: Color = _pulse_color()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(ring)
	ring.global_position = at
	ring.scale = Vector3(0.3, _f("pulse_thickness"), 0.3)
	pulses.append(radius)
	var time := _f("pulse_time")
	var t := ring.create_tween().set_parallel(true)
	t.tween_property(ring, "scale", Vector3(radius, _f("pulse_thickness"), radius), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "albedo_color:a", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(ring.queue_free)
	if _b("shockwave") and GoreSettings.on("shockwave"):
		if Config.has_value("d17_pulse", "enabled") and bool(Config.value("d17_pulse", "enabled")):
			# Draft 17: every pulse carries its own blur ring, like a shockwave.
			var c := func(k: String) -> float: return float(Config.value("d17_pulse", k))
			if Config.has_value("d17_pulse", "wave") and bool(Config.value("d17_pulse", "wave")):
				_pulse_wave(at, radius * c.call("radius_scale"))
			else:
				_ring(at, Basis(), radius * c.call("radius_scale"), c.call("blur"), _f("pulse_time") * c.call("time_scale"))
			if c.call("upright") > 0.0:  # and a standing ring facing the camera
				var cam := get_viewport().get_camera_3d()
				if cam:
					var look := cam.global_position - at
					look.y = 0.0
					if look.length() > 0.1:
						_ring(at, Basis(Quaternion(Vector3.UP, look.normalized())), radius * c.call("upright"), c.call("blur"), _f("pulse_time") * c.call("time_scale"), Color(_pulse_color(), 0.35))
		elif radius >= _f("pulse_blur_from"):
			_ring(at, Basis(), radius * 0.8)


func _light(on: bool) -> void:
	if not _b("powerup_light") or (on and not GoreSettings.on("powerup_glow")):
		return
	if on and _powerup_light == null:
		_powerup_light = OmniLight3D.new()
		_powerup_light.light_color = _pulse_color()
		_powerup_light.omni_range = 4.0
		_powerup_light.shadow_enabled = false
		fight.player.add_child(_powerup_light)
		_powerup_light.position = Vector3.UP * 1.1
	elif not on and _powerup_light:
		_powerup_light.queue_free()
		_powerup_light = null


## The spell: a glowing green bolt from between Player 1's hands to the
## victim's head, arriving at punch_hit.
func _spell_bolt(d: D4Driver) -> void:
	if not is_instance_valid(d):
		return
	AudioCues.play("fin_spell_burst")
	var p := fight.player
	var from := p.global_position + Vector3.UP * 1.3 + (d.global_position - p.global_position).normalized() * 0.4
	var bolt := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = _f("spell_bolt_size")
	sph.height = _f("spell_bolt_size") * 2.0
	bolt.mesh = sph
	var m := StandardMaterial3D.new()
	m.albedo_color = Config.value("power_taunt_l2", "pulse_color")
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 3.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt.material_override = m
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = from
	var t := bolt.create_tween()
	t.tween_property(bolt, "global_position", _head(d), _f("spell_bolt_time"))
	t.tween_property(bolt, "scale", Vector3.ONE * 4.0, 0.08)
	t.parallel().tween_property(m, "albedo_color:a", 0.0, 0.08)
	t.tween_callback(bolt.queue_free)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


## The death fall slides him back as the Mixamo move did (its root motion,
## death_slide m away from Player 1, from death_slide_from s over
## death_slide_time s).
func _death_slide(d: D4Driver) -> void:
	if not is_instance_valid(d) or _f("death_slide") <= 0.0:
		return
	var away := d.global_position - fight.player.global_position
	away.y = 0.0
	if away.length() < 0.05:
		return
	var to := d.global_position + away.normalized() * _f("death_slide")
	var t := d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(_f("death_slide_from"))
	t.tween_property(d, "global_position", to, _f("death_slide_time")).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The X-ray crack where two bones meet (`joint`: the joint whose origin is
## the meeting point: "head" = head on neck, "l_elbow" = forearm on upper
## arm): jagged bright lines bursting out from it, seen through the body,
## for the X-ray's time (crack_* keys).
func _crack(d: D4Driver, joint: String) -> void:
	var j: Node3D = d.rig.joints.get(joint)
	if j == null:
		return
	var at := j.global_position
	var root := Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = at
	var m := StandardMaterial3D.new()
	m.albedo_color = Config.value("power_taunt_l2", "crack_color")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	m.render_priority = 3
	var cam := get_viewport().get_camera_3d()
	var face := (cam.global_position - at).normalized() if cam else Vector3.BACK
	# The lines lie across the view, so they read as cracks on the joint.
	var u := face.cross(Vector3.UP)
	if u.length() < 0.1:
		u = face.cross(Vector3.RIGHT)
	u = u.normalized()
	var v := face.cross(u).normalized()
	var n := int(_f("crack_lines"))
	for i in n:
		var a := TAU * i / n + randf_range(-0.3, 0.3)
		var dir := (u * cos(a) + v * sin(a)).normalized()
		var p0 := Vector3.ZERO
		var segs := 3
		var len_ := _f("crack_length") * randf_range(0.6, 1.0)
		for k in segs:
			var bend := (u * cos(a + PI / 2.0) + v * sin(a + PI / 2.0)) * randf_range(-0.4, 0.4) * len_ / segs
			var p1 := p0 + dir * len_ / segs + bend
			var seg := MeshInstance3D.new()
			var box := BoxMesh.new()
			var l := p0.distance_to(p1)
			box.size = Vector3(_f("crack_width"), _f("crack_width"), l)
			seg.mesh = box
			seg.material_override = m
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(seg)
			seg.position = (p0 + p1) / 2.0
			seg.look_at(root.global_position + p1, face if absf((p1 - p0).normalized().dot(face)) < 0.95 else Vector3.UP)
			p0 = p1
	root.scale = Vector3.ONE * 0.2
	var t := root.create_tween().set_ignore_time_scale(true)
	t.tween_property(root, "scale", Vector3.ONE, 0.08)
	t.tween_interval(_f("xray_time"))
	t.tween_property(m, "albedo_color:a", 0.0, 0.15)
	t.tween_callback(root.queue_free)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


## The blood drops for `key`, or none (the GORE page's "Blood drops" off).
func _drops(key: String) -> int:
	return int(_f(key)) if GoreSettings.on("blood_drops") else 0


# --- Draft 17 fix: the aqua pulse wave that knocks people over ([d17_pulse]) ---------

## Pulses on their way out: {at, radius, t}; who this power-up knocked over.
var _pulse_waves: Array = []
var _pulse_hit: Array = []


func _pulse_color() -> Color:
	if running == "weapon" and fight.player.weapon.stick_held():
		return Config.value("d20_finish", "pulse_color")  # Draft 20: yellow before the stick flies
	if Config.has_value("d17_pulse", "enabled") and bool(Config.value("d17_pulse", "enabled")) and Config.has_value("d17_pulse", "color"):
		return Config.value("d17_pulse", "color")
	return Config.value("power_taunt_l2", "pulse_color")


## The wave: a flat disc whose growing edge ripples, blurs and bends the
## scene (shaders/d17_pulse_wave.gdshader), `radius` m at its largest.
func _pulse_wave(at: Vector3, radius: float) -> void:
	var c := func(k: String) -> float: return float(Config.value("d17_pulse", k))
	var mat := ShaderMaterial.new()
	mat.shader = PULSE_SHADER
	mat.set_shader_parameter("tint", _pulse_color())
	mat.set_shader_parameter("blur", c.call("blur"))
	mat.set_shader_parameter("bend", c.call("wave_bend"))
	mat.set_shader_parameter("ripples", c.call("wave_ripples"))
	mat.set_shader_parameter("tail", c.call("wave_tail"))
	mat.set_shader_parameter("front", 0.1)  # (set first: a tween needs a start value)
	mat.set_shader_parameter("fade", 1.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.2
	var disc := MeshInstance3D.new()
	disc.mesh = plane
	disc.material_override = mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(disc)
	disc.global_position = at
	var time: float = _f("pulse_time") * c.call("time_scale")
	var t := disc.create_tween().set_parallel(true)
	t.tween_property(mat, "shader_parameter/front", 0.9, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "shader_parameter/fade", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(disc.queue_free)


## Every enemy the growing ring reaches falls backwards, once per power-up,
## and gets straight up again. Not the finisher's victim: he has to stand.
func _step_pulse_waves(delta: float) -> void:
	for i in range(_pulse_waves.size() - 1, -1, -1):
		var w: Dictionary = _pulse_waves[i]
		w.t += delta
		var k := clampf(float(w.t) / maxf(_f("pulse_time"), 0.01), 0.0, 1.0)
		var reach := float(w.radius) * (1.0 - (1.0 - k) * (1.0 - k))  # as the ring grows
		if Config.has_value("d17_pulse", "knock") and bool(Config.value("d17_pulse", "knock")) and bool(Config.value("d17_pulse", "enabled")):
			for d: Variant in fight.drivers.duplicate():
				if d is D4Driver and is_instance_valid(d) and d != victim and not _pulse_hit.has(d) \
						and D4Player.flat_distance(d.global_position, w.at) <= reach:
					_pulse_knock(d, w.at)
		if k >= 1.0:
			_pulse_waves.remove_at(i)


func _pulse_knock(d: D4Driver, at: Vector3) -> void:
	if d.out or d.state == D4Driver.State.DOWN or d.get("fleeing"):
		return
	_pulse_hit.append(d)
	if "calling_backup" in d and d.calling_backup:
		d._end_backup_call(false)
	var c := func(k: String) -> float: return float(Config.value("d17_pulse", k))
	var away := d.global_position - at
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	d.knock_down(c.call("knock_down") + c.call("knock_getup"), c.call("knock_getup"))
	d._face(-away)
	d._tween = d.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	D28Solid.glide(d._tween, d, d.global_position + away * c.call("knock_push"), 0.3) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	d._fall_loose("knockdown", away)
	AudioCues.play("knockdown")
	print("[D15PowerL2] pulse ring knocks %s over (d15_power_l2.gd _pulse_knock; [d17_pulse] knock*)" % d.name)


func _xray_on() -> bool:
	return cinematic() == "high" and GoreSettings.on("xray")


# --- Draft 17 finisher 4: Ball Buster ------------------------------------------------
# A kick up into the crotch (ball_hit). In the X-ray his balls shoot up from
# the crotch to the mouth (D17Balls, ball_travel real seconds) while he bends
# forward; as they arrive he spits blood (ball_spit_*); he sinks into a crouch
# and dies there (ball_fall s, ball_death_clip).

func _fin_ball_buster(d: D4Driver) -> void:
	d._stop_tween()  # (the shock's step back would swap his clip when it ends)
	_approach(d, _s("ball_clip"), _f("ball_stand"))
	d._loop("stunned", float(Config.value("d5_taunt", "stunned_speed")))


func _step_ball_buster(_delta: float) -> void:
	var d := victim
	if not is_instance_valid(d):
		_key_done = true
		return
	if not _key_done and _t >= _f("ball_hit"):
		_key_done = true
		AudioCues.play("fin_punch_crunch")
		AudioCues.play("fin_joint_crack")
		_shake(_f("ball_shake"))
		d._play(_s("ball_victim_clip"), 1.0, 0.0)
		_bone_slowmo(d, ["hips"], [], _f("ball_travel") + 0.1)
		_close(d, Vector3.UP * 1.1, d.global_position - fight.player.global_position, "close_ball")
		_shockwave(d, (d.rig.joints["hips"] as Node3D).global_position)
		var balls := D17Balls.run(get_tree().current_scene, d.rig, _f("ball_travel"), _f("ball_size"), Config.value("power_taunt_l2", "ball_color"), _xray_on())
		balls.arrived.connect(_ball_spit.bind(d))
	if _key_done and not _fall_done and _t >= _f("ball_fall"):
		_fall_done = true
		_kill(d, _s("ball_death_clip"))


## Blood out of the mouth, forwards and down, and a pool in front of him.
func _ball_spit(d: D4Driver) -> void:
	if not is_instance_valid(d):
		return
	AudioCues.play("fin_spit")
	if not _gore():
		_silhouette()
		return
	var head := d.rig.joints["head"] as Node3D
	var front := d.rig.skeleton.global_basis.z.normalized()
	var mouth := head.global_position + front * 0.12
	execution._blood(mouth, _f("ball_spit_pool"), _drops("ball_spit_drops"))
	var red := StandardMaterial3D.new()
	red.albedo_color = Config.value("power_taunt_l2", "head_chunk_color")
	red.emission_enabled = true
	red.emission = red.albedo_color
	red.emission_energy_multiplier = _f("head_chunk_glow")
	for i in _drops("ball_spit_drops"):
		var c := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = randf_range(0.012, 0.03)
		s.height = s.radius * 2.0
		s.radial_segments = 6
		s.rings = 3
		c.mesh = s
		c.material_override = red
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_tree().current_scene.add_child(c)
		c.global_position = mouth
		var dir := (front + Vector3(randf_range(-0.25, 0.25), randf_range(-0.1, 0.45), randf_range(-0.25, 0.25))).normalized()
		_chunks.append({"node": c, "v": dir * randf_range(1.2, 3.4), "spin": Vector3.ZERO, "ground": d.global_position.y + 0.02, "life": _f("chunk_life")})


# --- Draft 17 finisher 5: Spine Remover ----------------------------------------------
# Player 1 drives his hand into the chest (spine_hit), grips, and rips the
# whole spine out (spine_pull): a chain of vertebrae (D17Spine) comes out
# through the hole with the X-ray on, and hangs from his fist. The victim falls
# backwards dead with the hole in his chest (spine_fall); Player 1 drops the
# spine (spine_drop).

var _spine: D17Spine = null
var _spine_in := false


func _fin_spine_remover(d: D4Driver) -> void:
	_spine = null
	_spine_in = false
	d._stop_tween()
	_approach(d, _s("spine_clip"), _f("spine_stand"))
	d._play(_s("spine_victim_clip"), 1.0, 0.0)


func _step_spine_remover(_delta: float) -> void:
	var d := victim
	if not is_instance_valid(d):
		_key_done = true
	elif not _spine_in and _t >= _f("spine_hit"):
		_spine_in = true
		AudioCues.play("fin_punch_crunch")
		_shake(_f("spine_hit_shake"))
		if _gore():
			_chest_hole(d)
			execution._blood(_chest_front(d), 0.0, _drops("spine_hit_drops"))
	elif not _key_done and _t >= _f("spine_pull"):
		_key_done = true
		AudioCues.play("fin_arm_tear")
		AudioCues.gore()
		AudioCues.play("fin_arm_snap")
		AudioCues.play("fin_joint_crack")
		_shake(_f("spine_shake"))
		_bone_slowmo(d, ["chest", "spine", "neck", "hips"], ["chest"], _f("spine_xray"))
		_close(d, Vector3.UP * 1.2, d.global_position - fight.player.global_position, "close_spine")
		_shockwave(d, _chest_front(d))
		if _gore():
			execution._blood(_chest_front(d), _f("spine_pool"), _drops("spine_drops"))
			var hand := fight.player.rig.joints.get("r_wrist") as Node3D
			_spine = D17Spine.pull(get_tree().current_scene, d.rig, hand, int(_f("spine_count")), _f("spine_size"),
					Config.value("power_taunt_l2", "xray_bone"), Config.value("power_taunt_l2", "head_chunk_color"), d.global_position.y + 0.03)
			if _xray_on():
				var s := _spine
				var t := create_tween().set_ignore_time_scale(true)
				t.tween_interval(_f("spine_ghost"))
				t.tween_callback(func() -> void:
					if is_instance_valid(s):
						s.through_body(false))
			else:
				_spine.through_body(false)
		else:
			_silhouette()
	if _key_done and not _fall_done and _t >= _f("spine_fall"):
		_fall_done = true
		if is_instance_valid(d):
			_kill(d, "knockdown")
	if is_instance_valid(_spine) and _t >= _f("spine_drop"):
		_spine.let_go(_f("chunk_life"))
		_spine = null


func _chest_piece(d: D4Driver) -> MeshInstance3D:
	var best: MeshInstance3D = null
	for m: Node in (d.rig.joints["chest"] as Node3D).get_children():
		if m is MeshInstance3D and (best == null or m.get_aabb().get_volume() > best.get_aabb().get_volume()):
			best = m
	return best


## The middle of the front of his chest (world).
func _chest_front(d: D4Driver) -> Vector3:
	var m := _chest_piece(d)
	if m == null:
		return d.global_position + Vector3.UP * 1.25
	var box := m.get_aabb()
	# (skeleton space: +Z is the front; the chest piece turns with him)
	return m.global_transform * (box.get_center() + Vector3(0, 0, box.size.z / 2.0))


## The hole: a near-black pit with a ragged wet rim, riding on his chest.
func _chest_hole(d: D4Driver) -> void:
	AudioCues.gore()
	var m := _chest_piece(d)
	if m == null:
		return
	var front := m.global_basis.z.normalized()
	var root := Node3D.new()
	root.name = "ChestHole"
	(d.rig.joints["chest"] as Node3D).add_child(root)
	root.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, front)), _chest_front(d) + front * 0.004)
	var r := _f("spine_hole")
	var pit := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.012
	cyl.radial_segments = 11
	pit.mesh = cyl
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.05, 0.0, 0.0)
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pit.material_override = black
	root.add_child(pit)
	var red := StandardMaterial3D.new()
	red.albedo_color = Config.value("power_taunt_l2", "head_chunk_color")
	red.roughness = 0.3
	red.emission_enabled = true
	red.emission = red.albedo_color
	red.emission_energy_multiplier = _f("head_chunk_glow")
	for i in 11:
		var a := TAU * i / 11.0
		var bit := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(randf_range(0.03, 0.06), randf_range(0.015, 0.035), randf_range(0.05, 0.08))
		bit.mesh = box
		bit.material_override = red
		bit.position = Vector3(cos(a) * r, 0.0, sin(a) * r)
		bit.rotation = Vector3(randf_range(-0.4, 0.4), -a, randf_range(-0.4, 0.4))
		root.add_child(bit)

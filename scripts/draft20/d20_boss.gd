class_name D20Boss
extends D20Enemy
## Draft 20 step 6: the mini boss of the duel ([d20_boss]). A rooftop enemy (D20Enemy) with
## his own health, his own attacks and nobody beside him:
##  - `hp` in strikes of Player 1 (health = 30, three times an ordinary enemy). A plain blow
##    takes 1; heavy, counter and power-up blows more; in Groom's Rage twice as much.
##  - What puts anybody else out (Level 2, a thrown machete) takes a third of his health.
##  - He never goes below `quick_time_at` (15 %): there `low` is emitted and the quick time
##    event begins (D20Duel, D20Qte).
##  - Ordinary blows never knock him down. A counter that takes him over a third of his health,
##    the power-up kick, Level 2 and a thrown machete do; he gets up again.
##  - Two machetes: a disarm takes the left one, the next the right one; then he has his fists.
##  - RED blows (red "!" and "DASH"): no counter, no block, no blow stops them; only a dash.
##    The others can be countered (heavy "!", light spark) as an ordinary enemy's.
##  - "quake": his shock punch, red, two in a row: each has to be dashed away from (D20Quake).
##  - Now and then he turns a blow of Player 1 round and disarms him (D20BossCounter).
##  - After `patience` blows in a row he shakes them off with a red one.

signal low
signal wounded(share: float)

## [clip, red, light, needs weapons (2, 1, 0 = any)]
const ATTACKS := {
	"leap": ["boss/leap", true, false, 1], "whirl": ["boss/whirl", true, false, 2], "haymaker": ["boss/haymaker", true, false, 0],
	"quake": ["boss/quake", true, false, 0], "quake2": ["boss/quake2", true, false, 0],
	"cross": ["boss/cross", false, false, 0], "right": ["boss/right", false, true, 0], "left": ["boss/left", false, true, 0],
}

var hp := 30.0
var most := 30.0
## The quick time event moves him: nothing here does.
var scripted := false
## The attack he strikes (or plans) now: a key of ATTACKS.
var blow := "cross"
var red := false
var _firm := false
var left_blade: Node3D
## For tests.
var counts := {"red": 0, "heavy": 0, "light": 0, "falls": 0, "big": 0, "shaken_off": 0, "disarmed": 0}
var force_blow := ""

var _told := false
var _wait := 1.0
var _row := 0
var _bears := 4  # blows in a row before he answers
var _row_left := 0.0
var _angry := false
var _more := 0
var _word: Label3D
var _glare: MeshInstance3D
var _planned := false
var turn_in := 0.0  # seconds until he can turn a blow round again (D20BossCounter)
var _landed_before := 0


static func _c(key: String) -> float:
	return float(Config.value("d20_boss", key))


func setup_boss(body: D4Rig) -> void:
	tough = true
	setup_rig("mafia", str(Config.value("d20_boss", "name")), body, "machete")
	D20BossMoves.give(rig)
	var other := rig.find_child("LeftHeld", true, false)
	left_blade = other if other else _second_blade()


func _second_blade() -> Node3D:
	var m := MeshInstance3D.new()
	m.name = "LeftHeld"
	m.mesh = D20Roof.weapon_mesh("machete")
	var hand: BoneAttachment3D = rig.joints["l_wrist"]
	hand.add_child(m)
	var wrist := rig._rest("LeftHand")
	var dir := (wrist - rig._rest("LeftForeArm")).normalized()
	m.transform = rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(hand.bone_name)).affine_inverse() * Transform3D(Basis(Vector3.UP, PI), wrist + dir * 0.07)
	return m


func _ready() -> void:
	super()
	_needed = [1000000]
	most = _c("health")
	hp = most
	markers.visible = false
	_word = Label3D.new()
	_word.text = str(Config.value("d20_boss", "red_word"))
	_word.font_size = 84
	_word.outline_size = 26
	_word.pixel_size = 0.0032
	_word.modulate = Config.value("d20_boss", "red_color")
	_word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_word.no_depth_test = true
	_word.render_priority = 10
	_word.outline_render_priority = 9
	_word.visible = false
	add_child(_word)
	_glare = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * _c("red_glow")
	quad.material = D4Impact._glow_material(Config.value("d20_boss", "red_color"), BaseMaterial3D.BILLBOARD_ENABLED)
	_glare.mesh = quad
	_glare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glare.visible = false
	add_child(_glare)


func share() -> float:
	return hp / most


## Down to the quick time event's share?
func spent() -> bool:
	return _told


# --- what the rest of the fight asks him ---------------------------------------------------------------

func can_be_hit() -> bool:
	return not out and not scripted and state != State.DOWN


func can_fight() -> bool:  # (no brain leads him; only a taunt draws him in)
	return fight != null and fight.taunt_chain and not scripted and not _told and super()


func can_defend() -> bool:
	return false


func needs_finisher() -> bool:
	return false


func finisher_ready() -> bool:
	return false


func finisher_open() -> bool:
	return false


func needed_now() -> int:
	return 99


func strikes_to_knockdown() -> int:
	return 99


func hit_locked() -> bool:
	return not _angry and super()


func player_on_me() -> bool:
	return not red and super()


func caught() -> bool:
	return not _angry and super()


func _limp_speed() -> float:
	return 1.0


func _blow_damage() -> float:
	if _quake():
		return fight.player.max_health * D20Quake.f("damage_share") / float(Config.value("d7_difficulty", "damage_scale"))
	return D4Builds.damage(build) * _c("red_damage" if red else ("heavy_damage" if heavy else "light_damage"))


# --- being hit -------------------------------------------------------------------------------------------

func take_strike(from: Node3D, move: String, is_heavy: bool, knock_out_count := false) -> void:
	if out or scripted or state == State.DOWN:
		return
	fight.body_hit.emit(self, from, move, is_heavy, 0.0)
	strikes_taken += 1
	note_player_hit()
	if move == "blade/throw":
		_big(from)
		return
	var much := _c("counter_blow") if knock_out_count else (_c("heavy_blow") if is_heavy else 1.0)
	var s: Variant = fight.get_parent()
	if s is D20RoofSession and s.rage and s.rage.active:
		much *= 2.0
	if _lose(much, from, knock_out_count or bool(Config.value("d20_boss", "normal_fall"))):
		return
	_row += 1
	_row_left = 1.6
	if (red or _firm) and is_winding_up():
		return  # (nothing stops a red blow, nor his answer)
	if is_winding_up():
		punches_interrupted += 1
	_more = 0
	if _row >= _bears and not _told:
		_row = 0
		_bears = randi_range(2, int(_c("patience")))
		_angry = true
		_wait = 0.0
		counts.shaken_off += 1
	parrying = armed != "" and is_instance_valid(held) and not is_heavy and not knock_out_count and (move.begins_with("stick/") or move.begins_with("blade/")) \
			and bool(Config.value("d20_clash", "enabled")) and randf() < float(Config.value("d20_clash", "parry"))
	var body_moves: Array = Config.value("d4_freeflow", "body_moves")
	last_reaction = "hit_heavy" if is_heavy or knock_out_count else ("hit_body" if body_moves.has(move) else "hit_head")
	var speed: float = _n.reaction_speed * (1.5 if _angry else 1.0)
	var flinch := D20Hurt.clip(rig, move, last_reaction)
	_play(flinch, speed, 0.0)
	parrying = false
	_set_state(State.REACT)
	_state_length = rig.length_of(flinch) / speed
	velocity = Vector3.ZERO
	_push_back(from, _n.heavy_knockback if is_heavy else _n.knockback, _n.knockback_time * (2.0 if is_heavy else 1.0))


func _push_back(from: Node3D, far: float, seconds: float) -> void:
	var away := global_position - from.global_position
	away.y = 0.0
	if away.length() < 0.01:
		away = global_basis.z
	_face(-away)
	_stop_tween()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "global_position", global_position + away.normalized() * far, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Takes `much` of his health, never below the quick time event's share. True: it felled him.
## (`may_fall` false: an ordinary blow; he only stands worse.)
func _lose(much: float, from: Node3D, may_fall := true) -> bool:
	if _told:
		return false
	var before := ceili(hp / most * 3.0 - 0.0001)
	var least := most * _c("quick_time_at")
	hp = maxf(hp - much, least)
	wounded.emit(share())
	if hp <= least + 0.0001:
		_told = true
		_more = 0
		print("[D20Boss] down to %d %%: the quick time event comes (d20_boss.gd _lose; [d20_boss] quick_time_at)" % roundi(share() * 100.0))
		low.emit()
	elif ceili(hp / most * 3.0 - 0.0001) < before:
		if not may_fall:
			rig.injury = mini(rig.injury + 1, 3)
			return false
		_fall(from)
		return true
	return false


func _fall(from: Node3D) -> void:
	if state == State.DOWN:
		return
	counts.falls += 1
	knockdowns = mini(knockdowns + 1, 3)
	rig.injury = maxi(rig.injury, knockdowns)
	_row = 0
	_angry = false
	_more = 0
	last_reaction = "knockdown"
	knock_down(_c("down") + 1.0, 1.0)
	var away := global_position - from.global_position
	away.y = 0.0
	_face(-away)
	_fall_loose("knockdown", away)
	fight.driver_knocked_down.emit(self, knockdowns)
	_wait = 0.4


## What kills anybody else: a third of his health, and he falls.
func _big(from: Node3D) -> void:
	counts.big += 1
	_lose(most / 3.0, from)
	_fall(from)


func put_out(_clip := "knockdown") -> void:
	if out or scripted:
		return
	if state in [State.STUNNED, State.REACT]:
		_set_state(State.IDLE)
	_big(fight.player)


func take_finisher(from: Node3D) -> void:
	_big(from)


func take_finisher_blow(from: Node3D, _clip: String) -> void:
	take_strike(from, "jab", false)


## The power-up kick (D6LegStrike).
func power_kick(from: Node3D) -> void:
	strikes_taken += 1
	note_player_hit()
	_lose(_c("power_kick"), from)
	_fall(from)


# --- his machetes ------------------------------------------------------------------------------------------

func blades() -> int:
	return (1 if is_instance_valid(held) and armed != "" else 0) + (1 if is_instance_valid(left_blade) else 0)


## D20Weapon.disarm takes `held`: first it is the left one.
func offer_blade() -> void:
	if is_instance_valid(left_blade):
		var right := held
		held = left_blade
		left_blade = right


func blade_gone() -> void:
	counts.disarmed += 1
	if is_instance_valid(left_blade):
		held = left_blade
		armed = "machete"
	left_blade = null


# --- striking ------------------------------------------------------------------------------------------------

func _plan() -> void:
	var b := blades()
	var reds: float = lerpf(_c("red_share_end"), _c("red_share"), share())
	var kind_ := "heavy"
	if fight.taunt_chain:
		kind_ = "heavy"
	elif randf() < (_c("angry_red") if _angry else reds):
		kind_ = "red"
	elif randf() < _c("light_share"):
		kind_ = "light"
	match kind_:
		"red":
			blow = "quake" if D20BossCounter.on() and randf() < D20Quake.f("share") else "haymaker" if b == 0 else (["leap", "whirl"].pick_random() if b == 2 else "leap")
		"light":
			blow = ["right", "left"].pick_random()
		_:
			blow = "cross"
	if force_blow != "":
		blow = force_blow
	_more = 1 if kind_ != "red" and randf() < _c("follow_share") and not fight.taunt_chain else 0
	_planned = true
	heavy = not ATTACKS[blow][2]


## (D7Taunt sends him in; no brain does.)
func _begin_attack(_is_heavy: bool) -> void:
	if state != State.IDLE or _told:
		return
	_plan()
	_set_mind(Mind.ATTACKING)


func swing() -> void:
	if state != State.IDLE or _told or scripted:
		return
	if not _planned:
		_plan()
	_planned = false
	var a: Array = ATTACKS[blow]
	red = a[1]
	heavy = not a[2]
	special = ""
	_no_counter = red
	_firm = _angry
	_angry = false
	counts["red" if red else ("heavy" if heavy else "light")] += 1
	var windup := _c("red_windup" if red else ("heavy_windup" if heavy else "light_windup"))
	if _quake():
		windup = D20Quake.f("windup" if blow == "quake" else "windup_second")
		_landed_before = punches_landed
	_word.text = str(Config.value("d20_quake", "word" if blow == "quake" else "word_second")) if _quake() else str(Config.value("d20_boss", "red_word"))
	_set_state(State.SWING)
	_swing_done = false
	_swing_hit_at = windup
	_swing_icon = _icon_time
	_n.punch_recover = _c("red_recover" if red else "recover")
	_n.driver_punch_reach = _c("reach_blade" if blades() > 0 else "reach_fist") + (_c("red_reach_more") if red else 0.0)
	dodged = false
	velocity = Vector3.ZERO
	punches += 1
	_face_player(1.0)
	_play(a[0], D4Animations.hit_time(a[0]) / windup, 0.0)
	if red:
		AudioCues.play("heavy_warning", 0.75)
		AudioCues.play("driver_yell", 0.7)
	fight.driver_attack_started.emit(self, windup)


func _quake() -> bool:
	return blow == "quake" or blow == "quake2"


## The shock punch: it has landed (D20Quake), or the second one follows.
func _step_quake() -> void:
	if punches_landed > _landed_before:
		_landed_before = punches_landed
		blow_landed = true
		D20Quake.strike(self, fight.player, fight.get_parent())
		_wait = 0.0
	elif blow == "quake" and not blow_landed and state_time >= _swing_hit_at + D20Quake.f("between") and not _told and fight.player.state != D4Player.State.DEFEATED:
		_set_state(State.IDLE)
		blow = "quake2"
		_planned = true
		swing()


var blow_landed := false


func _physics_process(delta: float) -> void:
	turn_in -= delta
	if scripted:
		return
	_row_left -= delta
	if _row_left <= 0.0:
		_row = 0
	var was := state
	super(delta)
	if state == State.SWING and not _swing_done and state_time > 0.12 and time_to_blow() > 0.08:
		_step_to_him(delta * slow)
	elif state == State.SWING and _swing_done and _quake():
		_step_quake()
	elif state == State.SWING and _swing_done and _more > 0 and not dodged and state_time >= _swing_hit_at + 0.2 and not _told and fight.player.state != D4Player.State.COUNTER:
		_more = 0
		_set_state(State.IDLE)
		blow = "left" if blow != "left" else "right"
		_planned = true
		swing()
	if was == State.SWING and state != State.SWING:
		red = false
		_wait = randf_range(_c("wait_min"), _c("wait_max")) * lerpf(0.65, 1.0, share()) + (D20Quake.f("wait") if blow_landed and _quake() else 0.0)
		blow_landed = false


## While he winds up he comes on, and turns with Player 1 until just before the blow.
func _step_to_him(delta: float) -> void:
	var to := fight.player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d > 0.05 and time_to_blow() > 0.22:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(8.0 * delta, 0.0, 1.0))
	if d > _c("stand_off"):
		global_position += to / d * minf((D20Quake.f("step") if _quake() else _c("red_step" if red else "step")) * delta, d - _c("stand_off"))


func _think(delta: float) -> void:
	var p := fight.player
	if p == null or not fight.brain.enabled or fight.over or _told:
		velocity = Vector3.ZERO
		if p:
			_face_player(delta)
		_loop("fight_idle", 1.0)
		return
	var to := p.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var toward := to / dist if dist > 0.01 else -global_basis.z
	_wait -= delta
	var v := Vector3.ZERO
	if mind == Mind.ATTACKING:
		var near := _c("red_from" if ATTACKS[blow][1] else "strike_from")
		if dist <= near and not (over_it() or hit_locked()):
			swing()
			return
		if mind_time > 5.0:
			_set_mind(Mind.IDLE)
			_wait = 0.5
		v = toward * _c("run_speed" if dist > 4.0 else "walk_speed")
	else:
		if _wait <= 0.0 and not p.is_queued(self) and not hit_locked():
			_plan()
			_set_mind(Mind.ATTACKING)
		if mind == Mind.RETREATING and mind_time > 0.7:
			_set_mind(Mind.IDLE)
		v = _ring(toward, dist, _c("circle"), _c("circle_speed"), toward.cross(Vector3.UP), delta)
	v = _navigate(v, p, delta)
	if _busy():
		return
	if caught():
		v = Vector3.ZERO
	velocity = v * slow
	move_and_slide()
	_face_player(delta)
	_animate()


func _loop(clip: String, speed: float) -> void:
	if clip == "fight_idle":
		clip = "boss/tired" if _told or share() < _c("tired_below") else "boss/idle"
	super(clip, speed)


# --- the red warning -------------------------------------------------------------------------------------------

func _update_icon() -> void:
	var show := red and is_winding_up()
	_word.visible = show and time_to_blow() < _c("word_time")
	_glare.visible = show
	if not show:
		icon.outline_modulate = Color(0.1, 0.05, 0.0)
		super()
		return
	var h: Node3D = rig.joints.get("head")
	var top: Vector3 = (h.global_position if h else global_position + Vector3.UP * 1.7) + Vector3.UP * float(Config.value("d4_counter", "icon_height"))
	var near := clampf(1.0 - time_to_blow() / maxf(_swing_hit_at, 0.01), 0.0, 1.0)
	icon.visible = true
	icon.modulate = Config.value("d20_boss", "red_color")
	icon.outline_modulate = Color(0.2, 0.0, 0.0)
	icon.global_position = top
	icon.scale = Vector3.ONE * (1.1 + 0.5 * near)
	_word.global_position = top + Vector3.UP * 0.42
	_glare.global_position = global_position + Vector3.UP * 1.25
	_glare.scale = Vector3.ONE * (0.6 + 0.7 * near + 0.15 * sin(state_time * 40.0))

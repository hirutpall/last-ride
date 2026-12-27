class_name D20Capture
extends D20Qte
## Draft 20 step 7: the Mafia Boss takes everybody away ([d20_capture]). Made by D20Roof when
## the mini boss is off the roof; no button, only SKIP AREA. It uses D20Qte's camera, black
## bars and clock (_film, _pass, _fade); the clips are its own (library "cap").
##   1 the five catch their breath, the stairs' door flies open
##   2 seven men in black run out, pistols up; the Mafia Boss walks out behind them
##   3 "Go get them"
##   4 they stand round the five; hands up
##   5 off the roof: Player 1 and his friends first, the seven behind them, the boss last
##   6 black; then the end card TO BE CONTINUED (D19Parkour._fight_won)
## Places are in the roof's frame (D20Roof.frame): the stairs' door is at x = -13.2, z = 0.

signal shot_changed(number: int)

const DOOR := Vector3(-13.0, 0, 0)
const INSIDE := Vector3(-15.0, 0, 0)
const FIVE := [Vector3(-3.2, 0, 0.1), Vector3(-2.7, 0, 1.15), Vector3(-2.6, 0, -1.0), Vector3(-1.6, 0, 0.7), Vector3(-1.5, 0, -0.55)]
const LEGS := {
	"stand": {"thigh": [Vector3(0.16, -1, 0.16), Vector3(0.2, -1, -0.12)], "shin": [Vector3(0.02, -1, -0.1), Vector3(0.04, -1, -0.22)]},
	"wide": {"thigh": [Vector3(0.24, -1, 0.42), Vector3(0.3, -1, -0.2)], "shin": [Vector3(0.02, -1, -0.2), Vector3(0.05, -1, -0.48)]},
	"w1": {"thigh": [Vector3(0.1, -0.88, 0.5), Vector3(0.1, -0.9, -0.42)], "shin": [Vector3(0, -1, 0.1), Vector3(0.02, -0.85, -0.6)]},
	"w2": {"thigh": [Vector3(0.1, -1, 0.02), Vector3(0.1, -0.92, 0.32)], "shin": [Vector3(0, -1, -0.08), Vector3(0, -0.75, -0.7)]},
	"w3": {"thigh": [Vector3(0.1, -0.9, -0.42), Vector3(0.1, -0.88, 0.5)], "shin": [Vector3(0.02, -0.85, -0.6), Vector3(0, -1, 0.1)]},
	"w4": {"thigh": [Vector3(0.1, -0.92, 0.32), Vector3(0.1, -1, 0.02)], "shin": [Vector3(0, -0.75, -0.7), Vector3(0, -1, -0.08)]},
	"r1": {"thigh": [Vector3(0.1, -0.7, 0.75), Vector3(0.1, -0.85, -0.5)], "shin": [Vector3(0, -1, -0.15), Vector3(0.02, -0.4, -1)]},
	"r2": {"thigh": [Vector3(0.1, -1, 0.05), Vector3(0.1, -0.7, 0.6)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -0.4, -1)]},
	"r3": {"thigh": [Vector3(0.1, -0.85, -0.5), Vector3(0.1, -0.7, 0.75)], "shin": [Vector3(0.02, -0.4, -1), Vector3(0, -1, -0.15)]},
	"r4": {"thigh": [Vector3(0.1, -0.7, 0.6), Vector3(0.1, -1, 0.05)], "shin": [Vector3(0, -0.4, -1), Vector3(0, -1, -0.3)]},
}
const TOPS := {
	"tired": {"spine": Vector3(0, 1, 0.45), "chest": Vector3(0, 1, 0.6), "neck": Vector3(0, 0.95, 0.35), "arm": [Vector3(0.35, -0.95, 0.45), Vector3(0.35, -0.95, 0.45)], "fore": [Vector3(-0.05, -0.75, 0.6), Vector3(-0.05, -0.75, 0.6)]},
	"fists": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.18), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.45, -0.7, 0.6), Vector3(0.5, -0.8, 0.3)], "fore": [Vector3(-0.3, 0.65, 0.8), Vector3(-0.3, 0.7, 0.7)]},
	"up": {"spine": Vector3(0, 1, -0.03), "chest": Vector3(0, 1, -0.04), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(1, 0.05, 0.12), Vector3(1, 0.05, 0.12)], "fore": [Vector3(0.18, 1, 0.15), Vector3(0.18, 1, 0.15)]},
	"aim": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.14), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(-0.12, -0.12, 1), Vector3(-0.12, -0.1, 1)], "fore": [Vector3(-0.42, 0.06, 1), Vector3(-0.2, 0.03, 1)]},
	"ready": {"spine": Vector3(0, 1, 0.2), "chest": Vector3(0, 1, 0.26), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.12, -0.65, 0.75), Vector3(0.12, -0.65, 0.75)], "fore": [Vector3(-0.42, 0.1, 1), Vector3(-0.2, 0.08, 1)]},
	"boss": {"spine": Vector3(0, 1, -0.06), "chest": Vector3(0, 1, -0.12), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.32, -1, 0.05), Vector3(0.32, -1, 0.05)], "fore": [Vector3(0.1, -1, 0.35), Vector3(0.1, -1, 0.35)]},
	"boss_l": {"spine": Vector3(0, 1, -0.06), "chest": Vector3(0, 1, -0.12), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.3, -1, 0.3), Vector3(0.32, -1, -0.3)], "fore": [Vector3(0.05, -0.9, 0.55), Vector3(0.12, -1, 0.05)]},
	"boss_r": {"spine": Vector3(0, 1, -0.06), "chest": Vector3(0, 1, -0.12), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.32, -1, -0.3), Vector3(0.3, -1, 0.3)], "fore": [Vector3(0.12, -1, 0.05), Vector3(0.05, -0.9, 0.55)]},
	"lift": {"spine": Vector3(0, 1, -0.08), "chest": Vector3(0, 1, -0.14), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.32, -1, 0.05), Vector3(0.5, -0.55, 0.55)], "fore": [Vector3(0.1, -1, 0.35), Vector3(-0.05, 0.95, 0.4)]},
	"point": {"spine": Vector3(0, 1, 0.06), "chest": Vector3(0.05, 1, 0.06), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.32, -1, 0.0), Vector3(0.12, 0.02, 1)], "fore": [Vector3(0.1, -1, 0.3), Vector3(0.0, 0.05, 1)]},
}
## [second, top, legs, turn]
const CAPS := {
	"tired": [[0.0, "tired", "wide", [0, 0, 0]], [0.6, "tired", "wide", [7, 2, 0]], [1.2, "tired", "wide", [0, 0, 0]]],
	"startle": [[0.0, "tired", "wide", [0, 0, 0]], [0.22, "fists", "stand", [-4, 0, 0]], [0.5, "fists", "wide", [2, 0, 0]], [1.2, "fists", "wide", [0, 0, 0]]],
	"giveup": [[0.0, "fists", "wide", [0, 0, 0]], [0.45, "fists", "wide", [-3, 0, 0]], [0.9, "up", "stand", [-3, 0, 0]], [1.5, "up", "stand", [0, 0, 0]]],
	"up": [[0.0, "up", "stand", [0, 0, 0]], [0.7, "up", "stand", [3, 2, 0]], [1.4, "up", "stand", [0, 0, 0]]],
	"upwalk": [[0.0, "up", "w1", [2, 0, 0]], [0.28, "up", "w2", [2, 0, 1]], [0.56, "up", "w3", [2, 0, 0]], [0.84, "up", "w4", [2, 0, -1]], [1.12, "up", "w1", [2, 0, 0]]],
	"run": [[0.0, "ready", "r1", [6, 0, 0]], [0.15, "ready", "r2", [6, 0, 0]], [0.3, "ready", "r3", [6, 0, 0]], [0.45, "ready", "r4", [6, 0, 0]], [0.6, "ready", "r1", [6, 0, 0]]],
	"aim": [[0.0, "ready", "wide", [0, 0, 0]], [0.2, "aim", "wide", [0, 0, 0]], [2.0, "aim", "wide", [1, 0, 0]]],
	"aimwalk": [[0.0, "aim", "w1", [3, 0, 0]], [0.28, "aim", "w2", [3, 0, 0]], [0.56, "aim", "w3", [3, 0, 0]], [0.84, "aim", "w4", [3, 0, 0]], [1.12, "aim", "w1", [3, 0, 0]]],
	"stroll": [[0.0, "boss_r", "w1", [-1, -3, 1]], [0.34, "boss", "w2", [-1, 0, 2]], [0.68, "boss_l", "w3", [-1, 3, -1]], [1.02, "boss", "w4", [-1, 0, -2]], [1.36, "boss_r", "w1", [-1, -3, 1]]],
	"stand": [[0.0, "boss", "stand", [0, 0, 0]], [1.0, "boss", "stand", [-2, 1, 0]], [2.0, "boss", "stand", [0, 0, 0]]],
	"order": [[0.0, "boss", "stand", [0, 0, 0]], [0.35, "lift", "stand", [-2, 0, 0]], [0.6, "lift", "stand", [-3, 0, 0]], [0.8, "point", "wide", [3, 0, 0]], [1.7, "point", "wide", [4, 0, 0]], [2.4, "point", "wide", [3, 0, 0]]],
}
const CAP_LOOPS := ["tired", "up", "upwalk", "run", "aimwalk", "stroll", "stand"]
## Metres a second at which the feet stand still on the ground.
const PACE := {"cap/upwalk": 1.36, "cap/aimwalk": 1.36, "cap/stroll": 1.2, "cap/run": 3.3}

static var _cap: AnimationLibrary
static var _pistol: Mesh

var boss_man: D4Rig
var men: Array[D4Rig] = []
## Player 1, Arjun and the other three: [node, rig].
var five: Array = []
var number := 0
var _walks: Array = []  # [node, rig, to, m/s, clip, clip at the end, wait]


static func on() -> bool:
	return Config.has_value("d20_capture", "enabled") and bool(Config.value("d20_capture", "enabled"))


static func _k(key: String) -> float:
	return float(Config.value("d20_capture", key))


## From D20Roof.duel_won.
func take(r: D20Roof) -> void:
	name = "Capture"
	roof = r
	session = r.session
	player = session.player
	running = true
	_last_us = Time.get_ticks_usec()
	_build_ui()
	print("[D20Capture] the Mafia Boss comes (d20_capture.gd take; [d20_capture])")
	await _fade(1.0, 0.25)
	if not running:
		return
	cam = Camera3D.new()
	cam.near = 0.04
	add_child(cam)
	_stage = roof.frame
	_stage.origin.y = 0.0
	_clear_roof()
	await _make_people()
	if not running:
		return
	cam.make_current()
	for part: Callable in [_out_of_breath, _door, _golden, _order, _round_them, _off_the_roof]:
		number += 1
		shot_changed.emit(number)
		await part.call()
		if not running:
			return
	running = false
	done.emit()


func _name(top: String, legs: String) -> String:
	return "ca_%s_%s" % [top, legs]


func _give(rig: D4Rig) -> void:
	if _cap == null:
		_cap = AnimationLibrary.new()
		for k: String in CAPS:
			var keys := []
			for e: Array in CAPS[k]:
				var pose := (TOPS[e[1]] as Dictionary).duplicate()
				pose.merge(LEGS[e[2]])
				D19Moves.extra[_name(e[1], e[2])] = pose
				keys.append([e[0], _name(e[1], e[2]), e[3]])
			_cap.add_animation(k, D19Moves._clip(rig, keys, k in CAP_LOOPS))
	D4Animations.more["cap"] = _cap
	if not rig.anim.has_animation_library("cap"):
		rig.anim.add_animation_library("cap", _cap)


## Who lies between the door and the five lies further off; Player 1 and his friends stand together.
func _clear_roof() -> void:
	session.hud.visible = false
	var i := 0
	for d: Variant in session.fight.drivers:
		if not is_instance_valid(d) or not (d as Node3D).visible:
			continue
		var at := _stage.affine_inverse() * (d as Node3D).global_position
		if absf(at.z) < 3.8 and at.x < 1.5:
			at.z = (5.2 + 0.7 * (i % 3)) * (1.0 if at.z >= 0.0 else -1.0)
			(d as Node3D).global_position = _stage * at
			i += 1
	if roof.duel and is_instance_valid(roof.duel.boss) and roof.duel.boss.global_position.y > -1.0:
		roof.duel.boss.visible = false  # (SKIP AREA in the duel: he is gone)
	player.locked = true
	player.set_physics_process(false)
	five = [[player, player.rig]]
	if session.friends:
		for f in session.friends.list:
			f._drop_stick()
			f.set_physics_process(false)
			five.append([f, f.rig])
	else:
		for r in roof.friends:
			five.append([r, r])
	for n in five.size():
		var rig: D4Rig = five[n][1]
		_give(rig)
		_put(five[n][0], FIVE[n], FIVE[n] + [Vector3(1, 0, 0.6), Vector3(1, 0, -0.5), Vector3(0.6, 0, 1), Vector3(-0.4, 0, -1), Vector3(-0.2, 0, 1)][n])
		rig.anim.speed_scale = 1.0
		rig.play("cap/tired", 0.9 + 0.07 * n, 0.25 * n)


func _cast() -> Array:
	return five.map(func(e: Array) -> D4Rig: return e[1]) + men + ([boss_man] if boss_man else [])


func _make_people() -> void:
	D28Gaze.scene(self, _cast)
	var names: int = int(_k("men"))
	for i in names:
		var r := hitman(i)
		add_child(r)
		_give(r)
		_give_pistol(r)
		r.visible = false
		men.append(r)
		await get_tree().process_frame
	boss_man = golden_boss()
	add_child(boss_man)
	_give(boss_man)
	boss_man.visible = false
	await get_tree().process_frame


## All in black: suit, shirt, tie, glasses.
static func hitman(i: int) -> D4Rig:
	var black: Color = Config.value("d20_capture", "black")
	var skins: Array = Config.value("d19_mafia", "skins")
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, black, false, black.darkened(0.2))
	if D27Cast.on():  # Draft 27: real bodies
		D27Cast.suit_up(r, (D27Cast.k("hitmen") as Array)[i % (D27Cast.k("hitmen") as Array).size()])
		return r
	var skin := D18Shapes.material(skins[(i * 2 + 1) % skins.size()], 0.8)
	var shoes := D18Shapes.material(Color(0.02, 0.02, 0.025), 0.3)
	for piece: MeshInstance3D in r._pieces:
		var m := piece.material_override as StandardMaterial3D
		if m and m.albedo_color.is_equal_approx(Config.value("humanoid", "skin_color")):
			piece.material_override = skin
		elif m and m.albedo_color.is_equal_approx(Config.value("humanoid", "player_shoe_color")):
			piece.material_override = shoes
	if D19Clothes.on():
		D19Clothes.wear(r, black, black.darkened(0.3), Color(0.01, 0.01, 0.012), "")
	_glasses(r)
	r.scale = Vector3.ONE * (1.0 + 0.02 * (i % 4))
	return r


static func _glasses(r: D4Rig) -> void:
	var dark := D18Shapes.material(Color(0.01, 0.01, 0.015), 0.15)
	var head: BoneAttachment3D = r.joints["head"]
	var hy := r._rest("Head").y - 0.02
	var hz := r._rest("Head").z - 0.01
	r._box(head, Vector3(0.21, 0.05, 0.03), Vector3(0, hy + 0.152, hz + 0.122), dark)
	for s: float in [-1.0, 1.0]:
		r._box(head, Vector3(0.012, 0.025, 0.2), Vector3(s * 0.108, hy + 0.155, hz + 0.03), dark)


## Golden yellow from neck to foot; chains, rings on both hands, bracelets.
static func golden_boss() -> D4Rig:
	var yellow: Color = Config.value("d20_capture", "yellow")
	var r := D5Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, yellow, false, yellow.darkened(0.1))
	if D27Cast.suit_up(r, "boss"):  # Draft 27: a real body
		return r
	D19Mafia._dress_mafia(r, 0, Config.value("d20_capture", "boss_skin"), yellow)
	var gold := D18Shapes.material(Config.value("d20_capture", "boss_gold"), 0.16, 0.75, 0.22)
	for piece in r.find_children("*", "MeshInstance3D", true, false):  # the chains stand out from the cloth
		var pm := (piece as MeshInstance3D).material_override as StandardMaterial3D
		if pm and pm.albedo_color.is_equal_approx(D19Mafia._c("gold")):
			(piece as MeshInstance3D).material_override = gold
	var stone := D18Shapes.material(Color(0.8, 0.05, 0.08), 0.1, 0.2, 0.5)
	for side: String in ["Left", "Right"]:
		var hand: BoneAttachment3D = r.joints["l_wrist" if side == "Left" else "r_wrist"]
		var wrist := r._rest(side + "Hand")
		var way := (wrist - r._rest(side + "ForeArm")).normalized()
		var turned := Basis(Quaternion(Vector3.UP, way))
		for b in 3:  # bracelets
			_ring_of(r, hand, wrist - way * (0.0 + 0.03 * b), turned, 0.064 - 0.002 * b, gold)
		for g in 3:  # rings: across the fingers
			var off := Vector3(0, 0, -0.03 + 0.03 * g)
			r._box(hand, Vector3(0.022, 0.03, 0.024), wrist + way * 0.115 + off + Vector3.UP * 0.045, stone if g == 1 else gold)
			r._box(hand, Vector3(0.02, 0.112, 0.022), wrist + way * 0.115 + off, gold)
	r.scale = Vector3.ONE * float(Config.value("d20_capture", "boss_height"))
	return r


static func _ring_of(r: D4Rig, hand: BoneAttachment3D, at: Vector3, turned: Basis, wide: float, m: Material) -> void:
	var box := r._box(hand, Vector3.ONE * 0.1, at, m, turned)
	var t := TorusMesh.new()
	t.inner_radius = wide - 0.012
	t.outer_radius = wide + 0.004
	t.rings = 14
	t.ring_segments = 6
	box.mesh = t


static func _give_pistol(r: D4Rig) -> void:
	if _pistol == null:
		var s := D18Shapes.new()
		s.box("steel", Vector3(0.03, 0.036, 0.2), Vector3(0, 0.045, -0.07))
		s.box("dark", Vector3(0.026, 0.02, 0.17), Vector3(0, 0.02, -0.065))
		s.box("dark", Vector3(0.028, 0.12, 0.045), Vector3(0, -0.035, 0.012), Basis(Vector3.RIGHT, 0.2))
		s.box("steel", Vector3(0.008, 0.014, 0.01), Vector3(0, 0.068, -0.16))
		_pistol = s.mesh({"steel": D18Shapes.material(Color(0.3, 0.31, 0.34), 0.25, 0.5, 0.1), "dark": D18Shapes.material(Color(0.04, 0.04, 0.045), 0.5)})
	var m := MeshInstance3D.new()
	m.name = "Pistol"
	m.mesh = _pistol
	var hand: BoneAttachment3D = r.joints["r_wrist"]
	hand.add_child(m)
	var wrist := r._rest("RightHand")
	var dir := (wrist - r._rest("RightForeArm")).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.8 else Vector3.BACK
	m.transform = r.skeleton.get_bone_global_rest(r.skeleton.find_bone(hand.bone_name)).affine_inverse() * Transform3D(Basis.looking_at(dir, up), wrist + dir * 0.11 + up * (0.05 - (float(D25Hero._h("pistol_low")) if D25Hero.hero(r) else 0.0)))


# --- walking --------------------------------------------------------------------------------------------------

## `who` goes to `to` in clip `clip`, then plays `after`.
func _walk(who: Node3D, rig: D4Rig, to: Vector3, speed: float, clip: String, after := "", wait := 0.0) -> void:
	_walks = _walks.filter(func(w: Array) -> bool: return w[0] != who)
	_walks.append([who, rig, to, speed, clip, after, wait, false])


func _step_walks(delta: float) -> void:
	for w: Array in _walks.duplicate():
		if not is_instance_valid(w[0]):
			_walks.erase(w)
			continue
		w[6] -= delta
		if w[6] > 0.0:
			continue
		var who: Node3D = w[0]
		var rig: D4Rig = w[1]
		if not w[7]:
			w[7] = true
			who.visible = true
			rig.play(w[4], w[3] / float(PACE[w[4]]), randf() * 0.4)
		var here := _stage.affine_inverse() * who.global_position
		var left: Vector3 = w[2] - here
		left.y = 0.0
		var go := float(w[3]) * delta
		if left.length() <= go:
			who.global_position = _stage * (w[2] as Vector3)
			_walks.erase(w)
			if w[5] == "gone":
				who.visible = false
			elif w[5] != "":
				rig.play(w[5])
			continue
		_turn(who, left, 1.0 - exp(-10.0 * delta))
		who.global_position += _stage.basis * left.normalized() * go


## Turns `who` towards a direction of the stage.
func _turn(who: Node3D, way: Vector3, share: float) -> void:
	var to := _stage.basis * way
	who.global_rotation.y = lerp_angle(who.global_rotation.y, atan2(-to.x, -to.z), share)


func _process(delta: float) -> void:
	super(delta)
	_step_walks(delta)


# --- the pictures ----------------------------------------------------------------------------------------------

func _out_of_breath() -> void:
	_film(func(t: float) -> Array:
		return [_stage * Vector3(-6.4 + t * 0.12, 0.65, 1.5), _stage * Vector3(-2.4, 1.1, 0.1), 52.0, -4.0])
	_fade(0.0, 0.5)
	AudioCues.play("taunt_exhale", 0.85)
	await _pass(_k("breath_seconds"))


func _door() -> void:
	if not running:
		return
	# The bang; they turn round.
	AudioCues.play("door_slam", 0.7)
	AudioCues.play("pk_land_heavy", 0.9)
	_shake = 0.06
	for i in five.size():
		(five[i][1] as D4Rig).play("cap/startle", 1.0, 0.05 * i)
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void: _turn(five[i][0], DOOR - FIVE[i], k * 0.35), 0.0, 1.0, 0.4)
	await _pass(0.55)
	if not running:
		return
	# Out of the door, by twos, past the lens.
	_film(func(t: float) -> Array:
		return [_stage * Vector3(-8.3 + t * 0.1, 0.32, 2.35), _stage * Vector3(-13.0 + t * 0.7, 1.2, 0.0), 66.0, 9.0 - t * 2.0])
	var n := men.size()
	for i in n:
		var r := men[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		r.global_position = _stage * (INSIDE + Vector3(0, 0, 0.25 * side))
		_turn(r, Vector3.RIGHT, 1.0)
		var row := i / 2
		_walk(r, r, Vector3(-8.0 + row * 0.35, 0, side * (1.5 + row * 1.15)) if i < 6 else Vector3(-10.6, 0, 1.7), _k("run_speed"), "cap/run", "cap/aim", 0.17 * i)
	var steps := 0.0
	var t2 := 0.0
	while t2 < 2.3 and running:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t2 += dt
		steps -= dt
		if steps <= 0.0 and t2 < 2.0:
			steps = 0.12
			AudioCues.play("footstep", randf_range(0.8, 1.15))
	for i in 3:
		if running:
			AudioCues.play("blade_catch", 1.7)
			await _pass(0.09)
			AudioCues.play("blade_catch", 1.35)
	await _pass(0.3)


func _golden() -> void:
	boss_man.global_position = _stage * INSIDE
	_turn(boss_man, Vector3.RIGHT, 1.0)
	_walk(boss_man, boss_man, Vector3(-8.7, 0, 0), _k("boss_speed"), "cap/stroll", "cap/stand")
	AudioCues.play("intro_drone")
	# From his shoes up to his face.
	_film(func(t: float) -> Array:
		var x := (_stage.affine_inverse() * boss_man.global_position).x
		var k := smoothstep(0.9, 3.2, t)
		return [_stage * Vector3(x + 2.3 - k * 0.75, 0.3 + k * 1.15, 0.75 - k * 0.2), _stage * Vector3(x, 0.3 + k * 1.38, 0), 48.0 - k * 6.0, 6.0 - k * 9.0])
	var left := 0.45
	var t := 0.0
	while t < _k("boss_seconds") and running:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		left -= dt
		if left <= 0.0 and boss_man.current() == "cap/stroll":
			left = 0.68
			AudioCues.play("footstep", 0.65)


func _order() -> void:
	_walks = _walks.filter(func(w: Array) -> bool: return w[0] != boss_man)
	boss_man.global_position = _stage * Vector3(-8.7, 0, 0)
	_turn(boss_man, Vector3.RIGHT, 1.0)
	boss_man.play("cap/order", 1.0, 0.0)
	_film(func(t: float) -> Array:
		return [_stage * Vector3(-7.25 - t * 0.06, 1.42, -0.62 + t * 0.03), _stage * Vector3(-8.65, 1.74, 0.06), 50.0, -5.0])
	await _pass(0.45)
	if not running:
		return
	D16Bubble.say(self, boss_man, str(Config.value("d20_capture", "boss_name")), str(Config.value("d20_capture", "line")), _k("line_seconds"))
	AudioCues.play("driver_yell", 0.62)
	await _pass(_k("line_seconds"))


func _round_them() -> void:
	# In a ring round the five, open towards the door.
	var n := men.size()
	var mid := Vector3(-2.3, 0, 0.1)
	for i in n:
		var a := deg_to_rad(lerpf(-140.0, 140.0, i / float(maxi(n - 1, 1))))
		_walk(men[i], men[i], mid + Vector3(cos(a), 0, sin(a)) * _k("ring"), _k("run_speed"), "cap/run", "")
	_film(func(t: float) -> Array:
		var a := deg_to_rad(205.0 + t * 7.0)
		return [_stage * (mid + Vector3(cos(a) * 5.6, 2.7 - t * 0.15, sin(a) * 5.6)), _stage * (mid + Vector3(0, 0.95, 0)), 54.0, 4.0])
	var t := 0.0
	var down := false
	while t < 3.0 and running:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		for i in n:
			if not _walks.any(func(w: Array) -> bool: return w[0] == men[i]):
				var to: Vector3 = mid - _stage.affine_inverse() * men[i].global_position
				_turn(men[i], to, 1.0 - exp(-14.0 * dt))
				if men[i].current() != "cap/aim":
					men[i].play("cap/aim", 1.0, 0.0)
					AudioCues.play("blade_catch", randf_range(1.4, 1.8))
		if t > 1.35 and not down:  # the friends first, Player 1 last
			down = true
			for k in range(1, five.size()):
				(five[k][1] as D4Rig).play("cap/giveup", 1.0, 0.06 * k)
	if not running:
		return
	# Over a pistol: Player 1 looks into it, then his hands go up too.
	_put(men[3], FIVE[0] + Vector3(-1.75, 0, -0.35), FIVE[0])
	men[3].play("cap/aim", 1.0, 0.4)
	_film(func(s: float) -> Array:
		return [_stage * (FIVE[0] + Vector3(-1.62 + s * 0.05, 1.72, -0.02)), _stage * (FIVE[0] + Vector3(0, 1.52, -0.04)), 48.0, -5.0])
	AudioCues.play("blade_catch", 1.6)
	AudioCues.play("intro_heartbeat")
	await _pass(0.5)
	if running:
		(five[0][1] as D4Rig).play("cap/giveup", 0.85, 0.0)
	await _pass(_k("face_seconds"))


func _off_the_roof() -> void:
	# One after the other: the five, the seven, the boss.
	var v := _k("walk_speed")
	var apart := 0.95
	var x := -9.6
	for i in five.size():
		var at := Vector3(x + i * apart, 0, 0.12 * (1.0 if i % 2 == 0 else -1.0))
		_put(five[i][0], at, at + Vector3.LEFT)
		_walk(five[i][0], five[i][1], INSIDE + Vector3(-0.3, 0, at.z), v, "cap/upwalk", "gone")
	x += five.size() * apart + 0.5
	for i in men.size():
		var side := -0.55 if i % 2 == 0 else 0.55
		var at := Vector3(x + (i / 2) * 1.15 + (0.35 if i % 2 else 0.0), 0, side)
		_put(men[i], at, at + Vector3.LEFT)
		_walk(men[i], men[i], INSIDE + Vector3(-0.3, 0, side * 0.5), v, "cap/aimwalk", "gone")
	var last := Vector3(x + ceilf(men.size() / 2.0) * 1.15 + 1.1, 0, 0)
	_put(boss_man, last, last + Vector3.LEFT)
	_walk(boss_man, boss_man, INSIDE, v, "cap/stroll", "gone")
	# From beside the door: they come by, the boss last, right at the lens.
	var long := _k("leave_seconds")
	_film(func(t: float) -> Array:
		var k := clampf(t / long, 0.0, 1.0)
		var bx := (_stage.affine_inverse() * boss_man.global_position).x
		return [_stage * Vector3(-10.9 + k * 1.2, 0.95 + k * 0.45, 2.7 - k * 0.5), _stage * Vector3(lerpf(-6.6, bx, smoothstep(0.35, 0.8, k)), 1.15 + 0.3 * k, 0.0), 58.0 - k * 10.0, 4.0 - k * 6.0])
	var steps := 0.0
	var t := 0.0
	while t < long and running:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		steps -= dt
		if steps <= 0.0:
			steps = 0.2
			AudioCues.play("footstep", randf_range(0.75, 1.05))
	if running:
		await _fade(1.0, _k("black_seconds"))
	if running:
		AudioCues.play("intro_heartbeat")
		await _pass(0.6)

class_name D19Mafia
extends Node3D
## Draft 19 M4: the mafia at the second blockade ([d19_mafia] in
## data/draft4.cfg), a part of D19Blockade (blockade.mafia). It starts when the
## police stand behind the wrecks:
##   the cop shouts, a mafia man steps forward and takes over, the cops leave
##   the drivers and the NPC point him out, the mafia threatens
##   two red answers; both end in "BEWARSI", then the end card
## `script` in the data file is the whole talk: [picture, who, words, seconds].
## Two entries are not words: ["cops_leave"] and ["choice"].

signal line_said(who: String, words: String)
signal choice_shown
signal chosen(index: int)

## Who stands where: metres before the second row, metres to the side (the
## side away from Arjun's car is minus). The first of the mafia is the leader.
const MAFIA := [Vector2(1.9, 0.0), Vector2(2.5, -1.5), Vector2(2.4, 1.5), Vector2(1.5, -0.8), Vector2(1.5, 0.85), Vector2(1.7, -2.5), Vector2(1.6, 2.6)]
const OTHERS := [Vector2(3.1, -4.0), Vector2(2.4, -5.1), Vector2(3.5, -5.3)]
const LEADER_TO := 3.3

var blockade: D19Blockade
var running := false
var finished := false
var answer := -1
var gang: Array[D4Rig] = []
var others: Array[D4Rig] = []  # two drivers, the NPC
var newcomers: Array[D4Rig] = []  # Draft 20: they come onto the last roof behind the leader
var _at := 0
var _t := 0.0
var _waiting := ""  # "", line, leave, choice, rage
var _box: D18Box
var _choice: CanvasLayer
var _shout: Label
var _shout_layer: CanvasLayer


static func on() -> bool:
	return Config.has_value("d19_mafia", "enabled") and bool(Config.value("d19_mafia", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_mafia", key)


static func _f(key: String) -> float:
	return float(_c(key))


# --- the people (made while the lane scene plays) ---------------------------------------

func build(b: D19Blockade) -> void:
	blockade = b
	var skins: Array = _c("skins")
	for i in MAFIA.size():
		var r := D4Rig.new()
		r.setup(HumanoidRig.Look.PLAYER, _c("white"), false, (_c("white") as Color).darkened(0.05))
		_dress_mafia(r, i, skins[i % skins.size()])
		r.scale = Vector3.ONE * float((_c("heights") as Array)[i % (_c("heights") as Array).size()])
		_keep(r, gang)
		await get_tree().process_frame
	for i in 3:
		var r := D4Rig.new()
		if i < 2:
			r.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"), true, (Config.value("humanoid", "driver_trouser_colors") as Array)[i])
		else:
			r.setup(HumanoidRig.Look.PLAYER, _c("npc_shirt"), false, _c("npc_trousers"))
			D27Cast.one(r, "npcs", 0)
		_keep(r, others)
		await get_tree().process_frame
	if D20Roof.on():
		for c: Array in D20Roof.CAST.slice(D20Roof.NEW):
			var r := D20Roof.make_rig(c[0], c[1])
			D20Roof.give_weapon(r, c[2])
			_keep(r, newcomers)
			await get_tree().process_frame


func _keep(r: D4Rig, list: Array[D4Rig]) -> void:
	add_child(r)
	r.visible = false
	r.process_mode = Node.PROCESS_MODE_DISABLED
	list.append(r)


## All in white: long sleeves, a long shirt, white shoes; gold chains, a gold
## watch, a moustache; the leader also has dark glasses and a thicker chain.
## `cloth`: another colour than white (Draft 20: the Mafia Boss, D20Capture).
static func _dress_mafia(r: D4Rig, i: int, skin: Color, cloth: Color = _c("white")) -> void:
	if D27Cast.on():  # Draft 27: real bodies: 0 the Mini Boss, the others his men
		D27Cast.suit_up(r, "mini" if i == 0 else (D27Cast.k("mafia") as Array)[i % (D27Cast.k("mafia") as Array).size()])
		return
	var white := D18Shapes.material(cloth, 0.75)
	var gold := D18Shapes.material(_c("gold"), 0.25, 0.7, 0.25)
	var dark := D18Shapes.material(Color(0.03, 0.025, 0.02), 0.5)
	var skin_m := D18Shapes.material(skin, 0.8)
	var old_skin: Color = Config.value("humanoid", "skin_color")
	var old_shoes: Color = Config.value("humanoid", "player_shoe_color")
	for piece: MeshInstance3D in r._pieces:
		var m := piece.material_override as StandardMaterial3D
		if m == null:
			continue
		if m.albedo_color.is_equal_approx(old_skin):
			var bone := (piece.get_parent() as BoneAttachment3D).bone_name
			piece.material_override = white if bone.ends_with("ForeArm") else skin_m
		elif m.albedo_color.is_equal_approx(old_shoes):
			piece.material_override = white
	var chest: BoneAttachment3D = r.joints["chest"]
	var front := D4Rig.TORSO.z / 2.0
	var neck := r._rest("Neck").y
	var low := r._rest("Spine").y
	if D19Clothes.of(r):
		D19Clothes.outfit(r, "kurta", {"shirt": cloth, "trousers": cloth.darkened(0.08), "belt": _c("gold")})
	else:
		r._box(r.joints["hips"], Vector3(D4Rig.TORSO.x * 1.04, 0.24, D4Rig.TORSO.z * 1.1), Vector3(0, low - 0.09, 0), white)
	r._box(chest, Vector3(0.13, 0.05, 0.02), Vector3(0, neck - 0.02, front + 0.004), skin_m)  # open collar
	# The chains: a V each, with a pendant at the bottom.
	var thick := 0.03 if i == 0 else 0.02
	for k in (3 if i == 0 else 1 + i % 2):
		var deep := 0.13 + 0.07 * k
		var wide := 0.075 + 0.012 * k
		for s: float in [-1.0, 1.0]:
			var a := Vector3(s * wide, neck + 0.005, front + 0.016)
			var e := Vector3(0, neck - deep, front + 0.02)
			r._box(chest, Vector3(thick, a.distance_to(e) + 0.01, 0.016), (a + e) / 2.0, gold, Basis(Vector3.BACK, -atan2(s * wide, neck + 0.005 - e.y)))
		if k == 0 or i == 0:
			r._box(chest, Vector3(0.05, 0.055, 0.02), Vector3(0, neck - deep - 0.025, front + 0.022), gold, Basis(Vector3.BACK, PI / 4.0))
	var wrist := r._rest("LeftHand")
	var way := (wrist - r._rest("LeftForeArm")).normalized()
	var watch := r._box(r.joints["l_wrist"], Vector3(0.1, 0.1, 0.1), wrist - way * 0.02, gold, Basis(Vector3.BACK, PI / 2.0) if D19Clothes.of(r) else Basis())
	if D19Clothes.of(r):  # round like the sleeve
		var band := CylinderMesh.new()
		band.top_radius = 0.058
		band.bottom_radius = 0.058
		band.height = 0.035
		band.radial_segments = 14
		band.rings = 1
		watch.mesh = band
	var head: BoneAttachment3D = r.joints["head"]
	var hy := r._rest("Head").y - 0.02
	var hz := r._rest("Head").z - 0.01
	r._box(head, Vector3(0.14, 0.028, 0.03), Vector3(0, hy + 0.062, hz + 0.122), dark)
	for s: float in [-1.0, 1.0]:
		r._box(head, Vector3(0.028, 0.05, 0.028), Vector3(s * 0.064, hy + 0.045, hz + 0.12), dark)
	if i == 0:
		r._box(head, Vector3(0.21, 0.05, 0.03), Vector3(0, hy + 0.152, hz + 0.122), dark)
		for s: float in [-1.0, 1.0]:
			r._box(head, Vector3(0.012, 0.025, 0.2), Vector3(s * 0.108, hy + 0.155, hz + 0.03), dark)


# --- the scene ------------------------------------------------------------------------------

func begin() -> void:
	running = true
	finished = false
	answer = -1
	_at = -1
	line_up()
	_box = D18Box.new()
	add_child(_box)
	_next()


## Everyone in his place before the second row.
func line_up() -> void:
	var s := float(blockade.lead_side)
	for i in gang.size():
		_stand(gang[i], blockade._spot(MAFIA[i].x, MAFIA[i].y * s))
	for i in others.size():
		_stand(others[i], blockade._spot(OTHERS[i].x, OTHERS[i].y * s))


func _stand(r: D4Rig, where: Vector3) -> void:
	r.position = where
	r.visible = true
	r.process_mode = Node.PROCESS_MODE_INHERIT
	var to := blockade._spot(6.4, 0.0) - where
	r.rotation.y = atan2(-to.x, -to.z)
	D18Stand.play(r)
	r.anim.seek(randf() * 3.0)


func reset() -> void:
	running = false
	finished = false
	_waiting = ""
	for r in gang + others + newcomers:
		r.visible = false
		r.process_mode = Node.PROCESS_MODE_DISABLED
	for n: Node in [_box, _choice, _shout_layer]:
		if is_instance_valid(n):
			n.queue_free()
	_box = null
	_choice = null
	_shout_layer = null


func _next() -> void:
	if not running:
		return
	_at += 1
	_t = 0.0
	var talk: Array = _c("script")
	if _at >= talk.size():
		_end()
		return
	var e: Array = talk[_at]
	var with_cops := blockade.race.chase != null
	match str(e[0]):
		"cops_leave":
			if not with_cops:
				_next()
				return
			_waiting = "leave"
			blockade.race.chase.leave()
			return
		"choice":
			_waiting = "choice"
			_show_choice()
			return
		"cops":
			if not with_cops:
				_next()
				return
	_picture(str(e[0]))
	var words := str(e[2])
	if words == "{answer}":
		words = str((_c("answers") as Array)[answer])
	if str(e[0]) == "rage":
		_rage(words)
		return
	_waiting = "line"
	if str(e[0]) == "cops" and _at == 0:
		blockade.race.chase.step_forward()
	_box.done.connect(_next, CONNECT_ONE_SHOT)
	_box.say(str(e[1]), words, float(e[3]))
	line_said.emit(str(e[1]), words)


func step(delta: float) -> void:
	if not running:
		return
	_t += delta
	# The leader steps forward with his first words.
	if _at >= 1:
		var r := gang[0]
		var goal := blockade._spot(LEADER_TO, 0.0)
		if r.position.distance_to(goal) > 0.03:
			if r.current() != "walk":
				r.play("walk", 0.8)
			r.position = r.position.move_toward(goal, 1.1 * delta)
		elif r.current() == "walk":
			D18Stand.play(r)
	if _waiting == "leave" and _t > _f("leave_seconds"):
		blockade.race.chase.gone()
		_next()
	elif _waiting == "rage":
		if _shout:
			_shout.scale = Vector2.ONE * (1.0 + 0.35 * exp(-_t * 5.0) + 0.02 * sin(_t * 50.0) * exp(-_t))
		if _t > _f("rage_seconds"):
			_next()


## The camera for each speaker (metres before the second row, side, height).
func _picture(who: String) -> void:
	var b := blockade
	var s := float(b.lead_side)
	b._shot = "talk"
	var light := Vector3(4.6, 0.0, 3.4)
	match who:
		"cops":
			b.look_from(Vector3(15.6, 0.2 * s, 1.7), Vector3(21.5, -0.3 * s, 1.2), 46.0)
			light = Vector3(16.5, 0.0, 3.4)
		"mafia":
			b.look_from(Vector3(5.75, 0.1 * s, 1.75), Vector3(2.0, 0.0, 1.15), 52.0)
		"drivers":
			b.look_from(Vector3(5.7, -2.5 * s, 1.65), Vector3(3.0, -4.8 * s, 1.2), 46.0)
			light = Vector3(5.2, -3.6 * s, 3.2)
		"hero":
			b.look_from(Vector3(4.0, 0.1 * s, 1.65), Vector3(6.4, -0.1 * s, 1.35), 50.0)
			light = Vector3(4.2, 0.0, 3.0)
		"rage":
			b.look_from(Vector3(5.6, -0.2 * s, 1.15), Vector3(2.2, 0.0, 1.35), 50.0)
	b._light.position = b._spot(light.x, light.y) + Vector3.UP * light.z


# --- the two answers ---------------------------------------------------------------------------

func _show_choice() -> void:
	_picture("hero")
	_choice = CanvasLayer.new()
	_choice.layer = 114
	add_child(_choice)
	var list: Array = _c("options")
	for i in list.size():
		var b := Button.new()
		b.name = "Option%d" % (i + 1)
		b.text = str(list[i])
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 46)
		for state: String in ["normal", "hover", "pressed"]:
			var st := StyleBoxFlat.new()
			st.bg_color = (_c("option_color") as Color).lightened(0.15 if state == "hover" else 0.0).darkened(0.3 if state == "pressed" else 0.0)
			st.border_color = Color(1, 0.75, 0.7)
			st.set_border_width_all(4)
			st.set_corner_radius_all(18)
			b.add_theme_stylebox_override(state, st)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(state, Color.WHITE)
		b.anchor_left = 0.5
		b.anchor_right = 0.5
		b.anchor_top = 1.0
		b.anchor_bottom = 1.0
		b.offset_left = -640 + i * 660
		b.offset_right = -20 + i * 660
		b.offset_top = -250
		b.offset_bottom = -110
		b.pressed.connect(_choose.bind(i))
		_choice.add_child(b)
	AudioCues.play("choice_tick")
	choice_shown.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if _waiting == "choice" and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_1, KEY_2]:
			_choose(0 if event.physical_keycode == KEY_1 else 1)
			get_viewport().set_input_as_handled()


func _choose(i: int) -> void:
	if _waiting != "choice":
		return
	_waiting = ""
	answer = i
	_choice.queue_free()
	_choice = null
	chosen.emit(i)
	_next()


# --- both answers: "BEWARSI" ----------------------------------------------------------------------

func _rage(words: String) -> void:
	_waiting = "rage"
	for i in gang.size():
		var clip := str((_c("rage_clips") as Array)[i % (_c("rage_clips") as Array).size()])
		gang[i].play(clip, 1.0, 0.1 * i)
	for r in others:
		r.play("fight_idle")
	AudioCues.play("driver_yell", 0.8)
	AudioCues.play("snap_scream", 0.85)
	blockade.race.shake = 0.12
	_shout_layer = CanvasLayer.new()
	_shout_layer.layer = 60
	add_child(_shout_layer)
	_shout = Label.new()
	_shout.text = words
	_shout.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_shout.offset_top = 90
	_shout.offset_bottom = 330
	_shout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shout.pivot_offset = Vector2(get_viewport().get_visible_rect().size.x / 2.0, 120)
	_shout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shout.add_theme_font_size_override("font_size", 190)
	_shout.add_theme_color_override("font_color", Color(1, 0.12, 0.06))
	_shout.add_theme_color_override("font_outline_color", Color.BLACK)
	_shout.add_theme_constant_override("outline_size", 30)
	_shout_layer.add_child(_shout)
	line_said.emit("rage", words)


func _end() -> void:
	running = false
	finished = true
	_waiting = ""
	if is_instance_valid(_shout_layer):
		_shout_layer.queue_free()
	_shout_layer = null
	_shout = null
	blockade.run_away()


## SKIP AREA: the words and buttons go away.
func skip() -> void:
	running = false
	for n: Node in [_box, _choice, _shout_layer]:
		if is_instance_valid(n):
			n.queue_free()
	_box = null
	_choice = null
	_shout_layer = null
	_shout = null
	_waiting = ""

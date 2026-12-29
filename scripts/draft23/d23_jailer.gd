class_name D23Jailer
extends D23Film
## Draft 23, event 1 "The Jailer": behind the roof door Arjun is snatched with a chain, Player 1 runs after him
## through the building and drops the roof pool on the Jailer. Twelve buttons (D23Ask), 15 steps (_beats), each
## played by D23Film; the rooms and what moves in them: D23Place; own moves: D23Poses; sounds: D23Sounds.
## Words, times and switches: [d23_event1]. Begins at D22Story._end; alone: scenes/test/jailer.tscn (F6).
##   var e := D23Jailer.new(); add_child(e); await e.prepare(); e.play_from(); await e.over

const DEEP := -440.0   # so far under the palace
const LOW := D23Place.LOW
const HALF := 180.0    # looks back
# Where the four stand when the chandelier comes down, and how they lie under it.
const UNDER := [Vector3(-0.85, LOW, -107.3), Vector3(0.8, LOW, -107.5), Vector3(-0.4, LOW, -108.7), Vector3(0.7, LOW, -108.9)]
const LAID := [35.0, -50.0, 120.0, -140.0]

var place: D23Place
var sounds: D23Sounds
var _hand := 2.1       # how high his hands are when he hangs
var _trails: Array[D22Trail] = []
var _next_trail := 0
var _muzzle: OmniLight3D
var _level := 0.0
var _before: Environment


static func allowed() -> bool:
	return Config.has_value("d23_event1", "enabled") and bool(Config.value("d23_event1", "enabled"))


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## In the palace: everything else stands still and is hidden until it is over.
static func in_palace(from: Node, e: D23Jailer = null) -> void:
	var scene := from.get_tree().current_scene
	var was: Array = []
	for c in scene.get_children():
		was.append([c, c.process_mode, c.get("visible")])
		c.process_mode = Node.PROCESS_MODE_DISABLED
		if c is Node3D or c is CanvasLayer:
			c.visible = false
		for u in c.find_children("*", "CanvasLayer", true, false):
			was.append([u, u.process_mode, u.visible])
			u.visible = false
	var before := from.get_viewport().get_camera_3d()
	if e == null:
		e = D23Jailer.new()
	scene.add_child(e)
	await e.prepare()
	e.play_from()
	await e.over
	for w: Array in was:
		if is_instance_valid(w[0]):
			w[0].process_mode = w[1]
			if w[2] != null:
				w[0].visible = w[2]
	if is_instance_valid(before):
		before.make_current()
	e.queue_free()


func prepare() -> void:
	position.y = DEEP
	make_screen(str(Config.value(section, "skip")))
	_skip.visible = false
	var t0 := Time.get_ticks_msec()
	cam.environment = _air()
	place = _new_place()
	add_child(place)
	await place.build()
	sounds = D23Sounds.new()
	add_child(sounds)
	await _people()
	for i in 6:
		var tr := D22Trail.new()
		tr.top_level = true
		add_child(tr)
		_trails.append(tr)
	rush = D23Rush.new()
	add_child(rush)
	rush.make((men["p"] as Man).rig)
	_muzzle = OmniLight3D.new()
	_muzzle.omni_range = 6.0
	_muzzle.light_color = Color(1.0, 0.8, 0.45)
	_muzzle.light_energy = 0.0
	add_child(_muzzle)
	beats = _beats()
	print("[D23Jailer] ready after %d ms, %d steps (d23_jailer.gd; [d23_event1])" % [Time.get_ticks_msec() - t0, beats.size()])


func _new_place() -> D23Place:
	return D23Place.new()


func _air() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.018, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.56, 0.74)
	e.ambient_light_energy = _p("ambient")
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = _p("brightness")
	e.adjustment_enabled = true
	e.adjustment_saturation = _p("color")
	e.adjustment_contrast = _p("contrast")
	e.fog_enabled = true
	e.fog_light_color = Color(0.03, 0.036, 0.05)
	e.fog_density = 0.011
	if not D19Detail.low():
		e.glow_enabled = true
		e.glow_intensity = 0.7
		e.glow_bloom = 0.05
	D39Grade.look(e, "jailer")
	return e


static func _p(key: String) -> float:
	return float(Config.value("d23_place", key))


# --- who plays ------------------------------------------------------------------------------------------------------------

func _people() -> void:
	var tree := get_tree()
	var p := D4Rig.new()
	p.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"), false, Config.value("humanoid", "player_trouser_color"))
	add_man("p", p)
	D18Suit.wear(p)
	await D19Moves.prepare(p, tree)
	_moves(p)
	_hand = D19Moves.reach(p)
	D20Capture._give_pistol(p)
	_gun(p).mesh = D22Pistol.mesh()
	D22Hands.give(p)
	for e: Array in [["a", 0], ["k", 3]]:
		var r := D4Rig.new()
		r.setup(HumanoidRig.Look.PLAYER, Config.value("d18_opening", "friend_shirts")[e[1]], false, Config.value("d18_opening", "friend_trousers")[e[1]])
		add_man(e[0], r)
		D18Suit.friend(r, e[1])
		_moves(r)
		await tree.process_frame
	add_man("j", _jailer())
	_moves((men["j"] as Man).rig)
	await tree.process_frame
	for i in 4:
		var g := D22Guard._man(i)
		add_man("g%d" % i, g)
		_moves(g)
		D20Capture._give_pistol(g)
		D22Hands.give(g)
		await tree.process_frame
	var who: Array = Config.value("d23_event1", "names")
	for i in 5:
		(men[["p", "a", "k", "j", "g0"][i]] as Man).node.set_meta("said", who[i])


func _moves(r: D4Rig) -> void:
	D21Moves.give(r)
	D22Moves.give(r)
	D22Doings.give(r)
	D19Moves.give(r)
	D20Moves.give_armed(r)
	D23Poses.give(r)


static func _gun(r: D4Rig) -> MeshInstance3D:
	return r.find_child("Pistol", true, false)


## Very big, shaved head, a sleeveless black kurta, chain over his shoulder and a ring of keys at the belt.
func _jailer() -> D4Rig:
	var black := Color(0.03, 0.028, 0.032)
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, black, false, Color(0.05, 0.045, 0.045))
	if D27Cast.one(r, "jailer", 0):  # Draft 27: a real body; iron on his arms, the keys at his hip
		_iron(r)
		return r
	D19Clothes.outfit(r, "kurta", {"shirt": black, "trousers": Color(0.05, 0.045, 0.045), "belt": Color(0.2, 0.1, 0.05)})
	var skin := D18Shapes.material(Config.value("d23_event1", "jailer_skin"), 0.62)
	var plain: Color = Config.value("humanoid", "skin_color")
	var iron := D18Shapes.material(Color(0.1, 0.1, 0.11), 0.4, 0.4)
	for q in r._pieces.duplicate():
		var m := q.material_override as StandardMaterial3D
		var bone := (q.get_parent() as BoneAttachment3D).bone_name
		if m and m.albedo_color.is_equal_approx(plain):
			q.material_override = skin
		if bone.ends_with("Head") and q.mesh is BoxMesh and (q.mesh as BoxMesh).size.is_equal_approx(Vector3(0.23, 0.06, 0.25)):
			q.visible = false  # no hair
	# Bare arms over the sleeves, thick ones.
	for side: String in ["Left", "Right"]:
		for e: Array in [["Arm", "ForeArm", 0.155], ["ForeArm", "Hand", 0.125]]:
			var a := r._rest(side + str(e[0]))
			var z := r._rest(side + str(e[1]))
			var limb := r._limb(r._attach(side + str(e[0])), a, z, e[2], e[2], skin)
			var c := CapsuleMesh.new()
			c.radius = float(e[2]) / 2
			c.height = a.distance_to(z) + float(e[2]) * 0.9
			c.radial_segments = 14
			c.rings = 4
			limb.mesh = c
		var w := r._rest(side + "Hand")
		var band := r._limb(r._attach(side + "ForeArm"), w - (w - r._rest(side + "ForeArm")).normalized() * 0.1, w, 0.145, 0.145, iron)
		band.name = "Band"
	# A heavy beard makes the head without hair readable; the keys hang at his right hip.
	var head: BoneAttachment3D = r.joints["head"]
	var h := r._rest("Head")
	r._box(head, Vector3(0.17, 0.09, 0.07), h + Vector3(0, 0.02, 0.1), D18Shapes.material(Color(0.05, 0.035, 0.03), 0.9))
	_keys(r, 0.23)
	r.scale = Config.value("d23_event1", "jailer_size")
	return r


func _keys(r: D4Rig, out: float) -> void:
	var hip: BoneAttachment3D = r.joints["hips"]
	var gold := D18Shapes.material(Color(0.8, 0.6, 0.22), 0.3, 0.6, 0.15)
	for k in 5:
		r._box(hip, Vector3(0.018, 0.13, 0.03), r._rest("Hips") + Vector3(-out, -0.12 - 0.012 * (k % 2), 0.03 * (k - 2)), gold, Basis(Vector3.RIGHT, 0.16 * (k - 2)))


## Draft 27: iron round his wrists, for the real body.
func _iron(r: D4Rig) -> void:
	_keys(r, float(D27Cast.k("keys_out")))
	var iron := D18Shapes.material(Color(0.1, 0.1, 0.11), 0.4, 0.4)
	for side: String in ["Left", "Right"]:
		var w := r._rest(side + "Hand")
		var up := (w - r._rest(side + "ForeArm")).normalized()
		var band := r._limb(r._attach(side + "ForeArm"), w - up * 0.09, w - up * 0.015, 0.1, 0.1, iron)
		band.name = "Band"
		var c := CylinderMesh.new()
		c.top_radius = float(D27Cast.k("iron"))
		c.bottom_radius = c.top_radius * 1.12
		c.height = 0.075
		c.radial_segments = 16
		c.rings = 1
		band.mesh = c


# --- small helps for the steps -----------------------------------------------------------------------------------------------

func talk(key: String) -> void:
	var l: Array = (Config.value(section, "lines") as Dictionary)[key]
	say(str((men[l[0]] as Man).node.get_meta("said")) if men.has(l[0]) else str(l[0]), str(l[1]), float(l[2]))


func cue(named: String, pitch := 1.0) -> Callable:
	return func() -> void: AudioCues.play(named, pitch)


func snd(named: String, pitch := 1.0) -> Callable:
	return func() -> void: sounds.play(named, pitch)


func hit(power: float, named: String, pitch := 1.0) -> Callable:
	return func() -> void:
		bump(power)
		AudioCues.play(named, pitch)


## He comes down on his feet, hands or shoulder: dust, a jolt, and stones when it is hard.
func land(power: float, named := "pk_land_heavy") -> Callable:
	return func() -> void:
		bump(power, at("p"), 0.6 + 0.5 * power)
		AudioCues.play(named, randf_range(0.9, 1.02))
		if power >= 1.0:
			AudioCues.play("grab_grunt", 0.8)
			rush.chips(at("p"), "stone", 0.55)


## A foot hammers against the wall: plaster comes off.
func wall_step(pitch: float) -> Callable:
	return func() -> void:
		bump(0.42, at("p"), 0.55)
		rush.chips(at("p"), "stone", 0.35, true)
		AudioCues.play("pk_land", pitch)
		AudioCues.play("pk_step", pitch * 0.8)


## A ton of iron on the floor.
func _gate_down(i: int) -> void:
	var here := v(0, 0, D23Place.GATE[i])
	bump(1.7, here, 1.3, 3.0)
	for x: float in [-1.1, 1.1]:
		rush.puff(here + v(x, 0, 0), 1.0)
	rush.chips(here, "stone", 0.8)
	place.spark(here + v(0, 0.1, 0), true)
	get_tree().create_timer(0.15).timeout.connect(func() -> void: place.sparks.emitting = false)
	AudioCues.play("car_crash_1", 0.62)
	AudioCues.play("door_slam", 0.5)
	AudioCues.play("pk_land_heavy", 0.6)
	sounds.play("chain", 0.6)


## Half a ton of brass on four men.
func _chandelier_down() -> void:
	var here := v(0, LOW, D23Place.HOOK.z)
	bump(2.4, here, 2.2, 7.0)
	for k in 4:
		rush.puff(here + v([1.7, -1.7, 0, 0][k], 0, [0, 0, 1.7, -1.7][k]), 1.7)
	rush.chips(here + v(0, 0.2, 0), "stone", 1.5)
	for c: Array in [["car_total", 0.75], ["glass_break", 0.8], ["pk_land_heavy", 0.5], ["pool_boom", 0.7], ["fin_crush", 0.8]]:
		AudioCues.play(c[0], c[1])


## The clock roll over a thing whose middle is `mid` (D19Runner._over, boxspin): its way as keys of a path.
static func _spin(from: float, secs: float, mid: Vector3) -> Array:
	var keys := [[0.0, 0.0, -2.05], [0.08, 0.2, -1.43], [0.16, 0.66, -0.45], [0.28, 0.8, 0.1], [0.48, 0.78, 0.95], [0.62, 0.62, 1.6], [0.74, 0.36, 2.2], [0.83, 0.14, 2.65], [0.92, 0.0, 3.05], [1.0, 0.0, 3.35]]
	var out: Array = []
	for j in 33:
		var q := j / 32.0
		var i := 0
		while i < keys.size() - 2 and q > float(keys[i + 1][0]):
			i += 1
		var w := (q - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0]))
		var c: Array = [1, 2].map(func(k: int) -> float: return cubic_interpolate(keys[i][k], keys[i + 1][k], keys[maxi(i - 1, 0)][k], keys[mini(i + 2, keys.size() - 1)][k], w))
		out.append([from + secs * q, mid + Vector3(0, maxf(c[0], 0.0), -float(c[1]))])
	return out


func line(key: String) -> Callable:
	return func() -> void: talk(key)


func armed(who: String, yes: bool) -> void:
	_gun((men[who] as Man).rig).visible = yes


## A shot from his pistol (`who`) or from a place to `to`, all in this event's own places.
func shot(who: String, to: Vector3, loud := true) -> void:
	var from := to_local(_gun((men[who] as Man).rig).global_transform * Vector3(0, 0.045, -0.36))
	var tr := _trails[_next_trail]
	_next_trail = (_next_trail + 1) % _trails.size()
	tr.fly(to_global(from), to_global(to))
	_muzzle.position = from
	_muzzle.light_energy = 5.0
	create_tween().set_ignore_time_scale(true).tween_property(_muzzle, "light_energy", 0.0, 0.12)
	AudioCues.play("car_crash_2" if loud else "stick_hit_heavy", 2.2 if loud else 1.7)
	place.spark(to, true)
	get_tree().create_timer(0.12).timeout.connect(func() -> void: place.sparks.emitting = false)


func at(who: String) -> Vector3:
	return (men[who] as Man).node.position


func b_at(who: String, named: String) -> Vector3:
	return to_local(bone(who, named))


func _sets(which: Array) -> void:
	place.show_rooms(which)
	place.no_chain()
	place.spark(Vector3.ZERO, false)
	place.keys(Vector3.INF)
	var i := n - (1 if n > 2 else 0)  # (without step 2b)
	place.gate(0, 2.9 if i < 2 else 0.0)
	place.gate(1, 2.0 if i < 6 else 0.0)
	place.door(0.0 if i < 11 else 1.0)
	place.lid(0.0 if i < 12 else 9.0)
	place.water(0.0, 0.0)
	place.drop_chandelier(0.0, 0.0 if i < 9 else 60.0)
	place.alarm(false)
	armed("p", now() in ["hook", "drop", "kick", "standoff", "flood"])
	for k in 4:
		armed("g%d" % k, true)


func _again() -> void:
	sounds.quiet()
	_line.text = ""


func stop() -> void:
	if running:
		sounds.quiet()
		for c: String in ["intro_heartbeat", "intro_drone", "rain_loop"]:
			AudioCues.stop(c)
	super()


func _exit_tree() -> void:
	super()
	for c: String in ["intro_heartbeat", "intro_drone"]:
		AudioCues.stop(c)


## How far the chandelier has swung, `s` seconds after he has caught it.
static func swung(s: float) -> float:
	return 0.92 * sin(maxf(s, 0.0) * 1.3) * exp(-maxf(s - 1.3, 0.0) * 0.22)


## The one who hangs on its chain.
func _on_chandelier(s: float) -> void:
	var a := swung(s)
	place.chandelier(a, 0.0)
	var p: Man = men["p"]
	var up := Basis(Vector3.RIGHT, a * 0.85)
	p.node.position = D23Place.on_chain(a, 3.35) - up * Vector3(0, _hand, -0.16)
	p.node.rotation = Vector3(a * 0.85, 0, 0)


## How high the water stands in the room `s` seconds after the ceiling has come down.
static func flooded(s: float) -> float:
	return 0.62 * smoothstep(0.1, 1.3, s) * (1.0 - 0.72 * smoothstep(3.0, 9.0, s))


# --- the steps ----------------------------------------------------------------------------------------------------------------

func _beats() -> Array:
	var out: Array = []
	var run := "pk/sprint"
	var h := D23Place.HOOK

	# 1. In through the roof door; “Too easy”; keys jingle in the dark.
	out.append({"name": "walk", "secs": 8.6, "sets": ["a"], "men": {
		"p": {"path": [[0, v(0.55, 0, 1.2)], [6.4, v(0.5, 0, -6.6)]], "clips": [[0, "walk", 0, 0.9], [6.4, "jl/stand"]]},
		"a": {"path": [[0, v(-0.15, 0, -0.9), HALF], [6.2, v(0.1, 0, -8.7), HALF]], "clips": [[0, "walk", 0, -0.9], [6.2, "jl/stand"]]},
		"k": {"path": [[0, v(-0.8, 0, 2.0)], [6.6, v(-0.75, 0, -5.6)]], "clips": [[0, "walk", 0, 0.87], [6.6, "jl/stand"]]}},
		"cam": [[0, "", [v(0.9, 1.25, -7.5), v(-0.1, 1.35, 0), 52], [v(0.9, 1.25, -10.5), v(0, 1.35, -3.5), 48]],
			[2.3, "a", [v(0.05, 1.55, 1.75), v(0.02, 1.5, 0), 46], [v(-0.05, 1.55, 1.5), v(0.02, 1.52, 0), 40]],
			[5.2, "a", [v(-1.1, 1.5, -1.9), v(0.15, 1.45, 1.4), 46], [v(-1.0, 1.5, -1.7), v(0.15, 1.45, 1.4), 40]],
			[6.7, "", [v(-0.9, 0.16, -7.4), v(0.35, 0.65, -20), 46], [v(-0.7, 0.16, -7.9), v(0.25, 0.7, -20), 40]]],
		"do": [[0.0, func() -> void: AudioCues.play("intro_drone"); AudioCues.play("door_slam", 0.7)], [1.2, snd("drip")], [2.6, line("easy")], [3.5, snd("drip", 0.9)], [5.4, snd("drip", 1.1)],
			[6.3, func() -> void: sounds.play("keys"); AudioCues.stop("intro_drone")], [7.6, snd("keys", 0.85)]]})

	# 2. The chain; HOLD ON; both are dragged; the gate shuts Kiran out; the fingers slip.
	var down0 := 2.86 + D23Place.gate_time(2.9)
	out.append({"name": "snatch", "secs": 5.3, "sets": ["a", "b"], "men": {
		"p": {"path": [[0, v(0.5, 0, -6.6)], [1.35, v(0.42, 0, -6.75)], [1.95, v(0.2, 0, -8.2), 0, 0.25], [2.0, v(0.1, 0, -8.6)], [3.3, v(0.05, 0, -19.6)], [4.5, v(0.05, 0, -21.0)], [5.3, v(0.05, 0, -21.6)]], "clips": [[0, "jl/stand"], [1.3, "jl/dive", 0.65], [1.95, "jl/dragged"], [4.8, "jl/hooked", 0, 0.4]]},
		"a": {"path": [[0, v(0.1, 0, -8.7), HALF], [0.55, v(0.1, 0, -8.7), HALF, 0.12], [1.0, v(0.1, 0, -10.0), HALF], [1.95, v(0.1, 0, -10.6), HALF], [3.3, v(0.05, 0, -22.0), HALF], [4.5, v(0.05, 0, -23.4), HALF], [5.3, v(0.0, 0, -37), HALF]], "clips": [[0, "jl/stand"], [0.5, "jl/trip", 0.45], [1.0, "jl/dragged"]]},
		"k": {"path": [[0, v(-0.75, 0, -5.6)], [1.5, v(-0.75, 0, -5.6)], [3.5, v(-0.35, 0, -15.0)]], "clips": [[0, "jl/stand"], [1.5, run, 0, 1.1], [3.48, "hit_body", 1.0], [4.3, "npc_scared"]]}},
		"cam": [[0, "", [v(-1.15, 0.2, -11.4), v(0.25, 0.75, -7.8), 52], [v(-1.1, 0.22, -11.0), v(0.2, 0.55, -8.2), 48]],
			[1.25, "", [v(-1.25, 0.55, -9.6), v(0.25, 0.4, -8.4), 58, 4], [v(-1.25, 0.4, -10.2), v(0.15, 0.25, -9.4), 50, -4]],
			[2.05, "a", [v(-1.0, 0.34, -0.9), v(0.05, 0.25, 1.35), 74, -8], [v(-0.7, 0.24, -1.2), v(0.0, 0.25, 1.6), 68, 7]],
			[3.12, "", [v(0.95, 0.4, -20.6), v(-0.2, 1.35, -15.6), 58, 3], [v(0.95, 0.36, -20.9), v(-0.3, 1.1, -15.6), 48, 0]],
			[4.35, "p", [v(-0.75, 0.3, -2.4), v(0.0, 0.25, -0.6), 50], [v(-0.6, 0.35, -2.7), v(0.0, 0.3, 0), 46]]],
		"fx": [[0.42, 1.0, 0.8, 0.6], [1.95, 3.12, 1.0, 1.0]],
		"slow": [[down0 - 0.12, down0, 0.45]],
		"do": [[0.02, snd("chain")], [0.42, hit(0.9, "whip" if AudioCues.has_cue("whip") else "stick_swing")], [0.55, snd("chain", 1.2)], [0.85, func() -> void: bump(1.1, at("a"), 1.0); AudioCues.play("pk_land_heavy"); AudioCues.play("grab_grunt", 0.9)], [1.35, cue("dash_whoosh")], [1.95, func() -> void: bump(1.0, at("p"), 0.9); AudioCues.play("grab_grunt"); AudioCues.play("pk_land_heavy", 0.9)],
			[2.2, snd("chain")], [2.7, snd("chain", 0.8)], [2.86, cue("spark_zap", 0.7)], [down0, _gate_down.bind(0)], [down0 + 0.13, hit(0.5, "door_slam", 0.6)], [3.6, line("go")], [4.45, hit(0.5, "driver_yell", 1.1)], [4.6, snd("chain", 1.15)]],
		"holds": [[1.95, 4.5, "p", "RightHand", "a", "LeftHand"]],
		"each": func(t_: float) -> void:
			var u := t_ - down0
			place.gate(0, D23Place.gate_fall(2.9, t_ - 2.86), exp(-maxf(u, 0.0) * 5.0) * 1.6 if u > 0.0 else 0.0)
			var foot := b_at("a", "LeftFoot")
			var far := v(0.1, 0.9, -26.5)
			if t_ < 0.5:
				far = v(0.1, 0.9, -23)
				var w := smoothstep(0.02, 0.5, t_)
				place.chain(far, far.lerp(foot, w) + v(0, 0.5 * sin(w * PI), 0), 0.25 * sin(w * 9.0))
			else:
				place.chain(far if t_ < 4.5 else foot + v(0, 0.55, -4.2), foot, 0.25 * absf(sin(t_ * 5.0)) * (1.0 if t_ < 1.0 else 0.25))
			place.spark(foot, t_ > 1.05 and t_ < 4.9)
			rush.skid(b_at("a", "Hips") * v(1, 0, 1), t_ > 0.9 and t_ < 1.5 or t_ > 1.95 and t_ < 3.4),
		"ask": [1.3, "HOLD ON", 2.0]})

	# 2b. The hand is gone. Slowly up, hurt.
	out.append({"name": "hurt", "secs": 2.5, "sets": ["a", "b"], "men": {
		"p": {"path": [[0, v(0.05, 0, -21.6)], [2.5, v(0.05, 0, -21.8)]], "clips": [[0, "jl/hurtup", 2.5]]},
		"a": {"path": [[0, v(0.0, 0, -29.0), HALF], [2.5, v(-1.8, 0, -33.5), HALF]], "clips": [[0, "jl/dragged"]]}},
		"cam": [[0, "p", [v(-0.95, 0.4, -2.3), v(0.05, 0.4, 0), 54, 4], [v(-0.75, 0.95, -2.0), v(0.05, 1.05, 0), 48, 0]],
			[1.75, "p", [v(0.5, 1.2, 2.9), v(-0.1, 0.8, -5), 62, 2], [v(0.35, 1.4, 3.0), v(0, 0.9, -5), 68, 0]]],
		"do": [[0.4, cue("grab_grunt", 0.75)], [1.35, cue("grab_grunt", 0.65)]],
		"each": func(_t: float) -> void:
			place.chain(b_at("a", "LeftFoot") + v(0, 0.55, -4.2), b_at("a", "LeftFoot"), 0.2)})

	# From here on he runs, and RUN is held. 9.4 m/s as on the rooftops.
	# 3. After them: up, over the low crate, the clock roll over the table.
	out.append({"name": "table", "secs": 2.98, "sets": ["a", "b"], "run": [[0.5, 1.2], [1.6, 1.72], [2.62, 3.0]], "men": {
		"p": {"path": [[0, v(0.05, 0, -21.8)], [0.5, v(0.1, 0, -22.2)], [0.8, v(0.15, 0, -24.3)], [1.24, v(0.35, 0, -28.4), 0, 0.72], [1.6, v(0.5, 0, -31.7)]] + _spin(1.63, 0.98, v(0.75, 0, -34.0)) + [[2.98, v(0.0, 0, -40.9)]], "clips": [[0, "pk/gather", 0.5], [0.5, run, 0, 1.68], [1.24, "pk/hurdle", 0.38], [1.6, run, 0, 1.68], [1.66, "pk/boxspin", 0.95], [2.61, run, 0, 1.68]]},
		"a": {"path": [[0, v(-1.8, 0, -33.5), HALF], [0.9, v(-1.7, 0, -38.5), HALF], [1.2, v(-0.3, 0, -41), HALF], [2.98, v(-0.3, 0, -57), HALF]], "clips": [[0, "jl/dragged"]]},
		"j": {"path": [[0, v(-1.5, 0, -37.5)], [0.6, v(-0.8, 0, -40.8)], [2.98, v(-0.2, 0, -62)]], "clips": [[0, "jl/haul", 0, 1.6]]}},
		"cam": [[0, "p", [v(0.8, 0.5, 2.4), v(-0.4, 0.8, -5), 58], [v(0.5, 1.35, 2.9), v(-0.2, 0.9, -5), 68]],
			[1.08, "p", [v(0.4, 1.35, 3.0), v(-0.1, 0.8, -5), 69, 3], [v(0.25, 1.5, 3.1), v(0, 0.7, -5), 72, -5]],
			[2.5, "p", [v(0.25, 1.5, 3.1), v(0, 0.7, -5), 72, -5], [v(-0.1, 1.5, 3.0), v(0, 0.9, -5), 68, 0]]],
		"slow": [[1.86, 2.0, 0.5]],
		"do": [[0.1, line("arjun")], [0.3, snd("chain")], [0.5, hit(0.4, "pk_step", 0.7)], [1.1, snd("keys")], [1.24, cue("dash_whoosh", 1.1)], [1.6, land(0.7, "pk_land")], [1.68, cue("dash_whoosh", 0.8)], [1.88, func() -> void: bump(0.45, v(0.75, 0.88, -34), 0.6); AudioCues.play("pk_catch"); rush.chips(v(0.9, 0.9, -34), "wood", 0.5)], [2.42, land(1.1)]],
		"each": func(t_: float) -> void:
			place.chain(b_at("j", "RightHand"), b_at("a", "LeftFoot"), 0.25)
			place.spark(b_at("a", "Hips"), t_ < 1.2)
			rush.skid(b_at("a", "Hips") * v(1, 0, 1), t_ < 1.2)})

	# 4. No floor: WALL RUN on the right wall, over to the left one, off it with a flip, a roll. The camera stays behind.
	var r1 := 1.2
	out.append({"name": "wallrun", "secs": 2.36, "sets": ["b", "c"], "run": [[0, 0.3], [2.2, 2.4]], "men": {
		"p": {"path": [[0, v(0, 0, -40.9)], [0.28, v(0.5, 0, -43.5), -10, 0.1], [0.42, v(r1, 0.95, -44.7), 0, 0.12, 50], [0.86, v(r1, 0.85, -48.8), 0, 0.42, 50], [1.1, v(-r1, 0.95, -50.9), 0, 0.1, -50], [1.38, v(-r1, 0.85, -53.4), 0, 0.75, -50], [1.86, v(0, 0, -56.7)], [2.3, v(0, 0, -60.4)], [2.36, v(0, 0, -61.0)]],
			"clips": [[0, run, 0, 1.68], [0.28, run, 0, 2.0], [0.86, "pk/wallwall_r", 0.24], [1.1, run, 0, 2.0], [1.38, "pk/sideflip", 0.5], [1.86, "pk/roll", 0.45], [2.3, run, 0, 1.68]]}},
		"cam": [[0, "z", [v(-0.1, 1.5, 3.0), v(0, 0.9, -5), 68, 0], [v(-0.55, 1.45, 2.9), v(0.25, 0.95, -5), 72, 6]],
			[0.36, "z", [v(-0.55, 1.45, 2.9), v(0.25, 0.95, -5), 72, 6], [v(-0.5, 1.4, 2.75), v(0.2, 0.9, -5), 74, 9]],
			[0.9, "z", [v(-0.5, 1.4, 2.75), v(0.2, 0.9, -5), 74, 9], [v(0.55, 1.4, 2.8), v(-0.25, 0.9, -5), 74, -9]],
			[1.4, "z", [v(0.55, 1.4, 2.8), v(-0.25, 0.9, -5), 74, -9], [v(0.1, 1.35, 3.1), v(0, 0.7, -5), 70, 0]]],
		"slow": [[1.46, 1.68, 0.45]],
		"do": [[0.28, cue("dash_whoosh")], [0.42, wall_step(0.85)], [0.6, wall_step(1.0)], [0.78, wall_step(0.95)], [0.88, cue("dash_whoosh", 1.2)], [1.1, wall_step(0.8)], [1.28, wall_step(1.05)], [1.38, func() -> void: bump(0.6, at("p"), 0.6); AudioCues.play("heavy_swing", 0.7); rush.chips(at("p"), "stone", 0.6)], [1.86, land(1.35)], [1.95, cue("pk_roll")]],
		"ask": [0.1, "WALL RUN", 2.0]})

	# 5. The broken gallery under fire: JUMP; a rifle butt at the next door.
	var y := -_hand + 0.03
	var edge: float = D23Place.BREAK[1]
	out.append({"name": "gallery", "secs": 3.25, "sets": ["b", "c", "hall"], "run": [[0, 0.38], [2.0, 2.4], [2.9, 3.3]], "men": {
		"p": {"path": [[0, v(0, 0, -61.0)], [0.38, v(0.1, 0, -64.55), 0, 0.85], [1.1, v(0.1, y - 0.12, edge + 0.32)], [1.2, v(0.1, y, edge + 0.32)], [1.42, v(0.1, y, edge + 0.32)], [1.95, v(0.1, 0, edge - 0.45)], [2.08, v(0.1, 0, edge - 0.8)], [2.42, v(0.1, 0, -74.8)], [2.88, v(-0.35, 0, -78.4)], [3.25, v(0, 0, -81.2)]],
			"clips": [[0, run, 0, 1.68], [0.36, "pk/leap", 0.76], [1.1, "pk/grab", 0.4], [1.42, "pk/mantle", 0.56], [1.97, run, 0, 1.68], [2.42, "pk/roll", 0.46], [2.88, run, 0, 1.68]]},
		"g0": {"path": [[0, v(2.4, 0, -76.6), 90], [1.95, v(2.4, 0, -76.6), 90], [2.3, v(1.05, 0, -76.6), 70], [3.25, v(0.95, 0, -76.7), 20]], "clips": [[0, "jl/stand"], [1.9, "arm/chop", 0.95], [2.9, "stunned"]]},
		"g1": {"path": [[0, v(-11.6, 0, -65.5), -80]], "clips": [[0, "pal/aim2"]]},
		"g2": {"path": [[0, v(-11.6, 0, -70.5), -90]], "clips": [[0, "pal/aim2"]]}},
		"cam": [[0, "z", [v(0.1, 1.35, 3.1), v(0, 0.7, -5), 70, 0], [v(0.2, 1.5, 2.7), v(-0.2, 0.3, -5), 74, -4]],
			[0.36, "p", [v(0.35, 1.7, 2.8), v(0, 0.2, -4), 74, -4], [v(0.7, 2.3, 2.4), v(0, -0.2, -3), 70, 8]],
			[1.06, "", [v(-1.1, 0.75, -74.2), v(0.15, -0.35, edge), 54], [v(-1.0, 0.95, -74.4), v(0.1, 0.5, edge), 48]],
			[2.0, "", [v(-0.95, 0.35, -80.6), v(0.35, 0.95, -75), 62, -4], [v(-1.1, 0.3, -80.4), v(0.3, 0.75, -76.2), 56, 4]],
			[2.74, "p", [v(0.5, 1.2, 2.9), v(0, 0.7, -5), 68, 4], [v(0.2, 1.3, 2.9), v(0, 0.7, -5), 70, 0]]],
		"slow": [[0.6, 0.82, 0.35], [2.44, 2.64, 0.45]],
		"do": [[0.05, line("guards")], [0.1, _burst("g1", 0.3)], [0.25, _burst("g2", 0.1)], [0.38, func() -> void: bump(0.5, at("p"), 0.8); AudioCues.play("dash_whoosh"); rush.chips(at("p"), "stone", 0.7)], [0.55, _burst("g1", 0.5)], [0.85, _burst("g2", 0.9)], [1.1, func() -> void: bump(1.4, v(0.1, 0, edge), 0.9); AudioCues.play("pk_catch"); AudioCues.play("pk_land_heavy", 0.9); AudioCues.play("grab_grunt", 0.85); rush.chips(v(0.1, -0.1, edge + 0.2), "stone", 0.8, true)],
			[1.3, _burst("g2", 0.2)], [1.6, _burst("g1", 0.4)], [1.95, land(0.6, "pk_land")], [2.1, _burst("g1", 0.6)], [2.36, cue("heavy_swing")], [2.5, cue("pk_roll")], [2.66, func() -> void: bump(1.0, v(1.3, 1.2, -76.6), 0.7); AudioCues.play("wood_break_light"); rush.chips(v(1.2, 1.3, -76.6), "wood", 1.0)]],
		"ask": [0.15, "JUMP", 2.0]})

	# 6. The second gate comes down link by link: SLIDE, low on the floor. Behind him it falls.
	var down1 := 0.86 + D23Place.gate_time(1.1)
	out.append({"name": "slide", "secs": 1.98, "sets": ["c", "hall"], "run": [[0, 0.4], [1.5, 2.0]], "men": {
		"p": {"path": [[0, v(0, 0, -81.2)], [0.4, v(0, 0, -84.9)], [0.7, v(0, 0, -87.7)], [1.22, v(0, 0, -91.7)], [1.46, v(0, 0, -93.1)], [1.98, v(0, 0, -97.6)]], "clips": [[0, run, 0, 1.68], [0.4, "jl/slide", 1.06], [1.46, run, 0, 1.68]]}},
		"cam": [[0, "z", [v(0.2, 1.3, 2.9), v(0, 0.7, -5), 70, 0], [v(0.3, 0.75, 2.6), v(0, 0.45, -5), 74, 4]],
			[0.5, "p", [v(1.05, 0.3, -2.3), v(-0.1, 0.4, 0.3), 68, -7], [v(-1.1, 0.35, -2.2), v(0.1, 0.45, 0.8), 64, 6]],
			[1.6, "z", [v(0.5, 1.5, 3.0), v(0, 0.9, -5), 70, 3], [v(0.9, 1.9, 3.2), v(0, 0.6, -9), 72, 0]]],
		"slow": [[0.62, 0.86, 0.38], [down1 - 0.08, down1, 0.5]],
		"do": [[0.0, snd("chain", 0.7)], [0.3, hit(0.35, "door_slam", 0.7)], [0.42, func() -> void: bump(0.7, at("p"), 1.0); AudioCues.play("dash_whoosh", 0.9); AudioCues.play("cloth_change", 1.2)], [0.51, hit(0.35, "door_slam", 0.65)], [0.62, cue("pk_roll", 0.7)], [0.7, hit(0.35, "door_slam", 0.6)], [0.86, cue("spark_zap", 0.7)], [down1, _gate_down.bind(1)], [down1 + 0.13, hit(0.5, "door_slam", 0.6)]],
		"each": func(t_: float) -> void:
			var up := 2.0
			for k: float in [0.24, 0.45, 0.64]:  # a jerk, link by link
				up -= 0.3 * pow(clampf((t_ - k) / 0.06, 0, 1), 2)
			var u := t_ - down1
			place.gate(1, D23Place.gate_fall(up, t_ - 0.86), exp(-u * 5.0) * 1.6 if u > 0.0 else 0.0)
			rush.skid(at("p"), t_ > 0.5 and t_ < 1.3),
		"ask": [0.2, "SLIDE", 2.0]})

	# 7. The great hall: LEAP from the rail to the chandelier.
	var catch_y := h.y - 3.35 - _hand
	out.append({"name": "leap", "secs": 1.62, "sets": ["hall"], "run": [[0, 0.28]], "men": {
		"p": {"path": [[0, v(0, 0, -97.6)], [0.28, v(0, 0, -100.2), 0, 0.12], [0.42, v(0, 0.92, -101.0), 0, 0.8], [1.22, v(0, catch_y, h.z + 0.16)]], "clips": [[0, run, 0, 1.68], [0.28, "pk/stepon", 0.3], [0.44, "pk/fly", 1.2], [1.03, "pk/hang"]]}},
		"cam": [[0, "p", [v(0.9, 1.9, 3.2), v(0, 0.6, -9), 72], [v(0.5, 1.8, 2.7), v(0, 0.5, -9), 76]],
			[0.44, "p", [v(0.5, 1.6, 2.9), v(0, 0.3, -6), 76, 0], [v(-0.6, 2.0, 2.5), v(0, 0.6, -6), 72, -8]],
			[0.92, "", [v(-6.4, 2.2, -111.5), v(0, 2.7, -106.5), 62, 4], [v(-6.1, 2.1, -112), v(0, 2.6, -107.2), 54, -2]]],
		"slow": [[0.66, 0.92, 0.35]],
		"do": [[0.28, func() -> void: bump(0.5, at("p"), 0.6); AudioCues.play("pk_step", 0.8)], [0.44, func() -> void: bump(0.6, at("p"), 0.7); AudioCues.play("dash_whoosh", 0.8); AudioCues.play("wood_break_light", 1.5); rush.chips(at("p"), "wood", 0.6)], [1.18, func() -> void: bump(1.2); AudioCues.play("pk_catch"); AudioCues.play("grab_grunt", 0.8)], [1.22, snd("chain", 0.8)]],
		"each": func(t_: float) -> void:
			if t_ > 1.22:
				_on_chandelier(t_ - 1.22),
		"ask": [0.08, "LEAP", 2.0]})

	# 8. LET GO at the top of the swing: a flip onto the roof beam.
	var top: Vector3 = D23Place.on_chain(swung(1.25), 3.35) - Vector3(0, _hand * 0.8, 0.6)
	var beam := D23Place.BEAM
	out.append({"name": "swing", "secs": 2.9, "sets": ["hall"], "run": [], "men": {
		"p": {"path": [[0, top], [0.85, top, 0, 1.1], [1.6, v(0, beam, -118.0)], [2.05, v(0, beam, -119.2)], [2.3, v(0, beam, -119.4)], [2.9, v(0, beam, -119.4), HALF]], "clips": [[0, "pk/hang"], [0.85, "pk/frontflip", 0.8], [1.63, "pk/recover", 0.55], [2.2, "pal/aim1"]]}},
		"cam": [[0, "p", [v(-2.2, 0.5, 2.9), v(0, 1.2, -1), 66, -6], [v(-2.7, 0.2, 1.6), v(0, 1.2, -1), 70, 8]],
			[0.95, "@p", [v(3.4, 1.7, -116.4), v(0, 0.9, 0), 66, -5], [v(3.0, 2.5, -117.0), v(0, 0.9, 0), 56, 2]],
			[2.1, "p", [v(0.9, 1.9, -2.2), v(0, 1.0, 2.5), 56], [v(0.7, 1.75, -2.0), v(0, 0.8, 4), 52]]],
		"fx": [[0.0, 0.85, 0.7, 0.8]],
		"slow": [[0.98, 1.24, 0.35]],
		"do": [[0.1, snd("chain", 0.8)], [0.87, func() -> void: bump(0.4); AudioCues.play("dash_whoosh"); AudioCues.play("heavy_swing", 0.6)], [1.6, func() -> void: bump(1.3, v(0, beam, -118.0), 0.8); AudioCues.play("pk_land_heavy"); AudioCues.play("wood_break_light", 0.8); rush.chips(v(0, beam - 0.2, -118), "wood", 0.5, true)], [2.2, cue("spark_zap", 1.6)]],
		"each": func(t_: float) -> void:
			if t_ < 0.85:
				_on_chandelier(t_ + 0.4)
			else:
				place.chandelier(swung(t_ + 0.4), 0.0)
			armed("p", t_ > 2.15),
		"ask": [0.55, "LET GO", 1.5]})

	# 9. They gather under the chandelier: SHOOT its hook. It comes down on them.
	var boom := D23Place.drop_time()
	var men9 := {"p": {"path": [[0, v(0, beam, -119.4), HALF], [5.2, v(0, beam, -119.4), HALF], [5.6, v(0, beam, -119.6)]], "clips": [[0, "pal/aim1"], [1.15, "pal/aim3"], [boom + 0.7, "pal/aim1"]]}}
	for i in 4:
		var to := UNDER[i] as Vector3
		men9["g%d" % i] = {"path": [[0, to + v([-5.5, 5.5, -4.0, 5.0][i], 0, 5.0), [-60, 60, -50, 50][i]], [1.0 + i * 0.1, to, 0], [boom - 0.45, to, 0], [boom, to, LAID[i]]], "clips": [[0, run, 0, 1.3], [1.0 + i * 0.1, "pal/aim3"], [2.85 + i * 0.07, "jl/cower"], [boom, "jl/crush", 0.5]]}
	out.append({"name": "hook", "secs": 5.8, "sets": ["hall"], "run": [], "men": men9,
		"cam": [[0, "", [v(-7.6, 4.6, -121.5), v(0, -1.2, -110), 60], [v(-6.6, 4.9, -122), v(0, -0.5, -110), 56]],
			[1.25, "p", [v(-0.55, 1.75, -1.7), v(0.1, 2.2, 8), 54], [v(-0.5, 1.72, -1.5), v(0.1, 2.6, 8), 46]],
			[2.1, "", [v(1.3, 6.3, -106.7), v(0, 7.0, h.z), 50, -4], [v(1.1, 6.4, -106.9), v(0, 6.7, h.z), 44, 3]],
			[2.78, "", [v(0.6, LOW + 0.35, -110.9), v(0, 1.4, h.z), 80, -8], [v(0.6, LOW + 0.3, -111.2), v(0, 0.4, h.z), 84, 6]],
			[boom - 0.17, "", [v(4.6, LOW + 0.55, -112.6), v(0, LOW + 1.1, h.z), 64, 3], [v(4.9, LOW + 0.8, -113.2), v(0, LOW + 0.45, h.z), 56, 0]],
			[boom + 1.05, "p", [v(-1.0, 1.8, -2.4), v(0, 0.3, 6), 56], [v(-1.2, 2.0, -2.9), v(0, -1.0, 6), 54]]],
		"fx": [[2.78, boom + 0.25, 0.75, 0.7]],
		"slow": [[boom - 0.17, boom, 0.3], [boom + 0.04, boom + 0.2, 0.45]],
		"do": [[0.1, line("guards2")], [0.5, _burst("g0", 0.5)], [0.95, _burst("g1", 0.7)], [1.95, func() -> void: shot("p", h - v(0, 0.12, 0)); bump(0.7)],
			[2.1, func() -> void: place.spark(h - v(0, 0.12, 0), true); AudioCues.stop_all(); rush.chips(h - v(0, 0.1, 0), "stone", 0.6, true)], [2.4, func() -> void: bump(0.8, h - v(0, 0.5, 0), 0.8); sounds.play("chain", 0.55); AudioCues.play("door_slam", 0.5)], [2.75, func() -> void: place.spark(h, false); sounds.play("chain", 0.45)], [2.8, func() -> void: AudioCues.play("heavy_swing", 0.4); AudioCues.play("dash_whoosh", 0.5)],
			[boom, _chandelier_down], [boom + 0.32, hit(0.7, "door_slam", 0.45)], [boom + 0.5, func() -> void: bump(0.4, v(2.4, LOW, h.z), 0.9); sounds.play("chain", 0.6); AudioCues.play("glass_break", 1.3)]],
		"each": func(t_: float) -> void:
			place.drop_chandelier(swung(t_ + 3.4) * clampf(1.0 - t_ / 2.2, 0.0, 1.0), t_)
			for i in 4:
				armed("g%d" % i, t_ < boom),
		"ask": [1.6, "SHOOT", 2.0]})

	# 10. Along the beam and DROP on the two at the last door.
	out.append({"name": "drop", "secs": 2.85, "sets": ["hall"], "run": [[0.1, 1.1]], "men": {
		"p": {"path": [[0, v(0, beam, -119.6)], [0.22, v(0, beam, -121.0)], [1.2, v(0, beam, -130.4), 0, 1.0], [2.0, v(0, LOW, -133.4)], [2.85, v(0, LOW, -133.6)]], "clips": [[0, run, 0, 1.68], [1.2, "pk/frontflip", 0.84], [2.0, "pk/hero", 0.95]]},
		"g0": {"path": [[0, UNDER[0], LAID[0]]], "clips": [[0, "jl/crushed"]]}, "g1": {"path": [[0, UNDER[1], LAID[1]]], "clips": [[0, "jl/crushed"]]},
		"g2": {"path": [[0, v(-0.62, LOW, -133.7), 180], [1.98, v(-0.62, LOW, -133.7), 180], [2.25, v(-1.5, LOW, -134.0), 150]], "clips": [[0, "jl/stand"], [1.45, "jl/cower"], [1.98, "jl/crush", 0.5]]},
		"g3": {"path": [[0, v(0.62, LOW, -133.6), 180], [1.98, v(0.62, LOW, -133.6), 180], [2.25, v(1.6, LOW, -133.6), 210]], "clips": [[0, "jl/stand"], [1.55, "jl/cower"], [1.98, "jl/crush", 0.5]]}},
		"cam": [[0, "p", [v(0.9, 1.6, 2.9), v(0, 0.7, -4), 70, 3], [v(0.5, 1.7, 2.7), v(0, 0.5, -4), 74, -3]],
			[1.16, "p", [v(0.45, 2.4, 2.2), v(0, -0.6, -1.6), 74, -3], [v(0.3, 3.0, 1.3), v(0, -1.4, -0.8), 78, 9]],
			[1.7, "", [v(-2.9, LOW + 0.35, -130.6), v(0, LOW + 2.6, -133.2), 72, 6], [v(-2.7, LOW + 0.45, -130.7), v(0, LOW + 0.7, -133.4), 56, 0]]],
		"slow": [[1.36, 1.6, 0.35]],
		"do": [[1.2, func() -> void: bump(0.5, at("p"), 0.6); AudioCues.play("dash_whoosh", 0.8)], [2.0, func() -> void: bump(1.9, v(0, LOW, -133.4), 1.5, 4.0); AudioCues.play("heavy_hit"); AudioCues.play("pk_land_heavy"); AudioCues.play("car_crash_1", 0.7); rush.chips(v(0, LOW + 0.05, -133.4), "stone", 1.0)]],
		"ask": [0.85, "DROP", 2.0]})

	# 11. The door: KICK.
	out.append({"name": "kick", "secs": 2.9, "sets": ["hall", "room", "out"], "run": [[0.25, 0.4]], "men": {
		"p": {"path": [[0, v(0, LOW, -133.6)], [0.25, v(0, LOW, -133.8)], [0.62, v(0, LOW, -135.7)], [0.95, v(0, LOW, -136.05)], [1.3, v(0, LOW, -136.4)], [1.95, v(0, LOW, -140.0)], [2.9, v(0, LOW, -140.4)]], "clips": [[0, "pk/recover", 0.3], [0.25, run], [0.62, "jl/kick", 0.7], [1.3, run], [1.95, "pal/one2"]]},
		"a": {"path": [[0, v(0, LOW, -149.7), HALF]], "clips": [[0, "jl/choked"]]},
		"j": {"path": [[0, v(0.16, LOW, -150.35), HALF]], "clips": [[0, "jl/grip"]]}},
		"cam": [[0, "p", [v(1.9, 1.0, 1.3), v(0, 1.0, -1.2), 58], [v(1.8, 0.9, 1.1), v(0, 1.0, -1.0), 54]],
			[0.93, "", [v(0.95, LOW + 0.75, -142.2), v(0, LOW + 1.15, -137), 60], [v(0.9, LOW + 0.7, -142.4), v(0, LOW + 1.15, -137), 54]],
			[1.75, "p", [v(-0.75, 1.75, 2.0), v(0, 1.1, -6), 54], [v(-0.6, 1.7, 1.6), v(0, 1.15, -6), 48]]],
		"slow": [[0.8, 1.2, 0.4]],
		"do": [[0.92, func() -> void: bump(1.7, v(0, LOW + 0.9, -137.2), 1.3, 3.0); AudioCues.play("door_break", 0.8); AudioCues.play("heavy_hit", 0.8); AudioCues.play("door_slam", 0.6); rush.chips(v(0, LOW + 1.2, -137.2), "wood", 1.3)], [1.5, func() -> void: bump(1.0, v(0.5, LOW, -140.4), 1.3); AudioCues.play("door_slam", 0.7)], [2.0, func() -> void: sounds.play("keys", 0.8); AudioCues.play("intro_heartbeat")]],
		"each": func(t_: float) -> void:
			place.door(clampf((t_ - 0.9) / 0.6, 0, 1))
			_choke(),
		"ask": [0.4, "KICK", 2.0]})

	# 12. The standoff. No clean shot, until he looks up: SHOOT when the mark turns gold.
	var crack := D23Place.CRACK - v(0, 0.05, 0)
	out.append({"name": "standoff", "secs": 13.4, "sets": ["hall", "room", "out"], "men": {
		"p": {"path": [[0, v(0, LOW, -140.4)]], "clips": [[0, "pal/one2"], [7.4, "jl/drop", 3.0], [10.4, "pal/one4"]]},
		"a": {"path": [[0, v(0, LOW, -149.7), HALF]], "clips": [[0, "jl/choked"]]},
		"j": {"path": [[0, v(0.16, LOW, -150.35), HALF]], "clips": [[0, "jl/grip"]]}},
		"cam": [[0, "", [v(-0.7, LOW + 1.5, -146.6), v(0.12, LOW + 1.55, -150), 50], [v(-0.5, LOW + 1.55, -147.3), v(0.12, LOW + 1.6, -150), 42]],
			[3.2, "", [v(0.95, LOW + 1.45, -143.0), v(-0.05, LOW + 1.45, -140.3), 40], [v(0.8, LOW + 1.45, -142.6), v(-0.05, LOW + 1.5, -140.3), 36]],
			[4.0, "", [v(0.75, LOW + 1.3, -147.9), v(0.02, LOW + 1.45, -149.8), 40], [v(0.65, LOW + 1.35, -148.1), v(0.02, LOW + 1.45, -149.8), 36]],
			[6.3, "p", [v(-0.55, 1.72, 1.25), v(0, 1.25, -6), 46], [v(-0.5, 1.7, 1.1), v(0, 1.25, -6), 40]],
			[7.5, "p", [v(0.5, 1.5, -1.45), v(-0.12, 1.25, 0), 46], [v(0.45, 1.4, -1.5), v(-0.05, 1.5, 0), 42]],
			[9.1, "p", [v(1.15, 0.7, 1.5), v(0.3, 3.7, -5.4), 56], [v(1.1, 0.75, 1.2), v(0.2, 4.1, -5.4), 46]]],
		"do": [[0.0, func() -> void: AudioCues.play("intro_heartbeat")], [0.5, line("fire")], [2.2, snd("drip")], [4.1, line("shoot")], [6.5, snd("drip")], [7.6, func() -> void: sounds.play("drip", 1.2)], [9.2, snd("drip", 0.8)], [10.6, snd("drip", 0.9)], [11.6, cue("counter_success", 1.4)], [13.25, _the_shot]],
		"each": func(t_: float) -> void:
			_choke()
			var on := (t_ > 6.3 and t_ < 7.5) or t_ > 9.4
			var w := smoothstep(9.9, 11.4, t_)
			var friend := b_at("a", "Spine2") + v(0, 0.05 * sin(t_ * 3.0), 0)
			ask.mark = to_global(friend.lerp(crack, w)) if on else Vector3.INF
			ask.mark_gold = smoothstep(11.4, 11.8, t_),
		"ask": [11.9, "SHOOT", 1.0, "free", 1.0]})

	# 13. One second of nothing; then the pool. CATCH.
	var brink := D23Place.WINDOW_Z
	out.append({"name": "flood", "secs": 4.3, "sets": ["hall", "room", "out"], "run": [[1.75, 2.5]], "men": {
		"p": {"path": [[0, v(0, LOW, -140.4)], [1.7, v(0, LOW, -140.4)], [2.25, v(-2.3, LOW, -144.0), 14], [2.75, v(-2.1, LOW, -147.6), -20], [3.05, v(-1.35, LOW + 0.4, -149.3), -12], [3.35, v(-0.42, LOW, -151.7)], [4.3, v(-0.42, LOW, -151.82)]], "clips": [[0, "pal/one4"], [1.7, run, 0, 1.5], [2.72, "jl/dive", 0.6], [3.3, "jl/hooked"]]},
		"a": {"path": [[0, v(0, LOW, -149.7), HALF], [1.75, v(0, LOW, -149.7), HALF], [2.3, v(0.0, LOW + 0.45, -150.6), HALF], [3.05, v(-0.35, LOW + 0.3, brink + 0.1), HALF], [3.4, v(-0.38, LOW - 1.5, brink - 0.85), HALF], [4.3, v(-0.38, LOW - 1.75, brink - 0.85), HALF]], "clips": [[0, "jl/choked"], [1.75, "jl/trip", 0.5], [2.25, "jl/dragged"], [3.1, "jl/dangle"]]},
		"j": {"path": [[0, v(0.16, LOW, -150.35), HALF], [1.62, v(0.16, LOW, -150.35), HALF, 0.8], [2.2, v(0.4, LOW - 0.2, -153.6), 200, 0.2], [3.4, v(0.8, -16.5, -158), 200]], "clips": [[0, "jl/grip"], [1.55, "jl/blown", 1.3]]}},
		"cam": [[0, "", [v(0.9, LOW + 1.0, -143.4), v(0, 0.0, -146), 48], [v(0.8, LOW + 1.0, -143.6), v(0, 0.0, -146), 42]],
			[1.12, "", [v(-2.4, LOW + 1.5, -140.9), v(0.1, LOW + 1.9, -147), 66], [v(-2.5, LOW + 1.3, -141.2), v(0.1, LOW + 1.5, -147), 62]],
			[1.62, "", [v(3.0, LOW + 1.5, -146.9), v(-0.1, LOW + 1.2, -150.2), 60], [v(2.8, LOW + 1.4, -147.0), v(0.1, LOW + 0.5, -151.6), 56]],
			[2.3, "p", [v(-0.5, 1.35, 2.5), v(0.9, 0.5, -4), 62], [v(-0.7, 1.1, 2.0), v(0.9, 0.2, -4), 62]],
			[3.32, "", [v(-2.3, LOW - 0.1, -154.5), v(-0.3, LOW - 0.6, -152.2), 58], [v(-2.1, LOW - 0.2, -154.3), v(-0.3, LOW - 0.65, -152.2), 54]]],
		"slow": [[1.5, 1.95, 0.4]],
		"do": [[0.0, func() -> void: AudioCues.stop_all(); sounds.quiet()], [0.55, cue("fin_bone_crack", 0.6)], [0.95, cue("fin_bone_crack", 0.5)], [1.15, func() -> void: bump(2.2, crack, 1.5, 5.0); rush.chips(crack - v(0, 0.2, 0), "stone", 1.3, true); AudioCues.play("pool_boom"); AudioCues.play("car_total", 0.7); sounds.play("water"); place.burst(crack - v(0, 1, 0))],
			[1.6, hit(1.0, "pool_splash")], [1.75, snd("chain")], [2.4, line("arjun")], [2.75, cue("pool_splash_2")], [3.35, hit(1.0, "grab_grunt")], [1.62, func() -> void: AudioCues.play("glass_break")]],
		"holds": [[3.35, 9.0, "a", "RightHand", "p", "RightHand"]],
		"each": func(t_: float) -> void:
			var s := t_ - 1.15
			armed("p", t_ < 2.7)  # both hands free for the catch
			place.lid(minf(9.8 * 0.5 * s * s, 9.0) if s > 0.0 else 0.0)
			place.water(flooded(s), smoothstep(0.0, 0.25, s), 1.9 + maxf(s - 0.15, 0.0) * 9.0)
			if t_ < 1.7:
				_choke()
			elif t_ < 3.0:
				place.chain(b_at("j", "RightHand"), b_at("a", "LeftFoot"), 0.15)
			else:
				place.chain(b_at("j", "RightHand"), b_at("j", "RightHand") + v(0.2, 2.6, 0.4), 0.3),
		"ask": [2.55, "CATCH", 1.5]})
	(out[-1]["do"] as Array).sort_custom(func(a: Array, z: Array) -> bool: return a[0] < z[0])

	# 14. The water pulls: HOLD, until Kiran's hand is there. Then up with him.
	out.append({"name": "hold", "secs": 6.4, "sets": ["hall", "room", "out"], "men": {
		"p": {"path": [[0, v(-0.42, LOW, -151.82)], [2.2, v(-0.42, LOW, -151.92)], [2.8, v(-0.42, LOW, -151.9)], [3.6, v(-0.6, LOW, -151.0)], [6.1, v(-0.75, LOW, -149.6), -20]], "clips": [[0, "jl/hooked"], [3.6, "jl/hurtup", 2.5], [6.1, "jl/stand"]]},
		"a": {"path": [[0, v(-0.38, LOW - 1.75, brink - 0.85), HALF], [2.7, v(-0.38, LOW - 1.75, brink - 0.85), HALF], [3.0, v(0.35, LOW - 1.55, brink - 0.8), HALF], [3.7, v(0.4, LOW, -151.2), HALF], [4.4, v(0.25, LOW, -149.9), HALF]], "clips": [[0, "jl/dangle"], [2.7, "pk/mantle", 1.0], [3.7, "jl/trip", 0.7], [4.4, "jl/sit"]]},
		"k": {"path": [[0, v(0.6, 1.2, -146)], [0.9, v(0.6, 1.2, -146)], [1.5, v(0.6, LOW, -146.6)], [1.75, v(0.6, LOW, -146.8)], [2.3, v(0.95, LOW, -151.0), 25], [2.8, v(0.98, LOW, -151.3), 40], [3.6, v(1.05, LOW, -150.7), 40], [4.4, v(1.1, LOW, -149.6), 40]], "clips": [[0, "pk/pencil"], [0.9, "pk/plunge", 0.6], [1.5, "pk/recover", 0.3], [1.75, run], [2.3, "pal/reach"], [2.8, "pal/pull", 0, 1.4], [3.8, "jl/stand"]]}},
		"cam": [[0, "", [v(-2.1, LOW - 0.2, -154.3), v(-0.3, LOW - 0.65, -152.2), 54], [v(-1.8, LOW + 0.0, -154.1), v(-0.3, LOW - 0.55, -152.2), 48]],
			[0.95, "", [v(-2.6, LOW + 0.8, -150.3), v(0.4, LOW + 1.6, -146.4), 64], [v(-2.4, LOW + 0.7, -151.2), v(0.3, LOW + 0.7, -147.4), 58]],
			[1.95, "", [v(-1.9, LOW + 0.6, -154.6), v(0.0, LOW - 0.1, -151.8), 58], [v(-1.6, LOW + 0.9, -154.7), v(0.0, LOW + 0.3, -151.6), 54]],
			[3.75, "", [v(-2.7, LOW + 1.2, -147.0), v(0.1, LOW + 0.7, -150.2), 54], [v(-2.4, LOW + 1.15, -147.2), v(0.1, LOW + 0.65, -150), 50]]],
		"do": [[0.0, _soak], [0.2, line("hold")], [0.95, cue("pool_fall")], [1.5, hit(0.8, "pool_splash")], [2.35, func() -> void: talk("got"); AudioCues.play("grab_grunt")], [3.7, hit(0.4, "pool_splash_2")]],
		"holds": [[0.0, 2.75, "a", "RightHand", "p", "RightHand"]],
		"each": func(t_: float) -> void:
			place.water(flooded(t_ + 3.1), 1.0 - 0.75 * smoothstep(1.0, 5.6, t_))
			if t_ < 2.3 and t_ > 0.3:
				shake = maxf(shake, 0.45),
		"ask": [0.3, "HOLD", 4.0, "tap", 0.48]})

	# 15. After the storm: even; Tammy; the keys; a wet hand; the alarm.
	out.append({"name": "after", "secs": 31.0, "sets": ["hall", "room", "out"], "men": {
		"p": {"path": [[0, v(-0.75, LOW, -149.6), -110], [9.0, v(-0.75, LOW, -149.6), -110], [9.6, v(-0.9, LOW, -149.0), -60], [27.2, v(-0.9, LOW, -149.0), -40], [28.0, v(-0.6, LOW, -147.6), 180], [31.0, v(-0.4, LOW, -139.0), 180]], "clips": [[0, "jl/stand"], [0.8, "jl/speak"], [4.4, "jl/stand"], [8.9, "phone_call"], [20.2, "jl/stand"], [28.0, run]]},
		"a": {"path": [[0, v(0.45, LOW, -149.9), 100], [8.0, v(0.45, LOW, -149.9), 100], [26.4, v(0.5, LOW, -149.7), 110], [27.6, v(0.5, LOW, -149.5), 180], [31.0, v(0.4, LOW, -137.5), 180]], "clips": [[0, "jl/sit"], [8.0, "get_up", 2.0], [10.0, "jl/stand"], [26.1, "jl/speak"], [27.4, run]]},
		"k": {"path": [[0, v(1.6, LOW, -149.2), 70], [27.6, v(1.6, LOW, -149.2), 70], [28.2, v(1.3, LOW, -148.4), 180], [31.0, v(1.0, LOW, -138.6), 180]], "clips": [[0, "jl/stand"], [28.0, run]]},
		"j": {"path": [[0, v(0.75, LOW - 2.28, brink - 0.72)]], "clips": [[0, "pk/hang"]]}},
		"cam": [[0, "", [v(1.5, LOW + 1.05, -147.7), v(-0.75, LOW + 1.4, -149.6), 44], [v(1.3, LOW + 1.1, -147.8), v(-0.75, LOW + 1.42, -149.6), 38]],
			[4.6, "", [v(-0.75, LOW + 1.1, -148.2), v(0.5, LOW + 0.75, -149.95), 44], [v(-0.65, LOW + 1.05, -148.35), v(0.5, LOW + 0.72, -149.95), 38]],
			[8.6, "", [v(0.6, LOW + 1.5, -147.0), v(-0.75, LOW + 1.4, -149.0), 44], [v(0.4, LOW + 1.5, -147.3), v(-0.8, LOW + 1.42, -149.0), 36]],
			[17.4, "", [v(-2.8, LOW + 1.45, -146.6), v(0.2, LOW + 1.1, -149.4), 48], [v(-2.6, LOW + 1.45, -146.8), v(0.2, LOW + 1.1, -149.4), 44]],
			[20.4, "", [v(2.35, LOW + 0.55, -147.6), v(2.1, LOW + 0.05, -148.3), 44], [v(2.2, LOW + 0.38, -147.85), v(2.1, LOW + 0.05, -148.3), 38]],
			[23.0, "", [v(1.75, LOW + 0.55, -153.7), v(0.75, LOW - 0.15, -152.4), 50], [v(1.6, LOW + 0.4, -153.5), v(0.75, LOW - 0.2, -152.4), 44]],
			[26.0, "", [v(-0.5, LOW + 1.5, -146.6), v(0.45, LOW + 1.35, -149.6), 48], [v(-0.4, LOW + 1.5, -146.9), v(0.45, LOW + 1.35, -149.6), 44]],
			[28.0, "", [v(1.6, LOW + 0.8, -139.4), v(0, LOW + 1.1, -147), 60], [v(1.6, LOW + 0.8, -138.8), v(0, LOW + 1.1, -145), 60]]],
		"do": [[0.0, func() -> void: sounds.play("water"); sounds._players["water"].volume_db = D23Sounds._f("water") - 9.0], [0.9, line("even")], [4.8, line("pool")], [8.4, cue("intro_ring")], [9.8, line("tammy1")], [13.2, line("tammy2")], [16.0, line("tammy3")], [18.4, snd("drip")],
			[20.6, snd("keys", 0.7)], [21.6, snd("drip")], [23.5, hit(0.4, "pk_catch", 0.7)], [24.3, cue("intro_heartbeat")], [25.0, snd("bell")], [26.2, line("move")], [30.0, func() -> void: fade(1.0, 0.9)]],
		"each": func(t_: float) -> void:
			var deep := maxf(flooded(t_ + 8.7) * (1.0 - t_ / 20.0), 0.035)
			place.water(deep, 0.3 * (1.0 - smoothstep(0.0, 12.0, t_)))
			place.keys(v(2.1, LOW + 0.02 + deep, -148.3) if t_ > 18.0 else Vector3.INF)
			(men["j"] as Man).node.visible = t_ > 23.45
			place.alarm(t_ > 25.0)})
	return out


## Everybody who was in the water is wet from now on.
func _soak() -> void:
	for who: String in ["p", "a", "k"]:
		if D19Wet.on() and D19Wet.of((men[who] as Man).rig) == null:
			D19Wet.soak((men[who] as Man).rig)


## A guard shoots past him: `past` = how far beside.
func _burst(who: String, past: float) -> Callable:
	return func() -> void:
		var p := at("p") + Vector3(0, 1.1, 0)
		var from := at(who) + Vector3(0, 1.3, 0)
		shot(who, p + (p - from).normalized() * 0.8 + Vector3(0, past - 0.5, past + 0.4), false)


func _the_shot() -> void:
	shot("p", D23Place.CRACK - Vector3(0, 0.02, 0))
	bump(0.9)
	ask.mark = Vector3.INF


## The chain from his fists round Arjun's neck and back.
func _choke() -> void:
	var l := b_at("j", "LeftHand")
	var r := b_at("j", "RightHand")
	var neck := b_at("a", "Neck") + Vector3(0, 0.05, 0.1)
	var pts := [l, neck + Vector3(-0.1, 0, -0.05), neck, neck + Vector3(0.1, 0, -0.05), r]
	if place._links.instance_count < 40:
		return
	var i := 0
	for k in 4:
		var a: Vector3 = pts[k]
		var z: Vector3 = pts[k + 1]
		for j in 8:
			var q := a.lerp(z, (j + 0.5) / 8.0)
			var d := z - a
			var b := Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT) if d.length() > 0.01 else Basis()
			if j % 2:
				b = b * Basis(Vector3.BACK, PI / 2)
			place._links.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * 0.7), q))
			i += 1
	place._links.visible_instance_count = i

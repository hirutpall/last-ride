class_name D24Story
extends D23Film
## Draft 24: the two scenes the island begins with (steps of D23Film). `alley`: the five come down in an alley, Kiran's hand
## is shot through, Player 1 bleeds; an auto stops, its driver tells them to get in, Player 1 passes out. `roof`: he wakes up
## on the rebels' roof; Kiran has been treated; the driver and the rebel doctor help; the four others; the boat; the port.
## Afterwards the friends, the driver and the doctor stay on that roof (`settle`). Words: [d24_story] alley, roof.

var watch: D24Watch
var walk: D22Walk
var island: D24Island
var residents := {}         # who -> [place, yaw, clip]
var _auto: Node3D
var _lights_: SpotLight3D
var _face: OmniLight3D
var _x := 0.0               # the alley: its middle, its mouth at the road
var _z := 0.0
var _look_at := Vector3.ZERO
var _step_l := 0.0
var _hands: Array = []      # what Kiran has at his hand: blood, bandage
var _wound: Array = []
var _far := false
var _key: OmniLight3D       # Draft 27: on the faces


static func allowed() -> bool:
	return Config.has_value("d24_story", "enabled") and bool(Config.value("d24_story", "enabled"))


static func _t(key: String) -> String:
	return str(Config.value("d24_story", key))


func make(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	island = w.island
	section = "d24_story"
	make_screen(_t("skip"))
	_skip.visible = false
	cam.environment = walk.cam.environment
	cam.far = walk.cam.far
	_dark.color.a = 0.0
	_ui.visible = false
	for e: Array in [["a", 0], ["v", 1], ["s", 2], ["k", 3]]:
		var r := D4Rig.new()
		r.setup(HumanoidRig.Look.PLAYER, Config.value("d18_opening", "friend_shirts")[e[1]], false, Config.value("d18_opening", "friend_trousers")[e[1]])
		add_man(e[0], r)
		D18Suit.friend(r, e[1])
		D24Rebel.give(r)
		await get_tree().process_frame
	for who: String in ["d", "n"]:
		var r := D24Rebel.clothes(Config.value("d24_story", "driver" if who == "d" else "doctor"))
		D27Cast.one(r, "island_driver" if who == "d" else "island_doctor", 0)  # Draft 27: real bodies
		add_man(who, r)
		D24Rebel.give(r)
		await get_tree().process_frame
	var red := D18Shapes.material(Color(0.32, 0.01, 0.01), 0.35)
	var white := D18Shapes.material(Color(0.75, 0.73, 0.68), 0.95)
	var k: D4Rig = (men["k"] as Man).rig
	for e: Array in [[red, 0.105], [white, 0.125]]:
		var real := D27Friend.ready_to(3)  # Draft 27: a real hand: the cloth is wound round it
		k._box(k.joints["l_wrist"], Vector3(0.2, e[1], e[1]), k._rest("LeftHand") + Vector3(0.07 if real else 0.05, 0, 0), e[0], Basis(Vector3.BACK, PI / 2) if real else Basis.IDENTITY)
		if real:
			var wound := CapsuleMesh.new()
			wound.radius = float(e[1]) * 0.46
			wound.height = 0.23
			wound.radial_segments = 14
			wound.rings = 3
			if D27Acting.on() and e[0] == white:
				wound.radius = 0.046
				wound.height = 0.15
				(white as StandardMaterial3D).albedo_color = Color(0.56, 0.53, 0.47)
			k._pieces[-1].mesh = wound
		if D27Acting.on() and e[0] == red:  # the hole through the palm, and what runs down from it
			var hole := SphereMesh.new()
			hole.radius = 0.02
			hole.height = 0.075
			hole.radial_segments = 10
			hole.rings = 5
			k._pieces[-1].mesh = hole
			k._pieces[-1].position = k._rest("LeftHand") + Vector3(0.06, 0, 0)
			for q in 3:
				var run := MeshInstance3D.new()
				var drop := CapsuleMesh.new()
				drop.radius = [0.006, 0.004, 0.005][q]
				drop.height = [0.11, 0.07, 0.09][q]
				drop.radial_segments = 6
				drop.rings = 2
				run.mesh = drop
				run.material_override = red
				run.position = Vector3([0.012, -0.016, 0.002][q], [-0.045, -0.03, -0.05][q], [0.018, 0.014, -0.02][q])
				k._pieces[-1].add_child(run)
			if D25Hero.hero(k):
				D25Hero.hero(k).stain("blood", 0, Color(0.42, 0.01, 0.01))
		_hands.append(k._pieces[-1])
	_bandage(false)
	_face = OmniLight3D.new()
	_face.omni_range = 5.0
	_face.light_color = Color(1.0, 0.8, 0.6)
	_face.light_energy = 0.0
	_face.shadow_enabled = false
	add_child(_face)
	_key = OmniLight3D.new()
	_key.omni_range = 3.2
	_key.omni_attenuation = 1.4
	_key.light_color = Color(1.0, 0.86, 0.72)
	_key.light_energy = 0.0
	_key.shadow_enabled = false
	_key.light_specular = 0.3
	add_child(_key)
	if D27Acting.on():
		for who: String in men:
			D27Acting.of((men[who] as Man).rig)
		if D18StreetLights.level() == "high":
			cam.attributes = CameraAttributesPractical.new()
			(cam.attributes as CameraAttributesPractical).dof_blur_amount = D27Acting.k("blur")
	var p := D24Plan.plot(2, 0, 0)
	var q := D24Plan.plot(2, 1, 0)
	_x = (p.end.x + q.position.x) / 2
	_z = p.position.y


func _bandage(yes: bool) -> void:
	(_hands[0] as Node3D).visible = not yes
	(_hands[1] as Node3D).visible = yes


func _process(delta: float) -> void:
	super(delta)
	if running:
		_light_faces()
		_step_l += delta
		if _step_l > 0.05:
			island.step_lights(_look_at, _step_l)
			_step_l = 0.0
	elif not residents.is_empty():
		var far := walk.at.distance_to(island.safe_roof) > 48.0
		if far != _far:
			_far = far
			for who: String in residents:
				D19Street.sleep((men[who] as Man).rig, far)


# --- before and after -------------------------------------------------------------------------------------------------------

## Draft 36: the hand has healed, the cloth comes off.
func heal_hand() -> void:
	for h: Node3D in _hands:
		h.visible = false


func _own_player() -> void:
	if men.has("p"):
		return
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"), false, Config.value("humanoid", "player_trouser_color"))
	add_man("p", r)
	D18Suit.wear(r)
	D24Rebel.give(r)
	var red := D18Shapes.material(Color(0.3, 0.012, 0.012), 0.3)
	if D25Hero.hero(r):  # Draft 25: on his own cloth and face
		D25Hero.hero(r).stain("blood", 0, Color(0.42, 0.01, 0.01))
		D25Hero.hero(r).mark("blood", 0, Color(0.42, 0.01, 0.01))
		return
	for e: Array in [["chest", "Spine1", Vector3(0.1, 0.13, 0.03), Vector3(-0.08, 0.05, 0.12), 0.3], ["chest", "Spine1", Vector3(0.07, 0.17, 0.03), Vector3(-0.055, -0.02, 0.118), -0.25], ["chest", "Spine1", Vector3(0.13, 0.05, 0.03), Vector3(-0.09, 0.0, 0.119), 0.7], ["chest", "Spine1", Vector3(0.03, 0.22, 0.03), Vector3(-0.1, -0.06, 0.117), 0.08], ["head", "Head", Vector3(0.05, 0.1, 0.02), Vector3(0.05, 0.1, 0.1), 0.0]]:
		r._box(r.joints[e[0]], e[2], r._rest(e[1]) + e[3], red, Basis(Vector3.BACK, e[4]))


## Plays the scenes; then Player 1 stands on the roof and may go where he likes.
func play_all() -> void:
	_own_player()
	walk.busy = true
	walk.filmed = true
	walk.ui.visible = false
	walk.rig.visible = false
	watch.blind = true
	_dark.color.a = 1.0
	_ui.visible = true
	var hidden: Array[Node3D] = []
	for c in watch.garage.cars:
		if c.position.distance_to(Vector3(_x, 0, _z - 2)) < 16.0:
			c.visible = false
			hidden.append(c)
	for c in watch.garage.town:
		c.visible = false
	watch.garage.process_mode = Node.PROCESS_MODE_DISABLED
	_make_auto()
	await _scene(_alley2() if D27Acting.on() else _alley(), Vector3(_x, 0, _z + 3.5), 1.5)
	_auto.queue_free()
	_lights_.queue_free()
	_auto = null
	AudioCues.stop("sc_eng_low")
	await _title(_t("later"))
	_bandage(true)
	await _scene(_roof2() if D27Acting.on() else _roof(), island.safe_roof, 1.7)
	for c in hidden:
		c.visible = true
	for c in watch.garage.town:
		c.visible = true
	watch.garage.process_mode = Node.PROCESS_MODE_INHERIT
	settle()
	_face.light_energy = 0.0
	_key.light_energy = 0.0
	(men["p"] as Man).node.queue_free()
	men.erase("p")
	walk.put(island.safe_roof + Vector3(-0.4, 0, 1.6), PI)
	walk.filmed = false
	walk.rig.visible = true
	walk.ui.visible = true
	walk.cam.make_current()
	walk.health = float(Config.value("d24_story", "health"))
	watch.blind = false
	var tw := create_tween()
	tw.tween_property(_dark, "color:a", 0.0, 0.9)
	tw.tween_callback(func() -> void: _ui.visible = false)


func _scene(list: Array, light_at: Vector3, bright: float) -> void:
	beats = list
	_look_at = light_at
	_face.position = light_at + Vector3(0, 2.1, 0)
	_face.light_energy = bright
	island.step_lights(light_at, 5.0)
	play_from()
	await over


func _title(s: String) -> void:
	var l := Label.new()
	l.text = s
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 44)
	_ui.add_child(l)
	AudioCues.play("intro_heartbeat")
	await get_tree().create_timer(2.4, false).timeout
	AudioCues.stop("intro_heartbeat")
	l.queue_free()


## Where they are from now on.
func settle() -> void:
	var c := island.safe_roof
	_bandage(true)
	if D36Finale.allowed() and bool(D24Save.value("finale", false)):      # Draft 36
		heal_hand()
	residents = {"k": [c + Vector3(-0.6, 0.06, -2.4), 180.0, "ac/handsit" if D27Acting.on() else "jl/sit"], "n": [c + Vector3(0.75, 0, -1.7), 65.0, "do/smoke"], "a": [c + Vector3(-3.0, 0, 2.6), 200.0, "jl/stand"], "v": [c + Vector3(-1.7, 0, 3.2), 95.0, "do/talk"], "s": [c + Vector3(2.4, 0, -1.2), 150.0, "do/phone"], "d": [c + Vector3(3.6, 0, 0.6), 100.0, "jl/speak"]}
	for who: String in residents:
		var m: Man = men[who]
		var e: Array = residents[who]
		m.node.visible = true
		m.node.position = e[0]
		m.node.rotation = Vector3(0, deg_to_rad(e[1]), 0)
		m.rig.in_air = false
		m.rig.play(e[2], randf_range(0.9, 1.1))
		D22Doings.hold(m.rig, str(e[2]).trim_prefix("do/"))
	running = false
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}


func _offer() -> Dictionary:
	if absf(walk.at.y - island.safe_roof.y) > 1.0 or walk.run_on:
		return {}
	for who: String in residents:
		if (residents[who][0] as Vector3).distance_to(walk.at) < 1.7:
			return {"kind": "do", "text": _t("text_talk"), "do": func() -> void:
				var l: Array = (D36Finale.chats() if (watch.get_parent() as D24Scene).finale and (watch.get_parent() as D24Scene).finale.open else Config.value("d24_story", "chats") as Dictionary)[who]
				var i := int(men[who].node.get_meta("n", 0))
				men[who].node.set_meta("n", i + 1)
				watch.sniper.say("%s:  %s" % [_name(who), l[i % l.size()]])}
	return {}


func said_by(m: Man) -> String:
	return _name(str(men.find_key(m)))


static func _name(who: String) -> String:
	if who == "d" and D36Finale.named():      # Draft 36
		return str(D36Finale.t_("driver_name"))
	return str((Config.value("d24_story", "names") as Dictionary).get(who, ""))


func _make_auto() -> void:
	if D27Traffic.on():   # Draft 27
		_auto = D27Traffic.town("driver", Color.WHITE)
		_auto.set_process(true)
	else:
		_auto = MeshInstance3D.new()
		(_auto as MeshInstance3D).mesh = D24Models.mesh("driver", Color(0.1, 0.25, 0.55))
	add_child(_auto)
	_lights_ = SpotLight3D.new()
	_lights_.spot_range = 16.0
	_lights_.spot_angle = 38.0
	_lights_.light_color = Color(1.0, 0.88, 0.62)
	_lights_.light_energy = 0.0
	add_child(_lights_)


# --- the steps ----------------------------------------------------------------------------------------------------------------------

## One step for every line: who speaks moves, the others wait; the camera looks at who speaks (`views`).
func _lines(key: String, stand: Dictionary, views: Dictionary, more := {}) -> Array:
	var out: Array = []
	var list: Array = Config.value("d24_story", key)
	for i in list.size():
		var l: Array = list[i]
		var who := str(l[0])
		var all := {}
		for m: String in stand:
			var e: Array = stand[m]
			var clip: String = e[2]
			if m == who:
				clip = {"jl/stand": "jl/speak", "do/smoke": "jl/speak"}.get(clip, clip)
			all[m] = {"path": [[0.0, e[0], e[1]]], "clips": [[0.0, clip]]}
		var view: Array = views.get(who, views[""])
		var v: Array = view[i % view.size()]
		out.append({"name": "%s%d" % [key, i], "secs": float(l[2]), "men": all, "cam": [[0.0, "", v[0], v[1]]], "do": [[0.05, say.bind(_name(who), str(l[1]), float(l[2]))]]}.merged(more, true))
	return out


func _alley() -> Array:
	var x := _x
	var z := _z
	var o := func(dx: float, y: float, dz: float) -> Vector3: return Vector3(x + dx, y, z + dz)
	var drop := func(t0: float, dx: float, dz: float, yaw: float, up: String, long: float) -> Dictionary:
		return {"path": [[0.0, o.call(dx, 13.0, dz + 1.4), yaw], [t0, o.call(dx, 13.0, dz + 1.4), yaw], [t0 + 1.05, o.call(dx, 0.0, dz + 0.9), yaw], [t0 + 1.7, o.call(dx, 0.0, dz), yaw]], "clips": [[0.0, "pk/plunge", 1.4], [t0 + 1.05, up, long]]}
	var sit_p: Vector3 = o.call(-0.8, 0.0, 3.3)
	var sit_k: Vector3 = o.call(0.8, 0.0, 4.5)
	var stand := {"p": [sit_p, -90.0, "jl/sit"], "k": [sit_k, 90.0, "jl/sit"], "a": [o.call(0.1, 0.0, 5.2), -45.0, "jl/inject"], "s": [o.call(-0.45, 0.0, 6.6), -15.0, "jl/stand"], "v": [o.call(0.35, 0.0, 1.5), 175.0, "jl/stand"]}
	var views := {
		"": [[[o.call(-0.2, 1.7, 8.2), o.call(0.1, 0.7, 3.0), 52.0], [o.call(-0.1, 1.6, 7.7), o.call(0.1, 0.7, 3.0), 50.0]]],
		"k": [[[o.call(-0.8, 1.05, 3.75), o.call(0.8, 0.75, 4.4), 48.0], [o.call(-0.72, 1.0, 3.85), o.call(0.8, 0.78, 4.4), 44.0]]],
		"p": [[[o.call(0.75, 1.05, 2.7), o.call(-0.8, 0.75, 3.35), 48.0], [o.call(0.68, 1.0, 2.8), o.call(-0.8, 0.78, 3.35), 44.0]]],
		"a": [[[o.call(-0.85, 1.35, 3.9), o.call(0.15, 0.95, 5.2), 46.0], [o.call(-0.8, 1.3, 4.0), o.call(0.15, 0.95, 5.2), 43.0]]],
		"s": [[[o.call(-0.95, 1.62, 4.2), o.call(-0.42, 1.5, 6.6), 40.0], [o.call(-0.95, 1.6, 4.35), o.call(-0.45, 1.5, 6.6), 37.0]]],
		"v": [[[o.call(-0.3, 1.5, 3.4), o.call(0.35, 1.5, 1.5), 42.0], [o.call(-0.25, 1.5, 3.2), o.call(0.35, 1.5, 1.5), 39.0]]],
	}
	var out: Array = [{"name": "down", "secs": 5.4,
		"men": {"v": drop.call(0.2, 0.35, 1.5, 0.0, "pk/roll", 0.9), "s": drop.call(0.75, -0.45, 6.6, 0.0, "pk/roll", 0.9), "a": drop.call(1.25, 0.2, 5.2, 0.0, "pk/hero", 1.0), "k": drop.call(1.8, 0.5, 4.5, 0.0, "jl/hurtup", 2.4), "p": drop.call(2.4, -0.4, 3.3, 0.0, "jl/hurtup", 2.4)},
		"cam": [[0.0, "", [o.call(-0.4, 0.6, 9.4), o.call(0, 4.6, 3.4), 62.0], [o.call(-0.35, 0.7, 9.0), o.call(0, 0.9, 3.0), 56.0]]],
		"do": [[1.25, land_("v")], [1.8, land_("s")], [2.3, land_("a")], [2.85, land_("k")], [3.45, land_("p")]]}]
	out.append_array(_lines("alley", stand, views))
	# The auto: its light comes round the corner before it.
	var come := func(at_: float) -> void:
		var k := clampf(at_ / 2.4, 0.0, 1.0)
		_set_auto(lerpf(24.0, 0.0, 1.0 - (1.0 - k) * (1.0 - k)))
	out.append({"name": "auto", "secs": 4.2, "men": _still(stand, {"v": 0.0}), "each": come, "cam": [[0.0, "", [o.call(-0.35, 1.25, 6.2), o.call(0.2, 1.0, -2.0), 54.0], [o.call(-0.3, 1.2, 5.6), o.call(0.1, 1.0, -2.0), 48.0]]],
		"do": [[0.0, func() -> void:
			AudioCues.play("sc_eng_low", 1.1)
			AudioCues.set_volume_db("sc_eng_low", -10.0)], [2.3, func() -> void: AudioCues.play("brake_screech", 1.2)], [3.0, func() -> void: AudioCues.play("fin_car_horn", 1.5)]]})
	var there := stand.duplicate()
	there["v"] = [o.call(0.75, 0.0, 2.6), 60.0, "jl/stand"]
	there["d"] = [o.call(-0.1, 0.0, 0.1), 180.0, "jl/stand"]
	views["d"] = [[[o.call(0.45, 1.35, 2.7), o.call(-0.1, 1.45, 0.1), 42.0], [o.call(0.4, 1.4, 2.4), o.call(-0.1, 1.48, 0.1), 38.0]]]
	out.append_array(_lines("driver_lines", there, views, {"each": func(_a: float) -> void: _set_auto(0.0)}))
	# He gets up, says two words, and falls.
	var last := _still(there, {})
	last["p"] = {"path": [[0.0, sit_p, -90.0], [1.0, o.call(-0.3, 0.0, 3.0), -30.0], [3.6, o.call(-0.15, 0.0, 2.6), 0.0]], "clips": [[0.0, "jl/hurtup", 1.6], [1.6, "jl/speak"], [3.3, "jl/crush", 1.0]]}
	out.append({"name": "falls", "secs": 5.0, "men": last, "each": func(_a: float) -> void: _set_auto(0.0), "slow": [[3.2, 4.4, 0.5]],
		"cam": [[0.0, "", [o.call(0.25, 1.6, 4.75), o.call(-0.2, 1.2, 2.4), 54.0], [o.call(0.2, 1.5, 4.6), o.call(-0.2, 1.1, 2.0), 46.0]], [3.2, "", [o.call(0.6, 0.35, 4.6), o.call(-0.15, 0.5, 2.3), 50.0], [o.call(0.6, 0.3, 4.4), o.call(-0.15, 0.25, 2.3), 48.0]]],
		"do": [[1.7, say.bind(_name("p"), _t("last_words"), 1.7)], [3.7, func() -> void:
			bump(0.8)
			AudioCues.play("knockdown", 0.7)]]})
	# Through his eyes: the driver bends over him; it gets dark twice, the second time for good.
	var eyes := _still(there, {})
	eyes.erase("p")
	eyes["d"] = {"path": [[0.0, o.call(0.0, 0.0, 0.7), 180.0], [1.6, o.call(0.05, 0.0, 1.55), 180.0]], "clips": [[0.0, "walk"], [1.6, "jl/inject"]]}
	eyes["a"] = {"path": [[0.0, o.call(-0.7, 0.0, 3.4), -30.0]], "clips": [[0.0, "jl/inject"]]}
	out.append({"name": "eyes", "secs": 7.0, "men": eyes, "each": func(a: float) -> void:
			_set_auto(0.0)
			_dark.color.a = clampf(maxf(1.0 - a * 1.4, maxf(1.0 - absf(a - 2.9) * 1.8, (a - 5.0) * 0.8)), 0.0, 1.0),
		"cam": [[0.0, "", [o.call(0.05, 0.24, 2.75), o.call(0.0, 1.5, 0.6), 62.0, 14.0], [o.call(0.05, 0.24, 2.75), o.call(0.05, 0.95, 1.5), 58.0, 8.0]], [2.9, "", [o.call(0.05, 0.26, 2.75), o.call(0.05, 0.95, 1.5), 60.0, -10.0], [o.call(0.05, 0.75, 2.4), o.call(0.0, 1.1, 0.0), 60.0, -22.0]]],
		"do": [[0.4, say.bind(_name("d"), _t("driver_last"), 2.6)], [3.2, say.bind(_name("a"), _t("arjun_last"), 2.2)]]})
	return out


## Everybody as in `stand`; turned: {who: other yaw}.
static func _still(stand: Dictionary, turned: Dictionary) -> Dictionary:
	var out := {}
	for m: String in stand:
		var e: Array = stand[m]
		out[m] = {"path": [[0.0, e[0], turned.get(m, e[1])]], "clips": [[0.0, e[2]]]}
	return out


func land_(who: String) -> Callable:
	return func() -> void:
		bump(0.7 if who in ["p", "k"] else 0.45)
		AudioCues.play("pk_land_heavy" if who in ["p", "k"] else "pk_roll", randf_range(0.92, 1.05))
		if who in ["p", "k"]:
			AudioCues.play("grab_grunt", 0.8)


## So many metres before the mouth of the alley, on the road, its light turned to them at the end.
func _set_auto(far: float) -> void:
	_auto.position = Vector3(_x + 0.6 + far, 0, _z - 2.4)
	_auto.rotation.y = deg_to_rad(90.0) - deg_to_rad(38.0) * (1.0 - clampf(far / 4.0, 0.0, 1.0)) * -1.0
	var d := -_auto.basis.z
	_lights_.position = _auto.position + d * 1.5 + Vector3.UP * 0.95
	_lights_.basis = Basis.looking_at((d + Vector3.DOWN * 0.06).normalized())
	_lights_.light_energy = 5.0


func _roof() -> Array:
	var c := island.safe_roof
	var o := func(x: float, y: float, z: float) -> Vector3: return c + Vector3(x, y, z)
	var bed: Vector3 = o.call(-2.4, 0.06, -1.6)
	var stand := {"p": [o.call(-2.3, 0.06, -1.9), 180.0, "jl/sit"], "k": [o.call(-0.6, 0.06, -2.4), 180.0, "jl/sit"], "n": [o.call(0.25, 0, -1.9), 70.0, "jl/inject"], "a": [o.call(-3.0, 0, 0.7), -20.0, "jl/stand"], "v": [o.call(-1.5, 0, 1.3), 8.0, "jl/stand"], "s": [o.call(-0.1, 0, 1.2), 25.0, "jl/stand"], "d": [o.call(1.4, 0, -0.1), 60.0, "jl/stand"]}
	var views := {
		"": [[[o.call(2.6, 1.9, 3.4), o.call(-1.2, 0.9, -1.2), 50.0], [o.call(2.2, 1.8, 3.1), o.call(-1.2, 0.9, -1.2), 47.0]]],
		"p": [[[o.call(-1.6, 1.05, -0.3), o.call(-2.3, 0.85, -1.9), 44.0], [o.call(-1.65, 1.0, -0.45), o.call(-2.3, 0.86, -1.9), 41.0]]],
		"k": [[[o.call(-1.1, 1.05, -0.7), o.call(-0.6, 0.85, -2.4), 44.0], [o.call(-1.05, 1.0, -0.85), o.call(-0.6, 0.86, -2.4), 41.0]]],
		"n": [[[o.call(-1.3, 1.25, -0.9), o.call(0.2, 1.0, -1.9), 42.0], [o.call(-1.25, 1.2, -1.0), o.call(0.2, 1.0, -1.9), 39.0]]],
		"a": [[[o.call(-2.0, 1.45, -1.3), o.call(-3.0, 1.5, 0.7), 40.0], [o.call(-2.05, 1.45, -1.15), o.call(-3.0, 1.5, 0.7), 38.0]]],
		"v": [[[o.call(-1.9, 1.4, -0.9), o.call(-1.5, 1.5, 1.3), 40.0], [o.call(-1.85, 1.4, -0.75), o.call(-1.5, 1.5, 1.3), 38.0]]],
		"s": [[[o.call(-1.0, 1.4, -0.9), o.call(-0.1, 1.5, 1.2), 40.0], [o.call(-0.95, 1.4, -0.75), o.call(-0.1, 1.5, 1.2), 37.0]]],
		"d": [[[o.call(-0.5, 1.4, -1.0), o.call(1.4, 1.5, -0.1), 40.0], [o.call(-0.4, 1.4, -0.95), o.call(1.4, 1.5, -0.1), 37.0]]],
	}
	var asleep := _still(stand, {})
	asleep["p"] = {"path": [[0.0, bed, 180.0]], "clips": [[0.0, "jl/flatback"], [3.4, "jl/hurtback", 3.0]]}
	var out: Array = [{"name": "wake", "secs": 6.6, "men": asleep, "each": func(a: float) -> void: _dark.color.a = clampf(maxf(1.0 - a * 0.8, 1.0 - absf(a - 1.9) * 2.4), 0.0, 1.0),
		"cam": [[0.0, "", [o.call(-3.3, 1.9, -0.1), o.call(-1.6, 0.4, -2.0), 52.0], [o.call(-3.2, 1.8, 0.0), o.call(-1.6, 0.5, -2.0), 50.0]], [3.3, "", [o.call(0.9, 1.5, 1.0), o.call(-2.0, 0.6, -1.8), 46.0], [o.call(0.6, 1.4, 0.8), o.call(-2.1, 0.8, -1.8), 43.0]]],
		"do": [[0.6, say.bind(_name("a"), _t("wake_words"), 2.6)]]}]
	out.append_array(_lines("roof", stand, views))
	# The port, far away behind the roofs.
	var port := D24Plan.GATE + Vector3(0, 3, 14)
	out.insert(out.size() - int(Config.value("d24_story", "after_port")), {"name": "port", "secs": 6.0, "men": {}, "cam": [[0.0, "", [D24Plan.GATE + Vector3(-34, 15, -20), port + Vector3(4, 0, 8), 46.0], [D24Plan.GATE + Vector3(-20, 12, -16), port + Vector3(6, 0, 6), 43.0]]],
		"do": [[0.0, func() -> void: _look_at = port], [0.1, say.bind(_name("d"), _t("port_words"), 5.4)]]})
	return out


func _begin(i: int) -> void:
	if i < beats.size() and str(beats[i]["name"]).begins_with("roof"):
		_look_at = island.safe_roof
	if i < beats.size() and i >= 0:
		_act(beats[i])
	super(i)


func _miss(_what: String) -> void:
	pass

# --- Draft 27: the same two scenes, acted (D27Acting: poses, breathing, looks; D27Grip: hands that touch) -------------------------

## Who looks at whom and who holds whom in this step; everything else is let go.
func _act(b: Dictionary) -> void:
	if not D27Acting.on():
		return
	var eyes: Dictionary = b.get("eyes", {})
	for who: String in men:
		var m: Man = men[who]
		var a := D27Acting.of(m.rig)
		a.breath = float((b.get("breath", {}) as Dictionary).get(who, 0.0))
		var at: Variant = eyes.get(who)
		if at is String:
			var them: String = at
			a.look = func() -> Vector3: return bone(them, "Head") + Vector3.UP * 0.06
		elif at is Vector3:
			var there: Vector3 = at
			a.look = func() -> Vector3: return there
		else:
			a.look = Callable()
	var kept := {}
	for g: Array in b.get("grips", []):
		D27Grip.of((men[g[0]] as Man).rig).hold(g[1], g[2], g[3] if g.size() > 3 else 0.35, g[4] if g.size() > 4 else 0.08)
		kept[g[0] + g[1]] = true
	for who: String in men:
		for side: String in ["Left", "Right"]:
			if not kept.has(who + side):
				D27Grip.of((men[who] as Man).rig).let_go(side, 0.3)
	if _hard or b.get("new", false):  # another place: at once
		for who: String in men:
			var a := D27Acting.of((men[who] as Man).rig)
			a._w = 1.0 if a.look.is_valid() else 0.0
			for side: String in D27Grip.of((men[who] as Man).rig).arms:
				D27Grip.of((men[who] as Man).rig).arms[side]["w"] = 1.0 if kept.has(who + side) else 0.0


## The light on the faces: beside the camera, near whom it looks at; what is far behind him is a little out of focus.
func _light_faces() -> void:
	if not D27Acting.on() or n < 0 or n >= beats.size():
		return
	var shots: Array = beats[n]["cam"]
	var s: Array = shots[_shot_now(shots, t)]
	var w := clampf(t / float(beats[n]["secs"]), 0.0, 1.0)
	var z: Array = s[3] if s.size() > 3 else s[2]
	var at := (s[2][1] as Vector3).lerp(z[1], w)
	var back := cam.position - at
	var side := back.cross(Vector3.UP).normalized() * float((beats[n] as Dictionary).get("lit", 1.0))
	_key.position = at + back.limit_length(1.5) * 0.75 + side * 0.85 + Vector3.UP * 0.65
	_key.light_energy = D27Acting.k("key") * float((beats[n] as Dictionary).get("bright", 1.0))
	var blur := cam.attributes as CameraAttributesPractical
	if blur:
		blur.dof_blur_far_enabled = back.length() < 4.5
		blur.dof_blur_far_distance = back.length() + 1.0
		blur.dof_blur_far_transition = 3.5


func _dust_at(at: Vector3, big: float) -> void:
	if not D27Acting.on():
		return
	var d := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.75 * big
	var m := D22Doings._puff()
	m.albedo_color = Color(0.75, 0.66, 0.52)
	m.vertex_color_use_as_albedo = true
	q.material = m
	d.mesh = q
	d.amount = 14
	d.lifetime = 1.3
	d.one_shot = true
	d.explosiveness = 0.95
	d.direction = Vector3.UP
	d.spread = 80.0
	d.initial_velocity_min = 0.5 * big
	d.initial_velocity_max = 1.5 * big
	d.gravity = Vector3(0, -0.4, 0)
	d.damping_min = 1.2
	d.damping_max = 1.8
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	d.color_ramp = g
	d.position = at + Vector3.UP * 0.12
	add_child(d)
	d.emitting = true
	get_tree().create_timer(2.0).timeout.connect(d.queue_free)


## One step for every line. stand: who -> [place, yaw, clip, clip while he speaks]; to: whom he speaks to.
func _acted(key: String, stand: Dictionary, views: Dictionary, to: Dictionary, more := {}) -> Array:
	var out: Array = []
	var list: Array = Config.value("d24_story", key)
	var used := {}
	for i in list.size():
		var l: Array = list[i]
		var who := str(l[0])
		var all := {}
		var eyes := {}
		for m: String in stand:
			var e: Array = stand[m]
			all[m] = {"path": [[0.0, e[0], e[1]]], "clips": [[0.0, e[3] if m == who and e.size() > 3 else e[2]]]}
			eyes[m] = who if m != who else to.get(who, "p")
		var view: Array = views[who]
		var v: Array = view[int(used.get(who, 0)) % view.size()]
		used[who] = int(used.get(who, 0)) + 1
		out.append({"name": "%s%d" % [key, i], "secs": float(l[2]), "men": all, "eyes": eyes, "cam": [[0.0, "", v[0], v[1]]], "lit": v[2] if v.size() > 2 else 1.0, "do": [[0.05, say.bind(_name(who), str(l[1]), float(l[2]))]]}.merged(more, true))
	return out


func _alley2() -> Array:
	var x := _x
	var z := _z
	var o := func(dx: float, y: float, dz: float) -> Vector3: return Vector3(x + dx, y, z + dz)
	var hurt := {"p": 0.9, "k": 0.8, "s": 1.0, "a": 0.4, "v": 0.5}
	var drop := func(t0: float, dx: float, dz: float, yaw: float, up: String, long: float) -> Dictionary:
		return {"path": [[0.0, o.call(dx, 13.0, dz + 1.4), yaw], [t0, o.call(dx, 13.0, dz + 1.4), yaw], [t0 + 1.05, o.call(dx, 0.0, dz + 0.9), yaw], [t0 + 1.7, o.call(dx, 0.0, dz), yaw]], "clips": [[0.0, "pk/plunge", 1.4], [t0 + 1.05, up, long]]}
	var sit_p: Vector3 = o.call(-0.72, 0.0, 3.3)
	var sit_k: Vector3 = o.call(0.74, 0.0, 4.5)
	var stand := {"p": [sit_p, -90.0, "ac/slump", "ac/slumptalk"], "k": [sit_k, 90.0, "ac/handsit"], "a": [o.call(0.0, 0.0, 5.02), -48.0, "ac/tend"], "s": [o.call(-0.4, 0.0, 6.6), -10.0, "ac/spent", "ac/spenttalk"], "v": [o.call(0.84, 0.0, 1.35), 118.0, "ac/wall", "ac/walltalk"]}
	# Arjun has Kiran's hand in both of his.
	var palm := func(dy: float, dz: float) -> Callable: return func() -> Vector3: return bone("k", "LeftHand").lerp(bone("k", "LeftForeArm"), 0.12) + Vector3(-0.03, dy, dz)
	var grips := [["a", "Left", palm.call(-0.07, 0.03), 0.4, 0.07], ["a", "Right", palm.call(0.04, 0.05), 0.4, 0.07], ["k", "Right", func() -> Vector3: return bone("k", "LeftForeArm").lerp(bone("k", "LeftHand"), 0.55), 0.4, 0.07]]
	var also := {"grips": grips, "breath": hurt}
	var views := {
		"a": [[[o.call(0.55, 1.2, 3.2), o.call(0.1, 1.08, 5.0), 40.0], [o.call(0.5, 1.2, 3.4), o.call(0.1, 1.1, 5.0), 37.0]],
			[[o.call(-0.8, 1.2, 3.75), o.call(0.28, 1.0, 4.85), 50.0], [o.call(-0.75, 1.15, 3.85), o.call(0.28, 1.0, 4.85), 45.0]],
			[[o.call(-0.45, 0.8, 2.5), o.call(-0.1, 0.95, 5.0), 34.0], [o.call(-0.5, 0.85, 2.6), o.call(-0.1, 0.96, 5.0), 32.0]]],
		"k": [[[o.call(-0.55, 0.95, 4.15), o.call(0.62, 0.78, 4.5), 42.0], [o.call(-0.42, 0.92, 4.2), o.call(0.62, 0.8, 4.5), 36.0]],
			[[o.call(-0.3, 0.72, 3.75), o.call(0.6, 0.84, 4.5), 40.0], [o.call(-0.22, 0.74, 3.85), o.call(0.6, 0.84, 4.5), 34.0]]],
		"p": [[[o.call(0.6, 0.72, 2.75), o.call(-0.55, 0.72, 3.3), 42.0], [o.call(0.5, 0.74, 2.85), o.call(-0.55, 0.76, 3.3), 36.0]],
			[[o.call(0.45, 1.0, 3.75), o.call(-0.55, 0.78, 3.3), 40.0], [o.call(0.3, 0.95, 3.65), o.call(-0.55, 0.8, 3.3), 33.0]]],
		"s": [[[o.call(-0.88, 1.3, 5.0), o.call(-0.36, 1.2, 6.5), 50.0], [o.call(-0.86, 1.36, 5.1), o.call(-0.36, 1.32, 6.5), 46.0]]],
		"v": [[[o.call(-0.7, 1.4, 3.1), o.call(0.72, 1.42, 1.35), 40.0], [o.call(-0.62, 1.42, 2.9), o.call(0.72, 1.44, 1.35), 36.0]]],
	}
	var out: Array = [{"name": "down", "secs": 6.4, "breath": hurt, "bright": 0.7,
		"men": {"v": drop.call(0.5, 0.45, 1.5, 0.0, "pk/roll", 0.9), "s": drop.call(1.05, -0.4, 6.2, 0.0, "pk/roll", 0.9), "a": drop.call(1.55, 0.25, 4.6, 0.0, "pk/hero", 1.0), "k": drop.call(2.2, 0.45, 5.2, 0.0, "jl/hurtup", 3.0), "p": drop.call(2.9, -0.35, 2.9, 0.0, "jl/hurtup", 3.0)},
		"cam": [[0.0, "", [o.call(0.0, 0.4, 9.4), o.call(0, 8.5, 4.4), 62.0], [o.call(0.0, 0.5, 9.2), o.call(0, 5.5, 4.0), 58.0]], [1.5, "", [o.call(-0.75, 0.55, -0.6), o.call(0.1, 1.2, 4.4), 50.0], [o.call(-0.7, 0.6, -0.4), o.call(0.1, 0.8, 4.4), 46.0]], [3.85, "", [o.call(-0.78, 0.4, 1.3), o.call(-0.2, 0.45, 3.3), 52.0], [o.call(-0.74, 0.5, 1.4), o.call(-0.28, 0.62, 3.2), 48.0]]],
		"do": [[1.55, _down.bind("v", o.call(0.45, 0, 2.4))], [2.1, _down.bind("s", o.call(-0.4, 0, 7.1))], [2.6, _down.bind("a", o.call(0.25, 0, 5.5))], [3.25, _down.bind("k", o.call(0.45, 0, 6.1))], [3.95, _down.bind("p", o.call(-0.35, 0, 3.8))]]}]
	out.append_array(_acted("alley", stand, views, {"a": "k", "k": "a", "v": "k", "s": "v", "p": "a"}, also))
	out[1]["new"] = true
	# The auto: its light on the walls before it is there; everybody turns to it.
	var come := func(at_: float) -> void:
		var q := clampf(at_ / 2.4, 0.0, 1.0)
		_set_auto(lerpf(26.0, 0.0, 1.0 - (1.0 - q) * (1.0 - q)))
		_auto.rotation.x = -0.05 * smoothstep(1.5, 2.3, at_) * (1.0 - smoothstep(2.4, 2.8, at_))  # it dives on its brakes
	var road: Vector3 = o.call(0.5, 1.1, -2.2)
	var up := _still(stand, {})
	up["v"] = {"path": [[0.0, stand["v"][0], 118.0], [1.0, stand["v"][0], 118.0], [1.5, o.call(0.6, 0.0, 1.9), 10.0]], "clips": [[0.0, "ac/wall"], [0.9, "ac/wary"]]}
	up["s"] = {"path": [[0.0, stand["s"][0], -10.0]], "clips": [[0.0, "ac/spent"], [0.8, "ac/wary"]]}
	out.append({"name": "auto", "secs": 4.4, "men": up, "each": come, "eyes": {"a": road, "v": road, "s": road, "k": road, "p": road}, "grips": grips, "breath": hurt,
		"cam": [[0.0, "", [o.call(-0.3, 0.95, 1.7), o.call(0.05, 0.95, 4.8), 56.0], [o.call(-0.25, 0.95, 1.9), o.call(0.05, 0.95, 4.8), 52.0]], [1.35, "", [o.call(-0.25, 0.85, 4.0), o.call(0.0, 0.95, -2.0), 50.0], [o.call(-0.2, 0.85, 3.8), o.call(0.05, 0.95, -2.0), 47.0]], [2.6, "", [o.call(-3.6, 0.5, -3.6), o.call(1.2, 0.9, -1.8), 50.0], [o.call(-3.3, 0.55, -3.5), o.call(0.6, 0.9, -1.6), 46.0]]],
		"do": [[0.0, func() -> void:
			AudioCues.play("sc_eng_low", 1.1)
			AudioCues.set_volume_db("sc_eng_low", -10.0)], [2.0, func() -> void: AudioCues.play("brake_screech", 1.2)], [3.1, func() -> void: AudioCues.play("fin_car_horn", 1.5)]]})
	var there := stand.duplicate()
	there["v"] = [o.call(0.6, 0.0, 1.9), 10.0, "ac/wary", "ac/wary"]
	there["s"] = [o.call(-0.4, 0.0, 6.6), -10.0, "ac/wary", "ac/wary"]
	there["d"] = [o.call(-0.1, 0.0, 0.1), 180.0, "ac/stand", "ac/tell"]
	views["d"] = [[[o.call(-0.4, 1.3, 3.0), o.call(0.05, 1.3, 0.1), 44.0], [o.call(-0.4, 1.34, 2.7), o.call(-0.05, 1.38, 0.1), 40.0]],
		[[o.call(-0.75, 1.3, 1.75), o.call(-0.1, 1.44, 0.1), 40.0], [o.call(-0.68, 1.32, 1.6), o.call(-0.1, 1.46, 0.1), 34.0]],
		[[o.call(0.36, 1.56, 2.4), o.call(-0.1, 1.45, 0.1), 27.0], [o.call(0.32, 1.56, 2.25), o.call(-0.1, 1.47, 0.1), 23.0]]]
	views["v"] = [[[o.call(-0.75, 1.45, 0.75), o.call(0.58, 1.45, 1.9), 42.0], [o.call(-0.68, 1.45, 0.85), o.call(0.58, 1.46, 1.9), 38.0]]]
	views["a"] = [[[o.call(-0.3, 1.1, 2.9), o.call(0.02, 0.98, 5.0), 40.0], [o.call(-0.26, 1.08, 3.05), o.call(0.02, 0.98, 5.0), 36.0]]]
	var talk := _acted("driver_lines", there, views, {"d": "a", "a": "d", "v": "a"}, also.merged({"each": func(_a: float) -> void: _set_auto(0.0)}))
	# He comes from the auto and waves them in.
	talk[0]["secs"] = 3.6
	talk[0]["men"]["d"] = {"path": [[0.0, o.call(0.75, 0.0, -1.35), 160.0], [1.15, o.call(-0.1, 0.0, 0.1), 180.0]], "clips": [[0.0, "walk"], [1.1, "ac/come"]]}
	talk[0]["do"] = [[0.9, talk[0]["do"][0][1]]]
	out.append_array(talk)
	# He gets up against everybody's advice, reaches out, says two words; his knees give way and the driver has him.
	var last := _still(there, {})
	last["p"] = {"path": [[0.0, sit_p, -90.0], [0.9, o.call(-0.6, 0.0, 3.2), -60.0], [2.1, o.call(-0.4, 0.0, 3.0), -8.0], [3.9, o.call(-0.22, 0.0, 2.55), 0.0]], "clips": [[0.0, "ac/riseup", 2.2], [2.2, "ac/sway"], [3.9, "ac/buckle", 1.6]]}
	last["d"] = {"path": [[0.0, there["d"][0], 180.0], [3.75, there["d"][0], 180.0], [4.45, o.call(-0.2, 0.0, 1.82), 180.0]], "clips": [[0.0, "ac/stand"], [3.75, "run"], [4.3, "ac/catch", 0.9]]}
	last["v"] = {"path": [[0.0, there["v"][0], 10.0], [2.4, there["v"][0], 10.0], [3.4, o.call(0.62, 0.0, 3.0), 60.0]], "clips": [[0.0, "ac/wary"]]}
	var shoulder := func(side: String, out_: float) -> Callable: return func() -> Vector3: return bone("p", side + "Arm") + Vector3(out_, -0.08, -0.04)
	out.append({"name": "falls", "secs": 6.6, "men": last, "each": func(_a: float) -> void: _set_auto(0.0), "slow": [[3.8, 5.0, 0.55]], "eyes": {"a": "p", "v": "p", "s": "p", "k": "p", "d": "p", "p": "d"}, "breath": hurt, "grips": grips,
		"cam": [[0.0, "", [o.call(0.05, 0.8, 1.75), o.call(-0.55, 0.75, 3.2), 46.0], [o.call(-0.1, 1.1, 1.2), o.call(-0.42, 1.15, 3.0), 46.0]], [2.3, "", [o.call(-0.62, 1.55, 0.95), o.call(-0.28, 1.3, 2.8), 42.0], [o.call(-0.58, 1.5, 1.05), o.call(-0.26, 1.3, 2.7), 36.0]], [3.9, "", [o.call(0.95, 1.0, 1.75), o.call(-0.3, 1.0, 2.3), 64.0], [o.call(0.92, 0.8, 1.85), o.call(-0.25, 0.78, 2.22), 58.0]]],
		"do": [[2.5, say.bind(_name("p"), _t("last_words"), 1.6)], [4.35, func() -> void:
			D27Grip.of((men["d"] as Man).rig).hold("Left", shoulder.call("Right", 0.05), 0.16, 0.09)
			D27Grip.of((men["d"] as Man).rig).hold("Right", shoulder.call("Left", -0.05), 0.16, 0.09)], [4.6, func() -> void:
			bump(0.5)
			_dust_at(o.call(-0.22, 0, 2.5), 0.7)
			AudioCues.play("knockdown", 0.8)]]})
	# Through his eyes: they bend over him; it gets dark twice, the second time for good.
	var me: Vector3 = o.call(0.0, 0.45, 2.75)
	var eyes := _still(there, {})
	eyes.erase("p")
	eyes.erase("k")
	eyes["d"] = {"path": [[0.0, o.call(-0.12, 0.0, 1.95), 180.0]], "clips": [[0.0, "ac/over"]]}
	eyes["a"] = {"path": [[0.0, o.call(-0.78, 0.0, 2.75), -90.0]], "clips": [[0.0, "ac/over"]]}
	eyes["v"] = {"path": [[0.0, o.call(0.7, 0.0, 1.75), 160.0]], "clips": [[0.0, "ac/stand"]]}
	eyes.erase("s")
	out.append({"name": "eyes", "secs": 7.0, "new": true, "bright": 0.9, "men": eyes, "eyes": {"d": me, "a": me, "v": me}, "breath": hurt, "each": func(a: float) -> void:
			_set_auto(0.0)
			_dark.color.a = clampf(maxf(1.0 - a * 1.4, maxf(1.0 - absf(a - 2.9) * 1.8, (a - 5.0) * 0.8)), 0.0, 1.0),
		"cam": [[0.0, "", [o.call(0.05, 0.2, 2.95), o.call(-0.08, 1.05, 2.05), 66.0, 12.0], [o.call(0.05, 0.22, 2.95), o.call(-0.1, 1.05, 2.05), 60.0, 6.0]], [2.9, "", [o.call(0.05, 0.22, 2.95), o.call(-0.35, 1.05, 2.3), 62.0, -8.0], [o.call(0.05, 0.24, 2.95), o.call(-0.3, 1.1, 2.3), 66.0, -18.0]]],
		"do": [[0.4, say.bind(_name("d"), _t("driver_last"), 2.6)], [3.2, say.bind(_name("a"), _t("arjun_last"), 2.2)]]})
	# And away: the auto races through the empty street.
	out.append({"name": "away", "secs": 3.4, "new": true, "bright": 0.0, "men": {}, "each": func(a: float) -> void:
			_set_auto(-3.0 - 2.0 * a - 3.2 * a * a)
			_auto.rotation = Vector3(0.015 * sin(a * 21.0), deg_to_rad(90.0), 0.03 * sin(a * 5.0))
			_dark.color.a = clampf(maxf(1.0 - a * 1.6, (a - 2.3) * 1.1), 0.0, 1.0),
		"cam": [[0.0, "", [o.call(-13.0, 0.55, -3.9), o.call(-4.0, 0.9, -2.4), 48.0], [o.call(-13.0, 0.6, -3.9), o.call(-18.0, 0.9, -2.4), 52.0]]],
		"do": [[0.0, func() -> void:
			AudioCues.play("sc_eng_low", 1.45)
			AudioCues.set_volume_db("sc_eng_low", -5.0)]]})
	return out


func _down(who: String, at: Vector3) -> void:
	land_(who).call()
	_dust_at(at, 1.2 if who in ["p", "k"] else 0.8)


func _roof2() -> Array:
	var c := island.safe_roof
	var o := func(x: float, y: float, z: float) -> Vector3: return c + Vector3(x, y, z)
	var bed: Vector3 = o.call(-2.4, 0.055, -2.0)
	var stand := {"p": [bed, 180.0, "ac/knees", "ac/kneestalk"], "k": [o.call(-0.6, 0.055, -2.5), 180.0, "ac/handsit"], "n": [o.call(0.1, 0, -2.0), 55.0, "ac/tend"], "a": [o.call(-3.0, 0, -1.05), -30.0, "ac/rest", "ac/resttalk"], "v": [o.call(-1.55, 0, 0.35), 15.0, "ac/knees", "ac/kneestalk"], "s": [o.call(-0.35, 0, 0.75), 20.0, "ac/stand", "ac/tell"], "d": [o.call(1.02, 0, 0.42), 62.0, "ac/post", "ac/posttalk"]}
	# The doctor winds the cloth round the hand.
	var turn := func() -> Vector3:
		var a := Time.get_ticks_msec() * 0.0035
		return bone("k", "LeftHand") + Vector3(cos(a) * 0.07, 0.01, sin(a) * 0.07)
	var grips := [["n", "Left", func() -> Vector3: return bone("k", "LeftHand") + Vector3(0.03, -0.07, 0.02), 0.4, 0.07], ["n", "Right", turn, 0.4, 0.07], ["k", "Right", func() -> Vector3: return bone("k", "LeftForeArm").lerp(bone("k", "LeftHand"), 0.5), 0.4, 0.07]]
	var also := {"grips": grips, "breath": {"p": 0.35, "k": 0.25}}
	var views := {
		"p": [[[o.call(-1.55, 0.8, -0.55), o.call(-2.4, 0.78, -2.0), 40.0], [o.call(-1.62, 0.8, -0.7), o.call(-2.4, 0.8, -2.0), 35.0]],
			[[o.call(-1.15, 0.9, -1.3), o.call(-2.38, 0.8, -1.95), 40.0], [o.call(-1.25, 0.9, -1.35), o.call(-2.38, 0.82, -1.95), 35.0]]],
		"k": [[[o.call(-1.25, 0.85, -1.15), o.call(-0.55, 0.78, -2.45), 42.0], [o.call(-1.2, 0.85, -1.28), o.call(-0.55, 0.8, -2.45), 37.0]]],
		"n": [[[o.call(-1.15, 0.95, -1.3), o.call(-0.05, 1.12, -2.0), 46.0], [o.call(-1.08, 0.95, -1.38), o.call(-0.05, 1.14, -2.0), 42.0]]],
		"a": [[[o.call(-1.75, 1.0, -2.3), o.call(-2.9, 1.12, -1.05), 42.0], [o.call(-1.85, 1.0, -2.2), o.call(-2.9, 1.15, -1.05), 38.0]]],
		"v": [[[o.call(-1.95, 0.85, -1.2), o.call(-1.55, 0.78, 0.35), 40.0], [o.call(-1.9, 0.85, -1.05), o.call(-1.55, 0.8, 0.35), 36.0]]],
		"s": [[[o.call(-1.0, 1.35, -0.95), o.call(-0.36, 1.42, 0.75), 40.0], [o.call(-0.95, 1.38, -0.8), o.call(-0.36, 1.45, 0.75), 34.0]]],
		"d": [[[o.call(-0.35, 1.3, -0.75), o.call(0.98, 1.38, 0.4), 42.0], [o.call(-0.25, 1.34, -0.65), o.call(0.98, 1.42, 0.4), 36.0]],
			[[o.call(0.15, 1.5, 1.35), o.call(0.98, 1.42, 0.4), 44.0], [o.call(0.22, 1.5, 1.25), o.call(0.98, 1.44, 0.4), 38.0]]],
	}
	var asleep := _still(stand, {})
	asleep["p"] = {"path": [[0.0, bed, 180.0]], "clips": [[0.0, "ac/lie"], [2.4, "ac/wake", 4.4]]}
	var out: Array = [{"name": "wake", "secs": 7.2, "new": true, "men": asleep, "grips": grips, "eyes": {"a": "p", "n": "k", "k": "p", "v": "p", "s": "p", "d": "p"}, "breath": {"p": 0.6, "k": 0.25}, "each": func(a: float) -> void: _dark.color.a = clampf(maxf(1.0 - a * 0.8, 1.0 - absf(a - 1.9) * 2.4), 0.0, 1.0),
		"cam": [[0.0, "", [o.call(-1.65, 0.62, -3.0), o.call(-2.4, 0.18, -2.62), 44.0], [o.call(-1.75, 0.55, -2.95), o.call(-2.4, 0.2, -2.62), 38.0]], [2.0, "", [o.call(-0.75, 1.15, -0.1), o.call(-2.35, 0.4, -2.0), 50.0], [o.call(-0.95, 1.0, -0.35), o.call(-2.4, 0.72, -1.95), 44.0]]],
		"do": [[0.6, say.bind(_name("a"), _t("wake_words"), 2.6)]]}]
	out.append_array(_acted("roof", stand, views, {"a": "p", "k": "p", "v": "d", "s": "v", "p": "a", "d": "p", "n": "p"}, also))
	# The port, far away behind the roofs.
	var port := D24Plan.GATE + Vector3(0, 3, 14)
	out.insert(out.size() - int(Config.value("d24_story", "after_port")), {"name": "port", "secs": 6.0, "bright": 0.0, "men": {}, "cam": [[0.0, "", [D24Plan.GATE + Vector3(-34, 15, -20), port + Vector3(4, 0, 8), 46.0], [D24Plan.GATE + Vector3(-20, 12, -16), port + Vector3(6, 0, 6), 43.0]]],
		"do": [[0.0, func() -> void: _look_at = port], [0.1, say.bind(_name("d"), _t("port_words"), 5.4)]]})
	return out

class_name D36Finale
extends Node3D
## Draft 36, M1: the beginning of the finale. Once all four rebels are with him a gold star stands on the map and a gold ring on the
## safe roof (D24Map). There: the driver tells his name, then BEGIN THE FINALE / NOT YET; at BEGIN Doctor Nagu says a
## line, the game saves and the port is loaded (D36Scene.go). Words: [d36_finale].

var scene: D24Scene
var walk: D22Walk
var watch: D24Watch
var story: D24Story
var at := Vector3.ZERO
var open := false         # all four are with him
var asking := false
var card: CanvasLayer
var _ring: Node3D
var _look := 0.0


static func t_(key: String) -> Variant:
	return Config.value("d36_finale", key)


static func allowed() -> bool:
	return Config.has_value("d36_finale", "enabled") and bool(t_("enabled")) and D36Scene.on()


## Has the driver told his name? (D24Story._name)
static func named() -> bool:
	return allowed() and bool(D24Save.value("ramanna", false))


## What the people on the roof say now (D24Story._offer).
static func chats() -> Dictionary:
	return t_("chats")


func begin(s: D24Scene) -> void:
	scene = s
	walk = s.walk
	watch = s.watch
	story = s.story
	at = watch.island.safe_roof + (t_("place") as Vector3)
	_make_ring()
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		var now := scene.quests.rebels.size() > 0 and scene.quests.open_().is_empty() and not story.running
		if now and not open:
			_tell()
		open = now
	_ring.visible = open and not asking
	_ring.scale = Vector3.ONE * (1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.004))


## A moment after the last one has joined (his own message stands there first).
func _tell() -> void:
	await get_tree().create_timer(float(t_("tell_after")), false).timeout
	if open and not asking:
		watch.sniper.say(str(t_("come")))


func _offer() -> Dictionary:
	if not open or asking or watch.shootout or walk.run_on or walk.at.distance_to(at) > float(t_("reach")):
		return {}
	return {"kind": "do", "text": str(t_("text")), "do": ask}


func _make_ring() -> void:
	_ring = Node3D.new()
	_ring.position = at
	add_child(_ring)
	var t := TorusMesh.new()
	t.inner_radius = 0.62
	t.outer_radius = 0.7
	t.rings = 28
	t.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = D24Map.GOLD
	var m := MeshInstance3D.new()
	m.mesh = t
	m.material_override = mat
	m.position.y = 0.06
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.add_child(m)
	var l := Label3D.new()
	l.text = str(t_("title"))
	l.position.y = 2.15
	l.font_size = 64
	l.outline_size = 16
	l.pixel_size = 0.0022
	l.modulate = D24Map.GOLD
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_ring.add_child(l)
	_ring.visible = false


# --- the talk and the question ------------------------------------------------------------------------------------------------

func ask() -> void:
	if asking:
		return
	asking = true
	var crew := scene.crew
	var eye := walk.cam.global_transform
	var blind := watch.blind
	walk.busy = true
	walk.ui.visible = false
	watch.blind = true
	crew.talking = true
	crew.solo = true
	crew.quiet = true
	var cam := Camera3D.new()
	cam.environment = walk.cam.environment
	cam.far = walk.cam.far
	cam.near = 0.08
	cam.fov = 44.0
	add_child(cam)
	walk.rig.play("pal/tall")
	if not named():
		await _say(cam, t_("first"))
		D24Save.put("ramanna", true)
	await _say(cam, t_("question"))
	if await _choose():
		story.heal_hand()
		await _say(cam, t_("before"))
		D24Save.put("finale", true)
		D24Auto.leaving(get_tree())
		if D28Checkpoint.on():      # (CONTINUE: THE PORT)
			D28Checkpoint.write("port", {})
		D36Loading.on_top(self)
		D36Scene.from_story = true
		D36Scene.go(get_tree())
		return
	walk.rig.play("idle")
	walk.ui.visible = true
	D22Glide.fly(walk, eye, walk.cam, 0.5)
	cam.queue_free()
	crew.talking = false
	crew.solo = false
	crew.quiet = false
	watch.blind = blind
	for who: String in story.residents:      # as they stood and sat before
		var e: Array = story.residents[who]
		var m: D23Film.Man = story.men[who]
		m.node.rotation.y = deg_to_rad(e[1])
		m.rig.play(e[2])
		D22Doings.hold(m.rig, str(e[2]).trim_prefix("do/"))
	asking = false      # (D22Walk._do lets him walk again)


## Lines [[who, words, seconds, to whom], ...] with the names of D24Story; "p" = Player 1.
func _say(cam: Camera3D, lines: Array) -> void:
	var box := D18Box.new()
	add_child(box)
	await get_tree().process_frame
	for l: Array in lines:
		var a := _where(l[0])
		var b := _where(l[3])
		scene.crew._face_of(cam, a, b)
		# A soft light on the face of who speaks, from beside the camera.
		var face := a + Vector3.UP * 1.55
		story._key.position = face + (cam.global_position - face).normalized().rotated(Vector3.UP, 0.6) * 1.1 + Vector3.UP * 0.25
		story._key.light_energy = float(t_("light"))
		if l[0] == "p" or l[3] == "p":
			walk._face(((b if l[0] == "p" else a) - walk.at) * Vector3(1, 0, 1))
		walk.rig.play("do/talk" if l[0] == "p" else "pal/tall")
		if l[0] != "p":
			var m: D23Film.Man = story.men[l[0]]
			m.node.rotation.y = atan2(a.x - b.x, a.z - b.z)
			m.rig.play("jl/speak")
			D22Doings.hold(m.rig, "")
		box.say(D24Story._name(l[0]), str(l[1]), float(l[2]))
		await box.done
		if l[0] != "p":
			(story.men[l[0]] as D23Film.Man).rig.play("jl/stand")
	story._key.light_energy = 0.0
	box.queue_free()


func _where(who: String) -> Vector3:
	return walk.at if who == "p" else (story.men[who] as D23Film.Man).node.position


## true = BEGIN THE FINALE.
func _choose() -> bool:
	card = CanvasLayer.new()
	card.layer = 70
	add_child(card)
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0.5)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(dark)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	mid.add_child(v)
	for e: Array in [["title", 76, D24Map.GOLD], ["about", 30, Color(0.9, 0.9, 0.9)]]:
		var l := Label.new()
		l.text = str(t_(e[0]))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", e[1])
		l.add_theme_color_override("font_color", e[2])
		v.add_child(l)
	var got := [-1]
	for i in 2:
		var b := Button.new()
		b.name = ["Yes", "No"][i]
		b.text = str(t_(["yes", "no"][i]))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(720, 110)
		b.add_theme_font_size_override("font_size", 38)
		b.pressed.connect(func() -> void: got[0] = i)
		v.add_child(b)
	AudioCues.play("choice_tick", 1.0)
	while got[0] < 0:
		await get_tree().process_frame
	AudioCues.play("counter_success" if got[0] == 0 else "choice_tick", 0.9)
	card.queue_free()
	card = null
	return got[0] == 0

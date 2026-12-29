class_name D36Sneak
extends Node3D
## Draft 36, M4: "down" on the wire from the high-rise to the first roof of the yard, "yard" past the guards to the huge gate, "gate": the
## rebels run up it and over, open the small door from inside: "Clear. Come." Words, places, guards: [d36_sneak].

var mission: D36Mission
var scene: D36Scene
var watch: D36Watch
var walk: D22Walk
var company: D36Company
var seen := 0                   # tests
var _ring: Node3D
var _door: StaticBody3D
var _cam: Camera3D
var _again := false
var _words: Label                 # what is said in a film (Player 1's own screen is hidden then)


static func s_(key: String) -> Variant:
	return Config.value("d36_sneak", key)


func make(m: D36Mission) -> void:
	mission = m
	scene = m.scene
	watch = scene.watch
	walk = scene.walk
	watch.on_seen = _was_seen
	watch.sneak = self
	_ring = _make_ring()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	add_child(_cam)
	_make_door()
	if D24Moves.allowed():
		var moves := D24Moves.new()
		add_child(moves)
		moves.begin(walk)


## The small door beside the gate: shut until a rebel opens it.
func _make_door() -> void:
	var d := D36Plan.DOOR_X
	_door = StaticBody3D.new()
	_door.collision_layer = D22Palace.LAYER
	_door.collision_mask = 0
	_door.position = Vector3(d.x, 0, D36Plan.GATE_Z)
	add_child(_door)
	var size := Vector3(d.y - d.x, 2.4, 0.12)
	var b := BoxShape3D.new()
	b.size = size
	var c := CollisionShape3D.new()
	c.shape = b
	c.position = Vector3(size.x / 2, 1.2, 0)
	_door.add_child(c)
	var mesh := BoxMesh.new()
	mesh.size = size
	var v := MeshInstance3D.new()
	v.mesh = mesh
	v.material_override = D18Shapes.material(Color(0.2, 0.09, 0.07), 0.6, 0.3)
	v.position = c.position
	_door.add_child(v)


func open_door(at_once := false) -> void:
	_door.collision_layer = 0
	if at_once:
		_door.rotation.y = deg_to_rad(105.0)
		return
	AudioCues.play("shop_door", 0.75)
	create_tween().tween_property(_door, "rotation:y", deg_to_rad(105.0), 0.9).set_trans(Tween.TRANS_SINE)


func shut_door() -> void:
	_door.collision_layer = D22Palace.LAYER
	_door.rotation.y = 0.0


func _make_ring() -> Node3D:
	var r := Node3D.new()
	add_child(r)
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
	r.add_child(m)
	r.visible = false
	return r


func _show_ring(p: Vector3) -> void:
	_ring.position = p
	_ring.visible = p != Vector3.INF


# --- everybody in his place ----------------------------------------------------------------------------------------------------------------

func gather() -> void:
	if company == null:
		company = D36Company.new()
		add_child(company)
		company.begin_here(watch, mission.friends + [mission.ramanna])


func _put(p: Vector3, yaw: float) -> void:
	scene.go_to(p, yaw)
	gather()
	company.place_mates()


func _rebels(key: String) -> void:
	for i in 4:
		var m := mission.rebels[i]
		var e: Array = (s_(key) as Array)[i]      # [place, looks to (degrees)]
		D19Street.sleep(m.rig, false)
		m.visible = true
		m.rig.in_air = false
		m.rig.anim.speed_scale = 1.0
		m.put(e[0], deg_to_rad(e[1]))
		m.rig.play("pal/low")


func tidy() -> void:
	_show_ring(Vector3.INF)
	watch.wake(false)
	if walk.filmed:
		_film(false)


func _film(yes: bool) -> void:
	walk.busy = yes
	walk.filmed = yes
	walk.ui.visible = not yes
	if yes:
		_cam.environment = walk.cam.environment
		_cam.far = walk.cam.far
		_cam.make_current()
	else:
		if _words:
			_words.text = ""
		walk.cam.make_current()
		walk.lights_at = Vector3.INF


func say(l: Array) -> void:
	var text := "%s:  %s" % [l[0], l[1]] if l[0] != "" else str(l[1])
	if not walk.filmed:
		scene.say(text)
		return
	if _words == null:
		var layer := CanvasLayer.new()
		add_child(layer)
		_words = Label.new()
		_words.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_words.offset_top = -130
		_words.offset_bottom = -50
		_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_words.add_theme_font_size_override("font_size", 34)
		_words.add_theme_color_override("font_outline_color", Color.BLACK)
		_words.add_theme_constant_override("outline_size", 10)
		layer.add_child(_words)
	_words.text = text


## Words while he goes on; stops when the part changes.
func _chat(key: String) -> void:
	var me := mission.turn
	for l: Array in s_(key):
		say(l)
		await get_tree().create_timer(float(l[2]), false).timeout
		if mission.turn != me:
			return


## Until `yes` is true; false = the part has begun anew or was skipped.
func _until(yes: Callable) -> bool:
	var me := mission.turn
	while not yes.call():
		await mission.tick
		if mission.turn != me:
			return false
	return true


# --- down ----------------------------------------------------------------------------------------------------------------------------------------

func down() -> void:
	watch.wake(false)
	shut_door()
	_rebels("rebels_roofs")
	_put(D36Plan.START + Vector3(4.0, 0, 3.0), 0.0)
	_show_ring(D36Plan.WIRE_FROM)
	_chat("down")
	var r: Rect2 = D36Plan.YARD[3][0]
	if await _until(func() -> bool: return not walk.busy and walk.at.y < D36Plan.TOP - 8.0):
		_show_ring(Vector3.INF)
		if not r.has_point(Vector2(walk.at.x, walk.at.z)):      # (he fell past it)
			_put(D36Plan.WIRE_TO, 0.0)


# --- the yard -------------------------------------------------------------------------------------------------------------------------------------

func yard(from_checkpoint: bool) -> void:
	shut_door()
	while true:
		if from_checkpoint:
			_put(D36Plan.WIRE_TO, 0.0)
		from_checkpoint = true
		_rebels("rebels_roofs")
		watch.all_back()
		watch.wake(true)
		_show_ring(s_("meet"))
		_chat("yard")
		var me := mission.turn
		_ahead()
		_gate_men()
		var ok := await _until(func() -> bool: return not walk.busy and D36Runner.flat(walk.at, s_("meet")) < 2.2 and walk.at.y < 2.0)
		if ok:
			break
		if not _again:
			return
		_again = false
		me = mission.turn
		walk.busy = true
		await mission.eye_dark(1.0, 0.45)
		walk.busy = false
		if mission.turn != me:
			mission.eye_dark(0.0, 0.1)
			return
		mission.eye_dark(0.0, 0.6)
	_show_ring(Vector3.INF)
	watch.blind = true
	AudioCues.play("counter_success", 1.0)


func _was_seen() -> void:
	seen += 1
	_again = true
	mission.turn += 1
	watch.blind = true
	scene.say(str(s_("seen")))


## The rebels go before him, each on his own way, far apart.
func _ahead() -> void:
	for i in 4:
		_one_ahead(mission.rebels[i], (s_("rebels_ways") as Array)[i], 1.0 + 1.3 * i)


func _one_ahead(m: D36Man, way: Array, wait: float) -> void:
	if not await m.wait(wait):
		return
	if not await m.go([way[0]], D36Man.c_("run"), "pk/sprint") or not await m.jump(way[1]):
		return
	if not await m.go(way.slice(2), D36Man.c_("run"), "pk/sprint"):
		return
	m.face(Vector3(0, 0, D36Plan.GATE_Z))
	m.rig.play("pal/low")


## The two before the gate: when Player 1 comes near, Deva and Basava take them from behind.
func _gate_men() -> void:
	var n: int = s_("gate_men")
	if not await _until(func() -> bool: return walk.at.z < float(s_("gate_from")) and walk.at.y < 4.0 and mission.rebels[0].rig.current() == "pal/low" and mission.rebels[2].rig.current() == "pal/low"):
		return
	for k in n:
		var g := watch.guards[(s_("guards") as Array).size() - n + k]
		if g.alive() and not g.held:
			_take(mission.rebels[[2, 0][k]], g)
	say(s_("gate_said"))


func _take(m: D36Man, g: D22Sentry) -> void:
	var back := m.position
	company._hold(g)
	if not await m.go([Vector3(back.x, 0, g.position.z), g.position - g.ahead() * 0.75], D36Man.c_("run"), "pk/sprint"):
		return
	var fast := D36Man.c_("choke")
	m.rotation.y = g.rotation.y
	m.rig.play("hg/choke", fast, 0.0)
	g.rig.play("hg/choked", fast, 0.0)
	if not await m.glide(g.position - g.ahead() * 0.4, 0.14) or not await m.wait(2.0 / fast):
		return
	g.put_down()
	g.rig.play("hg/asleep")
	m.rig.play("d36/signal")
	if await m.wait(1.7):
		m.rig.play("pal/low")


# --- the gate -------------------------------------------------------------------------------------------------------------------------------------

func gate(from_checkpoint: bool) -> void:
	shut_door()
	if from_checkpoint or company == null:
		_put(s_("meet"), 0.0)
	watch.wake(true)
	watch.blind = true
	for g in watch.guards:      # (nobody is left to find them)
		if g.alive() and g.position.z < 74.0:
			g.put_down()
			g.vanish()
	_rebels("rebels_gate")
	_film(true)
	var at: Array = s_("camera")      # [from, looks at, from, looks at]
	_cam.global_position = at[0]
	_cam.look_at(at[1])
	walk.lights_at = Vector3(0, 0, 66)
	say(s_("gate_first"))
	var over := [0]
	for i in 4:
		_climb_over(mission.rebels[i], i, over)
	if not await _until(func() -> bool: return over[0] >= 4):
		return
	walk.lights_at = Vector3(15.9, 0, 62)
	_cam.global_position = at[2]
	_cam.look_at(at[3])
	var man := mission.rebels[0]
	for k in 2:      # (what one hears from behind the wall)
		if not await man.wait(0.9):
			return
		AudioCues.play("grab_grunt", 0.6)
		AudioCues.play("knockdown", 0.5)
	if not await man.wait(1.0):
		return
	man.put(Vector3(16.3, 0, D36Plan.GATE_Z - 1.5), PI)
	man.rig.play("pal/tall")
	open_door()
	if not await man.wait(1.0):
		return
	say(s_("clear"))
	man.rig.play("d36/signal")
	if not await man.wait(1.9):
		return
	_film(false)
	company.place_mates()
	man.go([Vector3(12, 0, 54), (s_("rebels_in") as Array)[0][0]], D36Man.c_("sneak"), "pal/creep", 1.6)
	_show_ring(D36Plan.INSIDE)
	if await _until(func() -> bool: return not walk.busy and D36Runner.flat(walk.at, D36Plan.INSIDE) < 2.2):
		_show_ring(Vector3.INF)


func _climb_over(m: D36Man, i: int, over: Array) -> void:
	var r := Rect2(-D36Plan.GATE_HALF, D36Plan.GATE_Z - 0.6, D36Plan.GATE_HALF * 2, 1.2)
	var high := D36Plan.GATE_HIGH + 1.6
	if not await m.wait(0.5 + 0.55 * i) or not await m.climb([-6.0, 6.0, -2.2, 2.2][i], r, high):
		return
	if not await m.wait(0.35 if i else 0.9) or not await m.over(r, high) or not await m.jump(Vector3(m.position.x, 0, D36Plan.GATE_Z - 5.0)):
		return
	var e: Array = (s_("rebels_in") as Array)[i]
	if i:
		m.put(e[0], deg_to_rad(e[1]))
		m.rig.play("pal/low")
	over[0] += 1


# --- inside ---------------------------------------------------------------------------------------------------------------------------------------

func inside(from_checkpoint: bool) -> void:
	open_door(true)
	watch.wake(false)
	if from_checkpoint or company == null:
		_put(D36Plan.INSIDE, 0.0)
		_rebels("rebels_in")

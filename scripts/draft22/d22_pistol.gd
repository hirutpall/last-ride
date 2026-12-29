class_name D22Pistol
extends Node3D
## Draft 22, step 5: the silenced pistol. He gets it with his first take down (D22Take.press; [d22_pistol]
## in_library = true: it lies in the library as before, D22Plan.GOALS 0). AIM (right mouse
## button, or the button on the screen): in a third of a second the camera is at his shoulder and
## goes to the guard or lamp nearest to the middle; then he aims himself. SHOOT (left mouse button,
## F, button): the head once or the body twice. Without AIM he shoots blind, mostly past them. Ammunition
## lies in every house and falls from guards. Its parts: D22Lesson (the slow lesson), D22Lights (lamps and
## switches), D22Shield (a guard held before him); D22Shootout uses it. Numbers: [d22_pistol].

signal shot(what: String, guard: D22Sentry)  # "head", "body", "lamp", "miss"
signal taken

var watch: D22Watch
var walk: D22Walk
var has := false
var loaded := 0
var spare := 0
var free := false       # the lesson: shots cost nothing
var aiming := false
var blend := 0.0        # 0 .. 1: the camera at his shoulder
var _flashes: Array[D22Flash] = []
var _flash_lamp: OmniLight3D
var flash := 0.0        # just shot: he can be seen
var target := {}         # what a shot would hit now: {kind, guard, lamp, at}
var lights: D22Lights
var shield: D22Shield
var recoil: D22Recoil
var rush: D22Rush        # the gun taunt
var disarm: D22Disarm
var env: D22Env            # environmental finishers (null = none)
var pace := 1.0           # D22Env: drops and dust so fast while the world is slowed
var lesson: D22Lesson
var bullet: D28Bullet      # Draft 28: the picture flies with it (null = off)
var lesson_due := false  # he has his first gun: the lesson as soon as it is quiet and he sees a guard
var _lesson_look := 0.0
var lying: Array = []    # ammunition: {node, at, n, box, seen}

var _gun: Node3D
var _lies: Node3D        # in the library
var _aim: TouchButton
var _shoot: TouchButton
var _shoot_text: Label
var _sight: Control
var _held_mouse := false
var _caught := false     # the mouse belongs to the game
var _snap := {}          # AIM has just been pressed: goes to {guard} or {lamp}
var _snap_t := 0.0
var _wait := 0.0
var _kick := 0.0
var _hit_mark := 0.0
var _hurt := {}          # guard -> seconds until he fights back
var _home := Vector3.INF # at a corner: where he stood in cover
var _home_side := 1.0
var _blind := 0.0        # seconds he still holds the pistol out
var _speed := 0.0
var _look := 0.0
var _traces: Array[MeshInstance3D] = []
var _trails: Array[D22Trail] = []
var ahead: D22Sentry     # walking, running: whom SHOOT hits now (_mind_ahead)
var _throws := false
var _ahead_t := 0.0
var _last_area := ""
var thrown := false      # the empty gun has been thrown, his hand is empty (throw_gun)
var pick_k := 0.0        # 0 .. 1: the camera is before him while he reloads (D22Walk._process)
var mag: D22Mag          # the bullets at the bottom of the screen, the reload icon beside the gun (null = off)
var picking := false      # he has just picked up a gun and reloads it (show_reload)
var fetch := {}          # the ammunition he goes to (an entry of `lying`), tapped
var _fetch_way: Array = []
var _fetch_at := Vector3.ZERO
var _fetch_t := 0.0
var lock: D22Sentry      # the picture follows him
const HEAD_UP := 0.42    # from chest() to head()
var lock_head := false
var _off := Vector2.ZERO # the dot on him: metres to the right, up from his chest
var _pull := Vector2.ZERO # dragged while it holds the head
var _near: D22Sentry     # the dot has just come to him
var _near_t := 0.0
var _gone := 0.0         # seconds he has been out of sight
var _not: D22Sentry      # let go of on purpose: not him again until the dot has left him
var face: D41Face          # Draft 41: he turns to whom he shoots (null = off)
var _point: Variant = null # a tapped lamp he points at
var _soon := -1.0        # out of cover first, then he shoots
var _tap := {}
var _tapped := 0

static var _mesh: Mesh
static var _box_mesh: Mesh


static func _f(key: String) -> float:
	return float(Config.value("d22_pistol", key))


static func _t(key: String) -> String:
	return str(Config.value("d22_pistol", key))


static func allowed() -> bool:
	return Config.has_value("d22_pistol", "enabled") and bool(Config.value("d22_pistol", "enabled"))


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	walk.gun = self
	_aim = walk._button(_t("text_aim"), 140.0, Color(0.32, 0.36, 0.46), Vector2(-600, -300), func() -> void: aim(not aiming))
	_shoot = walk._button(_t("text_shoot"), 150.0, Color(0.62, 0.2, 0.14), Vector2(-610, -470), shoot)
	_shoot_text = _shoot.find_children("*", "Label", true, false)[0]
	_aim.visible = false
	_shoot.visible = false
	_sight = Control.new()
	_sight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sight.draw.connect(_draw_sight)
	walk.ui.add_child(_sight)
	walk.ui.move_child(_sight, 0)
	if D22Lights.allowed():
		lights = D22Lights.new()
		add_child(lights)
		lights.begin(self)
	if D22Shield.allowed():
		shield = D22Shield.new()
		add_child(shield)
		shield.begin(self)
	if D22Mag.allowed():
		mag = D22Mag.new()
		mag.begin(self)
	recoil = D22Recoil.of(walk.rig)
	if D41Face.on():
		face = D41Face.new(self)
	if D28Bullet.allowed():
		bullet = D28Bullet.new()
		watch.add_child(bullet)
		bullet.begin(self)
	if D22Rush.allowed():
		rush = D22Rush.new()
		add_child(rush)
		rush.begin(self)
	if D22Disarm.allowed() and rush:
		disarm = D22Disarm.new()
		add_child(disarm)
		disarm.begin(self)
	if D22Env.allowed() and rush:
		env = D22Env.new()
		add_child(env)
		env.begin(self)
	if D22Flash.allowed():
		for i in 5:
			_flashes.append(D22Flash.new())
			add_child(_flashes[i])
		if D22Flash._f("light") > 0.0:
			_flash_lamp = OmniLight3D.new()
			_flash_lamp.light_color = Config.value("d22_flash", "colour")
			_flash_lamp.omni_range = D22Flash._f("light_far")
			_flash_lamp.shadow_enabled = false
			_flash_lamp.visible = false
			add_child(_flash_lamp)
	for i in 6:
		if D22Trail.allowed():
			_trails.append(D22Trail.new())
			add_child(_trails[i])
		else:
			_traces.append(_trace())
	_lay_pistol()
	_lay_boxes()


# --- what lies about -----------------------------------------------------------------------------------------------

## The pistol with its long silencer, pointing to -z.
static func mesh() -> Mesh:
	if _mesh == null:
		var s := D18Shapes.new()
		s.box("steel", Vector3(0.03, 0.036, 0.2), Vector3(0, 0.045, -0.07))
		s.box("dark", Vector3(0.026, 0.02, 0.17), Vector3(0, 0.02, -0.065))
		s.box("dark", Vector3(0.028, 0.12, 0.045), Vector3(0, -0.035, 0.012), Basis(Vector3.RIGHT, 0.2))
		s.cyl("dark", 0.019, 0.17, Vector3(0, 0.045, -0.25), "z", 12)
		s.cyl("steel", 0.0205, 0.012, Vector3(0, 0.045, -0.175), "z", 12)
		s.box("steel", Vector3(0.008, 0.014, 0.01), Vector3(0, 0.068, 0.015))
		_mesh = s.mesh({"steel": D18Shapes.material(Color(0.32, 0.33, 0.37), 0.25, 0.6, 0.12), "dark": D18Shapes.material(Color(0.045, 0.045, 0.05), 0.45, 0.3)})
	return _mesh


static func box_mesh() -> Mesh:
	if _box_mesh == null:
		var s := D18Shapes.new()
		s.box("tin", Vector3(0.2, 0.1, 0.13), Vector3(0, 0.05, 0))
		s.box("band", Vector3(0.205, 0.03, 0.135), Vector3(0, 0.055, 0))
		for i in 4:
			s.cyl("brass", 0.012, 0.05, Vector3(-0.06 + i * 0.04, 0.12, 0.0), "y", 6)
		_box_mesh = s.mesh({"tin": D18Shapes.material(Color(0.2, 0.24, 0.17), 0.6), "band": D18Shapes.material(Color(1.0, 0.78, 0.2), 0.5, 0.0, 1.2), "brass": D18Shapes.material(Color(1.0, 0.72, 0.25), 0.3, 0.5, 0.8)})
	return _box_mesh


static func _ring(r: float, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := TorusMesh.new()
	q.inner_radius = r
	q.outer_radius = r + 0.04
	q.rings = 28
	q.ring_segments = 4
	m.mesh = q
	m.material_override = D18Shapes.material(c, 0.5, 0.0, 3.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## On a small box, slowly turning, with a ring round it.
func _lay_pistol() -> void:
	_lies = Node3D.new()
	_lies.position = D22Guide.place(0)
	var m := MeshInstance3D.new()
	m.name = "Turns"
	m.mesh = mesh()
	m.position.y = 1.05
	m.scale = Vector3.ONE * 2.2
	_lies.add_child(m)
	_lies.add_child(_ring(0.62, Color(1.0, 0.8, 0.25)))
	_lies.visible = in_library()
	add_child(_lies)


static func in_library() -> bool:
	return bool(Config.value("d22_pistol", "in_library"))


## The same places every time; two in the houses with the most guards.
func _lay_boxes() -> void:
	if watch.palace.town:  # (D24Watch lays its own)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_f("seed"))
	var r := watch.palace.routes
	var per: Array = Config.value("d22_pistol", "boxes")
	for i in per.size():
		var h := D22Plan.rect(i).grow(-1.0)
		var last := Vector3.INF
		for k in int(per[i]):
			for tries in 60:
				var l := rng.randi_range(0, int(D22Plan.HOUSES[i][5]) - 1)
				var c := r.cell(l, Vector3(rng.randf_range(h.position.x, h.end.x), 0, rng.randf_range(h.position.y, h.end.y)), 3)
				if c.x == 9999 or watch._tiny(l, c):
					continue
				var p := r.place(l, c)
				if last == Vector3.INF or last.distance_to(p) > 9.0:
					last = p
					lay_ammo(p, int(_f("box_bullets")), true)
					break


func lay_ammo(p: Vector3, n: int, box: bool) -> void:
	var node := Node3D.new()
	node.position = p
	var m := MeshInstance3D.new()
	m.mesh = box_mesh()
	m.scale = Vector3.ONE * (1.5 if box else 0.9)
	m.rotation.y = p.x * 3.0
	node.add_child(m)
	var ring := _ring(0.3 if box else 0.2, Color(1.0, 0.8, 0.25))
	ring.position.y = 0.02
	node.add_child(ring)
	if not box and _f("drop_glow") > 0.0:
		node.add_child(_glow())
	add_child(node)
	lying.append({"node": node, "at": p, "n": n, "seen": false})


## What a guard who is down had with him.
func leave_ammo(g: D22Sentry) -> void:
	if bool(Config.value("d22_disarm", "dead_drop")) and not free and not g is D22SniperMan:  # the dead let their gun fall (who had none: bullets, below)
		if not g.armed and g.weapon == "gun":  # (it is taken or lies there already)
			return
	if bool(Config.value("d22_disarm", "dead_drop")) and not free and not g is D22SniperMan and g.armed:
		var gun := g.rig.find_child("Pistol", true, false) as Node3D if g.rig else null
		var from := watch.to_local(gun.global_position) if gun else g.position + Vector3.UP * 0.5
		g.arm(false)
		_drop_gun(from, _beside(g, g.position, g.ahead().cross(Vector3.UP) * 0.75), randi_range(int(D22Disarm._f("drop_min")), int(D22Disarm._f("drop_max"))), g)
		return
	if not free and randf() < _f("drop_chance"):
		var at := g.position
		for s: float in [0.55, -0.55]:  # beside him, where one can get to
			var p := g.position + g.ahead().cross(Vector3.UP) * s
			if watch.clear_line(g.level, g.position, p):
				at = p
				break
		lay_ammo(at, randi_range(int(_f("drop_min")), int(_f("drop_max"))), false)


static func _glow() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 1.5)
	q.center_offset = Vector3(0, 0.75, 0)
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/d22_ammo_glow.gdshader")
	s.set_shader_parameter("strength", _f("drop_glow"))
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 1.0
	return m


## The taunt: what this man had flies to Player 1 (the bullets are counted at the end: gain).
func ammo_to_him(g: D22Sentry) -> void:
	if not has:
		return
	await get_tree().create_timer(0.55).timeout
	if not is_instance_valid(g):
		return
	var m := MeshInstance3D.new()
	m.mesh = box_mesh()
	m.add_child(_glow())
	add_child(m)
	var from := g.position + Vector3.UP * 0.1
	m.position = from
	var tw := m.create_tween()
	tw.tween_method(func(k: float) -> void:
		m.position = from.lerp(walk.at + Vector3.UP * 1.0, k * k) + Vector3.UP * sin(k * PI) * 0.7
		m.scale = Vector3.ONE * (1.0 - 0.5 * k)
		m.rotation.y = k * 7.0, 0.0, 1.0, 0.5)
	tw.tween_callback(func() -> void:
		AudioCues.play("stick_take", 1.7)
		m.queue_free())


## So many bullets more he can carry, in the gun and besides.
func room() -> int:
	return maxi(int(_f("magazine")) + int(_f("spare_most")) - loaded - spare, 0)


## Fills him up: first the spare ones, what is too much for them goes into the gun. Returns how many he took.
func _put(n: int) -> int:
	var more := mini(n, room())
	spare += more
	var over_ := maxi(spare - int(_f("spare_most")), 0)
	spare -= over_
	loaded += over_
	return more


func gain(n: int) -> void:
	if free or n <= 0:
		return
	var more := _put(n)
	AudioCues.play("stick_take", 1.5)
	_say(_got(more) if more > 0 else _t("hint_full"))


## Bullets can be picked up without a gun too: they wait in his pocket until he has one (gets, take).
func _got(n: int) -> String:
	return str(Config.value("d22_disarm", "hint_pocket")) % [n, loaded + spare] if bare() else _t("hint_ammo") % n


# --- ammunition tapped on the screen: he goes there --------------------------------------------------------------------------------------

func _ammo_under(p: Vector2) -> Dictionary:
	var best := {}
	var least := _f("tap_ammo_px")
	if not bool(Config.value("d22_pistol", "tap_ammo")):
		return best
	for e: Dictionary in lying:
		var q: Vector3 = e["at"] + Vector3.UP * 0.15
		if not (e["node"] as Node3D).visible or absf(q.y - walk.at.y) > 1.6 or q.distance_to(walk.at) > _f("tap_ammo_far") or walk.cam.is_position_behind(q):
			continue
		var d := minf(walk.cam.unproject_position(q).distance_to(p), walk.cam.unproject_position(q + Vector3.UP * 0.45).distance_to(p))
		if d < least and watch.ray(walk.cam.position, q).is_empty():
			least = d
			best = e
	return best


func go_for(e: Dictionary) -> void:
	if walk.busy and not aiming or rush and rush.on or lesson and lesson.quiet:
		return
	if room() <= 0 and not (bare() and e.has("gun")):
		_say(_t("hint_full"))
		return
	if aiming:
		if shield and shield.guard:
			return
		await lowered()
	if watch.shootout and env and env.fetches(e):  # in a fight: a burst, and behind cover
		env.fetch(e)
		return
	var way := watch.way(walk.level(), walk.at, walk.level(), e["at"])
	if way.is_empty() and walk.at.distance_to(e["at"]) > 1.5:
		AudioCues.play("choice_tick", 0.5)
		return
	walk.cover.leave()
	_fetch_way = way.map(func(p: Array) -> Vector3: return p[1])
	_fetch_way.append(e["at"])
	_fetch_at = walk.at
	_fetch_t = 0.0
	fetch = e
	AudioCues.play("choice_tick", 1.6)


## D22Walk._wish: the way he goes by himself; any push of the stick ends it.
func fetch_wish() -> Vector3:
	if not lying.has(fetch):
		fetch = {}
		return Vector3.ZERO
	_fetch_t += get_physics_process_delta_time()
	if _fetch_t > 0.8:  # he does not get on
		if walk.at.distance_to(_fetch_at) < 0.2:
			fetch = {}
			return Vector3.ZERO
		_fetch_t = 0.0
		_fetch_at = walk.at
	while _fetch_way.size() > 1 and Vector2(_fetch_way[0].x - walk.at.x, _fetch_way[0].z - walk.at.z).length() < 0.45:
		_fetch_way.pop_front()
	var d: Vector3 = _fetch_way[0] - walk.at
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else Vector3.ZERO


## These bullets are his now, as many as he can carry.
func collect(e: Dictionary) -> void:
	if not lying.has(e):
		return
	var more := _put(int(e["n"]))
	e["n"] = int(e["n"]) - more
	AudioCues.play("stick_take", 1.5)
	_say(_got(more))
	if e["n"] > 0:  # (he is full: the rest stays)
		if fetch == e:
			fetch = {}
		return
	(e["node"] as Node3D).queue_free()
	lying.erase(e)
	if loaded == 0 and not bare() and not (env and env.on):
		reload()


func _mind_ammo(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.15
	for i in range(lying.size() - 1, -1, -1):
		var e: Dictionary = lying[i]
		var d: float = (e["at"] as Vector3).distance_to(walk.at)
		(e["node"] as Node3D).visible = d < 32.0
		if d < 12.0 and not e["seen"] and watch.ray(walk.at + Vector3.UP * 1.4, e["at"] + Vector3.UP * 0.2).is_empty():
			e["seen"] = true
		if env and is_same(env.scooping, e):
			continue
		if e.has("gun"):
			if bare() and (has or e["n"] > 0) and d < 1.1 and not walk.busy and watch.arena == null:
				_take_gun(e)
				return
			if e["n"] == 0:
				continue
		if d < 1.1 and room() > 0 and not free:
			collect(e)


func _say(s: String) -> void:
	if watch.sniper:
		watch.sniper.say(s)
	else:
		walk.hint.text = s


## No gun in his hand: none yet, or thrown.
func bare() -> bool:
	return not has or thrown


## A gun of an enemy is his now, with `n` bullets: whatever it was, it is the silenced pistol (D22Disarm, _take_gun).
func gets(n: int) -> void:
	if not has:
		_first_gun()
		lesson_due = D22Lesson.allowed()
		if in_library():
			if watch.story:  # (he need not look for the one in the library; bullets lie there)
				watch.story.guide.reach(0)
			lay_ammo(_lies.position, int(_f("spare_first")), true)
	thrown = false
	fetch = {}
	D22Hands.pose(walk.rig, 1, "grip")
	_put(n)
	var more := mini(int(_f("magazine")) - loaded, spare)
	loaded += more
	spare -= more


## He falls dead without a shot.
func falls(g: D22Sentry) -> void:
	_blood(head(g))
	kill(g, false)


func take(teach := true) -> void:
	if has:
		return
	_first_gun()
	loaded = int(_f("magazine"))
	spare = mini(spare + int(_f("spare_first")), int(_f("spare_most")))  # (with what he had in his pocket)
	AudioCues.play("fin_joint_crack", 1.5)
	if not teach:  # (tests, the showcase)
		flip()
	else:
		await show_reload("player", _gun, D22Reload._f("player"))
		if not has or walk.scoped or watch.arena:
			return
	lesson_due = teach and D22Lesson.allowed()
	if lesson_due and in_library():
		_teach()
	else:
		_say(_t("hint_got") if teach else _t("hint_taken"))


func _teach() -> void:
	lesson_due = false
	lesson = D22Lesson.new()
	add_child(lesson)
	lesson.begin(self)


## The first gun came from a guard: the lesson waits until nobody is after him and he sees one who knows nothing.
func _mind_lesson(real: float) -> void:
	_lesson_look -= real
	if _lesson_look > 0.0:
		return
	_lesson_look = 0.4
	if thrown or lesson or picking or walk.busy or walk.scoped or walk.flying or not walk.body.is_on_floor() or not walk.ui.visible or watch.shootout or watch.arena or loaded == 0 or watch.sniper and (watch.sniper._down or watch.sniper.carrying) or watch.first and watch.first.now != "":
		return
	if D22Lesson.find_guards(self):
		_teach()


func _first_gun() -> void:
	has = true
	_lies.visible = false
	D20Capture._give_pistol(walk.rig)
	_gun = walk.rig.find_child("Pistol", true, false)
	D22Hands.give(walk.rig)
	(_gun as MeshInstance3D).mesh = mesh()
	D22Reload.of(walk.rig).hold_with_both(_gun)
	_gun.visible = false
	watch.palace.shape_light(_gun.get_parent())
	_aim.visible = true
	_shoot.visible = true
	taken.emit()


## He has picked up a gun: he stands and reloads it at his own speed, everything else is in slow motion
## ([d22_reload] pick_*). Also for the rifle (D22Sniper._pick).
func show_reload(kind: String, gun: MeshInstance3D, seconds: float) -> void:
	if not D22Reload.allowed():
		return
	var slow := clampf(D22Reload._f("pick_slow"), 0.05, 1.0)
	var re := D22Reload.of(walk.rig)
	picking = true
	walk.busy = true
	walk.running = false
	walk.fast = false
	walk._speed = 0.0
	walk.body.velocity = Vector3.ZERO
	fetch = {}
	if not walk.cover.on:
		walk.rig.play("idle")
	re.start(kind, gun, seconds, true)
	D17GameSpeed.slow("d22_pick", slow)
	AudioCues.play("fight_slowmo_in")
	var yaw := walk.yaw
	var pitch := walk.pitch
	var to := _pick_view()
	var t := 0.0
	while re.on and is_instance_valid(gun) and not _pick_off():
		walk.rig.anim.speed_scale = 1.0 / maxf(Engine.time_scale, 0.05)
		walk._untouched = 0.0
		if to != INF:
			t += get_process_delta_time() / maxf(Engine.time_scale, 0.05)
			var k := smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(seconds - 0.4, seconds, t))
			walk.yaw = lerp_angle(yaw, to, k)
			walk.pitch = lerpf(pitch, -0.12, k)
			pick_k = k
			walk.far_view = lerpf(D22Walk._c("back"), D22Reload._f("pick_near"), k)
		await get_tree().process_frame
	D17GameSpeed.clear("d22_pick")
	walk.far_view = 0.0
	pick_k = 0.0
	picking = false
	walk.rig.anim.speed_scale = 1.0
	if to != INF:
		walk.yaw = yaw
		walk.pitch = pitch
	if _pick_off():
		re.stop()
		return
	AudioCues.play("fight_slowmo_out")
	walk._after()


func _pick_off() -> bool:
	return watch.arena != null or walk.scoped or watch.sniper and watch.sniper._down


## From where one sees it: before him at the side of his left hand, else at the other side (INF: no room, it stays).
func _pick_view() -> float:
	var turn := deg_to_rad(D22Reload._f("pick_camera"))
	if turn == 0.0:
		return INF
	for s: float in [-1.0, 1.0]:
		var a := walk.rig.rotation.y + turn * s
		var from := walk.at + Vector3.UP * 1.3
		if watch.ray(from, from + Vector3.BACK.rotated(Vector3.UP, a) * (D22Reload._f("pick_near") + 0.3)).is_empty():
			return a
	return INF


# --- aiming -----------------------------------------------------------------------------------------------------------

func can_aim() -> bool:
	return has and not thrown and not walk.busy and not walk.scoped and not walk.flying and walk.ui.visible and watch.arena == null and (walk.body.is_on_floor() or walk.cover.on) and not (watch.sniper and watch.sniper.carrying)


func aim(yes: bool) -> void:
	if yes == aiming:
		return
	if not yes:
		if shield and shield.guard:
			return
		_stop()
		if _home != Vector3.INF:
			_back_in()
		return
	if not can_aim() and not (shield and shield.guard):
		return
	if watch.katana:
		watch.katana.make_way()      # (the gun: the katana goes to his hip)
	aiming = true
	walk.running = false
	walk.fast = false
	walk._speed = 0.0
	_speed = 0.0
	_gun.visible = true
	walk.rig.anim.speed_scale = 1.0
	AudioCues.play("fin_joint_crack", 1.9)
	_pick_snap()
	if walk.cover.on:
		_pop_out()


func _stop() -> void:
	aiming = false
	_snap = {}
	target = {}
	walk.facing = Vector3.FORWARD.rotated(Vector3.UP, walk.yaw)
	if not _held_mouse or watch.shootout == null:
		_free_mouse()


## Down with it, at once (a fight, a fall, the rifle).
func drop_all() -> void:
	_held_mouse = false
	if shield and shield.guard:
		shield.let_go()
	if aiming:
		_stop()
	_home = Vector3.INF


## D22Cover: the button was pressed while he aims.
func lowered() -> void:
	_held_mouse = false
	aim(false)
	while walk.busy:
		await get_tree().physics_frame


## Out of a tall cover he steps round its end; behind a low one he stands up.
func _pop_out() -> void:
	var c := walk.cover
	if not c.tall:
		return
	var r := c.right() * c._along
	var end := Vector3.INF
	for s: float in [1.0, -1.0]:
		for i in range(1, int(_f("corner") / 0.2) + 1):
			var p := walk.at + r * s * i * 0.2
			if not walk._fits(p + c.normal * 0.03) or walk._floor(p, 0.4, 0.4) == -INF:
				break
			if c._wall(p).is_empty():
				var q := p + r * s * (_corner_step())
				if walk._fits(q + c.normal * 0.03) and walk._floor(q, 0.4, 0.4) > -INF and (end == Vector3.INF or q.distance_to(walk.at) < end.distance_to(walk.at)):
					end = q
					_home_side = s
				break
	if end == Vector3.INF:  # no end near: away from the wall
		c.leave()
		return
	_home = walk.at if end.distance_to(walk.at) < 0.9 else end - r * _home_side * 0.75
	walk.busy = true
	await walk._glide(end, clampf(end.distance_to(walk.at) / 4.0, 0.1, 0.4), 0.0)
	walk.busy = false


## How far past the edge his feet go; the rest he leans.
func _corner_step() -> float:
	return D22Cover._m("corner_step") if walk.posture and D22Cover.more() else 0.28


func _back_in() -> void:
	var to := _home
	_home = Vector3.INF
	if not walk.cover.on or walk.busy:
		return
	walk.busy = true
	walk.rig.play(walk.cover._clip(true))
	walk.cover._turn(0.12)
	await walk._glide(to, D22Cover._m("back_seconds") if D22Cover.more() else 0.16, 0.0)
	walk.busy = false


## The guard nearest to the middle of the picture, else the nearest lamp.
func _pick_snap() -> void:
	_snap = {}
	if shield and shield.guard:
		return
	var a := walk.cam.position
	var d := -walk.cam.basis.z
	var most := cos(deg_to_rad(_f("snap_degrees")))
	var best := -INF
	for g in watch.guards:
		if not g.alive() or not g.shown or g.held or g.rig == null:
			continue
		var p := chest(g)
		var c := (p - a).normalized().dot(d)
		if c > most and c > best and p.distance_to(a) < _f("range") and watch.ray(a, p).is_empty():
			best = c
			_snap = {"guard": g}
	if best > -INF:  # a lamp only if it is clearly nearer to the middle
		best = cos(acos(minf(best, 1.0)) * 0.5)
	if lights:
		for i in watch.palace.lamps.size():
			var l: Dictionary = watch.palace.lamps[i]
			var p: Vector3 = l["at"]
			var c := (p - a).normalized().dot(d)
			if l["on"] and c > most and c > best and p.distance_to(a) < _f("range") * 0.6 and D22Lights.free_line(watch, a, p):
				best = c
				_snap = {"lamp": i}
	_snap_t = _f("snap_seconds")


static func head(g: D22Sentry) -> Vector3:
	var s := g.rig.skeleton
	return g.watch.to_local(s.global_transform * s.get_bone_global_pose(s.find_bone(D19Moves.B + "Head")).origin) + Vector3.UP * 0.07


static func chest(g: D22Sentry) -> Vector3:
	if g.lying():
		return g.watch.to_local((g.rig.joints["chest"] as Node3D).global_position)
	return head(g) - Vector3.UP * 0.42


func _turn_to(p: Vector3, k: float) -> void:
	var d := p - walk.cam.position
	walk.yaw = lerp_angle(walk.yaw, atan2(-d.x, -d.z), k)
	walk.pitch = lerpf(walk.pitch, clampf(atan2(d.y, Vector2(d.x, d.z).length()), deg_to_rad(-60.0), deg_to_rad(50.0)), k)
	walk._untouched = 0.0


# --- for D22Walk: the camera and his feet -------------------------------------------------------------------------------------

func up() -> float:
	return _f("camera_up")


func back() -> float:
	return _f("shield_back") if shield and shield.guard else _f("camera_back")


func side() -> float:
	var s := _f("camera_side")
	if walk.cover.on and _home != Vector3.INF:
		var out := walk.cover.right() * walk.cover._along * _home_side
		return s * signf(out.dot(Vector3.RIGHT.rotated(Vector3.UP, walk.yaw)) + 0.001)
	return s


func fov() -> float:
	return _f("shield_fov") if shield and shield.guard else _f("fov")


## Draft 28: a gun is in his hand now.
func carries() -> bool:
	return _gun != null and is_instance_valid(_gun) and (_gun as Node3D).visible


## How far turning is slowed down while he aims.
func calm() -> float:
	return lerpf(1.0, _f("drag"), blend)


func step(delta: float, wish: Vector3) -> void:
	walk.running = false
	walk.fast = false
	walk.rig.rotation.y = lerp_angle(walk.rig.rotation.y, walk.yaw, 1.0 - exp(-30.0 * delta / maxf(Engine.time_scale, 0.05)))
	walk.facing = Vector3.FORWARD.rotated(Vector3.UP, walk.yaw)
	var held: bool = shield != null and shield.guard != null
	if walk.posture and not held and D22Cover.more():
		_lean_out()
	if walk.cover.on and not held:
		walk.body.velocity = Vector3.ZERO
		walk.rig.position = walk.at
		_speed = 0.0
		_play(D22Moves.aim_clip(walk.pitch, true), 1.0)
		return
	_speed = move_toward(_speed, _f("shield_walk" if held else "walk") * wish.length(), delta * 9.0)
	var go := wish.normalized() * _speed
	if go != Vector3.ZERO:
		go = walk._mind_the_edge(go)
	var aside := walk.dodge.push(delta) if walk.dodge else Vector3.ZERO
	go += aside
	walk.body.velocity = go + Vector3.DOWN * 1.5
	var was := walk.at
	walk.body.move_and_slide()
	if walk.at.y < was.y - 0.5 or not walk.body.is_on_floor() and walk._floor(walk.at, 0.4, 0.6) == -INF:
		walk.at = was
	walk.rig.position = walk.at
	var moving := Vector2(walk.at.x - was.x, walk.at.z - was.z).length() > 0.2 * delta
	walk._speed = _speed if moving else 0.0
	if moving:
		walk._noise -= was.distance_to(walk.at)
		if walk._noise <= 0.0:
			walk._noise = 0.75
			D22Walk.step_sound(0.95)
	if held:
		_play("pal/shield_go" if moving else "pal/shield", _speed / 0.8 if moving else 1.0)
	elif moving:
		var forward := 1.0 if go.dot(walk.facing) > -0.1 else -1.0
		_play("pal/aim_go", forward * _speed / float(D22Moves.PACE["aim_go"]))
	else:
		_play(D22Moves.aim_clip(walk.pitch, true), 1.0)


var _edge := 0.0      # which way it is free, looked for a few times a second
var _edge_t := 0

## Draft 28: he aims beside the edge of a wall: head and chest lean out past it.
func _lean_out() -> void:
	var left := Vector3.UP.cross(walk.facing).normalized()
	if walk.cover.on:
		if _home != Vector3.INF:
			walk.posture.lean_out(signf((walk.cover.right() * walk.cover._along * _home_side).dot(left)))
		return
	_edge_t += 1
	if _edge_t % 5 == 0:
		_edge = 0.0
		var d := walk.facing
		var shut := [false, false, false]
		for i in 3:
			var from := walk.at + Vector3.UP * 1.35 + left * (i - 1) * 0.42
			shut[i] = not walk._ray(from, from + d * 1.5).is_empty()
		if shut[1] or shut[0] != shut[2]:
			if shut[0] and not shut[2]:
				_edge = 1.0
			elif shut[2] and not shut[0]:
				_edge = -1.0
	if _edge != 0.0 and _speed < 0.8:
		walk.posture.lean_out(_edge)


func _play(clip: String, speed: float) -> void:
	if walk.rig.current() != clip:
		walk.rig.play(clip)
	walk.rig.anim.speed_scale = speed


# --- every frame -----------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_wait = maxf(_wait - real, 0.0)
	flash = maxf(flash - delta, 0.0)
	if _flash_lamp and _flash_lamp.visible:
		_flash_lamp.light_energy -= delta * D22Flash._f("light") / maxf(D22Flash._f("seconds") * 1.4, 0.01)
		_flash_lamp.visible = _flash_lamp.light_energy > 0.02
	_hit_mark = maxf(_hit_mark - real, 0.0)
	_kick = move_toward(_kick, 0.0, real * 0.25)
	recoil.step(real)
	_mind_ammo(delta)
	if not has:
		_lies.get_node("Turns").rotation.y += real * 1.2
		if in_library() and walk.at.distance_to(_lies.position) < 1.3 and not walk.busy and watch.arena == null:
			take()
		return
	if lesson_due:
		_mind_lesson(real)
	blend = move_toward(blend, 1.0 if aiming else 0.0, real / _f("seconds"))
	if aiming and (walk.scoped or watch.arena):
		drop_all()
	_mind_lock(real)
	_mind_ahead(real)
	if face:
		face.step(real)
	if _soon > 0.0:
		_soon -= real
		if aiming and blend >= 1.0 and not walk.busy:
			_soon = -1.0
			shoot()
			_later_back()
	if aiming and _snap_t > 0.0 and not _snap.is_empty():
		_snap_t -= real
		var g: D22Sentry = _snap.get("guard")
		if g and g.alive() and g.rig:
			_turn_to(chest(g), 1.0 - exp(-14.0 * real))
		elif _snap.has("lamp"):
			_turn_to(watch.palace.lamps[_snap["lamp"]]["at"], 1.0 - exp(-14.0 * real))
	target = _free_of_walls(_in_line(walk.cam.position, -walk.cam.basis.z, _f("help"))) if aiming and blend > 0.6 or lock else {}
	if _blind > 0.0:
		_blind -= delta
	else:
		_point = null
	var re := D22Reload.of(walk.rig)
	if re.on and re.kind == "player" and (walk.scoped or not walk.visible or walk.busy and not aiming and not walk.cover.on) and not picking:
		re.stop()
	var sword := watch.katana != null and watch.katana.takes_over()     # Draft 28: no gun in his hand while he wears the katana
	if sword and re.on and re.kind == "player":
		re.stop()
	if watch.katana:
		_shoot.visible = has and not sword
	_gun.visible = not sword and not thrown and (re.on and re.kind == "player" or _throws or aiming or rush != null and rush.solo or _blind > 0.0 or watch.shootout != null and walk.visible)
	re.fire = _blind > 0.0
	if aiming:
		re.aim_at = watch.to_global(target["at"] if target.has("at") else walk.cam.position - walk.cam.basis.z * 30.0)
	elif _blind <= 0.0:
		re.aim_at = Vector3.INF
	for g: D22Sentry in _hurt.keys():
		_hurt[g] -= delta
		if not g.alive() or g.held:
			_hurt.erase(g)
		elif _hurt[g] <= 0.0 and (lesson and lesson.quiet or rush and rush.dashing):
			_hurt[g] = 1.0
		elif _hurt[g] <= 0.0 and watch.shootout == null:
			_hurt.erase(g)
			g.arm(true)
			if not watch.blind and g.position.distance_to(walk.at) < 45.0:
				g.stun = 0.0
				g.mode = D22Sentry.Mode.SEEN
				watch.spotted(g)
				return
	_aim.modulate.a = 1.0 if aiming or can_aim() else 0.3
	var calls := rush != null and rush.phase == "call"
	_shoot.modulate.a = 1.0 if aiming or can_aim() or calls else 0.35
	_shoot_text.text = str(Config.value("d22_rush", "text_counter")) if calls else (str(Config.value("d22_disarm", {"disarm": "text", "fist": "text_hit"}[watch.take.how])) if watch.take.how in ["disarm", "fist"] else str(Config.value("d22_throw", "text_none"))) if thrown else (str(Config.value("d22_throw", "text")) if _can_throw() else _t("text_shoot")) + ("" if mag else "\n%d / %d" % [loaded, spare])
	if mag:
		mag.mind(real)
	_mind_mouse()
	_sight.queue_redraw()


# --- shooting ------------------------------------------------------------------------------------------------------------------------

## The first thing on the line that a bullet would hit: {kind, guard, lamp, at}. `help`: how far beside it still counts.
func _in_line(a: Vector3, d: Vector3, help: float) -> Dictionary:
	var most := _f("range")
	var h := watch.ray(a, a + d * most)
	var far: float = most if h.is_empty() else a.distance_to(h["position"])
	var out := {}
	for g in watch.guards:
		if not g.alive() or not g.shown or g.held or g.rig == null:
			continue
		var on := (g.position + Vector3.UP - a).dot(d)
		if on < 0.4 or on > far + 1.0:
			continue
		var top := head(g)
		var t := (top - a).dot(d)
		var more := help * (0.4 + on * 0.045)
		if (a + d * t).distance_to(top) < 0.15 + more and t < far:
			far = t
			out = {"kind": "head", "guard": g, "at": top}
			continue
		var lies := g.lying()
		for y: float in [0.3, 0.55, 0.8, 1.05, 1.25]:
			var p := g.position.lerp(Vector3(top.x, g.position.y, top.z), y / 1.5) + Vector3.UP * y
			if lies:  # from his shoulders to his knees along the floor
				p = Vector3(top.x, g.position.y + 0.2, top.z) - g.ahead() * y
			t = (p - a).dot(d)
			if (p.y < top.y - 0.14 or lies) and (a + d * t).distance_to(p) < 0.23 + more * 0.5 and t < far:
				far = t
				out = {"kind": "body", "guard": g, "at": a + d * t}
				break
	if lights:
		for i in watch.palace.lamps.size():
			var l: Dictionary = watch.palace.lamps[i]
			if not l["on"]:
				continue
			for p: Vector3 in l.get("bulbs", [l["at"]]):
				var t := (p - a).dot(d)
				if t > 0.5 and t < far + 0.35 and (a + d * t).distance_to(p) < 0.2 + help * (0.6 + t * 0.05):
					far = t
					out = {"kind": "lamp", "lamp": i, "at": p}
	if out.is_empty() and not h.is_empty():
		return {"kind": "wall", "at": h["position"], "normal": h["normal"]}
	return out


## The camera sees past a corner that he himself has before him: then the bullet hits that.
func _free_of_walls(hit: Dictionary) -> Dictionary:
	if not hit.has("at"):
		return hit
	var block := watch.ray(walk.at + Vector3.UP * 1.45 if aiming else muzzle(), hit["at"])
	if not block.is_empty() and (block["position"] as Vector3).distance_to(hit["at"]) > 0.45:
		return {"kind": "wall", "at": block["position"], "normal": block["normal"]}
	return hit


## Where the bullet comes out.
func muzzle() -> Vector3:
	if _gun:
		return watch.to_local(_gun.global_transform * Vector3(0, 0.045, -0.34))
	return walk.at + Vector3.UP * 1.4 + walk.facing * 0.4


## What the red button does now ("" = nothing): while he aims it shoots.
func offer() -> String:
	if lock and not aiming and watch.take.victim == null:
		return _t("text_shoot")
	return _t("text_shoot") if aiming and not (shield and shield.guard and shield.by_button) else str(Config.value("d22_shield", "text")) if shield and shield.guard else ""


## F and the red button. True: it was for the pistol.
func press() -> bool:
	if rush and rush.counter():
		return true
	if shield and shield.guard:
		if shield.by_button:
			shield.let_go()
		else:
			shoot()
		return true
	if not aiming and (lock == null or watch.take.victim != null):
		return false
	shoot()
	return true


## Without AIM: over the low cover, his head down; else from where he stands ("" = not just now).
func blind_clip() -> String:
	if _blind <= 0.0:
		return ""
	return "pal/cover_blind%d" % clampi(int(D22Moves.cover_clip(walk.cover.high, false).right(1)), 0, 3) if walk.cover.on and not walk.cover.tall else D22Moves.aim_clip(_point_pitch(), true)


## Where he points without AIM: at the tapped lamp, else where the camera looks.
func blind_yaw() -> float:
	if _point == null:
		return walk.yaw
	var d: Vector3 = _point - walk.at
	return atan2(-d.x, -d.z)


func _point_pitch() -> float:
	if _point == null:
		return walk.pitch
	var d: Vector3 = _point - walk.at - Vector3.UP * 1.4
	return atan2(d.y, Vector2(d.x, d.z).length())


# --- lock-on -----------------------------------------------------------------------------------------------------------------------------

## The place on him the dot is held on.
func lock_point() -> Vector3:
	var r := walk.cam.basis.x
	if lock.lying():  # (his head is not over his chest but before it)
		return chest(lock).lerp(head(lock), clampf(_off.y / HEAD_UP, -0.5, 1.2)) + Vector3(r.x, 0, r.z).normalized() * _off.x
	return chest(lock) + Vector3(r.x, 0, r.z).normalized() * _off.x + Vector3.UP * _off.y


func _can_lock() -> bool:
	return bool(Config.value("d22_pistol", "lock")) and has and not walk.run_on and not walk.filmed and walk.cam.current and not (shield and shield.guard) and (aiming or can_aim() or walk.cover.on and walk.busy)


func _seen_from_here(p: Vector3) -> bool:
	return watch.ray(walk.cam.position, p).is_empty() and watch.ray(walk.at + Vector3.UP * (1.45 if not walk.cover.on or walk.cover.tall else walk.cover.high + 0.3), p).is_empty()


func _mind_lock(real: float) -> void:
	if not _can_lock() or lesson and lesson._turn_t > 0.0:  # (the lesson turns him itself)
		_unlock()
		return
	if lock:
		var g := lock
		if not is_instance_valid(g) or not g.alive() or g.held or not g.shown or g.rig == null or head(g).distance_to(walk.cam.position) > _f("lock_range") * 1.2:
			_unlock()
			return
		_gone = 0.0 if _seen_from_here(head(g)) or _seen_from_here(chest(g)) else _gone + real
		if _gone > _f("lock_grace"):
			_unlock()
			return
		_turn_to(lock_point(), 1.0 - exp(-_f("lock_speed") * real))
		return
	# Which guard is the dot on?
	var a := walk.cam.position
	var d := -walk.cam.basis.z
	var best: D22Sentry = null
	var least := INF
	for g in watch.guards:
		if not g.alive() or not g.shown or g.held or g.rig == null:
			continue
		var h := head(g)
		var far := a.distance_to(h)
		if far > _f("lock_range") or (h - a).dot(d) < 0.8:
			continue
		var wide := maxf(_f("lock_near"), tan(deg_to_rad(_f("lock_degrees"))) * far)
		var k := clampf(((h - a).cross(d)).length(), 0.0, INF)
		var c := chest(g)
		k = minf(k, ((c - a).cross(d)).length())
		if g == _not:
			if k > wide * 1.6:
				_not = null
			continue
		if k < wide and k / far < least and (_seen_from_here(h) or _seen_from_here(c)):
			least = k / far
			best = g
	if best == null or best != _near:
		_near = best
		_near_t = 0.0
		return
	_near_t += real
	if _near_t < _f("lock_after") or walk._untouched > 1.0 and not aiming:  # (only when he looks there himself)
		return
	lock = best
	_gone = 0.0
	_pull = Vector2.ZERO
	lock_head = (head(best) - a).cross(d).length() < 0.12
	if climbed(best) >= HEAD_UP:  # (he has had four already)
		lock_head = true
	_off = Vector2(0, HEAD_UP if lock_head else climbed(best))
	_snap = {}
	AudioCues.play("choice_tick", 1.5)


func _unlock() -> void:
	lock = null
	lock_head = false
	_near = null
	_near_t = 0.0


## D22Walk.look while he is locked on (radians): the dot moves on the guard. false: the camera is free.
func nudge(d: Vector2) -> bool:
	if lock == null:
		return false
	var far := walk.cam.position.distance_to(chest(lock))
	var move := Vector2(d.x, -d.y) * far * _f("lock_drag")
	var top := Vector2(0, 0.42)
	if lock_head:
		_pull += move
		if _pull.length() < _f("head_hold"):
			return true
		lock_head = false
		_off = top + _pull.normalized() * (_f("head_catch") + 0.03)
		_pull = Vector2.ZERO
		return true
	var was := _off.distance_to(top)
	_off += move
	if _off.distance_to(top) < _f("head_catch") and _off.distance_to(top) < was:
		lock_head = true
		_off = top
		_pull = Vector2.ZERO
		AudioCues.play("choice_tick", 2.0)
	elif absf(_off.x) > _f("lock_wide") or _off.y > 0.42 + 0.6 or _off.y < -1.1:
		_not = lock
		_unlock()
	return true


## After a shot out of cover he goes back into it.
func _later_back() -> void:
	await get_tree().create_timer(0.35).timeout
	if aiming and not _held_mouse and walk.cover.on:
		aim(false)


# --- no bullet left: he throws the gun -------------------------------------------------------------------------------------------------------

func _can_throw() -> bool:
	return has and not thrown and not free and lesson == null and loaded + spare == 0 and Config.has_value("d22_throw", "enabled") and bool(Config.value("d22_throw", "enabled"))


static func _th(key: String) -> float:
	return float(Config.value("d22_throw", key))


## The guard he is locked on, else the nearest one before him.
func _throw_target() -> D22Sentry:
	var fits := func(g: D22Sentry) -> bool:
		return g != null and is_instance_valid(g) and g.alive() and g.shown and not g.held and g.rig != null and not g is D22SniperMan and g.position.distance_to(walk.at) < _th("far") and watch.ray(walk.at + Vector3.UP * 1.6, head(g)).is_empty()
	for g: Variant in [lock, target.get("guard"), ahead]:
		if g != null and fits.call(g):
			return g
	var best: D22Sentry = null
	var least := INF
	var way := walk.facing if walk._speed > 0.5 and not aiming else Vector3.FORWARD.rotated(Vector3.UP, walk.yaw)
	for g in watch.guards:
		var d := (g.position - walk.at) * Vector3(1, 0, 1)
		var off := d.normalized().angle_to(way)
		var worth := d.length() * (1.0 + off) * (1.0 if g.armed else 1.6)  # (rather one who has a gun to lose)
		if (off < 1.3 or d.length() < 3.5) and worth < least and fits.call(g):
			least = worth
			best = g
	return best


func throw_gun() -> void:
	var g := _throw_target()
	if g == null:
		AudioCues.play("choice_tick", 0.5)
		_say(str(Config.value("d22_throw", "hint_nobody")))
		_wait = 0.3
		return
	if watch.first:
		watch.first.done("throw")
	if aiming:
		_held_mouse = false
		_stop()
	_home = Vector3.INF
	_soon = -1.0
	_blind = 0.0
	walk.cover.leave()
	D22Reload.of(walk.rig).stop()
	_throws = true
	walk.busy = true
	walk._speed = 0.0
	walk.body.velocity = Vector3.ZERO
	walk._face(((g.position - walk.at) * Vector3(1, 0, 1)).normalized())
	walk.rig.anim.speed_scale = 1.0
	walk.rig.play("rush/gun_throw", 1.0, 0.06)
	AudioCues.play("grab_grunt", 1.0)
	print("[D22Pistol] throws the empty gun at %s, %.1f m (d22_pistol.gd throw_gun; [d22_throw])" % [g.name, g.position.distance_to(walk.at)])
	await get_tree().create_timer(0.29, false).timeout
	_throws = false
	thrown = true
	_unlock()
	D22Hands.pose(walk.rig, 1, "rest")
	AudioCues.play("blade_throw", 0.9)
	_fly_gun(g, watch.to_local(_gun.global_position))
	await get_tree().create_timer(0.4, false).timeout
	if watch.arena == null and not watch.sniper._down:
		walk._after()


func _fly_gun(g: D22Sentry, from: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh()
	add_child(m)
	m.position = from
	var secs := maxf(from.distance_to(head(g)) / _th("speed"), 0.08)
	var t := 0.0
	var to := head(g)
	while t < 1.0:
		if is_instance_valid(g) and g.alive() and g.rig:
			to = head(g)
		m.position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 0.12
		m.rotation = Vector3(-t * secs * 26.0, atan2(from.x - to.x, from.z - to.z), 0)
		await get_tree().process_frame
		t += get_process_delta_time() / secs
	m.queue_free()
	var on_floor := walk.at if not is_instance_valid(g) else g.position
	var side_ := (from - to).cross(Vector3.UP).normalized()
	if is_instance_valid(g) and g.alive() and not g.held:
		_knock(g, ((to - from) * Vector3(1, 0, 1)).normalized())
	_drop_gun(to, _beside(g, on_floor, side_ * 0.7 + (from - to).normalized() * Vector3(0.6, 0, 0.6)), 0, null)


## A place on the floor beside him where one can get to.
func _beside(g: D22Sentry, p: Vector3, off: Vector3) -> Vector3:
	for o: Vector3 in [off, off * 0.5, -off, -off * 0.5]:
		if is_instance_valid(g) and watch.clear_line(g.level, p, p + o):
			return p + o
	return p


## The gun has hit his head: his own one flies away, he goes down on his back, dazed; then up again.
func _knock(g: D22Sentry, way: Vector3) -> void:
	_hit_mark = 0.25
	AudioCues.play("stick_hit_heavy", 1.1)
	AudioCues.play("driver_hurt", 1.0)
	_blood(head(g))
	walk.jolt(0.1, 2.0)
	D22Rush.give(g.rig)
	D22Reload.of(g.rig).stop()
	g._rouse()
	g._way.clear()
	D22Doings.hold(g.rig, "")
	if g.armed:
		var gun := g.rig.find_child("Pistol", true, false) as Node3D
		var from := watch.to_local(gun.global_position) if gun else head(g)
		g.arm(false)
		_drop_gun(from, _beside(g, g.position, way.cross(Vector3.UP) * 1.0 - way * 0.5), int(_th("bullets")), g)
	g.stun = _th("seconds")
	if watch.shootout:
		watch.shootout.knocked(g)
	else:
		_hurt[g] = _th("seconds")
	g.rotation.y = atan2(way.x, way.z)  # (he looks to where it came from)
	g.rig.anim.speed_scale = 2.9 / maxf(_th("seconds"), 0.3)
	g.rig.play("rush/v_knock", 2.9 / maxf(_th("seconds"), 0.3), 0.0)
	var back := g.position
	for i in 10:
		var p := g.position + way * _th("knock") * (1.0 - i * 0.1)
		if watch.clear_line(g.level, g.position, p):
			back = p
			break
	create_tween().tween_property(g, "position", back, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.44, false).timeout
	AudioCues.play("knockdown", 0.7)


## It falls in a bow and lies there, glowing; he takes it by walking over it (_take_gun).
func _drop_gun(from: Vector3, to: Vector3, n: int, whose: D22Sentry) -> void:
	var node := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = mesh()
	node.add_child(m)
	add_child(node)
	node.position = from
	var tw := node.create_tween()
	tw.tween_method(func(k: float) -> void:
		node.position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 0.35
		m.rotation = Vector3(k * 9.0, k * 5.0, PI / 2 * k), 0.0, 1.0, 0.45)
	await tw.finished
	AudioCues.play("stick_block", 1.5)
	m.rotation = Vector3(0, 0.7, PI / 2)
	m.position.y = 0.03
	var ring := _ring(0.22, Color(1.0, 0.8, 0.25))
	ring.position.y = 0.02
	node.add_child(ring)
	if _f("drop_glow") > 0.0:
		node.add_child(_glow())
	lying.append({"node": node, "at": to, "n": n, "seen": true, "gun": true, "of": whose})
	if bare() and n > 0:
		_say(str(Config.value("d22_throw", "hint")))


func _take_gun(e: Dictionary) -> void:
	lying.erase(e)
	(e["node"] as Node3D).queue_free()
	fetch = {}
	gets(int(e["n"]))
	AudioCues.play("stick_take", 1.2)
	_say(_t("hint_ammo") % int(e["n"]) if loaded > 0 else _t("hint_empty"))
	walk.cover.leave()
	show_reload("player", _gun, D22Reload._f("player"))


## The own gun of a guard on the floor ({} = it is gone).
func gun_of(g: D22Sentry) -> Dictionary:
	for e: Dictionary in lying:
		if e.has("gun") and is_same(e["of"], g):
			return e
	return {}


func guard_takes(e: Dictionary, g: D22Sentry) -> void:
	if not lying.has(e):
		return
	lying.erase(e)
	(e["node"] as Node3D).queue_free()
	g.arm(true)
	AudioCues.play("stick_take", 0.9)


# --- walking and running: the nearest one ahead -----------------------------------------------------------------------------------------------

## The recoil lifts the sight a little with every hit in his body; before the last shot he needs it is at his head.
## How far (m) over his chest, 0.42 = the head.
func climbed(g: D22Sentry) -> float:
	if g == null or g.hits <= 0 or lesson or not bool(Config.value("d22_aim_climb", "enabled")):
		return 0.0
	if g.hits >= int(D22Flinch._f("body_shots")) - 1:
		return HEAD_UP
	var up: Array = Config.value("d22_aim_climb", "up")
	return float(up[mini(g.hits, up.size()) - 1])


## A shot of his has hit `g` in the body: the sight goes up on him.
func _climb(g: D22Sentry, before: float) -> void:
	var up := climbed(g)
	if up <= 0.0:
		return
	if g == lock:
		if up >= HEAD_UP:  # on the head: there it stays
			lock_head = true
			_off = Vector2(0, HEAD_UP)
			_pull = Vector2.ZERO
			AudioCues.play("choice_tick", 2.0)
		elif not lock_head:
			_off.y += maxf(up - before, 0.0)
	elif aiming and lock == null and _snap_t <= 0.0:  # the free sight
		var far := walk.cam.position.distance_to(chest(g))
		_turn_to(head(g) if up >= HEAD_UP else walk.cam.position - walk.cam.basis.z * far + Vector3.UP * (up - before), 1.0)


func _on_the_move() -> bool:
	return has and not thrown and not aiming and not walk.busy and not walk.cover.on and walk._speed > 0.5 and lesson == null and not walk.scoped and not walk.filmed and not (rush and rush.on) and bool(Config.value("d22_pistol", "walk_lock"))


## Whom a shot on the move hits: the guard of the lock, else the nearest one the way he goes (more to the side counts as
## further away; the same one again when there is little between them).
func _mind_ahead(real: float) -> void:
	if not _on_the_move():
		ahead = null
		return
	if lock:
		ahead = lock
		return
	_ahead_t -= real
	if _ahead_t > 0.0 and (ahead == null or is_instance_valid(ahead) and ahead.alive() and not ahead.held):
		return
	_ahead_t = 0.1
	var best: D22Sentry = null
	var least := INF
	var wide := deg_to_rad(_f("walk_lock_degrees"))
	for g in watch.guards:
		if not g.alive() or not g.shown or g.held or g.rig == null:
			continue
		var d := g.position - walk.at
		var far := d.length()
		var off := Vector3(d.x, 0, d.z).normalized().angle_to(walk.facing)
		if far > _f("walk_lock_range") or off > wide:
			continue
		var worth := far * (1.0 + off / wide) * (0.75 if g == ahead else 1.0)
		if worth < least and watch.ray(walk.at + Vector3.UP * 1.45, chest(g)).is_empty():
			least = worth
			best = g
	ahead = best


## A part of his body one can hit from here, another one than last time.
func _body_spot(g: D22Sentry) -> Array:
	if climbed(g) >= HEAD_UP and watch.ray(walk.at + Vector3.UP * 1.45, head(g)).is_empty():
		return ["head", head(g)]
	var parts: Array = ["chest", "belly", "l_shoulder", "r_shoulder", "l_leg", "r_leg"]
	parts.erase(_last_area)
	parts.shuffle()
	parts.append("chest")
	for a: String in parts:
		var p := watch.to_local(D22Flinch.spot(g.rig, a))
		if watch.ray(walk.at + Vector3.UP * 1.45, p).is_empty():
			_last_area = a
			return [a, p]
	return ["chest", chest(g)]


# --- a lamp tapped on the screen --------------------------------------------------------------------------------------------------------------

func _mind_taps(event: InputEvent) -> void:
	var down := false
	var up_ := false
	if event is InputEventScreenTouch:
		down = event.pressed
		up_ = not event.pressed
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		down = event.pressed
		up_ = not event.pressed
	if not down and not up_:
		return
	var id: int = event.index if event is InputEventScreenTouch else -1
	var now := Time.get_ticks_msec()
	if down and mag and mag.spot != Vector2.INF and not _on_a_button(event.position) and mag.tapped(event.position):
		_tap = {}
		_tapped = now
		return
	if down and env and env.under(event.position) and not _on_a_button(event.position) and env.tapped(event.position):
		_tap = {}
		_tapped = now
		return
	if down:
		_tap = {"id": id, "at": event.position, "t": now}
	elif not _tap.is_empty() and _tap["id"] == id:
		var t := _tap
		_tap = {}
		if now - int(t["t"]) < D22Lights._f("tap_seconds") * 1000.0 and event.position.distance_to(t["at"]) < D22Lights._f("tap_move") and now - _tapped > 150 and not _on_a_button(event.position):
			var e := _ammo_under(event.position)
			if not e.is_empty():
				_tapped = now
				go_for(e)
				return
			var i := lights.under(event.position) if has and lights and bool(Config.value("d22_lights", "tap")) else -1
			if i >= 0:
				_tapped = now
				shoot_lamp(i)


func _on_a_button(p: Vector2) -> bool:
	for c: Node in walk.ui.find_children("*", "Control", true, false):
		var k := c as Control
		if (k is TouchButton or k is BaseButton or k.name == "StickArea") and k.is_visible_in_tree() and k.get_global_rect().has_point(p):
			return true
	return watch.instinct != null and watch.instinct._button.get_global_rect().has_point(p)


## He points at that lamp and shoots it, by himself.
func shoot_lamp(i: int) -> void:
	if not aiming and not can_aim() or _wait > 0.0 or shield and shield.guard or lesson and not lesson.step in ["lamp", "end"]:
		return
	if loaded <= 0:
		shoot()  # (reloads, or says that there is nothing left)
		return
	var at: Vector3 = watch.palace.lamps[i]["at"]
	_wait = _f("between") + 0.2
	_unlock()
	if aiming:
		_snap = {"lamp": i}
		_snap_t = 0.25
	else:
		_point = at
		_blind = 0.8
		walk.rig.anim.speed_scale = 1.0
		if walk._speed < 0.3 and not walk.cover.on:
			walk.rig.play(blind_clip(), 1.0, 0.1)
	await get_tree().create_timer(0.2, true, false, true).timeout
	if not watch.palace.lamps[i]["on"] or not has or walk.busy and not aiming:
		return
	_fire({"kind": "lamp", "lamp": i, "at": at})


func shoot() -> void:
	if rush and rush.counter():
		return
	if watch.katana and watch.katana.takes_over() and not aiming:
		return
	if not has or _wait > 0.0 or walk.scoped or not walk.ui.visible or bullet and bullet.on:
		return
	if walk.busy and not aiming:
		return
	if thrown:
		if disarm and disarm.target():
			disarm.go(disarm.target())
		else:
			_say(str(Config.value("d22_disarm" if disarm else "d22_throw", "hint")))
		return
	if _can_throw():
		throw_gun()
		return
	if not aiming and walk.cover.on and walk.cover.tall and walk.cover.edge == 0:
		aim(true)  # nothing to shoot at through the wall: he steps out
		return
	if loaded <= 0:
		if spare > 0:
			reload()
		else:
			AudioCues.play("choice_tick", 0.5)
			_say(_t("hint_empty"))
			_wait = 0.3
		return
	if ahead and is_instance_valid(ahead) and ahead.alive() and _on_the_move():  # on the move: his body
		var s := _body_spot(ahead)
		var from := walk.at + Vector3.UP * 1.4
		_blind = 0.55 if face == null else 0.9
		_point = s[1]
		if face:
			face.at(ahead)
		_fire(_free_of_walls({"kind": "head" if s[0] == "head" else "body", "guard": ahead, "at": s[1], "area": s[0]}), from, from.direction_to(s[1]))
		return
	if not aiming and lock and walk.cover.on:  # out of cover, one shot, back again
		if _soon <= 0.0:
			_soon = 1.2
			aim(true)
		return
	var d := -walk.cam.basis.z
	var a := walk.cam.position
	if lock:
		d = (lock_point() - a).normalized()
		if watch.shootout and climbed(lock) < HEAD_UP:
			d = _aside(d, _f("lock_spread"))
	if aiming:
		if watch.shootout and lock == null:
			d = _aside(d, _f("spread"))
	elif lock:
		_blind = 0.55
		if face:
			_blind = 0.9
			_point = lock_point()
			face.at(lock)
		walk.rig.rotation.y = blind_yaw()
		walk.rig.play(blind_clip(), 1.0, 0.0)
	else:
		_blind = 0.55
		var foe := face.pick() if face and not walk.cover.on else null
		if foe:      # (Draft 41: he shoots at somebody, not into the air: gun, body and camera turn to him)
			_blind = 0.9
			_point = chest(foe)
			d = a.direction_to(_point)
			face.at(foe)
		d = _aside(d, _f("blind_spread" if walk.cover.on or not bool(Config.value("d22_pistol", "dot")) else "hip_spread"))
		walk.rig.rotation.y = blind_yaw()
		walk.rig.play(blind_clip(), 1.0, 0.0)
	a += d * maxf((walk.at + Vector3.UP * 1.3 - a).dot(d), 0.0)  # (nothing between the camera and him counts)
	var hit := _in_line(a, d, _f("help") if aiming or not walk.cover.on else 0.0)
	_fire(_free_of_walls(hit), a, d)


## The bullet goes there: {kind, guard, lamp, at}.
func _fire(hit: Dictionary, a := Vector3.ZERO, d := Vector3.FORWARD) -> void:
	if not free:
		loaded -= 1
	_wait = _f("between")
	var end: Vector3 = hit.get("at", a + d * _f("range"))
	flash = _f("flash_seconds")
	_kick = _f("kick")
	D22Reload.of(walk.rig).stop()  # (a shot ends the look into the chamber)
	recoil.kick()
	AudioCues.play("sc_blowoff_1", 2.3)
	D22Reload.of(walk.rig).aim_at = watch.to_global(end)
	if str(hit.get("kind", "")) == "head" and bullet and lesson == null and not free and bullet.wants(muzzle(), end):   # Draft 28
		watch.hear(walk.at, _f("heard"))
		_in_bullet_time(hit["guard"], end, str(hit.get("area", "")))
		if loaded == 0 and spare > 0:
			reload()
		return
	_streak(end)
	watch.hear(walk.at, _f("heard"))
	var kind := str(hit.get("kind", "wall"))
	match kind:
		"head", "body":
			strike(hit["guard"], kind == "head", str(hit.get("area", "")), (end - walk.at - Vector3.UP * 1.4).normalized(), end)
		"lamp":
			lights.smash(hit["lamp"])
			_hit_mark = 0.25
		_:
			if hit.has("at"):
				at_wall(hit["at"], hit.get("normal", Vector3.UP))
			kind = "miss"
	shot.emit(kind, hit.get("guard"))
	if loaded == 0 and spare > 0:
		reload()


## The same shot, but the picture flies with the bullet (D28Bullet).
func _in_bullet_time(g: D22Sentry, end: Vector3, area: String) -> void:
	var from := muzzle()
	if not _flashes.is_empty():
		_flashes[0].flare(from, from.direction_to(end), 0.35, _flash_lamp)
	await bullet.fly(from, end, g.rig)
	if not is_instance_valid(g) or not g.alive() or g.rig == null:
		return
	strike(g, true, area, from.direction_to(end), end)
	shot.emit("head", g)


## The light of the bullet, from the end of the barrel. Without AIM his arms come up first.
func _streak(end: Vector3) -> void:
	if not aiming:
		_gun.visible = true
		await get_tree().create_timer(_f("hold_up"), true, false, true).timeout
	if is_instance_valid(_gun):
		trace(muzzle(), end, Color(1.0, 0.85, 0.5, 0.35), 0.35)


static func _aside(d: Vector3, deg: float) -> Vector3:
	var r := deg_to_rad(deg) * sqrt(randf())
	var side_ := d.cross(Vector3.UP).normalized().rotated(d, randf() * TAU)
	return d.rotated(side_, r)


## His own quick reload with the flip (D22Reload "player").
func flip() -> void:
	if D22Reload.allowed() and _gun:
		D22Reload.of(walk.rig).start("player", _gun, D22Reload._f("player_fast"), true)


func reload() -> void:
	if spare <= 0 or loaded >= int(_f("magazine")):
		return
	var n := mini(int(_f("magazine")) - loaded, spare)
	loaded += n
	spare -= n
	if D22Reload.allowed():
		flip()
		_wait = D22Reload._f("player_fast") * D22Reload._f("player_ready")
		return
	_wait = _f("reload")
	AudioCues.play("fin_joint_crack", 1.3)
	get_tree().create_timer(_f("reload") * 0.7).timeout.connect(func() -> void: AudioCues.play("fin_joint_crack", 1.8))


## He knows that Player 1 is there: he takes more bullets.
func _alert(g: D22Sentry) -> bool:
	return watch.shootout != null or g.awake() or g.mode in [D22Sentry.Mode.SEEN, D22Sentry.Mode.SHOOT]


## A bullet has hit him. The head: he falls. The body: he flinches where it hit him; so many of them kill him
## ([d22_flinch] body_shots; a man taken by surprise: body_shots_surprised).
func strike(g: D22Sentry, in_head: bool, area := "", way := Vector3.ZERO, at := Vector3.INF) -> void:
	_hit_mark = 0.25
	AudioCues.play("hit_cloth", 0.6)
	if at == Vector3.INF:
		at = chest(g)
	if way == Vector3.ZERO:
		way = walk.at.direction_to(g.position)
	if area == "":
		area = D22Flinch.area_at(g.rig, watch.to_global(at), way)
	_blood(head(g) if in_head else at)
	D22Wounds.hit(g.rig, "head" if in_head else area, watch.to_global(at), way)
	if lesson and lesson.takes(g, in_head):
		return
	if in_head and lesson == null:
		watch.take.earn()
	if not in_head and D22Flinch.allowed():
		if g.hits == 0:
			g.surprised = not _alert(g)
		elif watch.shootout or not _hurt.has(g):
			g.surprised = false
		var before := climbed(g)
		g.hits += 1
		D22Flinch.of(g.rig).hit(area, way)
		_climb(g, before)
	elif _hurt.has(g):
		g.hits = 99
	if in_head or g.hits >= int(D22Flinch._f("body_shots_surprised" if g.surprised else "body_shots")):
		kill(g)
		return
	if watch.shootout:
		_hurt[g] = 9999.0
	else:  # (every hit gives him as long again before he can call the others)
		_hurt[g] = _f("second_in")
	g.stun = 0.8 if g.surprised else D22Flinch._f("stopped")
	g._rouse()
	D22Doings.hold(g.rig, "")
	g.rig.anim.speed_scale = 1.0
	if not D22Flinch.allowed():
		g.rig.play("pal/hurt", 1.0, 0.0)
	elif not D22Shootout.covered(g):  # (behind his cover he stays down)
		g.rig.play(D22Moves.aim_clip(0.0) if watch.shootout else "hg/alert", 1.0, 0.1)
	if env and lesson == null and env.falls_flat(g) and not watch.shootout:
		_hurt[g] = maxf(_hurt[g], g.stun)
	AudioCues.play("driver_hurt", 1.0)
	if watch.shootout:
		watch.shootout.hit(g)


func kill(g: D22Sentry, by_him := true) -> void:
	_hurt.erase(g)
	if by_him and watch.story:
		watch.story.he_shot(g)
	print("[D22Pistol] %s shot from %d m, bullets %d / %d (d22_pistol.gd kill)" % [g.name, int(g.position.distance_to(walk.at)), loaded, spare])
	g.held = true
	g._icon.visible = false
	g._torch.visible = false
	D22Doings.hold(g.rig, "")
	g.rig.anim.speed_scale = 1.0
	var lies := g.lying()
	if lies:
		g.rig.play("pal/prone_dead")
	else:
		g.rig.play("hg/choked", 2.6, 1.05)
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(g) and g.held:
		g.put_down()
		if not lies:
			g.rig.play("hg/asleep")
		D22Wounds.pool(g, 0.7)
		AudioCues.play("knockdown", 0.6)
		leave_ammo(g)
		watch.hear(g.position, _f("fall_heard"))


# --- what one sees of a shot ------------------------------------------------------------------------------------------------------------

func _trace() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	m.mesh = b
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m


## The bullet's line of light and the flash at the muzzle; `big`: a gun without silencer.
func trace(a: Vector3, b: Vector3, c: Color, big: float) -> void:
	var far := a.distance_to(b)
	if not _flashes.is_empty() and far > 0.01:
		var f := _flashes[0]
		_flashes.push_back(_flashes.pop_front())
		f.flare(a, (b - a) / far, big, _flash_lamp)
	if far < 0.3:
		return
	if not _trails.is_empty():
		var one := _trails[0]
		_trails.push_back(_trails.pop_front())
		one.fly(a, b)
		puff(a, (b - a) / far, Color(1.0, 0.8, 0.4), int(10 * big), 0.09, 2.5 * big, true)
		return
	var m := _traces[0]
	_traces.push_back(_traces.pop_front())
	var way := (b - a) / far
	m.position = (a + b) / 2.0
	m.basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(0.009, 0.009, far) if big < 0.9 else Vector3(0.018, 0.018, far))
	var s: StandardMaterial3D = m.material_override
	s.albedo_color = c
	m.visible = true
	var tw := m.create_tween().set_ignore_time_scale(true)
	tw.tween_property(s, "albedo_color:a", 0.0, 0.09)
	tw.tween_callback(func() -> void: m.visible = false)
	puff(a, way, Color(1.0, 0.8, 0.4), int(10 * big), 0.09, 2.5 * big, true)


## Sparks and dust where it hits stone; wood splinters, pots break.
func at_wall(p: Vector3, n: Vector3) -> void:
	if watch.palace.shot_at(p) != "":
		return
	puff(p, n, Color(1.0, 0.75, 0.4), 7, 0.25, 3.0, true)
	puff(p, n, Color(0.5, 0.47, 0.42, 0.7), 6, 0.6, 0.7, false)
	if watch.shootout == null:
		watch.hear(p, _f("wall_heard"))


func _blood(p: Vector3) -> void:
	if GoreSettings.blood_on():
		puff(p, -walk.cam.basis.z, Color(0.42, 0.01, 0.01), 18, 0.45, 2.2, false, false, 0.012)


func puff(p: Vector3, d: Vector3, c: Color, n: int, life: float, speed: float, glow: bool, glass := false, thick := 0.0) -> void:
	if n <= 0:
		return
	var e := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = thick if thick > 0.0 else 0.02 if glow else 0.035
	m.height = m.radius * 2.0
	m.radial_segments = 5
	m.rings = 2
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	s.albedo_color = c
	if glow:
		s.emission_enabled = true
		s.emission = c
		s.emission_energy_multiplier = 3.0
	m.material = s
	e.mesh = m
	if glass:
		var g := BoxMesh.new()
		g.size = Vector3(0.05, 0.005, 0.035)
		g.material = s
		e.mesh = g
		e.angle_max = 360.0
		e.particle_flag_rotate_y = true
	e.amount = n
	e.speed_scale = pace
	e.one_shot = true
	e.explosiveness = 1.0
	e.lifetime = life
	e.direction = d
	e.spread = 32.0
	e.initial_velocity_min = speed * 0.4
	e.initial_velocity_max = speed
	e.gravity = Vector3(0, -6, 0)
	var k := Curve.new()
	k.add_point(Vector2(0, 1))
	k.add_point(Vector2(1, 0))
	e.scale_amount_curve = k
	e.position = p
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(e)
	e.emitting = true
	get_tree().create_timer(life + 0.4).timeout.connect(e.queue_free)


## The point in the middle, the red mark on the head that would be hit, corners round a body, a ring round a lamp.
func _draw_sight() -> void:
	var fight := watch.shootout != null
	if bool(Config.value("d22_pistol", "dot")) and blend < 0.5 and walk.cam.current and (lock or can_aim()):
		_draw_dot(_sight.size / 2.0)
		return
	if not walk.cam.current or blend < 0.3 and not (fight and has):
		return
	var mid := _sight.size / 2.0
	var a := clampf((blend - 0.3) / 0.5, 0.0, 1.0)
	if a <= 0.0:  # blind: a wide loose ring
		_sight.draw_arc(mid, 58.0, 0, TAU, 40, Color(1, 1, 1, 0.3), 3.0, true)
		return
	var kind := str(target.get("kind", ""))
	var on := kind in ["head", "body"]
	var c := Color(1.0, 0.25, 0.15, a) if on else Color(1.0, 0.85, 0.4, a) if kind == "lamp" else Color(1, 1, 1, a * 0.9)
	var gap := 13.0 + _kick * 300.0
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_sight.draw_line(mid + d * gap, mid + d * (gap + 13.0), Color(0, 0, 0, a * 0.6), 6.0)
		_sight.draw_line(mid + d * gap, mid + d * (gap + 13.0), c, 3.0)
	_sight.draw_circle(mid, 3.0, c)
	if target.has("at") and not walk.cam.is_position_behind(target["at"]):
		var s := walk.cam.unproject_position(watch.to_global(target["at"]) if watch.global_position.y == 0.0 else target["at"])
		if kind == "head":
			_sight.draw_circle(s, 8.0, Color(0, 0, 0, 0.5 * a))
			_sight.draw_circle(s, 5.5, Color(1.0, 0.1, 0.06, a))
			_sight.draw_arc(s, 17.0, 0, TAU, 28, Color(1.0, 0.1, 0.06, a), 3.0, true)
		elif kind == "lamp":
			_sight.draw_arc(s, 24.0, 0, TAU, 32, c, 4.0, true)
	if _hit_mark > 0.0:
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_sight.draw_line(mid + d * 9.0, mid + d * 21.0, Color(1, 1, 1, _hit_mark * 4.0), 4.0, true)


## Without AIM: a small dot; on a guard it turns red between four corners, on his head a red ring.
func _draw_dot(mid: Vector2) -> void:
	if walk.cover.on and lock == null and watch.shootout:
		_sight.draw_arc(mid, 58.0, 0, TAU, 40, Color(1, 1, 1, 0.3), 3.0, true)
	var c := Color(1.0, 0.2, 0.12) if lock else Color(1, 1, 1, 0.8)
	_sight.draw_circle(mid, 6.0, Color(0, 0, 0, 0.45), true, -1.0, true)
	_sight.draw_circle(mid, 4.0, c, true, -1.0, true)
	if lock_head:
		_sight.draw_arc(mid, 17.0, 0, TAU, 28, c, 3.0, true)
	elif lock:
		for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var p := mid + q * 24.0
			_sight.draw_line(p, p - Vector2(q.x * 10.0, 0), c, 3.0)
			_sight.draw_line(p, p - Vector2(0, q.y * 10.0), c, 3.0)
	if ahead and lock == null and is_instance_valid(ahead) and ahead.rig:  # on the move: him
		var up := climbed(ahead)
		var at := watch.to_global(chest(ahead) + Vector3.UP * up if up < HEAD_UP else head(ahead))
		if not walk.cam.is_position_behind(at):
			var m := walk.cam.unproject_position(at)
			if up >= HEAD_UP:  # the next one hits his head
				_sight.draw_arc(m, 17.0, 0, TAU, 28, Color(1.0, 0.2, 0.12), 3.0, true)
				_draw_hit(mid)
				return
			for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var p := m + q * 26.0
				_sight.draw_line(p, p - Vector2(q.x * 11.0, 0), Color(1.0, 0.2, 0.12), 3.0)
				_sight.draw_line(p, p - Vector2(0, q.y * 11.0), Color(1.0, 0.2, 0.12), 3.0)
	_draw_hit(mid)


func _draw_hit(mid: Vector2) -> void:
	if _hit_mark > 0.0:
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_sight.draw_line(mid + d * 9.0, mid + d * 21.0, Color(1, 1, 1, _hit_mark * 4.0), 4.0, true)


# --- the mouse (right: aim, left: shoot) ----------------------------------------------------------------------------------------------------

func _catch_mouse() -> void:
	if not _caught:
		_caught = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _free_mouse() -> void:
	if _caught:
		_caught = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _mind_mouse() -> void:
	if _held_mouse and not aiming and not walk.busy and can_aim():
		aim(true)  # (pressed during a move: as soon as it is over)
	if _caught and not aiming and not _held_mouse:
		_free_mouse()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE and picking:
		D17GameSpeed.clear("d22_pick")
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_held_mouse = false
		_free_mouse()


func _input(event: InputEvent) -> void:
	if walk == null or walk.scoped or watch.arena:
		return
	if not _caught and walk.ui.visible and (has or not lying.is_empty()):
		_mind_taps(event)
	if not has or not walk.keyboard:
		return
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_RIGHT:
		_held_mouse = event.pressed
		if event.pressed:
			_catch_mouse()
			aim(true)
		else:
			aim(false)
		get_viewport().set_input_as_handled()
	elif _caught and event is InputEventMouseMotion:
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			walk.look(event.relative)
		get_viewport().set_input_as_handled()
	elif _caught and event is InputEventMouseButton:
		if event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			shoot()
		get_viewport().set_input_as_handled()
	elif _caught and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		get_viewport().set_input_as_handled()  # (made from the mouse)

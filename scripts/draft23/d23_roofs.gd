class_name D23Roofs
extends Node3D
## Draft 23, event 2, second part: over the roofs of the palace to the tower. Player 1 has full control, all five have guns.
## They come down on the roof ROUTE[0] (D23Escape leaps off the other house), run and fight from roof to roof
## ([d23_roofs] guards), climb the tower (D22Climb) and leave with five parachutes: this time the glowing button in the air
## (D22Dive's icon) stands outside the palace; pressed, all five glide out: TO BE CONTINUED (_leave).
## Begun by D22Story._end, or alone: scenes/test/rooftops.tscn (F6). Numbers and words: [d23_roofs].

const ROUTE := [2, 1, 0, 4, 7, 9]        # D22Plan.HOUSES, one after the other (D22Plan.JUMPS joins them)
const START := Vector3(35.5, 0, -50.0)
const GOAL := Vector3(-14.0, 0, 128.0)   # over the sea before the gate

var story: D22Story
var watch: D22Watch
var walk: D22Walk
var men: Array[D22Sentry] = []
var at := 0              # which roof of ROUTE he has reached
var running := false
var leaving := false

var _mark: Node3D
var _beam: MeshInstance3D
var _t := 0.0
var _look := 0.0
var _calm := 1.5         # seconds before the next of them may see him
var _wait := {}          # friend -> seconds until he shoots
var _safe := false       # the new roof is not yet the place he comes back to


static func _f(key: String) -> float:
	return float(Config.value("d23_roofs", key))


static func _s(key: String) -> String:
	return str(Config.value("d23_roofs", key))


static func allowed() -> bool:
	return Config.has_value("d23_roofs", "enabled") and bool(Config.value("d23_roofs", "enabled"))


static func top(i: int) -> float:
	return D22Plan.top(ROUTE[i])


func begin(s: D22Story, dark: CanvasItem = null) -> void:
	story = s
	watch = s.watch
	walk = s.walk
	s.roofs = self
	s.ended = true
	walk.busy = true
	watch.blind = true
	D22Shootout.more = Config.value("d23_roofs", "fight")
	for i in D22Plan.GOALS.size():
		s.guide.reach(i)
	_clean()
	await _place_guards()
	_friends()
	s.lay_again()
	_arm()
	watch.sniper.say(_s("hint"))
	_make_mark()
	# Out of the air on to the first roof; the others right behind him.
	var r := watch.palace.routes
	var l := D22Routes.level_of(top(0))
	var to := r.place(l, r.cell(l, START + Vector3.UP * top(0), 10))
	walk.put(to + Vector3(10.5, 9.0, 0), PI / 2)
	walk.busy = true
	walk.health = 1.0
	watch.sniper.tough = _f("tough")
	watch.safe = {"at": to, "yaw": PI / 2}
	story.place_mates()
	for m in story.mates:
		m.position += Vector3(4.0 + 1.6 * m.number, 2.5, 0.8 * D22Story.slot(m.number))
	running = true
	if dark:
		create_tween().tween_property(dark, "modulate:a", 0.0, 0.35)
	await walk.parkour.leap({"off": walk.at, "to": to, "window": {}})
	walk.busy = false
	watch.blind = false
	print("[D23Roofs] on roof %d with %d friends against %d (d23_roofs.gd begin; [d23_roofs] guards, tough)" % [ROUTE[0], story.mates.size(), men.size()])
	await get_tree().create_timer(3.4, false).timeout
	watch.sniper.say(_s("hint_health"))
	await get_tree().create_timer(3.0, false).timeout
	_says("lines_start")


# --- who is there -------------------------------------------------------------------------------------------------------------

## Nobody of the stealth part is left; the parachutes lie on the tower's roof again.
func _clean() -> void:
	var climb := walk.climb as D22Climb
	for g in watch.guards:
		if climb and g == climb.guard:
			continue
		g.held = false
		g.vanish()
		g.mode = D22Sentry.Mode.DOWN
	if climb:
		climb.next = 0
	var chute := watch.sniper.chute
	if chute:
		chute.jumps = 0
		chute.goal = GOAL
		if chute.pack:
			chute.lay(chute.roof_at)
	story._dressed = false
	story.lay_again()


func _place_guards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2310
	var many: Array = Config.value("d23_roofs", "guards")
	for i in ROUTE.size():
		var house: int = ROUTE[i]
		var r := D22Plan.rect(house).grow(-1.0)
		if i == 0:  # not where he comes down
			r.size.x -= 11.0
		var n := watch.guards.size()
		for k in int(many[i]):
			watch._add(rng, house, D22Routes.level_of(top(i)), r, k % 3 == 1)
			if k % 4 == 3:
				await get_tree().process_frame
		men.append_array(watch.guards.slice(n))


## Vikram and Sameer come to Arjun and Kiran; everybody has a gun, and trails in the colour of his suit.
func _friends() -> void:
	for i in 4:
		if not story.mates.any(func(m: D22Mate) -> bool: return m.who == i):
			var m := D22Mate.new()
			story.add_child(m)
			m.make(story, i)
			m.position = walk.at
			story._join(m)
	for m in story.mates:
		m.take_gun()
		_wait[m] = randf_range(1.5, 1.0 + _f("friend_every"))
		if bool(Config.value("d22_streak", "enabled")):
			var s := D22Streak.on(m, m.rig, _fast.bind(m), _f("streak_light"))
			(s.material_override as ShaderMaterial).set_shader_parameter("colour", colour(m.who))


func _fast(m: D22Mate) -> bool:
	return m._speed > 6.2 or String(m.rig.anim.assigned_animation).begins_with("pk/") and m.rig.anim.is_playing()


static func colour(who: int) -> Color:
	var c: Color = Config.value("d19_friends", "suits")[who]
	return Color.from_hsv(c.h, c.s, maxf(c.v, 0.62))


func _arm() -> void:
	var p := watch.pistol
	if p == null:
		return
	p.take(false)
	_fill()


func _fill() -> void:
	var p := watch.pistol
	if p and p.has:
		p.loaded = maxi(p.loaded, int(D22Pistol._f("magazine")))
		p.spare = int(Config.value("d23_roofs", "spare"))


## [who, words]; who is not there says nothing.
func _says(key: String) -> void:
	for l: Array in Config.value("d23_roofs", key):
		watch.sniper.say("%s:  %s" % [l[0], l[1]])
		await get_tree().create_timer(2.4, false).timeout


# --- the friends in a fight (D22Story._with_the_gun, D22Mate._show) ------------------------------------------------------------------

func target(m: D22Mate) -> D22Sentry:
	if watch.shootout == null:
		return null
	var best: D22Sentry = null
	for e: D22Shootout.Man in watch.shootout.men:
		if is_instance_valid(e.g) and e.g.alive() and not e.g.held and (best == null or e.g.position.distance_to(m.position) < best.position.distance_to(m.position)):
			best = e.g
	return best


func shoot(delta: float) -> void:
	if watch.shootout == null:
		return
	for m in story.mates:
		_wait[m] -= delta
		var close := _at_him()
		if close:  # somebody stands right before Player 1: that one first
			_wait[m] = minf(_wait[m], _f("friend_soon") * (1.0 + 0.5 * m.number))
		if _wait[m] > 0.0 or m.gun == null or m.scripted or m._copying or not m._path.is_empty():
			continue
		_wait[m] = _f("friend_every") * randf_range(0.7, 1.35)
		var eye := m.position + Vector3.UP * 1.45
		var list: Array[D22Sentry] = []
		for e: D22Shootout.Man in watch.shootout.men:
			if is_instance_valid(e.g) and e.g.alive() and not e.g.held and watch.ray(eye, e.g.position + Vector3.UP * 1.3).is_empty():
				list.append(e.g)
		if list.is_empty():
			_wait[m] = 0.6
			continue
		var g: D22Sentry = close if close and close in list else list.pick_random()
		if randf() < _f("friend_hits") * (2.0 if g == close else 1.0):
			story._shoot(m, g)
		else:
			story._miss(m, g)


## A guard within arm's reach of Player 1.
func _at_him() -> D22Sentry:
	for e: D22Shootout.Man in watch.shootout.men:
		if is_instance_valid(e.g) and e.g.alive() and not e.g.held and e.g.position.distance_to(walk.at) < 2.6:
			return e.g
	return null


## His parachute in the colour of his suit.
static func tint(wing: MeshInstance3D, who: int) -> void:
	var m: StandardMaterial3D = wing.mesh.surface_get_material(0).duplicate()
	m.albedo_color = colour(who).darkened(0.25)
	wing.set_surface_override_material(0, m)


# --- the way -----------------------------------------------------------------------------------------------------------------------------

## Where he leaves roof `i` of ROUTE: [place, direction].
static func edge(i: int) -> Array:
	var house: int = ROUTE[i]
	if i + 1 < ROUTE.size():
		for j: Array in D22Plan.JUMPS:
			for q: int in [0, 2]:
				if j[q] == house and j[2 - q] == ROUTE[i + 1]:
					var e := D22Plan.on_side(house, j[q + 1], j[4])
					return [e[0] + Vector3.UP * top(i), e[1]]
	var e := D22Plan.on_side(house, "E", 44.0)
	return [e[0] + Vector3.UP * top(i), e[1]]


func _make_mark() -> void:
	var s := D18Shapes.new()
	for k in 3:
		s.box("m", Vector3(0.75, 0.13, 0.13), Vector3(-0.25, 0, k * 0.5 - 0.5), Basis(Vector3.UP, 0.8))
		s.box("m", Vector3(0.75, 0.13, 0.13), Vector3(0.25, 0, k * 0.5 - 0.5), Basis(Vector3.UP, -0.8))      # (Draft 28: their points to -z, they pointed backwards)
	var glow := D18Shapes.material(Color(1.0, 0.78, 0.2), 0.5, 0.0, 3.0).duplicate() as StandardMaterial3D
	glow.no_depth_test = true
	var m := MeshInstance3D.new()
	m.mesh = s.mesh({"m": glow})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark = Node3D.new()
	m.rotation.x = 0.95  # (tilted up: from behind one sees that they are arrows)
	_mark.add_child(m)
	add_child(_mark)
	# The light over the place outside, once a parachute is on his back.
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 2.4
	c.bottom_radius = 2.4
	c.height = 70.0
	c.cap_top = false
	c.cap_bottom = false
	_beam.mesh = c
	var b := StandardMaterial3D.new()
	b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	b.cull_mode = BaseMaterial3D.CULL_DISABLED
	b.albedo_color = Color(0.25, 0.75, 1.0, 0.09)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.45), Color(1, 1, 1, 1)])
	var fade := GradientTexture2D.new()
	fade.gradient = g
	fade.width = 4
	fade.height = 64
	fade.fill_to = Vector2(0, 1)
	b.albedo_texture = fade  # (thin at the top)
	_beam.material_override = b
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position = GOAL + Vector3.UP * 35.0
	_beam.visible = false
	add_child(_beam)


func _process(delta: float) -> void:
	if not running or leaving:
		return
	_t += delta
	var p := walk.at
	var chute := watch.sniper.chute
	_beam.visible = chute != null and chute.worn
	if chute and chute.auto:
		_leave()
		return
	for i in range(at + 1, ROUTE.size()):
		if absf(p.y - top(i)) < 0.6 and D22Plan.rect(ROUTE[i]).has_point(Vector2(p.x, p.z)):
			_reach(i)
	if _safe and not walk.busy and walk.body.is_on_floor():
		_safe = false
		watch.safe = {"at": p, "yaw": walk.yaw}
	var up := p.y > 14.0
	var e := edge(at)
	var q: Vector3 = e[0] - e[1] * 1.6
	if at == ROUTE.size() - 1 and p.y < top(at) - 1.0 and not up:  # down from the last one: to the foot of the tower
		q = D22Climb.start(0)
		e = [q, D22Climb.heading(0)]
	_mark.visible = not up and not walk.busy and q.distance_to(p) > 2.0
	_mark.position = q + Vector3.UP * 1.5 + e[1] * (0.35 * sin(_t * 4.0))
	_mark.rotation.y = atan2(-e[1].x, -e[1].z)
	_mark.scale = Vector3.ONE * clampf(q.distance_to(walk.cam.position) / 12.0, 1.0, 3.5)
	_look -= delta
	_calm -= delta
	if _look <= 0.0:
		_look = 0.4
		_alarm(p)


## They know that he comes: all of them awake, and whoever has him before him shoots.
func _alarm(p: Vector3) -> void:
	for g in men:
		if g.alive():
			g.careful = 60.0
	if _calm > 0.0 or watch.blind or watch.shootout or watch.arena or walk.busy or walk.flying or not walk.body.is_on_floor():
		return
	for g in watch.nearest(p, _f("sight")):
		if g in men and absf(g.position.y - p.y) < 1.0 and watch.ray(g.eye(), p + Vector3.UP * 1.3).is_empty():
			_calm = 2.0
			watch.spotted(g)
			return


func _reach(i: int) -> void:
	at = i
	_safe = true
	_calm = 1.0
	_fill()  # (his friends give him theirs)
	print("[D23Roofs] roof %d of %d, %d guards left (d23_roofs.gd _reach)" % [i + 1, ROUTE.size(), men.filter(func(g: D22Sentry) -> bool: return g.alive()).size()])
	if i == ROUTE.size() - 1:
		_says("lines_last")
	else:
		watch.sniper.say(_s("hint_ammo"))


# --- away ------------------------------------------------------------------------------------------------------------------------------------

## All five glide out of the palace; the camera stays behind and looks after them.
func _leave() -> void:
	leaving = true
	watch.blind = true
	_mark.visible = false
	print("[D23Roofs] they glide out (d23_roofs.gd _leave; [d23_roofs] out_seconds, end_seconds)")
	await get_tree().create_timer(_f("out_seconds"), false).timeout
	var cam := walk.cam
	walk.filmed = true
	_beam.visible = false
	for c: Node in walk.ui.get_children():
		if c is CanvasItem:
			c.visible = false
	var d := walk.facing
	var spot := walk.at - d * 13.0 + Vector3.UP * 6.0 + d.cross(Vector3.UP) * 5.0
	var from := cam.global_transform
	var film := create_tween()
	film.tween_method(func(k: float) -> void:
		var eye := from.origin.lerp(spot + d * 14.0 * k, smoothstep(0.0, 0.3, k))
		cam.global_transform = from.interpolate_with(Transform3D(Basis.looking_at((walk.at + Vector3.UP * 1.5 - eye).normalized()), eye), smoothstep(0.0, 0.25, k))
		cam.fov = lerpf(cam.fov, 50.0, 0.03), 0.0, 1.0, 9.0)
	await get_tree().create_timer(4.2, false).timeout
	_title()


func _title() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var dark := ColorRect.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.color = Color.BLACK
	dark.modulate.a = 0.0
	layer.add_child(dark)
	var words: Array = []
	for e: Array in [[story._s("end_title"), 72, 0.0], [str(Config.value("d24_island", "tap")) if D24Scene.on() else _s("again"), 26, 190.0]]:
		var l := Label.new()
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.offset_top = e[2]
		l.text = e[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", e[1])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.modulate.a = 0.0
		layer.add_child(l)
		words.append(l)
	AudioCues.play("counter_success", 0.6)
	var tw := create_tween()
	tw.tween_property(words[0], "modulate:a", 1.0, 0.8)
	tw.tween_interval(1.6)
	tw.tween_property(dark, "modulate:a", 1.0, 1.4)
	tw.tween_interval(_f("end_seconds"))
	tw.tween_property(words[1], "modulate:a", 0.7, 0.6)
	await tw.finished
	AudioCues.stop("sc_wind")
	watch.sniper.chute.set_physics_process(false)
	story.set_physics_process(false)
	walk.process_mode = Node.PROCESS_MODE_DISABLED
	story.finished.emit()
	print("[D23Roofs] over (d23_roofs.gd _title)")
	dark.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed:
			D17GameSpeed.reset()
			AudioCues.stop_all()
			if D24Scene.on():  # Draft 24: they come down in the town
				D24Scene.go(get_tree())
			else:
				D22Swap.again(get_tree()))

class_name D22Sniper
extends Node3D
## Draft 22: the sniper on the tower and his rifle. The searchlight and the red line of his gun, his
## shots at Player 1, Player 1's health outside of fights. After he is down: F takes the rifle, F looks
## through it, F shoots (8 bullets, silent, one is enough), SPACE lowers it. It is too big to climb
## with: when he climbs or jumps down it stays on the roof, with the bullets that are left.
## Numbers: [d22_sniper]; the tower: D22Tower.

signal shot(at_guard: D22Sentry)   # Player 1 with the rifle; null = missed

var watch: D22Watch
var walk: D22Walk
var man: D22SniperMan
var carrying := false
var bullets := 8
var rifle: Node3D        # lying on the roof (null: nobody has dropped it yet)
var dropped := 0
var tough := 1.0         # Player 1 takes so many times as much (D23Roofs: the syringe)

var chute: D22Chute

var _hand: Node3D
var _pool: MeshInstance3D
var _beam: MeshInstance3D
var _laser: MeshInstance3D
var _laser_mat: StandardMaterial3D
var _scope: ColorRect
var _scope_mat := ShaderMaterial.new()
var _hurt: ColorRect
var _bar: Control
var _since_hit := 99.0
var _yaw := 0.0
var _pitch := 0.0
var _kick := 0.0
var _wait := 0.0
var _exposure := 1.0
var scope: D42Scope      # Draft 42 (null: black round the glass)
var _fov := 30.0
var _far_t := 0.0
var _cross: Control      # where the scope would look, while he only carries the rifle
var _cross_at := Vector2.INF
var _down := false
var _target: D22Sentry
var _last_top := Vector3.ZERO

static var _rifle_mesh: Mesh


static func _f(key: String) -> float:
	return float(Config.value("d22_sniper", key))


static func _t(key: String) -> String:
	return str(Config.value("d22_sniper", key))


static func allowed() -> bool:
	return Config.has_value("d22_sniper", "enabled") and bool(Config.value("d22_sniper", "enabled"))


func height() -> float:
	return D22Tower.top()


func roof() -> Rect2:
	return D22Tower.roof()


func on_top(p: Vector3) -> bool:
	return p.y > height() - 0.4 and roof().grow(0.6).has_point(Vector2(p.x, p.z))


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	bullets = int(_f("bullets"))
	man = D22SniperMan.new()
	watch.add_child(man)
	man.begin(watch)
	man.visible = false
	watch.guards.append(man)
	walk.enemies.append(man)
	walk.acting.connect(_on_act)
	walk.fell.connect(_fall.bind("fell_text"))
	_make_light()
	_make_screen()
	if D22Chute.allowed():
		chute = D22Chute.new()
		add_child(chute)
		chute.begin(self)
		walk.chute = chute


# --- the light -------------------------------------------------------------------------------------------------------------

func _make_light() -> void:
	var disc := PlaneMesh.new()
	disc.size = Vector2(2, 2)
	_pool = MeshInstance3D.new()
	_pool.mesh = disc
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = false
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.7, 0.86, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = t
	m.albedo_color = Color(0.75, 0.88, 1.0, _f("light"))
	_pool.material_override = m
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool)
	_beam = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var p: Array = []
		for k in 2:
			var a := TAU * (i + k) / 20.0
			var d := Vector3(cos(a), sin(a), 0)
			p.append([d * 0.03, d, 1.0])
			p.append([d - Vector3(0, 0, 1), d, 0.12])
		for j: int in [0, 1, 2, 2, 1, 3]:
			st.set_color(Color(1, 1, 1, p[j][2]))
			st.set_normal(p[j][1])
			st.add_vertex(p[j][0])
	_beam.mesh = st.commit()
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/d22_shaft.gdshader")
	s.set_shader_parameter("color", Color(0.75, 0.88, 1.0))
	s.set_shader_parameter("strength", _f("haze"))
	s.set_shader_parameter("soft", 1.6)
	_beam.material_override = s
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_laser = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1, 1, 1)
	_laser.mesh = b
	_laser_mat = StandardMaterial3D.new()
	_laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_laser_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_laser_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_laser_mat.albedo_color = Color(1.0, 0.08, 0.05, 0.5)
	_laser.material_override = _laser_mat
	_laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_laser)


## 0 .. 1: how much of his searchlight falls on `p`.
func shine(p: Vector3) -> float:
	if man == null or not man.alive() or man.held or _pool == null or not _pool.visible:
		return 0.0
	var g := man.gun()
	var on_line := (p + Vector3.UP * 0.8 - g)
	var way := (man.spot - g)
	if way.length() < 1.0:
		return 0.0
	var off := (on_line - way.normalized() * on_line.dot(way.normalized())).length()
	return 1.0 - smoothstep(_f("light_radius") * 0.85, _f("light_radius"), off)


func _process(delta: float) -> void:
	if man == null or walk.ui == null:
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_wait = maxf(_wait - real, 0.0)
	_show_light()
	_mind_health(delta)
	if walk.scoped:
		_look_through(real)
	else:
		_show_cross()
	if not walk.scoped and carrying:
		if on_top(walk.at):
			_last_top = walk.at
		elif walk.at.y < height() - 0.6:
			_drop()


func _show_light() -> void:
	var live := man.alive() and not man.held and man.mode != D22Sentry.Mode.SEEN
	for n: Node3D in [_pool, _beam, _laser]:
		n.visible = live and not walk.scoped
	if not live:
		return
	var g := man.gun()
	var to := man.spot + Vector3.UP * 0.8
	var way := (to - g).normalized()
	var h := watch.ray(g + way * 1.5, g + way * 190.0)
	var end: Vector3 = h["position"] if not h.is_empty() else g + way * 190.0
	var up: Vector3 = h["normal"] if not h.is_empty() else Vector3.UP
	var r := _f("light_radius")
	var far := g.distance_to(end)
	var side := Vector3.RIGHT if absf(up.y) > 0.7 else Vector3.UP
	_pool.position = end + up * 0.05
	_pool.basis = Basis(side, up, side.cross(up)).orthonormalized().scaled(Vector3.ONE * r)
	_beam.position = g
	_beam.basis = Basis.looking_at(way) * Basis.from_scale(Vector3(r, r, far))
	var a := clampf(man.aim, 0.0, 1.0)
	var following: bool = man.eye_mode == D22SniperMan.Eye.FOLLOW
	_laser.visible = following
	if following:
		var at := walk.at + Vector3.UP * 1.1
		var mid := (g + at) / 2
		var thick := 0.012 + 0.03 * a
		_laser.position = mid
		_laser.basis = Basis.looking_at((at - g).normalized()) * Basis.from_scale(Vector3(thick, thick, g.distance_to(at)))
		_laser_mat.albedo_color.a = 0.35 + 0.6 * a


# --- his shots at Player 1, and Player 1's health ----------------------------------------------------------------------------------

func shoot_player() -> void:
	AudioCues.play("pool_boom", 1.5)
	print("[D22Sniper] shot at Player 1 at %s (d22_sniper.gd; [d22_sniper] aim_seconds, damage)" % str(walk.at.snapped(Vector3.ONE * 0.1)))
	if walk.dodge and watch.palace:
		for g in watch.guards:
			if g is D22SniperMan:
				walk.dodge.shot(g, (g as D22SniperMan).gun(), (g as D22SniperMan).gun, 1.0, _f("damage"), walk.cover.on, func() -> void: pass)
				return
	hurt(_f("damage"))


func hurt(much: float, text := "lost_text") -> void:
	if _down:
		return
	_since_hit = 0.0
	walk.health = maxf(walk.health - much / tough, 0.0)
	AudioCues.play("player_hurt")
	walk.jolt(0.3, 4.0)
	if walk.dodge and text == "struck_text":
		walk.dodge.struck()
	_hurt.modulate.a = 1.0
	if walk.health <= 0.0:
		_fall(text)


func _mind_health(delta: float) -> void:
	_since_hit += delta
	if _since_hit > _f("heal_after") and not _down:
		walk.health = minf(walk.health + _f("heal") * tough * delta, 1.0)
	var red := D22Dodge._f("visible") if walk.dodge and not walk.dodge.shows_bar() else 0.45
	_hurt.modulate.a = maxf(move_toward(_hurt.modulate.a, 0.0, delta * 1.2), 0.75 * (1.0 - walk.health) if walk.health < red else 0.0)
	_bar.visible = walk.health < 1.0 and (walk.dodge == null or walk.dodge.shows_bar())
	_bar.queue_redraw()


func _fall(text := "lost_text") -> void:
	if _down:
		return
	_down = true
	walk.busy = true
	if walk.gun:
		walk.gun.drop_all()
	walk.cover.leave()
	AudioCues.play("player_death")
	D19Moves.give(walk.rig)
	var shot := walk.dodge != null and walk.dodge.in_head
	if shot:
		D22Rush.give(walk.rig)
		walk.rig.play("rush/v_die", 1.0, 0.05)
	else:
		walk.rig.play("hg/choked", 1.6, 1.0)
	walk.hint.text = _t(text)
	await get_tree().create_timer(1.8).timeout
	var dark := ColorRect.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0, 0, 0, 0)
	walk.ui.add_child(dark)
	var tw := create_tween()
	tw.tween_property(dark, "color:a", 1.0, 0.4)
	await tw.finished
	if watch.first and watch.first.goes_back():  # in the middle of a hint: only back to where it began
		watch.first.put_back()
	else:
		for g in watch.guards:
			if g.alive():
				g.reset()
		walk.health = 1.0
		walk.put(watch.safe["at"], watch.safe["yaw"])
	walk.hint.text = ""
	_down = false
	if walk.dodge:
		walk.dodge.explain()
	tw = create_tween()
	tw.tween_property(dark, "color:a", 0.0, 0.5)
	tw.tween_callback(dark.queue_free)


# --- the rifle ----------------------------------------------------------------------------------------------------------------------------

static func _mesh() -> Mesh:
	if _rifle_mesh == null:
		var s := D18Shapes.new()
		s.box("dark", Vector3(0.05, 0.085, 0.46), Vector3(0, 0, -0.1))
		s.cyl("steel", 0.015, 0.75, Vector3(0, 0.015, -0.7), "z", 8)
		s.cyl("dark", 0.03, 0.26, Vector3(0, 0.015, -1.16), "z", 10)  # silencer
		s.box("wood", Vector3(0.045, 0.11, 0.36), Vector3(0, -0.035, 0.28), Basis(Vector3.RIGHT, 0.1))
		s.box("dark", Vector3(0.035, 0.12, 0.045), Vector3(0, -0.09, 0.05), Basis(Vector3.RIGHT, 0.3))
		s.box("dark", Vector3(0.03, 0.11, 0.07), Vector3(0, -0.09, -0.14))
		s.cyl("steel", 0.032, 0.34, Vector3(0, 0.095, -0.06), "z", 10)
		s.cyl("dark", 0.04, 0.07, Vector3(0, 0.095, -0.25), "z", 10)
		for x: float in [-0.12, 0.12]:
			s.box("steel", Vector3(0.012, 0.24, 0.012), Vector3(x * 0.6, -0.11, -0.52), Basis(Vector3.BACK, x * 3.0))
		_rifle_mesh = s.mesh({"steel": D18Shapes.material(Color(0.25, 0.26, 0.29), 0.3, 0.5, 0.08), "dark": D18Shapes.material(Color(0.05, 0.05, 0.055), 0.5), "wood": D18Shapes.material(Color(0.24, 0.13, 0.06), 0.7)})
	return _rifle_mesh


## Into the right hand of `rig`, along his lower arm.
static func give_rifle(rig: D4Rig) -> Node3D:
	var m := MeshInstance3D.new()
	m.name = "Rifle"
	m.mesh = _mesh()
	var hand: BoneAttachment3D = rig.joints["r_wrist"]
	hand.add_child(m)
	var wrist := rig._rest("RightHand")
	var dir := (wrist - rig._rest("RightForeArm")).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.8 else Vector3.BACK
	m.transform = rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(hand.bone_name)).affine_inverse() * Transform3D(Basis.looking_at(dir, up), wrist + dir * 0.09 + up * 0.06)
	return m


## It lies on the roof at `p`.
func _lay(p: Vector3) -> void:
	if rifle == null:
		rifle = MeshInstance3D.new()
		(rifle as MeshInstance3D).mesh = _mesh()
		add_child(rifle)
		var glow := ring()
		glow.name = "Glow"
		add_child(glow)
	p = on_roof(p)
	rifle.position = p + Vector3.UP * 0.06
	rifle.basis = Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI / 2)
	rifle.visible = true
	var glow_: Node3D = get_node("Glow")
	glow_.position = p + Vector3.UP * 0.03
	glow_.visible = bullets > 0


## A golden ring round what can be picked up.
func ring() -> MeshInstance3D:
	var glow := MeshInstance3D.new()
	var q := TorusMesh.new()
	q.inner_radius = 0.62
	q.outer_radius = 0.66
	q.ring_segments = 6
	glow.mesh = q
	glow.material_override = D18Shapes.material(Color(1.0, 0.8, 0.25), 0.5, 0.0, 3.0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glow


## The place on the roof nearest to `p`, clear of the low wall.
func on_roof(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, roof().position.x + 0.8, roof().end.x - 0.8), height(), clampf(p.z, roof().position.y + 0.8, roof().end.y - 0.8))


func say(s: String) -> void:
	walk.hint.text = s
	_forget_hint()


## What the red button would do for him up here; "" = nothing.
func offer() -> String:
	if walk.scoped:
		return _t("text_shoot") % bullets
	if walk.dive and walk.dive.can_glide():
		return chute.goal_text()
	if man and not man.alive() and rifle == null and not man.held:
		var along := D22Tower.way_out(man.post).cross(Vector3.UP)  # one on each side of him
		_lay(man.position + along * 1.0)
		if chute:
			chute.lay(man.position - along * 1.1)
		if man.rig:
			for named: String in ["Rifle", "Pack"]:
				var g := man.rig.find_child(named, true, false)
				if g:
					g.queue_free()
	if _chute_first():
		return str(Config.value("d22_chute", "text_take"))
	if carrying:
		return _t("text_aim") if on_top(walk.at) and not walk.busy else ""
	if rifle and rifle.visible and on_top(walk.at) and rifle.position.distance_to(walk.at) < 1.7:
		return _t("text_take")
	return ""


## The parachute lies nearer than the rifle.
func _chute_first() -> bool:
	if chute == null or walk.busy:
		return false
	var to_gun := rifle.position.distance_to(walk.at) if rifle and rifle.visible else INF
	return chute.far() < minf(1.7, to_gun)


## True: the button was for the rifle or the parachute.
func press() -> bool:
	if walk.scoped:
		_fire()
		return true
	if walk.dive and walk.dive.can_glide():
		chute.to_lake()
		return true
	if offer() == "" or walk.busy:
		return false
	if _chute_first():
		chute.wear()
	elif not carrying:
		_pick()
	else:
		_raise()
	return true


func _pick() -> void:
	carrying = true
	rifle.visible = false
	get_node("Glow").visible = false
	_hand = give_rifle(walk.rig)
	watch.palace.shape_light(walk.rig)
	AudioCues.play("stick_take", 0.7)
	if watch.pistol:
		watch.pistol.show_reload("rifle", _hand, D22Reload._f("rifle_quick"))
	else:
		D22Reload.of(walk.rig).start("rifle", _hand, D22Reload._f("rifle_quick"))
	walk.hint.text = _t("hint_taken") % bullets if bullets > 0 else _t("hint_empty")
	_forget_hint()


func _on_act(a: Dictionary) -> void:
	if not carrying:
		return
	var down: bool = a.get("kind", "") == "chute" or a.get("kind", "") == "ladder" and not a["up"] or a.has("to") and (a["to"] as Vector3).y < height() - 0.6
	if down:
		_drop()


## Too big to climb with.
func _drop() -> void:
	carrying = false
	dropped += 1
	if _hand:
		D22Reload.of(walk.rig).stop()
		_hand.queue_free()
		_hand = null
	_lay(walk.at if on_top(walk.at) else _last_top)
	AudioCues.play("stick_block", 0.6)
	walk.hint.text = _t("hint_dropped")
	_forget_hint()
	print("[D22Sniper] rifle left on the roof, %d bullets (d22_sniper.gd _drop)" % bullets)


func _forget_hint() -> void:
	var s := walk.hint.text
	await get_tree().create_timer(4.0).timeout
	if walk.hint.text == s:
		walk.hint.text = ""


# --- through the scope ------------------------------------------------------------------------------------------------------------------------

func scoped() -> bool:
	return walk != null and walk.scoped


func _make_screen() -> void:
	_scope_mat.shader = load("res://shaders/d22_scope.gdshader")
	_scope = ColorRect.new()
	_scope.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scope.material = _scope_mat
	_scope.visible = false
	walk.ui.add_child(_scope)
	walk.ui.move_child(_scope, 0)
	if D42Scope.allowed():
		scope = D42Scope.new()
		walk.ui.add_child(scope)
		walk.ui.move_child(scope, 0)
		_cross = Control.new()
		_cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.draw.connect(func() -> void:
			if _cross_at != Vector2.INF:
				D42Scope.cross(_cross, _cross_at, _target != null))
		walk.ui.add_child(_cross)
		walk.ui.move_child(_cross, 0)
	_hurt = ColorRect.new()
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d22_hurt.gdshader")
	_hurt.material = m
	_hurt.modulate.a = 0.0
	walk.ui.add_child(_hurt)
	walk.ui.move_child(_hurt, 0)
	_bar = Control.new()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(func() -> void:
		_bar.draw_rect(Rect2(-160, -142, 320, 14), Color(0, 0, 0, 0.6))
		_bar.draw_rect(Rect2(-158, -140, 316 * walk.health, 10), Color(0.9, 0.2, 0.15) if walk.health < 0.4 else Color(0.85, 0.85, 0.8)))
	walk.ui.add_child(_bar)
	walk._touch.look_dragged.connect(_turn)


func _raise() -> void:
	D22Reload.of(walk.rig).stop()
	if walk.gun:
		walk.gun.drop_all()
	walk.cover.leave()
	walk.busy = true
	walk.scoped = true
	walk.running = false
	_yaw = walk.yaw
	_pitch = minf(walk.pitch, deg_to_rad(-12.0))
	walk.rig.visible = false
	_exposure = walk.cam.environment.tonemap_exposure
	if scope == null:
		walk.cam.environment.tonemap_exposure = _exposure * _f("scope_bright")
	walk._act_text.text = _t("text_lower")
	walk._act.modulate.a = 1.0
	if not walk._act.pressed.is_connected(lower):
		walk._act.pressed.connect(lower)
	_scope.visible = true
	if scope:
		_scope.self_modulate.a = 0.0      # (still says whether he looks through it)
		_scope.material = null
		_fov = walk.cam.fov * 0.4
		scope.open("rifle", walk.cam, _exposure * _f("scope_bright"))
	for c: Control in [walk._run, walk.cover._button, walk._touch]:
		if c:
			c.self_modulate.a = 0.0
			c.modulate.a = 0.0
	AudioCues.play("fin_joint_crack", 1.5)


func lower() -> void:
	if not walk.scoped or not _scope.visible or _wait > 0.0 and _wait > _f("reload_own") - 0.3 or _filming():
		return
	_scope.visible = false
	if scope:
		scope.close()
	for c: Control in [walk._run, walk.cover._button, walk._touch]:
		if c:
			c.self_modulate.a = 1.0
			c.modulate.a = 1.0
	walk.cam.environment.tonemap_exposure = _exposure
	walk.yaw = _yaw
	walk.pitch = deg_to_rad(D22Walk._c("tilt"))
	walk.rig.visible = true
	walk.lights_at = Vector3.INF
	walk.facing = Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	walk.rig.rotation.y = _yaw
	walk.cam.near = 0.08
	walk.scoped = false
	walk.busy = false


func _turn(d: Vector2) -> void:
	if walk.scoped and not _filming():
		_yaw -= d.x * _f("drag")
		_pitch = clampf(_pitch - d.y * _f("drag"), deg_to_rad(-70.0), deg_to_rad(20.0))


func way() -> Vector3:
	return Basis.from_euler(Vector3(_pitch, _yaw, 0)) * Vector3.FORWARD


func eye_at() -> Vector3:
	# From the low wall on the side he looks to, so that it is never in the picture.
	var f := Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	var c := D22Tower.AT + Vector3.UP * (height() + 1.7)
	var k := (D22Tower.OUT + 0.3) / maxf(absf(f.x), absf(f.z))
	var from := Vector3(walk.at.x, c.y, walk.at.z)
	var r := D22Tower.OUT + 0.3
	var t := INF
	if absf(f.x) > 0.01:
		t = minf(t, (signf(f.x) * r - (from.x - c.x)) / f.x)
	if absf(f.z) > 0.01:
		t = minf(t, (signf(f.z) * r - (from.z - c.z)) / f.z)
	return from + f * clampf(t, 0.0, k * 2.0)


func _look_through(real: float) -> void:
	if _scope == null or not _scope.visible:
		return
	if walk.keyboard:
		var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		_turn(v * real * 260.0)
	var w := Time.get_ticks_msec() * 0.001
	var sway := Vector2(sin(w * 0.9), sin(w * 1.3 + 1.0)) * _f("sway") * 0.001
	_kick = move_toward(_kick, 0.0, real * 0.12)
	var cam := walk.cam
	cam.near = 0.3
	cam.position = eye_at()
	cam.basis = Basis.from_euler(Vector3(_pitch + sway.y + _kick, _yaw + sway.x, 0))
	cam.fov = lerpf(cam.fov, D42Scope.n("tower_fov") if scope else _f("fov"), 1.0 - exp(-14.0 * real))
	var h := watch.ray(cam.position, cam.position + way() * 190.0)
	walk.lights_at = h["position"] if not h.is_empty() else cam.position + way() * 60.0
	watch.palace.rim.basis = Basis.from_euler(Vector3(deg_to_rad(-14.0), _yaw + 1.9, 0))
	_target = _in_cross()
	_scope_mat.set_shader_parameter("hot", 1.0 if _target else 0.0)
	if scope:
		_fov = lerpf(_fov, _f("fov"), 1.0 - exp(-14.0 * real))
		scope.far_ = cam.position.distance_to(_target.position) if _target else 0.0 if h.is_empty() else cam.position.distance_to(h["position"])
		scope.follow(cam, _fov, _target != null)
		_cross_at = Vector2.INF
		_cross.queue_redraw()


func _filming() -> bool:
	return watch.pistol != null and watch.pistol.bullet != null and watch.pistol.bullet.on


## Draft 42: while he stands up there with the rifle a small cross shows where the scope will look when he aims (as `_raise`, `eye_at`).
func _show_cross() -> void:
	if scope == null or walk.scoped:
		return
	var was := _cross_at
	_cross_at = Vector2.INF
	_target = null
	if carrying and on_top(walk.at) and not walk.busy and not walk.filmed and walk.ui.visible:
		_yaw = walk.yaw
		_pitch = minf(walk.pitch, deg_to_rad(-12.0))
		var from := eye_at()
		var h := watch.ray(from, from + way() * 190.0)
		var p: Vector3 = watch.to_global(h["position"] if not h.is_empty() else from + way() * 120.0)
		if not walk.cam.is_position_behind(p):
			_cross_at = walk.cam.unproject_position(p)
			_target = _in_cross_from(from, way())
	if was != Vector2.INF or _cross_at != Vector2.INF:
		_cross.queue_redraw()


## Shown while he looks through it: whoever is in the picture.
func in_scope(p: Vector3) -> bool:
	var to := p + Vector3.UP - walk.cam.position
	return to.length() < 200.0 and to.normalized().dot(way()) > cos(deg_to_rad(_f("fov") * 1.3))


## The guard the cross is on (or nearly), nothing between.
func _in_cross() -> D22Sentry:
	return _in_cross_from(walk.cam.position, -walk.cam.basis.z)


func _in_cross_from(a: Vector3, d: Vector3) -> D22Sentry:
	var best: D22Sentry = null
	var least := _f("help")
	for g in watch.guards:
		if not g.alive() or not g.shown or g.held:
			continue
		var seat := 0.55 if g.doing() in D22Doings.SITTING else 0.0
		for h: float in [0.7, 1.15, 1.6 - seat]:
			var to := g.position + Vector3.UP * h - a
			var off := (to - d * to.dot(d)).length()
			if to.dot(d) > 0.0 and off < least and watch.ray(a, g.position + Vector3.UP * h).is_empty():
				least = off
				best = g
	return best


func _fire() -> void:
	if _wait > 0.0 or _filming():
		return
	if bullets <= 0:
		AudioCues.play("choice_tick", 0.5)
		walk.hint.text = _t("hint_empty")
		_forget_hint()
		return
	bullets -= 1
	_wait = _f("reload_own")
	_target = _in_cross()
	_kick = 0.02
	AudioCues.play("sc_blowoff_1", 1.7)
	var g := _target
	shot.emit(g)
	if g == null:
		var h := watch.ray(walk.cam.position, walk.cam.position - walk.cam.basis.z * 200.0)
		if not h.is_empty():
			watch.palace.shot_at(h["position"])
			watch.hear(h["position"], _f("miss_heard"))
		return
	print("[D22Sniper] %s shot from %d m, %d bullets left" % [g.name, int(g.position.distance_to(walk.at)), bullets])
	g.held = true
	g._icon.visible = false
	g._torch.visible = false
	D22Doings.hold(g.rig, "")
	g.rig.anim.speed_scale = 1.0
	if scope and watch.pistol and watch.pistol.bullet:      # Draft 42: bullet time
		var from := walk.cam.global_position
		var along := -walk.cam.global_basis.z
		var head := D42Scope.in_head(g.rig, from, along)
		if D42Scope.slow(head):
			var b := watch.pistol.bullet
			b.chest = not head
			await b.fly(walk.cam.position - walk.cam.basis.z, watch.to_local(D28Head.mid(g.rig)) if head else g.position + Vector3.UP * 1.15, g.rig)
			b.chest = false
			if not is_instance_valid(g):
				return
	AudioCues.play("hit_cloth", 0.6)
	g.rig.play("hg/choked", 2.6, 1.05)
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(g) and g.held:
		g.put_down()
		g.rig.play("hg/asleep")


func _unhandled_input(event: InputEvent) -> void:
	if walk == null or not walk.scoped or not walk.keyboard:
		return
	if event is InputEventKey and event.pressed and not event.echo and ((event as InputEventKey).physical_keycode == KEY_SPACE or event.is_action_pressed("block")):
		lower()
		get_viewport().set_input_as_handled()

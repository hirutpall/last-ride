class_name D20Feel
extends Node3D
## Draft 20: how hand-to-hand fighting feels on the roof, after the designer's fight
## video. What the video does, and what does it here ([d20_feel]):
##  - a blow every 0.25 to 0.4 s, long steps in    -> `pace` (his strikes) and `push`
##  - far men are reached in one white streak       -> `lunge_pace`, dust, a ring, a
##    with dust and a ring, a blue ghost stays         ghost of him where he started
##  - the man hit turns red for a tenth of a second -> `flash_*` (an overlay)
##  - a star of long yellow spikes at the fist,     -> `star_*`; white with a ring for
##    pale blue sparks fly on behind him               the stick (stick video)
##  - the last blow throws a man metres away        -> `throw`
##  - the picture jumps in, streaks from the middle -> `zoom_*`, `streak_*`
## The rooftop fight has it, and (designer) the yard fight too: D5Session.upgrade().
##   var f := D20Feel.new(); add_child(f); f.watch(fight, camera)

const STREAK := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 middle = vec2(0.5);
uniform float power = 0.0;
void fragment() {
	vec2 way = SCREEN_UV - middle;
	float edge = smoothstep(0.12, 0.7, length(way));
	vec3 c = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		c += texture(screen, SCREEN_UV - way * power * edge * float(i) / 6.0).rgb;
	}
	COLOR = vec4(c / 6.0, 1.0);
}
"""

var fight: D4Fight
var player: D4Player
var camera: D4Camera
## For tests.
var counts := {"stars": 0, "flashes": 0, "ghosts": 0, "dust": 0}

var _red: StandardMaterial3D
var _stars := []
var _loose: D19Loose
var _ring: Mesh
var _spikes: Mesh
var _streak: ColorRect
var _streak_power := 0.0
var _zoom := 0.0
var _fov := 0.0
var close := 0.0  # degrees nearer for a while (D20Weapon: the dance with the stick)
var _close := 0.0
var _last := 0
var _flashing := {}  # driver -> [seconds left, what each piece had before]


static func on() -> bool:
	return bool(Config.value("d20_feel", "enabled"))


func _f(key: String) -> float:
	var v: Variant = Config.value("d20_feel", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


func watch(f: D4Fight, cam: D4Camera) -> void:
	fight = f
	player = f.player
	camera = cam
	name = "Feel"
	if not on():
		set_process(false)
		return
	var pace: Dictionary = Config.value("d20_feel", "pace")
	for k: String in pace:
		player._n[k] = float(pace[k])
	player.lunge_pace = _f("lunge_pace")
	_red = StandardMaterial3D.new()
	_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_red.albedo_color = Config.value("d20_feel", "flash_color")
	for i in 4:
		_stars.append(_star_mesh(i))
	_ring = _ring_mesh()
	_spikes = _spike_mesh()
	if _f("streak_heavy") > 0.0:
		var layer := CanvasLayer.new()
		layer.layer = -1
		add_child(layer)
		_streak = ColorRect.new()
		_streak.set_anchors_preset(Control.PRESET_FULL_RECT)
		_streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = STREAK
		_streak.material = m
		_streak.visible = false
		layer.add_child(_streak)
	if player.weapon == null and D20Staff.on():
		_loose = D20Weapon.loosen(player.rig)
	if D20Trail.on():
		for b: Node in get_parent().find_children("*", "Node3D", true, false):
			if b is D4Blur:
				b.clear = true
	f.body_hit.connect(_on_hit)
	f.driver_knocked_down.connect(func(_d: Node3D, _n: int) -> void: _jump(true))
	f.dashed.connect(_on_dash)


func _exit_tree() -> void:
	for d: Node3D in _flashing.keys():
		_unflash(d)


func _on_hit(who: Node3D, from: Node3D, move: String, heavy: bool, _damage: float) -> void:
	if from != player or not (who is D4Driver):
		return
	var blade := move.begins_with("blade/")
	var stick := (blade or move.begins_with("stick/")) and not move.ends_with("/kick")
	var at := _where(who, move, stick)
	if stick and bool(Config.value("d20_clash", "enabled")):
		var met: bool = who is D20Enemy and who.parrying
		if not met:
			_flash(who)
		else:  # stick on stick: twice, a moment apart, as in the video
			var toward := (player.global_position - who.global_position) * Vector3(1, 0, 1)
			at = who.global_position + Vector3.UP * 1.5 + toward.normalized() * 0.45
			AudioCues.play("blade_clash" if blade else "stick_block", randf_range(1.0, 1.2))
			get_tree().create_timer(0.09).timeout.connect(func() -> void: clash(at + Vector3(randf_range(-0.25, 0.25), -0.35, randf_range(-0.25, 0.25)), 0.7))
		clash(at, 1.25 if heavy or move in ["stick/low", "stick/reap", "blade/low"] else (1.0 if met else 0.6))
		_jump(heavy)
		return
	_flash(who)
	_star(at, heavy or move in ["stick/low", "stick/reap"], stick)
	_sparks(at, who.global_position - player.global_position, heavy)
	_jump(heavy)


## Where the blow meets him: at the stick's end, or his head or belly.
func _where(who: Node3D, move: String, stick: bool) -> Vector3:
	if player.contact and player.contact.point != Vector3.INF and player.contact._who == who:
		return player.contact.point  # (Draft 21 fixes: exactly where it met him)
	var toward := player.global_position - who.global_position
	toward.y = 0.0
	toward = toward.normalized()
	if move in ["stick/low", "stick/reap"]:
		return who.global_position + Vector3.UP * 0.22 + toward * 0.15
	var body: Array = Config.value("d4_freeflow", "body_moves")
	var part := "spine" if body.has(move) else "head"
	var at: Vector3 = who.global_position + Vector3.UP * (1.05 if part == "spine" else 1.5)
	if who.rig and who.rig.joints.has(part):
		at = who.rig.joints[part].global_position + Vector3.UP * (0.08 if part == "head" else 0.05)
	return at + toward * (0.14 if stick else 0.2)


# --- the man hit ------------------------------------------------------------------------------------

func _pieces(who: Node3D) -> Array:
	var list: Array = who.rig._pieces.duplicate()
	if D19Clothes.of(who.rig):
		list.append_array(D19Clothes.of(who.rig).skins())
	return list


func _flash(who: Node3D) -> void:
	counts.flashes += 1
	if _flashing.has(who):
		_flashing[who][0] = _f("flash_time")
		return
	var had := []
	for p: MeshInstance3D in _pieces(who):
		had.append([p, p.material_overlay])
		p.material_overlay = _red
	_flashing[who] = [_f("flash_time"), had]


func _unflash(who: Node3D) -> void:
	for e: Array in _flashing[who][1]:
		if is_instance_valid(e[0]) and e[0].material_overlay == _red:
			e[0].material_overlay = e[1]
	_flashing.erase(who)


# --- the star, the ring, the sparks ------------------------------------------------------------------

## Long thin spikes round a point, each brighter in the middle.
func _star_mesh(seed_no: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20 + seed_no
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 7
	for i in n:
		var a := TAU * (i + rng.randf_range(-0.35, 0.35)) / n
		var far := rng.randf_range(0.28, 0.6) if i % 2 else rng.randf_range(0.55, 1.0)
		var way := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-way.y, way.x, 0) * rng.randf_range(0.035, 0.065)
		var foot := way * 0.05
		var mid := way * far * 0.38
		for tri: Array in [[foot, mid + side, mid - side], [mid + side, way * far, mid - side]]:
			for v: Vector3 in tri:
				st.set_color(Color(1, 1, 1, 1.0 if v.length() < far * 0.7 else 0.75))
				st.add_vertex(v)
	return st.commit()


func _ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		var a := TAU * i / 28.0
		var b := TAU * (i + 1) / 28.0
		for e: Array in [[a, 1.0, 0.55], [b, 1.0, 0.55], [a, 0.78, 0.0], [b, 1.0, 0.55], [b, 0.78, 0.0], [a, 0.78, 0.0]]:
			st.set_color(Color(1, 1, 1, e[2]))
			st.add_vertex(Vector3(cos(e[0]), sin(e[0]), 0) * e[1])
	return st.commit()


func _glow(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.albedo_color = color
	return m


func _star(at: Vector3, big: bool, stick: bool) -> void:
	counts.stars += 1
	var color: Color = Config.value("d20_feel", "star_color_stick" if stick else ("star_color_big" if big else "star_color"))
	var size := _f("star_size") * (_f("star_big") if big else 1.0)
	var time := _f("star_time")
	_grow(_stars[randi() % _stars.size()], at, color, size * 0.45, size, time, randf() * TAU)
	# (its hot middle)
	_grow(_stars[randi() % _stars.size()], at, Color(1, 1, 0.92, 0.95), size * 0.3, size * 0.5, time * 0.8, randf() * TAU)
	if stick or big:
		_grow(_ring, at, Color(1, 0.95, 0.9, 0.6), size * 0.3, size * 0.95, time * 1.7, 0.0)


func _grow(mesh: Mesh, at: Vector3, color: Color, from: float, to: float, time: float, roll: float, picture: Texture2D = null) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := _glow(color)
	if picture or mesh == _spikes:
		mat.albedo_texture = picture
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.vertex_color_use_as_albedo = picture == null
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var eye := get_viewport().get_camera_3d()
	var b := (eye.global_basis.orthonormalized() if eye else Basis()) * Basis(Vector3.BACK, roll)
	m.global_transform = Transform3D(b.scaled(Vector3.ONE * from), at)
	var tw := m.create_tween().set_parallel(true).set_ignore_time_scale(true)
	tw.tween_property(m, "scale", Vector3.ONE * to, time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


## Thin pale blue streaks, on through him the way the blow went.
func _sparks(at: Vector3, way: Vector3, big: bool) -> void:
	way.y = 0.0
	var p := _burst(BoxMesh.new(), int(_f("sparks") * (1.6 if big else 1.0)), 0.22, Config.value("d20_feel", "spark_color"))
	(p.mesh as BoxMesh).size = Vector3(0.012, 0.16, 0.012)
	p.direction = (way.normalized() + Vector3.UP * 0.15).normalized() if way.length() > 0.01 else Vector3.UP
	p.spread = 28.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0, -4, 0)
	p.particle_flag_align_y = true
	p.global_position = at
	p.emitting = true


func _burst(mesh: PrimitiveMesh, count: int, life: float, color: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	mesh.material = m
	p.mesh = mesh
	p.amount = maxi(count, 1)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = life
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	p.finished.connect(p.queue_free)
	return p


# --- crossing to a man far away ------------------------------------------------------------------------

func _on_dash() -> void:
	var from := player.global_position
	var to := from
	if player.state == D4Player.State.DASH_IN and is_instance_valid(player.target):
		to = player.target.global_position
	elif player.state == D4Player.State.DASH:
		to = from + player._dash_dir * float(player._n.dash_distance)
	var way := to - from
	way.y = 0.0
	if way.length() < _f("dash_least"):
		return
	burst(way)


## The whoosh, the ring and the dust of a dash along `way` (metres).
func burst(way: Vector3) -> void:
	var from := player.global_position
	AudioCues.play("feel_dash", randf_range(0.9, 1.1))
	_ghost()
	counts.dust += 1
	# The ring he bursts out of, square to his way, and one lying on the ground.
	for flat: bool in [false, true]:
		var m := MeshInstance3D.new()
		m.mesh = _ring
		var mat := _glow(Color(1, 0.97, 0.92, 0.5))
		mat.no_depth_test = false
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var b := Basis(Vector3.RIGHT, PI / 2.0) if flat else Basis.looking_at(way.normalized(), Vector3.UP)
		m.global_transform = Transform3D(b.scaled(Vector3.ONE * 0.2), from + (Vector3.UP * 0.05 if flat else Vector3.UP * 0.95 + way.normalized() * 0.4))
		var tw := m.create_tween().set_parallel(true)
		tw.tween_property(m, "scale", Vector3.ONE * (1.5 if flat else 0.95), 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
		tw.chain().tween_callback(m.queue_free)
	# Dust along the whole way.
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.75
	var p := _burst(quad, int(_f("dust")), 0.75, Config.value("d20_feel", "dust_color"))
	var dm := quad.material as StandardMaterial3D
	dm.albedo_texture = D4Impact._glow_texture()
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var long := maxf(way.length() - 0.8, 0.5)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.18, 0.08, long * 0.5)
	p.direction = Vector3(0, 0.5, 1)
	p.spread = 40.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, 0.5, 0)
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.3))
	p.scale_amount_curve = grow
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.global_transform = Transform3D(Basis.looking_at(way.normalized(), Vector3.UP), from + way.normalized() * long * 0.5 + Vector3.UP * 0.22)
	p.emitting = true
	_jump(false)


## He himself, clear as hot air (D20Trail; in pale blue without it), left standing where he set off.
func _ghost() -> void:
	counts.ghosts += 1
	if D20Trail.on():
		var c := D20Trail.copy(player.rig)
		add_child(c)
		D20Trail.fade(c, -player.global_basis.z, _f("ghost_time"))
		return
	var ghost := Node3D.new()
	add_child(ghost)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS  # (one body, not a pile of parts)
	m.albedo_color = Config.value("d20_feel", "ghost_color")
	for piece: MeshInstance3D in player.rig._pieces:
		if not is_instance_valid(piece) or not piece.is_visible_in_tree() or piece.layers == 0:
			continue
		var c := MeshInstance3D.new()
		c.mesh = piece.mesh
		c.material_override = m
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(c)
		c.global_transform = piece.global_transform
	var tw := ghost.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, _f("ghost_time")).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(ghost.queue_free)


## Two weapons meet, after the designer's sword and spear video: for a tenth of a second a
## ball of fire with long thin spikes, then pale green glitter, and streaks of orange
## sparks that fly out all round and fall. `size` 1 = weapon on weapon.
func clash(at: Vector3, size := 1.0) -> void:
	counts.stars += 1
	var fire := QuadMesh.new()
	fire.size = Vector2.ONE * 2.0
	_grow(fire, at, Color(1.0, 0.5, 0.1, 1.0), _c("fire") * 0.7 * size, _c("fire") * size, _c("fire_time"), 0.0, D4Impact._glow_texture())
	_grow(fire, at, Color(1.0, 0.92, 0.6, 1.0), _c("fire") * 0.35 * size, _c("fire") * 0.5 * size, _c("fire_time"), 0.0, D4Impact._glow_texture())
	_grow(_spikes, at, Color(1.0, 0.93, 0.72, 1.0), _c("spikes") * 0.6 * size, _c("spikes") * size, _c("fire_time") * 1.2, randf() * TAU)
	var g := _burst(BoxMesh.new(), int(_c("glitter") * size), 0.28, Config.value("d20_clash", "glitter_color"))
	(g.mesh as BoxMesh).size = Vector3(0.012, 0.03, 0.012)
	g.spread = 180.0
	g.initial_velocity_min = 0.8
	g.initial_velocity_max = 2.6
	g.damping_min = 4.0
	g.damping_max = 6.0
	g.gravity = Vector3.ZERO
	var p := _burst(BoxMesh.new(), int(_c("streaks") * size), 0.55, Config.value("d20_clash", "streak_color"))
	(p.mesh as BoxMesh).size = Vector3(0.01, 0.11, 0.01)
	p.direction = Vector3.UP
	p.spread = 150.0
	p.initial_velocity_min = 2.6
	p.initial_velocity_max = 6.5
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.gravity = Vector3(0, -8.5, 0)
	for e: CPUParticles3D in [g, p]:
		e.particle_flag_align_y = true
		e.global_position = at
		e.emitting = true


func _c(key: String) -> float:
	var v: Variant = Config.value("d20_clash", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


## Five very long, very thin spikes.
func _spike_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in [[0.1, 1.0], [1.45, 0.75], [2.7, 0.95], [3.9, 0.6], [5.2, 0.85]]:
		var way := Vector3(cos(e[0]), sin(e[0]), 0)
		var side := Vector3(-way.y, way.x, 0) * 0.028
		for v: Array in [[side, 1.0], [way * float(e[1]), 0.35], [-side, 1.0]]:
			st.set_color(Color(1, 1, 1, v[1]))
			st.add_vertex(v[0])
	return st.commit()


## The stick goes into the ground: sparks, dust and a ring that bends the picture.
func slam(at: Vector3) -> void:
	at += Vector3.UP * 0.05
	clash(at + Vector3.UP * 0.1, 1.5)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.9
	var d := _burst(quad, int(_f("dust")), 0.9, Config.value("d20_feel", "dust_color"))
	(quad.material as StandardMaterial3D).albedo_texture = D4Impact._glow_texture()
	(quad.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	d.emission_sphere_radius = 0.25
	d.direction = Vector3.UP
	d.spread = 88.0
	d.initial_velocity_min = 1.0
	d.initial_velocity_max = 3.2
	d.damping_min = 3.0
	d.damping_max = 4.0
	d.gravity = Vector3(0, 0.4, 0)
	d.global_position = at
	d.emitting = true
	var m := MeshInstance3D.new()
	m.mesh = D20Swish.ring()
	var mat := D20Swish.material().duplicate() as ShaderMaterial
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = at
	m.scale = Vector3.ONE * 0.2
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3(3.6, 1.0, 3.6), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(k: float) -> void: mat.set_shader_parameter("power", k), 1.0, 0.0, 0.5)
	tw.chain().tween_callback(m.queue_free)
	_zoom = maxf(_zoom, _f("zoom_heavy"))


# --- the picture ---------------------------------------------------------------------------------------

func _jump(big: bool) -> void:
	if fight.finisher_running:
		return
	_zoom = maxf(_zoom, _f("zoom_heavy" if big else "zoom_light"))
	if big and _streak:
		_streak_power = _f("streak_heavy")


func _process(_delta: float) -> void:
	if _loose:  # (the yard; on the roof D20Weapon does it)
		var s := player.state
		var own := s in [D4Player.State.FREE, D4Player.State.STRIKE, D4Player.State.DASH, D4Player.State.DASH_IN, D4Player.State.COUNTER, D4Player.State.HIT]
		_loose.amount = float(Config.value("d20_staff", "loose_fists")) if own and not fight.finisher_running else 0.0
	# Real seconds from the clock: during the freeze of a hit delta and time_scale do not match.
	var now := Time.get_ticks_usec()
	var real := minf((now - _last) / 1000000.0, 0.05)
	_last = now
	for d: Variant in _flashing.keys():
		if not is_instance_valid(d):
			_flashing.erase(d)
			continue
		_flashing[d][0] -= real
		if _flashing[d][0] <= 0.0:
			_unflash(d)
	for d: Node3D in fight.drivers:  # (new ones too)
		if d is D4Driver and not d.has_meta("d20_feel"):
			d.set_meta("d20_feel", true)
			d._n.knockback = _f("push")
			d._n.heavy_knockback = _f("throw")
			d.thrown = _f("throw_down")
	if camera:
		_close += (close - _close) * (1.0 - exp(-4.0 * real))
		if close == 0.0 and _close < 0.05:
			_close = 0.0
		if D28View.on():      # (Draft 28: D4Camera._polish has the last word on the angle)
			_zoom = maxf(_zoom - real * _f("zoom_back"), 0.0)
			camera.zoomed = _zoom + _close
		elif _zoom > 0.0 or _close > 0.0:
			if _fov == 0.0:
				_fov = camera.fov
			_zoom = maxf(_zoom - real * _f("zoom_back"), 0.0)
			camera.fov = _fov - _zoom - _close
		elif _fov > 0.0:
			camera.fov = _fov
			_fov = 0.0
	if _streak:
		_streak_power = maxf(_streak_power - real * 0.9, 0.0)
		_streak.visible = _streak_power > 0.004
		if _streak.visible and camera and is_instance_valid(player.target):
			var size := get_viewport().get_visible_rect().size
			var mid: Vector2 = camera.unproject_position(player.target.global_position + Vector3.UP) / size
			(_streak.material as ShaderMaterial).set_shader_parameter("middle", mid.clamp(Vector2.ZERO, Vector2.ONE))
			(_streak.material as ShaderMaterial).set_shader_parameter("power", _streak_power)

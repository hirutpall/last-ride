class_name D28Bullet
extends Node3D
## Draft 28: bullet time, as in the great escape ("STOP!"): the picture flies behind the bullet, then sees from the side how it
## hits the head. For Player 1's shots into a head ([d28_bullet] chance) and always for the last bullet that kills him.
## One of them lives in D22Pistol (`bullet`; a child of D22Watch, places are the palace's or the island's own metres).
##   may(a, b)                 is there room, is nothing else on
##   await fly(a, b, rig)      comes back when it hits; what follows (the side view, then back) runs by itself
## Time: D17GameSpeed "d28_bullet". The screen's buttons are moved out of the picture, not hidden, so that latches and thumbs stay.
## Numbers: [d28_bullet].

signal hit

const FAR := 6000.0

static var _mesh: Mesh

var pistol: D22Pistol
var chest := false             # (Draft 42) not into the head: one looks at where it hits
var _cast := Callable()
var walk: D22Walk
var on := false
var count := 0                # tests

var _cam: Camera3D
var _ball: MeshInstance3D
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _way := Vector3.FORWARD
var _long := 1.0
var _t := 0.0                 # real seconds
var _phase := 0               # 1 it flies, 2 it has hit
var _side := 1.0
var _was_cam: Camera3D
var _was_filmed := false
var _rig: D4Rig
var _shake := 0.0
var _gore: D23Gore


static func allowed() -> bool:
	return Config.has_value("d28_bullet", "enabled") and bool(Config.value("d28_bullet", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d28_bullet", key))


## Draft 42: without a pistol (the sniper at the port); `cast` = a ray from a to b in the world.
func begin_free(w: D22Walk, cast: Callable) -> void:
	_cast = cast
	_make(w)


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return _cast.call(a, b) if _cast.is_valid() else pistol.watch.ray(a, b)


func _local(p: Vector3) -> Vector3:
	return p if pistol == null else pistol.watch.to_local(p)


func begin(p: D22Pistol) -> void:
	pistol = p
	_make(p.walk)


func _make(w: D22Walk) -> void:
	walk = w
	name = "BulletTime"
	process_priority = 60
	_cam = Camera3D.new()
	_cam.near = 0.03
	add_child(_cam)
	_ball = MeshInstance3D.new()
	if _mesh == null:
		_mesh = D23Escape._bullet()
	_ball.mesh = _mesh
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.visible = false
	add_child(_ball)
	if not D19Detail.low():     # (in a dark room one would see only its outline)
		var lamp := OmniLight3D.new()
		lamp.omni_range = 2.2
		lamp.light_energy = 0.9
		lamp.light_color = Color(1.0, 0.82, 0.6)
		lamp.shadow_enabled = false
		lamp.position = Vector3(0.25, 0.3, 0.35)
		_ball.add_child(lamp)


## For Player 1's own shot also by chance.
func wants(a: Vector3, b: Vector3) -> bool:
	return randf() < f("chance") and may(a, b)


func may(a: Vector3, b: Vector3) -> bool:
	return allowed() and not on and not walk.filmed and not walk.scoped and walk.ui.visible and Engine.time_scale > 0.3 and a.distance_to(b) > f("from") and get_viewport().get_camera_3d() == walk.cam and not get_tree().paused


func fly(a: Vector3, b: Vector3, rig: D4Rig) -> void:
	on = true
	count += 1
	_rig = rig
	_way = a.direction_to(b)
	_a = a + _way * minf(0.5, a.distance_to(b) * 0.1)
	_b = b
	_long = clampf(_a.distance_to(_b) / f("pace"), f("flight_min"), f("flight_max"))
	_t = 0.0
	_phase = 1
	_was_cam = get_viewport().get_camera_3d()      # (Draft 42: the sniper's; else always walk.cam)
	_was_filmed = walk.filmed
	walk.filmed = true
	walk.ui.offset.y += FAR
	_cam.environment = walk.cam.environment
	_cam.far = walk.cam.far
	_ball.visible = true
	_ball.scale = Vector3.ONE * f("size")
	_side = 1.0 if _free(1.0) >= _free(-1.0) else -1.0
	D17GameSpeed.slow("d28_bullet", f("slow_flight"))
	AudioCues.play("dash_whoosh", 0.45)
	AudioCues.play("sc_wind", 1.6)
	_step(0.0)
	_cam.make_current()
	print("[D28Bullet] flies %.1f m in %.1f s (d28_bullet.gd fly; [d28_bullet])" % [a.distance_to(b), _long])
	await hit


## How far the view from this side of the head is free.
func _free(side: float) -> float:
	var d := _way.cross(Vector3.UP).normalized() * side * 1.4
	var h := _ray(_b - _way * 0.15, _b - _way * 0.15 + d)
	return 1.4 if h.is_empty() else (h["position"] as Vector3).distance_to(_b)


## Not in a wall: the camera comes nearer to what it looks at.
func _place(from: Vector3, to: Vector3, look: Vector3, fov: float, roll: float) -> void:
	var h := _ray(from, to)
	if not h.is_empty():
		to = from + (h["position"] - from) * 0.85
	var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.012 * _shake
	_cam.position = to + shake
	var d := (look - to).normalized()
	_cam.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.BACK, deg_to_rad(roll))
	_cam.fov = fov


func _process(delta: float) -> void:
	if on:
		_step(minf(delta / maxf(Engine.time_scale, 0.001), 0.05))


func _step(real: float) -> void:
	_t += real
	_shake = move_toward(_shake, 0.0, real * 4.0)
	var side := _way.cross(Vector3.UP).normalized() * _side
	var up := side.cross(_way).normalized() * _side
	if _phase == 1:
		var k := clampf(_t / _long, 0.0, 1.0)
		var at := _a.lerp(_b, k * k * (1.6 - 0.6 * k))     # (off slowly, so that one sees it, then faster and faster)
		_ball.position = at
		_ball.basis = (Basis.looking_at(_way, Vector3.UP if absf(_way.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.BACK, _t * 30.0)).scaled(Vector3.ONE * f("size"))
		var off := (side * lerpf(0.28, 0.2, k) + up * lerpf(0.13, 0.1, k) - _way * lerpf(0.75, 0.55, k))
		_place(at, at + off, at + _way * 3.0, lerpf(58.0, 50.0, k), 12.0 * k * _side)
		if k >= 1.0:
			_phase = 2
			_t = 0.0
			_ball.visible = false
			_shake = 1.0
			AudioCues.stop("sc_wind")
			AudioCues.play("fin_punch_crunch", 0.8)
			AudioCues.play("heavy_hit", 0.7)
			D17GameSpeed.slow("d28_bullet", f("slow_hit"))
			_burst()
			hit.emit()
			if on:
				_step(0.0)
		return
	var stay := f("side_seconds")
	var j := clampf(_t / stay, 0.0, 1.0)
	D17GameSpeed.slow("d28_bullet", f("slow_hit") if _t < 0.18 else lerpf(f("slow_hit"), f("slow_after"), smoothstep(0.18, 0.8, _t)))
	var head := _b
	if not chest and is_instance_valid(_rig) and _rig.is_inside_tree():
		head = _local(D28Head.mid(_rig))
	var see := _b.lerp(head, 0.75)
	_place(_b, _b + side * lerpf(1.35, 1.55, j) + Vector3.UP * lerpf(0.06, -0.12, j) + _way * lerpf(-0.1, 0.35, j), see + _way * 0.08, lerpf(46.0, 56.0, j), lerpf(3.0, -3.0, j) * _side)
	if _t >= stay:
		stop()


## Out at the back of the head (as D23Gore.headshot; only with blood on).
func _burst() -> void:
	if not is_instance_valid(_rig) or not GoreSettings.blood_on() or not GoreSettings.on("blood_drops"):
		return
	if _gore == null:
		_gore = D23Gore.new()
		add_child(_gore)
	var n := D23Gore._f("burst")
	var back := _b + _way * 0.12
	_gore._burst(back, _way, int(n), 34.0, 1.6, 8.0, 0.006, 1.0, 0.9)
	_gore._burst(back, _way, int(n * 0.35), 24.0, 1.0, 5.5, 0.012, 1.5, 0.9)
	_gore._burst(back, _way, int(n * 0.14), 40.0, 0.4, 2.2, 0.045, 1.6, 0.34)
	var old: Array = _gore._drops.duplicate()
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		for e: Variant in old:
			if is_instance_valid(e):
				e.queue_free())
	_gore._drops.clear()


func stop() -> void:
	if not on:
		return
	on = false
	if _phase == 1:
		_phase = 0
		hit.emit()
	_phase = 0
	_ball.visible = false
	D17GameSpeed.clear("d28_bullet")
	AudioCues.stop("sc_wind")
	if is_instance_valid(walk) and walk.ui:
		walk.ui.offset.y -= FAR
		walk.filmed = _was_filmed
		if _cam.current and is_instance_valid(_was_cam):
			_was_cam.make_current()


func _exit_tree() -> void:
	stop()

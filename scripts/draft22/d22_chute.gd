class_name D22Chute
extends Node3D
## Draft 22: the sniper's parachute. He wears it on his back; when he is down it lies beside the
## rifle. Player 1 puts it on (red button), jumps off the roof of the tower (blue button at the low
## wall), falls, and glides down: left/right turns, forward dives, back brakes. Used once, then a new
## one lies up there for the next climb. Numbers: [d22_chute].

signal landed

enum State { NONE, FALL, GLIDE }

var walk: D22Walk
var sniper: D22Sniper
var worn := false
var jumps := 0
var from_lift := false    # this time he jumped from a ledge, not from the roof
var roof_at := Vector3.ZERO
var pack: Node3D          # lying on the roof
var state := State.NONE
var seconds := 0.0        # in the air
var opened_at := 0.0      # height
var heading := 0.0
var auto := false         # flies to the lake by itself
var goal := Vector3.INF   # .. or out of the palace, to there and on (D23Roofs)

var _on_back: Node3D
var _ring: MeshInstance3D
var _wing: MeshInstance3D
var _v := Vector3.ZERO
var _t := 0.0
var _bank := 0.0
var _swing := 0.0
var _still := 0.0
var _out := Vector3.FORWARD

static var _pack_mesh: Mesh
static var _wing_mesh: ArrayMesh


static func _f(key: String) -> float:
	return float(Config.value("d22_chute", key))


static func allowed() -> bool:
	return Config.has_value("d22_chute", "enabled") and bool(Config.value("d22_chute", "enabled"))


func begin(s: D22Sniper) -> void:
	sniper = s
	walk = s.walk
	walk.extra = _offer_jump
	walk._act.pressed.connect(open)


static func _pack() -> Mesh:
	if _pack_mesh == null:
		var s := D18Shapes.new()
		s.box("cloth", Vector3(0.34, 0.44, 0.15), Vector3.ZERO)
		s.box("cloth", Vector3(0.26, 0.16, 0.06), Vector3(0, -0.1, -0.1))
		for x: float in [-0.12, 0.12]:
			s.box("belt", Vector3(0.05, 0.46, 0.17), Vector3(x, 0, 0))
		s.box("grip", Vector3(0.05, 0.1, 0.04), Vector3(0.19, 0.05, 0.03))
		_pack_mesh = s.mesh({"cloth": D18Shapes.material(Color(0.3, 0.05, 0.05), 0.85), "belt": D18Shapes.material(Color(0.55, 0.5, 0.4), 0.8), "grip": D18Shapes.material(Color(1.0, 0.75, 0.1), 0.5, 0.0, 0.8)})
	return _pack_mesh


## On his back.
static func give_pack(rig: D4Rig) -> Node3D:
	var m := MeshInstance3D.new()
	m.name = "Pack"
	m.mesh = _pack()
	var bone := rig._attach("Spine2")
	bone.add_child(m)
	var rest := rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(bone.bone_name))
	m.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rig._rest("Spine2") + Vector3(0, 0.06, -0.24))
	return m


## It lies on the roof at `p`; `low`: right there, where the lift stops.
func lay(p: Vector3, low := false) -> void:
	if not low:
		p = sniper.on_roof(p)
		roof_at = p
	if pack == null:
		pack = MeshInstance3D.new()
		(pack as MeshInstance3D).mesh = _pack()
		add_child(pack)
		_ring = sniper.ring()
		add_child(_ring)
	pack.position = p + Vector3.UP * 0.08
	pack.basis = Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -PI / 2)
	_ring.position = p + Vector3.UP * 0.03
	pack.visible = true
	_ring.visible = true


## The lift comes up again after the first jump: this time they lie there, he need not climb once more.
func at_lift(floor_: Vector3) -> void:
	if jumps == 0 or worn or pack == null or not Config.has_value("d22_chute", "at_lift") or not bool(Config.value("d22_chute", "at_lift")):
		return
	lay(floor_ + Vector3(1.9, 0, 2.3), true)
	if sniper.watch.story:
		sniper.watch.story.lay_again()
	sniper.say(str(Config.value("d22_chute", "hint_lift")))
	print("[D22Chute] parachutes where the lift stops (d22_chute.gd at_lift; [d22_chute] at_lift)")


## He climbed on without one: they lie on the roof again.
func _process(_delta: float) -> void:
	if pack and pack.visible and is_low() and sniper.on_top(walk.at):
		lay(roof_at)
		if sniper.watch.story:
			sniper.watch.story.lay_again()


func is_low() -> bool:
	return pack != null and pack.position.y < sniper.height() - 1.0


## How far he is from the one that lies there; INF = none.
func far() -> float:
	return pack.position.distance_to(walk.at) if pack and pack.visible and not worn else INF


func wear() -> void:
	worn = true
	pack.visible = false
	_ring.visible = false
	_on_back = give_pack(walk.rig)
	walk.palace.shape_light(_on_back.get_parent())
	AudioCues.play("cloth_change", 1.1)
	sniper.say(str(Config.value("d22_chute", "hint_window" if is_low() else "hint_worn")))


## The blue button at the low wall round the roof.
func _offer_jump() -> Dictionary:
	var ledge := walk.at.y > _f("ledge_from") and walk.climb != null and walk.climb.on_ledge() and not D22Tower.inside(walk.at)
	if not worn or walk.scoped or not sniper.on_top(walk.at) and not ledge:
		return {}
	var best := -1
	var least := 2.2
	for s in 4:
		var o := D22Tower.way_out(s)
		var d := D22Tower.OUT - (walk.at - D22Tower.AT).dot(o)
		if d < least and walk.facing.dot(o) > 0.4:
			least = d
			best = s
	if best < 0:
		return {}
	return {"kind": "chute", "text": str(Config.value("d22_chute", "text_jump")), "do": jump, "out": D22Tower.way_out(best)}


func jump() -> void:
	jumps += 1
	from_lift = not sniper.on_top(walk.at)
	_out = walk.action["out"]
	heading = atan2(-_out.x, -_out.z)
	var d := D22Tower.OUT - (walk.at - D22Tower.AT).dot(_out)
	walk._face(_out)
	walk.flying = true
	walk.rig.play("pk/vault", 1.2, 0.1)
	await walk._glide(walk.at + _out * (d + 0.1) + Vector3.UP * 1.0, 0.4, 0.1)
	AudioCues.play("dash_whoosh", 0.8)
	AudioCues.play("sc_wind", 0.8)
	_v = _out * 7.0 + Vector3.UP * 3.0
	_t = 0.0
	seconds = 0.0
	_still = 0.0
	state = State.FALL
	walk.rig.play("pal/sky", 1.0)
	walk.far_view = _f("view")
	_buttons(false)
	walk.running = false
	walk._act_text.text = str(Config.value("d22_chute", "text_open"))
	walk._act.modulate.a = 1.0
	await landed


## Pulls the cord (by itself after [d22_chute] open_after).
func open() -> void:
	if state != State.FALL or _t < 0.45:
		return
	state = State.GLIDE
	auto = false
	_t = 0.0
	opened_at = walk.at.y
	_wing = MeshInstance3D.new()
	_wing.mesh = _wing_shape()
	_wing.scale = Vector3.ONE * 0.05
	_wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wing)
	walk.palace.shape_light(self)
	walk.rig.play("pal/hang")
	walk.jolt(-0.35, 6.0)
	AudioCues.play("hit_cloth", 0.55)
	AudioCues.play("dash_whoosh", 0.55)
	walk._act_text.text = ""
	walk._act.modulate.a = 0.3
	sniper.say(str(Config.value("d22_chute", "hint_fly")))
	print("[D22Chute] open at %.0f m (d22_chute.gd open; [d22_chute] open_after)" % opened_at)


## Seconds under the open wing.
func gliding() -> float:
	return _t if state == State.GLIDE else 0.0


func target() -> Vector3:
	return goal if goal != Vector3.INF else D22Lake.MID


func goal_text() -> String:
	return D23Roofs._s("text_out") if goal != Vector3.INF else str(Config.value("d22_lake", "text"))


## The icon over the lake: from here on he only has to hold on.
func to_lake() -> void:
	if state != State.GLIDE or auto:
		return
	auto = true
	AudioCues.play("counter_success")
	AudioCues.play("dash_whoosh", 0.7)
	walk.jolt(0.15, 3.0)
	print("[D22Chute] to the lake, %.0f m high (d22_chute.gd _to_lake; [d22_lake] speed, turn, down)" % walk.at.y)


## Straight to the lake, but round the tower. True: there; he lets go.
func _to_lake(delta: float) -> bool:
	var to := (target() - walk.at) * Vector3(1, 0, 1)
	if goal != Vector3.INF:  # (over it and on, straight ahead)
		if to.length() < 40.0 or walk.at.z > goal.z - 20.0:
			to = Vector3(0, 0, 60)
	elif to.length() < D22Dive._l("let_go"):
		return true
	var way := to.normalized()
	var tower := (D22Tower.AT - walk.at) * Vector3(1, 0, 1)
	var wide := 14.0
	if walk.at.y < sniper.height() + 4.0 and tower.dot(way) > 0.0 and tower.dot(way) < to.length() and (tower - way * tower.dot(way)).length() < wide:
		var f := Vector3.FORWARD.rotated(Vector3.UP, heading)
		var side := 1.0 if tower.cross(f).y > 0.0 else -1.0  # past it on the side he looks to
		way = tower.normalized().rotated(Vector3.UP, side * asin(clampf(wide / maxf(tower.length(), 0.1), 0.0, 1.0)))
	var goal := atan2(-way.x, -way.z)
	var off := wrapf(goal - heading, -PI, PI)
	var turn := clampf(off * 2.0, -1.0, 1.0) * deg_to_rad(D22Dive._l("turn"))
	heading += turn * delta if absf(turn * delta) < absf(off) else off
	_bank = lerpf(_bank, clampf(-off * 1.4, -1.0, 1.0), 1.0 - exp(-3.0 * delta))
	var fast := D22Dive._l("speed") * (1.0 - 0.45 * minf(absf(off), 1.0))
	var down := D22Dive._l("down") if walk.at.y > D22Dive._l("lowest") + 3.0 else 0.0
	_v = _v.lerp(Vector3.FORWARD.rotated(Vector3.UP, heading) * fast + Vector3.DOWN * down, 1.0 - exp(-2.0 * delta))
	return false


## He lets go: the wing sails on without him.
func _let_go() -> void:
	state = State.NONE
	auto = false
	AudioCues.stop("sc_wind")
	AudioCues.play("cloth_change", 0.8)
	var w := _wing
	_wing = null
	var from := w.position
	var f := Vector3.FORWARD.rotated(Vector3.UP, heading)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		w.position = from + f * 26.0 * k + Vector3.UP * (5.0 * sin(k * 2.2) - 4.0 * k * k)
		w.rotate_object_local(Vector3.RIGHT, 0.006)
		w.rotate_object_local(Vector3.BACK, 0.004), 0.0, 1.0, 3.2)
	tw.tween_property(w, "scale", Vector3.ONE * 0.02, 0.5)
	tw.tween_callback(w.queue_free)
	_undress()
	walk.far_view = 0.0
	await walk.dive.fall(D22Lake.MID + f * 0.5)
	_buttons(true)
	lay(roof_at)
	landed.emit()


func _undress() -> void:
	if _on_back:
		_on_back.get_parent().queue_free()
		_on_back = null
	worn = false


## Steered into it without the icon: under the wing, softly.
func _into_water() -> void:
	state = State.NONE
	auto = false
	AudioCues.stop("sc_wind")
	if _wing:
		_fold(_wing)
		_wing = null
	_undress()
	walk.far_view = 0.0
	walk.dive._turn(Vector3.FORWARD.rotated(Vector3.UP, heading))
	await walk.dive.plunge(clampf(-_v.y / 9.0, 0.4, 0.9))
	_buttons(true)
	lay(roof_at)
	landed.emit()


func _physics_process(delta: float) -> void:
	if state == State.NONE:
		return
	_t += delta
	seconds += delta
	var body := walk.body
	if state == State.FALL:
		_v.y = maxf(_v.y - _f("fall_pull") * delta, -_f("fall_speed"))
		var drift := walk._wish() * 5.0 if _t > 1.0 else Vector3.ZERO  # he can lean a little to one side
		_v.x += drift.x * delta
		_v.z += drift.z * delta
		if _t > _f("open_after") or _t > 0.8 and from_lift and walk.at.y < _f("open_low") or _t > 0.8 and _v.y < 0.0 and walk._floor(walk.at, 0.0, _f("open_above")) > -INF:
			open()
	elif auto:
		if _to_lake(delta):
			_let_go()
			return
	elif sniper.watch.story and sniper.watch.story.to_pool() and _t > 1.0 and (_t > _f("alone_after") or walk.at.y < D22Dive._l("lowest") + 14.0) and walk.at.y > D22Dive._l("lowest"):
		to_lake()  # (the friends come along: nobody misses the pool)
	else:
		var want := walk.stick
		if want == Vector2.ZERO:
			want = walk._touch.move_vector
		if want == Vector2.ZERO and walk.keyboard:
			want = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var clear := Vector2(walk.at.x - D22Tower.AT.x, walk.at.z - D22Tower.AT.z).length() > 15.0
		var x := want.x if clear or walk.at.y > sniper.height() else 0.0  # (first away from the tower)
		_bank = lerpf(_bank, x, 1.0 - exp(-3.0 * delta))
		heading -= _bank * deg_to_rad(_f("turn")) * delta
		var dive := maxf(-want.y, 0.0)
		var brake := maxf(want.y, 0.0)
		var ahead := lerpf(lerpf(_f("ahead"), _f("ahead_dive"), dive), _f("ahead_brake"), brake)
		var down := lerpf(lerpf(_f("down"), _f("down_dive"), dive), _f("down_brake"), brake)
		if walk._floor(walk.at, 0.0, 3.5) > -INF:  # he pulls both lines before he touches down
			down = minf(down, _f("down_brake"))
		var goal := Vector3.FORWARD.rotated(Vector3.UP, heading) * ahead + Vector3.DOWN * down
		_v = _v.lerp(goal, 1.0 - exp(-3.2 * delta))
	var before := walk.at
	body.velocity = _v
	body.move_and_slide()
	_stay_inside()
	if walk.dive and D22Lake.over(walk.at) and walk.at.y < D22Lake.SURFACE:
		_into_water()
		return
	if body.is_on_wall():
		var n := body.get_wall_normal()
		if Vector3.FORWARD.rotated(Vector3.UP, heading).dot(n) < 0.2:
			heading = lerp_angle(heading, atan2(-n.x, -n.z), 1.0 - exp(-3.0 * delta))
		_v.x = body.velocity.x + n.x * 0.5
		_v.z = body.velocity.z + n.z * 0.5
	_still = _still + delta if before.distance_to(walk.at) < 0.3 * delta else 0.0
	_show(delta)
	if body.is_on_floor() or _still > 0.6:
		_land()


## Nothing to run from or hide behind up there.
func _buttons(shown: bool) -> void:
	for b: Control in [walk._run, walk.cover._button]:
		if b:
			b.modulate.a = 1.0 if shown else 0.0


func _stay_inside() -> void:
	if auto and goal != Vector3.INF:
		return
	var r := D22Plan.AREA.grow(-3.0)
	var p := walk.at
	var in_ := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.z, r.position.y, r.end.y))
	if in_ != Vector2(p.x, p.z):
		walk.at = Vector3(in_.x, p.y, in_.y)
		heading = lerp_angle(heading, atan2(p.x - r.get_center().x, p.z - r.get_center().y), 0.03)


func _show(delta: float) -> void:
	var rig := walk.rig
	var f := Vector3.FORWARD.rotated(Vector3.UP, heading)
	walk.facing = f
	if walk._untouched > 1.0:
		walk.yaw = lerp_angle(walk.yaw, heading, 1.0 - exp(-1.6 * delta))
		walk.pitch = lerpf(walk.pitch, deg_to_rad(_f("fall_tilt" if state == State.FALL else "tilt")), 1.0 - exp(-1.2 * delta))
	var turn := Basis(Vector3.UP, heading)
	if state == State.FALL:
		var lean := -1.2 * smoothstep(0.15, 0.7, _t)
		rig.basis = turn * Basis(Vector3.RIGHT, lean)
		rig.position = walk.at + Vector3.UP * 0.9 - rig.basis.y * 0.9
	else:
		# He hangs under the wing like a pendulum.
		_swing = 0.75 * exp(-_t * 1.3) * cos(_t * 3.6)
		var hang := turn * Basis(Vector3.BACK, -_bank * 0.42) * Basis(Vector3.RIGHT, -_swing + sin(_t * 0.9) * 0.03)
		rig.basis = hang
		rig.position = walk.at + Vector3.UP * 1.5 - hang.y * 1.5
		var k := smoothstep(0.0, 0.7, _t)
		_wing.position = walk.at + Vector3.UP * 1.5
		_wing.basis = hang * Basis.from_scale(Vector3(maxf(k * k, 0.05), maxf(minf(_t * 3.0, 1.0), 0.05), maxf(k, 0.05)))
	AudioCues.set_pitch("sc_wind", clampf(0.55 + _v.length() * 0.03, 0.5, 1.3))


func _land() -> void:
	var quick := state == State.FALL or Vector2(_v.x, _v.z).length() > _f("ahead") * 0.8
	var on_ground := walk.body.is_on_floor()
	state = State.NONE
	AudioCues.stop("sc_wind")
	print("[D22Chute] down at %s after %.0f s in the air (d22_chute.gd _land; [d22_chute] down, ahead)" % [str(walk.at.snapped(Vector3.ONE * 0.1)), seconds])
	if _wing:
		_fold(_wing)
		_wing = null
	_undress()
	walk.rig.basis = Basis(Vector3.UP, heading)
	walk.rig.position = walk.at
	walk.facing = Vector3.FORWARD.rotated(Vector3.UP, heading)
	walk.far_view = 0.0
	_buttons(true)
	walk.flying = false
	if on_ground:
		walk.noise.emit(walk.at, _f("heard"))
		walk.jolt(0.35, 2.0)
		if quick:
			AudioCues.play("pk_roll", 0.9)
			walk.rig.play("pk/roll", 1.15, 0.0)
			await walk._glide(walk.at + walk.facing * walk._room(walk.at, walk.facing, 2.6), 0.75, 0.0)
		else:
			AudioCues.play("pk_land")
			await get_tree().create_timer(0.15).timeout
	lay(roof_at)
	landed.emit()


## The empty wing sinks behind him and is gone.
func _fold(w: MeshInstance3D) -> void:
	var tw := create_tween().set_parallel()
	var to := w.position - Vector3.FORWARD.rotated(Vector3.UP, heading) * 3.0
	to.y = walk.at.y - 0.4
	tw.tween_property(w, "position", to, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(w, "scale", Vector3(0.7, 0.12, 0.8), 1.1)
	tw.chain().tween_property(w, "scale", Vector3(0.02, 0.02, 0.02), 0.6)
	tw.chain().tween_callback(w.queue_free)


func _unhandled_key_input(event: InputEvent) -> void:
	if state == State.FALL and walk.keyboard and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_SPACE:
		open()


## The wing: cells side by side, bent like a bow, with its lines down to his shoulders.
static func _wing_shape() -> ArrayMesh:
	if _wing_mesh:
		return _wing_mesh
	const CELLS := 9
	const SPAN := 7.4
	const HIGH := 4.4
	var rib := func(i: float, v: float, up: bool, puff: float) -> Vector3:  # v 0 = front .. 1 = back
		var u := i / CELLS * 2.0 - 1.0
		var a := u * 0.78
		var out := Vector3(sin(a), cos(a) - 1.0, 0) * (SPAN / 2 / sin(0.78))
		var n := Vector3(sin(a), cos(a), 0)
		var chord := 2.5 * (1.0 - 0.18 * u * u)
		var thick: float = (0.34 * sin(PI * pow(clampf(v * 0.92 + 0.08, 0.0, 1.0), 0.55)) if up else 0.0) + (puff if up else -puff * 0.6)
		return out + n * thick + Vector3(0, HIGH, (v - 0.4) * chord)
	var red := SurfaceTool.new()
	var pale := SurfaceTool.new()
	red.begin(Mesh.PRIMITIVE_TRIANGLES)
	pale.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in CELLS:
		var st := pale if c % 3 == 1 else red
		for up: bool in [true, false]:
			for h in 2:
				for k in 5:
					var p: Array = []
					for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
						var half := (h + q.x) / 2.0
						p.append(rib.call(c + half, (k + q.y) / 5.0, up, 0.09 if half == 0.5 else 0.0))
					for j: int in ([0, 1, 2, 0, 2, 3] if up else [0, 2, 1, 0, 3, 2]):
						st.add_vertex(p[j])
	var mesh := ArrayMesh.new()
	var tints := [Color(0.5, 0.045, 0.04), Color(0.72, 0.66, 0.52)]
	for i in 2:
		var st: SurfaceTool = [red, pale][i]
		st.generate_normals()
		st.commit(mesh)
		var m: StandardMaterial3D = D18Shapes.material(tints[i], 0.8, 0.0, 0.12).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(i, m)
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_LINES)
	for i in range(0, CELLS + 1, 1):
		for v: float in [0.12, 0.5, 0.9]:
			lines.add_vertex(rib.call(float(i), v, false, 0.0))
			lines.add_vertex(Vector3(-0.22 if i * 2 < CELLS else 0.22, 0.1, -0.02))
	lines.commit(mesh)
	mesh.surface_set_material(2, D18Shapes.material(Color(0.6, 0.6, 0.58), 0.9, 0.0, 0.25))
	_wing_mesh = mesh
	return mesh

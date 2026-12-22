class_name D17Spine
extends Node3D
## Draft 17: the Spine Remover's spine: a chain of vertebrae that starts where
## the victim's own spine is, is dragged out through his chest by `hand`,
## swings from it, and falls to the ground on let_go(). A small rope: each
## vertebra keeps its distance to the one before it. Game time, so it slows
## with the slow-mo. While the X-ray lasts it is drawn through the body.
##   var s := D17Spine.pull(parent, rig, hand, count, size, bone, blood, ground)

var _hand: Node3D
var _p: Array[Vector3] = []
var _old: Array[Vector3] = []
var _parts: Array[Node3D] = []
var _mats: Array[StandardMaterial3D] = []
var _seg := 0.05
var _ground := 0.0
var _t := 0.0
var _life := -1.0


static func pull(parent: Node, rig: D4Rig, hand: Node3D, count: int, size: float, bone: Color, blood: Color, ground: float) -> D17Spine:
	var s := D17Spine.new()
	s._hand = hand
	s._ground = ground
	parent.add_child(s)
	var low: Vector3 = (rig.joints["hips"] as Node3D).global_position
	var high: Vector3 = (rig.joints["head"] as Node3D).global_position
	s._seg = low.distance_to(high) / maxf(count - 1, 1)
	for c: Color in [bone, bone.lerp(blood, 0.65)]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.4
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.25
		s._mats.append(m)
	for i in count:
		var at := high.lerp(low, float(i) / maxf(count - 1, 1))
		s._p.append(at)
		s._old.append(at)
		s._parts.append(s._vertebra(size * lerpf(0.75, 1.15, float(i) / count), i))
	s.through_body(true)
	s._draw_parts()
	return s


## A vertebra: the round body, the spike at the back and the two side wings.
func _vertebra(size: float, i: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	for b: Array in [[Vector3(1.0, 0.62, 0.9), Vector3.ZERO, 0], [Vector3(0.3, 0.3, 0.9), Vector3(0, -0.1, -0.8), 1],
			[Vector3(2.1, 0.26, 0.32), Vector3(0, 0, -0.35), 0], [Vector3(0.62, 0.45, 0.62), Vector3(0, -0.5, 0), 1]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = (b[0] as Vector3) * size
		m.mesh = box
		m.position = (b[1] as Vector3) * size
		m.material_override = _mats[1 if (i % 4 == 2) else int(b[2])]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
	return root


func through_body(on: bool) -> void:
	for m in _mats:
		m.no_depth_test = on
		m.render_priority = 3 if on else 0


## The hand opens: it falls, lies `life` seconds, then goes.
func let_go(life: float) -> void:
	_hand = null
	_life = life


func _physics_process(delta: float) -> void:
	_t += delta
	if _life >= 0.0:
		_life -= delta
		if _life < 0.0:
			queue_free()
			return
	for i in _p.size():
		var v := (_p[i] - _old[i]) * 0.96
		_old[i] = _p[i]
		_p[i] += v + Vector3.DOWN * 9.8 * delta * delta
	for pass_ in 8:
		if is_instance_valid(_hand):
			# The top is drawn into the fist over the first moment of the pull.
			_p[0] = _old[0].lerp(_hand.global_position, clampf(_t / 0.12, 0.0, 1.0)) if _t < 0.12 else _hand.global_position
		for i in range(1, _p.size()):
			var d := _p[i] - _p[i - 1]
			var len_ := maxf(d.length(), 0.0001)
			var fix := d * ((len_ - _seg) / len_)
			if i == 1 and is_instance_valid(_hand):
				_p[i] -= fix
			else:
				_p[i] -= fix * 0.5
				_p[i - 1] += fix * 0.5
		for i in _p.size():
			if _p[i].y < _ground:
				_p[i].y = _ground
				_old[i] = _old[i].lerp(_p[i], 0.5)  # (drags on the ground)
	_draw_parts()


func _draw_parts() -> void:
	var back := global_basis.z
	for i in _parts.size():
		var a := _p[maxi(i - 1, 0)]
		var b := _p[mini(i + 1, _p.size() - 1)]
		var up := (a - b).normalized() if a.distance_to(b) > 0.001 else Vector3.UP
		var side := up.cross(back)
		side = side.normalized() if side.length() > 0.05 else up.cross(Vector3.RIGHT).normalized()
		_parts[i].global_transform = Transform3D(Basis(side, up, side.cross(up)), _p[i])

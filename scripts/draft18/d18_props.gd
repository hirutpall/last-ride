class_name D18Props
extends Node3D
## Draft 18: the things Player 1 carries: a bouquet of flowers and the drinks
## bag. Held upright beside a hand (hold), or lying on the auto's seat.

var _hand: Node3D
var _rig: Node3D
var _offset := Vector3.ZERO
var falling := false
var is_bag := false
var rest := 0.1  # how high its middle lies on the ground
var _speed := Vector3.ZERO
var _spin := Vector3.ZERO


static func bouquet() -> D18Props:
	if D26Mallige.on():  # Draft 26: red roses and jasmine in gold paper, made in Blender
		var p := D18Props.new()
		var m := D26Mallige.bouquet_mesh()
		p.add_child(m)
		m.scale = Vector3.ONE * float(Config.value("d26_mallige", "bouquet_size"))
		m.position.y = float(Config.value("d26_mallige", "bouquet_grip"))
		p.rest = float(Config.value("d26_mallige", "bouquet_rest"))
		return p
	var s := D18Shapes.new()
	s.cyl("paper", 0.035, 0.3, Vector3(0, 0.02, 0), "y", 12, 0.13)
	s.cyl("ribbon", 0.055, 0.045, Vector3(0, -0.06, 0), "y", 12)
	for i in 5:
		s.cyl("leaf", 0.008, 0.16, Vector3(0.012 * (i - 2), -0.18, 0.008 * (i % 2)), "y", 6)
	var kinds := ["red", "pink", "white", "red", "yellow"]
	for i in 15:
		var a := TAU * i * 0.382
		var r := 0.125 * sqrt(i / 15.0)
		s.ball(kinds[i % 5], 0.045, Vector3(cos(a) * r, 0.2 - r * 0.45, sin(a) * r), 8)
	for i in 7:
		var a := TAU * i / 7.0
		s.box("leaf", Vector3(0.05, 0.012, 0.11), Vector3(cos(a) * 0.13, 0.15, sin(a) * 0.13), Basis(Vector3.UP, -a + PI / 2.0))
	return _make(s, {"paper": Color(0.9, 0.84, 0.72), "ribbon": Color(0.75, 0.08, 0.15), "leaf": Color(0.13, 0.36, 0.12),
		"red": Color(0.75, 0.02, 0.05), "pink": Color(0.93, 0.45, 0.6), "white": Color(0.95, 0.94, 0.9), "yellow": Color(0.95, 0.75, 0.15)})


static func bag() -> D18Props:
	if D26Cheers.on():  # Draft 26: brown paper round a bottle, made in Blender
		var n := D18Props.new()
		var m := D26Cheers.bag_mesh()
		n.add_child(m)
		m.scale = Vector3.ONE * float(Config.value("d26_cheers", "bag_size"))
		m.position.y = float(Config.value("d26_cheers", "bag_grip"))
		n.is_bag = true
		return n
	var s := D18Shapes.new()
	s.box("paper", Vector3(0.22, 0.27, 0.13), Vector3(0, -0.2, 0))
	s.box("print", Vector3(0.13, 0.08, 0.134), Vector3(0, -0.2, 0))
	for x: float in [-0.05, 0.05]:
		s.cyl("bottle", 0.022, 0.12, Vector3(x, -0.03, 0), "y", 10)
		s.cyl("cap", 0.024, 0.025, Vector3(x, 0.035, 0), "y", 10)
		s.box("handle", Vector3(0.008, 0.09, 0.008), Vector3(x * 1.4, -0.03, 0.05))
	s.box("handle", Vector3(0.15, 0.008, 0.008), Vector3(0, 0.015, 0.05))
	var p := _make(s, {"paper": Color(0.62, 0.45, 0.27), "print": Color(0.5, 0.08, 0.1), "bottle": Color(0.06, 0.2, 0.08), "cap": Color(0.8, 0.62, 0.2), "handle": Color(0.4, 0.28, 0.16)})
	p.is_bag = true
	return p


static func _make(s: D18Shapes, colors: Dictionary) -> D18Props:
	var mats := {}
	for k: String in colors:
		mats[k] = D18Shapes.material(colors[k], 0.7)
	var p := D18Props.new()
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh(mats)
	p.add_child(mi)
	return p


## Follows `rig`'s hand ("l_wrist" / "r_wrist"), upright, turned with him.
func hold(rig: Node3D, joint: String, offset: Vector3) -> void:
	_rig = rig
	_hand = (rig.get("joints") as Dictionary)[joint]
	_offset = offset
	top_level = true
	_follow()


func _follow() -> void:
	global_rotation = Vector3(0, _rig.global_rotation.y, 0)
	global_position = _hand.global_position + global_transform.basis * _offset
	visible = _rig.is_visible_in_tree()


## Lets go: it drops to the ground, tumbling, and stays there.
func drop(push: Vector3) -> void:
	falling = true
	_hand = null
	_speed = push
	_spin = Vector3(randf_range(3, 6), randf_range(-3, 3), randf_range(-5, 5))


func _process(delta: float) -> void:
	if _hand and is_instance_valid(_hand) and is_instance_valid(_rig):
		_follow()
	elif falling:
		_speed.y -= 9.8 * delta
		global_position += _speed * delta
		rotation += _spin * delta
		if global_position.y <= rest and _speed.y < 0.0:
			global_position.y = rest
			rotation = Vector3(PI / 2.0, rotation.y, 0.0)
			falling = false

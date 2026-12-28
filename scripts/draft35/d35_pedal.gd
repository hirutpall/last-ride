class_name D35Pedal
extends SkeletonModifier3D
## Draft 35: the cycle rickshaw (kind "cycle") when Player 1 drives it: GAS is called PEDAL and has to be tapped. Every tap is one
## push; without taps it rolls on and slows down, holding the button does nothing more than one tap. His legs go round with the
## cranks as fast as the rickshaw goes. BRAKE and steering stay as they are. D29Drive uses it (`begin`, `tap`, `step`, `end`).
## Numbers: [d35_pedal].
##   speed after a while (push 0.9, most 12, drag 0.42, roll 0.11): 1 tap a second 1.6 m/s, 4 to 5 taps 5 m/s, 8 taps 7 m/s, faster 8

const CRANK := Vector3(0, 0.36, -0.42)      # (D29Car.rickshaw)
const REACH := 0.158

var car: D29Car
var rig: D4Rig
var taps := 0            # tests
var gap := {}            # tests: metres between ankle and its place
var _todo := 0.0         # m/s still to come from the last taps
var _turn := 0.0
var _button: Label
var _said := ""
var _mill: MeshInstance3D
var _whole: Mesh


static func on() -> bool:
	return Config.has_value("d35_pedal", "enabled") and bool(Config.value("d35_pedal", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d35_pedal", key))


static func begin(c: D29Car, r: D4Rig, gas: TouchButton) -> D35Pedal:
	var p := D35Pedal.new()
	p.name = "Pedal"
	p.car = c
	p.rig = r
	for l: Node in gas.get_children():
		if l is Label:
			p._button = l
	p._said = p._button.text
	p._button.text = str(Config.value("d35_pedal", "text"))
	r.skeleton.add_child(p)
	for n: Node in [r.skeleton.get_node_or_null("Stick"), D19Clothes.of(r)]:      # (before what follows the body)
		if n and n.get_parent() == r.skeleton and n.get_index() < p.get_index():
			r.skeleton.move_child(p, n.get_index())
	p._whole = (c._view as MeshInstance3D).mesh
	(c._view as MeshInstance3D).mesh = D29Car.rickshaw(c.number % 3, false)
	p._mill = MeshInstance3D.new()
	p._mill.mesh = D29Car.cranks()
	p._mill.position = CRANK
	p._mill.layers = 1 | 4
	c._view.add_child(p._mill)
	return p


func end() -> void:
	if is_instance_valid(_button):
		_button.text = _said
	if is_instance_valid(car):
		(car._view as MeshInstance3D).mesh = _whole
	if is_instance_valid(_mill):
		_mill.queue_free()
	car = null
	queue_free()


func tap() -> void:
	taps += 1
	_todo = minf(_todo + f("push"), f("push") * 4.0)


## Before D24Car.drive: what the pushes give and what rolling takes.
func step(delta: float) -> void:
	var fwd := -car.basis.z
	var along := Vector3(car.velocity.x, 0, car.velocity.z).dot(fwd)
	var was := along
	var now := _todo * (1.0 - exp(-2.5 * delta / f("stroke")))
	_todo -= now
	along += now * clampf(1.0 - along / f("most"), 0.0, 1.0)
	along = move_toward(along, 0.0, (f("roll") + f("drag") * absf(along)) * delta)
	car.velocity += fwd * (along - was)
	_turn = fposmod(_turn + maxf(car.speed, 0.0) * delta / f("metres") * TAU, TAU)
	_mill.rotation.x = -_turn


func _process_modification_with_delta(_delta: float) -> void:
	if car == null or not is_instance_valid(car) or not is_instance_valid(rig) or not rig.current().ends_with("sit_steer"):
		return
	var sk := get_skeleton()
	var to := sk.global_transform.affine_inverse() * car._view.global_transform
	for i in 2:
		var side: String = ["Left", "Right"][i]
		var s := -1.0 if i == 0 else 1.0
		var a := _turn + (0.0 if s > 0.0 else PI)
		# The pedal; the ankle is over and behind it, the heel sinks when the foot pushes down.
		var heel := deg_to_rad(16.0 * sin(a) - 4.0)
		var pedal := CRANK + Vector3(s * 0.13, -REACH * cos(a), -REACH * -sin(a))
		var foot := pedal + Vector3(0, 0.105, 0.0) + Vector3(0, 0, 0.105).rotated(Vector3.RIGHT, heel)
		var bone := sk.find_bone(D4Rig.B + side + "Foot")
		var rest := sk.get_bone_global_rest(bone).basis
		D22Legs.leg(sk, side, Transform3D(Basis(Vector3.RIGHT, -heel) * rest, to * foot))
		gap[side] = sk.get_bone_global_pose(bone).origin.distance_to(to * foot)

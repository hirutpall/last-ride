class_name D41Face
extends RefCounted
## Draft 41: Player 1 turns to whom he shoots: the gun, his whole body (while he runs from the waist up, `Twist`), and the camera swings round
## until both stand in the middle of the picture; the thumb on the picture takes it back at once. Numbers: [d41_face].

var gun: D22Pistol
var walk: D22Walk
var foe: D22Sentry
var t := 0.0
var k := 0.0                  # 0..1: how far the camera is in the middle behind him
var twist: Twist


static func on() -> bool:
	return Config.has_value("d41_face", "enabled") and bool(Config.value("d41_face", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d41_face", key))


func _init(p: D22Pistol) -> void:
	gun = p
	walk = p.walk
	twist = Twist.new()
	twist.name = "Face"
	twist.of = self
	twist.active = false
	walk.rig.skeleton.add_child(twist)
	var dodge := walk.rig.skeleton.get_node_or_null("Dodge")
	if dodge:
		walk.rig.skeleton.move_child(twist, dodge.get_index())


## Whom a shot without AIM is meant for: the one he shot at before, else the nearest to the middle of the picture.
func pick() -> D22Sentry:
	if t > 0.0 and _good(foe):
		return foe
	var best: D22Sentry = null
	var least := INF
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, walk.yaw)
	for g in gun.watch.guards:
		if not _good(g):
			continue
		var d := (g.position - walk.at) * Vector3(1, 0, 1)
		var off := rad_to_deg(ahead.angle_to(d.normalized()))
		if d.length() > f("far") or off > f("angle"):
			continue
		var worth := d.length() * (1.0 + off / 30.0) * (1.0 if g.mode == D22Sentry.Mode.SHOOT else 1.6)
		if worth < least and gun.watch.ray(walk.at + Vector3.UP * 1.45, D22Pistol.chest(g)).is_empty():
			least = worth
			best = g
	return best


func _good(g: D22Sentry) -> bool:
	return g != null and is_instance_valid(g) and g.alive() and not g.held and g.shown and g.rig != null


func at(g: D22Sentry) -> void:
	if g and is_instance_valid(g):
		foe = g
		t = f("hold")


## The thumb turns the picture: his.
func let_go() -> void:
	t = 0.0


func step(real: float) -> void:
	t = maxf(t - real, 0.0)
	if t > 0.0 and (foe == null or not is_instance_valid(foe) or foe.rig == null or not foe.alive() and t < f("hold") - 0.5 or gun.aiming or walk.filmed or walk.scoped or walk.busy or gun.rush and gun.rush.on):
		t = 0.0
	k = move_toward(k, 1.0 if t > 0.0 else 0.0, real * 3.0)
	if t > 0.0:
		var p := D22Pistol.chest(foe)
		var d := p - (walk.at + Vector3.UP * 1.4)
		var s := 1.0 - exp(-f("speed") * real)
		walk.yaw = lerp_angle(walk.yaw, atan2(-d.x, -d.z), s)
		walk.pitch = lerpf(walk.pitch, clampf(atan2(d.y, Vector2(d.x, d.z).length()) - deg_to_rad(9.0), deg_to_rad(-50.0), deg_to_rad(30.0)), s)
		walk._untouched = 0.0


## Radians his upper body turns while his legs run on; more than `twist` = his whole body turns.
func turn() -> float:
	if gun._blind <= 0.0 or walk._speed < 0.3 or walk.busy or gun.aiming:
		return 0.0
	return angle_difference(walk.rig.rotation.y, gun.blind_yaw())


func whole() -> bool:
	return gun._blind > 0.0 and absf(angle_difference(atan2(-walk.facing.x, -walk.facing.z), gun.blind_yaw())) > deg_to_rad(f("twist"))


class Twist extends SkeletonModifier3D:
	var of: D41Face
	var now := 0.0

	func _process(delta: float) -> void:
		var most := deg_to_rad(D41Face.f("twist"))
		now = lerpf(now, clampf(of.turn(), -most, most), 1.0 - exp(-16.0 * delta))
		active = absf(now) > 0.01

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		for e: Array in [["Hips", 0.2], ["Spine", 0.3], ["Spine1", 0.5]]:
			var i := sk.find_bone(D4Rig.B + e[0])
			var p := sk.get_bone_global_pose(i)
			p.basis = Basis(Vector3.UP, now * float(e[1])) * p.basis
			sk.set_bone_global_pose(i, p)

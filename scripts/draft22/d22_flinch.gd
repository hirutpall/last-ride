class_name D22Flinch
extends SkeletonModifier3D
## Draft 22: a guard hit by a bullet flinches where it hit him: chest (thrown back, the head whips), belly (he
## folds), left / right shoulder or arm (he spins, that arm flies back), left / right leg (the knee gives way).
## On top of his clip, along the bullet's way, back after [d22_flinch] seconds. Set off by D22Pistol.strike.

const BONES := {
	"chest": "Spine2", "belly": "Spine", "l_shoulder": "LeftArm", "r_shoulder": "RightArm",
	"l_arm": "LeftForeArm", "r_arm": "RightForeArm", "l_leg": "LeftLeg", "r_leg": "RightLeg",
}

var _look := 0.0       # his head and shoulders turned (degrees, + = to his left): look, every frame anew
var _want := 0.0
var _keep := 0.0
var _hits: Array[Dictionary] = []  # {area, way (his own space), t (s)}


static func _f(key: String) -> float:
	return float(Config.value("d22_flinch", key))


static func allowed() -> bool:
	return Config.has_value("d22_flinch", "enabled") and bool(Config.value("d22_flinch", "enabled"))


static func of(r: D4Rig) -> D22Flinch:
	var m := r.skeleton.get_node_or_null("Flinch") as D22Flinch
	if m == null:
		m = D22Flinch.new()
		m.name = "Flinch"
		m.active = false
		r.skeleton.add_child(m)
		D22Reload.before_clothes(m)
	return m


## Where a part of him is (in the world).
static func spot(r: D4Rig, area: String) -> Vector3:
	var s := r.skeleton
	var p := (s.global_transform * s.get_bone_global_pose(s.find_bone(D4Rig.B + str(BONES[area])))).origin
	return p + Vector3.UP * (0.06 if area in ["chest", "belly"] else 0.0)


## The part next to the line of a bullet (world).
static func area_at(r: D4Rig, at: Vector3, way: Vector3) -> String:
	var best := "chest"
	var least := INF
	for k: String in BONES:
		var d := (spot(r, k) - at).cross(way.normalized()).length()
		if d < least:
			least = d
			best = k
	return best


## `much`: so strongly, `after`: so many seconds later.
func hit(area: String, way: Vector3, much := 1.0, after := 0.0) -> void:
	var w := get_skeleton().global_basis.orthonormalized().inverse() * way
	w.y = 0.0
	_hits.append({"area": area, "way": w.normalized() if w.length() > 0.01 else Vector3.FORWARD, "t": -after, "much": much})
	if _hits.size() > 3:
		_hits.pop_front()
	active = true


## He looks to the side (a guard in cover, D22Shootout); it goes back by itself when nobody asks for it any more.
func look(deg: float) -> void:
	if deg == 0.0 and _look == 0.0:
		return
	_want = deg
	_keep = 0.15
	active = true


func _process(delta: float) -> void:
	_keep -= delta
	_look = move_toward(_look, _want if _keep > 0.0 else 0.0, delta * 260.0)
	for i in range(_hits.size() - 1, -1, -1):
		_hits[i]["t"] += delta
		if _hits[i]["t"] >= _f("seconds"):
			_hits.remove_at(i)
	active = not _hits.is_empty() or _look != 0.0 or _keep > 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if _look != 0.0:
		_turn(sk, "Spine1", Vector3.UP, _look * 0.25)
		_turn(sk, "Neck", Vector3.UP, _look * 0.6)
	for h in _hits:
		var x: float = maxf(h["t"], 0.0) / _f("seconds")
		_bend(sk, h["area"], h["way"], smoothstep(0.0, 0.14, x) * (1.0 - smoothstep(0.32, 1.0, x)) * _f("much") * float(h["much"]))


func _bend(sk: Skeleton3D, area: String, way: Vector3, k: float) -> void:
	var over := Vector3.UP.cross(way)  # turning about this he goes where the bullet goes
	var s := 1.0 if area.begins_with("l_") else -1.0
	var side := "Left" if s > 0.0 else "Right"
	var other := "Right" if s > 0.0 else "Left"
	var round_ := signf(Vector3(s, 0, 0).cross(way).y + 0.001)
	match area.trim_prefix("l_").trim_prefix("r_"):
		"belly":
			_shift(sk, way * 0.1 * k + Vector3.DOWN * 0.03 * k)
			_turn(sk, "Spine", Vector3.RIGHT, 30.0 * k)
			_turn(sk, "Spine1", Vector3.RIGHT, 16.0 * k)
			_turn(sk, "Neck", Vector3.RIGHT, 16.0 * k)
			for a: String in ["Left", "Right"]:
				_turn(sk, a + "Arm", Vector3.RIGHT, 14.0 * k)
				_turn(sk, a + "ForeArm", Vector3.UP, (-34.0 if a == "Left" else 34.0) * k)
		"torso":  # (Player 1 behind his shield: the arms keep their hold)
			_shift(sk, way * 0.09 * k)
			_turn(sk, "Spine", over, 10.0 * k)
			_turn(sk, "Spine1", over, 15.0 * k)
			_turn(sk, "Neck", over, -16.0 * k)
			if area != "torso":
				_turn(sk, "Spine", Vector3.UP, 16.0 * round_ * k)
				_turn(sk, "Neck", Vector3.UP, -10.0 * round_ * k)
		"shoulder", "arm":
			var arm := area.ends_with("arm")
			_turn(sk, "Spine", Vector3.UP, (12.0 if arm else 22.0) * round_ * k)
			_turn(sk, "Spine1", Vector3.UP, (10.0 if arm else 20.0) * round_ * k)
			_turn(sk, "Spine1", over, (4.0 if arm else 11.0) * k)
			_turn(sk, "Neck", Vector3.UP, -14.0 * round_ * k)
			_turn(sk, side + "Arm", over, -(38.0 if arm else 52.0) * k)
			_turn(sk, side + "ForeArm", over, -(46.0 if arm else 12.0) * k)
		"leg":
			_shift(sk, Vector3(s * 0.05, -0.13, 0.0) * k)
			for a: String in [side, other]:
				var b := 1.0 if a == side else 0.62
				_turn(sk, a + "UpLeg", Vector3.RIGHT, -46.0 * b * k)
				_turn(sk, a + "Leg", Vector3.RIGHT, 88.0 * b * k)
				_turn(sk, a + "Foot", Vector3.RIGHT, -42.0 * b * k)
			_turn(sk, "Spine", Vector3.RIGHT, 20.0 * k)
			_turn(sk, "Spine", Vector3.BACK, -14.0 * s * k)
			_turn(sk, "Neck", Vector3.RIGHT, 10.0 * k)
			_turn(sk, side + "Arm", Vector3.RIGHT, -18.0 * k)
		_:
			_shift(sk, way * 0.07 * k)
			_turn(sk, "Spine", over, 9.0 * k)
			_turn(sk, "Spine1", over, 17.0 * k)
			_turn(sk, "Neck", over, -24.0 * k)
			for a: String in ["Left", "Right"]:
				_turn(sk, a + "Arm", over, 24.0 * k)
				_turn(sk, a + "Arm", Vector3.BACK, (16.0 if a == "Left" else -16.0) * k)


func _turn(sk: Skeleton3D, bone: String, about: Vector3, deg: float) -> void:
	var i := sk.find_bone(D4Rig.B + bone)
	if i < 0 or about.length() < 0.01:
		return
	var p := sk.get_bone_global_pose(i)
	p.basis = Basis(about.normalized(), deg_to_rad(deg)) * p.basis
	sk.set_bone_global_pose(i, p)


func _shift(sk: Skeleton3D, by: Vector3) -> void:
	var i := sk.find_bone(D4Rig.B + "Hips")
	var p := sk.get_bone_global_pose(i)
	p.origin += by
	sk.set_bone_global_pose(i, p)

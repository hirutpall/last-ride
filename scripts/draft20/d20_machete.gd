class_name D20Machete
extends D20Stick
## Draft 20 step 4: the machete in Player 1's hand; as D20Stick, but the place in the clips
## (D20Blade) is the fist, and the blade turns its edge the way it goes.
##   var m := D20Machete.new(); m.hold(rig)

const LENGTH := 0.72  # from the fist to the point

var _edge := Vector3.UP
var _tip_was := Vector3.INF


static func on() -> bool:
	return Config.has_value("d20_machete", "enabled") and bool(Config.value("d20_machete", "enabled"))


func _init() -> void:
	lib = D20Blade.LIB
	loose_back = 0.0


func _ends() -> Vector2:
	return Vector2(LENGTH, 0.0)


## The point at +z, the edge at -y; the same machete as the enemies'.
static func blade_model() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not D20Roof._weapon_mesh.has("machete"):
		D20Roof.weapon_mesh("machete")
	var turned := MeshInstance3D.new()
	turned.mesh = D20Roof._weapon_mesh["machete"]
	turned.rotation.y = PI
	mi.add_child(turned)
	return mi


func _make() -> void:
	_long = LENGTH
	model = blade_model()


func _turned(at: Transform3D, delta: float) -> Transform3D:
	var z := at.basis.z.normalized()
	if z.length() < 0.5:
		return at  # (the hand has no size in this one frame)
	var to := (at.origin + z * LENGTH)
	if _tip_was != Vector3.INF and delta > 0.0:
		var went := (to - _tip_was).slide(z)
		if went.length() / delta > 2.5:
			_edge = _edge.slide(z).normalized().slerp(-went.normalized(), 1.0 - exp(-40.0 * delta)) if absf(_edge.slide(z).normalized().dot(went.normalized())) < 0.99 else -went.normalized()
	_tip_was = to
	var y := _edge.slide(z)
	y = y.normalized() if y.length() > 0.05 else Vector3.UP.slide(z).normalized()
	_edge = y
	return Transform3D(Basis(y.cross(z), y, z), at.origin)


func _trace(there: Transform3D, delta: float) -> void:
	tip = there.origin + there.basis.z.normalized() * LENGTH
	tail = there.origin
	var mid := there.orthonormalized()
	mid.origin += mid.basis.z * LENGTH * 0.5
	_swish.draw(mid, LENGTH, delta, [1.0])

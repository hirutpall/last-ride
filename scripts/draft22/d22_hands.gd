class_name D22Hands
extends RefCounted
## Draft 22: hands with fingers for whoever carries a gun, instead of the cube fists. One mesh per pose, shared
## by everybody, in the colour of his skin; D22Reload changes the pose while he reloads or grabs somebody.
##   D22Hands.give(rig)     D22Hands.pose(rig, 0, "hold")   (0 = left, 1 = right)
## A hand as built here: wrist at the origin, fingers along +y, palm towards +z, the thumb at -x (left), +x (right).
## Switch: [d22_reload] hands.

## How far each joint of the fingers is bent (degrees), the first finger, the thumb: [out, bent to the palm].
const POSES := {
	"rest": {"all": [24, 34, 22], "first": [16, 26, 16], "thumb": [30, 25]},
	"open": {"all": [6, 10, 6], "first": [0, 6, 4], "thumb": [48, 5]},
	"fist": {"all": [72, 92, 50], "first": [70, 90, 50], "thumb": [12, 62]},
	"hold": {"all": [58, 72, 30], "first": [12, 14, 6], "thumb": [14, 48]},
	"cup": {"all": [38, 62, 34], "first": [32, 56, 30], "thumb": [16, 18]},
	"over": {"all": [48, 66, 30], "first": [44, 62, 28], "thumb": [22, 52]},
	"clutch": {"all": [50, 78, 45], "first": [44, 74, 40], "thumb": [30, 60]},
	"grip": {},   # round a pistol's grip, built in the gun's own space
	"loose": {},  # the same, the fingers open: the gun hops
	"check": {},  # it holds the gun from above: the fingers over the slide, the first one up
}

static var _meshes := {}


static func allowed() -> bool:
	return D22Reload.allowed() and Config.has_value("d22_reload", "hands") and bool(Config.value("d22_reload", "hands"))


static func _box_of(rig: D4Rig, side: int) -> MeshInstance3D:
	var joint: Node = rig.joints[["l_wrist", "r_wrist"][side]]
	if joint.has_meta("fist"):
		return joint.get_meta("fist") if is_instance_valid(joint.get_meta("fist")) else null
	for c in joint.get_children():
		if c is MeshInstance3D and c.mesh is BoxMesh and c.name != "Pistol" and c != rig.phone:
			joint.set_meta("fist", c)
			return c
	return null


static func give(rig: D4Rig) -> void:
	if allowed():
		pose(rig, 0, "rest")
		pose(rig, 1, "grip")


static func pose(rig: D4Rig, side: int, what: String) -> void:
	if not allowed():
		return
	var m := _box_of(rig, side)
	if m == null or str(m.get_meta("pose", "")) == what:
		return
	m.set_meta("pose", what)
	m.mesh = _mesh(side, what)
	m.transform = Transform3D()
	if what in ["grip", "loose", "check"]:  # (wherever the reload moves the gun, the hand goes with it)
		m.transform = rig.get_meta("grip") if rig.has_meta("grip") else _gun_home(rig)


## Where a pistol lies in the right hand (as D20Capture._give_pistol puts it).
static func _gun_home(rig: D4Rig) -> Transform3D:
	var gun := rig.find_child("Pistol", true, false) as Node3D
	var t: Transform3D = gun.transform if gun else Transform3D(Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), Vector3(0, 0.11, -0.05))
	rig.set_meta("grip", t)
	return t


static func _mesh(side: int, what: String) -> Mesh:
	var key := "%d %s" % [side, what]
	if _meshes.has(key):
		return _meshes[key]
	var s := D18Shapes.new()
	if what in ["grip", "loose", "check"]:
		_grip(s, what)
	else:
		_hand(s, POSES[what], -1.0 if side == 0 else 1.0)
	var out := s.mesh({"skin": D18Shapes.material(Color.WHITE, 0.8)})
	_meshes[key] = out
	return out


static func _hand(s: D18Shapes, p: Dictionary, thumb: float) -> void:
	s.box("skin", Vector3(0.062, 0.05, 0.05), Vector3(0, 0.0, 0))
	s.box("skin", Vector3(0.09, 0.082, 0.036), Vector3(0, 0.058, 0))
	s.box("skin", Vector3(0.036, 0.055, 0.03), Vector3(thumb * 0.028, 0.045, 0.02))  # the ball of the thumb
	for i in 4:
		var bend: Array = p["first"] if i == 0 else p["all"]
		var at := Vector3(thumb * (0.034 - i * 0.0225), 0.094 - (0.008 if i == 3 else 0.0), 0.0)
		var a := 0.0
		var long: float = [1.0, 1.08, 1.0, 0.82][i]
		for j in 3:
			a += deg_to_rad(bend[j])
			var l: float = [0.036, 0.029, 0.023][j] * long
			var b := Basis(Vector3.RIGHT, a)
			s.box("skin", Vector3(0.0205, l + 0.008, 0.023 - j * 0.0015), at + b.y * l * 0.5, b)
			at += b.y * l
	var out: Array = p["thumb"]
	var t := Vector3(thumb * 0.042, 0.03, 0.012)
	var tb := Basis(Vector3.BACK, -thumb * deg_to_rad(out[0]))
	for j in 2:
		tb = Basis(Vector3.RIGHT, deg_to_rad(out[1]) * (0.6 if j == 0 else 0.5)) * tb
		s.box("skin", Vector3(0.024, 0.046, 0.024), t + tb.y * 0.019, tb)
		t += tb.y * 0.038


## The right hand round the grip: palm on its right and back, three fingers round the front, the first one along
## the trigger, the thumb on the left. x to the right, y up, -z the muzzle; the grip's middle is (0, -0.035, 0.012).
static func _grip(s: D18Shapes, what: String) -> void:
	s.box("skin", Vector3(0.062, 0.062, 0.05), Vector3(0.004, -0.05, 0.108))
	s.box("skin", Vector3(0.05, 0.088, 0.062), Vector3(0.012, -0.04, 0.062))
	s.box("skin", Vector3(0.04, 0.026, 0.036), Vector3(0.0, 0.006, 0.054))  # between thumb and finger
	if what == "check":  # (the hand sits 5 cm higher: the slide is where the grip was)
		s.box("skin", Vector3(0.026, 0.06, 0.06), Vector3(0.03, -0.035, 0.022))
		for i in 3:
			var z := -0.006 + i * 0.0235
			s.box("skin", Vector3(0.021, 0.05, 0.0215), Vector3(0.03, 0.002, z), Basis(Vector3.BACK, 0.12))
			s.box("skin", Vector3(0.05, 0.02, 0.0215), Vector3(0.004, 0.03, z), Basis(Vector3.BACK, 0.1))
			s.box("skin", Vector3(0.02, 0.036, 0.0205), Vector3(-0.026, 0.014, z))
		s.box("skin", Vector3(0.021, 0.045, 0.021), Vector3(0.031, 0.0, -0.032))
		s.box("skin", Vector3(0.0205, 0.045, 0.021), Vector3(0.028, 0.04, -0.036), Basis(Vector3.RIGHT, -0.15))
		s.box("skin", Vector3(0.02, 0.036, 0.02), Vector3(0.024, 0.077, -0.04), Basis(Vector3.RIGHT, -0.05))
		s.box("skin", Vector3(0.023, 0.024, 0.05), Vector3(-0.026, -0.03, 0.03))
		s.box("skin", Vector3(0.021, 0.022, 0.04), Vector3(-0.025, -0.032, -0.01))
		return
	s.box("skin", Vector3(0.026, 0.088, 0.06), Vector3(0.029, -0.042, 0.022))
	if what == "loose":  # only thumb and palm hold it, the fingers fly open
		for i in 4:
			var y := 0.004 - i * 0.0235
			var b := Basis(Vector3.UP, -0.35) * Basis(Vector3.RIGHT, 0.25 - i * 0.16)
			s.box("skin", Vector3(0.021, 0.0205, 0.046), Vector3(0.034, y, -0.022), b)
			s.box("skin", Vector3(0.02, 0.02, 0.05), Vector3(0.046, y + 0.008 - i * 0.004, -0.064), b)
		s.box("skin", Vector3(0.023, 0.024, 0.05), Vector3(-0.025, -0.012, 0.022))
		s.box("skin", Vector3(0.021, 0.022, 0.036), Vector3(-0.025, -0.012, -0.014))
		return
	for i in 3:
		var y := -0.024 - i * 0.0235
		var z := i * 0.004
		s.box("skin", Vector3(0.022, 0.0215, 0.04), Vector3(0.029, y, -0.018 + z))
		s.box("skin", Vector3(0.052, 0.0215, 0.022), Vector3(0.004, y, -0.034 + z))
		s.box("skin", Vector3(0.02, 0.0205, 0.042), Vector3(-0.024, y, -0.012 + z))
	s.box("skin", Vector3(0.02, 0.022, 0.052), Vector3(0.027, 0.006, -0.02))
	s.box("skin", Vector3(0.028, 0.018, 0.02), Vector3(0.012, 0.004, -0.05))
	s.box("skin", Vector3(0.022, 0.023, 0.046), Vector3(-0.024, 0.006, 0.026))
	s.box("skin", Vector3(0.02, 0.021, 0.036), Vector3(-0.024, 0.012, -0.01))

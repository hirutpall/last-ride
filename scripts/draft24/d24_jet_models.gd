class_name D24JetModels
extends RefCounted
## Draft 24: the two jetpacks as things: `pack` the big one for the back (its nozzles: NOZZLES), `advanced` the slim parts
## on hands, feet and chest. `on` puts them on a figure, `off` takes them away. Used by D24Jet and in the store (D24Robotics).

const NOZZLES := [Vector3(-0.2, -0.47, 0.03), Vector3(0.2, -0.47, 0.03)]
const SMALL := [Vector3(-0.115, -0.275, 0.0), Vector3(0.115, -0.275, 0.0)]


## Draft 28 (designer: too bulky): the small pack and the thin bands. [d28_jet] small = false: as before.
static func small() -> bool:
	return Config.has_value("d28_jet", "small") and bool(Config.value("d28_jet", "small"))


static func nozzle(i: int) -> Vector3:
	return SMALL[i] if small() else NOZZLES[i]


static var _pack: Mesh
static var _parts := {}


static func _mats(glow: Color) -> Dictionary:
	return {"shell": D18Shapes.material(Color(0.62, 0.65, 0.7), 0.3, 0.55), "dark": D18Shapes.material(Color(0.05, 0.055, 0.065), 0.45, 0.4), "red": D18Shapes.material(Color(0.55, 0.05, 0.03), 0.35, 0.3), "hot": D18Shapes.material(Color(0.12, 0.09, 0.08), 0.5, 0.8), "glow": D18Shapes.material(glow, 0.4, 0.0, 3.0)}


## Its middle between the shoulders; behind is +Z (as D22Chute's).
static func pack_mesh() -> Mesh:
	if _pack == null and small():
		var s := D18Shapes.new()
		s.box("dark", Vector3(0.17, 0.3, 0.05), Vector3(0, 0.02, -0.055))
		s.box("shell", Vector3(0.1, 0.26, 0.07), Vector3(0, 0.03, -0.005))
		s.box("glow", Vector3(0.022, 0.06, 0.01), Vector3(0, 0.08, 0.032))
		for x: float in [-0.115, 0.115]:
			var k := signf(x)
			s.cyl("shell", 0.055, 0.28, Vector3(x, 0.03, 0.0), "y", 14)
			s.cyl("red", 0.057, 0.025, Vector3(x, 0.115, 0.0), "y", 14)
			s.cyl("dark", 0.038, 0.04, Vector3(x, 0.185, 0.0), "y", 12)
			s.cyl("dark", 0.036, 0.06, Vector3(x, -0.14, 0.0), "y", 12)
			s.cyl("hot", 0.052, 0.08, Vector3(x, -0.205, 0.0), "y", 14)
			s.cyl("glow", 0.04, 0.008, Vector3(x, -0.25, 0.0), "y", 12)
			s.box("dark", Vector3(0.2, 0.026, 0.026), Vector3(k * 0.215, -0.2, -0.05))       # the handles stay where his hands are
			s.box("dark", Vector3(0.024, 0.024, 0.42), Vector3(k * 0.31, -0.2, -0.26))
			s.box("red", Vector3(0.028, 0.1, 0.028), Vector3(k * 0.31, -0.14, -0.46))
			s.box("dark", Vector3(0.032, 0.5, 0.014), Vector3(k * 0.12, 0.05, -0.31))
			s.box("dark", Vector3(0.032, 0.014, 0.26), Vector3(k * 0.12, 0.29, -0.19))
		s.box("dark", Vector3(0.3, 0.03, 0.014), Vector3(0, -0.05, -0.31))
		_pack = s.mesh(_mats(Color(1.0, 0.5, 0.15)))
	if _pack == null:
		var s := D18Shapes.new()
		s.box("dark", Vector3(0.3, 0.52, 0.1), Vector3(0, 0, -0.06))
		s.box("shell", Vector3(0.2, 0.46, 0.17), Vector3(0, 0.02, 0.05))
		s.box("red", Vector3(0.1, 0.3, 0.02), Vector3(0, 0.04, 0.145))
		s.box("glow", Vector3(0.05, 0.05, 0.02), Vector3(0, 0.12, 0.158))
		for x: float in [-0.2, 0.2]:
			s.cyl("shell", 0.105, 0.5, Vector3(x, 0.02, 0.03), "y", 14)
			s.cyl("red", 0.108, 0.06, Vector3(x, 0.17, 0.03), "y", 14)
			s.cyl("dark", 0.075, 0.08, Vector3(x, 0.31, 0.03), "y", 12)
			s.cyl("glow", 0.108, 0.018, Vector3(x, -0.1, 0.03), "y", 14)
			s.cyl("dark", 0.07, 0.1, Vector3(x, -0.28, 0.03), "y", 12)
			s.cyl("hot", 0.1, 0.12, Vector3(x, -0.38, 0.03), "y", 14)
			s.cyl("glow", 0.075, 0.012, Vector3(x, -0.445, 0.03), "y", 12)
			var k := signf(x)
			s.box("dark", Vector3(0.05, 0.34, 0.02), Vector3(x + k * 0.13, 0.02, 0.03))
			s.box("dark", Vector3(0.045, 0.04, 0.44), Vector3(k * 0.31, -0.2, -0.26))   # the arm with the handle
			s.box("dark", Vector3(0.12, 0.05, 0.05), Vector3(k * 0.27, -0.2, -0.05))
			s.box("red", Vector3(0.04, 0.13, 0.04), Vector3(k * 0.31, -0.13, -0.46))
			s.box("dark", Vector3(0.05, 0.5, 0.02), Vector3(k * 0.12, 0.05, -0.31))      # belts over his chest
			s.box("dark", Vector3(0.05, 0.02, 0.26), Vector3(k * 0.12, 0.29, -0.19))
		s.box("dark", Vector3(0.32, 0.045, 0.02), Vector3(0, -0.05, -0.31))
		_pack = s.mesh(_mats(Color(1.0, 0.5, 0.15)))
	return _pack


static func _part(what: String) -> Mesh:
	if not _parts.has(what):
		var s := D18Shapes.new()
		match what + (" small" if small() else ""):
			"hand small":      # a thin dark band, a small lens in the palm
				s.cyl("dark", 0.043, 0.016, Vector3.ZERO, "y", 18)
				s.cyl("glow", 0.0436, 0.003, Vector3.ZERO, "y", 18)
				s.box("glow", Vector3(0.026, 0.01, 0.026), Vector3(0, -0.1, 0))
			"foot small":
				s.cyl("dark", 0.054, 0.018, Vector3(0, 0.05, 0), "y", 18)
				s.cyl("glow", 0.0546, 0.003, Vector3(0, 0.05, 0), "y", 18)
			"spine small":
				s.box("dark", Vector3(0.026, 0.2, 0.012), Vector3(0, 0, 0.008))
				s.box("glow", Vector3(0.005, 0.15, 0.014), Vector3(0, 0, 0.007))
			"hand":      # a cuff, a slim plate over the back of the hand, the lens in the palm
				s.box("shell", Vector3(0.105, 0.09, 0.09), Vector3(0, 0, 0))
				s.box("red", Vector3(0.11, 0.025, 0.095), Vector3(0, 0.02, 0))
				s.box("glow", Vector3(0.05, 0.02, 0.05), Vector3(0, -0.1, 0))
			"foot":
				s.box("shell", Vector3(0.12, 0.11, 0.13), Vector3(0, 0.05, 0))
				s.box("red", Vector3(0.125, 0.03, 0.135), Vector3(0, 0.08, 0))
				s.box("glow", Vector3(0.13, 0.014, 0.14), Vector3(0, 0.012, 0))
			"spine":     # a flat strip down his back: no pack
				s.box("dark", Vector3(0.09, 0.36, 0.03), Vector3.ZERO)
				s.box("glow", Vector3(0.016, 0.28, 0.034), Vector3.ZERO)
		_parts[what] = s.mesh(_mats(Color(0.55, 0.9, 1.0)))
	return _parts[what]


static func _hang(rig: D4Rig, bone_: String, mesh: Mesh, at: Vector3, turn := Basis()) -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var bone := rig._attach(bone_)
	bone.name = "Jet" + bone_
	bone.add_child(m)
	var rest := rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(bone.bone_name))
	m.transform = rest.affine_inverse() * Transform3D(turn, rig._rest(bone_) + at)
	return m


## Puts it on: kind "pack" or "advanced". What it returns goes back to `off`.
static func on(rig: D4Rig, kind: String) -> Array:
	var out: Array = []
	if kind == "pack":
		# (the figure looks along +Z in its own rest: turned round)
		out.append(_hang(rig, "Spine2", pack_mesh(), Vector3(0, 0.0, -0.2), Basis(Vector3.UP, PI)))
	else:
		for k in 2:
			var side: String = ["Left", "Right"][k]
			var d := (rig._rest(side + "Hand") - rig._rest(side + "ForeArm")).normalized()
			var x := d.cross(Vector3.FORWARD).normalized()
			out.append(_hang(rig, side + "Hand", _part("hand"), d * -0.02, Basis(x, -d, x.cross(-d))))
			out.append(_hang(rig, side + "Foot", _part("foot"), Vector3(0, -0.02, 0.0)))
		if D25Hero.hero(rig):  # Draft 25: round his real trousers and sleeves
			var wide: Array = D25Hero._h("cuffs")
			for k in out.size():
				var w := float(wide[(k + 1) % 2])
				(out[k] as Node3D).scale = Vector3(w, 1.0, w)
				if k % 2 == 1:
					(out[k] as Node3D).position.z += 0.02
		out.append(_hang(rig, "Spine1", _part("spine"), Vector3(0, 0.08, -0.125)))
	return out


static func off(parts: Array) -> void:
	for p: Node3D in parts:
		if is_instance_valid(p):
			p.get_parent().queue_free()

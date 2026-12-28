class_name D22Doings
extends RefCounted
## Draft 22: what the guards do at the places of their rounds ([d22_watch] do_*): stand, check the
## area, smoke, telephone, talk in twos, watch TV, sleep on a chair. The clips (library "do"), the
## cigarette and the telephone (left hand; the pistol stays in the right), chairs and TV sets.
##   D22Doings.give(rig); D22Doings.hold(sentry, "smoke")

const TOPS := {
	"cig_up": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.22, -0.75, 0.6), Vector3(0.22, -1, 0.0)], "fore": [Vector3(-0.42, 0.95, 0.28), Vector3(0.0, -1, 0.2)]},
	"cig_down": {"spine": Vector3(0, 1, -0.03), "chest": Vector3(0, 1, -0.05), "neck": Vector3(0.1, 1, -0.12), "arm": [Vector3(0.28, -1, 0.15), Vector3(0.22, -1, 0.0)], "fore": [Vector3(0.05, -0.55, 0.8), Vector3(0.0, -1, 0.2)]},
	"phone": {"spine": Vector3(0, 1, 0.03), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0.14, 1, 0.12), "arm": [Vector3(0.55, -0.72, 0.4), Vector3(0.25, -1, 0.05)], "fore": [Vector3(-0.42, 1, 0.12), Vector3(-0.1, -0.7, 0.7)]},
	"phone2": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0.04, 1, 0.0), "neck": Vector3(0.14, 1, 0.0), "arm": [Vector3(0.6, -0.68, 0.38), Vector3(0.35, -0.8, 0.35)], "fore": [Vector3(-0.44, 1, 0.12), Vector3(0.1, -0.1, 1)]},
	"talk1": {"spine": Vector3(0, 1, 0.03), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.3, -0.85, 0.35), Vector3(0.22, -1, 0.05)], "fore": [Vector3(0.0, 0.35, 1), Vector3(0.0, -0.9, 0.35)]},
	"talk2": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(-0.05, 1, 0.0), "neck": Vector3(0.06, 1, 0.02), "arm": [Vector3(0.5, -0.8, 0.3), Vector3(0.25, -1, 0.1)], "fore": [Vector3(0.55, 0.15, 0.9), Vector3(0.0, -0.8, 0.5)]},
	"talk3": {"spine": Vector3(0, 1, -0.04), "chest": Vector3(0, 1, -0.06), "neck": Vector3(-0.05, 1, 0.12), "arm": [Vector3(0.25, -1, 0.1), Vector3(0.22, -1, 0.05)], "fore": [Vector3(-0.1, -0.7, 0.7), Vector3(0.0, -0.95, 0.25)]},
	"easy": {"spine": Vector3(0, 1, -0.16), "chest": Vector3(0, 1, -0.1), "neck": Vector3(0, 1, 0.16), "arm": [Vector3(0.3, -0.9, 0.3), Vector3(0.3, -0.9, 0.3)], "fore": [Vector3(-0.25, -0.35, 1), Vector3(-0.2, -0.3, 1)]},
	"laugh": {"spine": Vector3(0, 1, -0.05), "chest": Vector3(0, 1, 0.08), "neck": Vector3(0, 1, -0.05), "arm": [Vector3(0.35, -0.85, 0.4), Vector3(0.3, -0.9, 0.3)], "fore": [Vector3(-0.2, 0.0, 1), Vector3(-0.2, -0.3, 1)]},
	"doze": {"spine": Vector3(0, 1, -0.06), "chest": Vector3(0.05, 1, 0.12), "neck": Vector3(0.18, 0.62, 0.8), "arm": [Vector3(0.25, -0.95, 0.2), Vector3(0.25, -0.95, 0.2)], "fore": [Vector3(-0.45, -0.3, 1), Vector3(-0.4, -0.3, 1)]},
	"hail1": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.25, -1, 0.1), Vector3(0.55, 0.45, 0.35)], "fore": [Vector3(-0.1, -0.85, 0.4), Vector3(0.35, 1, 0.1)]},
	"hail2": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.25, -1, 0.1), Vector3(0.5, 0.5, 0.4)], "fore": [Vector3(-0.1, -0.85, 0.4), Vector3(-0.3, 1, 0.2)]},
	"chant1": {"spine": Vector3(0, 1, -0.03), "chest": Vector3(0, 1, -0.02), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.25, -1, 0.1), Vector3(0.38, 0.8, 0.3)], "fore": [Vector3(-0.1, -0.7, 0.6), Vector3(0.05, 1, 0.1)]},
	"chant2": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.03), "neck": Vector3(0, 1, 0.03), "arm": [Vector3(0.25, -1, 0.1), Vector3(0.5, 0.2, 0.55)], "fore": [Vector3(-0.1, -0.7, 0.6), Vector3(0.0, 1, 0.25)]},
	"toss1": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.25, -1, 0.1), Vector3(0.45, -0.85, -0.1)], "fore": [Vector3(0.0, -0.85, 0.4), Vector3(-0.1, 0.4, 1)]},
	"toss2": {"spine": Vector3(0, 1, 0.03), "chest": Vector3(0, 1, 0.04), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.25, -1, 0.1), Vector3(0.4, -0.45, 0.8)], "fore": [Vector3(0.0, -0.85, 0.4), Vector3(0.3, -0.35, 1)]},
	"doze2": {"spine": Vector3(0, 1, -0.03), "chest": Vector3(0.05, 1, 0.18), "neck": Vector3(0.2, 0.5, 0.9), "arm": [Vector3(0.25, -0.95, 0.2), Vector3(0.25, -0.95, 0.2)], "fore": [Vector3(-0.45, -0.3, 1), Vector3(-0.4, -0.3, 1)]},
}
const CLIPS := {
	"hail": [[0.0, "hail1", "stand", [0, 0, 0]], [0.3, "hail2", "stand", [1, 0, 0]], [0.6, "hail1", "stand", [0, 0, 0]], [0.9, "hail2", "stand", [1, 0, 0]], [1.2, "hail1", "stand", [0, 0, 0]]],
	"chant": [[0.0, "talk3", "stand", [0, 0, 0]], [0.28, "chant1", "stand", [-2, 0, 0]], [0.5, "chant2", "stand", [2, 0, 0]], [0.72, "chant1", "stand", [-2, 0, 0]], [0.94, "chant2", "stand", [2, 0, 0]], [1.16, "chant1", "stand", [-2, 0, 0]], [1.5, "chant2", "stand", [0, 0, 0]], [2.0, "talk3", "stand", [0, 0, 0]]],
	"toss": [[0.0, "talk3", "stand", [0, 0, 0]], [0.35, "toss1", "stand", [0, -8, 0]], [0.55, "toss2", "stand", [2, 8, 0]], [0.75, "toss2", "stand", [2, 6, 0]], [1.2, "talk3", "stand", [0, 0, 0]]],
	"smoke": [[0.0, "cig_down", "stand", [0, 0, 0]], [1.5, "cig_down", "stand", [0, 2, 0]], [2.0, "cig_up", "stand", [0, 0, 0]], [3.0, "cig_up", "stand", [0, 0, 0]], [3.6, "cig_down", "stand", [-2, 0, 0]], [5.6, "cig_down", "stand", [0, 0, 0]]],
	"phone": [[0.0, "phone", "stand", [0, 0, 0]], [1.2, "phone2", "stand", [0, 4, 0]], [2.0, "phone", "stand", [2, 0, 0]], [3.4, "phone2", "stand", [0, -5, 0]], [4.4, "phone", "stand", [0, 0, 0]]],
	"talk": [[0.0, "talk3", "stand", [0, 0, 0]], [0.5, "talk1", "stand", [0, 2, 0]], [0.9, "talk2", "stand", [0, 0, 0]], [1.4, "talk1", "stand", [2, -2, 0]], [2.0, "talk2", "stand", [0, 0, 0]], [2.6, "talk3", "stand", [0, 0, 0]], [4.6, "talk3", "stand", [0, 3, 0]], [5.2, "talk3", "stand", [0, 0, 0]]],
	"tv": [[0.0, "easy", "seat", [0, 0, 0]], [2.2, "easy", "seat", [1, 2, 0]], [2.6, "laugh", "seat", [3, 0, 0]], [2.85, "easy", "seat", [0, 0, 0]], [3.1, "laugh", "seat", [3, 0, 0]], [3.5, "easy", "seat", [0, 0, 0]], [6.0, "easy", "seat", [0, 0, 0]]],
	"doze": [[0.0, "doze", "seat", [0, 0, 0]], [1.6, "doze2", "seat", [2, 0, 1]], [3.4, "doze", "seat", [0, 0, 0]]],
}
## He does not turn about while he does these; and these he does sitting.
const STILL := ["phone", "talk", "tv", "doze"]
const SITTING := ["tv", "doze"]

static var _lib: AnimationLibrary
static var _meshes := {}


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in CLIPS:
			var keys := []
			for e: Array in CLIPS[k]:
				var pose := (TOPS[e[1]] as Dictionary).duplicate()
				pose.merge(D21Moves.LEGS[e[2]] if D21Moves.LEGS.has(e[2]) else D20Capture.LEGS[e[2]])
				var named := "do_%s_%s" % [e[1], e[2]]
				D19Moves.extra[named] = pose
				keys.append([e[0], named, e[3]])
			_lib.add_animation(k, D19Moves._clip(rig, keys, true))
	D4Animations.more["do"] = _lib
	if not rig.anim.has_animation_library("do"):
		rig.anim.add_animation_library("do", _lib)


## What he holds for it in his left hand; "" or anything else: nothing.
static func hold(rig: D4Rig, what: String) -> void:
	var hand: BoneAttachment3D = rig.joints["l_wrist"]
	var had := hand.get_node_or_null("Doing")
	if had:
		if had.get_meta("what") == what:
			return
		hand.remove_child(had)
		had.queue_free()
	if what not in ["smoke", "phone"]:
		return
	var n := Node3D.new()
	n.name = "Doing"
	n.set_meta("what", what)
	hand.add_child(n)
	var wrist := rig._rest("LeftHand")
	var dir := (wrist - rig._rest("LeftForeArm")).normalized()
	n.transform = rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(hand.bone_name)).affine_inverse() * Transform3D(Basis(), wrist + dir * 0.09)
	var m := MeshInstance3D.new()
	m.mesh = _mesh(what)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	if what == "smoke":
		var p := CPUParticles3D.new()
		p.amount = 7
		p.lifetime = 2.2
		p.local_coords = false
		p.direction = Vector3.UP
		p.spread = 12.0
		p.gravity = Vector3(0, 0.12, 0)
		p.initial_velocity_min = 0.12
		p.initial_velocity_max = 0.2
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.0
		var q := QuadMesh.new()
		q.size = Vector2(0.12, 0.12)
		q.material = _puff()
		p.mesh = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(p)


static func _puff() -> StandardMaterial3D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.75, 0.78, 0.85, 0.2), Color(0.75, 0.78, 0.85, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = t
	return m


static func _mesh(what: String) -> Mesh:
	if _meshes.has(what):
		return _meshes[what]
	var s := D18Shapes.new()
	var m := {"wood": D18Shapes.material(Color(0.2, 0.1, 0.05), 0.8), "dark": D18Shapes.material(Color(0.03, 0.03, 0.035), 0.5)}
	match what:
		"smoke":
			s.box("paper", Vector3(0.012, 0.012, 0.09), Vector3(0, 0, -0.05))
			s.box("tip", Vector3(0.018, 0.018, 0.018), Vector3(0, 0, -0.1))
			m["paper"] = D18Shapes.material(Color(0.9, 0.9, 0.85), 0.8)
			m["tip"] = D18Shapes.material(Color(1.0, 0.35, 0.05), 0.5, 0.0, 6.0)
		"phone":
			s.box("dark", Vector3(0.02, 0.15, 0.075), Vector3.ZERO)
			s.box("glass", Vector3(0.012, 0.13, 0.065), Vector3(0.008, 0, 0))
			m["glass"] = D18Shapes.material(Color(0.5, 0.75, 1.0), 0.4, 0.0, 2.2)
		"chair":
			s.box("wood", Vector3(0.48, 0.05, 0.46), Vector3(0, 0.46, 0.0))
			for x: float in [-0.21, 0.21]:
				for z: float in [-0.2, 0.2]:
					s.box("wood", Vector3(0.045, 0.46, 0.045), Vector3(x, 0.23, z))
				s.box("wood", Vector3(0.045, 0.55, 0.045), Vector3(x, 0.74, 0.2))
			s.box("wood", Vector3(0.44, 0.09, 0.03), Vector3(0, 0.93, 0.2))
			s.box("wood", Vector3(0.44, 0.09, 0.03), Vector3(0, 0.74, 0.2))
		"tv":
			s.box("wood", Vector3(1.0, 0.55, 0.45), Vector3(0, 0.275, 0))
			s.box("dark", Vector3(0.86, 0.62, 0.42), Vector3(0, 0.87, 0))
			s.box("dark", Vector3(0.015, 0.5, 0.015), Vector3(0.12, 1.4, 0.05), Basis(Vector3.BACK, -0.5))
			s.box("dark", Vector3(0.015, 0.5, 0.015), Vector3(-0.12, 1.4, 0.05), Basis(Vector3.BACK, 0.5))
	_meshes[what] = s.mesh(m)
	return _meshes[what]


## A chair or a TV set: he looks along `to` (chair) or it shines along `to` (TV). One can hide behind it.
static func furniture(what: String, at: Vector3, to: Vector3, parent: Node3D) -> Node3D:
	var b := StaticBody3D.new()
	b.collision_layer = D22Palace.LAYER
	b.collision_mask = 0
	parent.add_child(b)
	b.position = at
	b.rotation.y = atan2(-to.x, -to.z)
	var m := MeshInstance3D.new()
	m.mesh = _mesh(what)
	b.add_child(m)
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.46, 0.5, 0.46) if what == "chair" else Vector3(1.0, 1.18, 0.46)
	c.shape = box
	c.position.y = box.size.y / 2
	b.add_child(c)
	if what == "tv":
		var screen := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.72, 0.5)
		screen.mesh = q
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/d22_tv.gdshader")
		screen.material_override = mat
		screen.position = Vector3(0, 0.88, -0.215)
		screen.rotation.y = PI
		screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(screen)
		if not D19Detail.low():
			var l := OmniLight3D.new()
			l.light_color = Color(0.55, 0.72, 1.0)
			l.light_energy = D22Watch._f("tv_light")
			l.omni_range = 5.0
			l.position = Vector3(0, 1.0, -0.8)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 22.0
			l.distance_fade_length = 6.0
			b.add_child(l)
	return b

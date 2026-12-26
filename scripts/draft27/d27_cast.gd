class_name D27Cast
extends D27Friend
## Draft 27 (big list of 2026-12-25): the enemies, drivers, guards, rebels, the policemen and the Jailer
## with real bodies on the old skeleton ([d27_real] cast = false: the figures from before). Two kinds:
##   suits   the bodies of blender_real/friend_head.py 4..8 (assets/models/friend_<i>_*):
##             D27Cast.suit(rig, "mini")          names: [d27_cast] suits
##   people  the bodies of blender_real/people_make.py 8..21 (assets/models/people/person_<i>*):
##             D27Cast.person(rig, look)           looks: [d27_cast] drivers, guards, npcs, ...
##             D27Cast.one(rig, "guards", 3)       number 3 of a list
## The boxes of the old body stay underneath, unseen: they keep him on the ground and are the bones of
## the X-ray. Both kinds are D19Clothes.of(rig), so the red flash, the glow, wounds and cut off parts
## (D20Cut) work as for everybody. Blood: bleed().

static var _said := {}   # name of a suit -> he talks up to when
static var _made := {}   # materials of the suits
static var _chains := {} # name -> mesh

var called := ""         # name of the suit
var model := -1          # number of the person's body (-1: a suit)
var wounds := 0.0
var _coat: ShaderMaterial
var _red: Array[MeshInstance3D] = []


static func on() -> bool:
	return D27Real.on("cast") and D27Real.on("people") and D27Real.on("friends") and D27Friend.ready_to(4) and ResourceLoader.exists(D27People.DIR % [8, ""])


static func k(key: String) -> Variant:
	return Config.value("d27_cast", key)


# --- who is dressed how -------------------------------------------------------------------------------------------------

## [d27_cast] suits: name -> {"body": 4..8, "tints": {part: colour}, "glasses": true, "chain": metres, "size": 1.0}
static func suit_up(r: D4Rig, name_: String) -> bool:
	if not on():
		return false
	var d: Dictionary = (k("suits") as Dictionary)[name_]
	var c := D27Cast.new()
	c.called = name_
	c.who = int(d["body"])
	r.set_meta("suit", true)
	r.set_meta("friend", true)  # (not Player 1)
	c._wear(r, "friend_%d_suit" % c.who, "suit")
	if d.has("chain"):
		c._gold(d)
	r.scale = Vector3.ONE * float(d.get("size", 1.0))
	return true


## Number `i` of the list `list` of [d27_cast].
static func one(r: D4Rig, list: String, i: int, flames := false) -> bool:
	if not on():
		return false
	var all: Array = k(list)
	return person(r, all[posmod(i, all.size())], flames)


## `look`: as in [d27_people]: [model, first cloth, second cloth, border, hair, skin, size].
static func person(r: D4Rig, look: Array, flames := false) -> bool:
	if not on():
		return false
	var c := D27Cast.new()
	c._person(r, look, flames)
	return true


## The auto drivers (D4Rig.setup): by the letter of the driver (0 = A) and by his build.
static func driver(r: D4Rig, letter: int) -> void:
	if not on():
		return
	var by: Array = (k("drivers") as Dictionary)[D4Builds.name_of(r.build).to_lower()]
	var look: Array = (by[letter / 2 % by.size()] as Array).duplicate()
	if D4Rig._d17_uniform():
		look[2] = r._towel_color
	person(r, look)


# --- a person -----------------------------------------------------------------------------------------------------------

func _person(r: D4Rig, look: Array, flames: bool) -> void:
	look = look.duplicate()
	look[5] = (look[5] as Color) * (k("skin") as Color)
	model = int(look[0])
	name = "Clothes"
	rig = r
	kind = "person"
	_muscles = true
	var end := "_low" if D19Detail.low() else ""
	var mesh: ArrayMesh = load(D27People.DIR % [model, end])
	D25Hero._take_off(r)
	r.set_meta("person", model)
	var ankle := r._rest("LeftFoot").y
	D27People._bones(r, mesh)
	r.skeleton.add_child(self)
	suit = MeshInstance3D.new()
	suit.mesh = mesh
	suit.extra_cull_margin = 0.6
	r.skeleton.add_child(suit)
	suit.skeleton = NodePath("..")
	suit.skin = D27People._skin(r, mesh, model)
	for s in mesh.get_surface_count():
		if mesh.surface_get_name(s) == "body":
			_coat = _flames(look, end) if flames else D27People._body(look, end)
			suit.set_surface_override_material(s, _coat)
		else:
			suit.set_surface_override_material(s, D27People._hair(look[4]))
	var down := r._rest("LeftFoot").y - ankle
	for p in r._pieces:
		if p == r.phone:
			continue
		p.layers = 0
		var on_ := (p.get_parent() as BoneAttachment3D).bone_name
		if on_.ends_with("Foot"):  # (the soles are where the feet of this body end)
			p.position += r.skeleton.get_bone_global_rest(r.skeleton.find_bone(on_)).basis.inverse() * Vector3(0, down, 0)
	r.scale = Vector3.ONE * float(look[6])


## Black leather with moving flames from every hem (the rebels), eyes that glow.
func _flames(look: Array, end: String) -> ShaderMaterial:
	var m := D27People._body(look, "")
	m.shader = load("res://shaders/d27_rebel.gdshader")
	m.set_shader_parameter("picture", load(D27People.PICS % [look[0], "color", end]))
	m.set_shader_parameter("orm", load(D27People.PICS % [look[0], "orm", end]))
	m.set_shader_parameter("high", Vector2(D24Blaze._f("jacket_flames"), D24Blaze._f("trouser_flames")))
	m.set_shader_parameter("hot", D24Blaze._f("glow"))
	m.set_shader_parameter("eyes", D24Blaze._f("eyes"))
	m.set_shader_parameter("low", Config.value("d24_rebels", "flame"))
	m.set_shader_parameter("mid", Config.value("d24_rebels", "red"))
	m.set_shader_parameter("seed", int(look[0]) * 1.37)
	return m


# --- a suit ------------------------------------------------------------------------------------------------------------

func _talking() -> bool:
	return Time.get_ticks_msec() / 1000.0 < float(_said.get(called, 0.0))


## D25Hero.speak: names of the speakers in the dialogues -> suits ([d27_cast] speakers).
static func talk(who_: String, seconds: float) -> void:
	var names: Dictionary = k("speakers") if Config.has_value("d27_cast", "speakers") else {}
	_said.clear()
	if names.has(who_):
		_said[names[who_]] = Time.get_ticks_msec() / 1000.0 + seconds


func _look(what: String, cloth: bool) -> Material:
	var key := "%s %s %s %s" % [called, what, cloth, D19Detail.low()]
	if _made.has(key):
		return _made[key]
	var d: Dictionary = (k("suits") as Dictionary)[called]
	var tints: Dictionary = d.get("tints", {})
	var m: StandardMaterial3D
	if what == "metal" and not cloth and not bool(d.get("glasses", false)):
		m = StandardMaterial3D.new()  # no glasses
		m.albedo_color = Color(0, 0, 0, 0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	elif cloth:
		m = D27Real.cloth(what, "suit").duplicate()
		m.albedo_texture = D27Real.picture("friend_%d_suit_color" % who)
		m.albedo_color = tints.get(what, Color.WHITE)
		if what in ["satin", "silk"]:  # the lapels lie on the jacket, never in it
			m.grow = true
			m.grow_amount = 0.0045
	else:
		m = D25Hero._material(what).duplicate()
		if what == "skin":
			m.albedo_texture = D27Real.picture("friend_%d_skin" % who)
			m.normal_texture = D27Real.picture("friend_%d_skin_normal" % who)
			m.roughness_texture = D27Real.picture("friend_%d_skin_rough" % who)
		if what == "metal":
			m.albedo_color = Color(0.02, 0.02, 0.025)
			m.metallic = 0.0
			m.roughness = 0.3
		else:
			m.albedo_color = tints.get(what, Color.WHITE)
	_made[key] = D28Jacket.sew(m, what) if cloth else m
	return _made[key]


## Gold chains that lie on his chest, bracelets on both wrists.
func _gold(d: Dictionary) -> void:
	var gold := D18Shapes.material(k("gold"), 0.3, 0.55, 0.12)
	if not _chains.has(called):
		_chains[called] = _chain_mesh(suit.mesh, rig._rest("Neck"), float(d["chain"]), int(d.get("chains", 2)))
	_ride(rig.joints["chest"], _chains[called], Transform3D.IDENTITY, gold)
	for side: String in ["Left", "Right"]:
		var wrist := rig._rest(side + "Hand")
		var way := (wrist - rig._rest(side + "ForeArm")).normalized()
		var t := TorusMesh.new()
		t.inner_radius = 0.031
		t.outer_radius = 0.041
		t.rings = 14
		t.ring_segments = 6
		_ride(rig.joints["l_wrist" if side == "Left" else "r_wrist"], t, Transform3D(Basis(Quaternion(Vector3.UP, way)), wrist + way * 0.012), gold)


## `mesh` made in the rest pose rides on the bone of `on_`.
func _ride(on_: BoneAttachment3D, mesh: Mesh, at: Transform3D, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(on_.bone_name)).affine_inverse() * at
	on_.add_child(mi)


## Chains in a V from the neck down, on the cloth (rays from the front on the suit in its rest pose).
static func _chain_mesh(cloth: ArrayMesh, neck: Vector3, deep: float, many: int) -> ArrayMesh:
	var tris := cloth.generate_triangle_mesh()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for c in many:
		var low := deep * (0.62 + 0.38 * (c + 1.0) / many)
		var wide := 0.062 + 0.012 * c
		var pts: Array[Vector3] = []
		for j in 25:
			var x := lerpf(-1.0, 1.0, j / 24.0)
			var p := Vector3(x * wide, neck.y + 0.012 - low * (1.0 - pow(absf(x), 1.7)), 0.0)
			var hit := tris.intersect_ray(p + Vector3(0, 0, 0.6), Vector3.FORWARD)
			p.z = (hit["position"] as Vector3).z + 0.004 if not hit.is_empty() else (pts[-1].z if not pts.is_empty() else neck.z + 0.05)
			pts.append(p)
		for t in 3:  # (no steps where the shirt meets the jacket)
			for j in range(1, 24):
				pts[j].z = maxf(pts[j].z, (pts[j - 1].z + pts[j + 1].z) / 2.0)
		var r := 0.0042 - 0.0006 * c
		for j in 25:
			var dir := (pts[mini(j + 1, 24)] - pts[maxi(j - 1, 0)]).normalized()
			var side := dir.cross(Vector3.BACK).normalized()
			for q in 6:
				var a := TAU * q / 6.0
				var out := side * cos(a) + Vector3.BACK * sin(a)
				st.set_normal(out)
				st.add_vertex(pts[j] + out * r * (1.25 if j % 2 == 0 else 0.85))
			if j < 24:
				for q in 6:
					for e: int in [0, 1, 6, 1, 7, 6]:
						st.add_index(n + (q + e % 6 if e in [0, 6] else (q + 1) % 6) + (6 if e >= 6 else 0))
			n += 6
		if c == 0:  # what hangs on it
			n = _drop(st, n, pts[12] + Vector3(0, -0.018, 0.003))
	return st.commit()


static func _drop(st: SurfaceTool, n: int, at: Vector3) -> int:
	var v := [Vector3(0, 0.018, 0), Vector3(0.012, 0, 0), Vector3(0, -0.02, 0), Vector3(-0.012, 0, 0), Vector3(0, 0, 0.007)]
	for f: Array in [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]]:
		for e: int in [0, 2, 1]:
			st.set_normal(Vector3(v[f[0]] + v[f[1]]).normalized() * 0.5 + Vector3(0, 0, 0.8))
			st.add_vertex(at + v[f[e]])
			st.add_index(n)
			n += 1
	return n


# --- for the others ----------------------------------------------------------------------------------------------------

func head_name() -> String:
	return "friend_%d_head" % who


func skins() -> Array[MeshInstance3D]:
	if model >= 0:
		return [suit]
	return [suit, head]


func low_mesh(part: MeshInstance3D) -> Mesh:
	return load(D27People.DIR % [model, "_low"]) if model >= 0 else super(part)


## A blow drew blood, `power` 0..1 (D6Blood).
func bleed(power: float) -> void:
	wounds = minf(wounds + power * float(k("blood_step")), 1.0)
	if model >= 0:
		_coat.set_shader_parameter("blood", wounds)
		return
	if _red.is_empty():
		_red.append(mark("blood", who, k("blood")))
	elif _red.size() == 1 and wounds > 0.45:
		_red.append(stain("blood", who, k("blood")))

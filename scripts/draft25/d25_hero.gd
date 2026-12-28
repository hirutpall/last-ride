class_name D25Hero
extends D19Clothes
## Draft 25: Player 1 as the designer approved him in Blender on 2026-12-24 ([d25_hero] in
## data/draft4.cfg): one skin over the old skeleton, in one of two outfits: "casual" (black
## jacket, grey T-shirt, jeans, white sneakers) and "suit" (the navy three-piece). Every move of
## the game stays as it is. The boxes of the old body stay underneath, unseen: they keep him on
## the ground and are the backup (enabled = false: he looks as before).
##   D25Hero.put(rig, "casual")    # HumanoidBody.make, D4Player._ready
##   D25Hero.put(rig, "suit")      # D18Suit.wear, for everyone who is not a friend
##   D25Hero.speak("You", 2.0)     # his mouth moves (D18Box, D16Bubble, D23Film)
## Meshes: scripts/tools/make_hero_meshes.gd. Look of the cloth, skin and hair: _material().
## Face and fingers: _face() and _hands().

const PICS := "res://assets/textures/hero/"
const SURFACES := {"skin": ["skin", ""], "hair": ["hair", ""], "eyes": ["eyes", ""], "metal": ["", ""], "plain": ["", ""], "cotton": ["cotton_shade", "cotton_relief"], "denim": ["denim_shade", "denim_relief"], "wool": ["wool_shade", "wool_relief"]}

static var _talks_until := 0.0  # seconds (real time)

var head: MeshInstance3D
var _face_id := {}
var _now := {}
var _blink := 2.0
var _twice := false
var shut_hands := Vector2.ZERO  # Draft 28 (D27Grip): this hand (left, right) holds a wrist
var bar_hands := 0.0           # Draft 30.2 (D29Bar): both hands round a handlebar (0..1 = how tight)
var open_hands := Vector2.ZERO  # Draft 28 (D28Limbs): this hand (left, right) lies on a wall, the fingers a little bent
var _seconds := 0.0
var _clip_was := "?"
var _shut := 0.3  # how far his fingers are closed
var _bound := {}  # bone -> where the cloth was made for it (before _narrow)
var _hangs := false
var jacket: D28Jacket  # Draft 28: the suit jacket moves on its own (null: none)
var flow: D28Flow      # Draft 28: Player 1: jacket and hair by the vertex shader (null: by bones)
var _hang_down := 0.0  # 1: his arms hang close to him (_arms)


static func on() -> bool:
	return Config.has_value("d25_hero", "enabled") and bool(Config.value("d25_hero", "enabled")) and D19Clothes.on() and ResourceLoader.exists(DIR + "hero_head.res")


## Draft 27: the head made from his own photos, or the one before ([d27_real] hero).
static func head_file() -> String:
	return "hero_head_real" if D27Real.on("hero") else "hero_head"


static func _h(key: String) -> Variant:
	return Config.value("d25_hero", key)


static func put(r: D4Rig, outfit_name: String) -> void:
	if not on():
		return
	_shoulders(r)
	_take_off(r)
	var c := D25Hero.new()
	c._put_on(r, "hero_" + outfit_name + ("_real" if D27Real.on("outfit") else ""), outfit_name)
	c._narrow()
	D29Upright.of(r)  # Draft 30


## What he wore until now.
static func _take_off(r: D4Rig) -> void:
	var old := of(r)
	if old:
		for n: Variant in [old.suit, old.towel, old.get("head")] + old._extra:
			if is_instance_valid(n):      # (a stain may be gone already)
				r.skeleton.remove_child(n)
				n.queue_free()
		r.skeleton.remove_child(old)
		old.queue_free()


## A new figure for `r` (D27Friend: a friend).
func _wear(r: D4Rig, clothes: String, outfit_name: String) -> void:
	_shoulders(r)
	_take_off(r)
	_put_on(r, clothes, outfit_name)


func _put_on(r: D4Rig, clothes: String, outfit_name: String) -> void:
	var c := self
	c.name = "Clothes"
	c.rig = r
	c.kind = clothes
	c._muscles = true
	r.skeleton.add_child(c)
	for i in r.skeleton.get_bone_count():
		c._bound[r.skeleton.get_bone_name(i)] = r.skeleton.get_bone_global_rest(i)
	var end := "_low.res" if D19Detail.value("cloth_fine") < 0.5 else ".res"
	c.suit = c._hang(load(DIR + _file(c.kind) + end))
	c.head = c._hang(load(DIR + _file(head_name()) + end))
	jacket = D28Jacket.of(self)
	flow = D28Flow.of(self)
	D28Joints.of(self)
	D27Swing.put(r, c.suit.mesh, outfit_name, flow != null and jacket != null)
	for i in c.suit.mesh.get_blend_shape_count():
		c._shape[str(c.suit.mesh.get_blend_shape_name(i))] = i
	for i in c.head.mesh.get_blend_shape_count():
		c._face_id[str(c.head.mesh.get_blend_shape_name(i))] = i
	for p in r._pieces:
		if p != r.phone:
			p.layers = 0


## Draft 28: his own with better joints, if they are on (a friend keeps his).
func _file(named: String) -> String:
	return D28Joints.friend(named) if self is D27Friend else D28Joints.file(named)


## The file of this head.
func head_name() -> String:
	return head_file()


static func hero(r: D4Rig) -> D25Hero:
	return of(r) as D25Hero


## His shoulders are a little narrower than those of the boxes.
static func _shoulders(r: D4Rig) -> void:
	var sk := r.skeleton
	var wide := float(_h("shoulder"))
	for s: String in ["Left", "Right"]:
		var i := sk.find_bone(B + s + "Arm")
		var from := sk.get_bone_global_rest(sk.get_bone_parent(i))
		var at := sk.get_bone_global_rest(i)
		var k := (wide - absf(from.origin.x)) / maxf(absf(at.origin.x) - absf(from.origin.x), 0.001)
		at.origin = from.origin.lerp(at.origin, k)
		sk.set_bone_rest(i, from.affine_inverse() * at)
		sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin)


## Player 1 only (the friends keep theirs): the shoulder joints move closer together, the cloth
## and the arms go with them ([d25_hero] shoulder_narrow; as wide as `shoulder`: as before).
## shoulder_raise: metres higher than the cloth was made (0 = as before).
func _narrow() -> void:
	var sk := rig.skeleton
	var wide := float(_h("shoulder_narrow"))
	var up := float(_h("shoulder_raise")) if Config.has_value("d25_hero", "shoulder_raise") else 0.0
	for s: String in ["Left", "Right"]:
		var i := sk.find_bone(B + s + "Arm")
		var at := sk.get_bone_global_rest(i)
		var collar := sk.get_bone_parent(i)  # (goes up along with it: no step between neck and shoulder)
		var from := sk.get_bone_global_rest(collar)
		from.origin.y += up * 0.7
		sk.set_bone_rest(collar, sk.get_bone_global_rest(sk.get_bone_parent(collar)).affine_inverse() * from)
		sk.set_bone_pose_position(collar, sk.get_bone_rest(collar).origin)
		at.origin.x = signf(at.origin.x) * wide
		at.origin.y += up
		sk.set_bone_rest(i, from.affine_inverse() * at)
		sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin)
	_hangs = true


func _hang(mesh: ArrayMesh) -> MeshInstance3D:
	D27Swing.bones(rig.skeleton, mesh)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.extra_cull_margin = 0.6
	rig.skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	var key := "hero %s %s" % [_bound[B + "LeftHand"].origin, mesh.get_meta("bones").size()]
	if not _skins.has(key):
		var s := Skin.new()
		for b: String in mesh.get_meta("bones"):
			var i := rig.skeleton.find_bone(B + b)
			s.add_bind(i, (_bound.get(B + b, rig.skeleton.get_bone_global_rest(i)) as Transform3D).affine_inverse())
		_skins[key] = s
	mi.skin = _skins[key]
	for i in mesh.get_surface_count():
		if mesh.surface_get_name(i) == "":
			continue  # (blood and dust: stain() and mark() give the look)
		if mesh.surface_get_name(i) == "outfit":
			mi.set_surface_override_material(i, D28Joints.outfit(kind))
		elif mesh.has_meta("lid") and mesh.surface_get_name(i) in ["skin", "eyes"]:
			mi.set_surface_override_material(i, D28Joints.skin() if mesh.surface_get_name(i) == "skin" else D28Joints.eyes(mesh))
		elif mesh.has_meta("extra"):
			mi.set_surface_override_material(i, _mine(_look(mesh.surface_get_name(i), true)))
		elif SURFACES.has(mesh.surface_get_name(i)):
			mi.set_surface_override_material(i, _mine(_look(mesh.surface_get_name(i), false)))
	return mi


## The material of one part of him: cloth, or skin, hair, eyes, metal.
func _look(what: String, cloth: bool) -> Material:
	return D28Jacket.sew(D27Real.cloth(what, kind), what if "suit" in kind else "") if cloth else _material(what)


## Player 1's own: jacket and hair that the vertex shader moves (D28Flow).
func _mine(m: Material) -> Material:
	if self is D27Friend or m == null:
		return m
	return D28Flow.strands(m) if m == _material("hair") else D28Flow.jacket(m)


## [d25_hero] looks: kind -> [roughness, shine, strength of the relief].
static func _material(what: String) -> StandardMaterial3D:
	var real := D27Real.on("hero") and what in ["skin", "hair", "eyes"]
	var key := ("real hero " if real else "hero ") + what + (" low" if real and D19Detail.low() else "")
	if not D4Rig._material_cache.has(key):
		var look: Array = (_h("looks") as Dictionary)[what]
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = look[0]
		m.metallic_specular = look[1]
		if SURFACES[what][0] != "":
			m.albedo_texture = D27Real.picture("hero_strands" if what == "hair" and D27Real.v("hero_strands") else "hero_" + what) if real else load(PICS + SURFACES[what][0] + ".res")
		if SURFACES[what][1] != "":
			m.normal_enabled = true
			m.normal_texture = load(PICS + SURFACES[what][1] + ".res")
			m.normal_scale = look[2]
		if what == "metal":
			m.metallic = 0.85
		if what == "hair":  # black with a red shine
			m.rim_enabled = true
			m.rim = look[2]
			m.rim_tint = 1.0
			m.albedo_color = _h("hair_tint")
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if what in ["cotton", "wool", "plain"]:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED  # (the inside of the open jacket)
		if what in ["skin", "eyes"]:
			m.set_meta("skin", true)  # (D19Wet: wet skin, not wet cloth)
		if real:
			look = (D27Real.v("hero_looks") as Dictionary)[what]
			m.roughness = look[0]
			m.metallic_specular = look[1]
			if what == "skin":
				m.albedo_color = D27Real.v("skin_tint")
				m.normal_enabled = true
				m.normal_texture = D27Real.picture("hero_skin_normal")
				m.normal_scale = look[2]
				m.roughness_texture = D27Real.picture("hero_skin_rough")
				# Light under the skin: the phone renderer has no subsurface scattering, so a
				# little warm light comes through from behind, and a soft edge.
				m.backlight_enabled = true
				m.backlight = D27Real.v("skin_glow")
				m.rim_enabled = true
				m.rim = float(D27Real.v("skin_rim"))
				m.rim_tint = 0.6
			if what == "hair":  # cards with strands: the holes are cut out, not blended (cheap on a phone)
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.43
				m.rim = look[2]
				m.albedo_color = D27Real.v("hair_tint")
		D4Rig._material_cache[key] = m
	return D4Rig._material_cache[key]


## "blood" or "dust" of the crash on his clothes and (blood) on his face.
func stain(what: String, i: int, color: Color) -> MeshInstance3D:
	return _spot(_file(kind) + "_" + what, i, color, what == "blood")


## "blood" or "bruise" on his face.
func mark(what: String, i: int, color: Color) -> MeshInstance3D:
	return _spot(head_name() + "_" + what, i, color, what == "blood")


func _spot(file: String, i: int, color: Color, wet: bool) -> MeshInstance3D:
	var mi := _hang(load(DIR + "%s_%d.res" % [file, i % 2]))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.darkened(0.25), 0.88) if wet else Color(color, float(_h("dust")))
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.6 if wet else 1.0
	mi.set_surface_override_material(0, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_extra.append(mi)
	return mi


func skins() -> Array[MeshInstance3D]:
	return [suit, head]


## The light mesh of a part (D20Trail, D20Cut).
func low_mesh(part: MeshInstance3D) -> Mesh:
	return load(DIR + _file(head_name() if part == head else kind) + "_low.res")


static func speak(who: String, seconds: float) -> void:
	D28Gaze.spoke(who, seconds if seconds > 0.0 else 3.0)
	if D27Real.on("friends"):
		D27Friend.says(who, seconds if seconds > 0.0 else 3.0)
		D27Cast.talk(who, seconds if seconds > 0.0 else 3.0)
	if on() and who in (_h("names") as Array):
		_talks_until = Time.get_ticks_msec() / 1000.0 + (seconds if seconds > 0.0 else 3.0)
	elif on():
		_talks_until = 0.0


# --- every frame ------------------------------------------------------------------------------------

func _process_modification_with_delta(delta: float) -> void:
	if head == null or not head.is_visible_in_tree():
		return
	_seconds += delta
	_blow(delta)
	if _hangs:
		_arms(delta)
	if jacket:
		jacket.move(delta)
	if flow:
		flow.move(delta)
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(rig.global_position) > float(_h("face_far")):
		return
	_face(delta)
	_hands(delta)


## Standing, walking, running in peace: his arms hang down beside him instead of standing out in
## a curve ([d25_hero] arms_calm: these moves; arms_out: how much of the way out stays: upper arm,
## forearm). Not while he holds a stick or a gun, and never in a fight.
func _arms(delta: float) -> void:
	var calm := (_h("arms_calm") as Array).has(rig.current() if rig.anim else "") and _held() == Vector2.ZERO
	_hang_down = move_toward(_hang_down, 1.0 if calm else 0.0, delta * 5.0)
	if _hang_down <= 0.0:
		return
	var sk := get_skeleton()
	var keep: Array = _h("arms_out")
	var chest := sk.find_bone(B + "Spine2")
	var turn := (sk.get_bone_global_pose(chest).basis * sk.get_bone_global_rest(chest).basis.inverse()).orthonormalized()
	for k in 2:
		var side: String = ["Left", "Right"][k]
		var out := 1.0 - 2.0 * k
		var bones := [sk.find_bone(B + side + "Arm"), sk.find_bone(B + side + "ForeArm"), sk.find_bone(B + side + "Hand")]
		for j in 2:
			var g := sk.get_bone_global_pose(bones[j])
			var dir := turn.inverse() * (sk.get_bone_global_pose(bones[j + 1]).origin - g.origin).normalized()
			var x := dir.x * out
			var to := lerpf(x, minf(x, float(keep[0])) if j == 0 else float(keep[1]), _hang_down * smoothstep(0.75, 0.35, absf(x)))
			var flat := Vector2(dir.y, dir.z).normalized() * sqrt(maxf(1.0 - to * to, 0.0))
			g.basis = turn * Basis(Quaternion(dir, Vector3(to * out, flat.x, flat.y))) * turn.inverse() * g.basis
			sk.set_bone_global_pose(bones[j], g)


## The open jacket: the faster he goes, the more it blows back.
func _blow(delta: float) -> void:
	var sk := get_skeleton()
	var here := sk.global_transform * sk.get_bone_global_pose(0).origin
	if _was == Vector3.INF or delta <= 0.0:
		_was = here
		return
	var speed := minf((here - _was).length() / delta, 14.0)
	_was = here
	_clock += delta
	_wind = lerpf(_wind, clampf(speed / 9.0, 0.0, 1.0), 1.0 - exp(-5.0 * delta))
	var w := _wind * float(D27Real.v("tail") if suit.mesh.has_meta("extra") else _h("tail")) * (0.65 + 0.35 * sin(_clock * 17.0) + 0.15 * sin(_clock * 41.0))
	suit.set_blend_shape_value(_shape["tail"], w if w > 0.01 and (flow == null or jacket == null) else 0.0)


func _to(what: String, w: float, speed: float, delta: float) -> void:
	var v := move_toward(float(_now.get(what, 0.0)), w, speed * delta)
	if _now.get(what, -1.0) == v:
		return
	_now[what] = v
	head.set_blend_shape_value(_face_id[what], v)


func _face(delta: float) -> void:
	var shut := 1.0 if bool(_h("eyes_shut").has(_clip())) else _lids(delta)
	_to("blink_l", shut, 40.0, delta)
	_to("blink_r", shut, 40.0, delta)
	var hard := _hard()
	var talk := _talking()
	var t := _seconds
	_to("mouth_open", (0.12 + 0.5 * absf(sin(t * 9.1)) * (0.6 + 0.4 * sin(t * 3.7))) if talk else hard * 0.06, 7.0, delta)
	_to("mouth_o", maxf(0.0, sin(t * 5.3)) * 0.5 if talk else 0.0, 5.0, delta)
	_to("mouth_wide", maxf(0.0, -sin(t * 5.3)) * 0.35 if talk else 0.0, 5.0, delta)
	_to("mouth_smile", 0.0 if hard > 0.0 else float(_h("smile")), 1.5, delta)
	_to("brows_down", hard, 4.0, delta)


## How far the lids are down: quickly shut (0.06 s), open again a little softer (0.09 s); now and then twice.
func _lids(delta: float) -> float:
	_blink -= delta
	if _blink >= 0.0:
		return 0.0
	var t := -_blink
	if t < 0.06:
		return smoothstep(0.0, 0.06, t)
	if t < 0.15:
		return 1.0 - smoothstep(0.06, 0.15, t)
	_twice = not _twice and randf() < 0.15
	_blink = 0.22 if _twice else randf_range(2.5, 5.5)
	return 0.0


## D28Gaze: he looks at somebody else.
func blink_now() -> void:
	if _blink > 0.3:
		_blink = 0.0


func _talking() -> bool:
	return Time.get_ticks_msec() / 1000.0 < _talks_until


func _clip() -> String:
	return rig.current().get_file() if rig.anim else ""


## 1 while he fights, 0 in peace.
func _hard() -> float:
	var c := rig.current() if rig.anim else ""
	return 1.0 if (_h("tense") as Array).any(func(k: String) -> bool: return c.begins_with(k)) else 0.0


func _hands(delta: float) -> void:
	var c := rig.current() if rig.anim else ""
	if c != _clip_was:  # (the longest beginning that fits)
		_clip_was = c
		var by: Dictionary = _h("fists")
		var fits := "else"
		for k: String in by:
			if c.begins_with(k) and (fits == "else" or k.length() > fits.length()):
				fits = k
		_shut = by[fits]
	var w := _shut
	var holds := _held()
	if _face_id.has("flat_l"):      # Draft 28 (D28Joints): soft curl in peace, flat on a wall, a fist in a fight
		var own := Vector2(1.0 if holds.x > 0.0 else 0.0, 1.0 if holds.y > 0.0 else 0.0)
		for k in 2:
			var e := ["l", "r"][k] as String
			var tight := maxf(bar_hands, maxf(own[k], shut_hands[k] * 0.6))
			var flat := open_hands[k] * (1.0 - tight)
			var calm := w <= 0.45
			_to("flat_" + e, flat, 7.0, delta)
			_to("relax_" + e, w * 1.15 * (1.0 - flat) if calm and tight == 0.0 else 0.0, 5.0, delta)
			_to("fist_" + e, tight if tight > 0.0 else 0.0 if calm else w * (1.0 - flat), 7.0, delta)
		return
	_to("fist_l", 1.0 if holds.x > 0.0 else lerpf(lerpf(w, 0.16, open_hands.x), 0.6, shut_hands.x), 6.0, delta)
	_to("fist_r", 1.0 if holds.y > 0.0 else lerpf(lerpf(w, 0.16, open_hands.y), 0.6, shut_hands.y), 6.0, delta)


## Which hand holds something: (left, right).
func _held() -> Vector2:
	if rig.skeleton.get_node_or_null("Stick"):
		return Vector2.ONE
	var gun := (rig.joints["r_wrist"] as Node3D).get_node_or_null("Pistol") as Node3D
	return Vector2(0, 1) if gun and gun.visible else Vector2.ZERO

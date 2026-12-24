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
var _seconds := 0.0
var _clip_was := "?"
var _shut := 0.3  # how far his fingers are closed


static func on() -> bool:
	return Config.has_value("d25_hero", "enabled") and bool(Config.value("d25_hero", "enabled")) and D19Clothes.on() and ResourceLoader.exists(DIR + "hero_head.res")


static func _h(key: String) -> Variant:
	return Config.value("d25_hero", key)


static func put(r: D4Rig, outfit_name: String) -> void:
	if not on():
		return
	_shoulders(r)
	var old := of(r)
	if old:
		for n: Node in [old.suit, old.towel, old.get("head")] + old._extra:
			if n:
				r.skeleton.remove_child(n)
				n.queue_free()
		r.skeleton.remove_child(old)
		old.queue_free()
	var c := D25Hero.new()
	c.name = "Clothes"
	c.rig = r
	c.kind = "hero_" + outfit_name
	c._muscles = true
	r.skeleton.add_child(c)
	var end := "_low.res" if D19Detail.value("cloth_fine") < 0.5 else ".res"
	c.suit = c._hang(load(DIR + c.kind + end))
	c.head = c._hang(load(DIR + "hero_head" + end))
	for i in c.suit.mesh.get_blend_shape_count():
		c._shape[str(c.suit.mesh.get_blend_shape_name(i))] = i
	for i in c.head.mesh.get_blend_shape_count():
		c._face_id[str(c.head.mesh.get_blend_shape_name(i))] = i
	for p in r._pieces:
		if p != r.phone:
			p.layers = 0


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


func _hang(mesh: ArrayMesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.extra_cull_margin = 0.6
	rig.skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	var key := "hero %s %s" % [rig._rest("LeftHand"), mesh.get_meta("bones").size()]
	if not _skins.has(key):
		var s := Skin.new()
		for b: String in mesh.get_meta("bones"):
			var i := rig.skeleton.find_bone(B + b)
			s.add_bind(i, rig.skeleton.get_bone_global_rest(i).affine_inverse())
		_skins[key] = s
	mi.skin = _skins[key]
	for i in mesh.get_surface_count():
		if SURFACES.has(mesh.surface_get_name(i)):
			mi.set_surface_override_material(i, _material(mesh.surface_get_name(i)))
	return mi


## [d25_hero] looks: kind -> [roughness, shine, strength of the relief].
static func _material(what: String) -> StandardMaterial3D:
	var key := "hero " + what
	if not D4Rig._material_cache.has(key):
		var look: Array = (_h("looks") as Dictionary)[what]
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = look[0]
		m.metallic_specular = look[1]
		if SURFACES[what][0] != "":
			m.albedo_texture = load(PICS + SURFACES[what][0] + ".res")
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
		D4Rig._material_cache[key] = m
	return D4Rig._material_cache[key]


## "blood" or "dust" of the crash on his clothes and (blood) on his face.
func stain(what: String, i: int, color: Color) -> MeshInstance3D:
	return _spot(kind + "_" + what, i, color, what == "blood")


## "blood" or "bruise" on his face.
func mark(what: String, i: int, color: Color) -> MeshInstance3D:
	return _spot("hero_head_" + what, i, color, what == "blood")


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


static func speak(who: String, seconds: float) -> void:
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
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(rig.global_position) > float(_h("face_far")):
		return
	_face(delta)
	_hands(delta)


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
	var w := _wind * float(_h("tail")) * (0.65 + 0.35 * sin(_clock * 17.0) + 0.15 * sin(_clock * 41.0))
	suit.set_blend_shape_value(_shape["tail"], w if w > 0.01 else 0.0)


func _to(what: String, w: float, speed: float, delta: float) -> void:
	var v := move_toward(float(_now.get(what, 0.0)), w, speed * delta)
	if _now.get(what, -1.0) == v:
		return
	_now[what] = v
	head.set_blend_shape_value(_face_id[what], v)


func _face(delta: float) -> void:
	_blink -= delta
	if _blink < -0.14:
		_blink = randf_range(2.0, 5.0)
	var shut := 1.0 if _blink < 0.0 or bool(_h("eyes_shut").has(_clip())) else 0.0
	_to("blink_l", shut, 14.0, delta)
	_to("blink_r", shut, 14.0, delta)
	var hard := _hard()
	var talk := Time.get_ticks_msec() / 1000.0 < _talks_until
	var t := _seconds
	_to("mouth_open", (0.12 + 0.5 * absf(sin(t * 9.1)) * (0.6 + 0.4 * sin(t * 3.7))) if talk else hard * 0.06, 7.0, delta)
	_to("mouth_o", maxf(0.0, sin(t * 5.3)) * 0.5 if talk else 0.0, 5.0, delta)
	_to("mouth_wide", maxf(0.0, -sin(t * 5.3)) * 0.35 if talk else 0.0, 5.0, delta)
	_to("mouth_smile", 0.0 if hard > 0.0 else float(_h("smile")), 1.5, delta)
	_to("brows_down", hard, 4.0, delta)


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
	_to("fist_l", 1.0 if holds.x > 0.0 else w, 6.0, delta)
	_to("fist_r", 1.0 if holds.y > 0.0 else w, 6.0, delta)


## Which hand holds something: (left, right).
func _held() -> Vector2:
	if rig.skeleton.get_node_or_null("Stick"):
		return Vector2.ONE
	var gun := (rig.joints["r_wrist"] as Node3D).get_node_or_null("Pistol") as Node3D
	return Vector2(0, 1) if gun and gun.visible else Vector2.ZERO

class_name D7TauntProps
extends Node3D
## Draft 7 Milestone 1: the cigarette taunt's props and markers (GDD "Props,
## effects and markers"). Lives under Player 1's rig as "D7Taunt" (a child
## of the rig's Posture node, which the taunt_cigarette animation's method
## track points at), so the animation's events call at(name) here.
##  - Cigarette: a white stick with an orange tip, in the right hand. The
##    tip glows from glow_from. At "drop" it lets go and falls to
##    the ground by the right foot; at "stomp" it is replaced by an
##    ember that fades in ember_fade seconds.
##  - Lighter: a small box in the left hand, its flame showing between
##    flame_from and flame_to.
##  - Smoke: a small CPU particle puff from the mouth between smoke_from and
##    smoke_to.
## What shows is worked out from the clip's time every frame, so the preview
## can pause, step and rewind; at(name) plays the sounds and sends the
## markers (lit, drop, stomp) to the fight (Milestone 2).
## Numbers and colours: [d7_taunt_anim]. If a prop sits wrong, change
## cigarette_at / lighter_at there; if it never shows, check that
## D7TauntProps.attach(rig) ran and that the rig is playing taunt_cigarette.

## The fight's markers: "lit" (the stun ends), "drop", "stomp"; also every
## other event name ("start", "light", "inhale", "exhale").
signal marker(event: String)

var rig: D4Rig
## Events fired since the clip last started (for the preview and tests).
var fired: Array[String] = []

var _cigarette: Node3D
var _tip: MeshInstance3D
var _tip_material: StandardMaterial3D
var _holder: Node3D
var _lighter: Node3D
var _flame: MeshInstance3D
var _smoke: CPUParticles3D
var _mouth: Node3D
var _ember: Node3D
var _butt_material: StandardMaterial3D
var _wisp: CPUParticles3D
var _ember_material: StandardMaterial3D
var _ember_extra := 0.0
var _released := false
var _fall_from := Transform3D()
var _land_at := Vector3.ZERO
var _drop_t := 2.5
var _stomp_t := 2.8


## Adds the props to `rig` (once). Returns them.
static func attach(rig: D4Rig) -> D7TauntProps:
	var posture := rig.get_node("Posture")
	if posture.has_node("D7Taunt"):
		return posture.get_node("D7Taunt")
	var p := D7TauntProps.new()
	p.name = "D7Taunt"
	p.rig = rig
	posture.add_child(p)
	return p


static func _c(key: String) -> Variant:
	return Config.value("d7_taunt_anim", key)


func _ready() -> void:
	for ev: Array in _c("events"):
		if ev[1] == "drop":
			_drop_t = float(ev[0])
		elif ev[1] == "stomp":
			_stomp_t = float(ev[0])
	_build_cigarette()
	_build_lighter()
	_build_smoke()
	_build_ember()
	_show_nothing()


# --- building ------------------------------------------------------------------

func _unshaded(color: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


## A node riding on `bone`, placed in that bone's own frame (so offsets are
## measured from the joint, along the bone).
func _on_bone(bone: String) -> Node3D:
	var att := BoneAttachment3D.new()
	att.bone_name = "mixamorig_" + bone
	rig.skeleton.add_child(att)
	return att


func _build_cigarette() -> void:
	_holder = Node3D.new()
	_on_bone("RightHand").add_child(_holder)
	_holder.position = _c("cigarette_at")
	var tilt: Vector3 = _c("cigarette_tilt")
	_holder.rotation_degrees = tilt
	_cigarette = Node3D.new()
	_holder.add_child(_cigarette)
	var length: float = _c("cigarette_length")
	var width: float = _c("cigarette_width")
	var stick := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = width / 2.0
	mesh.bottom_radius = width / 2.0
	mesh.height = length * 0.85
	mesh.radial_segments = 8
	mesh.rings = 1
	stick.mesh = mesh
	stick.material_override = _unshaded(_c("cigarette_color"))
	stick.position.y = -length * 0.075
	_cigarette.add_child(stick)
	_tip = MeshInstance3D.new()
	var tip_mesh := CylinderMesh.new()
	tip_mesh.top_radius = width / 2.0
	tip_mesh.bottom_radius = width / 2.0
	tip_mesh.height = length * 0.15
	tip_mesh.radial_segments = 8
	tip_mesh.rings = 1
	_tip.mesh = tip_mesh
	_tip_material = _unshaded(_c("tip_color"))
	_tip.material_override = _tip_material
	_tip.position.y = length * 0.425  # the far end (the lit end)
	_cigarette.add_child(_tip)


func _build_lighter() -> void:
	_lighter = Node3D.new()
	_on_bone("LeftHand").add_child(_lighter)
	_lighter.position = _c("lighter_at")
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = _c("lighter_size")
	body.mesh = box
	body.material_override = _unshaded(_c("lighter_color"))
	_lighter.add_child(body)
	_flame = MeshInstance3D.new()
	var s := SphereMesh.new()
	var fs: float = _c("flame_size")
	s.radius = fs / 2.0
	s.height = fs * 1.6
	s.radial_segments = 8
	s.rings = 4
	_flame.mesh = s
	_flame.material_override = _unshaded(_c("flame_color"), true)
	_flame.position.y = (_c("lighter_size") as Vector3).y / 2.0 + fs * 0.7
	_lighter.add_child(_flame)


func _build_smoke() -> void:
	var head := _on_bone("Head")
	_mouth = Node3D.new()
	head.add_child(_mouth)
	_mouth.position = _c("mouth")
	_smoke = CPUParticles3D.new()
	head.add_child(_smoke)
	_smoke.position = _c("mouth") + Vector3(0, 0, 0.04)
	_smoke.emitting = false
	_smoke.amount = int(_c("smoke_amount"))
	_smoke.lifetime = float(_c("smoke_life"))
	_smoke.local_coords = false
	_smoke.direction = _c("smoke_direction")
	_smoke.spread = 18.0
	_smoke.initial_velocity_min = float(_c("smoke_speed")[0])
	_smoke.initial_velocity_max = float(_c("smoke_speed")[1])
	_smoke.gravity = Vector3(0, float(_c("smoke_rise")), 0)
	_smoke.damping_min = 0.4
	_smoke.damping_max = 0.6
	_smoke.scale_amount_min = 0.6
	_smoke.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.3))
	curve.add_point(Vector2(1, 2.2))
	_smoke.scale_amount_curve = curve
	var ramp := Gradient.new()
	var c: Color = _c("smoke_color")
	ramp.set_color(0, c)
	ramp.set_color(1, Color(c.r, c.g, c.b, 0.0))
	_smoke.color_ramp = ramp
	var puff := SphereMesh.new()
	puff.radius = float(_c("smoke_puff_size")) / 2.0
	puff.height = float(_c("smoke_puff_size"))
	puff.radial_segments = 6
	puff.rings = 3
	var m := _unshaded(Color(1, 1, 1, 1), true)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = m
	_smoke.mesh = puff


## Draft 7 (designer change: "the ember is not seen on the ground"): the put-
## out cigarette is a flattened white butt with ember_bits glowing bits
## scattered ember_spread metres round it and a thin wisp of smoke, just
## ahead of the right toe so the shoe doesn't hide it.
func _build_ember() -> void:
	_ember = Node3D.new()
	_ember.top_level = true
	add_child(_ember)
	var butt := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(float(_c("cigarette_width")) * 1.3, 0.008, float(_c("cigarette_length")) * 0.6)
	butt.mesh = box
	_butt_material = _unshaded(_c("cigarette_color"))
	_butt_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	butt.material_override = _butt_material
	butt.position.y = 0.004
	butt.rotation.y = 0.6
	_ember.add_child(butt)
	_ember_material = _unshaded(_c("tip_color"), true)
	_ember_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var e: float = _c("ember_size")
	var spread: float = _c("ember_spread")
	var bits := int(_c("ember_bits"))
	for i in bits:
		var bit := MeshInstance3D.new()
		var m := BoxMesh.new()
		var size := e * (1.0 if i == 0 else 0.6)
		m.size = Vector3(size, 0.01, size)
		bit.mesh = m
		bit.material_override = _ember_material
		var ang := TAU * i / maxf(bits, 1) + 0.4
		var r := 0.0 if i == 0 else spread * (0.5 + 0.5 * float(i % 2))
		bit.position = Vector3(cos(ang) * r, 0.006, sin(ang) * r)
		bit.rotation.y = ang
		_ember.add_child(bit)
	_wisp = CPUParticles3D.new()
	_ember.add_child(_wisp)
	_wisp.emitting = false
	_wisp.amount = 10
	_wisp.lifetime = 1.2
	_wisp.local_coords = false
	_wisp.direction = Vector3.UP
	_wisp.spread = 8.0
	_wisp.initial_velocity_min = 0.15
	_wisp.initial_velocity_max = 0.3
	_wisp.gravity = Vector3(0, 0.1, 0)
	var ramp := Gradient.new()
	var c: Color = _c("smoke_color")
	ramp.set_color(0, c)
	ramp.set_color(1, Color(c.r, c.g, c.b, 0.0))
	_wisp.color_ramp = ramp
	var puff := SphereMesh.new()
	puff.radius = 0.02
	puff.height = 0.04
	puff.radial_segments = 6
	puff.rings = 3
	var pm := _unshaded(Color(1, 1, 1, 1), true)
	pm.vertex_color_use_as_albedo = true
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = pm
	_wisp.mesh = puff


# --- every frame -----------------------------------------------------------------

func _process(delta: float) -> void:
	var anim := rig.anim
	var ours := anim.assigned_animation == D7TauntAnim.NAME
	if not ours:
		_cigarette.visible = false
		_lighter.visible = false
		_smoke.emitting = false
		_fade_ember(delta)
		return
	var t := anim.current_animation_position
	if t < 0.05 and anim.is_playing():
		fired.clear()
	_lighter.visible = t < float(_c("lighter_to"))  # put away once he smokes
	_flame.visible = t >= float(_c("flame_from")) and t < float(_c("flame_to"))
	_smoke.emitting = t >= float(_c("smoke_from")) and t < float(_c("smoke_to"))
	var lit := t >= float(_c("glow_from"))
	_tip_material.albedo_color = (_c("tip_color") as Color) if lit else Color(0.85, 0.75, 0.6)
	_tip_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if lit else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if t < _drop_t:
		_in_hand()
		_ember.visible = false
		_ember_extra = 0.0
	elif t < _stomp_t:
		_falling(t - _drop_t)
		_ember.visible = false
		_ember_extra = 0.0
	else:
		_cigarette.visible = false
		if t >= anim_length() - 0.001:
			_ember_extra += delta  # the clip has ended: the ember keeps fading
		_show_ember(t - _stomp_t + _ember_extra)


func _lit_time() -> float:
	for ev: Array in _c("events"):
		if ev[1] == "lit":
			return float(ev[0])
	return 1.1


## In the hand; when the hand is at the face, the filter end goes between
## the lips and the lit end points out (blended over the last mouth_blend
## metres as the hand comes up).
func _in_hand() -> void:
	if _released:
		_released = false
		_cigarette.top_level = false
	_cigarette.visible = true
	_cigarette.transform = Transform3D.IDENTITY
	var in_hand := _cigarette.global_transform
	var mouth := _mouth.global_position
	var near: float = _c("mouth_near")
	var blend: float = _c("mouth_blend")
	var w := clampf(1.0 - (in_hand.origin.distance_to(mouth) - near) / blend, 0.0, 1.0)
	if w <= 0.0:
		return
	var out := (in_hand.origin - mouth).normalized()
	var face := _mouth.global_transform.basis.z.normalized()
	var dir := (out + face * 2.0).normalized()  # out of the mouth, a little towards the hand
	var length: float = _c("cigarette_length")
	var y := dir
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.BACK).normalized()
	var at_mouth := Transform3D(Basis(x, y, x.cross(y)), mouth + dir * length * 0.45)
	_cigarette.global_transform = in_hand.interpolate_with(at_mouth, w)


## Let go at the drop: falls to the ground by the right foot, landing just
## before the stomp.
func _falling(since: float) -> void:
	if not _released:
		_released = true
		_fall_from = _cigarette.global_transform
		var sk := rig.skeleton
		var toe := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightToe_End")).origin
		var ball := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightToeBase")).origin
		var ahead := Vector3(toe.x - ball.x, 0.0, toe.z - ball.z).normalized() * float(_c("ember_ahead"))
		_land_at = Vector3(toe.x + ahead.x, rig.global_position.y + 0.002, toe.z + ahead.z)
		_cigarette.top_level = true
	_cigarette.visible = true
	var fall_time: float = _c("fall_time")
	var u := clampf(since / fall_time, 0.0, 1.0)
	var at := _fall_from.origin.lerp(_land_at, u)
	at.y = lerpf(_fall_from.origin.y, _land_at.y, u * u)  # speeds up as it falls
	# It tips over to lie flat on the ground.
	var flat := Basis(Vector3.FORWARD, PI / 2.0)
	var b := _fall_from.basis.orthonormalized().get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), u)
	_cigarette.global_transform = Transform3D(Basis(b), at)


func _show_ember(age: float) -> void:
	var fade: float = _c("ember_fade")
	if age >= fade:
		_ember.visible = false
		_wisp.emitting = false
		return
	_ember.visible = true
	_ember.global_position = _land_at  # placed before the wisp starts
	_wisp.emitting = age < fade * 0.7
	var c: Color = _c("tip_color")
	c.a = 1.0 - age / fade
	_ember_material.albedo_color = c
	# The butt stays white, fading out only over the last quarter.
	var w: Color = _c("cigarette_color")
	w.a = clampf((fade - age) / (fade * 0.25), 0.0, 1.0)
	_butt_material.albedo_color = w


func _fade_ember(delta: float) -> void:
	if not _ember.visible:
		return
	_ember_extra += delta
	_show_ember(anim_length() - _stomp_t + _ember_extra)


func anim_length() -> float:
	return rig.anim.get_animation(D7TauntAnim.NAME).length if rig.anim.has_animation(D7TauntAnim.NAME) else 3.0


func _show_nothing() -> void:
	_cigarette.visible = false
	_lighter.visible = false
	_ember.visible = false


# --- events (the animation's method track) -----------------------------------------

## Called by the taunt_cigarette animation at each event time.
func at(event: String) -> void:
	fired.append(event)
	var sounds: Dictionary = _c("sounds")
	if sounds.has(event):
		AudioCues.play(String(sounds[event]))
	print("[D7TauntProps] event '%s' at %.2f s (events in [d7_taunt_anim])" % [event, rig.anim.current_animation_position])
	marker.emit(event)

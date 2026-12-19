class_name D5Aura
extends Node3D
## The golden aura round Player 1 during his taunt (designer change): a soft
## glowing gold ring on the ground and gold sparks rising round him, from
## the taunt press until its effect ends. Cheap: one flat quad with a
## radial gradient and a small CPU particle system (no full-screen effect).
## It fades in and out. Numbers: [d5_aura].
##
##   var aura := D5Aura.new(); player.add_child(aura); aura.set_on(true)

var on := false
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _sparks: CPUParticles3D
var _strength := 0.0
var _t := 0.0


## Draft 7: another colour (alpha > 0), set before adding it (the brute's
## purple charge aura, D7ChargeAura).
var color := Color(0, 0, 0, 0)


func _ready() -> void:
	var c: Color = color if color.a > 0.0 else Config.value("d5_aura", "color")
	# The ring: a flat quad with a radial gold gradient, brightest in a band.
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 0.8, 1.0])
	grad.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.35), Color(c, 1.0), Color(c, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_texture = tex
	_ring_mat.albedo_color = Color(1, 1, 1, 0)
	_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	var r := float(Config.value("d5_aura", "ring_radius"))
	quad.size = Vector2.ONE * r * 2.0
	quad.orientation = PlaneMesh.FACE_Y
	_ring = MeshInstance3D.new()
	_ring.mesh = quad
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.03
	add_child(_ring)
	# The sparks: small gold specks rising round him.
	_sparks = CPUParticles3D.new()
	_sparks.amount = int(Config.value("d5_aura", "spark_count"))
	_sparks.lifetime = float(Config.value("d5_aura", "spark_life"))
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparks.emission_ring_axis = Vector3.UP
	_sparks.emission_ring_radius = r * 0.7
	_sparks.emission_ring_inner_radius = r * 0.4
	_sparks.emission_ring_height = 0.1
	_sparks.direction = Vector3.UP
	_sparks.spread = 10.0
	_sparks.gravity = Vector3.ZERO
	_sparks.initial_velocity_min = float(Config.value("d5_aura", "spark_speed")) * 0.6
	_sparks.initial_velocity_max = float(Config.value("d5_aura", "spark_speed"))
	_sparks.scale_amount_min = 0.6
	_sparks.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(c, 0.0), Color(c, 1.0), Color(c, 0.0)])
	_sparks.color_ramp = fade
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * float(Config.value("d5_aura", "spark_size"))
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	speck.material = sm
	_sparks.mesh = speck
	_sparks.emitting = false
	_sparks.local_coords = false
	add_child(_sparks)
	visible = false


func set_on(value: bool) -> void:
	on = value
	_sparks.emitting = value
	if value:
		visible = true


func _process(delta: float) -> void:
	var fade := float(Config.value("d5_aura", "fade_time"))
	_strength = move_toward(_strength, 1.0 if on else 0.0, delta / maxf(fade, 0.01))
	_t += delta
	# The pulse (designer change: clearly pulsating): 0..1 each beat, eased.
	var beat := 0.5 + 0.5 * sin(TAU * float(Config.value("d5_aura", "pulse_rate")) * _t)
	var amount := float(Config.value("d5_aura", "pulse_amount"))
	var pulse := 1.0 - amount + amount * beat
	_ring.scale = Vector3.ONE * (1.0 + float(Config.value("d5_aura", "pulse_size")) * (beat - 0.5) * 2.0)
	_sparks.speed_scale = 0.6 + 0.8 * beat
	_ring_mat.albedo_color = Color(1, 1, 1, _strength * pulse * float(Config.value("d5_aura", "ring_strength")))
	_ring.rotation.y += delta * 0.6
	if not on and _strength <= 0.0 and _sparks.emitting == false:
		visible = false

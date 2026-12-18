class_name D6Flames
extends Node3D
## Draft 6 (designer change): flames round Player 1 during a power-up taunt
## (with his orange glow, D5Glow "orange"). Cheap: two CPU particle
## emitters of small unshaded, additive boxes rising from a ring round his
## feet up his body: orange flames and a few yellow sparks, each flickering
## and shrinking as it rises. Fades in and out ([d6_flames]).
##   var f := D6Flames.new(); player.add_child(f); f.set_on(true)

var on := false
var _flames: CPUParticles3D
var _sparks: CPUParticles3D


func _f(key: String) -> float:
	return float(Config.value("d6_flames", key))


func _ready() -> void:
	_flames = _emitter(Config.value("d6_flames", "flame_color"), int(_f("flames")), _f("flame_size"), _f("rise_speed"), _f("flame_life"))
	_sparks = _emitter(Config.value("d6_flames", "spark_color"), int(_f("sparks")), _f("spark_size"), _f("rise_speed") * 1.8, _f("flame_life") * 1.3)
	visible = false


func _emitter(color: Color, amount: int, size: float, speed: float, life: float) -> CPUParticles3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * size
	cube.material = mat
	var p := CPUParticles3D.new()
	p.mesh = cube
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false  # flames trail when he moves
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = _f("radius")
	p.emission_ring_inner_radius = _f("radius") * 0.4
	p.emission_ring_height = _f("height")
	p.position = Vector3.UP * _f("height") * 0.5
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed * 1.2
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))
	p.scale_amount_curve = shrink
	var fade := Gradient.new()
	fade.set_color(0, color)
	var gone := color
	gone.a = 0.0
	fade.set_color(1, gone)
	p.color_ramp = fade
	add_child(p)
	return p


func set_on(value: bool) -> void:
	on = value
	_flames.emitting = value
	_sparks.emitting = value
	if value:
		visible = true
	else:
		# let the last flames rise and fade, then hide
		get_tree().create_timer(_f("flame_life") * 1.4).timeout.connect(func() -> void:
			if not on:
				visible = false)

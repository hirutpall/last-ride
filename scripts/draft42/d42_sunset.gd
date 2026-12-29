class_name D42Sunset
extends RefCounted
## Draft 42: sky, sun and light over Gauhati, four looks after the designer's photos ([d42_sunset] in data/draft4.cfg; enabled = false: the hazy noon of Draft 30). Called by D29City:
## `light` for the sun, `air` for the sky and the haze, `water` for the river. The sky: shaders/d42_sunset.gdshader.

static func on() -> bool:
	return Config.has_value("d42_sunset", "enabled") and bool(Config.value("d42_sunset", "enabled"))


static func v(key: String) -> Variant:
	return (Config.value("d42_sunset", "looks") as Dictionary)[Config.value("d42_sunset", "look")][key]


static func light(sun: DirectionalLight3D) -> void:
	if not on():
		return
	sun.light_color = v("sun_color")
	sun.light_energy = float(v("sun"))
	sun.light_specular = float(Config.value("d42_sunset", "shine"))      # (else the river is one white glare)
	var at: Vector3 = v("at")
	# (the shadows a little shorter than the sun one sees is low: the streets would be all dark)
	sun.basis = Basis.looking_at(-Vector3(at.x, float(v("high")), at.z).normalized())


static func air(e: Environment) -> void:
	if not on():
		return
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d42_sunset.gdshader")
	for k: String in ["top", "mid", "cool", "hill", "fire", "dark", "lit"]:
		m.set_shader_parameter(k, v(k))
	m.set_shader_parameter("haze", v("low"))
	m.set_shader_parameter("at", (v("at") as Vector3).normalized())
	for k: String in ["cover", "disc"]:
		m.set_shader_parameter(k, float(v(k)))
	e.sky.sky_material = m
	e.ambient_light_color = v("ambient_color")
	e.ambient_light_energy = float(v("ambient"))
	e.fog_light_color = v("fog")


static func water(m: ShaderMaterial) -> void:
	if on():
		m.set_shader_parameter("sky", v("river"))
		m.set_shader_parameter("evening", float(v("glitter")))
		m.set_shader_parameter("sun_at", (v("at") as Vector3).normalized())
		m.set_shader_parameter("fire", v("fire"))

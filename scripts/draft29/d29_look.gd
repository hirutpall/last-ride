class_name D29Look
extends RefCounted
## Draft 29.6: the surfaces of Gauhati from photos, as in Bengaluru ([d29_look]; enabled = false: the painted ones from before).
##   town()    all that is built by D29Shapes: concrete, plaster, bricks, tin, wood, glass, leaves ... (shaders/d29_stuff)
##   ground()  roads, footpaths, earth and grass (shaders/d29_soil)
##   house()   the walls of the house kit (shaders/d29_house); far(): the plain houses far away
##   frond()   the leaves of the palms
##   light()   the stronger light of Bengaluru ([d27_real] light), for an April day
## The pictures are those of Bengaluru (assets/textures/real, all CC0); those of the same size are put together to one array when the
## city is loaded, so a surface needs few looks at pictures. On LOW they are half the size and without relief.

const GLASS := 0.98
const LEAF := 0.96
const TAR := 0.22
const GRANITE := 0.28
const MARBLE := 0.31
const PAVE := 0.19
## number in the shader -> [picture, its relief, its middle colour]
const TOWN := [["p_plaster", "p_plaster_normal", Vector3(0.713, 0.713, 0.713)], ["p_brick", "p_brick_normal", Vector3(0.522, 0.522, 0.522)],
	["p_metal", "p_metal_normal", Vector3(0.695, 0.695, 0.695)], ["h_wood_color", "h_wood_normal", Vector3(0.344, 0.158, 0.073)],
	["w_asphalt_color", "w_asphalt_normal", Vector3(0.191, 0.191, 0.191)], ["h_granite_color", "h_granite_normal", Vector3(0.344, 0.329, 0.304)],
	["h_hedge_color", "h_hedge_normal", Vector3(0.057, 0.1, 0.018)], ["h_marble_color", "h_marble_normal", Vector3(0.739, 0.713, 0.665)],
	["w_paver_color", "w_paver_normal", Vector3(0.285, 0.27, 0.242)], ["h_bark_color", "h_bark_normal", Vector3(0.252, 0.222, 0.173)]]
const GROUND := [["w_asphalt_color", "w_asphalt_normal"], ["w_paver_color", "w_paver_normal"], ["w_dirt_color", "w_dirt_normal"]]

static var _made := {}      # name -> ShaderMaterial
static var _arrays := {}


static func on() -> bool:
	return Config.has_value("d29_look", "enabled") and bool(Config.value("d29_look", "enabled")) and D27Real.on("places") and D27Road.on()


## Draft 30: weathered walls from photos, bare cement, bricks, tiles (shaders/d30_house).
static func photo_walls() -> bool:
	return Config.has_value("d29_look", "walls_photo") and bool(v("walls_photo"))


static func v(key: String) -> Variant:
	return Config.value("d29_look", key)


## Pictures of one size as one array: `size` points, from the smaller steps of a bigger picture. null = they do not fit together.
static func array(names: Array, size: int) -> Texture2DArray:
	var key := "%s %d %s" % [names, size, D19Detail.low()]
	if _arrays.has(key):
		return _arrays[key]
	var all: Array[Image] = []
	for n: String in names:
		var from := D27Real.picture(n).get_image()
		if from == null or from.is_empty():
			return null
		var step := 0
		while from.get_width() >> step > size:
			step += 1
		if from.get_width() >> step != size or from.get_height() >> step != size or step > from.get_mipmap_count():
			push_warning("[D29Look] %s does not fit into %d (d29_look.gd array)" % [n, size])
			return null
		if step > 0:
			from = Image.create_from_data(size, size, true, from.get_format(), from.get_data().slice(from.get_mipmap_offset(step)))
		all.append(from)
	for i in all:
		if i.get_format() != all[0].get_format() or i.get_mipmap_count() != all[0].get_mipmap_count():
			push_warning("[D29Look] %s: not all of one kind (d29_look.gd array)" % [names])
			return null
	var t := Texture2DArray.new()
	if t.create_from_images(all) != OK:
		return null
	_arrays[key] = t
	return t


static func _names(list: Array, k: int) -> Array:
	return list.map(func(q: Array) -> String: return q[k])


## null: the pictures cannot be put together on this phone; then everything stays as it was.
static func town() -> ShaderMaterial:
	return _look("town", "d29_stuff")


static func ground() -> ShaderMaterial:
	return _look("ground", "d29_soil")


static func house() -> ShaderMaterial:
	return _look("house", "d30_house" if photo_walls() else "d29_house")


static func far() -> ShaderMaterial:
	return _look("far", "d30_house" if photo_walls() else "d29_house")


static func _look(n: String, shader: String) -> ShaderMaterial:
	if not on():
		return null
	if _made.has(n):
		return _made[n]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	if not _fill(n, m):
		return null
	_made[n] = m
	return m


static func _fill(n: String, m: ShaderMaterial) -> bool:
	var low := D19Detail.low()
	m.set_shader_parameter("noise", D27Real.picture("w_noise"))
	m.set_shader_parameter("fine", 0.0 if low else 1.0)
	match n:
		"town":
			var a := array(_names(TOWN, 0), 256 if low else 512)
			if a == null:
				return false
			m.set_shader_parameter("photo", a)
			m.set_shader_parameter("mean", PackedVector3Array(TOWN.map(func(q: Array) -> Vector3: return q[2])))
			if not low:
				var b := array(_names(TOWN, 1), 512)
				m.set_shader_parameter("bend", b)
				if b == null:
					m.set_shader_parameter("fine", 0.0)
		"ground":
			var a := array(_names(GROUND, 0), 512 if low else 1024)
			if a == null:
				return false
			m.set_shader_parameter("tops", a)
			if not low:
				var b := array(_names(GROUND, 1), 1024)
				m.set_shader_parameter("bends", b)
				m.set_shader_parameter("lawn_n", D27Real.picture("h_lawn_normal"))
				if b == null:
					m.set_shader_parameter("fine", 0.0)
			m.set_shader_parameter("lawn", D27Real.picture("h_lawn_color"))
			m.set_shader_parameter("damage", D27Real.picture("w_damage"))
			for k: String in ["tar_tint", "paver_tint", "earth_tint", "lawn_tint", "paint"]:
				var c: Color = v(k)
				m.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
			m.set_shader_parameter("dust", float(v("dust")))
		"house", "far":
			m.set_shader_parameter("color_", D27Real.picture("trim_color"))
			m.set_shader_parameter("orm", D27Real.picture("trim_orm"))
			m.set_shader_parameter("corners", float(D27Real.v("corners")))
			m.set_shader_parameter("patches", float(v("patches")))
			m.set_shader_parameter("clean", float(v("clean")))
			if photo_walls():
				var a := array(_names(TOWN, 0), 256 if low else 512)
				if a == null:
					return false
				m.set_shader_parameter("photo", a)
				m.set_shader_parameter("rain", float(v("rain")))
				m.set_shader_parameter("damp", float(v("damp")))
				m.set_shader_parameter("ground_floor", float(Config.value("env_shops", "ground_floor_height")))
				m.set_shader_parameter("floor_", float(Config.value("env_shops", "floor_height")))
				if not low and n != "far":
					var b := array(_names(TOWN, 1), 512)
					if b:
						m.set_shader_parameter("bend", b)
					else:
						m.set_shader_parameter("fine", 0.0)
			if n == "far":
				m.set_shader_parameter("fine", 0.0)
				m.set_shader_parameter("shade", float(v("far_shade")))
			elif not low:
				m.set_shader_parameter("normal_", D27Real.picture("trim_normal"))
	return true


static var _frond: StandardMaterial3D


static func frond() -> StandardMaterial3D:
	if _frond == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = D27Real.picture("h_frond_color")
		m.albedo_color = v("frond_tint")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.35
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.7
		m.metallic_specular = 0.25
		if not D19Detail.low():
			m.backlight_enabled = true
			m.backlight = Color(0.16, 0.2, 0.05)
		_frond = m
	return _frond


## The trees of the whole city a little darker than under the grey sky of Bengaluru.
static func trees(holder: Node) -> void:
	if not on() or holder == null:
		return
	var k := float(v("leaves"))
	var done := {}
	for n: Node in holder.get_children():
		var g := n as GeometryInstance3D
		var m := g.material_override if g else null
		if m == null or done.has(m):
			continue
		done[m] = true
		if m is ShaderMaterial:
			m.set_shader_parameter("light", float(Config.value("d27_street", "far_light")) * k)
		elif (m as StandardMaterial3D).backlight_enabled:
			m.albedo_color = Color(m.albedo_color.r * k * 0.92, m.albedo_color.g * k, m.albedo_color.b * k)
			m.backlight = m.backlight * k * 0.9


static func light(sun: DirectionalLight3D, e: Environment) -> void:
	if not on() or not bool(v("light")):
		return
	if sun:
		sun.light_energy = float(v("sun"))
		sun.light_color = v("sun_color")
	if e:
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.ambient_light_energy = float(v("ambient"))
		e.ambient_light_color = v("ambient_color")
		e.tonemap_exposure = float(v("exposure"))
		e.fog_density = float(v("haze"))
		e.fog_light_color = v("sky_low")
		if e.sky and e.sky.sky_material is ShaderMaterial:      # (Draft 29.8: a clearer blue)
			(e.sky.sky_material as ShaderMaterial).set_shader_parameter("top", v("sky_top"))
			(e.sky.sky_material as ShaderMaterial).set_shader_parameter("haze", v("sky_low"))
			(e.sky.sky_material as ShaderMaterial).set_shader_parameter("hill", v("hills"))


## LOW / HIGH was changed (D27Place.refresh).
static func refresh() -> void:
	_arrays.clear()
	for n: String in _made:
		_fill(n, _made[n])


## The city is left: nothing of it stays in the memory.
static func drop() -> void:
	_made.clear()
	_arrays.clear()
	_frond = null

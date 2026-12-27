class_name D27Place
extends RefCounted
## Draft 27, step 9: photo grain on everything that a place is built of ([d27_real] places; false = the painted noise from before):
##   D27Place.dress(material, "town" | "palace" | "ground")   the island, the palace, the ground (shaders/d27_town, d27_palace, d27_ground)
##   D19Look.surface takes its pictures from here too (shops, hangar, roofs, yard): names in KINDS
## Pictures: assets/textures/real/p_*, made by blender_real/place_tiles.py from CC0 photos. On LOW: half the size, no relief.

const KINDS := ["plaster", "brick", "paving", "asphalt", "dirt", "metal"]

static var _known: Array = []   # WeakRefs


static func on() -> bool:
	return D27Real.on("places")


## The shader file `old` (d24_town, d22_palace, d24_ground) or its photo version.
static func shader(old: String) -> Shader:
	var real := {"d24_town": "d27_town", "d22_palace": "d27_palace", "d24_ground": "d27_ground"}
	return load("res://shaders/%s.gdshader" % (real[old] if on() else old))


static func dress(m: ShaderMaterial, old: String) -> ShaderMaterial:
	m.shader = shader(old)
	if on():
		_known.append(weakref(m))
		_fill(m)
	return m


static func _fill(m: ShaderMaterial) -> void:
	m.set_shader_parameter("pa", D27Real.picture("p_a"))
	m.set_shader_parameter("pb", D27Real.picture("p_b"))
	m.set_shader_parameter("bumps", D19Detail.value("look_bumps"))


## LOW / HIGH was changed (D19Look._refresh).
static func refresh() -> void:
	D29Look.refresh()
	for w: WeakRef in _known.duplicate():
		if w.get_ref() == null:
			_known.erase(w)
		else:
			_fill(w.get_ref())


## A picture of D19Look: "brick_a" -> the grey photo, "brick_n" -> its relief; null = there is none.
static func picture(named: String) -> Texture2D:
	var kind := named.left(-2)
	if not on() or not kind in KINDS:
		return null
	return D27Real.picture("p_" + kind + ("_normal" if named.ends_with("_n") else ""))

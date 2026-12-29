class_name D39Lamps
extends Node
## The lamps of the parkour roofs (D19Course, D19Pool; also the roof of the fight) shine softly and light up what is round them, and the roofs shine
## a little, so that one sees the lamps in them (designer's wish). Only the lamps nearest to the camera are lit, they fade over: at most 8 lights fall
## on one mesh (Mobile renderer), and a whole roof is one mesh. Numbers: [d39_parkour]; enabled = false = as before.

var lamps: Array = []      # [light, its full strength]
var _next := 0.0
var _near := {}


static func on() -> bool:
	return Config.has_value("d39_parkour", "enabled") and bool(Config.value("d39_parkour", "enabled"))


static func n_(key: String) -> float:
	return float(Config.value("d39_parkour", key))


## `post`: a lamp out on a roof; else one in a hall or an alley, which is bright enough: only softer.
func soft(l: OmniLight3D, post := false) -> void:
	if not on():
		return
	l.light_energy *= n_("power") if post else n_("power_in")
	l.omni_range *= n_("wide") if post else n_("wide_in")
	l.omni_attenuation = n_("fall")
	l.light_specular = n_("glint")
	if post:
		l.position.y += n_("higher")
	lamps.append([l, l.light_energy])
	l.light_energy = 0.0
	l.visible = false


## The stone of a roof (D19Look keeps it when LOW and HIGH change).
static func shine(m: StandardMaterial3D) -> StandardMaterial3D:
	if on():
		m.roughness = n_("rough")
		m.metallic_specular = 0.6
		m.set_meta("shine", m.roughness)
	return m


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if lamps.is_empty() or cam == null:
		return
	_next -= delta
	if _next <= 0.0:
		_next = 0.15
		var at := cam.global_position - cam.global_basis.z * 7.0
		var list: Array = lamps.map(func(e: Array) -> Array: return [(e[0] as OmniLight3D).global_position.distance_squared_to(at), e[0]])
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		_near.clear()
		for i in mini(int(n_("most")), list.size()):
			_near[list[i][1]] = true
	for e: Array in lamps:
		var l: OmniLight3D = e[0]
		var want: float = e[1] if _near.has(l) else 0.0
		if l.visible or want > 0.0:
			l.light_energy = move_toward(l.light_energy, want, delta * float(e[1]) * 3.0)
			l.visible = l.light_energy > 0.0

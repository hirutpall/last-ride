class_name D42Dry
extends RefCounted
## Draft 42: where it must not rain ([d42_rain] in data/draft4.cfg). `indoors` is for the rain of the main scene (EnvRain), whose rooms have
## no solid ceilings: the hallways of the parkour, the lobby and stairs of the high-rise, the hangar. `rooftop`: the fight on the roof
## after the parkour. The rain of all other fights (D33Rain) looks for a ceiling over the camera by itself.


static func on() -> bool:
	return Config.has_value("d42_rain", "enabled") and bool(Config.value("d42_rain", "enabled"))


static func indoors(main: Node, cam: Camera3D) -> bool:
	if not on() or cam == null:
		return false
	var hangar := main.get_node_or_null("Hangar") as Node3D
	if hangar and hangar.is_visible_in_tree() and hangar.is_ancestor_of(cam):
		return true
	var h := D19Highrise.here
	if not is_instance_valid(h) or not h.is_inside_tree():
		return false
	if h.shot in ["lobby", "stairs", "chase", "top"]:
		return true
	if h.parkour == null or h.parkour.course == null or not h.parkour.visible:
		return false
	var p := h.parkour.course.to_local(cam.global_position)
	for i in D19Course.HALLS.size():
		var hall: Array = D19Course.HALLS[i]
		if -p.z > float(hall[0]) and -p.z < float(hall[1]) and absf(p.x) < 3.6 and p.y < D19Highrise.TOP + float((Config.value("d42_rain", "ceilings") as Array)[i]):
			return true
	return false


## Is this fight the one on the roof after the parkour?
static func rooftop(f: Node) -> bool:
	if not on() or not bool(Config.value("d42_rain", "dry_rooftop")):
		return false
	var n := f
	while n:
		if n is D20Roof:
			return true
		n = n.get_parent()
	return false

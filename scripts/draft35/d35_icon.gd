class_name D35Icon
extends Control
## Draft 35: a small round button beside the round map. They all stand on one circle close round the map (designer), from the top right
## downwards: LASER KATANA, survival instinct (island only), jetpack, SUPER SPRINT, SUPER CAR. Only the circle itself can be touched.
## Numbers: [d35_icons]. Palace and hangar (D22Map): as before.

const ORDER := ["katana", "instinct", "jet", "super_sprint", "super_car"]


static func f(key: String) -> float:
	return float(Config.value("d35_icons", key))


static func rings(walk: D22Walk) -> bool:
	return Config.has_value("d35_icons", "enabled") and bool(Config.value("d35_icons", "enabled")) and (walk.palace is D24Island or walk.palace is D29City)


## Where the button `what` stands (its upper left corner, 104 x 104); `old`: where it stood before.
static func at(walk: D22Walk, what: String, old: Vector2) -> Vector2:
	if not rings(walk):
		return old
	var city := walk.palace is D29City
	var half := float(Config.value("d29_map" if city else "d22_map", "size")) / 2
	var list: Array = ORDER.filter(func(n: String) -> bool: return n != "instinct" or not city)
	var round_ := half + f("gap") + 46.0
	var step := 2.0 * asin((92.0 + f("between")) / 2.0 / round_)
	var a := asin(-(40.0 + half - 52.0) / round_) + step * list.find(what)
	return Vector2.ONE * (40.0 + half - 52.0) + Vector2.from_angle(a) * round_


static func make(walk: D22Walk, what: String, draw_it: Callable, press: Callable) -> D35Icon:
	var i := D35Icon.new()
	i.name = what.to_pascal_case()
	var s := D22Map._m("size")
	i.position = at(walk, what, Vector2(40 + s + 6, 40 + s * 0.62 + 108 + (ORDER.find(what) - 2) * 112))
	i.size = Vector2.ONE * 104.0
	i.visible = false
	i.draw.connect(draw_it)
	i.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
			i.accept_event()
			press.call())
	walk.ui.add_child(i)
	return i


func _has_point(p: Vector2) -> bool:
	return p.distance_to(size / 2) < 49.0


## The round map itself: only inside its circle a tap opens the big map.
class Map extends ColorRect:
	func _has_point(p: Vector2) -> bool:
		return p.distance_to(size / 2) < size.x / 2

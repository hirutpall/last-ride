class_name D40Yard
extends RefCounted
## The buildings upgrade in the fight yard: the three shops from the same pieces as the street (`shop`, called by RoadBuilder._build_yard instead of
## _build_shop_front), and houses where there was nothing: a row across the road, one behind the wall at each end, far towers (`around`).
## The way of the police (gap in the far wall) and the lane stay open. Numbers: [d40_yard]; enabled = false = as before.

static func on() -> bool:
	return Config.has_value("d40_yard", "enabled") and bool(Config.value("d40_yard", "enabled")) and D40Street.on()


static func v(key: String) -> Variant:
	return Config.value("d40_yard", key)


## A yard shop at distance d with its counter at side cs: same place, size, storeys and names as RoadBuilder._build_shop_front(i, d, cs).
static func shop(yard: Node3D, i: int, d: float, cs: float) -> void:
	var f0 := cs + 1.0
	yard._fr_register_colors()
	var paint: Color = (v("shop_walls") as Array)[i]
	yard._kit.house(yard, RandomNumberGenerator.new(), d - 4.0, d + 4.0, int(yard._shop_pick("storeys", i)), 0, f0, cs + 7.0,
			{"paint": paint, "kinds": v("shop_kinds"), "balcony": 1})
	# One long board with the shop's own name.
	var gf := float(Config.value("env_shops", "ground_floor_height"))
	var y0 := gf - 1.14
	var y1 := gf - 0.36
	var street: D40Street = yard._kit.street
	var g: Dictionary = yard._kit._group(d - 4.0, d + 4.0)
	street.box(g, D40Street.PIPE, d - 3.86, d + 3.86, f0 - 0.2, f0 - 0.02, y0 - 0.05, y1 + 0.05, true, true)
	street.box(g, (v("shop_signs") as Array)[i], d - 3.8, d + 3.8, f0 - 0.23, f0 - 0.2, y0, y1, true)
	var c: Color = v("shop_letters")
	yard._sign_label(str(yard._shop_pick("names_kn", i)), Track.point(d, f0 - 0.25, y1 - 0.27), 0.0034, c, true)
	yard._sign_label(str(yard._shop_pick("names_en", i)), Track.point(d, f0 - 0.25, y0 + 0.19), 0.0025, c, false)


## The houses round the yard.
static func around(yard: Node3D) -> void:
	yard._fr_register_colors()
	var far: float = yard._yf("far_wall_at")
	for r: Dictionary in v("rows"):
		_row(yard, r)
	var walls: Array = Config.value("env_skyline", "wall_colors")
	for i in walls.size():
		yard._rs_colors["sk_wall_%d" % i] = walls[i]
	for k: String in ["teal", "white", "window"]:
		yard._rs_colors["sk_" + k] = Config.value("env_skyline", k)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(v("seed"))
	for t: Array in v("towers"):      # [along, near side of it, storeys]
		var near := absf(t[1])
		yard._apartment(t[0], t[0] + rng.randf_range(16.0, 24.0), near, 13.0, int(t[2]), signf(t[1]), "sk_wall_0", rng)
	yard._flush_roadside("EnvYardTowers")


## A row of houses: at = (along, side) of its first corner, turn = degrees (180: looks at the yard from across the road, -90: from the far end,
## 90: from the near end), long = metres. `from` keeps the dice of the rows apart.
static func _row(yard: Node3D, r: Dictionary) -> void:
	var holder := Node3D.new()
	holder.name = "YardRow%d" % int(r.from)
	holder.rotation_degrees.y = r.turn
	var from: float = r.from
	holder.position = Track.point((r.at as Vector2).x, (r.at as Vector2).y) - Basis(Vector3.UP, deg_to_rad(r.turn)) * Track.point(from, 0.0)
	yard.add_child(holder)
	var kit := D27Kit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(v("seed")) + int(from)
	var widths: Array = Config.value("env_frontage", "widths")
	var paints: int = (Config.value("env_frontage", "wall_colors") as Array).size()
	var deep := float(Config.value("env_frontage", "depth"))
	var x := from
	var end: float = from + float(r.long)
	var last := -1
	while end - x > 0.01:
		var w := float(widths[rng.randi() % widths.size()])
		if end - x <= 13.0:
			w = end - x
		elif end - x - w < 6.0:
			w = end - x - 6.0
		var c := rng.randi() % paints
		if c == last:
			c = (c + 1) % paints
		last = c
		kit.house(yard, rng, x, x + w, rng.randi_range(2, 4), c, 0.0, deep)
		x += w
	kit.flush(holder)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(deep, 8.0, float(r.long))
	shape.shape = box
	shape.position = Track.point(from + float(r.long) / 2.0, deep / 2.0, 4.0)
	body.add_child(shape)
	holder.add_child(body)

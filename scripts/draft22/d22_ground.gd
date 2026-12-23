class_name D22Ground
extends RefCounted
## Draft 22: what is solid on one floor of the palace, without physics (as D21Place, for any size).
## A solid is [x, z, half width, half depth, height, what]; walls are solids of height 99.
##   push_out(p, r)      out of everything          way(a, b)   corner points round everything
##   sees(a, b, over)    nothing as high as `over`   reach(...)  how far, 0 .. 1

const CELL := 0.5

var solids: Array = []
var area := Rect2(-10, -10, 20, 20)
var grid := AStarGrid2D.new()


func add(x: float, z: float, hw: float, hd: float, h: float, what := "") -> void:
	solids.append([x, z, hw, hd, h, what])


func make_grid(wide := 0.38) -> void:
	var a := Vector2i((area.position / CELL).ceil())
	var b := Vector2i((area.end / CELL).floor())
	grid.region = Rect2i(a, b - a + Vector2i.ONE)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(a.x, b.x + 1):
		for z in range(a.y, b.y + 1):
			grid.set_point_solid(Vector2i(x, z), not clear(Vector3(x * CELL, 0, z * CELL), wide))


func clear(p: Vector3, r: float) -> bool:
	if not area.grow(-r).has_point(Vector2(p.x, p.z)):
		return false
	for s: Array in solids:
		if absf(p.x - s[0]) < s[2] + r and absf(p.z - s[1]) < s[3] + r:
			return false
	return true


func push_out(p: Vector3, r: float) -> Vector3:
	for turn in 2:  # (twice: out of one may be into the next)
		for s: Array in solids:
			var near := Vector2(clampf(p.x, s[0] - s[2], s[0] + s[2]), clampf(p.z, s[1] - s[3], s[1] + s[3]))
			var off := Vector2(p.x, p.z) - near
			if off.length_squared() >= r * r:
				continue
			if off.length() > 0.001:
				off = off.normalized() * r
				p.x = near.x + off.x
				p.z = near.y + off.y
			else:
				var dx: float = s[2] + r - absf(p.x - s[0])
				var dz: float = s[3] + r - absf(p.z - s[1])
				if dx < dz:
					p.x += dx * (1.0 if p.x >= s[0] else -1.0)
				else:
					p.z += dz * (1.0 if p.z >= s[1] else -1.0)
	p.x = clampf(p.x, area.position.x + r, area.end.x - r)
	p.z = clampf(p.z, area.position.y + r, area.end.y - r)
	return p


func cell(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))
	c = c.clamp(grid.region.position, grid.region.end - Vector2i.ONE)
	if not grid.is_point_solid(c):
		return c
	var best := c
	var least := INF
	for x in range(-4, 5):
		for z in range(-4, 5):
			var o := c + Vector2i(x, z)
			if grid.is_in_boundsv(o) and not grid.is_point_solid(o):
				var d := Vector2(o.x * CELL - p.x, o.y * CELL - p.z).length()
				if d < least:
					least = d
					best = o
	return best


func way(a: Vector3, b: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ids := grid.get_id_path(cell(a), cell(b))
	var from := a
	var i := 0
	while i < ids.size():
		var far := i
		for k in range(ids.size() - 1, i, -1):
			if _straight(from, Vector3(ids[k].x * CELL, 0, ids[k].y * CELL)):
				far = k
				break
		from = Vector3(ids[far].x * CELL, 0, ids[far].y * CELL)
		out.append(from)
		i = far + 1
	return out


func _straight(a: Vector3, b: Vector3) -> bool:
	for s: Array in solids:
		if D21Place._hits(a, b, s, 0.36) < 1.0:
			return false
	return true


func sees(a: Vector3, b: Vector3, over: float) -> bool:
	return reach(a, b, over) >= 1.0


## How far one gets from `a` to `b` over things lower than `over`; `r` = made wider by so much.
func reach(a: Vector3, b: Vector3, over: float, r := 0.0) -> float:
	var k := 1.0
	for s: Array in solids:
		if s[4] >= over:
			k = minf(k, D21Place._hits(a, b, s, r))
	return k

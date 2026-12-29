class_name D42Solid
## Draft 42: things are solid for the whole body, not only for the place somebody stands at ([d42_solid]; enabled = false: as before).
##   D42Solid.out(a)            fights, finishers, take downs: how far the trunk of a figure (D28Apart) is in a wall, a box, a vehicle.
##                              D28Apart moves both figures of the pair by it, so that hands stay where they hold.
##   D42Solid.over(walk, dt)    he runs into something low, also in a fight, also a vehicle: he goes over it (asked by D22Walk)
##   D42Solid.round_(walk, go)  he runs at something small that is too high: he bends round it by himself

static func on(part := "enabled") -> bool:
	return Config.has_value("d42_solid", part) and bool(Config.value("d42_solid", "enabled")) and bool(Config.value("d42_solid", part))


static func f(key: String) -> float:
	return float(Config.value("d42_solid", key))


# --- bodies in a clip -------------------------------------------------------------------------------------------------------------------

## From the place he stands at (that is free: his body stops at walls) to each piece of his trunk: what is between is solid.
static func out(a: D28Apart) -> Vector3:
	var space := a.rig.get_world_3d().direct_space_state
	var mid := a.rig.global_position
	var best := Vector3.ZERO
	for i in 5:
		var p := (a.raw_a[i] + a.raw_b[i]) * 0.5
		if p.y < mid.y + 0.2:      # (what lies on the ground beside him: kerbs are no walls)
			p.y = mid.y + 0.2
		var way := Vector3(p.x - mid.x, 0.0, p.z - mid.z)
		if way.length() < 0.06 or way.length() > 3.0:
			continue
		var to := p + way.normalized() * a.rad[i]
		var h := hit(space, Vector3(mid.x, p.y, mid.z), to)
		if h.is_empty():
			continue
		var n: Vector3 = h["normal"] * Vector3(1, 0, 1)
		if n.length() < 0.5:
			continue
		n = n.normalized()
		var deep := (h["position"] as Vector3 - to).dot(n) + 0.02
		if deep > best.length():
			best = n * deep
	return best.limit_length(f("most"))


## The first solid thing on the way: no people, but vehicles.
static func hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, D28Solid.TOUCH)
	var not_: Array[RID] = []
	for i in 5:
		q.exclude = not_
		var h := space.intersect_ray(q)
		if h.is_empty() or not (h["collider"] is CharacterBody3D and not h["collider"] is D24Car):
			return h
		not_.append(h["rid"])
	return {}


# --- Player 1 in the open areas ----------------------------------------------------------------------------------------------------------

static func over(w: D22Walk, _delta: float) -> Dictionary:
	if not on("vaults") or w.tame or w.busy or not w.running or w._speed < 3.0 or not w.body.is_on_floor() or w.on_ladder:
		return {}
	var h := w._ray(w.at + Vector3.UP * 0.45, w.at + Vector3.UP * 0.45 + w.facing * f("before"))
	if h.is_empty() or -(h["normal"] as Vector3).dot(w.facing) < 0.75:
		return {}
	var o := w._thing()
	if o.get("kind", "") == "vault" and o["top"] - w.at.y < f("vault_most") and absf((o["to"] as Vector3).y - w.at.y) < 0.6:
		o["calm"] = true
		return o
	if not h["collider"] is D24Car:
		return {}
	# A vehicle: over the bonnet, or on it and down on the other side.
	var d := (-(h["normal"] as Vector3) * Vector3(1, 0, 1)).normalized()
	var wall := Vector3(h["position"].x, w.at.y, h["position"].z)
	var top := w._floor(wall + d * 0.5, 1.6, 0.0)
	if top == -INF or top - w.at.y > f("car_most"):
		return {}
	for far: float in [1.9, 2.3, 2.7]:
		var to := wall + d * far
		var y := w._floor(to, 0.5, 0.8)
		if y > -INF and absf(y - w.at.y) < 0.5 and w._fits(Vector3(to.x, y, to.z)):
			return {"kind": "vault", "calm": true, "text": "", "to": Vector3(to.x, y, to.z), "top": top, "dir": d, "wall": wall}
	return {}


## `go` turned round a small thing before him; a long wall is left alone (he may want to run up it).
static func round_(w: D22Walk, go: Vector3) -> Vector3:
	if not on("rounds") or not w.running or w.tame or go.length() < 3.0:
		w.set_meta("bend", 0.0)
		return go
	var d := go.normalized()
	var ahead := f("ahead")
	var side: float = w.get_meta("bend", 0.0)
	if w._room(w.at, d, ahead) > ahead - 0.12:      # (as wide as he is)
		w.set_meta("bend", 0.0)
		return go
	if side == 0.0:
		var h := w._ray(w.at + Vector3.UP * 0.95, w.at + Vector3.UP * 0.95 + d * (ahead + 0.5))
		if not h.is_empty() and absf((h["normal"] as Vector3).y) > 0.5:      # (a slope)
			return go
	# He begins only where he sees the way past it; once he goes round it he goes on, however close he is.
	for turn: float in ([20.0, 32.0, 42.0] if side == 0.0 else [20.0, 35.0, 50.0, 65.0, 80.0, 90.0]):
		for s: float in ([side] if side != 0.0 else [1.0, -1.0]):
			var e := d.rotated(Vector3.UP, deg_to_rad(turn) * s)
			var far := ahead + 0.7 if side == 0.0 else 1.0
			if w._room(w.at, e, far) > far - 0.15:
				w.set_meta("bend", s)
				return e * go.length()
	return go

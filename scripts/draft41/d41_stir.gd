class_name D41Stir
extends Node
## Draft 41: the men on the roofs and towers of the port do not stand like dolls while Player 1 looks at them from the high-rise: they look
## about, walk a few steps to and fro, smoke. Whom a rebel is about to take only turns a little (D36Cover knows his place). [d41_stir].

var cover: D36Cover
var _of := {}      # man -> {t, to, walks, yaw}


static func on() -> bool:
	return Config.has_value("d41_stir", "enabled") and bool(Config.value("d41_stir", "enabled"))


static func s_(key: String) -> float:
	return float(Config.value("d41_stir", key))


func _process(delta: float) -> void:
	if cover.mission.eye.mode == "":
		return
	var now := cover.mission.roof if cover.mission.step == "cover" else -1
	var fixed: Array = cover._list(now, "two") if now >= 0 else []
	for i in cover.all.size():
		var m := cover.all[i]
		if not m.alive or m.held or not m.visible or m.rig.process_mode == Node.PROCESS_MODE_DISABLED:
			_of.erase(m)
			continue
		if not _of.has(m):
			_of[m] = {"t": randf_range(0.0, s_("stand_max")), "to": m.position, "walks": false, "yaw": m.rotation.y}
		_one(m, _of[m], delta, m in fixed)


func _one(m: D36Man, e: Dictionary, delta: float, stays: bool) -> void:
	if e["walks"]:
		if stays:      # (his roof is next: back to his place first)
			e["to"] = m.home
		var way: Vector3 = (e["to"] - m.position) * Vector3(1, 0, 1)
		if way.length() > 0.06:
			m.rotation.y = lerp_angle(m.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-6.0 * delta))
			m.position = m.position.move_toward(e["to"], delta * 1.25 * clampf((-m.basis.z).dot(way.normalized()), 0.1, 1.0))
			if m.rig.current() != "hg/round":
				m.rig.play("hg/round")
			return
		e["walks"] = false
		e["t"] = randf_range(s_("stand_min"), s_("stand_max"))
		e["yaw"] = m.home_yaw + randf_range(-0.9, 0.9)
		m.rig.play(["hg/alert", "hg/watch", m.doing].pick_random())
	e["t"] -= delta
	m.rotation.y = lerp_angle(m.rotation.y, float(e["yaw"]) + 0.3 * sin(Time.get_ticks_msec() * 0.0011 + m.home.x), 1.0 - exp(-2.5 * delta))
	if e["t"] > 0.0:
		return
	if stays:
		if m.position.distance_to(m.home) > 0.1:
			e["to"] = m.home
			e["walks"] = true
			return
		e["t"] = randf_range(1.5, 3.5)
		e["yaw"] = m.home_yaw + randf_range(-0.7, 0.7)
		m.rig.play("hg/alert" if m.rig.current() == "hg/watch" else "hg/watch")
		return
	var far := s_("tower") if m.home.y >= D36Plan.TOWER_HIGH - 0.5 else s_("walk")
	var to := m.home + Vector3(randf_range(-far, far), 0, randf_range(-far, far) * 0.6)
	for h: Array in D36Plan.YARD:      # (not over the edge)
		var r: Rect2 = (h[0] as Rect2).grow(-1.0)
		if absf(h[1] - m.home.y) < 0.5 and (h[0] as Rect2).has_point(Vector2(m.home.x, m.home.z)):
			to.x = clampf(to.x, r.position.x, r.end.x)
			to.z = clampf(to.z, r.position.y, r.end.y)
	for o in cover.all:      # (and not into another one)
		if o != m and o.position.distance_to(to) < 1.2:
			e["t"] = 1.0
			return
	e["to"] = to
	e["walks"] = true

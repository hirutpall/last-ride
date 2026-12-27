class_name D28Ring
extends Node3D
## Draft 28: thin rings in the world instead of marks on the glass ([d28_ring] in data/draft4.cfg): on the ledge, ladder, door or thing
## the JUMP button would use now, and on the guard who can be taken down. They open softly as he comes near. The buttons themselves
## stay as they are; finishers, counters and shots keep their own signs. Made by D22Take (with D22Marks).

const KINDS := ["vault", "climb", "ladder", "over", "do", "chute"]

var take: D22Take
var _rings: Array = []       # [mesh, shown, place, kind]


static func on() -> bool:
	return Config.has_value("d28_ring", "enabled") and bool(Config.value("d28_ring", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d28_ring", key))


func _ready() -> void:
	name = "Rings"
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	for i in 3:      # the thing, the guard, the second guard
		var m := MeshInstance3D.new()
		m.mesh = q
		m.top_level = true
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/d28_ring.gdshader")
		s.render_priority = 3
		m.material_override = s
		add_child(m)
		_rings.append([m, 0.0, Vector3.ZERO])


## Where the thing of action `a` is; INF: nothing to point at (a jump into the open).
static func place(w: D22Walk, a: Dictionary) -> Vector3:
	if a.is_empty() or not a.get("kind", "") in KINDS:
		return Vector3.INF
	match a["kind"]:
		"vault", "climb":
			var p: Vector3 = a["wall"]
			return Vector3(p.x, float(a["top"]) if a.has("top") else p.y + float(a["high"]), p.z)
		"ladder":
			return (a["ladder"]["at"] as Vector3) * Vector3(1, 0, 1) + Vector3.UP * (w.at.y + (1.3 if a["up"] else 0.1))
		"over":
			return Vector3.INF
	if a.has("at") and a["at"] is Vector3:
		return a["at"]
	var from := w.at + Vector3.UP * 1.1
	var h := w._ray(from, from + w.facing * 1.6)
	return h["position"] if not h.is_empty() else Vector3.INF


func _process(delta: float) -> void:
	var w := take.walk if take else null
	if w == null or w.ui == null:
		return
	delta = minf(delta / maxf(Engine.time_scale, 0.05), 0.05)
	var cam := w.cam
	var quiet: bool = w.busy or w.filmed or w.scoped or not cam.current or not w.ui.visible
	var wants := [Vector3.INF, Vector3.INF, Vector3.INF]
	var colours := [Config.value("d28_ring", "colour"), D22Marks.RED, D22Marks.RED]
	if not quiet:
		if not (w.gun and w.gun.aiming) and not w.fighting:
			wants[0] = place(w, w.action)
		var i := 1
		for g: D22Sentry in [take.victim, take.second]:
			if g and g.alive():
				wants[i] = g.position + Vector3.UP * 1.35
				if take.how == "power":
					colours[i] = D22Marks.GOLD
			i += 1
	for i in 3:
		var r: Array = _rings[i]
		var m: MeshInstance3D = r[0]
		var there: bool = wants[i] != Vector3.INF
		if there:
			r[2] = wants[i] if r[1] <= 0.02 or (r[2] as Vector3).distance_to(wants[i]) > 1.5 else (r[2] as Vector3).lerp(wants[i], 1.0 - exp(-22.0 * delta))
		r[1] = lerpf(r[1], 1.0 if there else 0.0, 1.0 - exp(-(9.0 if there else 16.0) * delta))
		m.visible = r[1] > 0.02
		if not m.visible:
			continue
		var p := w.get_parent_node_3d().to_global(r[2]) if w.get_parent_node_3d() else r[2] as Vector3
		var far := cam.global_position.distance_to(p)
		var near := clampf(1.0 - (w.at.distance_to(r[2]) - 1.0) / 3.0, 0.45, 1.0)      # bigger the nearer he is
		var size := f("size") * D28Meter.far_size(far) * lerpf(1.6, 1.0, r[1]) * near * (1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.005))
		m.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * size), p)
		var s := m.material_override as ShaderMaterial
		s.set_shader_parameter("tint", colours[i])
		s.set_shader_parameter("shown", r[1])

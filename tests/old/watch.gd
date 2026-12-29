extends SkeletonModifier3D
# last on a skeleton: his final pose, as seen. Host.pairs() compares everybody
var rig; var s; var at := 0
static var all := []
static var worst := {}     # tag -> {"clipA+clipB": {part pair: [depth mm, frames, t]}}
static var frames := {}
static func put(r) -> void:
	if r.skeleton.get_node_or_null("Watch"): return
	var w = load("watch.gd").new(); w.name = "Watch"; w.rig = r; r.skeleton.add_child(w); all.append(w)
func _process_modification_with_delta(_d: float) -> void:
	if get_index() != get_parent().get_child_count() - 1: get_parent().move_child.call_deferred(self, -1)
	if s == null or rig.get_meta("w_name", "") != load("res://scripts/draft28/d28_shapes.gd").name_of(rig): s = load("res://scripts/draft28/d28_shapes.gd").of(rig); rig.set_meta("w_name", load("res://scripts/draft28/d28_shapes.gd").name_of(rig))
	s.read(get_skeleton()); at = Engine.get_process_frames()
static func find(root: Node) -> void:
	all = all.filter(func(w): return is_instance_valid(w))
	for r in root.find_children("*", "Node3D", true, false):
		if r is D4Rig and r.skeleton: put(r)
static func pairs(tag: String, t := 0.0, own := "") -> float:   # after the frame is drawn
	var deep := 0.0; var now := Engine.get_process_frames()
	frames[tag] = frames.get(tag, 0) + 1
	for i in all.size():
		var A = all[i]
		if not is_instance_valid(A) or not is_instance_valid(A.rig) or not A.rig.is_visible_in_tree() or A.s == null or A.at < now - 2: continue
		for j in range(i + 1, all.size()):
			var C = all[j]
			if not is_instance_valid(C) or not is_instance_valid(C.rig) or not C.rig.is_visible_in_tree() or C.s == null or C.at < now - 2: continue
			var ta = A.get_skeleton().global_transform; var tb = C.get_skeleton().global_transform
			if (ta * A.s.a[1]).distance_to(tb * C.s.a[1]) > 1.9: continue
			var sa = ta.basis.get_scale().x; var sb = tb.basis.get_scale().x
			for x in 17:
				var p = ta * A.s.a[x]; var q = ta * A.s.b[x]
				for y in 17:
					var c = Geometry3D.get_closest_points_between_segments(p, q, tb * C.s.a[y], tb * C.s.b[y])
					var d = A.s.r[x] * sa + C.s.r[y] * sb - c[0].distance_to(c[1])
					if d > 0.015 and A.rig.current() + C.rig.current() != "":
						var key = "%s & %s" % [A.rig.current(), C.rig.current()]; var part = "%s-%s" % [A.s.NAMES[x], C.s.NAMES[y]]
						if not worst.has(tag): worst[tag] = {}
						if not worst[tag].has(key): worst[tag][key] = {}
						var e = worst[tag][key].get(part, [0.0, 0, 0.0]); if d > e[0]: e[0] = d; e[2] = t
						e[1] += 1; worst[tag][key][part] = e; deep = maxf(deep, d)
	return deep
static func tell(most := 5, over := 0.02) -> void:
	for tag in frames:
		if not worst.has(tag): print("T28 CT %s: %d frames, nothing" % [tag, frames[tag]]); continue
		for key in worst[tag]:
			var l := []
			for part in worst[tag][key]:
				var e = worst[tag][key][part]
				if e[0] > over: l.append([e[0], "%s %d mm x%d @%.1f" % [part, e[0] * 1000, e[1], e[2]]])
			l.sort_custom(func(a, b): return a[0] > b[0])
			if not l.is_empty(): print("T28 CT %s (%d) %s: %s" % [tag, frames[tag], key, ", ".join(l.slice(0, most).map(func(e): return e[1]))])

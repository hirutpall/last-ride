class_name D28Apart
extends SkeletonModifier3D
## Draft 28: nobody is inside somebody else, in fights, take downs and films ([d28_apart] in data/draft4.cfg). After the clip and
## after the hands that hold (D27Grip) and strike (D20Contact), for two figures close together (D28Shapes: how thick they are):
##   1 the bodies   chests, bellies, hips, heads that overlap: both give way, half each (the upper one, if one lies)
##   2 the hands    what holds goes back to its place (the bodies have moved)
##   3 arms, legs   that are inside the other one are led round him; arms against arms and legs against legs: half each
## Every D4Rig has one; it sleeps until somebody is near. Nobody has to call anything. A pair that must overlap: ignore(a, b).

static var all: Array[D28Apart] = []
static var _n := {}
static var _on := -1
static var _tree: SceneTree

var rig: D4Rig
var shapes: D28Shapes
var raw_a := PackedVector3Array()       # as the clip has it, in the world
var raw_b := PackedVector3Array()
var fin_a := PackedVector3Array()       # as it was drawn
var fin_b := PackedVector3Array()
var rad := PackedFloat32Array()
var stamp := -9
var near: Array[D28Apart] = []
var shift := Vector3.ZERO
var wall := Vector3.ZERO                # Draft 42 (D42Solid): out of walls and vehicles, both of a pair
var wall_own := Vector3.ZERO
var pushed := 0.0                       # tests: metres the bodies gave way
var _ids := {}
var _tf := Transform3D()
var _named := ""
var _calm := 0
var _where := Vector3.INF
var _quiet := 0.0                      # Draft 41: so long (s) his clip has not moved him
var _was := PackedVector3Array()
var in_heap := false                   # Draft 41: he lies, and somebody who lies is close by
var _heap := {}                         # Draft 41: who lies on whom -> how much arms and legs still give way (1 .. 0)


static func on() -> bool:
	if _on < 0:
		_on = 1 if Config.has_value("d28_apart", "enabled") and bool(Config.value("d28_apart", "enabled")) else 0
	return _on == 1


static func _f(key: String) -> float:
	if not _n.has(key):
		_n[key] = float(Config.value("d28_apart", key))
	return _n[key]


static func of(r: D4Rig) -> void:
	if not on() or r.skeleton.get_node_or_null("Apart"):
		return
	var m := D28Apart.new()
	m.name = "Apart"
	m.rig = r
	m.active = false
	r.skeleton.add_child(m)
	r.apart = m
	if _tree == null:
		_tree = r.get_tree()
		_tree.process_frame.connect(_look_round)


## These two may be inside each other (a rider on his seat, a man cut in two).
static func ignore(a: D4Rig, b: D4Rig, yes := true) -> void:
	for p: Array in [[a, b], [b, a]]:
		var l: Array = (p[0] as D4Rig).get_meta("may_overlap", [])
		l.erase((p[1] as D4Rig).get_instance_id())
		if yes:
			l.append((p[1] as D4Rig).get_instance_id())
		(p[0] as D4Rig).set_meta("may_overlap", l)


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


# --- who is near whom -----------------------------------------------------------------------------------------------------------------

func _takes_part() -> bool:
	if not rig.is_inside_tree() or not rig.is_visible_in_tree() or rig.anim == null:
		return false
	if rig.ragdoll and rig.ragdoll.state != "":
		return false
	return not (rig.anim.current_animation if rig.anim.current_animation != "" else rig.anim.assigned_animation).begins_with("seat/")


static func _look_round() -> void:
	var cam := _tree.root.get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var far := _f("far")
	var reach := _f("near")
	var here: Array[D28Apart] = []
	for m in all:
		m.near.clear()
		var p := m.rig.global_position
		if p.distance_squared_to(eye) < far * far and m._takes_part():
			var sk := m.get_skeleton()      # (his hips: some clips carry him metres away from his place)
			m._where = sk.global_transform * sk.get_bone_pose_position(m._id("Hips"))
			here.append(m)
	var pairs := []
	for i in here.size():
		for k in range(i + 1, here.size()):
			var d := here[i]._where.distance_squared_to(here[k]._where)
			if d < reach * reach and not here[k].rig.get_instance_id() in here[i].rig.get_meta("may_overlap", []):
				pairs.append([d * (1.0 + 0.1 * here[i]._where.distance_to(eye)), here[i], here[k]])
	if pairs.size() > int(_f("at_once")):
		pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		pairs.resize(int(_f("at_once")))
	for p: Array in pairs:
		(p[1] as D28Apart).near.append(p[2])
		(p[2] as D28Apart).near.append(p[1])
	if D42Pair.on():
		for p: Array in pairs:
			D42Pair.mind((p[1] as D28Apart).rig, (p[2] as D28Apart).rig)
		D42Pair.step(_tree.root.get_process_delta_time())
	var wanted := {}
	for p: Array in pairs:
		D28Holds.mind((p[1] as D28Apart).rig, (p[2] as D28Apart).rig, wanted)
		D28Holds.mind((p[2] as D28Apart).rig, (p[1] as D28Apart).rig, wanted)
	if D28Holds.on():
		D28Holds.done(wanted, all)
	for m in here:
		m.active = not m.near.is_empty() or m.shift.length() > 0.001 or m.wall.length() > 0.001
	for m in all:
		if m.active and not m in here:
			m.active = false
			m.in_heap = false
			m.shift = Vector3.ZERO
			m.wall = Vector3.ZERO
			m.wall_own = Vector3.ZERO


## After what moves the hands, before what follows them (stick, clothes).
func _order() -> void:
	var sk := get_skeleton()
	var first := 9999
	for n: Node in [sk.get_node_or_null("Stick"), D19Clothes.of(rig)]:
		if n and n.get_parent() == sk:
			first = mini(first, n.get_index())
	for n: String in ["HandGrip", "Contact"]:
		var o := sk.get_node_or_null(n)
		if o and o.get_index() > get_index():
			sk.move_child.call_deferred(self, o.get_index())
			return
	if first < get_index():
		sk.move_child.call_deferred(self, first)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	var frame := Engine.get_process_frames()
	var fresh := stamp < frame - 3
	if fresh or _calm <= 0:
		_calm = 30
		_order()
		var now := D28Shapes.name_of(rig)
		if shapes == null or now != _named:
			_named = now
			shapes = D28Shapes.of(rig)
	_calm -= 1
	stamp = frame
	var out := sk.global_transform
	_tf = out
	_read(sk, out, raw_a, raw_b)
	if raw_a.size() != D28Shapes.N:
		raw_a = shapes.a.duplicate()
		raw_b = shapes.b.duplicate()
		fin_a = shapes.a.duplicate()
		fin_b = shapes.b.duplicate()
		_read(sk, out, raw_a, raw_b)
	var big := out.basis.get_scale().x
	rad = shapes.r.duplicate()
	for i in rad.size():
		rad[i] *= big
	_mind_the_heap(delta)
	# 1. The bodies.
	var want := Vector3.ZERO
	for o in near:
		if o.stamp >= frame - 1 and o.raw_a.size() == D28Shapes.N:
			o.follow()
			want += _give_way(o)
	want = want.limit_length(_f("most"))
	shift = want if fresh else shift.lerp(want, 1.0 - exp(-(_f("quick") if want.length() > shift.length() else _f("back")) * delta))
	if D42Solid.on("bodies"):
		wall_own = D42Solid.out(self) if not near.is_empty() else Vector3.ZERO
		var off := wall_own
		for o in near:
			if o.stamp >= frame - 1 and o.wall_own.length() > off.length():
				off = o.wall_own
		wall = off if fresh else wall.lerp(off, 1.0 - exp(-D42Solid.f("quick") * delta))
		if wall.length() < 0.001:
			wall = Vector3.ZERO
	pushed = (shift + wall).length()
	if pushed > 0.0005:
		var hips := _id("Hips")
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + out.basis.inverse() * (shift + wall))
		# 2. What holds, holds.
		var grip := sk.get_node_or_null("HandGrip") as D27Grip
		if grip and grip.active:
			grip.again()
	elif want == Vector3.ZERO:
		shift = Vector3.ZERO
	_read(sk, out, fin_a, fin_b)
	# 3. Arms and legs.
	for o in near:
		if o.stamp >= frame - 1 and o.fin_a.size() == D28Shapes.N:
			var k: float = _heap.get(o, 1.0)
			if k > 0.01:
				_limbs(sk, out, o, k)


## Draft 41 ([d41_still]): two who lie, one of them already still (dead): their arms and legs stop giving way to each other. Each
## answered where the other one's had been a frame before, so both jumped to and fro for ever.
func _mind_the_heap(delta: float) -> void:
	if not Config.has_value("d41_still", "enabled") or not bool(Config.value("d41_still", "enabled")):
		return
	var moved := _was.size() != raw_a.size()
	if not moved:
		for i in raw_a.size():
			if raw_a[i].distance_squared_to(_was[i]) > 0.000009:
				moved = true
				break
	_was = raw_a.duplicate()
	_quiet = 0.0 if moved else _quiet + delta
	var now := {}
	in_heap = false
	for o in near:
		if o.raw_a.size() != D28Shapes.N:
			continue
		var lie := not _stands(raw_a, raw_b) and not _stands(o.raw_a, o.raw_b)
		in_heap = in_heap or lie
		var heap := lie and (_quiet > 0.1 or o._quiet > 0.1)
		now[o] = move_toward(_heap.get(o, 1.0), 0.0 if heap else 1.0, delta * float(Config.value("d41_still", "quick")))
	_heap = now



## His pieces are from the last frame: he may have been moved since (a film, a drag).
func follow() -> void:
	var t := get_skeleton().global_transform
	if t != _tf:
		var d := t * _tf.affine_inverse()
		_tf = t
		raw_a = d * raw_a
		raw_b = d * raw_b
		fin_a = d * fin_a
		fin_b = d * fin_b


func _read(sk: Skeleton3D, out: Transform3D, a: PackedVector3Array, b: PackedVector3Array) -> void:
	shapes.read(sk)
	if a.size() != D28Shapes.N:
		return
	for i in D28Shapes.N:
		a[i] = out * shapes.a[i]
		b[i] = out * shapes.b[i]


func _id(bone: String) -> int:
	if not _ids.has(bone):
		_ids[bone] = get_skeleton().find_bone(D4Rig.B + bone)
	return _ids[bone]


# --- 1: the bodies --------------------------------------------------------------------------------------------------------------------

static func _mid(a: PackedVector3Array, b: PackedVector3Array) -> Vector3:
	return (a[0] + b[0] + a[2] + b[2]) * 0.25


static func _stands(a: PackedVector3Array, b: PackedVector3Array) -> bool:
	return ((a[3] + b[3]) - (a[0] + b[0])).normalized().y > 0.55


## How far he goes so that his trunk and that of `o` only touch (both ask the same question: the answers are opposite).
func _give_way(o: D28Apart) -> Vector3:
	var level := _stands(raw_a, raw_b) and _stands(o.raw_a, o.raw_b)
	var n := _mid(raw_a, raw_b) - _mid(o.raw_a, o.raw_b)
	if n.length() > 1.3:
		return Vector3.ZERO
	if level:
		n.y = 0.0
	if n.length() < 0.03:
		n = rig.global_basis.z if get_instance_id() > o.get_instance_id() else -o.rig.global_basis.z
	n = n.normalized()
	var touch := _f("touch")
	var most := 0.0
	for i in 5:
		for k in 5:
			var full := rad[i] + o.rad[k] - touch
			var c := Geometry3D.get_closest_points_between_segments(raw_a[i], raw_b[i], o.raw_a[k], o.raw_b[k])
			var v := c[0] - c[1]
			var d := v.length_squared()
			if d >= full * full:
				continue
			var along := v.dot(n)
			most = maxf(most, sqrt(maxf(along * along - d + full * full, 0.0)) - along)
	if most <= 0.0:
		return Vector3.ZERO
	var share := 0.5
	if not level and absf(n.y) > 0.5:      # one is on top of the other: nobody goes into the ground
		share = 1.0 if n.y > 0.0 else 0.0
	return n * most * share


# --- 3: arms and legs -----------------------------------------------------------------------------------------------------------------

## The three joints of each limb; the first capsule of the three; the bones.
const LIMBS := [[5, "LeftArm", "LeftForeArm", "LeftHand"], [8, "RightArm", "RightForeArm", "RightHand"], [11, "LeftUpLeg", "LeftLeg", "LeftFoot"], [14, "RightUpLeg", "RightLeg", "RightFoot"]]

## The lowest point of his clip over the place he stands at (m).
func low() -> float:
	var y := INF
	for i in raw_a.size():
		y = minf(y, minf(raw_a[i].y, raw_b[i].y) - rad[i])
	return y - rig.global_position.y


func _limbs(sk: Skeleton3D, out: Transform3D, o: D28Apart, much := 1.0) -> void:
	var touch := _f("touch")
	var grip := sk.get_node_or_null("HandGrip") as D27Grip
	var his := (o.fin_a[1] + o.fin_b[1]) * 0.5
	for l in 4:
		var e: Array = LIMBS[l]
		var first: int = e[0]
		var leg := l >= 2
		if fin_a[first].distance_to(his) > 1.75:
			continue
		var root := fin_a[first]
		var mid := fin_a[first + 1]
		var end := fin_a[first + 2]
		var tip := fin_b[first + 2]
		var one := root.distance_to(mid)
		var two := mid.distance_to(end)
		var holds: bool = not leg and grip != null and grip.active and grip.arms.has("Left" if l == 0 else "Right")
		var was_mid := mid
		var was_end := end
		var moved := false
		for turn in 4:
			var worst := 0.004
			var way := Vector3.ZERO
			var at := 0.0
			var which := -1
			for i in 3:
				if holds and i == 2:       # (that hand is where it belongs)
					continue
				var p: Vector3 = [root, mid, end][i]
				var q: Vector3 = [mid, end, tip][i]
				var r := rad[first + i]
				var c0 := (p + q) * 0.5
				var long := p.distance_to(q) * 0.5 + r
				for k in D28Shapes.N:
					var part := 1.0
					if k >= 11:
						part = 0.5 if leg else 1.0
					elif k >= 5:
						if leg:
							continue       # (his arm goes out of the way of my leg)
						part = 0.5
						if holds and i == 1 or o._holds(k):
							part = 1.0 if o._holds(k) and not holds else 0.0
							if part == 0.0:
								continue
					var full := r + o.rad[k] - touch
					var ha := o.fin_a[k]
					var hb := o.fin_b[k]
					var room := long + ha.distance_to(hb) * 0.5 + o.rad[k]
					if c0.distance_squared_to((ha + hb) * 0.5) > room * room:
						continue
					var c := Geometry3D.get_closest_points_between_segments(p, q, ha, hb)
					var v := c[0] - c[1]
					var d := v.length()
					var deep := (full - d) * part * much
					if deep <= worst:
						continue
					worst = deep
					# Far inside: out on the side where his shoulder or hip is.
					var home := (root - c[1]).normalized()
					way = (v / maxf(d, 0.001)).lerp(home, clampf(1.0 - d / (full * 0.45), 0.0, 1.0)).normalized() if k < 5 else (v.normalized() if d > 0.005 else home)
					at = clampf(p.distance_to(c[0]) / maxf(p.distance_to(q), 0.001), 0.0, 1.0)
					which = i
			if which < 0:
				break
			moved = true
			if leg and way.y < 0.0:
				way.y = 0.0
				way = way.normalized() if way.length() > 0.1 else (root - his).normalized()
			var step := way * worst
			match which:
				0:
					mid += step / maxf(at, 0.35)
				1:
					var w := at * at + (1.0 - at) * (1.0 - at)
					mid += step * (1.0 - at) / w
					if not holds:
						end += step * at / w
				2:
					end += step
					mid += step * 0.35
			var hand := tip - end if which != 2 else tip + step - end
			if holds:
				mid = _elbow(root, mid, end, one, two)
			else:
				mid = root + root.direction_to(mid) * one
				end = mid + mid.direction_to(end) * two
			tip = end + hand
		if not moved:
			continue
		var most := _f("limb_most")
		if (end - was_end).length() > most:
			end = was_end + (end - was_end).limit_length(most)
			mid = _elbow(root, mid, end, one, two)
		var inv := out.affine_inverse()
		_aim(sk, _id(e[1]), _id(e[2]), inv * mid)
		var keep := sk.get_bone_global_pose(_id(e[3])).basis
		_aim(sk, _id(e[2]), _id(e[3]), inv * end)
		var t := sk.get_bone_global_pose(_id(e[3]))
		t.basis = keep
		sk.set_bone_global_pose(_id(e[3]), t)
		if holds:      # (exactly on its place again)
			pass
		fin_a[first + 1] = mid
		fin_b[first] = mid
		fin_a[first + 2] = end
		fin_b[first + 1] = end
		fin_b[first + 2] = tip


## Is capsule `k` an arm of his that holds somebody?
func _holds(k: int) -> bool:
	if k > 10:
		return false
	var grip := get_skeleton().get_node_or_null("HandGrip") as D27Grip
	return grip != null and grip.active and grip.arms.has("Left" if k < 8 else "Right")


## The elbow for a hand that stays where it is, on the side of `to`.
static func _elbow(root: Vector3, to: Vector3, end: Vector3, one: float, two: float) -> Vector3:
	var way := root.direction_to(end)
	var d := clampf(root.distance_to(end), absf(one - two) + 0.01, one + two - 0.001)
	var x := (one * one - two * two + d * d) / (2.0 * d)
	var side := (to - root).slide(way)
	if side.length() < 0.002:
		side = Vector3.DOWN.slide(way)
	return root + way * x + side.normalized() * sqrt(maxf(one * one - x * x, 0.0))


func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3) -> void:
	var here := sk.get_bone_global_pose(bone)
	var tip := sk.get_bone_global_pose(child).origin
	var a := here.origin.direction_to(tip)
	var b := here.origin.direction_to(to)
	if a.length() < 0.5 or b.length() < 0.5 or a.dot(b) < -0.999:
		return
	here.basis = Basis(Quaternion(a, b)) * here.basis
	sk.set_bone_global_pose(bone, here)

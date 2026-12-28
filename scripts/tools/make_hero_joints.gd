extends SceneTree
## Draft 28: Player 1's approved meshes once more, with what D28Joints needs (the old files stay as they are):
##   godot --headless --path . --script res://scripts/tools/make_hero_joints.gd
##   godot --path . --script res://scripts/tools/make_hero_joints.gd -- grains     (the layered weaves)
## In:  assets/models/hero_suit_real, hero_casual_real, hero_head_real (+ _low, + blood, dust, bruises)
## Out: the same names + "_joints" (+ _low, _blood_0 ..), textures/real/hero_pores.res, outfit_grains.res
##   clothes: one surface instead of six (CUSTOM0.x = which cloth), twist bones in forearm and upper arm, the shapes elbow_l/r,
##            knee_l/r (what a sleeve or trouser leg loses when it is bent by 90 degrees, and its folds)
##   friends: friend_<i>_head_long: the same longer fingers (_long: KNUCKLES, LONGER, THUMB)
##   head:    longer fingers; skin, hair, rest (eyes, teeth, metal) instead of five; shapes flat_l/r (palm spread), relax_l/r (soft curl); CUSTOM0

const IN := "res://assets/models/"
const PICS := "res://assets/textures/real/"
const LAYERS := ["wool", "satin", "cotton", "leather", "silk", "metal", "twill", "knit", "denim"]
const GRAINS := ["wool", "silk", "cotton", "leather", "knit", "denim"]
const F1 := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

var j := {}      # bone -> place in the T-pose


func _initialize() -> void:
	await process_frame
	await process_frame
	if "grains" in OS.get_cmdline_user_args():      # (needs a real screen: layered pictures cannot be saved with --headless)
		_pores()
		_grains()
		quit()
		return
	var clothes: GDScript = load("res://scripts/draft25/d25_hero.gd")
	var rig: Node3D = load("res://scripts/draft4/d4_rig.gd").call("make_test") if false else await _rig()
	var him: Object = clothes.call("hero", rig)
	for b: String in him.get("_bound"):
		j[b.trim_prefix("mixamorig_").trim_prefix("mixamorig:")] = (him.get("_bound")[b] as Transform3D).origin
	print("joints: arm %s elbow %s wrist %s knee %s" % [j["LeftArm"], j["LeftForeArm"], j["LeftHand"], j["LeftLeg"]])
	for k: String in ["hero_suit_real", "hero_casual_real"] if not "heads" in OS.get_cmdline_user_args() else []:
		for e: String in ["", "_low", "_blood_0", "_blood_1", "_dust_0", "_dust_1"]:
			_outfit(k, e)
	for e: String in ["", "_low"]:
		_head("hero_head_real", e)
		for i in 4:
			_friend("friend_%d_head" % i, e)
	pass
	quit()


func _rig() -> Node3D:
	var scene: Node = (load("res://scenes/test/palace_walk.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for i in 600:
		await process_frame
		var w: Variant = scene.get("walk")
		if w and w.get("rig"):
			return w.get("rig")
	return null


func _save(m: Resource, path: String) -> void:
	print("%s: %s" % [path.get_file(), error_string(ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS))])


# --- clothes --------------------------------------------------------------------------------------------------------------------------------

func _outfit(k: String, e: String) -> void:
	if not ResourceLoader.exists(IN + k + e + ".res"):
		return
	var from: ArrayMesh = load(IN + k + e + ".res")
	var bones: Array = (from.get_meta("bones") as Array).duplicate()
	var extra: Dictionary = (from.get_meta("extra") as Dictionary).duplicate() if from.has_meta("extra") else {}
	for s: String in ["Left", "Right"]:
		for t: Array in [["ArmTwist", "Arm", 0.12], ["ForeTwist", "ForeArm", 0.6]]:
			var a: Vector3 = j[s + str(t[1])]
			var b: Vector3 = j[s + ("ForeArm" if t[1] == "Arm" else "Hand")]
			var p := a.lerp(b, t[2])
			extra[s + str(t[0])] = [s + str(t[1]), [p.x, p.y, p.z]]
			bones.append(s + str(t[0]))
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED      # (the shapes are whole places; a stain has none of its own and said otherwise)
	var old := from.get_blend_shape_count()
	for i in old:
		out.add_blend_shape(from.get_blend_shape_name(i))
	for n: String in ["elbow_l", "elbow_r", "knee_l", "knee_r"]:
		out.add_blend_shape(n)
	var spot := e.contains("blood") or e.contains("dust")
	var all: Array = []
	var shapes: Array = []
	for s in from.get_surface_count():
		var a := from.surface_get_arrays(s)
		var bs := from.surface_get_blend_shape_arrays(s)
		_twist(a, bones)
		for i in 4:
			bs.append(_bend(a, bones, i, bs[0] if bs.size() > 0 else null))
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		if a[Mesh.ARRAY_INDEX] == null:
			a[Mesh.ARRAY_INDEX] = PackedInt32Array(range(n))
		var c := PackedFloat32Array()
		c.resize(n * 4)
		for i in n:
			c[i * 4] = maxi(LAYERS.find(from.surface_get_name(s)), 0)
		a[Mesh.ARRAY_CUSTOM0] = c
		if all.is_empty():
			all = a
			shapes = bs
		else:
			var plus: int = all[Mesh.ARRAY_VERTEX].size()
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in idx.size():
				idx[i] += plus
			a[Mesh.ARRAY_INDEX] = idx
			for i in all.size():
				if all[i] != null:
					all[i] = all[i] + a[i]
			for b in shapes.size():
				for i in (shapes[b] as Array).size():
					if shapes[b][i] != null:
						shapes[b][i] = shapes[b][i] + bs[b][i]
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, shapes, {}, F1)
	out.surface_set_name(0, "" if spot else "outfit")
	out.set_meta("bones", bones)
	if not extra.is_empty():
		out.set_meta("extra", extra)
	out.custom_aabb = from.custom_aabb
	print("%s%s: %d corners, %d triangles, 1 surface (before %d)" % [k, e, all[Mesh.ARRAY_VERTEX].size(), all[Mesh.ARRAY_INDEX].size() / 3, from.get_surface_count()])
	_save(out, IN + k + "_joints" + e + ".res")


## Weights of forearm and upper arm go partly to the twist bones.
func _twist(a: Array, bones: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n := ids.size() / v.size()
	for s: String in ["Left", "Right"]:
		for t: Array in [["ArmTwist", "Arm", "ForeArm"], ["ForeTwist", "ForeArm", "Hand"]]:
			var b := bones.find(s + str(t[1]))
			var to := bones.find(s + str(t[0]))
			var p: Vector3 = j[s + str(t[1])]
			var d: Vector3 = (j[s + str(t[2])] as Vector3) - p
			for i in v.size():
				for k in n:
					if ids[i * n + k] != b or ws[i * n + k] <= 0.01:
						continue
					var u := clampf((v[i] - p).dot(d) / d.length_squared(), 0.0, 1.0)
					var share := 1.0 - smoothstep(0.0, 0.7, u) if t[0] == "ArmTwist" else smoothstep(0.12, 0.95, u)
					var least := 0
					for q in n:
						if ws[i * n + q] < ws[i * n + least]:
							least = q
					if least == k:
						continue
					var gone := ws[i * n + least]
					var w := (ws[i * n + k] + gone) * share      # (the smallest one makes room)
					ws[i * n + k] = ws[i * n + k] + gone - w
					ids[i * n + least] = to
					ws[i * n + least] = w
					break
	a[Mesh.ARRAY_BONES] = ids
	a[Mesh.ARRAY_WEIGHTS] = ws


## What the skinning loses at 90 degrees, moved back into the T-pose; and the folds inside the bend.
func _bend(a: Array, bones: Array, which: int, like: Variant) -> Array:
	var side: String = ["Left", "Right"][which % 2]
	var arm := which < 2
	var lower: Array = (["ForeArm", "ForeTwist", "Hand"] if arm else ["Leg", "Foot", "ToeBase"]).map(func(b: String) -> int: return bones.find(side + b))
	var upper: Array = (["Arm", "ArmTwist"] if arm else ["UpLeg", "HemL2", "HemR2"]).map(func(b: String) -> int: return bones.find(side + b))
	var joint: Vector3 = j[side + ("ForeArm" if arm else "Leg")]
	var axis := Vector3(0, -1.0 if which == 0 else 1.0, 0) if arm else Vector3.RIGHT
	var full := Basis(axis, PI / 2)
	var along := ((j[side + ("Hand" if arm else "Foot")] as Vector3) - joint).normalized()
	var inner := full * along      # the way the lower part goes: that side is squeezed
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n := ids.size() / v.size()
	var out := v.duplicate()
	for i in v.size():
		var lo := 0.0
		var up := 0.0
		for k in n:
			if ids[i * n + k] in lower:
				lo += ws[i * n + k]
			elif ids[i * n + k] in upper:
				up += ws[i * n + k]
		var p := v[i] - joint
		if lo + up < 0.5 or p.length() > 0.2:
			continue
		var w := lo / (lo + up)
		var m := Basis(Vector3.RIGHT * (1.0 - w) + full.x * w, Vector3.UP * (1.0 - w) + full.y * w, Vector3.BACK * (1.0 - w) + full.z * w)
		var lost := Basis(axis, w * PI / 2) * p - m * p
		var move := (m.inverse() * lost).limit_length(0.03)
		var u := p.dot(along)
		var in_ := clampf((p - along * u).normalized().dot(inner), 0.0, 1.0)
		move += normals[i] * in_ * 0.0045 * sin(u * TAU / 0.034) * exp(-pow(u / 0.06, 2.0))
		out[i] = v[i] + move
	var s: Array = (like as Array).duplicate() if like != null else []
	if s.is_empty():
		s.resize(3)
	s[0] = out
	s[1] = normals
	if a[Mesh.ARRAY_TANGENT] != null:
		s[2] = a[Mesh.ARRAY_TANGENT]
	return s


# --- head and hands ----------------------------------------------------------------------------------------------------------------------------

func _head(k: String, e: String) -> void:
	var from: ArrayMesh = load(IN + k + e + ".res")
	var out := ArrayMesh.new()
	out.blend_shape_mode = from.blend_shape_mode
	for i in from.get_blend_shape_count():
		out.add_blend_shape(from.get_blend_shape_name(i))
	for n: String in ["flat_l", "flat_r", "relax_l", "relax_r"]:
		out.add_blend_shape(n)
	var fists := [from.get_blend_shape_count() - 2, from.get_blend_shape_count() - 1]
	assert(str(from.get_blend_shape_name(fists[0])) == "fist_l")
	var mids: Array = []
	var rest_: Array = []
	var rest_shapes: Array = []
	var skin: PackedVector3Array
	for s in from.get_surface_count():
		if from.surface_get_name(s) == "skin":
			skin = from.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		if from.surface_get_name(s) == "eyes":
			var v: PackedVector3Array = from.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for q: float in [1.0, -1.0]:
				var box := AABB()
				for p in v:
					if p.x * q > 0.0:
						box = AABB(p, Vector3.ZERO) if box == AABB() else box.expand(p)
				mids.append(Vector3(box.get_center().x, box.get_center().y, box.end.z - box.size.y / 2))
	var lid := _lid(skin, mids[0], from)
	for s in from.get_surface_count():
		var what := from.surface_get_name(s)
		var a := from.surface_get_arrays(s)
		var bs := from.surface_get_blend_shape_arrays(s)
		if what == "skin":
			_long(a, bs, bs[fists[0]][0], bs[fists[1]][0])
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in 2:
			bs.append(_palm(v, bs[fists[i]], 1.0 if i == 0 else -1.0))
		for i in 2:
			bs.append(_soft(v, bs[fists[i]], 1.0 if i == 0 else -1.0))
		var c := PackedFloat32Array()
		for p in v:
			if what in ["skin", "hair"]:
				c.append_array([p.x, p.y, p.z, 0.0])
			elif what == "eyes":
				var q := 1.0 if p.x > 0.0 else -1.0
				var m: Vector3 = mids[0 if q > 0.0 else 1]
				c.append_array([(p.x - m.x) * q, p.y - m.y, 0.0, 0.0])
			else:
				c.append_array([0.0, 0.0, 2.0 if what == "metal" else 1.0, 0.0])
		a[Mesh.ARRAY_CUSTOM0] = c
		if what in ["skin", "hair"]:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, bs, _far(from, s), F1)
			out.surface_set_name(out.get_surface_count() - 1, what)
		elif rest_.is_empty():
			rest_ = a
			rest_shapes = bs
		else:
			var plus: int = rest_[Mesh.ARRAY_VERTEX].size()
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in idx.size():
				idx[i] += plus
			a[Mesh.ARRAY_INDEX] = idx
			for i in rest_.size():
				if rest_[i] != null:
					rest_[i] = rest_[i] + a[i]
			for b in rest_shapes.size():
				for i in (rest_shapes[b] as Array).size():
					if rest_shapes[b][i] != null:
						rest_shapes[b][i] = rest_shapes[b][i] + bs[b][i]
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rest_, rest_shapes, {}, F1)
	out.surface_set_name(out.get_surface_count() - 1, "eyes")
	out.set_meta("bones", from.get_meta("bones"))
	out.set_meta("lid", lid)
	out.custom_aabb = from.custom_aabb
	print("%s%s: %d surfaces (before %d), eye %s, lid %s" % [k, e, out.get_surface_count(), from.get_surface_count(), mids[0], lid])
	_save(out, IN + k + "_joints" + e + ".res")


const KNUCKLES := 0.866        # metres from the middle of the body, in the T-pose
const LONGER := 0.34            # of what lies beyond them
const THUMB := 0.17

## Longer fingers. Every other shape follows; the closed fist stays the one that was approved.
func _long(a: Array, bs: Array, fist_l: PackedVector3Array, fist_r: PackedVector3Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var was := v.duplicate()
	for i in v.size():
		var u := absf(v[i].x) - KNUCKLES
		if u <= 0.0:
			continue
		var side := signf(v[i].x)
		var thumb := v[i].z > -0.008
		v[i].x += side * u * u / (u + 0.012) * (THUMB if thumb else LONGER * 1.12)
	a[Mesh.ARRAY_VERTEX] = v
	for s: Array in bs:
		var p: PackedVector3Array = s[0]
		var same := p == fist_l or p == fist_r
		for i in p.size():
			if v[i] != was[i] and (not same or p[i].distance_to(was[i]) < 0.0005):
				p[i] = v[i]
		s[0] = p


## The lighter versions for far away, as they are in the file.
func _far(from: ArrayMesh, s: int) -> Dictionary:
	var d: Dictionary = (from.get("_surfaces") as Array)[s]
	var got := {}
	var list: Array = d.get("lods", [])
	for i in range(0, list.size() - 1, 2):
		var b: PackedByteArray = list[i + 1]
		var ix := PackedInt32Array()
		var small: bool = d["vertex_count"] <= 65535
		for k in b.size() / (2 if small else 4):
			ix.append(b.decode_u16(k * 2) if small else b.decode_u32(k * 4))
		got[float(list[i])] = ix
	print("  far %s: %s" % [from.surface_get_name(s), got.values().map(func(x: PackedInt32Array) -> int: return x.size() / 3)])
	return got


## A friend's head with the same longer fingers; nothing else changes.
func _friend(k: String, e: String) -> void:
	var from: ArrayMesh = load(IN + k + e + ".res")
	var out := ArrayMesh.new()
	out.blend_shape_mode = from.blend_shape_mode
	var l := -1
	var r := -1
	for i in from.get_blend_shape_count():
		var n := str(from.get_blend_shape_name(i))
		out.add_blend_shape(n)
		l = i if n == "fist_l" else l
		r = i if n == "fist_r" else r
	for s in from.get_surface_count():
		var a := from.surface_get_arrays(s)
		var bs := from.surface_get_blend_shape_arrays(s)
		if from.surface_get_name(s) == "skin":
			_long(a, bs, bs[l][0], bs[r][0])
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, bs, _far(from, s))
		out.surface_set_name(s, from.surface_get_name(s))
	for m: StringName in from.get_meta_list():
		out.set_meta(m, from.get_meta(m))
	out.custom_aabb = from.custom_aabb
	_save(out, IN + k + "_long" + e + ".res")


## How high the lower lid stands on the left eye: a + b x + c x x (metres from its middle).
func _lid(skin: PackedVector3Array, mid: Vector3, _from: ArrayMesh) -> Vector3:
	var pts := {}
	for p in skin:
		var d := p - mid
		if d.z < 0.004 or d.y > -0.001 or absf(d.x) > 0.0115 or absf(d.length() - 0.0152) > 0.0022:
			continue
		var k := roundi(d.x / 0.0025)
		if not pts.has(k) or d.y > pts[k].y:
			pts[k] = Vector2(d.x, d.y)
	print("lower lid: %s" % str(pts.values()))
	if pts.size() < 3:
		return Vector3(-0.0062, 0.0, 22.0)
	# Least squares, solved as three equations.
	var s := [0.0, 0.0, 0.0, 0.0, 0.0]
	var r := [0.0, 0.0, 0.0]
	for p: Vector2 in pts.values():
		for i in 5:
			s[i] += pow(p.x * 100.0, i)
		for i in 3:
			r[i] += p.y * pow(p.x * 100.0, i)
	var m := Basis(Vector3(s[0], s[1], s[2]), Vector3(s[1], s[2], s[3]), Vector3(s[2], s[3], s[4]))
	var x := m.inverse() * Vector3(r[0], r[1], r[2])
	return Vector3(x.x, x.y * 100.0, x.z * 10000.0)


## Fingers straight and spread like a fan; the fist shape says which corners are fingers.
func _palm(v: PackedVector3Array, fist: Array, side: float) -> Array:
	var out := v.duplicate()
	var f: PackedVector3Array = fist[0]
	var root_ := INF
	var lo := INF
	var hi := -INF
	for i in v.size():
		if v[i].x * side > 0.7 and v[i].distance_to(f[i]) > 0.004:
			root_ = minf(root_, v[i].x * side)
	for i in v.size():
		if v[i].x * side > root_ + 0.035:
			lo = minf(lo, v[i].z)
			hi = maxf(hi, v[i].z)
	for i in v.size():
		var d := v[i].distance_to(f[i])
		if v[i].x * side < 0.7 or d < 0.0005:
			continue
		var k := smoothstep(0.0005, 0.02, d)
		var fan := clampf((v[i].z - (lo + hi) / 2) / maxf((hi - lo) / 2, 0.01), -1.3, 1.3)
		var base := Vector3(root_ * side, v[i].y, v[i].z)
		var p := v[i] - (f[i] - v[i]) * 0.1      # a little straighter than at rest
		p = base + Basis(Vector3.UP, -side * deg_to_rad(9.0) * fan * k) * (p - base)
		out[i] = p
	return [out, fist[1], fist[2]] if fist.size() > 2 else [out, fist[1]]


## A soft curl: the little finger most, the forefinger least.
func _soft(v: PackedVector3Array, fist: Array, side: float) -> Array:
	var out := v.duplicate()
	var f: PackedVector3Array = fist[0]
	var lo := INF
	var hi := -INF
	for i in v.size():
		if v[i].x * side > 0.7 and v[i].distance_to(f[i]) > 0.01:
			lo = minf(lo, v[i].z)
			hi = maxf(hi, v[i].z)
	for i in v.size():
		if v[i].x * side > 0.7 and hi > lo:
			out[i] = v[i].lerp(f[i], lerpf(1.25, 0.6, clampf((v[i].z - lo) / (hi - lo), 0.0, 1.0)))
	return [out, fist[1], fist[2]] if fist.size() > 2 else [out, fist[1]]


# --- pictures ---------------------------------------------------------------------------------------------------------------------------------

func _picture(im: Image, named: String) -> void:
	im.generate_mipmaps()
	var t := PortableCompressedTexture2D.new()
	t.keep_compressed_buffer = true
	t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	_save(t, PICS + named + ".res")


## Skin close by: pores and the fine lines between them, as a relief that repeats.
func _pores() -> void:
	var n := 512
	var h := PackedFloat32Array()
	h.resize(n * n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.frequency = 0.045
	var lines := noise.get_seamless_image(n, n)
	lines.convert(Image.FORMAT_L8)
	var d := lines.get_data()
	for i in n * n:
		h[i] = smoothstep(0.0, 0.3, d[i] / 255.0) * 0.6
	for q in 2400:
		var c := Vector2(rng.randf() * n, rng.randf() * n)
		var r := rng.randf_range(2.2, 4.2)
		for y in range(int(c.y - r * 2), int(c.y + r * 2) + 1):
			for x in range(int(c.x - r * 2), int(c.x + r * 2) + 1):
				var k := Vector2(x, y).distance_to(c) / r
				h[posmod(y, n) * n + posmod(x, n)] -= 0.9 * exp(-k * k)
	var im := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var dx := h[y * n + (x + 1) % n] - h[y * n + (x + n - 1) % n]
			var dy := h[((y + 1) % n) * n + x] - h[((y + n - 1) % n) * n + x]
			var v := Vector3(-dx, dy, 1.6).normalized()
			im.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	_picture(im, "hero_pores")
	im.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	_picture(im, "hero_pores_low")


## All weaves in one picture with layers: red, green = relief, blue = light and dark.
func _grains() -> void:
	var list: Array[Image] = []
	for g: String in GRAINS:
		var a := (load(PICS + "weave_%s_grain.res" % g) as Texture2D).get_image()
		var b := (load(PICS + "weave_%s_normal.res" % g) as Texture2D).get_image()
		for i: Image in [a, b]:
			if i.is_compressed():
				i.decompress()
			i.clear_mipmaps()
			i.convert(Image.FORMAT_RGB8)
			if i.get_size() != Vector2i(256, 256):
				i.resize(256, 256)
		var da := a.get_data()
		var db := b.get_data()
		for i in 256 * 256:
			db[i * 3 + 2] = da[i * 3 + 1]
		var im := Image.create_from_data(256, 256, false, Image.FORMAT_RGB8, db)
		im.generate_mipmaps()
		list.append(im)
	var t := Texture2DArray.new()
	t.create_from_images(list)
	_save(t, PICS + "outfit_grains.res")

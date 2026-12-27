class_name D28Holds
extends RefCounted
## Draft 28: who holds whom, by the clips that the two are playing ([d28_holds] pairs in data/draft4.cfg): the arm round the neck,
## the hands on the arms of somebody who is held, the tackle, the first aid. D28Apart asks for every two figures close together;
## the hands go onto the skin (D27Grip, D28Shapes). A film or a move that leads a hand itself comes first.
## A pair: "his clip > the clip of the other one": [[hand, bone of the other one, right, up, ahead (metres, as he stands), fingers
## (direction, or 0,0,0 = a fist), from, to (seconds of his clip)], ...]. Bone "arms": the arms of the other one, whichever is near;
## "wrist": hand in hand, right and right, if both are near enough.

static var _pairs := {}
static var _on := -1


static func on() -> bool:
	if _on < 0:
		_on = 1 if D27Grip.on() and Config.has_value("d28_holds", "enabled") and bool(Config.value("d28_holds", "enabled")) else 0
		if _on:
			_pairs = Config.value("d28_holds", "pairs")
	return _on == 1


static func clip(r: D4Rig) -> String:
	return str(r.anim.current_animation if r.anim.current_animation != "" else r.anim.assigned_animation)


## Every frame, for two that are near each other.
static func mind(a: D4Rig, b: D4Rig, wanted: Dictionary) -> void:
	if not on():
		return
	var list: Array = _pairs.get(clip(a) + " > " + clip(b), [])
	if list.is_empty():
		return
	var t := a.anim.current_animation_position if a.anim.current_animation != "" else 99.0
	for e: Array in list:
		if t < float(e[6]) or t > float(e[7]):
			continue
		var side: String = e[0]
		wanted[[a, side]] = true
		var g := D27Grip.of(a)
		var key := "%s %d %s" % [side, b.get_instance_id(), e[1]]
		if g.arms.has(side):
			var now: Dictionary = g.arms[side]
			if now.get("auto", "") == key and now["goal"] > 0.0 or not now.has("auto") and now["goal"] > 0.0:
				continue
		if e[1] == "wrist":
			if a.global_position.distance_to(b.global_position) > 1.5:
				continue
			D27Grip.clasp(a, side, b, side, 0.2)
			D27Grip.of(b).arms[side]["auto"] = key
			wanted[[b, side]] = true
		else:
			var bone: String = e[1]
			var x: float = e[2]
			if bone == "arms":
				var off := (b.skeleton.global_transform.affine_inverse() * a.global_position).x      # (+ = at his left)
				bone = ("LeftArm" if off > 0.0 else "RightArm") if absf(off) > 0.22 else side + "Arm"
				x = 0.0
				if absf(off) > 0.22 and (side == "Left") == (off > 0.0):
					bone = bone.replace("Arm", "ForeArm")
			if bone.ends_with("Arm"):
				D27Grip.wrist(a, side, b, bone, 0.12)
			else:
				g.hold(side, on_him(b, bone, x, e[3], e[4]), 0.12, 0.09, b, e[5])
		g.arms[side]["auto"] = key


## What nobody wants any more is let go (once a frame, after all pairs).
static func done(wanted: Dictionary, all: Array[D28Apart]) -> void:
	for m in all:
		var g := m.rig.skeleton.get_node_or_null("HandGrip") as D27Grip
		if g == null:
			continue
		for side: String in g.arms:
			var h: Dictionary = g.arms[side]
			if h.has("auto") and h["goal"] > 0.0 and not wanted.has([m.rig, side]):
				g.let_go(side, 0.15)


## A place on him that moves with him: metres from the joint `bone` as he stands (to his right, up, ahead).
static func on_him(b: D4Rig, bone: String, right: float, up: float, ahead: float) -> Callable:
	var i := b.skeleton.find_bone(D4Rig.B + bone)
	return func() -> Vector3:
		if not is_instance_valid(b) or not b.is_inside_tree():
			return Vector3.ZERO
		var sk := b.skeleton
		var t := sk.get_bone_global_pose(i)
		return sk.global_transform * (t.origin + t.basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse() * Vector3(-right, up, ahead))

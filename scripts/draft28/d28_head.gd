class_name D28Head
extends RefCounted
## Draft 28: where the head really is. The real bodies of Draft 25 and 27 (D25Hero, D27Friend, D27Cast) have smaller heads
## that sit lower than the old boxes (D4Rig.HEAD): blood that was meant for the boxes hung in the air above them.
## Places are on the head bone: y up, z ahead; measured from the meshes ([d28_head]). Used by D22Wounds, D22Dodge, D22Env, D6Blood.


static func on() -> bool:
	return Config.has_value("d28_head", "enabled") and bool(Config.value("d28_head", "enabled"))


## His real body, or null (the old box figure).
static func real(rig: D4Rig) -> D25Hero:
	return D19Clothes.of(rig) as D25Hero if rig and on() else null


## A place on the forehead or a cheek.
static func forehead() -> Vector3:
	var up: Array = Config.value("d28_head", "wound_up")
	return Vector3(0, randf_range(up[0], up[1]), float(Config.value("d28_head", "wound_ahead")))


## The middle of his head in the world.
static func mid(rig: D4Rig) -> Vector3:
	var j: Node3D = rig.joints["head"]
	return j.global_transform * (Config.value("d28_head", "mid") as Vector3) if real(rig) else j.global_position + Vector3.UP * 0.12

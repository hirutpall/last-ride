class_name D28Solid
extends RefCounted
## Draft 28: nobody walks, lunges or is knocked through anything ([d28_solid] in data/draft4.cfg; enabled = false: as before).
## The physics layers of the game (names in project.godot, Project Settings > Layer Names > 3D Physics):
##   1 world    ground, walls, shops, autos; Player 1 and the drivers of a fight are on it too
##   3 drivers  who can be aimed at (D4Fight.DRIVER_LAYER)
##   4 people   bystanders, townspeople, guards (D28People)      5 props   bikes, poles, trunks (D28Props)
##   2 foot_detail  the single steps of stairs, only for the feet (D28Limbs); the body glides over a smooth ramp
##   6 friends  who fights beside Player 1                       15 sky, 20 palace: D24Jet.SKY, D22Palace.LAYER
## Cameras and bullets do not ask for 4, 5 and 6: they see past people and poles as before.
##   D28Solid.player(body)                       what Player 1 meets
##   D28Solid.person(body, D28Solid.PEOPLE)      a CharacterBody3D that had no shape gets a capsule
##   D28Solid.glide(tween, body, to, seconds)    instead of tween_property(body, "global_position", to, seconds)
##   D28Solid.push(body, step)                   instead of global_position += step

const WORLD := 1
const PEOPLE := 1 << 3
const PROPS := 1 << 4
const FRIENDS := 1 << 5
## What a hand can touch, and what a foot can stand on (D28Limbs): never people, triggers, the sky.
const PALACE := 1 << 19
const FOOT := 1 << 1       # foot_detail: the single steps of stairs; nobody bumps into them
const TOUCH := WORLD | PROPS | PALACE
const STAND := TOUCH | FOOT
const SOFT := PEOPLE | PROPS | FRIENDS
## For cameras: everything but people and street props.
const VIEW := 0xFFFFFFFF & ~(SOFT | FOOT)


static func on(part := "enabled") -> bool:
	return Config.has_value("d28_solid", part) and bool(Config.value("d28_solid", "enabled")) and bool(Config.value("d28_solid", part))


static func f(key: String) -> float:
	return float(Config.value("d28_solid", key))


static func player(body: CharacterBody3D) -> void:
	if on():
		body.collision_mask |= SOFT
		body.safe_margin = f("margin")
	firm(body)


## Draft 42 ([d42_bodies]): a small margin, and no skating off sideways when he runs straight into somebody.
static func firm(body: CharacterBody3D) -> void:
	if meet("enabled"):
		body.safe_margin = float(Config.value("d42_bodies", "margin"))
		body.wall_min_slide_angle = deg_to_rad(float(Config.value("d42_bodies", "slide_angle")))


static func meet(part := "all_meet") -> bool:
	return Config.has_value("d42_bodies", part) and bool(Config.value("d42_bodies", "enabled")) and bool(Config.value("d42_bodies", part))


static func driver(body: CharacterBody3D) -> void:
	if on():
		body.collision_mask |= PEOPLE | PROPS | (FRIENDS if meet() else 0)


static func person(body: CollisionObject3D, layer: int, mask := 0) -> void:
	if not on("people"):
		return
	body.add_child(capsule(f("wide"), f("tall")))
	body.collision_layer = layer
	body.collision_mask = mask
	if mask == 0 and body is CharacterBody3D and meet():      # Draft 42: he stops at the others too
		body.collision_mask = WORLD | SOFT
		firm(body)


static func capsule(wide: float, tall: float) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = wide
	s.height = tall
	c.shape = s
	c.position.y = tall / 2.0
	return c


# --- moves of the fight ------------------------------------------------------------------------------------

## The same tween as before, but the body stops at walls and autos and goes round people.
static func glide(tween: Tween, body: Node3D, to: Vector3, seconds: float) -> Variant:
	if not on("moves") or not body is CharacterBody3D:
		return tween.tween_property(body, "global_position", to, seconds)
	var way := {"from": null, "side": 0.0}
	var id := body.get_instance_id()
	return tween.tween_method(func(k: float) -> void:
		var b := instance_from_id(id) as CharacterBody3D
		if b == null:
			return
		if way.from == null:   # (it may begin after an interval)
			way.from = b.global_position
		push(b, (way.from as Vector3).lerp(to, k) - b.global_position, way), 0.0, 1.0, seconds)


## One step; `way.side` keeps him on the same side of somebody he goes round.
static func push(body: Node3D, step: Vector3, way := {}) -> void:
	var b := body as CharacterBody3D
	if not on("moves") or b == null or b.collision_mask == 0 or not b.is_inside_tree():
		body.global_position += step
		return
	var up := step.y
	var left := Vector3(step.x, 0.0, step.z)
	if left.length() > 0.0001:
		var q := PhysicsTestMotionParameters3D.new()
		var hit := PhysicsTestMotionResult3D.new()
		q.exclude_bodies = _not(b)
		q.margin = 0.01
		var at := b.global_transform.translated(Vector3.UP * 0.08)   # (off the ground)
		for i in 4:
			q.from = at
			q.motion = left
			if not PhysicsServer3D.body_test_motion(b.get_rid(), q, hit):
				at.origin += left
				break
			var gone := hit.get_travel()
			gone.y = 0.0
			at.origin += gone
			var rest := left - left.normalized() * clampf(gone.dot(left.normalized()), 0.0, left.length())
			var n := hit.get_collision_normal()
			n.y = 0.0
			if n.length() < 0.05 or rest.length() < 0.0005:
				break
			n = n.normalized()
			left = rest - n * minf(rest.dot(n), 0.0)
			if hit.get_collider() is CharacterBody3D and left.length() < rest.length() * 0.75:
				var side := n.cross(Vector3.UP)
				if way.get("side", 0.0) == 0.0:
					way.side = -1.0 if side.dot(rest) < 0.0 else 1.0
				left = side * float(way.side) * rest.length() * 0.75
		b.global_position = Vector3(at.origin.x, b.global_position.y, at.origin.z)
	b.global_position.y += up


## Whom he does not go round: the man he means, and who lies on the ground.
static func _not(b: CharacterBody3D) -> Array[RID]:
	var out: Array[RID] = [b.get_rid()]
	var fight: Variant = b.get("fight")
	if fight == null or not is_instance_valid(fight):
		return out
	if b is D4Player:
		var t: Variant = b.get("target")
		if is_instance_valid(t) and t is CollisionObject3D:
			out.append((t as CollisionObject3D).get_rid())
	elif fight.player and (b is D4Driver or not meet()):
		out.append(fight.player.get_rid())
	for d: Node3D in fight.drivers + fight.out_drivers:
		if is_instance_valid(d) and d is D4Driver and (d.out or d.is_down()):
			out.append((d as CollisionObject3D).get_rid())
	return out

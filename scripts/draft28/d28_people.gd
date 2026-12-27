class_name D28People
extends Node3D
## Draft 28: whoever stands or walks near Player 1 is solid for him: guards, friends, townspeople, people of the street.
## They are moved by their own scripts and have no body, so a few capsules ([d28_solid] at_once) always stand where the
## nearest ones are. Everybody who should be solid is in the group "solid_people" (the node or figure that moves).
##   D28People.follow(body, scene)   body = Player 1's CharacterBody3D; off() = a move plays that puts him somewhere itself
## Only the friends who come along (D22Mate) let him by when he pushes for `give_way` seconds: in a narrow corridor they
## could lock Player 1 in.

const GROUP := "solid_people"

var body: CharacterBody3D
var off := Callable()
var _pool: Array = []        # [AnimatableBody3D, whom (or null)]
var _all: Array = []
var _look := 0.0
var _pushed := {}            # id -> seconds pushed; below 0: he makes way so long


static func follow(b: CharacterBody3D, parent: Node, is_off := Callable()) -> D28People:
	if not D28Solid.on("people"):
		return null
	b.collision_mask |= D28Solid.PEOPLE
	var p := D28People.new()
	p.name = "SolidPeople"
	p.body = b
	p.off = is_off
	parent.add_child(p)
	return p


func _ready() -> void:
	top_level = true
	process_physics_priority = -5   # (before Player 1 moves)
	for i in int(D28Solid.f("at_once")):
		var a := AnimatableBody3D.new()
		a.sync_to_physics = false
		a.collision_layer = 0
		a.collision_mask = 0
		a.add_child(D28Solid.capsule(D28Solid.f("wide"), D28Solid.f("tall")))
		add_child(a)
		_pool.append([a, null])


static func stands(who: Variant) -> bool:
	if not is_instance_valid(who) or not (who as Node3D).is_visible_in_tree():
		return false
	if who is D22Sentry:
		return who.alive() and not who.held and who.shown
	if who is D22Mate and who.scripted:
		return false
	return not who.has_meta("not_solid")


func _physics_process(delta: float) -> void:
	if not is_instance_valid(body) or not body.is_inside_tree():
		return
	var rest: bool = not body.is_physics_processing() and not off.is_valid() or off.is_valid() and off.call()
	var at := body.global_position
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		var far := D28Solid.f("near")
		_all = []
		for n: Node in get_tree().get_nodes_in_group(GROUP):
			if n is Node3D and (n as Node3D).global_position.distance_squared_to(at) < far * far and stands(n):
				_all.append(n)
		_all.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
		_all.resize(mini(_all.size(), _pool.size()))
		for e: Array in _pool:   # each keeps his capsule
			if not _all.has(e[1]):
				e[1] = null
		for n: Node3D in _all:
			if not _pool.any(func(e: Array) -> bool: return e[1] == n):
				for e: Array in _pool:
					if e[1] == null:
						e[1] = n
						(e[0] as AnimatableBody3D).collision_layer = 0
						break
	for e: Array in _pool:
		var a: AnimatableBody3D = e[0]
		if rest or e[1] == null or not stands(e[1]):
			a.collision_layer = 0
			continue
		var who: Node3D = e[1]
		var to := who.global_position
		if D28Aside.on() and not who is D22Sentry:      # (he makes room: his capsule goes with him)
			to += D28Aside.ask(who, at, body.get_real_velocity())
		a.global_position = to
		var gap := Vector2(to.x - at.x, to.z - at.z).length()
		var touch := D28Solid.f("wide") + _wide()
		if a.collision_layer == 0:   # solid only once there is room between them
			if gap > touch + 0.03 or absf(to.y - at.y) > 1.9:
				a.collision_layer = D28Solid.PEOPLE
		_mind(who, a, gap < touch + 0.08 and absf(to.y - at.y) < 1.5, delta)


func _mind(who: Node3D, a: AnimatableBody3D, close: bool, delta: float) -> void:
	if not who is D22Mate:
		return
	var id := who.get_instance_id()
	var t: float = _pushed.get(id, 0.0)
	if t < 0.0:
		a.collision_layer = 0
		t = minf(t + delta, 0.0)
	elif close and _against(a):
		t += delta
		if t > D28Solid.f("give_way"):
			t = -1.5
	else:
		t = 0.0
	if t == 0.0:
		_pushed.erase(id)
	else:
		_pushed[id] = t


## He walks against that capsule and hardly gets on.
func _against(a: AnimatableBody3D) -> bool:
	if body.get_real_velocity().length() > 0.9:
		return false
	for i in body.get_slide_collision_count():
		if body.get_slide_collision(i).get_collider() == a:
			return true
	return false


func _wide() -> float:
	for c: Node in body.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is CapsuleShape3D:
			return ((c as CollisionShape3D).shape as CapsuleShape3D).radius
	return 0.35

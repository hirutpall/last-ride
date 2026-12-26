class_name D5Npc
extends CharacterBody3D
## One NPC or bystander (GDD "NPCs and bystanders"): the white-clothed NPC
## model (D5Rig.setup_npc) and, for now, the bystander life:
##  - WALKING: walks (or runs, when far) to his waiting spot (Draft 6: at
##    the road edge or beside an auto, from D5Crowd), round
##    the parked autos (D4Navigation);
##  - STANDING: faces the fight and plays a random idle (npc_taunt,
##    phone_call or npc_scared), a new one every few seconds. Draft 6: he
##    never circles or follows the fight; only if he is pushed off his spot
##    (or left it to drag a body) does he walk back.
##  - PULLING: D5Pulling moves him (to a downed driver, then dragging him).
##  - JOINED: taken out of the bystanders (Milestone 8 makes him fight; for
##    now he walks up near Player 1 and stands in a fighting stance).
## `original`: one of the five NPCs from the autos (only they can ever
## join); replacement bystanders are not. Numbers: [d5_crowd].

enum Mind { WALKING, STANDING, JOINED, PULLING }

var crowd: Node  # D5Crowd
var rig: D5Rig
var original := true
var mind := Mind.WALKING
## Draft 6: his waiting spot (D5Crowd). JOINED (the old stand-in) still
## uses `angle`: this angle around Player 1 (radians), at [d5_crowd]
## joined_distance.
var angle := 0.0
var home := Vector3.ZERO
var idle_clip := ""
var label := ""
## His look (D5Rig.setup_npc): kept when he joins a side.
var look := 0

var _idle_left := 0.0


func setup(npc_look: int) -> void:
	look = npc_look
	rig = D5Rig.new()
	rig.setup_npc(npc_look)
	add_child(rig)
	collision_layer = 0
	collision_mask = 0
	D28Solid.person(self, D28Solid.PEOPLE)


func fight_player() -> Node3D:
	return crowd.fight.player if crowd and crowd.fight else null


## Where he wants to stand now.
func spot() -> Vector3:
	var p := fight_player()
	var c: Vector3 = p.global_position if p else Vector3.ZERO
	if mind != Mind.JOINED:
		return home
	var r := float(Config.value("d5_crowd", "joined_distance"))
	return Vector3(c.x + cos(angle) * r, 0.0, c.z + sin(angle) * r)


func _physics_process(delta: float) -> void:
	var p := fight_player()
	if p == null:
		return
	var to_spot := spot() - global_position
	to_spot.y = 0.0
	var dist := to_spot.length()
	var to_p := p.global_position - global_position
	to_p.y = 0.0
	if mind == Mind.PULLING:
		return  # D5Pulling moves him
	match mind:
		Mind.WALKING:
			if dist <= float(Config.value("d5_crowd", "arrive_within")):
				_stand()
			else:
				_walk_to(spot(), dist, delta)
		Mind.JOINED:
			# Keeps close to Player 1 (Milestone 8 makes him fight).
			if dist > float(Config.value("d5_crowd", "arrive_within")):
				_walk_to(spot(), dist, delta)
			else:
				velocity = Vector3.ZERO
				if rig.current() != "fight_idle":
					rig.anim.speed_scale = 1.0
					rig.play("fight_idle")
				_face(to_p, delta)
		Mind.STANDING:
			velocity = Vector3.ZERO
			if dist > float(Config.value("d5_crowd", "move_when_off_by")):
				mind = Mind.WALKING  # pushed off his spot: back to it
				return
			_face(to_p, delta)
			_idle_left -= delta
			if _idle_left <= 0.0:
				_pick_idle()
	global_position.y = 0.0


func _walk_to(goal: Vector3, dist: float, delta: float, speed_over := -1.0) -> void:
	var dir := (goal - global_position)
	dir.y = 0.0
	dir = dir.normalized()
	var nav: D4Navigation = crowd.fight.nav if crowd and crowd.fight else null
	if nav:
		var s := nav.steer(global_position, goal)
		if s != Vector3.ZERO:
			dir = s
	var running := dist > float(Config.value("d5_crowd", "run_beyond")) if speed_over < 0.0 \
			else speed_over > float(Config.value("d6_execute", "run_from_speed"))
	var speed := float(Config.value("d5_crowd", "run_speed" if running else "walk_speed")) if speed_over < 0.0 else speed_over
	velocity = dir * speed
	move_and_slide()
	_face(dir, delta * 2.0)
	var clip := "run" if running else "walk"
	if rig.current() != clip:
		rig.play(clip)
	rig.anim.speed_scale = speed / float(Config.value("d4_brain", "clip_speed"))


func _stand() -> void:
	velocity = Vector3.ZERO
	mind = Mind.STANDING
	_pick_idle()


## A new random idle (taunting, phone call, scared), not the same one again.
func _pick_idle() -> void:
	var idles: Array = Config.value("d5_crowd", "idles")
	var pick: String = idles.pick_random()
	if idles.size() > 1:
		while pick == idle_clip:
			pick = idles.pick_random()
	idle_clip = pick
	rig.anim.speed_scale = 1.0
	rig.play(idle_clip)
	var t: Array = Config.value("d5_crowd", "idle_time")
	_idle_left = randf_range(float(t[0]), float(t[1]))


## Taken out of the bystanders (the join stand-in until Milestone 8).
func join() -> void:
	mind = Mind.JOINED
	idle_clip = ""


func _face(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.01:
		return
	var yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 8.0, 0.0, 1.0))


## Draft 6: hit by a stray blow while waiting: a flinch, then his idles go on.
func flinch() -> void:
	rig.anim.speed_scale = 1.0
	rig.play("hit_body")
	_idle_left = rig.length_of("hit_body")
	idle_clip = ""

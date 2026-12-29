class_name D22Mate
extends Node3D
## Draft 22: a friend in the palace. "tied" on a chair until Player 1 frees him; then he follows:
## he goes along Player 1's own trail (D22Story.frames) some steps behind, and copies every jump,
## climb and flight of it exactly, a moment later. `scripted`: D22Climb or D22Story moves him.
## Numbers: [d22_story] gap, late.

var story: D22Story
var who := 0              # 0 Arjun, 1 Vikram, 2 Sameer, 3 Kiran (D18Suit.friend)
var number := 0           # first or second behind him
var rig: D4Rig
var follows := false
var scripted := false
var gun: Node3D           # Arjun, once he has it
var pack: Node3D          # a parachute on his back
var wing: MeshInstance3D
var _cloth: ArrayMesh    # of his parachute, kept
var cur := 0.0            # where he is on the trail

var _speed := 0.0
var _path: Array = []    # he goes round to the trail: [[level, place], ...]
var _still_t := 0.0      # so long he has not come nearer though he should
var _along := 0.0        # metres of the trail behind him
var _aside := Vector3.ZERO
var _off := Vector3.ZERO
var _copying := false
var _flown := false
var _script := 0
var _used := 0
var hide: D36Stealth        # Draft 36: his own places while there are guards about
var fight: D41Fight         # Draft 41: his own places in a fight
var steps: D36Steps         # Draft 36: one hears him softly
var _flow := Vector3.ZERO   # Draft 36: how fast he goes, smoothed (_show)


func make(s: D22Story, i: int) -> void:
	story = s
	who = i
	name = str((Config.value("d22_story", "names") as Array)[i])
	add_to_group(D28People.GROUP)
	rig = D4Rig.new()
	rig.setup(HumanoidRig.Look.PLAYER, Config.value("d18_opening", "friend_shirts")[i], false, Config.value("d18_opening", "friend_trousers")[i])
	add_child(rig)
	D18Suit.friend(rig, i)
	D21Moves.give(rig)
	D22Moves.give(rig)
	D22Doings.give(rig)
	D22Doings.give(story.walk.rig)
	D19Moves.give(rig)
	story.watch.palace.shape_light(rig)


func take_gun() -> void:
	if gun:
		return
	D20Capture._give_pistol(rig)
	gun = rig.find_child("Pistol", true, false)
	(gun as MeshInstance3D).mesh = D22Pistol.mesh()
	D22Hands.give(rig)
	story.watch.palace.shape_light(gun.get_parent())
	reload()


## After so many shots, and when he gets the gun.
func shot() -> void:
	_used += 1
	if _used >= int(D22Reload._f("friend_shots")):
		reload()


func reload() -> void:
	_used = 0
	if gun:
		D22Reload.of(rig).start("pistol", gun, D22Reload._f("pistol"))


func look(d: Vector3) -> void:
	rig.basis = Basis(Vector3.UP, atan2(-d.x, -d.z))


func ahead() -> Vector3:
	return -rig.basis.z


func begin_script() -> void:
	_path = []
	scripted = true
	_script += 1
	_copying = false
	_off = Vector3.ZERO
	_aside = Vector3.ZERO
	rig.anim.speed_scale = 1.0


## Back to following, from where he is.
func end_script() -> void:
	scripted = false
	join()


## On to the trail at the place nearest to him, rather a late one.
func join() -> void:
	_copying = false
	_path = []
	_speed = 0.0
	var n := story.frames.size()
	var best := n - 1
	var least := INF
	for i in range(n - 1, maxi(n - 400, -1), -1):
		var d := position.distance_to(story.frames[i]["p"])
		if d < least - 0.05:
			least = d
			best = i
	cur = story.base + maxi(best, 0)


## Player 1 is in the air and he still stands there, whatever held him up: now he goes too.
func jump_after(i: int) -> void:
	print("[D22Mate] %s was not with him at the jump (script %s, %d to walk, %.1f m away): goes now (d22_mate.gd jump_after; [d22_story] late)" % [name, scripted, _path.size(), position.distance_to(story.frames[i - story.base]["p"])])
	begin_script()
	scripted = false
	cur = i
	_speed = 0.0
	position = story.frames[i - story.base]["p"]
	_drop_wing()
	if pack == null:
		_wear()


func _wear() -> void:
	_flown = false
	if pack == null:
		pack = D22Chute.give_pack(rig)
		story.watch.palace.shape_light(pack.get_parent())


func _undress() -> void:
	if pack:
		pack.get_parent().queue_free()
		pack = null


func step(delta: float) -> void:
	if not follows or scripted or story.frames.is_empty():
		return
	if D41Fight.on():
		if fight == null:
			fight = D41Fight.new(self)
		if fight.step(delta):
			return
	if D36Stealth.on():
		if hide == null:
			hide = D36Stealth.new(self)
		if hide.step(delta):
			return
	var end := story.base + story.frames.size() - 1
	cur = clampf(cur, story.base, end)
	var f: Dictionary = story.frames[int(cur) - story.base]
	if not _path.is_empty():
		_go_round(delta)
		return
	if f["busy"]:
		_copy(f, end, delta)
		return
	if _copying:  # (a move is over)
		_copying = false
		rig.basis = Basis(Vector3.UP, atan2(rig.basis.z.x, rig.basis.z.z))
		rig.anim.speed_scale = 1.0
	_off = _off.move_toward(Vector3.ZERO, delta * 2.0)
	_drop_wing()
	if pack and _flown and not f["fly"] and story.landed():
		_undress()
	# Along the trail, so many metres behind.
	var last: Dictionary = story.frames[-1]
	var behind: float = last["dist"] - f["dist"]
	var gap := (D23Roofs._f("gap") if story.roofs else D22Story._f("gap")) * (number + 1)
	if story.jump_between(int(cur)):  # he has gone on over something: close up
		gap = minf(gap, 0.5 + 0.5 * number)
	var want := 0.0
	if behind > gap:
		want = clampf((behind - gap) * 2.6 + 0.6, 0.8, 9.5)
	_speed = move_toward(_speed, want, delta * (26.0 if want > _speed else 14.0))
	if _speed < 0.35 and want == 0.0:
		_speed = 0.0
	if absf(_along - float(f["dist"])) > 3.0:
		_along = f["dist"]
	_along = maxf(_along, f["dist"]) + _speed * delta
	while cur < end and _speed > 0.0:
		var g: Dictionary = story.frames[int(cur) + 1 - story.base]
		if g["busy"]:
			if story.clock - float(g["t"]) > story.late(number):
				cur = int(cur) + 1
			break
		if float(g["dist"]) - float(story.frames[int(cur) - story.base]["dist"]) > 1.2:  # a hole in the trail (a taunt, a take down: nobody copies those)
			_cross(int(cur) + 1)
			return
		if g["dist"] > _along:
			break
		cur = int(cur) + 1
	f = story.frames[int(cur) - story.base]
	var to: Vector3 = f["p"]
	if cur < end and D36Stealth.steady():      # (between two points of the trail too, or he goes in jerks)
		var g: Dictionary = story.frames[int(cur) + 1 - story.base]
		var long: float = float(g["dist"]) - float(f["dist"])
		if not g["busy"] and long > 0.001 and long < 1.2:
			to = to.lerp(g["p"], clampf((_along - float(f["dist"])) / long, 0.0, 1.0))
	_step_aside(to, delta)
	var before := position
	position = position.move_toward(to + _aside, (maxf(_speed, 2.4) + 2.5) * delta)
	position += story.walk.out_of_walls(position, 0.2)
	var gone := Vector3(position.x - before.x, 0, position.z - before.z)
	_show(gone, delta)
	_still_t = _still_t + delta if want > 0.0 and gone.length() < 0.2 * delta else 0.0
	if _still_t > D22Story._f("stuck") and not last["busy"] and not last["fly"]:
		print("[D22Mate] %s is stuck %.1f m behind, goes round (d22_mate.gd step; [d22_story] stuck)" % [name, behind])
		_cross(end)


## To this place of the trail on his own way, through doors and over stairs.
func _cross(i: int) -> void:
	_still_t = 0.0
	cur = i
	var f: Dictionary = story.frames[i - story.base]
	_along = f["dist"]
	var to: Vector3 = f["p"]
	var high := maxf(position.y, to.y) > 2.0 * D22Plan.STORY + 2.0  # (on the tower: the ways of the palace do not lead there)
	_path = [] if high else story.watch.way(D22Routes.level_of(position.y), position, D22Routes.level_of(to.y), to) if not story.free_from(position, to) else []
	_path.append([D22Routes.level_of(to.y), to])


func _go_round(delta: float) -> void:
	_aside = _aside.move_toward(Vector3.ZERO, delta * 1.2)
	_speed = move_toward(_speed, 6.0, delta * 20.0)
	var go := _speed * delta
	var before := position
	while go > 0.0 and not _path.is_empty():
		var to: Vector3 = _path[0][1]
		var d := position.distance_to(to)
		position = position.move_toward(to, go)
		if d > maxf(go, 0.3):  # (beside a wall he cannot stand exactly there)
			break
		go -= minf(d, go)
		_path.pop_front()
	position += story.walk.out_of_walls(position, 0.2)
	_show(Vector3(position.x - before.x, 0, position.z - before.z), delta)


## The same move as his, from the same place.
func _copy(f: Dictionary, end: int, delta: float) -> void:
	if not _copying:
		_copying = true
		_speed = 0.0
	rig.anim.speed_scale = 1.0
	var steps := delta * Engine.physics_ticks_per_second
	cur = minf(cur + steps, end)
	f = story.frames[int(cur) - story.base]
	var flying: bool = f["fly"]
	_flown = _flown or flying
	var side: Vector3 = (f["b"] as Basis).x
	side.y = 0.0
	var wide := 0.0
	if flying:
		wide = D22Story._f("apart") if f["wing"] != null else 1.6 if float(f["p"].y) < D22Lake.TOP + 20.0 else 2.6
		if side.length() < 0.3:
			side = Vector3.RIGHT
	_off = _off.move_toward(side.normalized() * wide * D22Story.slot(number), delta * 4.5)
	_aside = _aside.move_toward(Vector3.ZERO, delta * 3.0)
	var was := position.y
	position = position.move_toward(f["p"] + _off + _aside, 60.0 * delta)
	if flying and position.y < D22Lake.TOP + 1.0 and not D22Lake.over(position):  # (on the shore he stays above the ground)
		var y := story.walk._floor(position, 1.2, 0.6)
		if y > -INF:
			position.y = maxf(position.y, y)
	rig.basis = f["b"]
	var clip: String = f["clip"]
	if clip.contains("/") and not rig.anim.has_animation(clip):  # a move he has not learnt yet
		var from := clip.get_slice("/", 0)
		if D4Animations.more.has(from) and not rig.anim.has_animation_library(from):
			rig.anim.add_animation_library(from, D4Animations.more[from])
	if clip != "" and rig.anim.has_animation(clip):
		if rig.anim.assigned_animation != clip or not rig.anim.is_playing():
			rig.play(clip)
		rig.anim.seek(minf(f["pos"], rig.length_of(clip) - 0.01), false)
	if f["wing"] != null:
		if wing == null:
			wing = MeshInstance3D.new()
			if _cloth == null:
				_cloth = D22Chute._wing_shape()
			wing.mesh = _cloth
			wing.top_level = true
			wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(wing)
			if story.roofs:
				D23Roofs.tint(wing, who)
			AudioCues.play("hit_cloth", 0.6)
		wing.transform = f["wing"]
		wing.position += _off
	else:
		_drop_wing()
	var lake := story.watch.palace.lake
	if flying and lake and was >= D22Lake.SURFACE and position.y < D22Lake.SURFACE and D22Lake.over(position):
		lake.splash(position, 1.0)
		AudioCues.play("pool_splash", randf_range(0.9, 1.0))
		D19Wet.soak(rig)
		_undress()


func _drop_wing() -> void:
	if wing == null:
		return
	var w := wing
	wing = null
	var tw := create_tween().set_parallel()
	tw.tween_property(w, "position", w.position + ahead() * 14.0 + Vector3.UP * 2.0, 2.2)
	tw.tween_property(w, "scale", Vector3.ONE * 0.03, 2.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.chain().tween_callback(w.queue_free)


## Out of the way when Player 1 or the other friend stands where he is.
func _step_aside(to: Vector3, delta: float) -> void:
	var push := Vector3.ZERO
	for p: Vector3 in story.others(self):
		var d := position - p
		if absf(d.y) > 1.2:
			continue
		d.y = 0.0
		if d.length() < 0.85:
			push += (d.normalized() if d.length() > 0.05 else rig.basis.x * signf(D22Story.slot(number))) * (0.85 - d.length())
	if story.roofs and story.walk._speed < 0.3 and _speed < 0.5:  # five of them: they stand beside him, in a fight wide apart, not one in the other
		var f := Vector3.FORWARD.rotated(Vector3.UP, story.walk.yaw)
		var spot := story.walk.at - to + (f.cross(Vector3.UP) * 2.7 * D22Story.slot(number) + f * 0.9 if story.walk.fighting else f.cross(Vector3.UP) * 1.25 * D22Story.slot(number) - f * 0.5)
		var go := _aside.move_toward(spot, delta * 3.2)
		if story.free_from(to, to + go):
			_aside = go
	elif push != Vector3.ZERO:
		var next := _aside + push.limit_length(1.0) * delta * 6.0
		if next.length() < 1.3 and story.free_from(to, to + next):
			_aside = next
	elif _speed > 0.5 and (not D36Stealth.steady() or story.others(self).all(func(p: Vector3) -> bool: return position.distance_to(p) > 1.05)):
		_aside = _aside.move_toward(Vector3.ZERO, delta * 1.2)


func _show(gone: Vector3, delta: float) -> void:
	var pace := gone.length() / maxf(delta, 0.001)
	var w := story.walk
	var go := 0.35
	var run := 2.7
	var sprint := 6.2
	if D36Stealth.steady():      # Draft 36: no change of clip to and fro ([d36_stealth] steady)
		_flow = _flow.lerp(gone / maxf(delta, 0.001), 1.0 - exp(-12.0 * delta))
		gone = _flow
		pace = _flow.length()
		var now := rig.current()
		go = 0.2 if now in ["walk", "hg/run", "pk/sprint", "pal/creep"] else 0.5
		run = 2.4 if now in ["hg/run", "pk/sprint"] else 3.0
		sprint = 5.6 if now == "pk/sprint" else 6.6
	var clip := "pal/low" if w.bent or w.cover.on and not w.cover.tall or w.fighting or hide and hide.active else "idle"
	var foe: D22Sentry = story.roofs.target(self) if story.roofs and gun and w.fighting and pace <= go else null
	if foe:
		clip = "pal/aim2"
		var to := foe.position - position
		rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-9.0 * delta))
	elif pace > go:
		var a := atan2(-gone.x, -gone.z)
		rig.rotation.y = lerp_angle(rig.rotation.y, a, 1.0 - exp(-12.0 * delta * (clampf((pace - go) * 0.9, 0.0, 1.0) if D36Stealth.steady() else 1.0)))
		clip = "pk/sprint" if pace > sprint else "hg/run" if pace > run else "pal/creep" if clip == "pal/low" else "walk"
	elif hide and hide.active:
		clip = hide.pose(delta)
	elif w.at.distance_to(position) < 6.0:
		var d := w.facing
		rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-2.5 * delta))
	if rig.current() != clip:
		rig.play(clip)
	var one: float = {"pk/sprint": 5.6, "hg/run": D21Moves.PACE["run"], "pal/creep": D22Moves.PACE["creep"], "walk": 1.4}.get(clip, 0.0)
	rig.anim.speed_scale = clampf(pace / one, 0.5, 2.0) if one > 0.0 else 1.0


func muzzle() -> Vector3:
	return gun.global_transform * Vector3(0, 0.045, -0.36) - Vector3.UP * story.watch.global_position.y if gun else position + Vector3.UP * 1.4

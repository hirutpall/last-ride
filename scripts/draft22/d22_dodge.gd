class_name D22Dodge
extends Node
## Draft 22: bullets at Player 1. Every shot (D22Shootout._shoot, D22Sniper.shoot_player) is a real line from the barrel
## past or through the place where he will be when the bullet gets there. A line that would go through him costs health,
## and he moves out of it just in time, so far that it passes him:
##   "step"  walking or standing, "run"  running: he turns from the waist up, the shoulder the bullet would hit swings
##           towards the camera and home again, he leans away a little; his legs go on standing, walking or running and turn only a little with him
##   "head"  in slow motion: a bullet at his head, or he cannot step (cover, AIM, a move of his own): head and body bend out of the line
## Under [d22_dodge] visible (15 %) he is too slow and the bullet hits him where one sees it: arm (under 15), leg (under
## 10, he limps from then on), chest (under 5), at nothing the head: dead. Never more than one of these stages at a time.
## The health bar is only shown after a blow by hand (D22Sniper.hurt "struck_text"). After his first death a hint
## explains it; he is blurred while he moves (_mind_smear) (once: D22First "bullets"). Numbers and words: [d22_dodge].

const HALF := 0.24      # half as wide as he is
const TALL := 1.82
const SHOULDER := 0.29  # so far beside his middle goes a bullet at his body: through the shoulder he turns away

var walk: D22Walk
var watch: D22Watch
var limps := 0.0          # 0 .. 1
var counts := {"past": 0, "step": 0, "run": 0, "head": 0, "hit": 0}   # for tests
var fixed := 0.0          # tests: every bullet at this height
var fixed_off := INF      # tests: so far beside him
var last := {}
var _left := Vector3.ZERO # metres he still goes aside
var _speed := 0.0
var _t := 0.0
var _by_hand := 0.0       # so long the health bar stays
var _hint := false
var _bend: Bend
var turned := 1.0         # 1: his left side goes back, -1: his right
var _slow := 0.0          # real seconds the world is still slowed
var _face := 0.0          # the head stays forward while the body is turned
var _warm := 6
var _smear: MeshInstance3D
var _smear_t := 9.0
var _away := Vector3.ZERO
var in_head := false      # the last bullet


static func more() -> bool:
	return Config.has_value("d41_dodge", "enabled") and bool(Config.value("d41_dodge", "enabled"))


static func _f(key: String) -> float:
	if Config.has_value("d41_dodge", key) and key != "enabled" and more():      # Draft 41: bigger
		return float(Config.value("d41_dodge", key))
	return float(Config.value("d22_dodge", key))


static func _s(key: String) -> String:
	return str(Config.value("d22_dodge", key))


static func allowed() -> bool:
	return Config.has_value("d22_dodge", "enabled") and bool(Config.value("d22_dodge", "enabled"))


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	walk.dodge = self
	_bend = Bend.new()
	_bend.name = "Dodge"
	_bend.of = self
	_bend.active = false
	walk.rig.skeleton.add_child(_bend)
	D22Legs.of(walk)
	walk.rig.skeleton.move_child(_bend, walk.rig.skeleton.get_node("Legs").get_index() + 1)


# --- a shot at him ---------------------------------------------------------------------------------------------------

## A shot of `g` from `from` (his barrel: muzzle.call()). `chance`: how many of them go through him; the line is
## scattered so wide that it is just that share. `low`: he sits behind something. `wall`: gun flash and sound as before.
func shot(g: Node3D, from: Vector3, muzzle: Callable, chance: float, much: float, low: bool, sound: Callable) -> void:
	var high := randf()
	var h := (0.62 if low else 1.62 if high < _f("at_head") else 1.2 if high < 0.8 else 0.7) + randf_range(-0.06, 0.06)
	if _stuck():   # he can only bend: it comes at his head
		h = 0.98 if low else 1.62
	var speed := D22Trail._f("speed") if D22Trail.allowed() else 95.0
	var flight := from.distance_to(walk.at) / speed
	var lead := maxf(_f("lead") - flight, 0.0)       # he needs that long to get out of it
	var off := randf_range(-1.0, 1.0) * HALF / maxf(chance, 0.03)
	if fixed > 0.0:
		h = fixed
	if fixed_off != INF:
		off = fixed_off
	if chance <= 0.0:
		off = (HALF + 0.12 + randf() * 0.7) * (1.0 if randf() < 0.5 else -1.0)
	var aim := _will_be(lead + flight) + Vector3.UP * h
	var side := aim - from
	side.y = 0.0
	side = side.normalized().cross(Vector3.UP)
	aim += side * off
	var d := from.direction_to(aim)
	var wall := watch.ray(from, aim)
	var free := wall.is_empty() or (wall["position"] as Vector3).distance_to(aim) < 0.3
	if not free or absf(off) > HALF:
		sound.call()
		counts["past"] += 1
		_fly(muzzle.call(), from, d)
		if randf() < 0.5:
			AudioCues.play("dodge_wind", 1.7)
		return
	var stage := _stage(walk.health - much)
	if stage != "":
		await _hits(g, from, muzzle, stage, sound)
		return
	if h <= 1.42 and not _stuck():   # at the shoulder: turning from the waist takes it out of the line, the legs go on
		h = randf_range(1.16, 1.34)
		aim = _will_be(lead + flight) + Vector3.UP * h + side * _beside(side) * (1.0 if off >= 0.0 else -1.0)
		d = from.direction_to(aim)
	# It would hit. The gun goes off, and he is out of the line when the bullet comes.
	var early := maxf(flight - _f("lead"), 0.0)      # (from far away the bullet is on its way for longer)
	if early > 0.0:
		sound.call()
		_fly(muzzle.call(), from, d)
		await get_tree().create_timer(early, false).timeout
		if _off(from, d, minf(flight, _f("lead"))).length() > HALF + 0.05:  # he has gone elsewhere by himself
			return
	_dodge(from, d, h, lead + flight - early)
	if lead > 0.0:
		await get_tree().create_timer(lead, false).timeout
	if not _still(g) or not sound.is_valid() or not muzzle.is_valid():  # (the fight is over: nobody shoots any more)
		return
	if early <= 0.0:
		var now := _off(from, d, flight)   # (he has become faster or slower since: it still just misses him)
		var least := _beside(side) + walk.body.velocity.length() * 0.02
		if _t > 0.0 and now.length() < least:
			var past := now.normalized() if now.length() > 0.02 else _away
			d = (d * from.distance_to(walk.at) - past * (least - now.length())).normalized()
		sound.call()
		_fly(muzzle.call(), from, d)
	_costs(much)


## How far beside his middle: more when he stands sideways to it (then the turn brings a shoulder forward).
func _beside(side: Vector3) -> float:
	return SHOULDER + 0.08 * absf(side.dot(walk.facing))


func _still(g: Node3D) -> bool:
	return is_instance_valid(g) and (not g is D22Sentry or (g as D22Sentry).alive() and not (g as D22Sentry).held) and not watch.sniper._down


## Where he will be in so many seconds.
func _will_be(s: float) -> Vector3:
	var v := walk.body.velocity * Vector3(1, 0, 1) if not walk.busy and not walk.cover.on else Vector3.ZERO
	return walk.at + v * minf(s, 0.35)


## From the line to him, sideways.
func _off(from: Vector3, d: Vector3, s: float) -> Vector3:
	var flat := (d * Vector3(1, 0, 1)).normalized()
	var to := (_will_be(s) - from) * Vector3(1, 0, 1)
	return to - flat * to.dot(flat)


## The bullet on its whole way, past him into the wall behind.
func _fly(out: Vector3, from: Vector3, d: Vector3) -> void:
	var e := watch.ray(from, from + d * 60.0)
	var end: Vector3 = e["position"] if not e.is_empty() else from + d * 60.0
	last = {"from": from, "d": d, "at": Time.get_ticks_msec()}
	walk.gun.trace(out, end, Color(1.0, 0.8, 0.45, 0.8), 1.0)
	if not e.is_empty():
		walk.gun.at_wall(end, e["normal"])


## What it costs him: nobody sees it, but it counts.
func _costs(much: float) -> void:
	watch.sniper._since_hit = 0.0
	walk.health = maxf(walk.health - much, 0.0)


# --- out of the line -----------------------------------------------------------------------------------------------------

func _dodge(from: Vector3, d: Vector3, h: float, inside: float) -> void:
	var off := _off(from, d, inside)
	var flat := (d * Vector3(1, 0, 1)).normalized()
	var away := off.normalized() if off.length() > 0.02 else flat.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var head := h > 1.42
	var free := not _stuck()
	AudioCues.play("dodge_wind", 1.25)
	_away = away
	_smear_t = 0.0
	if head or not free:
		counts["head"] += 1
		_bend.start(away, HALF + _f("clear_head") - off.length(), h, inside)
		_slower()
		_say_what("head", h, off.length())
		return
	var kind := "run" if walk.running else "step"
	counts[kind] += 1
	var need := SHOULDER - off.length()   # (from far away: he has changed his pace since the shot)
	_left = away * need if need > 0.05 and walk._room(walk.at, away, need) > need - 0.05 and walk._floor(walk.at + away * need, 0.5, 0.6) > -INF else Vector3.ZERO
	_speed = need / clampf(inside * 0.85, 0.1, 0.22)
	_t = 0.44
	if more():      # (Draft 41: a real quick step aside, as far as there is room)
		var far := minf(maxf(need, 0.0) + _f("step"), walk._room(walk.at, away, _f("step") + 0.4) - 0.1)
		if far > 0.15 and walk._floor(walk.at + away * far, 0.5, 0.6) > -INF:
			_left = away * far
			_speed = maxf(far / 0.2, _speed)
			_t = 0.52
	# The side the bullet comes along turns towards the camera.
	var round_ := Vector3.UP.cross(-away).dot(walk.cam.position - walk.at)
	turned = 1.0 if round_ >= 0.0 else -1.0
	_say_what(kind, h, off.length())


## He cannot step aside now.
func _stuck() -> bool:
	return walk.busy or walk.cover.on or not walk.body.is_on_floor() or _t > 0.12 or walk.gun.shield != null and walk.gun.shield.guard != null


## The head goes aside: the world slows down for a moment ([d22_dodge] slow = 1: never).
func _slower() -> void:
	if _f("slow") >= 1.0 or Engine.time_scale < 0.95:
		return
	D17GameSpeed.slow("d22_dodge", _f("slow"))
	_slow = _f("slow_seconds")


func _mind_slow(delta: float) -> void:
	if _slow <= 0.0:
		return
	_slow -= delta / maxf(Engine.time_scale, 0.05)
	if _slow <= 0.0:
		D17GameSpeed.clear("d22_dodge")


func _exit_tree() -> void:
	D17GameSpeed.clear("d22_dodge")


# --- he is smeared while he moves aside (shaders/d22_smear.gdshader) ------------------------------------------------------------

func _mind_smear(delta: float) -> void:
	_smear_t += delta
	var k := smoothstep(0.0, 0.07, _smear_t) * (1.0 - smoothstep(0.2, 0.42, _smear_t)) if _f("blur") > 0.0 else 0.0
	if _warm > 0 and _f("blur") > 0.0:   # (once unseen at the start: else the first dodge stutters)
		_warm -= 1
		k = 0.002
	if k <= 0.0:
		if _smear:
			_smear.visible = false
		return
	if _smear == null:
		_smear = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.6, 3.4)
		_smear.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d22_smear.gdshader")
		m.render_priority = 30
		_smear.material_override = m
		_smear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		watch.add_child(_smear)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var mid := walk.rig.global_position + Vector3.UP * 0.95
	var to := cam.global_basis.inverse() * (mid - cam.global_position)
	if to.z > -0.8:
		_smear.visible = false
		return
	_smear.visible = true
	_smear.global_transform = Transform3D(cam.global_basis.orthonormalized(), mid)
	var size := get_viewport().get_visible_rect().size
	var by := (cam.unproject_position(mid + watch.global_basis * _away * _f("blur")) - cam.unproject_position(mid)) / size
	if by.length() < 0.008:
		by = Vector2(0.008, 0.0)
	var m: ShaderMaterial = _smear.material_override
	m.set_shader_parameter("way", by * k)
	m.set_shader_parameter("far", -to.z)
	m.set_shader_parameter("strength", k)


func _say_what(kind: String, h: float, off: float) -> void:
	print("[D22Dodge] %s: bullet at %.2f m, %.2f m beside his middle, health %.2f (d22_dodge.gd _dodge; [d22_dodge])" % [kind, h, off, walk.health])


## D22Walk._step_walk: so fast he goes aside now.
func push(delta: float) -> Vector3:
	if _left == Vector3.ZERO:
		return Vector3.ZERO
	var go := minf(_speed * delta, _left.length())
	var v := _left.normalized() * go / maxf(delta, 0.0001)
	_left = _left.normalized() * (_left.length() - go) if _left.length() - go > 0.005 else Vector3.ZERO
	return v


# --- under 15 -------------------------------------------------------------------------------------------------------------

## What this hit does to him ("" = he still gets out of the way).
func _stage(after: float) -> String:
	if after >= _f("visible"):
		return ""
	var now := walk.health
	return "arm" if now >= _f("visible") else "leg" if now >= _f("leg") else "chest" if now >= _f("chest") else "head"


func _hits(g: Node3D, from: Vector3, muzzle: Callable, stage: String, sound: Callable) -> void:
	var left := (walk.rig.global_basis.x * -1.0).dot((from - walk.at)) > 0.0   # the side the bullet comes from
	var area: String = {"arm": "l_arm" if left else "r_arm", "leg": "l_leg" if left else "r_leg"}.get(stage, stage)
	var spot := _spot(area)
	sound.call()
	var out: Vector3 = muzzle.call()
	var wall := watch.ray(from, spot)
	if not wall.is_empty() and (wall["position"] as Vector3).distance_to(spot) > 0.3:
		_fly(out, from, from.direction_to(spot))
		return
	var last := walk.gun.bullet if stage == "head" else null
	if last and last.may(out, spot):     # Draft 28: the one that kills him: the picture flies with it
		walk.busy = true                 # (he stands where it will hit him)
		await last.fly(out, spot, walk.rig)
		walk.busy = false
	else:
		walk.gun.trace(out, spot, Color(1.0, 0.8, 0.45, 0.8), 1.0)
		await get_tree().create_timer(minf(from.distance_to(spot) / 95.0, 0.4), false).timeout
	if not _still(g):
		if last:
			last.stop()
		return
	counts["hit"] += 1
	var way := from.direction_to(spot)
	spot = _spot(area)
	walk.health = minf(walk.health, {"arm": _f("visible") - 0.01, "leg": _f("leg") - 0.01, "chest": _f("chest") - 0.01, "head": 0.0}[stage])
	print("[D22Dodge] hit in the %s, health %.2f (d22_dodge.gd _hits; [d22_dodge] visible, leg, chest)" % [area, walk.health])
	D22Wounds.hit(walk.rig, area, watch.to_global(spot), way)
	D22Flinch.of(walk.rig).hit(area, way, _f("shove"))
	walk.gun._blood(spot)
	AudioCues.play("hit_cloth", 0.7)
	if stage == "leg":
		_bend.leg = "Left" if left else "Right"
		D22Legs.of(walk).take(3.0)
	if stage == "head":
		in_head = true
		D22Wounds.pool_under(walk.rig, watch, 1.4)
	watch.sniper.hurt(0.0, "shot_text")


func _spot(area: String) -> Vector3:
	if area == "head":
		return watch.to_local(D28Head.mid(walk.rig))
	return watch.to_local(D22Flinch.spot(walk.rig, area))


## Struck by hand: now one sees the bar.
func struck() -> void:
	_by_hand = _f("bar_seconds")


func shows_bar() -> bool:
	return _by_hand > 0.0


func _process(delta: float) -> void:
	_by_hand = maxf(_by_hand - delta, 0.0)
	_mind_slow(delta)
	_mind_smear(delta)
	_face = move_toward(_face, 1.0 if _t > 0.17 else 0.0, delta * 7.0)
	if _face > 0.0:
		_bend.active = true
	if _t > 0.0:
		_t -= delta
		if _t <= 0.0 or walk.busy:
			_t = 0.0
			_left = Vector3.ZERO
	limps = move_toward(limps, 1.0 if walk.health < _f("leg") and not watch.sniper._down else 0.0, delta * 3.0)
	if limps > 0.0:
		_bend.active = true
	if walk.health > _f("clean") and D22Wounds.of(walk.rig) and not (D22Wounds.of(walk.rig) as D22Wounds).wounds.is_empty():
		D22Wounds.clear(walk.rig)


# --- after his first death ----------------------------------------------------------------------------------------------------

## D22Sniper._fall, when he is back: what happened to him, once.
func explain() -> void:
	in_head = false
	limps = 0.0
	var pool: Variant = walk.rig.get_meta("pool") if walk.rig.has_meta("pool") else null
	if is_instance_valid(pool):
		(pool as Node).queue_free()
	walk.rig.remove_meta("pool")
	D22Wounds.clear(walk.rig)
	if _hint or not bool(Config.value("d22_dodge", "hint")) or D22First.knows("bullets"):
		return
	_hint = true
	D22First.learn("bullets")
	var v := Control.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	walk.ui.add_child(v)
	for k in 2:
		var l := Label.new()
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
		l.offset_top = 150 + k * 96
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.text = _s("hint_big" if k == 0 else "hint_small")
		l.add_theme_font_size_override("font_size", 70 if k == 0 else 34)
		l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3) if k == 0 else Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 14)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	v.modulate.a = 0.0
	var tw := v.create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 0.4)
	tw.tween_interval(_f("hint_seconds"))
	tw.tween_property(v, "modulate:a", 0.0, 0.6)
	tw.tween_callback(v.queue_free)


# --- head and body bend out of the line; the limp ----------------------------------------------------------------------------

class Bend extends SkeletonModifier3D:
	var of: D22Dodge
	var leg := "Right"      # the one that was hit
	var _way := Vector3.ZERO
	var _need := 0.0
	var _duck := 0.0
	var _t := 9.0
	var _up := 0.12

	## `need`: metres the part at height `h` has to go that way, in so many seconds.
	func start(way: Vector3, need: float, h: float, inside: float) -> void:
		var w := get_skeleton().global_basis.orthonormalized().inverse() * way
		w.y = 0.0
		_way = w.normalized()
		_need = clampf(need, 0.1, D22Dodge._f("bend") if D22Dodge.more() else 0.46)
		_duck = 0.1 if h > 1.55 else 0.04
		_up = clampf(inside * 0.9, 0.08, 0.16)
		_t = 0.0
		active = true

	func _process(delta: float) -> void:
		_t += delta
		if _t > 0.75 and of.limps <= 0.0 and of._face <= 0.0:
			active = false

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		var legs := of.walk.rig.skeleton.get_node("Legs") as D22Legs
		var k := smoothstep(0.0, _up, _t) * (1.0 - smoothstep(_up + 0.14, 0.7, _t))
		var limp := of.limps
		if of._face > 0.001:
			var round_ := D22Dodge._f("waist") * of.turned * smoothstep(0.0, 1.0, of._face)  # from the waist up, the head stays
			# The legs go on as they were (standing, walking, running) and only turn a little with him.
			_turn(sk, "Hips", Vector3.UP, D22Dodge._f("hips") * (0.4 if of.walk._speed > 0.3 else 1.0) * of.turned * smoothstep(0.0, 1.0, of._face))
			_turn(sk, "Spine", Vector3.UP, round_ * 0.4)
			_turn(sk, "Spine1", Vector3.UP, round_ * 0.6)
			_turn(sk, "Neck", Vector3.UP, -round_ * 0.95)
			var from := sk.global_basis.orthonormalized().inverse() * (of.watch.global_basis * of._away)  # and leans away from the bullet a little
			var over_ := Vector3.UP.cross(Vector3(from.x, 0, from.z))
			if over_.length() > 0.1:
				var lean := D22Dodge._f("tilt") * smoothstep(0.0, 1.0, of._face)
				_turn(sk, "Spine", over_, lean * 0.6)
				_turn(sk, "Spine1", over_, lean * 0.4)
				_turn(sk, "Neck", over_, -lean * 0.5)
		if k <= 0.001 and limp <= 0.001:
			return
		var feet := [sk.get_bone_global_pose(sk.find_bone(D4Rig.B + "LeftFoot")), sk.get_bone_global_pose(sk.find_bone(D4Rig.B + "RightFoot"))]
		var by := Vector3.ZERO
		if k > 0.0:
			by = _way * _need * 0.12 * k + Vector3.DOWN * _duck * k
		if limp > 0.0:
			var bad := 0 if leg == "Left" else 1
			var s := 1.0 if bad == 0 else -1.0
			# While he stands on the bad leg he sinks onto it and is quickly off it again.
			var on := smoothstep(-0.03, 0.07, (feet[1 - bad] as Transform3D).origin.y - (feet[bad] as Transform3D).origin.y) if of.walk._speed > 0.2 else 0.35
			by += Vector3(s * 0.035, -0.075, 0.0) * on * limp
			_turn(sk, "Spine", Vector3.RIGHT, 9.0 * limp + 5.0 * on * limp)
			_turn(sk, "Spine1", Vector3.BACK, -s * 9.0 * on * limp)
			_turn(sk, "Neck", Vector3.RIGHT, -8.0 * limp)
		var hips := sk.find_bone(D4Rig.B + "Hips")
		var p := sk.get_bone_global_pose(hips)
		p.origin += by
		sk.set_bone_global_pose(hips, p)
		for i in 2:
			D22Legs.leg(sk, ["Left", "Right"][i], feet[i])
		if k > 0.0:
			var over := Vector3.UP.cross(_way)
			var deg := rad_to_deg(asin(clampf(_need * 0.95 / 0.62, 0.0, 0.7)))
			_turn(sk, "Spine", over, deg * 0.42 * k)
			_turn(sk, "Spine1", over, deg * 0.42 * k)
			_turn(sk, "Neck", over, deg * 0.12 * k)

	func _turn(sk: Skeleton3D, bone: String, about: Vector3, deg: float) -> void:
		var i := sk.find_bone(D4Rig.B + bone)
		var p := sk.get_bone_global_pose(i)
		p.basis = Basis(about.normalized(), deg_to_rad(deg)) * p.basis
		sk.set_bone_global_pose(i, p)

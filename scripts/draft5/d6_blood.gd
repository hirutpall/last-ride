class_name D6Blood
extends Node
## Draft 6 designer change: a little blood on every hit, and stains left on
## the models.
##
## Every blow that lands goes through D4Fight.body_hit (emitted by
## D4Driver.take_strike for drivers and hostile NPCs, D4Player.take_hit for
## Player 1, D5Ally.take_hit for allies). For each one:
##  - a tiny spray of red drops flies out of the struck body part, away from
##    the attacker: drops_min..drops_max drops by the blow's power (0..1);
##  - a stain sticks on that body part, on the side facing the attacker
##    (stain_min..stain_max in size by the power; a heavy blow leaves two).
##    It stays (it moves with the body) for the rest of the fight; each
##    character keeps at most max_stains, the oldest going first.
## Power: a heavy strike 1.0, a kick kick_power, a counter-strike or finisher
## blow strong_power, other strikes normal_power; on Player 1 his damage
## over full_damage. Where: punches the head, body moves / kicks the chest,
## Player 1 the head head_share of the time, else the chest.
## Off with [d6_execute] gore = false. Numbers: [d6_blood]. The execution
## and the power-up kicks keep their own (bigger) blood.

var fight: D4Fight
## For tests: sprays and stains made.
var sprays := 0
var stains := 0
## Each character's stains, oldest first.
var _stains := {}
var _drop_mat: StandardMaterial3D
var _stain_mat: StandardMaterial3D
var _drop_mesh: BoxMesh


func watch(f: D4Fight) -> void:
	fight = f
	f.body_hit.connect(_on_hit)
	_drop_mat = StandardMaterial3D.new()
	_drop_mat.albedo_color = Config.value("d6_execute", "blood_color")
	_drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stain_mat = StandardMaterial3D.new()
	_stain_mat.albedo_color = Config.value("d6_blood", "stain_color")
	_drop_mesh = BoxMesh.new()
	_drop_mesh.size = Vector3.ONE * _f("drop_size")
	_drop_mesh.material = _drop_mat


func _f(key: String) -> float:
	return float(Config.value("d6_blood", key))


## How hard a blow was, 0..1.
func power_of(who: Node3D, move: String, heavy: bool, damage: float) -> float:
	if who is D4Player:
		return clampf(damage / _f("full_damage"), _f("min_power"), 1.0)
	if heavy:
		return 1.0
	if move in (Config.value("d4_audio", "kick_moves") as Array):
		return _f("kick_power")
	if move == "counter_strike" or move == "finisher":
		return _f("strong_power")
	return _f("normal_power")


## The body part the blow lands on (a joint name of D4Rig).
func part_of(who: Node3D, move: String) -> String:
	if who is D4Player:
		return "head" if randf() < _f("head_share") else "chest"
	if move in (Config.value("d4_audio", "kick_moves") as Array) or move in (Config.value("d4_freeflow", "body_moves") as Array):
		return "chest"
	return "head"


func _on_hit(who: Node3D, from: Node3D, move: String, heavy: bool, damage: float) -> void:
	if is_instance_valid(who) and who.get("parrying"):
		return  # Draft 20: he met the stick with his weapon (D20Enemy)
	if not GoreSettings.blood_on() or not is_instance_valid(who):
		return
	var rig = who.get("rig")
	if rig == null:
		return
	var joint: Node3D = rig.joints.get(part_of(who, move))
	if joint == null:
		return
	var power := power_of(who, move, heavy, damage)
	var away := who.global_position - (from.global_position if is_instance_valid(from) else who.global_position - who.global_transform.basis.z)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	_spray(joint.global_position, away, power)
	if _is_driver(who):
		return  # designer change: a driver's stains come with his knockouts (_process)
	for i in (2 if power >= 0.99 else 1):
		_stain(who, joint, -away, power)


## A tiny burst of drops out of `at`, away from the attacker.
func _spray(at: Vector3, away: Vector3, power: float) -> void:
	var burst := CPUParticles3D.new()
	burst.mesh = _drop_mesh
	burst.amount = maxi(int(round(lerpf(_f("drops_min"), _f("drops_max"), power))), 1)
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.lifetime = 0.6
	burst.direction = (away + Vector3.UP * 0.6).normalized()
	burst.spread = 35.0
	burst.initial_velocity_min = 1.0
	burst.initial_velocity_max = lerpf(1.6, 2.8, power)
	burst.gravity = Vector3(0, -9.8, 0)
	burst.scale_amount_min = 0.6
	burst.scale_amount_max = 1.2
	add_child(burst)
	burst.global_position = at
	burst.emitting = true
	get_tree().create_timer(1.2).timeout.connect(burst.queue_free)
	sprays += 1


## A stain on the body piece at `joint`, on its face towards `toward`.
func _stain(who: Node3D, joint: Node3D, toward: Vector3, power: float) -> void:
	var real := D19Clothes.of(who.rig) as D27Cast  # Draft 27: a real body: soaked into his cloth and skin
	if real:
		real.bleed(power)
		stains += 1
		return
	var skin := D28Head.real(who.rig)   # Draft 28: Player 1 and his friends too (the boxes under them are not seen, the stains on those were)
	if skin:
		_soak(who, skin, power)
		return
	var piece := _biggest_piece(joint)
	if piece == null:
		return
	var box := piece.mesh.get_aabb()
	var local := (piece.global_transform.basis.inverse() * toward)
	local = local.normalized() if local.length() > 0.001 else Vector3.FORWARD
	# the face the attacker sees: the strongest axis of `local`
	var axis := 0
	for k in 3:
		if absf(local[k]) > absf(local[axis]):
			axis = k
	var sgn := signf(local[axis]) if local[axis] != 0.0 else 1.0
	var half := box.size * 0.5
	var at := box.get_center()
	at[axis] += sgn * (half[axis] + 0.002)
	var spread := _f("stain_spread")
	for k in 3:
		if k != axis:
			at[k] += randf_range(-half[k], half[k]) * spread
	var s := lerpf(_f("stain_min"), _f("stain_max"), power) * randf_range(0.7, 1.15)
	var size := Vector3(s, s, s)
	size[axis] = 0.004
	for k in 3:
		if k != axis:
			size[k] = minf(size[k] * randf_range(0.6, 1.2), box.size[k])
	# an irregular splat: splat_pieces small boxes, each turned about the
	# face's normal and nudged off the middle
	var mi := Node3D.new()
	mi.position = at
	var normal := Vector3.ZERO
	normal[axis] = 1.0
	for i in int(_f("splat_pieces")):
		var mesh := BoxMesh.new()
		var piece_size := size * (1.0 if i == 0 else randf_range(0.35, 0.6))
		piece_size[axis] = 0.004
		mesh.size = piece_size
		var bit := MeshInstance3D.new()
		bit.mesh = mesh
		bit.material_override = _stain_mat
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bit.basis = Basis(normal, randf() * TAU)
		if i > 0:
			var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * s * 0.55
			off[axis] = 0.0
			bit.position = off
		mi.add_child(bit)
	piece.add_child(mi)
	var list: Array = _stains.get(who, [])
	list.append(mi)
	while list.size() > int(_f("driver_max_stains" if _is_driver(who) else "max_stains")):
		var old = list.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	_stains[who] = list
	stains += 1


## On a real skin: first his face, then his clothes.
func _soak(who: Node3D, skin: D25Hero, power: float) -> void:
	stains += 1
	var had := float(who.get_meta("d28_blood", 0.0))
	var now := minf(had + power * float(Config.value("d28_head", "blood_step")), 1.0)
	var list: Array = (_stains.get(who, []) as Array).filter(func(e: Variant) -> bool: return is_instance_valid(e))
	if list.is_empty():
		had = 0.0
		now = power * float(Config.value("d28_head", "blood_step"))
	who.set_meta("d28_blood", now)
	var red: Color = _stain_mat.albedo_color
	var i := 0 if who is D4Player else 1
	if list.is_empty():
		list.append(skin.mark("blood", i, red))
	elif list.size() == 1 and now > 0.45:
		list.append(skin.stain("blood", i, red))
	_stains[who] = list


## The joint's main body piece (its biggest mesh).
func _biggest_piece(joint: Node3D) -> MeshInstance3D:
	var best: MeshInstance3D = null
	var best_v := 0.0
	for c in joint.get_children():
		if c is MeshInstance3D and c.mesh:
			var v: float = c.mesh.get_aabb().get_volume()
			if v > best_v:
				best_v = v
				best = c
	return best


func _is_stain(m: Node) -> bool:
	return m.get_child_count() > 0 and m.get_child(0) is MeshInstance3D \
			and (m.get_child(0) as MeshInstance3D).material_override == _stain_mat


## For tests: the stains on `who` now.
func stains_on(who: Node3D) -> int:
	return (_stains.get(who, []) as Array).filter(func(x) -> bool: return is_instance_valid(x)).size()


# --- Designer change: a driver's stains follow his knockouts -----------------
# A driver (not an NPC) gets no stain per blow (the spray stays). Each time
# his knockout level goes up (D4Driver.knockdowns, however it happened: the
# brawl, a counter, the leg strike), stains are added all over him: the
# first knockout a few small ones (level_stains_first, level_power_first),
# up to the last before the finisher (level_stains_last, full size), when he
# looks bloody. They spread over level_parts, on any side but mostly the
# front. Hostile NPCs, allies and Player 1 keep a stain per blow.

## His knockout level when last seen.
var _levels := {}


func _is_driver(who: Node3D) -> bool:
	return who is D4Driver and not (who as D4Driver).is_npc


func _process(_delta: float) -> void:
	if fight == null or not GoreSettings.blood_on():
		return
	for d in fight.drivers:
		if not is_instance_valid(d) or not _is_driver(d):
			continue
		var k: int = d.knockdowns
		var was: int = _levels.get(d, 0)
		if k > was:
			_levels[d] = k
			for level in range(was + 1, k + 1):
				bloody(d, level)


## The stains for knockout `level` of driver `d`.
func bloody(d: D4Driver, level: int) -> void:
	var last := maxi(d._needed.size(), 1)
	var t := clampf(float(level - 1) / maxf(last - 1, 1.0), 0.0, 1.0)
	var count := int(round(lerpf(_f("level_stains_first"), _f("level_stains_last"), t)))
	var power := lerpf(_f("level_power_first"), 1.0, t)
	var parts: Array = Config.value("d6_blood", "level_parts")
	var picks: Array = []
	if level >= last:
		# designer change: the last knockout before the finisher: a lot more,
		# all over him (hands, arms, legs, face, torso): every part at least
		# once, then last_level_stains more at random over all of them
		parts = Config.value("d6_blood", "last_level_parts")
		picks = parts.duplicate()
		count = int(_f("last_level_stains"))
		power = 1.0
	var front := -d.global_transform.basis.z  # his front (he faces -Z)
	front.y = 0.0
	front = front.normalized() if front.length() > 0.01 else Vector3.FORWARD
	for part in picks:
		var j: Node3D = d.rig.joints.get(String(part))
		if j:
			_stain(d, j, front.rotated(Vector3.UP, randf_range(-2.2, 2.2)), power)
	for i in count:
		var joint: Node3D = d.rig.joints.get(String(parts[randi() % parts.size()]))
		if joint == null:
			continue
		var toward := front.rotated(Vector3.UP, randf_range(-2.2, 2.2))  # any side, mostly the front
		_stain(d, joint, toward, power)
	level_stains += 1


## For tests: knockout stain rounds made.
var level_stains := 0

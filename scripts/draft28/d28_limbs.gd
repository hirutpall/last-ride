class_name D28Limbs
extends SkeletonModifier3D
## Draft 28: Player 1 feels the place he walks in ([d28_touch], [d28_feet] in data/draft4.cfg), on top of any clip, no new moves:
##   one hand   goes to a wall or a box beside him and slides along it, the fingers lead the way he walks
##   both hands brace on a wall he walks or runs straight into; the chest leans in, the jacket bunches (D28Jacket.brace)
##   the feet   stand on the steps and on uneven ground, the hips go down with the lower one
##   a hand     on top of what he vaults over (`pivot`)
## Never in a fight, on a ladder, in a jump ...: only while `calm` says so and a clip of CLIPS plays; a hand that holds something
## stays out of it.
##   D28Limbs.of(rig, body, mask, calm, wish)     D22Walk.begin (palace, island), Player._ready (the ride)
##   signals for sounds: hand_slide_started(side), hand_slide_stopped(side), wall_brace_impact(intensity); side 0 left, 1 right
## Probes (RayCast3D) ask only when they are needed, every third frame while no hand is up; masks: D28Solid.TOUCH, D28Solid.STAND.

signal hand_slide_started(side: int)
signal hand_slide_stopped(side: int)
signal wall_brace_impact(intensity: float)

const B := D4Rig.B
const SIDES := ["Left", "Right"]
const CLIPS := ["idle", "walk", "run", "hg/run", "d35/jog", "pk/sprint", "pal/creep", "pal/low", "d18_stand"]
const PALM := 0.028     # metres from the wall to the middle of the hand
const GRIP := 0.075     # from the wrist to the middle of the palm

var rig: D4Rig
var body: CharacterBody3D
var calm := Callable()      # -> bool: he only walks or stands
var wish := Callable()      # -> Vector3: where he wants to go, m/s
var hand := [0.0, 0.0]      # how far each hand is on its place (0..1)
var brace := 0.0            # both on a wall before him
var pressed := 0.0          # Draft 28: he slammed into cover (D22Cover._thud): the jacket is pushed together for a moment
var feet := 0.0
var drop := 0.0             # metres the hips went down
var foot := [0.0, 0.0]      # metres each foot was moved up (+) or down (-)
var mode := ""              # tests: "", "left", "right", "brace"

var sound: AudioStreamPlayer3D   # one quiet player for cloth and hands (another stream: set it here)

var _tick := 0
var _touches := on()
var _stands := on("d28_feet")
var _probe := []            # RayCast3D left, right, front
var _down: RayCast3D
var _rays := []
var _mark := []             # Marker3D: LeftHandTarget, RightHandTarget
var _normal := [Vector3.ZERO, Vector3.ZERO]
var _finger := [Vector3.UP, Vector3.UP]
var _sliding := [false, false]
var _let_go := [0.0, 0.0]   # seconds a hand stays down after a corner
var _braced := false
var _tilt := [Vector3.UP, Vector3.UP]
var _pivot := Vector3.INF
var _pivot_side := 0
var _pivot_t := 0.0
var _brush := 0.0
var _early := 0.0           # reach_out: how far, this frame
var _early_p := Vector3.ZERO
var _early_top := false
var _flat := false
var _b := {}


static var _n := {}

static func _t(key: String) -> float:
	if not _n.has(key):      # (read once: this is asked many times a frame)
		_n[key] = float(Config.value("d28_touch", key))
	return _n[key]


static func on(section := "d28_touch") -> bool:
	return Config.has_value(section, "enabled") and bool(Config.value(section, "enabled"))


static func of(r: D4Rig, b: CharacterBody3D, touch: int, stand: int, is_calm: Callable, wants: Callable) -> D28Limbs:
	if not on() and not on("d28_feet"):
		return null
	var m := D28Limbs.new()
	m.name = "Limbs"
	m.rig = r
	m.body = b
	m.calm = is_calm
	m.wish = wants
	r.skeleton.add_child(m)
	for n: String in ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "Hips", "Spine1", "Spine2", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
		m._b[n] = r.skeleton.find_bone(B + n)
	for n: String in ["LeftProbe", "RightProbe", "FrontProbe"]:
		var c := RayCast3D.new()
		c.name = n
		c.collision_mask = touch
		c.enabled = false       # (asked by hand, only when needed)
		c.top_level = true
		c.add_exception(b)
		m.add_child(c)
		m._probe.append(c)
	for n: String in ["LeftFootRay", "RightFootRay", "TopRay"]:
		var c := RayCast3D.new()
		c.name = n
		c.collision_mask = touch if n == "TopRay" else stand
		c.enabled = false
		c.top_level = true
		c.add_exception(b)
		m.add_child(c)
		if n == "TopRay":
			m._down = c
		else:
			m._rays.append(c)
	for n: String in ["LeftHandTarget", "RightHandTarget"]:
		var k := Marker3D.new()
		k.name = n
		k.top_level = true
		m.add_child(k)
		m._mark.append(k)
	return m


## He goes over something: a hand on its top at `p` for `seconds`.
func pivot(p: Vector3, seconds: float) -> void:
	if not on():
		return
	var s := get_skeleton().global_transform
	_pivot = p
	_pivot_side = 0 if (p - s.origin).dot(s.basis.x) > 0.0 else 1
	_pivot_t = seconds
	(_mark[_pivot_side] as Marker3D).global_position = p + Vector3.UP * PALM
	_normal[_pivot_side] = Vector3.UP
	_finger[_pivot_side] = s.basis.z.normalized()


## Before he is there: the nearer hand goes towards `p` (asked anew every frame).
func reach_out(p: Vector3, on_top: bool, much: float) -> void:
	_early = much
	_early_p = p
	_early_top = on_top


func _is_calm() -> bool:
	return rig.is_visible_in_tree() and calm.call() and (rig.current() in CLIPS) and not (rig.ragdoll and rig.ragdoll.state != "")


# --- where the hands and feet belong ------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not is_instance_valid(body) or not body.is_inside_tree() or not rig.is_inside_tree():
		return
	var ok := _is_calm()
	var sk := get_skeleton()
	var clothes := D19Clothes.of(rig)       # (new clothes come behind it: it has the last word on arms and legs)
	if clothes and clothes.get_index() > get_index():
		sk.move_child(self, -1)
	var turn := sk.global_basis.orthonormalized()
	var go: Vector3 = wish.call() if ok else Vector3.ZERO
	go.y = 0.0
	var speed := go.length()
	if _touches:
		_hands(delta, ok and body.is_on_floor(), sk, turn, go, speed)
	if _stands:
		_feet(delta, ok and body.is_on_floor() and speed < _ft("below"), sk)


static func _ft(key: String) -> float:
	var k := "feet " + key
	if not _n.has(k):
		_n[k] = float(Config.value("d28_feet", key))
	return _n[k]


func _cast(i: int, from: Vector3, way: Vector3) -> bool:
	var c: RayCast3D = _probe[i]
	c.global_position = from
	c.target_position = way
	c.force_raycast_update()
	return c.is_colliding() and c.get_collision_normal().length() > 0.5


## Is there still wall at `p`? Its exact place, or INF.
func _there(p: Vector3, n: Vector3) -> Vector3:
	_down.global_position = p + n * 0.2
	_down.target_position = -n * 0.32
	_down.force_raycast_update()
	return _down.get_collision_point() if _down.is_colliding() and _down.get_collision_normal().dot(n) > 0.7 else Vector3.INF


func _hands(delta: float, ok: bool, sk: Skeleton3D, turn: Basis, go: Vector3, speed: float) -> void:
	var at := body.global_position
	var ahead := turn.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var held := Vector2.ZERO
	var hero := D25Hero.hero(rig)
	if hero:
		held = hero._held()
	var goal := [0.0, 0.0]
	mode = ""
	# Straight at a wall: both hands.
	var front := false
	_tick += 1
	if ok and speed > _t("brace_from") and held == Vector2.ZERO and (_braced or _tick % 3 == 0):
		var from := at + Vector3.UP * 1.25
		if _cast(2, from, ahead * _t("brace_far")):
			var c: RayCast3D = _probe[2]
			var n := c.get_collision_normal()
			var flat := Vector3(n.x, 0, n.z).normalized()
			front = absf(n.y) < 0.35 and go.dot(-n) > _t("brace_from") and ahead.dot(-flat) > cos(deg_to_rad(_t("brace_angle") + (6.0 if _braced else 0.0)))
			if front:
				var p := c.get_collision_point()
				var right := Vector3.UP.cross(flat)     # (to his right, as he looks at the wall)
				var high := (sk.global_transform * sk.get_bone_global_pose(_b["LeftArm"])).origin.y - 0.08
				var both := true
				for i in 2:
					var q := at + right * (0.22 if i == 1 else -0.22)
					q += flat * (p - q).dot(flat)
					q.y = high
					var on_it := _there(q, flat)
					if on_it == Vector3.INF:
						both = false
						break
					_lead(i, on_it, flat, Vector3.UP, delta, 18.0)
				front = both
				if front:
					goal = [1.0, 1.0]
					mode = "brace"
					if not _braced:
						var hard := clampf(speed / 6.0, 0.0, 1.0)
						wall_brace_impact.emit(hard)
						_sound(0.9, lerpf(-16.0, -7.0, hard))
	_braced = front
	# A wall or a box beside him: the nearer side.
	if not front and ok and speed < _t("slide_below"):
		var best := -1
		var least := INF
		var found := [{}, {}]
		for i in 2:
			_let_go[i] = maxf(_let_go[i] - delta, 0.0)
			if held[i] > 0.0 or _let_go[i] > 0.0 or hand[i] == 0.0 and _tick % 3 != 1 + i:
				continue
			found[i] = _beside(i, at, turn, ahead, go, speed)
			if not found[i].is_empty() and float(found[i].far) - (0.12 if _sliding[i] else 0.0) < least:
				least = float(found[i].far) - (0.12 if _sliding[i] else 0.0)
				best = i
		if best >= 0:
			var f: Dictionary = found[best]
			if hand[best] > 0.15 and (_normal[best] as Vector3).dot(f.n) < 0.7:       # a sharp corner: the arm comes down first
				_let_go[best] = 0.35
			else:
				_lead(best, f.p, f.n, f.finger, delta, 18.0)
				goal[best] = 1.0
				mode = SIDES[best].to_lower()
	if _early > 0.0 and mode == "" and _pivot_t <= 0.0:
		var i := 0 if (_early_p - at).dot(turn.x) > 0.0 else 1
		if held[i] > 0.0:
			i = 1 - i
		if held[i] == 0.0:
			var arm := (sk.global_transform * sk.get_bone_global_pose(_b[SIDES[i] + "Arm"])).origin
			var goes := _early_p - arm
			_lead(i, arm + goes.limit_length(_arm(i) * 0.9), Vector3.UP if _early_top else -ahead, ahead if _early_top else Vector3.UP, delta, 14.0)
			goal[i] = _early * 0.85
			mode = "early"
	_early = 0.0
	if _pivot_t > 0.0:      # over a thing: that hand on it, whatever clip plays
		_pivot_t -= delta
		goal = [0.0, 0.0]
		var far := (sk.global_transform * sk.get_bone_global_pose(_b[SIDES[_pivot_side] + "Arm"])).origin.distance_to(_pivot)
		goal[_pivot_side] = clampf((0.85 - far) / 0.15, 0.0, 1.0)
	for i in 2:
		var quick := _t("blend") if ok or _pivot_t > 0.0 else 26.0       # (a fight begins: down at once)
		if _pivot_t > 0.0 and i == _pivot_side:
			quick = 20.0
		hand[i] = lerpf(hand[i], goal[i], 1.0 - exp(-quick * delta))
		if goal[i] == 0.0 and hand[i] < 0.004:
			hand[i] = 0.0
		var slides: bool = goal[i] > 0.0 and mode != "early" and not front and _pivot_t <= 0.0
		if slides != _sliding[i]:
			_sliding[i] = slides
			(hand_slide_started if slides else hand_slide_stopped).emit(i)
			if slides:
				_sound(1.25, -20.0)
	if (_sliding[0] or _sliding[1]) and speed > 0.4:
		_brush -= speed * delta
		if _brush <= 0.0:
			_brush = randf_range(1.3, 2.2)
			_sound(randf_range(1.35, 1.6), -25.0)
	brace = lerpf(brace, 1.0 if front else 0.0, 1.0 - exp(-(_t("blend") if ok else 26.0) * delta))
	if brace < 0.004:
		brace = 0.0
	pressed = move_toward(pressed, 0.0, delta * 2.2)


## {p, n, finger, far}: where hand `i` belongs, or {}.
func _beside(i: int, at: Vector3, turn: Basis, ahead: Vector3, go: Vector3, speed: float) -> Dictionary:
	var out := turn.x * (1.0 if i == 0 else -1.0)       # (the figure looks along +z, his left is +x)
	out.y = 0.0
	var way := out.normalized().rotated(Vector3.UP, deg_to_rad(-15.0 if i == 0 else 15.0))
	var shoulder := (get_skeleton().global_transform * get_skeleton().get_bone_global_pose(_b[SIDES[i] + "Arm"])).origin
	var c: RayCast3D = _probe[i]
	for low in 2:
		var from := Vector3(at.x, shoulder.y - 0.2 if low == 0 else at.y + 0.72, at.z)
		if not _cast(i, from, way * _t("reach")):
			continue
		var n := c.get_collision_normal()
		if absf(n.y) > 0.4:
			continue
		n = Vector3(n.x, 0, n.z).normalized()
		if n.dot(out) > -0.45:      # (that is before him or behind him)
			continue
		var p := c.get_collision_point()
		var along := ahead - n * ahead.dot(n)
		along = along.normalized() if along.length() > 0.1 else n.cross(Vector3.UP)
		var beside := shoulder - n * (shoulder - p).dot(n)
		var far := (shoulder - p).dot(n)
		if low == 1:            # a box, a low wall: the hand lies on its edge
			var lay := func(fore: float) -> void:
				_down.global_position = Vector3(beside.x, at.y + 1.35, beside.z) - n * 0.05 + along * fore
			lay.call(0.05)
			_down.target_position = Vector3.DOWN * 0.75
			_down.force_raycast_update()
			if not _down.is_colliding() or _down.get_collision_normal().y < 0.8:
				continue
			var top := _down.get_collision_point()
			var room := pow(_arm(i) * 0.97, 2.0) - pow(shoulder.y - top.y - GRIP * 0.3, 2.0) - pow(maxf(far + 0.05, 0.0), 2.0)
			if room < 0.0:      # (too low or too far for the arm)
				continue
			lay.call(clampf(sqrt(room), 0.05, 0.22))
			_down.force_raycast_update()
			if _down.is_colliding() and absf(_down.get_collision_point().y - top.y) < 0.03:
				top = _down.get_collision_point()
			return {"p": top, "n": Vector3.UP, "finger": (along - n * 0.25).normalized(), "far": far}
		# Forward and a little down from the shoulder; the nearer the wall, the further forward.
		var reach := _arm(i) * 0.86
		var side := maxf(far - PALM, 0.02)
		if side > reach * 0.93:
			continue
		var fore := clampf(sqrt(maxf(reach * reach - side * side, 0.0)) * 0.75, 0.12, 0.36)
		var hit := _there(beside + along * fore + Vector3.DOWN * 0.13, n)
		if hit == Vector3.INF:      # the wall ends there
			hit = _there(beside + along * 0.08 + Vector3.DOWN * 0.13, n)
			if hit == Vector3.INF:
				continue
		var lead := clampf(speed / 2.0, 0.0, 1.0) * 0.8
		var slide := go - n * go.dot(n)
		slide = slide.normalized() if slide.length() > 0.2 else along
		return {"p": hit, "n": n, "finger": Vector3.UP.lerp(slide, lead).normalized() if lead < 0.99 else slide, "far": far}
	return {}


func _arm(i: int) -> float:
	var sk := get_skeleton()
	var a := sk.get_bone_global_pose(_b[SIDES[i] + "Arm"]).origin
	var e := sk.get_bone_global_pose(_b[SIDES[i] + "ForeArm"]).origin
	return a.distance_to(e) + e.distance_to(sk.get_bone_global_pose(_b[SIDES[i] + "Hand"]).origin)


## The marker of hand `i` glides to the place on the wall.
func _lead(i: int, p: Vector3, n: Vector3, finger: Vector3, delta: float, quick: float) -> void:
	var m: Marker3D = _mark[i]
	var k := 1.0 - exp(-quick * delta)
	var to := p + n * PALM
	if hand[i] < 0.03 or m.global_position.distance_to(to) > 1.2:
		k = 1.0
	m.global_position = m.global_position.lerp(to, k)
	_normal[i] = (_normal[i] as Vector3).lerp(n, k).normalized() if k < 1.0 else n
	var f := (_finger[i] as Vector3).lerp(finger, k * 0.5) if k < 1.0 else finger
	f -= (_normal[i] as Vector3) * f.dot(_normal[i])
	_finger[i] = f.normalized() if f.length() > 0.05 else finger


func _sound(pitch: float, db: float) -> void:
	if not bool(Config.value("d28_touch", "sounds")):
		return
	if sound == null:
		var from: AudioStreamPlayer = AudioCues._players.get("hit_cloth")
		if from == null or from.stream == null:
			return
		sound = AudioStreamPlayer3D.new()
		sound.stream = from.stream
		sound.bus = from.bus
		sound.unit_size = 4.0
		add_child(sound)
	sound.global_position = body.global_position + Vector3.UP * 1.2
	sound.pitch_scale = pitch
	sound.volume_db = db
	sound.play()


# --- feet ---------------------------------------------------------------------------------------------------------------------------

func _feet(delta: float, ok: bool, sk: Skeleton3D) -> void:
	feet = move_toward(feet, 1.0 if ok else 0.0, delta * (6.0 if ok else 9.0))
	if feet <= 0.0:
		foot = [0.0, 0.0]
		drop = 0.0
		return
	if ok and _flat and _tick % 3 != 0 and _tick % 3 != 1:      # (flat ground: look two times out of three)
		return
	var ground := body.global_position.y
	var want := [0.0, 0.0]
	var up := [Vector3.UP, Vector3.UP]
	if ok:
		for i in 2:
			var p := (sk.global_transform * sk.get_bone_global_pose(_b[SIDES[i] + "Foot"])).origin
			var r: RayCast3D = _rays[i]
			var toes := sk.global_basis.z.normalized()
			for ahead: float in [0.11, -0.03]:      # under the toes; and under the heel, if it is lower there: it still has to leave the step
				r.global_position = Vector3(p.x, ground + 0.45, p.z) + toes * ahead
				r.target_position = Vector3.DOWN * 0.85
				r.force_raycast_update()
				if r.is_colliding() and r.get_collision_normal().y > 0.6:
					var y := clampf(r.get_collision_point().y - ground, -0.35, 0.35)
					if ahead > 0.0 or y > want[i]:
						want[i] = y
						up[i] = r.get_collision_normal()
				if absf(want[i]) < 0.01 and absf(foot[0]) + absf(foot[1]) < 0.01:      # (flat ground: one ray is enough)
					break
	_flat = absf(want[0]) < 0.01 and absf(want[1]) < 0.01 and up[0].y > 0.99 and up[1].y > 0.99
	_flat = _flat and absf(foot[0]) < 0.002 and absf(foot[1]) < 0.002
	if _flat and absf(foot[0]) < 0.002 and absf(foot[1]) < 0.002:
		foot = [0.0, 0.0]
		drop = 0.0
		_tilt = [Vector3.UP, Vector3.UP]
		return
	var k := 1.0 - exp(-_ft("quick") * delta)
	for i in 2:
		foot[i] = lerpf(foot[i], want[i], k if want[i] < foot[i] else 1.0 - exp(-_ft("quick") * 2.5 * delta))      # (up at once: never into the step)
		_tilt[i] = (_tilt[i] as Vector3).lerp(up[i], k).normalized()
	drop = lerpf(drop, clampf(minf(want[0], want[1]), -0.35, 0.2), k)


# --- on the skeleton ----------------------------------------------------------------------------------------------------------------

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	var space := sk.global_basis.orthonormalized()
	rig.foot_shift = 0.0
	if feet > 0.0 and (absf(foot[0]) > 0.001 or absf(foot[1]) > 0.001 or absf(drop) > 0.001):
		_place_feet(sk, space)
	if brace > 0.0:
		for e: Array in [["Spine1", 0.45], ["Spine2", 0.55]]:
			var t := sk.get_bone_global_pose(_b[e[0]])
			t.basis = Basis(Vector3.RIGHT, deg_to_rad(_t("lean")) * brace * float(e[1])) * t.basis
			sk.set_bone_global_pose(_b[e[0]], t)
	for i in 2:
		if hand[i] > 0.0:
			_place_hand(sk, space, i, smoothstep(0.0, 1.0, hand[i]))
	var hero := D25Hero.hero(rig)
	if hero:
		hero.open_hands = Vector2(hand[0], hand[1])
		if hero.jacket:
			hero.jacket.brace = maxf(brace, pressed)
			hero.jacket.touch = Vector2(hand[1], hand[0])


func _place_hand(sk: Skeleton3D, space: Basis, i: int, w: float) -> void:
	var a: int = _b[SIDES[i] + "Arm"]
	var b: int = _b[SIDES[i] + "ForeArm"]
	var c: int = _b[SIDES[i] + "Hand"]
	var was := [sk.get_bone_pose_rotation(a), sk.get_bone_pose_rotation(b), sk.get_bone_pose_rotation(c)]
	var inv := space.inverse()
	var n := inv * (_normal[i] as Vector3)
	var f := inv * (_finger[i] as Vector3)
	f = (f - n * f.dot(n)).normalized()
	var wrist := sk.global_transform.affine_inverse() * (_mark[i] as Marker3D).global_position - f * GRIP
	var from := sk.get_bone_global_pose(a)
	var elbow := sk.get_bone_global_pose(b).origin
	var up := from.origin.distance_to(elbow)
	var low := elbow.distance_to(sk.get_bone_global_pose(c).origin)
	var line := wrist - from.origin
	var far := clampf(line.length(), absf(up - low) + 0.03, (up + low) * 0.985)       # (never quite straight, never longer than the arm)
	var dir := line.normalized()
	var s := 1.0 if i == 0 else -1.0
	var pole := Vector3(s * 0.55, -1.0, -0.45)      # the elbow hangs down, a little out and back
	pole = (pole - dir * pole.dot(dir)).normalized()
	var along := (up * up - low * low + far * far) / (2.0 * far)
	var to := from.origin + dir * along + pole * sqrt(maxf(up * up - along * along, 0.0))
	from.basis = Basis(_arc((elbow - from.origin).normalized(), (to - from.origin).normalized())) * from.basis
	sk.set_bone_global_pose(a, from)
	var fore := sk.get_bone_global_pose(b)
	var hand_at := sk.get_bone_global_pose(c).origin
	fore.basis = Basis(_arc((hand_at - fore.origin).normalized(), (from.origin + dir * far - fore.origin).normalized())) * fore.basis
	sk.set_bone_global_pose(b, fore)
	# The palm on the wall. In the T-pose the hand points outwards, its back up.
	var palm := sk.get_bone_global_pose(c)
	var rest := Basis(Vector3(s, 0, 0), Vector3.UP, Vector3(s, 0, 0).cross(Vector3.UP))
	palm.basis = Basis(f, n, f.cross(n)) * rest.transposed() * sk.get_bone_global_rest(c).basis.orthonormalized()
	sk.set_bone_global_pose(c, palm)
	if w < 1.0:
		var j := 0
		for q: int in [a, b, c]:
			sk.set_bone_pose_rotation(q, (was[j] as Quaternion).slerp(sk.get_bone_pose_rotation(q), w))
			j += 1


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	return Quaternion(from, to) if from.dot(to) > -0.9999 else Quaternion(Vector3.UP, PI)


func _place_feet(sk: Skeleton3D, space: Basis) -> void:
	var stand := []
	for i in 2:
		stand.append(sk.get_bone_global_pose(_b[SIDES[i] + "Foot"]))
	var hips := sk.get_bone_global_pose(_b["Hips"])
	hips.origin.y += drop * feet
	sk.set_bone_global_pose(_b["Hips"], hips)
	var most := deg_to_rad(_ft("tilt"))
	for i in 2:
		var t: Transform3D = stand[i]
		t.origin.y += foot[i] * feet
		var q := Quaternion(Vector3.UP, (space.inverse() * (_tilt[i] as Vector3)).normalized())
		var angle := q.get_angle()
		if angle > 0.01 and q.get_axis().length() > 0.5:
			t.basis = Basis(q.get_axis().normalized(), minf(angle, most) * feet) * t.basis
		D22Legs.leg(sk, SIDES[i], t)
	rig.foot_shift = minf(foot[0], foot[1]) * feet

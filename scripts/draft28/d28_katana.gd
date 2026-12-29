class_name D28Katana
extends Node3D
## Draft 28: the LASER KATANA of JETPACK ROBOTICS (10,000 tokens; D24Save "katana"). A round button above the survival instinct (V)
## puts it on and off (D24Save "katana_worn"); then it hangs at his hip and the red attack button is KATANA (F, X; D22Take asks
## `takes_over`): one leap, one slash, he is dead; nobody near: he slashes the air. `HOW`: half of them are cut in two at the waist, a quarter lose their arms, a
## quarter their legs ([d28_katana] shares). Only with GORE on; without it he just falls.
## The cut is D20Cut's, the moves are D20Blade's, the blur is D20Swish's. Made by D24Scene. Numbers, words: [d28_katana].

signal cut(guard: D22Sentry, how: String)

## clip for him, where it cuts (m over the floor), how the blade goes (0 flat .. 1 steep), what comes off, his clip
const HOW := {
	"half": ["blade/flat", 1.08, 0.12, ["Spine1"], "vic/headless", 1.7],
	"arms": ["blade/cut", 1.25, 0.6, ["LeftArm", "RightArm"], "vic/armless", 1.6],
	"legs": ["blade/low", 0.5, 0.1, ["LeftLeg", "RightLeg"], "vic/legless", 1.4],
}

## Every attack is a finisher ([d28_katana] finishers): one to three blows, one flowing into the next, the last one in slow motion.
## A blow: [clip, how high (m), how steep, what comes off, which way through him (1 his right, -1 his left)]
const RECIPES := {
	"rise_half": ["half", [["rise", 1.2, 1.0, [], 1], ["flat", 1.08, 0.12, ["Spine1"], -1]]],
	"spin_half": ["half", [["cut", 1.25, 0.7, [], 1], ["spin", 1.1, 0.05, ["Spine1"], -1]]],
	"knee_half": ["half", [["spin", 1.35, 0.1, [], -1], ["kneel", 1.0, 0.1, ["Spine1"], 1]]],
	"arms": ["arms", [["cut", 1.25, 0.6, ["LeftArm"], 1], ["flat", 1.25, 0.15, ["RightArm"], -1]]],
	"leap_head": ["arms", [["leap", 1.3, 0.9, ["RightArm"], 1], ["spin", 1.5, 0.05, ["Head"], -1]]],
	"storm": ["arms", [["cut", 1.25, 0.6, ["LeftArm"], 1], ["flat", 1.25, 0.15, ["RightArm"], -1], ["spin", 1.5, 0.05, ["Head"], -1]]],
	"legs": ["legs", [["riposte", 1.15, 0.4, [], 1], ["low", 0.5, 0.1, ["LeftLeg", "RightLeg"], 1]]],
	"rise_legs": ["legs", [["rise", 1.2, 1.0, [], 1], ["low", 0.5, 0.1, ["LeftLeg", "RightLeg"], 1]]],
}
const AIR := ["cut", "flat", "rise", "spin", "kneel", "leap"]

static var _arc_mat: ShaderMaterial

var watch: D22Watch
var walk: D22Walk
var equip: Control          # the round button: on / off
var equipped := false
var _hip: Node3D
var target: D22Sentry
var on := false
var force := ""             # tests: half, arms, legs or a name of RECIPES
var last := ""              # the finisher that was shown last (never the same twice running)
var _film: Camera3D
var _shots: Array = []      # [from, to, look at] in the world
var counts := {"half": 0, "arms": 0, "legs": 0}
var _look := 0.0
var _pieces: Array[Dictionary] = []
var _wait := 0.0


## The blade: D20Machete's place in the fist, but it glows.
class Blade extends D20Machete:
	func _make() -> void:
		_long = LENGTH
		model = MeshInstance3D.new()
		(model as MeshInstance3D).mesh = D28Katana.mesh()


static var _mesh: Mesh

## Hilt at the fist, the blade to +z, the edge at -y, a little bent. Dark graphite, only the edge glows (designer: futuristic).
static func mesh() -> Mesh:
	if _mesh == null:
		var c: Color = Config.value("d28_katana", "colour")
		var s := D18Shapes.new()
		# The grip: six sided, ribs, a line of light along it, the power cell at its end.
		s.cyl("dark", 0.0165, 0.24, Vector3(0, 0, -0.07), "z", 6)
		for i in 6:
			s.cyl("steel", 0.0195, 0.012, Vector3(0, 0, -0.17 + i * 0.036), "z", 6)
		for x: float in [-0.0165, 0.0165]:
			s.box("core", Vector3(0.003, 0.004, 0.2), Vector3(x, 0, -0.075))
		s.cyl("steel", 0.022, 0.04, Vector3(0, 0, -0.2), "z", 6, 0.016)
		s.cyl("core", 0.012, 0.006, Vector3(0, 0, -0.222), "z", 6)
		# The guard: two wings swept forward, and the block out of which the blade comes.
		for y: float in [-1.0, 1.0]:
			s.box("steel", Vector3(0.022, 0.06, 0.02), Vector3(0, y * 0.034, 0.066), Basis(Vector3.RIGHT, -y * 0.5))
			s.box("core", Vector3(0.024, 0.028, 0.005), Vector3(0, y * 0.045, 0.082), Basis(Vector3.RIGHT, -y * 0.5))
		s.box("dark", Vector3(0.028, 0.042, 0.075), Vector3(0, 0, 0.1))
		s.box("steel", Vector3(0.032, 0.018, 0.05), Vector3(0, 0.012, 0.11))
		# The blade in pieces along its bend; a step in the back half way, the point cut off slanting.
		var n := 14
		var long := 0.76
		for i in n:
			var k := (i + 0.5) / n
			var z := 0.13 + long * k
			var y := 0.055 * k * k
			var turn := Basis(Vector3.RIGHT, -0.145 * k)
			var high := (0.036 if k < 0.55 else 0.029) * (1.0 if i < n - 2 else 0.72 if i == n - 2 else 0.38)
			var low := y - 0.012
			var piece := long / n + 0.003
			s.box("blade", Vector3(0.0085, high, piece), Vector3(0, low + 0.006 + high / 2.0, z), turn)
			s.box("steel", Vector3(0.0105, 0.004, piece), Vector3(0, low + 0.004 + high, z), turn)
			s.box("core", Vector3(0.0045, 0.009, piece), Vector3(0, low + 0.003, z), turn)
			s.box("glow", Vector3(0.012, 0.018, piece), Vector3(0, low + 0.002, z), turn)
			s.box("halo", Vector3(0.026, 0.036, piece), Vector3(0, low + 0.001, z), turn)
			if i in [1, 2, 4, 5, 7]:     # light in the groove
				s.box("core", Vector3(0.0095, 0.003, piece * 0.7), Vector3(0, low + 0.022, z), turn)
		var core := StandardMaterial3D.new()
		core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		core.albedo_color = c.lerp(Color(1.0, 0.95, 0.75), 0.45)
		_mesh = s.mesh({"dark": D18Shapes.material(Color(0.025, 0.027, 0.032), 0.55, 0.3), "steel": D18Shapes.material(Color(0.3, 0.32, 0.36), 0.28, 0.8), "blade": D18Shapes.material(Color(0.07, 0.075, 0.09), 0.22, 0.75), "core": core, "glow": _light(Color(c, 0.6)), "halo": _light(Color(c, 0.2))})
	return _mesh


static func _light(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = c
	return m


static func f(key: String) -> float:
	return float(Config.value("d28_katana", key))


static func s(key: String) -> String:
	return str(Config.value("d28_katana", key))


static func allowed() -> bool:
	return Config.has_value("d28_katana", "enabled") and bool(Config.value("d28_katana", "enabled"))


static func owned() -> bool:
	return bool(D24Save.value("katana", false))


var _has := false

## (D24Robotics calls it after buying.)
func look_again() -> void:
	_has = owned()
	wear(_has and bool(D24Save.value("katana_worn", true)))


func wear(yes: bool) -> void:
	equipped = yes and _has
	if equipped and _hip == null:
		_hip = BoneAttachment3D.new()
		walk.rig.skeleton.add_child(_hip)
		(_hip as BoneAttachment3D).bone_name = D4Rig.B + "Hips"
		var m := MeshInstance3D.new()
		m.mesh = mesh()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hip.add_child(m)
		# At his left side, the grip ahead, the point behind him and down.
		var rest := walk.rig.skeleton.get_bone_global_rest(walk.rig.skeleton.find_bone(D4Rig.B + "Hips"))
		var at: Vector3 = Config.value("d28_katana", "hip")
		var z := (Config.value("d28_katana", "hip_way") as Vector3).normalized()
		var x := Vector3.UP.cross(z).normalized()
		m.transform = rest.affine_inverse() * Transform3D(Basis(x, z.cross(x), z), rest.origin + at)
	if equip:
		equip.visible = _has
		equip.queue_redraw()


## The round button.
func change() -> void:
	if not _has or on or walk.busy or walk.filmed or watch.sniper._down:
		AudioCues.play("reply_timeout", 1.0)
		return
	wear(not equipped)
	D24Save.put("katana_worn", equipped)
	AudioCues.play("blade_take" if equipped else "cloth_change", 1.3)
	print("[D28Katana] %s (d28_katana.gd change)" % ("on" if equipped else "off"))


## His gun is in his hand just now (AIM, the gun taunt, a hostage, reloading): the katana hangs at his hip so long and is back
## in his hands right after. Nothing switches it off any more but the round button ([d28_katana] stays).
func gun_out() -> bool:
	var p := watch.pistol
	if p == null:
		return false
	var re := D22Reload.of(walk.rig)
	return p.aiming or p._blind > 0.0 or p.rush != null and (p.rush.on or p.rush.solo) or p.env != null and p.env.on or p.shield != null and p.shield.guard != null or re != null and re.on and re.kind == "player"


static func stays() -> bool:
	return Config.has_value("d28_katana", "stays") and bool(Config.value("d28_katana", "stays"))


## As it was before Draft 29.1 (stays = false): he aims, or a shootout begins, and the katana is off.
func make_way() -> void:
	if equipped and not on and not stays():
		wear(false)
		D24Save.put("katana_worn", false)
		print("[D28Katana] off: he takes the gun (d28_katana.gd make_way)")


func _make_equip() -> void:
	equip = D35Icon.new()
	equip.name = "WearKatana"
	var s_ := D22Map._m("size")
	equip.position = D35Icon.at(walk, "katana", Vector2(40 + s_ + 6, 40 + s_ * 0.62 - 108))     # (right above the survival instinct; the jetpack's is below it)
	equip.size = Vector2.ONE * 104.0
	equip.draw.connect(_draw_equip)
	equip.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
			equip.accept_event()
			change())
	walk.ui.add_child(equip)


## A blade; its own colour = on, grey = off.
var _disc: D42Glass


func _draw_equip() -> void:
	var c := equip.size / 2
	var col: Color = Config.value("d28_katana", "colour") if equipped else Color(0.62, 0.67, 0.72)
	if _disc == null:
		_disc = D42Glass.behind(equip)      # Draft 42: glass
	if _disc:
		_disc.put(c, 94.0, col)
	else:
		equip.draw_circle(c, 46.0, Color(0, 0, 0, 0.55))
		equip.draw_arc(c, 46.0, 0, TAU, 40, col, 4.0, true)
	var blade := PackedVector2Array()
	for i in 9:
		var k := i / 8.0
		blade.append(c + Vector2(-9, 9).lerp(Vector2(27, -27), k) + Vector2(4, 4) * sin(k * PI))
	equip.draw_polyline(blade, col, 8.0, true)
	if equipped:
		equip.draw_polyline(blade, Color.WHITE, 3.0, true)
	equip.draw_line(c + Vector2(-17, 3), c + Vector2(-3, 17), col, 5.0, true)
	equip.draw_line(c + Vector2(-12, 12), c + Vector2(-27, 27), Color(0.85, 0.85, 0.88) if equipped else col, 8.0, true)
	if not equipped:
		equip.draw_line(c + Vector2(-27, -27), c + Vector2(27, 27), Color(1.0, 0.3, 0.2), 5.0, true)


## D22Take: the red button is his now.
func takes_over() -> bool:
	return equipped and watch.arena == null and not walk.scoped and not (stays() and gun_out())


func begin(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	name = "Katana"
	_make_equip()
	look_again()


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo() or walk == null or get_tree().paused:
		return
	var k := (e as InputEventKey).physical_keycode
	if k == KEY_X and equipped:
		slash()
	elif k == KEY_V and _has:
		change()


func free_hands() -> bool:
	return equipped and not on and not walk.busy and not walk.scoped and not walk.filmed and not walk.flying and walk.ui != null and walk.ui.visible and not watch.sniper._down and watch.arena == null and walk.body.is_on_floor() and not (watch.pistol and watch.pistol.shield and watch.pistol.shield.guard)


## Who would be cut now: the nearest in front of him, nothing in between.
func find() -> D22Sentry:
	var best: D22Sentry = null
	var least := INF
	for g in watch.nearest(walk.at, f("reach")):
		if absf(g.position.y - walk.at.y) > 0.8 or g is D22SniperMan:
			continue
		var to := (g.position - walk.at) * Vector3(1, 0, 1)
		var ahead := to.normalized().dot(Vector3.FORWARD.rotated(Vector3.UP, walk.yaw))
		if ahead < 0.2 and to.length() > 2.0:
			continue
		var worth := to.length() * (1.6 - 0.6 * ahead)
		if worth < least and _clear(g) and D41Gap.can(walk, g):
			least = worth
			best = g
	return best


func _open(a: Vector3, b: Vector3) -> bool:
	return watch.ray(a + Vector3.UP * 0.5, b + Vector3.UP * 0.5).is_empty() and watch.ray(a + Vector3.UP * 1.2, b + Vector3.UP * 1.2).is_empty()


func _clear(g: D22Sentry) -> bool:
	for y: float in [0.45, 1.2]:
		if not watch.ray(walk.at + Vector3.UP * y, g.position + Vector3.UP * y).is_empty():
			return false
	return true


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_step_pieces(delta)
	_wait = maxf(_wait - delta, 0.0)
	if equipped and not on and not stays() and (watch.shootout != null or watch.pistol and watch.pistol.rush != null and watch.pistol.rush.solo):
		make_way()
	_look -= delta
	if _look <= 0.0:
		_look = 0.1
		target = find() if free_hands() and _wait <= 0.0 else null
		equip.visible = _has and not walk.flying and not (watch.get("jet") and watch.get("jet").state != D24Jet.State.NONE)
	if _hip:
		_hip.visible = equipped and not on


static func roll() -> String:
	var shares: Array = Config.value("d28_katana", "shares")
	var r := randf() * (float(shares[0]) + float(shares[1]) + float(shares[2]))
	return "half" if r < float(shares[0]) else "arms" if r < float(shares[0]) + float(shares[1]) else "legs"


func slash() -> void:
	if not free_hands() or _wait > 0.0:
		return
	var g := find()                # null: he slashes the air
	on = true
	if watch.first and g:
		watch.first.done("katana")
	var re := D22Reload.of(walk.rig)
	if re != null and re.on and re.kind == "player":
		re.stop()
	if watch.pistol and watch.pistol.aiming:
		watch.pistol.aim(false)
	walk.cover.leave()
	walk.busy = true
	var solo := watch.story.solo if watch.story else false
	if watch.story:
		watch.story.solo = true
	var name_ := pick() if g else ""
	var how: String = RECIPES[name_][0] if g else "half"
	var blows: Array = RECIPES[name_][1] if g else [[AIR.pick_random(), 1.1, 0.4, [], [-1, 1].pick_random()]]
	if not finishers():
		var h: Array = HOW[how]
		blows = [[str(h[0]).get_slice("/", 1), h[1], h[2], h[3], -1 if how == "half" else 1]]
	last = name_
	D20Blade.give(walk.rig)
	if g:
		if g.rig == null:
			g.make()
		g.held = true
		D22Doings.hold(g.rig, "")
		D20Blade.give_victim(g.rig)
	var pistol := watch.pistol._gun as Node3D if watch.pistol else null
	var showed := pistol != null and pistol.visible
	if pistol:
		pistol.visible = false
	var sword := Blade.new()
	sword.hold(walk.rig)
	var from := walk.at
	var way := ((g.position - from) * Vector3(1, 0, 1)).normalized() if g else walk.facing
	if way.length() < 0.5:
		way = walk.facing
	walk.facing = way
	var there := g.position - way * f("stands") if g else from
	there.y = from.y
	if g:     # a little to his left of the line, so that one sees who is cut
		var beside := there - way.cross(Vector3.UP) * f("beside")
		if walk._fits(beside) and walk._floor(beside, 0.4, 0.4) > -INF and _open(from, beside):
			there = beside
	if (there - from).dot(way) < 0.0:
		there = from
	var leaps := g != null and D41Gap.on() and D41Gap.open(walk, from, g.position)      # Draft 41: on another roof: he leaps
	if g and D41Gap.on() and (leaps or walk._floor(there, 0.5, 0.6) == -INF):
		var beside := D41Gap.spot(walk, g, f("stands"))
		if beside != Vector3.INF:
			there = beside
			way = ((g.position - there) * Vector3(1, 0, 1)).normalized()
			walk.facing = way
	var pace := f("pace")
	var clip := "blade/" + str(blows[0][0])
	var hit := float(D20Blade.HITS[blows[0][0]][0])
	var dash := clampf(from.distance_to(there) / (D41Gap.f("speed") if leaps else f("dash")), 0.05, 0.9 if leaps else 0.3)
	var begins := maxf(dash + 0.03 - hit / pace, 0.0)      # (the leap ends just before the blow)
	var lands := begins + hit / pace
	var turn := walk.rig.rotation.y
	if g:
		D28Apart.ignore(walk.rig, g.rig)
		if finishers():
			_set_film(there, g.position, way)
	AudioCues.play("dash_whoosh", 1.25)
	AudioCues.play("sc_nitro_end", 2.2)
	walk.rig.anim.speed_scale = 1.0
	if begins <= 0.0:
		walk.rig.play(clip, pace, 0.0)
	else:
		walk.rig.play("pk/leap" if leaps else "pk/sprint", 1.6)
	var t := 0.0
	var ghosts := 0
	var left_behind: Array[Node3D] = []
	var started := begins <= 0.0
	var swung := false
	var n := 0                     # the blow that comes now
	var total := lands + f("after")
	while (n < blows.size() or t < total) and is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
		_step_film(n, blows.size(), t, lands)
		if not started and t >= begins:
			started = true
			walk.rig.play(clip, pace, 0.0)
		if n < blows.size() and started and t > lands - 0.09 and not swung:
			swung = true
			AudioCues.play("katana_swing", 0.98 + 0.03 * n)
		if n == 0:
			walk.at = D41Gap._arc(from, there, clampf(t / dash, 0.0, 1.0)) if leaps else from.lerp(there, smoothstep(0.0, 1.0, clampf(t / dash, 0.0, 1.0)))
			walk.rig.position = walk.at
			if D20Trail.on() and ghosts < int(f("ghosts")) and t > dash * (ghosts + 0.5) / f("ghosts"):
				ghosts += 1
				var c := D20Trail.copy(walk.rig)
				add_child(c)
				D20Trail.fade(c, way, 0.35)
				left_behind.append(c)
		walk.rig.rotation.y = lerp_angle(turn, atan2(-way.x, -way.z), smoothstep(0.0, 0.08, t))
		if n < blows.size() and t >= lands:
			var e: Array = blows[n]
			var ends := n == blows.size() - 1
			var goes := way.cross(Vector3.UP) * float(e[4])
			if n == 0:
				for c: Variant in left_behind:      # (the world stands still now: they would hide what happens)
					if is_instance_valid(c):
						c.queue_free()
			if g and is_instance_valid(g) and g.rig:
				_hit(g, how, way, goes, e, ends, n)
			else:
				_arc(walk.at + way * 1.0 + Vector3.UP * float(e[1]), way, goes, float(e[2]))
			n += 1
			swung = false
			if ends:
				total = t + f("after")
			else:                                   # straight on into the next one
				var next: Array = blows[n]
				hit = float(D20Blade.HITS[next[0]][0])
				clip = "blade/" + str(next[0])
				var gap := maxf(f("between"), 0.12)
				lands = t + gap
				_on_into(clip, hit, gap, pace)
	_end_film()
	if g and is_instance_valid(g) and g.rig:
		D28Apart.ignore(walk.rig, g.rig, false)
	if pistol and is_instance_valid(pistol):
		pistol.visible = showed
	sword.let_go()
	walk.rig.anim.speed_scale = 1.0
	if watch.story:
		watch.story.solo = solo
	walk.busy = false
	D41Gap.rescue(walk)
	walk._after()
	on = false
	_wait = f("rest")


## The next blow: its clip from just so far before the blow that it lands in `gap` seconds.
func _on_into(clip: String, hit: float, gap: float, pace: float) -> void:
	var fast := maxf(pace, hit * 0.72 / gap)
	walk.rig.play(clip, fast, 0.0)
	walk.rig.anim.seek(maxf(hit - gap * fast, 0.0), true)


static func finishers() -> bool:
	return Config.has_value("d28_katana", "finishers") and bool(Config.value("d28_katana", "finishers"))


## One of the finishers, by the shares, not the last one again.
func pick() -> String:
	if RECIPES.has(force):
		return force
	var how: String = force if force != "" else roll()
	var may := RECIPES.keys().filter(func(k: String) -> bool: return RECIPES[k][0] == how and k != last)
	return may.pick_random() if not may.is_empty() else RECIPES.keys().filter(func(k: String) -> bool: return RECIPES[k][0] == how)[0]


## `ends`: the last blow. n: the how manieth.
func _hit(g: D22Sentry, how: String, way: Vector3, goes: Vector3, blow: Array, ends: bool, n: int) -> void:
	var h: Array = HOW[how]
	var at := g.position + Vector3.UP * float(blow[1])
	var bloody := D22Wounds.allowed() and GoreSettings.blood_on()
	AudioCues.play("blade_hit", 0.8 + 0.12 * n)
	if ends:
		AudioCues.play("heavy_hit", 0.75)
		AudioCues.play("blade_take", 1.6)
	var parts: Array = blow[3] if bloody else []
	if not parts.is_empty():
		AudioCues.play("fin_arm_tear", 1.1)
	walk.jolt(0.35 if ends else 0.18, 5.0 if ends else 2.0)
	if ends or not finishers():
		_stop_time()
	else:
		_blink()
	_arc(at, way, goes, float(blow[2]))
	watch.pistol.puff(at, goes, Config.value("d28_katana", "colour"), 26 if ends else 12, 0.4, 5.5, true)
	g._icon.visible = false
	g._torch.visible = false
	g.rig.anim.speed_scale = 1.0
	if n == 0:
		watch.pistol._hurt.erase(g)
		watch.pistol.leave_ammo(g)
		watch.hear(g.position, f("heard"))
	if bloody:
		if ends:
			var vic: String = "vic/headless" if parts.has("Head") else h[4]
			g.rig.play(vic, float(h[5]) * (0.8 if finishers() else 1.0), 0.0)
		else:
			_daze(g.rig, n)
		g.rig.anim.advance(0.0)
		g.rig.set_meta("cut", how)
		for part: String in parts:
			_sever(g, part, {"Spine1": "half", "Head": "arms"}.get(part, "legs" if part.ends_with("Leg") else "arms"), way, goes)
			var where := watch.to_local(g.rig.skeleton.to_global(g.rig.skeleton.get_bone_global_pose(g.rig.skeleton.find_bone(D4Rig.B + part)).origin))
			watch.pistol._blood(where)
			watch.pistol.puff(where, goes + Vector3.UP * 0.5, Color(0.42, 0.01, 0.01), 26, 0.6, 3.4, false, false, 0.018)
		if parts.is_empty():
			watch.pistol.puff(at, goes + Vector3.UP * 0.3, Color(0.42, 0.01, 0.01), 14, 0.5, 3.0, false, false, 0.014)
		if ends:
			D22Wounds.pool(g, 0.5)
	else:
		D21Moves.give(g.rig)
		if ends:
			g.rig.play("hg/choked", 2.6, 1.05)
		else:
			_daze(g.rig, n)
	if not ends:
		return
	counts[how] += 1
	cut.emit(g, how)
	D28Puff.at(self, watch.to_global(at), goes, true)
	if walk.posture and not watch.guards.any(func(o: D22Sentry) -> bool: return o != g and o.alive() and o.mode in [D22Sentry.Mode.HUNT, D22Sentry.Mode.SEEN, D22Sentry.Mode.SHOOT] and o.position.distance_to(walk.at) < 25.0):
		walk.posture.wind_down()
	print("[D28Katana] %s: %s, %s (d28_katana.gd _hit; [d28_katana] shares, finishers)" % [g.name, how, last])
	await get_tree().create_timer(0.5, false).timeout
	if is_instance_valid(g) and g.held:
		g.put_down()
		AudioCues.play("knockdown", 0.7)
		if not bloody and g.rig:
			g.rig.play("hg/asleep")


## He reels but stays on his feet until the last blow.
func _daze(r: D4Rig, n: int) -> void:
	r.play("vic/staked", 0.4, 0.0)
	r.anim.seek(0.03 + 0.06 * n, true)


## Between two blows: the world stops for a blink.
func _blink() -> void:
	D17GameSpeed.slow("d28_katana", f("stop"))
	await get_tree().create_timer(f("stop_seconds") * 0.6, false, false, true).timeout
	if is_inside_tree():
		D17GameSpeed.clear("d28_katana")


## The world stands still for a blink, then it is slow for a moment.
func _stop_time() -> void:
	var long := finishers()
	D17GameSpeed.slow("d28_katana", f("stop"))
	await get_tree().create_timer(f("stop_seconds"), false, false, true).timeout
	if not is_inside_tree():
		return
	D17GameSpeed.slow("d28_katana", f("last_slow") if long else f("slow"))
	await get_tree().create_timer(f("last_seconds") if long else f("slow_seconds"), false, false, true).timeout
	D17GameSpeed.clear("d28_katana")


# --- the camera of a finisher -------------------------------------------------------------------------------------------------------

## Two shots from the side where there is room: the blows from near by, the last one low and closer. No room: his own camera stays.
func _set_film(a: Vector3, b: Vector3, way: Vector3) -> void:
	_shots.clear()
	var mid := a.lerp(b, 0.55)
	var right := way.cross(Vector3.UP)
	var now := watch.to_local(walk.cam.global_position) - mid
	var first := 1.0 if now.dot(right) >= 0.0 else -1.0
	for side: float in [first, -first]:
		var one := [mid + right * side * 2.5 - way * 0.9 + Vector3.UP * 1.5, mid + right * side * 2.1 - way * 0.5 + Vector3.UP * 1.35]
		var two := [mid + right * side * 2.45 + way * 0.35 + Vector3.UP * 0.7, mid + right * side * 2.05 + way * 0.2 + Vector3.UP * 0.85]
		var free := true
		for p: Vector3 in one + two:
			var from := mid + Vector3.UP * 1.1
			if not watch.ray(from, p + from.direction_to(p) * 0.25).is_empty():
				free = false
				break
		if free:
			_shots = [one, two, mid + Vector3.UP * 1.18]
			break
	if _shots.is_empty():
		return
	if _film == null:
		_film = Camera3D.new()
		watch.add_child(_film)
		_film.near = walk.cam.near
		_film.far = walk.cam.far


func _step_film(n: int, of_: int, t: float, lands: float) -> void:
	if _shots.is_empty():
		return
	var closing := n >= of_ - 1 and t > lands - 0.16 or n >= of_
	var shot: Array = _shots[1] if closing else _shots[0]
	var k := clampf((t - lands + 0.16) / 0.45, 0.0, 1.0) if closing else clampf(t / 0.6, 0.0, 1.0)
	_film.position = (shot[0] as Vector3).lerp(shot[1], k)
	_film.look_at(watch.to_global(_shots[2]))
	_film.fov = 50.0 if closing else 56.0
	if not _film.current:
		_film.make_current()


func _end_film() -> void:
	if not _shots.is_empty() and is_inside_tree():
		walk.cam.make_current()
	_shots.clear()


func _exit_tree() -> void:
	D17GameSpeed.clear("d28_katana")
	if is_instance_valid(_film):
		_film.queue_free()


# --- what comes off ---------------------------------------------------------------------------------------------------------------

func _sever(g: D22Sentry, part: String, how: String, way: Vector3, goes: Vector3) -> void:
	var sk := g.rig.skeleton
	var top := sk.find_bone(D4Rig.B + part)
	var from := sk.global_transform * sk.get_bone_global_pose(top).origin
	var kids := sk.get_bone_children(top)
	var along := Vector3.UP
	if part != "Spine1" and not kids.is_empty():
		along = from.direction_to(sk.global_transform * sk.get_bone_global_pose(kids[0]).origin)
	var n := D20Cut.sever(g.rig, part, self)
	_hot(n, along, part)
	var side := -1.0 if part.begins_with("Left") else 1.0
	var out := g.rig.global_basis.x * side
	var p := {"n": n, "t": 0.0, "at": n.global_position, "basis": n.global_basis, "floor": watch.global_position.y + g.position.y}
	match how:
		"half":
			p.merge({"v": (goes * 0.9 + way * 0.9 + Vector3.UP * 0.9), "to": (way * 0.8 + goes * 0.6).normalized(), "from": Vector3.UP, "spin": 0.0, "long": 0.62, "thick": 0.16})
		"arms":
			p.merge({"v": out * 1.7 + goes * 0.8 + Vector3.UP * 2.6, "to": (out + way * randf_range(-0.6, 0.6)).normalized(), "from": along, "spin": 1.5 * side, "long": 0.85, "thick": 0.07})
		_:
			p.merge({"v": goes * 1.9 + out * 0.4 + Vector3.UP * 1.3, "to": (goes + way * randf_range(-0.5, 0.5)).normalized(), "from": along, "spin": 1.0 * side, "long": 0.6, "thick": 0.08})
	_pieces.append(p)
	while _pieces.size() > int(f("pieces")):
		var old: Dictionary = _pieces.pop_front()
		if is_instance_valid(old["n"]):
			(old["n"] as Node).queue_free()


## The laser has burnt it: the end glows and goes dark.
func _hot(n: Node3D, along: Vector3, part: String) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.17 if part == "Spine1" else 0.07
	c.bottom_radius = c.top_radius
	c.height = 0.015
	m.mesh = c
	var s_ := StandardMaterial3D.new()
	s_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s_.albedo_color = Color(1.0, 0.5, 0.15, 0.9)
	m.material_override = s_
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, along)), n.global_position - along * 0.02)
	var tw := m.create_tween()
	tw.tween_property(s_, "albedo_color:a", 0.0, 1.6)
	tw.tween_callback(m.queue_free)


func _step_pieces(delta: float) -> void:
	for p in _pieces:
		if float(p["t"]) < 0.0 or not is_instance_valid(p["n"]):
			continue
		p["t"] = float(p["t"]) + delta
		var t: float = p["t"]
		var k := clampf(t / float(p["long"]), 0.0, 1.0)
		var v: Vector3 = p["v"]
		var low: float = p["floor"] + p["thick"]
		var at: Vector3 = p["at"] + v * Vector3(1, 0, 1) * minf(t, float(p["long"])) + Vector3.UP * (v.y * t - 4.9 * t * t)
		if at.y < low or k >= 1.0 and at.y < low + 0.02:
			at.y = low
		var q := Quaternion.IDENTITY.slerp(Quaternion(p["from"], p["to"]), k * k)
		var over := (p["from"] as Vector3).cross(p["to"])
		over = over.normalized() if over.length() > 0.05 else Vector3.RIGHT
		(p["n"] as Node3D).global_transform = Transform3D(Basis(over, TAU * float(p["spin"]) * (1.0 - k)) * Basis(q) * (p["basis"] as Basis), at)
		if k >= 1.0 and at.y <= low + 0.001:
			p["t"] = -1.0
			AudioCues.play("hit_cloth", 0.7)


# --- the light of the blade ---------------------------------------------------------------------------------------------------------

const ARC := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec4 tint : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform float age = 0.0;
void fragment() {
	float run = smoothstep(age * 1.6 - 0.55, age * 1.6, UV.x);
	float edge = smoothstep(0.0, 0.85, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	float line = smoothstep(0.80, 0.9, UV.y) * (1.0 - smoothstep(0.9, 0.97, UV.y));
	float a = (edge * 0.5 + line * 1.6) * run * (1.0 - age) * smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.9, UV.x);
	ALBEDO = mix(tint.rgb, vec3(1.0), line * 0.8) * 1.6;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

## A crescent of light where the blade went through.
func _arc(at: Vector3, way: Vector3, goes: Vector3, steep: float) -> void:
	if _arc_mat == null:
		_arc_mat = ShaderMaterial.new()
		_arc_mat.shader = Shader.new()
		_arc_mat.shader.code = ARC
	var im := ImmediateMesh.new()
	var mid := at - way * 0.95
	var x := (goes + Vector3.DOWN * steep * 0.9).normalized()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 25:
		var k := i / 24.0
		var a := lerpf(-1.35, 1.35, k)
		var d := way * cos(a) + x * sin(a)
		for y: float in [0.0, 1.0]:
			im.surface_set_uv(Vector2(k, y))
			im.surface_add_vertex(mid + d * lerpf(0.75, 1.55, y))
	im.surface_end()
	var m := MeshInstance3D.new()
	m.mesh = im
	var mat := _arc_mat.duplicate() as ShaderMaterial
	mat.set_shader_parameter("tint", Config.value("d28_katana", "colour"))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var tw := m.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("age", v), 0.0, 1.0, f("arc_seconds"))
	tw.tween_callback(m.queue_free)

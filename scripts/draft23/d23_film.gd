class_name D23Film
extends Node3D
## Draft 23: plays an event as a list of steps ("beats"). Where everybody is depends only on the step and its
## clock `t`, so a missed button simply starts the step again, and it looks the same every time.
##
## A beat is a Dictionary:
##   name, secs          its length; [d23_event1] seconds = {name: other length} makes it slower or quicker
##   men                 {who: {"path": [[t, place, yaw, arc, roll, pitch], ...], "clips": [[t, clip, fit, speed], ...]}}
##                       yaw 0 = ahead (-Z), degrees; arc = height of the jump up to the next key; fit = the clip takes so long
##   cam                 [[t, follow, [place, look, fov], [place, look, fov]], ...]: every line is a cut; from the first to
##                       the second during the shot. follow: "" the world, "p" all relative to him, "@p" only the look
##   do                  [[t, Callable], ...] once, when the clock passes
##   each                Callable(t): chains, gates, water ... as they are at `t`
##   holds               [[from, to, who moves, bone, whom, bone], ...]: hand in hand
##   slow                [[from, to, factor], ...]
##   ask                 [at, word, seconds, mode, factor of the slow motion]
##   sets                the rooms that are seen
##   run                 [[from, to], ...]: here he runs, so RUN must be held; [] = the button is only shown
##   fx                  [[from, to, rush, move], ...]: blur where Player 1 himself is not fast (D23Rush.step)
## follow "z": along with him, but straight ahead in the middle of the corridor. A 4th number after fov: the
## camera leans so many degrees.

signal over

class Man:
	var node: Node3D
	var rig: D4Rig
	var clip := -1

var men := {}
var beats: Array = []
var n := -1
var t := 0.0
var rate := 1.0
var ask: D23Ask
var cam: Camera3D
var misses := 0
var running := false
var shake := 0.0
var _did := 0
var _asked := false
var _step := 0.0
var _hard := false      # a step begins anew: everybody at once in his pose, no gliding over
var _ui: CanvasLayer
var _line: Label
var _line_left := 0.0
var _dark: ColorRect
var _skip: Button
var rush: D23Rush
var run_auto := false    # tests: RUN is held
var pace := 1.0          # without RUN everything loses its speed
var _run: TouchButton
var _lost := 0.0         # seconds without RUN
var _ran := false        # he has held it once
var _shot := -1
var _was_at := Vector3.INF
var _was_slow := false
var _clasps := {}         # who holds whose hand now
var _fresh := false      # the first moment of a step
var section := "d23_event1"  # its words and times in the config


static func _f(key: String) -> float:
	return float(Config.value("d23_film", key))


func make_screen(skip_text: String) -> void:
	process_priority = 50  # after the bodies have moved
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 160.0
	add_child(cam)
	_ui = CanvasLayer.new()
	_ui.layer = 90
	add_child(_ui)
	ask = D23Ask.new()
	_ui.add_child(ask)
	ask.answered.connect(_answered)
	_line = Label.new()
	_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_left = 160
	_line.offset_right = -420
	_line.offset_top = -190
	_line.offset_bottom = -_f("line_up")
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override("font_size", int(_f("line_size")))
	_line.add_theme_constant_override("outline_size", 12)
	_line.add_theme_color_override("font_outline_color", Color.BLACK)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_line)
	_dark = ColorRect.new()
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.color = Color.BLACK
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_dark)
	_skip = Button.new()
	_skip.text = skip_text
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip.offset_left = -190
	_skip.offset_right = -30
	_skip.offset_top = 24
	_skip.offset_bottom = 84
	_skip.add_theme_font_size_override("font_size", 26)
	_skip.modulate.a = 0.7
	_skip.pressed.connect(stop)
	_ui.add_child(_skip)
	_run = TouchButton.new()
	_run.setup(str(Config.value("d23_film", "run_button")), 250.0, Color(0.15, 0.42, 0.27))
	_run.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_run.offset_left = -310
	_run.offset_top = -330
	_run.offset_right = -60
	_run.offset_bottom = -80
	_run.visible = false
	_ui.add_child(_run)


func add_man(who: String, rig: D4Rig) -> void:
	var m := Man.new()
	m.node = Node3D.new()
	m.node.name = who
	m.rig = rig
	m.node.add_child(rig)
	add_child(m.node)
	m.node.visible = false
	men[who] = m


## The name under which he speaks (D28Gaze: who looks at whom).
func said_by(m: Man) -> String:
	return str(m.node.get_meta("said", ""))


func _cast() -> Array:
	if not running:
		return []
	return men.values().filter(func(m: Man) -> bool: return m.node.visible).map(func(m: Man) -> D4Rig: return m.rig)


func play_from(named := "") -> void:
	running = true
	D28Gaze.scene(self, _cast)
	_hard = true
	cam.make_current()
	_skip.visible = true
	var i := 0
	for k in beats.size():
		if beats[k]["name"] == named:
			i = k
	_begin(i)
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_dark, "color:a", 0.0, 1.0)


func now() -> String:
	return str(beats[n]["name"]) if n >= 0 and n < beats.size() else ""


func fade(to: float, seconds: float) -> void:
	create_tween().set_ignore_time_scale(true).tween_property(_dark, "color:a", to, seconds)


func say(who: String, text: String, seconds: float) -> void:
	_line.text = "%s:  %s" % [who, text] if who != "" else text
	_line_left = seconds
	for m: Man in men.values():
		if m.node.visible and said_by(m) == who:
			D28Gaze.voice = m.rig
	D25Hero.speak(who, clampf(text.length() * 0.06, 0.8, maxf(seconds, 0.8)))


func _begin(i: int) -> void:
	n = i
	t = 0.0
	_did = 0
	_asked = false
	_lost = 0.0
	pace = 1.0
	_shot = -1
	_was_at = Vector3.INF
	ask.stop()
	if rush:
		rush.tidy()
	D17GameSpeed.clear("d23_ask")
	D17GameSpeed.clear("d23_film")
	if n >= beats.size():
		stop()
		return
	var b: Dictionary = beats[n]
	_run.visible = b.has("run")
	ask.on_left = b.has("run")
	var other: Dictionary = Config.value(section, "seconds")
	rate = float(b["secs"]) / float(other.get(b["name"], b["secs"]))
	for who: String in men:
		var m: Man = men[who]
		m.clip = -1
		m.node.visible = (b["men"] as Dictionary).has(who)
	_sets(b.get("sets", []))
	_fresh = true
	_place(0.0)
	_fresh = false
	_hard = false


## (the event shows and hides its rooms here)
func _sets(_which: Array) -> void:
	pass


## (and tidies up before a step starts again)
func _again() -> void:
	pass


func stop() -> void:
	if not running:
		return
	running = false
	ask.stop()
	_line.text = ""
	_skip.visible = false
	_run.visible = false
	if rush:
		rush.hide_all()
	D17GameSpeed.clear("d23_ask")
	D17GameSpeed.clear("d23_film")
	_dark.color.a = 1.0
	over.emit()


func _exit_tree() -> void:
	D17GameSpeed.clear("d23_ask")
	D17GameSpeed.clear("d23_film")


func _answered(good: bool) -> void:
	D17GameSpeed.clear("d23_ask")
	if good or not running:
		return
	_miss(ask.word)


func _miss(what: String) -> void:
	misses += 1
	_hard = true
	print("[D23Film] missed %s in %s: again (d23_film.gd _miss)" % [what, now()])
	_again()
	_begin(n)
	ask._good = false
	ask._flash = 1.0


## RUN: the button, or Shift / W / arrow up.
func runs() -> bool:
	if run_auto or _run.held:
		return true
	for k: Key in [KEY_SHIFT, KEY_W, KEY_UP]:
		if Input.is_physical_key_pressed(k):
			return true
	return false


## He runs only as long as RUN is held: without it everything loses its speed, and after a moment it is a miss.
func _hold_run(b: Dictionary, real: float) -> bool:
	var must := false
	for s: Array in b.get("run", []):
		must = must or (t >= float(s[0]) and t < float(s[1]))
	var yes := runs()
	_ran = _ran or (yes and must)
	if not must or ask.open or yes:
		if yes:
			_lost = 0.0  # (only RUN itself forgives: he may not crawl from one stretch to the next)
		pace = move_toward(pace, 1.0, real * 5.0)
	else:
		_lost += real
		pace = move_toward(pace, _f("run_least"), real * 8.0)
	_run.modulate = Color.WHITE if yes or not must else Color(1, 1, 1).lerp(Color(1.9, 1.7, 0.9), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015))
	if must and not yes and _line_left <= 0.0:
		say("", str(Config.value("d23_film", "run_hint")), 0.15)
	if _lost > _f("run_grace") + (0.0 if _ran else 4.0):
		_miss("RUN")
		return false
	return true


func _process(delta: float) -> void:
	if not running:
		return
	var real := delta / maxf(Engine.time_scale, 0.001)
	_line_left -= real
	if _line_left <= 0.0 and _line.text != "":
		_line.text = ""
	shake = move_toward(shake, 0.0, real * 1.6)
	var b: Dictionary = beats[n]
	# A button without a time limit: the clock waits for it.
	if not _hold_run(b, real):
		return
	if not (ask.open and ask.mode == "free"):
		t += delta * rate * pace
	var asks: Array = b.get("ask", [])
	if not asks.is_empty() and not _asked and t >= float(asks[0]):
		t = float(asks[0])
		_asked = true
		ask.ask(asks[1], asks[2], asks[3] if asks.size() > 3 else "press")
		D17GameSpeed.slow("d23_ask", asks[4] if asks.size() > 4 else D23Ask._f("slow"))
	var slow := 1.0
	for s: Array in b.get("slow", []):
		if t >= s[0] and t < s[1]:
			slow = s[2]
	if slow < 1.0 and not ask.open:
		D17GameSpeed.slow("d23_film", slow)
		if not _was_slow:
			AudioCues.play("pk_slow_in", randf_range(0.95, 1.05))
			AudioCues.play("pk_slow_air")
		_was_slow = true
	else:
		if _was_slow and slow >= 1.0:
			AudioCues.play("pk_slow_out")
			_was_slow = false
		D17GameSpeed.clear("d23_film")
	var does: Array = b.get("do", [])
	while _did < does.size() and t >= float(does[_did][0]):
		(does[_did][1] as Callable).call()
		_did += 1
		if not running:
			return
	if t >= float(b["secs"]):
		_begin(n + 1)
		return
	_place(t)
	_steps(delta * pace)
	for who: String in b["men"]:
		(men[who] as Man).rig.anim.speed_scale = pace
	_feel(b, delta, real)


## How fast it looks now (D23Rush).
func _feel(b: Dictionary, delta: float, real: float) -> void:
	if rush == null:
		return
	var i := _shot_now(b["cam"], t)
	var cut := i != _shot
	_shot = i
	var p: Man = men["p"]
	var fast := 0.0
	var move := 0.0
	if p.node.visible:
		if _was_at != Vector3.INF and delta > 0.0:
			rush.speed = lerpf(rush.speed, _was_at.distance_to(p.node.position) / delta, 0.4)
		_was_at = p.node.position
		rush.light(p.node.position, cam.position)
		fast = clampf((rush.speed - 3.0) / 5.5, 0.0, 1.0)
		var c := p.rig.current()
		if (c.begins_with("pk/") and c != "pk/sprint" or c in ["jl/slide", "jl/dive", "jl/kick"] or absf(p.node.rotation.z) > 0.3) and fast > 0.15:
			move = 1.0
	for f: Array in b.get("fx", []):
		if t >= f[0] and t < f[1]:
			fast = maxf(fast, f[2])
			move = maxf(move, f[3])
	rush.step(delta, real, cam, fast, move, cut)


## A blow that is felt: `power` as in D23Rush.hit; where dust flies up; how far the air bends.
func bump(power: float, at := Vector3.INF, dust := 1.0, air := 0.0) -> void:
	shake = maxf(shake, power)
	if rush == null:
		return
	rush.hit(power)
	if at != Vector3.INF:
		rush.puff(at, dust)
		if air > 0.0:
			rush.wave(at + Vector3(0, 0.6, 0), air)


static func _shot_now(shots: Array, at: float) -> int:
	var i := 0
	while i < shots.size() - 1 and at >= float(shots[i + 1][0]):
		i += 1
	return i


func _steps(delta: float) -> void:
	var m: Man = men.get("p")
	if m and m.node.visible and m.rig.current() == "pk/sprint":
		_step += delta
		if _step > 0.2:
			_step = 0.0
			if rush and m.node.rotation.z == 0.0:
				rush.puff(m.node.position, 0.35)
			AudioCues.play("pk_step", randf_range(0.85, 1.0))


# --- everybody in his place at `at` ---------------------------------------------------------------------------------------

func _place(at: float) -> void:
	var b: Dictionary = beats[n]
	for who: String in b["men"]:
		var d: Dictionary = b["men"][who]
		var m: Man = men[who]
		_walk(m, d["path"], at)
		if d.has("lane"):
			m.node.position.x += _lane(d["lane"], m.node.position.z)
		_clip(m, d["clips"], at)
	for h: Array in b.get("holds", []):
		if at >= h[0] and at < h[1]:
			var a: Man = men[h[2]]
			var step := to_local(bone(h[4], h[5])) - to_local(bone(h[2], h[3]))
			if D28Apart.on() and D27Grip.on() and str(h[3]).ends_with("Hand") and str(h[5]).ends_with("Hand"):
				step += _clasp(h)
			a.node.position += step
	_let_go(b.get("holds", []), at)
	if b.has("each"):
		(b["each"] as Callable).call(at)
	_film(b["cam"], at, float(b["secs"]))


## Hand in hand (Draft 28): not one hand inside the other, each takes the other one's wrist. How far his own wrist is from it.
func _clasp(h: Array) -> Vector3:
	var a := (men[h[2]] as Man).rig
	var z := (men[h[4]] as Man).rig
	var mine := str(h[3]).trim_suffix("Hand")
	var his := str(h[5]).trim_suffix("Hand")
	var key := "%s %s %s %s" % [h[2], mine, h[4], his]
	if not _clasps.has(key):
		_clasps[key] = [a, mine, z, his]
		D27Grip.clasp(a, mine, z, his, 0.02 if _hard else 0.12)
	var line := bone(h[4], his + "ForeArm").direction_to(bone(h[4], h[5]))
	return global_basis.inverse() * D27Grip.apart(a, mine, his, line)


func _let_go(holds: Array, at: float) -> void:
	for key: String in _clasps.keys():
		var yes := false
		for h: Array in holds:
			yes = yes or (at >= h[0] and at < h[1] and key == "%s %s %s %s" % [h[2], str(h[3]).trim_suffix("Hand"), h[4], str(h[5]).trim_suffix("Hand")])
		if not yes:
			var c: Array = _clasps[key]
			D27Grip.of(c[0]).let_go(c[1], 0.12)
			D27Grip.of(c[2]).let_go(c[3], 0.12)
			_clasps.erase(key)


func _walk(m: Man, path: Array, at: float) -> void:
	var i := 0
	while i < path.size() - 1 and at >= float(path[i + 1][0]):
		i += 1
	var a: Array = path[i]
	var z: Array = path[mini(i + 1, path.size() - 1)]
	var w := clampf((at - float(a[0])) / maxf(float(z[0]) - float(a[0]), 0.001), 0.0, 1.0)
	var p := (a[1] as Vector3).lerp(z[1], w)
	p.y += _of(a, 3) * 4.0 * w * (1.0 - w)
	m.node.position = p
	m.node.rotation = Vector3(deg_to_rad(lerpf(_of(a, 5), _of(z, 5), w)), lerp_angle(deg_to_rad(_of(a, 2)), deg_to_rad(_of(z, 2)), smoothstep(0.0, 1.0, w)), deg_to_rad(lerpf(_of(a, 4), _of(z, 4), smoothstep(0.0, 1.0, w))))


## lane: [[z, metres to the right], ...], from the start on: friends on the same way beside each other.
static func _lane(l: Array, z: float) -> float:
	var i := 0
	while i < l.size() - 1 and z <= float(l[i + 1][0]):
		i += 1
	var a: Array = l[i]
	var b: Array = l[mini(i + 1, l.size() - 1)]
	return lerpf(a[1], b[1], clampf((z - float(a[0])) / minf(float(b[0]) - float(a[0]), -0.001), 0.0, 1.0))


static func _of(k: Array, i: int) -> float:
	return float(k[i]) if k.size() > i else 0.0


func _clip(m: Man, clips: Array, at: float) -> void:
	var i := -1
	for k in clips.size():
		if at >= float(clips[k][0]):
			i = k
	if i < 0 or i == m.clip:
		return
	m.clip = i
	var c: Array = clips[i]
	var fit := _of(c, 2)
	var speed := m.rig.length_of(c[1]) / fit if fit > 0.0 else (float(c[3]) if c.size() > 3 else 1.0)
	var gone := at - float(c[0])
	if _fresh and gone > 0.03 and not _hard and m.rig.current() == str(c[1]):
		return  # goes on from the step before
	m.rig.in_air = str(c[1]).begins_with("pk/") or str(c[1]).begins_with("jl/")
	m.rig.play(c[1], speed * rate, 0.0)
	if _hard:
		m.rig.anim.play(c[1], 0.0, speed * rate)
		m.rig.anim.advance(0.0)
	if _fresh and gone > 0.03:  # begun before this step
		var long := m.rig.length_of(c[1])
		var there := gone * speed
		m.rig.anim.play(c[1], 0.0, speed * rate)
		m.rig.anim.seek(fposmod(there, long) if m.rig.anim.get_animation(c[1]).loop_mode != Animation.LOOP_NONE else minf(there, long), true)


func bone(who: String, named: String) -> Vector3:
	var sk := (men[who] as Man).rig.skeleton
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + named)).origin


func _film(shots: Array, at: float, end: float) -> void:
	var i := _shot_now(shots, at)
	var s: Array = shots[i]
	var to := float(shots[i + 1][0]) if i < shots.size() - 1 else end
	var w := smoothstep(0.0, 1.0, clampf((at - float(s[0])) / maxf(to - float(s[0]), 0.001), 0.0, 1.0))
	var a: Array = s[2]
	var z: Array = s[3] if s.size() > 3 else a
	var p := (a[0] as Vector3).lerp(z[0], w)
	var l := (a[1] as Vector3).lerp(z[1], w)
	if s.size() > 5:  # round him: a and z are as seen from behind, turned from s[4] to s[5] degrees
		var round_ := deg_to_rad(lerpf(s[4], s[5], w))
		p = p.rotated(Vector3.UP, round_)
		l = l.rotated(Vector3.UP, round_)
	var who := str(s[1])
	if who != "":
		var o: Vector3 = (men["p" if who == "z" else who.trim_prefix("@")] as Man).node.position
		if who == "z":
			o = Vector3(0, 0, o.z)
		l += o
		if not who.begins_with("@"):
			p += o
	var c := Time.get_ticks_msec() * 0.001
	var hand := _f("hand")
	var blow := shake * shake * _f("shake")
	p += Vector3(sin(c * 2.3) + 0.5 * sin(c * 5.1), sin(c * 2.9 + 1.0) + 0.5 * sin(c * 6.3), sin(c * 1.7)) * hand
	if shake > 0.0:
		p += Vector3(sin(c * 61.0), sin(c * 47.0 + 2.0), sin(c * 37.0)) * blow
		l += Vector3(sin(c * 41.0), sin(c * 53.0), 0) * blow * 1.6
	if rush:  # a landing pushes it down, a spring brings it back
		p.y += rush.dip
		l.y += rush.dip * 0.4
	cam.position = p
	if p.distance_to(l) > 0.05:
		var way := to_global(l) - to_global(p)
		cam.look_at(to_global(l), Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.FORWARD)
	cam.rotate_object_local(Vector3.BACK, deg_to_rad(lerpf(_of(a, 3), _of(z, 3), w) + 26.0 * minf(blow, 0.12) * sin(c * 53.0)))
	cam.fov = lerpf(a[2], z[2], w) + (rush.punch * _f("punch") if rush else 0.0)

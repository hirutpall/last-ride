class_name D29Bihu
extends Node3D
## Draft 29: Rongali Bihu on the ground of Latasil: women dance in a half ring in cream, red and gold, men dance, beat the dhol and
## blow the pepa (buffalo horn). Festive, kind; nobody can be hurt here. The music is our own, computed by
## scripts/tools/make_bihu_sound.py (audio/bihu_dhol.wav, bihu_pepa.wav): no recording and no known tune.
## Only there while Player 1 is near ([d29_bihu] near). Poses as D22Doings (library "bihu").

const TOPS := {
	"back1": {"spine": Vector3(0.1, 1, 0.12), "chest": Vector3(0.14, 1, 0.14), "neck": Vector3(-0.06, 1, 0.02), "arm": [Vector3(0.72, -0.72, -0.42), Vector3(0.72, -0.72, -0.42)], "fore": [Vector3(-0.66, -0.52, -0.3), Vector3(-0.66, -0.52, -0.3)]},
	"back2": {"spine": Vector3(-0.1, 1, 0.12), "chest": Vector3(-0.14, 1, 0.14), "neck": Vector3(0.06, 1, 0.02), "arm": [Vector3(0.72, -0.72, -0.42), Vector3(0.72, -0.72, -0.42)], "fore": [Vector3(-0.66, -0.52, -0.3), Vector3(-0.66, -0.52, -0.3)]},
	"up1": {"spine": Vector3(0.08, 1, 0.0), "chest": Vector3(0.1, 1, 0.0), "neck": Vector3(0.08, 1, 0.0), "arm": [Vector3(0.85, 0.12, 0.35), Vector3(0.8, -0.35, 0.4)], "fore": [Vector3(-0.1, 1, 0.3), Vector3(-0.2, 0.75, 0.6)]},
	"up2": {"spine": Vector3(-0.08, 1, 0.0), "chest": Vector3(-0.1, 1, 0.0), "neck": Vector3(-0.08, 1, 0.0), "arm": [Vector3(0.8, -0.35, 0.4), Vector3(0.85, 0.12, 0.35)], "fore": [Vector3(-0.2, 0.75, 0.6), Vector3(-0.1, 1, 0.3)]},
	"dhol1": {"spine": Vector3(0, 1, -0.05), "chest": Vector3(0.03, 1, -0.02), "neck": Vector3(0.05, 1, 0.08), "arm": [Vector3(0.5, -0.8, 0.22), Vector3(0.62, -0.7, 0.1)], "fore": [Vector3(0.12, -0.2, 1), Vector3(0.35, 0.35, 0.9)]},
	"dhol2": {"spine": Vector3(0, 1, -0.02), "chest": Vector3(-0.03, 1, 0.03), "neck": Vector3(-0.04, 1, 0.1), "arm": [Vector3(0.62, -0.72, 0.15), Vector3(0.5, -0.8, 0.22)], "fore": [Vector3(0.45, 0.0, 0.9), Vector3(0.1, -0.15, 1)]},
	"pepa1": {"spine": Vector3(0, 1, -0.08), "chest": Vector3(0, 1, -0.06), "neck": Vector3(0, 1, -0.02), "arm": [Vector3(0.28, -0.42, 0.8), Vector3(0.28, -0.55, 0.75)], "fore": [Vector3(-0.5, 0.55, 0.5), Vector3(-0.55, 0.72, 0.4)]},
	"pepa2": {"spine": Vector3(0.05, 1, 0.02), "chest": Vector3(0.07, 1, 0.05), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.28, -0.5, 0.8), Vector3(0.28, -0.62, 0.75)], "fore": [Vector3(-0.5, 0.55, 0.5), Vector3(-0.55, 0.72, 0.4)]},
	"clap1": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.04), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.45, -0.6, 0.6), Vector3(0.45, -0.6, 0.6)], "fore": [Vector3(0.1, 0.45, 0.9), Vector3(0.1, 0.45, 0.9)]},
	"clap2": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.3, -0.65, 0.6), Vector3(0.3, -0.65, 0.6)], "fore": [Vector3(-0.52, 0.4, 0.8), Vector3(-0.52, 0.4, 0.8)]},
}
const LEGS := {
	"dip": {"thigh": [Vector3(0.14, -0.9, 0.4), Vector3(0.14, -0.94, 0.3)], "shin": [Vector3(0.0, -1, -0.38), Vector3(0.0, -1, -0.3)]},
	"dip2": {"thigh": [Vector3(0.14, -0.94, 0.3), Vector3(0.14, -0.9, 0.4)], "shin": [Vector3(0.0, -1, -0.3), Vector3(0.0, -1, -0.38)]},
}
## one step = BEAT seconds: the clips keep time with the drum
const BEAT := 0.48

var city: D29City
var there := false
var _who: Array = []       # [rig, clip]
var _sound: Array = []
var _t := 0.0

static var _lib: AnimationLibrary


static func b_(key: String) -> float:
	return float(Config.value("d29_bihu", key))


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		var b := BEAT
		for c: Array in [
			["sway", [["back1", "dip", 0], ["back1", "stand", 0], ["back2", "dip2", 0], ["back2", "stand", 0], ["back1", "dip", 0], ["back1", "stand", 0], ["back2", "dip2", 0], ["back2", "stand", 0], ["up1", "dip", -10], ["up1", "stand", -10], ["up2", "dip2", 10], ["up2", "stand", 10], ["up1", "dip", -10], ["up1", "stand", 0], ["up2", "dip2", 10], ["up2", "stand", 0]]],
			["men", [["up1", "dip", 12], ["up2", "stand", 0], ["up2", "dip2", -12], ["up1", "stand", 0], ["clap1", "dip", 0], ["clap2", "stand", 0], ["clap1", "dip2", 0], ["clap2", "stand", 0]]],
			["dhol", [["dhol1", "dip", 0], ["dhol2", "stand", 0], ["dhol1", "stand", 6], ["dhol2", "dip2", 0]]],
			["pepa", [["pepa1", "stand", 0], ["pepa2", "dip", 6], ["pepa1", "stand", 0], ["pepa2", "dip2", -6]]],
			["clap", [["clap1", "stand", 0], ["clap2", "stand", 0]]]]:
			var half := b / 2 if c[0] in ["dhol", "clap"] else b
			var keys := []
			for i in (c[1] as Array).size() + 1:
				var e: Array = c[1][i % (c[1] as Array).size()]
				var pose := (TOPS[e[0]] as Dictionary).duplicate()
				pose.merge(LEGS[e[1]] if LEGS.has(e[1]) else D20Capture.LEGS[e[1]])
				var named := "bihu_%s_%s" % [e[0], e[1]]
				D19Moves.extra[named] = pose
				keys.append([i * half, named, [0, e[2], 0]])
			_lib.add_animation(c[0], D19Moves._clip(rig, keys, true))
	D4Animations.more["bihu"] = _lib
	if not rig.anim.has_animation_library("bihu"):
		rig.anim.add_animation_library("bihu", _lib)


func begin(c: D29City, people: D29People) -> void:
	city = c
	var at := c.places.ring
	var z := (c.places.stage.origin - at).normalized() * -1.0      # towards those who watch
	z.y = 0.0
	z = z.normalized()
	var big := D29Stage.on()      # Draft 29.3: they dance up on the big stage
	if big:
		z = c.places.stage.basis.z
	var wide := 1.45 if big else 1.0
	var x := Vector3.UP.cross(z)
	var low := D19Detail.low()
	var women := int(b_("women_low" if low else "women"))
	var men := int(b_("men_low" if low else "men"))
	for i in women:
		var a := lerpf(-1.15, 1.15, i / maxf(women - 1, 1.0))
		await _one(people, "bihu_women", i, at + x * sin(a) * 4.6 * wide - z * (cos(a) * 4.6 - 2.2), z, "sway")
	for i in men:
		await _one(people, "bihu_men_dance", i, at + x * (i - (men - 1) / 2.0) * 1.7 * wide + z * (2.9 if big else 1.6), z if i % 2 else -z, "men")
	var band := c.places.stage
	var n := 2 if low else 4
	for i in n:
		var p := band * Vector3((i - (n - 1) / 2.0) * (2.6 if big else 1.9), D29Stage.UP + 0.6 if big else 1.1, -3.6 if big else 1.6)
		await _one(people, "bihu_men", men + i, p, band.basis.z, "dhol" if i < maxi(n - 1, 1) else "pepa")
	for e: Array in [["bihu_dhol", at + z * 0.5 + Vector3.UP * 1.4, "dhol_db"], ["bihu_pepa", band * Vector3(2.8, 2.7, 1.8), "pepa_db"]]:
		var s := AudioStreamPlayer3D.new()
		var w := load("res://audio/%s.wav" % e[0]) as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		s.stream = w
		s.volume_db = b_(e[2])
		s.unit_size = b_("loud")
		s.max_distance = b_("heard")
		s.attenuation_filter_cutoff_hz = 7000
		if AudioServer.get_bus_index("SFX") >= 0:
			s.bus = "SFX"
		s.position = e[1]
		add_child(s)
		_sound.append(s)
	_show(false)


func _one(people: D29People, list: String, i: int, p: Vector3, look: Vector3, clip: String) -> void:
	people.list_ = list
	var r := people.body(i)
	people.list_ = "gauhati"
	r.reparent(self, false)
	give(r)
	r.position = p
	r.rotation.y = D24People._yaw(look)
	r.play("bihu/" + clip)
	r.anim.seek(0.0, true)
	if clip in ["dhol", "pepa"]:
		_tool(r, clip)
	_who.append([r, clip])
	await get_tree().process_frame


## The drum hangs before him on a strap; the horn he holds to his lips.
func _tool(r: D4Rig, what: String) -> void:
	var g := D29Shapes.new().paints({"wood": Color(0.42, 0.2, 0.1, D24Boxes.WOOD), "skin": Color(0.78, 0.68, 0.52, 1), "red": Color(0.6, 0.12, 0.08, 1), "horn": Color(0.09, 0.08, 0.08, 1), "gold": Color(0.75, 0.55, 0.2, 1), "stick": Color(0.7, 0.55, 0.32, 1)})
	var chest: Node3D = r.joints["chest"]
	var neck := r._rest("Neck")
	var m: MeshInstance3D
	if what == "dhol":
		g.frame = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3.ZERO)
		g.turned("wood", Vector3(0, -0.29, 0), [[0.0, 0.0], [0.125, 0.0], [0.16, 0.16], [0.17, 0.3], [0.155, 0.44], [0.115, 0.58], [0.0, 0.58]], 16)
		for q: Array in [[-0.3, 0.13], [0.28, 0.12]]:
			g.turned("skin", Vector3(0, q[0], 0), [[0.0, 0.0], [q[1], 0.0], [q[1], 0.025], [0.0, 0.025]], 16)
		for k in 10:
			var a := TAU * k / 10
			var b := TAU * (k + 0.5) / 10
			g.bar("red", Vector3(cos(a) * 0.13, -0.27, sin(a) * 0.13), Vector3(cos(b) * 0.176, 0.0, sin(b) * 0.176), 0.009)
			g.bar("red", Vector3(cos(b) * 0.176, 0.0, sin(b) * 0.176), Vector3(cos(a) * 0.125, 0.27, sin(a) * 0.125), 0.009)
		g.frame = Transform3D()
		g.bar("red", Vector3(-0.2, 0.12, 0), Vector3(0.09, 0.42, -0.2), 0.035, 0.01)
		m = g.node(60.0, false)
		chest.add_child(m)
		m.transform = D29People.hang(r, "chest", neck + Vector3(0, -0.5, 0.3))
	else:
		var p := Vector3.ZERO
		var d := Vector3(0, -0.25, 1).normalized()
		for k in 9:
			var q := p + d * 0.06
			g.bar("gold" if k < 2 else "horn", p, q, 0.016 + k * 0.007)
			d = d.rotated(Vector3.RIGHT, -0.24)
			p = q
		m = g.node(60.0, false)
		chest.add_child(m)
		m.transform = D29People.hang(r, "chest", neck + Vector3(0, 0.115, 0.13))


func _show(yes: bool) -> void:
	there = yes
	for e: Array in _who:
		D19Street.sleep(e[0], not yes)
		if yes:
			(e[0] as D4Rig).play("bihu/" + str(e[1]))
	for s: AudioStreamPlayer3D in _sound:
		if yes:
			s.play()
		else:
			s.stop()


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or city == null or _sound.is_empty():
		return
	_t = 0.4
	var d := city.focus.distance_to(city.places.ring)
	if there != (d < b_("near") + (15.0 if there else 0.0)):
		_show(not there)

class_name D23Escape
extends D23Jailer
## Draft 23, event 2 "The Great Escape": the injections, the chase through the buildings, Arjun torn through the glass,
## the climb, the high roof, the crane, the slide over the glass roof, the glass hall, the canopies, Arjun's hand.
## The run is one long track (_ways, D23Track); every step (_beats) is a piece of it. Places: D23EscapePlace.
## Words, speed, switches: [d23_event2]. After event 1 (D22Story._end); alone: scenes/test/escape.tscn (F6).

const E := preload("res://scripts/draft23/d23_escape_place.gd")
const FRIENDS := {"a": 0, "v": 1, "s": 2, "k": 3}
const Y1 := D23EscapePlace.Y1
const YR := D23EscapePlace.YR
const YJ := D23EscapePlace.YJ
const YH := D23EscapePlace.YH
const YL := D23EscapePlace.YL
const YB := D23EscapePlace.YB
# Behind him (seconds) and beside him (metres).
const TURN := "ten/turnshot"   # only Player 1 turns round in the air
const HURT := 2.5   # seconds to get up slowly after a bad fall
const LAG := {"a": -0.42, "k": 0.36, "v": 0.7, "s": 1.05}
const BESIDE := {"a": 0.75, "k": -0.8, "v": 0.8, "s": -0.3}

var yard: D23EscapePlace
var way: D23Track          # Player 1
var way_a: D23Track        # Arjun, until he is taken
var way_f: D23Track        # the others in the dining hall
var hunt: D23Hunt          # the guards behind them
var _gore: D23Gore
var _rpg: D23Rpg
var solo: D23Track         # the way of Player 1 alone (steps gate .. burn)
var _from := Vector3.ZERO
var _tip := Vector3.ZERO
var _weird := false        # the light trails are on
var _aimed := Vector3.ZERO
var strange := 0.0         # the injection, 0 .. 1
var _to_strange := 0.0


var part0: D23Free          # part 0: Player 1 walks and frees the two himself (null = not now)


static func allowed() -> bool:
	return Config.has_value("d23_event2", "enabled") and bool(Config.value("d23_event2", "enabled"))


func _init() -> void:
	section = "d23_event2"


func _new_place() -> D23Place:
	yard = D23EscapePlace.new()
	return yard


func prepare() -> void:
	await super()
	cam.far = 900.0
	if D23Free.on():
		part0 = D23Free.new()
		add_child(part0)
		part0.build(self)
	_skip.pressed.disconnect(stop)
	_skip.pressed.connect(func() -> void:
		if part0 and part0.e and running and n < 0:
			part0.done()  # (only this part)
		else:
			stop())


## From the start: first the part he plays himself.
func play_from(named := "") -> void:
	if named == "" and part0:
		running = true
		n = -1
		_skip.visible = true
		part0.begin()
		await part0.finished
		if not running:
			return
	if part0:
		part0.queue_free()
		part0 = null
	super(named)




func _people() -> void:
	var tree := get_tree()
	var p := D4Rig.new()
	p.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"), false, Config.value("humanoid", "player_trouser_color"))
	add_man("p", p)
	D18Suit.wear(p)
	await D19Moves.prepare(p, tree)
	_ready_for_all(p)
	_hand = D19Moves.reach(p)
	for who: String in FRIENDS:
		var i: int = FRIENDS[who]
		var r := D4Rig.new()
		r.setup(HumanoidRig.Look.PLAYER, Config.value("d18_opening", "friend_shirts")[i], false, Config.value("d18_opening", "friend_trousers")[i])
		add_man(who, r)
		D18Suit.friend(r, i)
		_ready_for_all(r)
		await tree.process_frame
	for i in 7 if D23Hunt.on() else 4:
		var g := D22Guard._man(i % 4)
		add_man("g%d" % i if i < 4 else "h%d" % (i - 4), g)
		_ready_for_all(g)
		await tree.process_frame
	var b := Man.new()  # the camera can follow a bullet
	b.node = Node3D.new()
	b.node.add_child(MeshInstance3D.new())
	(b.node.get_child(0) as MeshInstance3D).mesh = _bullet()
	add_child(b.node)
	men["b"] = b
	var names: Dictionary = Config.value("d23_event2", "names")
	_rpg = D23Rpg.new()
	add_child(_rpg)
	_gore = D23Gore.new()
	add_child(_gore)
	_streaks()
	hunt = D23Hunt.new()
	add_child(hunt)
	hunt.make()
	for who: String in names:
		if men.has(who):
			(men[who] as Man).node.set_meta("said", names[who])


## Brass and copper, its tip towards -z, bigger than a real one: the camera flies right behind it.
static func _bullet() -> Mesh:
	var s := D18Shapes.new()
	s.cyl("brass", 0.017, 0.05, Vector3(0, 0, 0.012), "z", 14)
	s.cyl("dark", 0.0174, 0.004, Vector3(0, 0, 0.02), "z", 14)
	for k in 7:
		s.cyl("copper", 0.017 * sqrt(1.0 - pow(k / 7.0, 2.0)), 0.0065, Vector3(0, 0, -0.016 - k * 0.006), "z", 14)
	return s.mesh({"brass": D18Shapes.material(Color(0.75, 0.52, 0.2), 0.25, 0.7, 0.25), "copper": D18Shapes.material(Color(0.7, 0.33, 0.17), 0.25, 0.7, 0.25), "dark": D18Shapes.material(Color(0.2, 0.12, 0.05), 0.5)})


## The light trails of the suits, from the moment on when he is parted from the others.
func _streaks() -> void:
	if not bool(Config.value("d23_event2", "streaks")):
		return
	var suits: Array = Config.value("d19_friends", "suits")
	for who: String in ["p", "a", "k", "v", "s"]:
		var m: Man = men[who]
		var s := D22Streak.on(self, m.rig, func() -> bool: return _weird and m.node.visible, E._e("streak_light"), 0.06)
		s.name = "Streak_" + who
		if who != "p":  # (Player 1 has the navy blue of [d22_streak])
			var c: Color = suits[["a", "v", "s", "k"].find(who)]
			(s.material_override as ShaderMaterial).set_shader_parameter("colour", Color.from_hsv(c.h, c.s, maxf(c.v, 0.62)))


func _ready_for_all(r: D4Rig) -> void:
	_moves(r)
	D23Moves10.give(r)
	D20Capture._give_pistol(r)
	_gun(r).mesh = D22Pistol.mesh()
	D22Hands.give(r)


# --- the one long way ---------------------------------------------------------------------------------------------------------

func _ways() -> void:
	var fast := E._e("speed")
	var after := E._e("speed_after")
	var body: D4Rig = (men["p"] as Man).rig
	way = D23Track.new(v(0, 0, 5.2), _hand, body)
	way_a = D23Track.new(v(0, 0, 5.2), _hand, body)
	way_f = D23Track.new(v(0, 0, 5.2), _hand, body)
	for w: D23Track in [way, way_a, way_f]:
		w.speed = fast
		w.run(1.0)
		w.mark("smash")
		w.run(-7.6)
		w.mark("door")
		w.go(v(0, 0, -11.6), 0.5, "pk/crash", 0.12)
		w.over("kong", -14.9, 0.85)
		w.over("vault", -19.3, 0.8, 0.8)
		w.dive_roll(E.DIVE)
		w.run(-29.7)
		w.mark("window")
		w.leap(v(0, 0, -37.2), 0.72, "pk/crash", 12.0)
		w.event("land", 1.0)
		w.roll()
		w.run(-44.6)
		w.mark("door2")
		w.go(v(0, 0, -48.6), 0.48, "pk/crash", 0.12)
		w.run(-50.0)
		w.mark("stop")
		if w == way:
			w.run(-53.5)
			w.mark("draw")
			w.go(v(0.3, 0, -62.0), 0.9, "jl/runaim", 0.0, 0.0)
		w.run(-73.0, 0.0)
		w.mark("dine")
	# Player 1: up on the long table, along it, both feet into a guard.
	way.run(-82.5, 0.1)
	way.mark("table")
	way.event("off", 0.5)
	way.go(v(0.1, E.TABLE_Y, -85.0), 0.34, "pk/stepon", 0.3, 0.8)
	way.event("hand", 0.4)
	way.run(-95.8)
	way.mark("kick")
	way.event("off", 0.5)
	way.go(v(0.1, 0, -103.0), 0.76, "jl/dropkick", 0.12)
	way.event("land", 1.0)
	way.run(-107.0, 0.5)
	way.run(-111.0, 0.0)
	# Arjun: a turning knee, then the same kick from his own table.
	way_a.run(-80.4, 3.2)
	way_a.mark("knee")
	way_a.go(v(3.2, 0, -86.2), 0.7, "pk/spinkick", 0.4)
	way_a.run(-89.3)
	way_a.go(v(3.2, E.TABLE_Y, -91.9), 0.34, "pk/stepon", 0.3, 0.8)
	way_a.run(-97.0)
	way_a.mark("kick")
	way_a.go(v(3.2, 0, -104.2), 0.76, "jl/dropkick", 0.12)
	way_a.run(-111.0, 0.6)
	way_f.run(-111.0)
	way.mark("taken")
	way.run(-136.7)
	way.mark("lab")
	way.leap(v(0, 0, -145.4), 0.84)
	way.event("land", 0.9)
	way.go(v(0, 0, -147.4), 0.28, "pk/recover")
	way.over("kong", E.BENCHES[0], 0.85)
	way.dash_bomb(E.BENCHES[1], 0.85)
	way.over("vault", E.BENCHES[2], 0.85)
	way.over("kong", E.BENCHES[3], 0.85)
	way.over("slide", E.BENCHES[4], 0.85)
	way.roll_bomb(E.BENCHES[5], 0.85, 1.5)
	way.run(-192.2)
	way.mark("strange")
	way.run(-198.8)
	way.mark("edge")
	way.trapdoor(v(0, Y1, -209.0), 1.5)
	way.speed = after
	way.run(-215.0)
	way.mark("dodge")
	way.go(v(0, Y1, -223.6), 1.0, "jl/runaim", 0.0, 0.0)
	way.mark("slip")
	way.go(v(0, Y1, -227.8), 0.55, "jl/dodge")
	way.mark("clock")
	way.go(v(0, Y1, -229.2), 0.16, "jl/runaim", 0.0, 0.0)
	way.event("off", 0.6)
	way.go(v(0, Y1 + 0.75, -231.6), 0.44, "ten/clockshot", 0.2, 1.39)
	way.event("whoosh")
	way.go(v(0, Y1, -236.8), 0.95, "", 0.45)
	way.event("land", 1.6, -0.1)
	way.roll()
	way.run(-243.0)
	way.mark("shaft")
	way.up_wall(v(0, E.Y2, -250.0))
	way.up_shaft(v(0, E.Y3, -254.0), 1.5, E.Y2 + 1.35, 1.72, 4, -252.7)
	way.mark("high")
	way.giant(E.GIANT, v(0, E.Y3, -263.6))
	way.up_wall(v(0, E.Y4, -272.0))
	way.run(-274.0)
	way.mark("balcony")
	way.run(-281.5)
	way.event("off", 0.6)
	way.go(v(0, E.Y4 + 0.9, -284.05), 0.27, "pk/stepon", 0.1, 0.7)
	way.leap(way.hang(v(0, 11.5, -290.74)) + v(0, 0.12, 0), 0.86, "pk/leap")
	way.event("catch", 1.4)
	way.go(way.hang(v(0, 11.5, -290.74)), 0.3, "pk/grab")
	way.hop(v(0, 14.7, -290.74))
	way.hop(v(0, 17.9, -290.74))
	way.mark("front")
	way.jump_to(way.hang(v(0, 27.5, -290.74)))
	way.hop(v(0, 30.7, -290.74))
	way.hop(v(0, YR, -290.74))
	way.event("grunt")
	way._pull(v(0, YR, -290.74), 0.75)
	way.mark("roof")
	way.go(v(0, YR, -293.4), 0.9, "walk", 0.0, 0.0, 1.6)
	way.wait(3.4, "jl/stand")
	way.mark("away")
	way.over("hurdle", -314.1, 0.45, 0.3)
	way.run(-328.0)
	way.mark("crane")
	way.kong_gainer(-335.8, E.WALL_H, v(0, YJ, -342.4), 1.45)
	way.event("iron", 1.5)
	way.roll(3.0)
	way.run(-369.8)
	way.mark("hole")
	way.swing180(v(0, YJ + E.BAR_H, E.BARS[0]), v(0, YJ + E.BAR_H, E.BARS[1]), v(0, YJ, -379.0))
	way.run(E.HOLE2[0] + 0.9)
	way.mark("hole2")
	way.leap(v(0, YJ, E.HOLE2[1] - 1.5), 0.8, "pk/frontflip")
	way.event("iron", 1.3)
	way.run(-401.4)
	way.mark("under")
	way.go(v(0, YJ, -407.2), 0.66, "jl/slide")
	way.run(-412.0)
	way.mark("tip")
	way.run(-423.2)
	way.mark("off_crane")
	way.koala(v(0, E.YS, E.POLE), E.YS + 5.2)
	way.run(-437.6, 0.9)
	way.mark("slide")
	var lean := -rad_to_deg(atan2(E.YS - E.YE, 20.0))
	way.run(-439.9)
	way.go(v(0.9, E.YS - 0.2, -440.6), 0.1, "jl/skate", 0.0, 0.0, 1.0, lean)
	way.event("slide")
	way.go(v(0.9, lerpf(E.YS, E.YE, 0.62), -452.4), 1.0, "", 0.0, 0.0, 1.0, lean)
	way.mark("launch")
	way.go(v(0.9, E.YE + 0.03, E.SLOPE[1]), 0.52, "", 0.0, 0.0, 1.0, lean)
	for k in 6:  # round the bent edge and up
		var on: Array = E.lip((k + 1) / 6.0)
		if k == 4:
			way.play("pk/gather", 0.13)
		way.go(v(0.9, 0.04, 0) + on[0], 0.065, "", 0.0, 0.0, 1.0, on[1])
	way.event("off", 1.6)
	way.mark("fly")
	way.play("jl/soar", 2.4)
	way.marks["back"] = way.t + 0.12
	way.clips.append([way.t + 0.12, TURN, 1.8, 1.0])
	way.clips.append([way.t + 1.92, "ten/vortex2", 1.98, 1.0])
	way.go(v(0.9, E.YC, -510.0), 3.9, "", 17.0)
	way.marks["glass"] = way.t - 0.4
	way.mark("break")
	way.go(v(0.9, YH, -513.6), 0.56, "jl/trip", 0.35)
	way.event("land", 2.0)
	way.go(v(0.9, YH, -514.9), 0.5, "jl/crushed", 0.0, 0.0)
	way.wait(0.55)
	way.mark("fence")
	way.go(v(0.9, YH, -515.1), HURT, "jl/hurtup")
	way.run(-518.0)
	way.mark("tackle")
	way.go(v(0.9, YH + 1.1, -520.7), 0.36, "jl/leaptackle", 0.12, 1.42)
	way.event("blow", 1.3)
	way.go(v(0.9, YH + 1.72, -522.3), 0.2)
	way.go(v(0.9, YL + 0.3, -526.4), 0.86, "", 1.0)
	way.event("land", 2.2)
	way.wait(0.75, "jl/clasp")
	way.mark("lounge")
	way.go(v(0.9, YL, -527.4), HURT, "jl/hurtup")
	way.over("kong", -533.0, 0.85)
	way.over("slide", -539.5, 0.82)
	way.run(-545.4)
	way.mark("front_glass")
	way.go(v(0.9, YL + 0.75, -548.0), 0.26, "pk/crashout", 0.1, 0.5)
	way.mark("canopy")
	way.play("pk/plunge", 1.25)
	way.go(v(0.9, YB + 5.2, -556.2), 1.35, "", 4.0)
	way.event("cloth", 1.3)
	way.go(v(0.9, YB + 2.9, -557.6), 0.26, "jl/onback", 0.0, 0.62)
	way.event("cloth", 1.2)
	way.go(v(0.9, YB, -559.4), 0.36)
	way.event("land", 1.8)
	way.play("jl/flatback", 0.9)
	way.wait(0.95)
	way.go(v(0.9, YB, -560.2), HURT, "jl/hurtback")
	way.speed = 4.0
	way.go(v(0.9, YB, -565.6), 1.3, D23Track.RUN, 0.0, 0.0, 0.75)
	way.play("jl/stand")
	way.mark("end")


## Kiran and the five syringes: each one goes to the arm of the next, in, empty, away.
const JABS := [["v", 5.0], ["s", 6.05], ["p", 7.1], ["a", 8.15], ["k", 9.2]]

func _injects(t_: float) -> void:
	var i := 0
	while i < 4 and t_ > float(JABS[i][1]) + 0.42:
		i += 1
	var whom: String = JABS[i][0]
	var at_: float = JABS[i][1]
	var gone := clampi(int(t_ > 3.0) + (i if t_ > 3.0 else 0), 0, 5)
	if t_ < 3.6 or t_ > 9.9:
		yard.needle(Vector3.INF, Vector3.FORWARD, 1.0, 5 if t_ > 9.9 else gone, 5 if t_ > 9.9 else 0)
		return
	var k: Man = men["k"]
	var target := Vector3.INF
	for side: String in ["Left"] if whom == "k" else ["Left", "Right"]:  # the upper arm nearer to him, on its outside
		var a := b_at(whom, side + "Arm").lerp(b_at(whom, side + "ForeArm"), 0.5 if whom != "k" else 0.75)
		if target == Vector3.INF or a.distance_to(k.node.position) < target.distance_to(k.node.position):
			target = a
	var hand := b_at("k", "RightHand")
	hand += (hand - b_at("k", "RightForeArm")).normalized() * 0.08
	var way_ := (target - hand).normalized()
	var in_ := smoothstep(at_ - 0.2, at_, t_) - smoothstep(at_ + 0.3, at_ + 0.42, t_)
	var off := target - way_ * lerpf(0.44, 0.335, in_) - hand  # so far from him that the needle just goes in
	if whom != "k":
		var near := smoothstep(at_ - 0.55, at_ - 0.15, t_) - smoothstep(at_ + 0.32, at_ + 0.5, t_)
		k.node.position += v(off.x, 0, off.z).limit_length(0.6) * near
		hand += v(off.x, 0, off.z).limit_length(0.6) * near
		way_ = (target - hand).normalized()
	if target.distance_to(hand) > 0.8:  # not there yet: along his forearm
		way_ = (hand - b_at("k", "RightForeArm")).normalized().slerp(way_, 0.35).normalized()
	yard.needle(hand + way_ * 0.07, way_, 1.0 - smoothstep(at_, at_ + 0.28, t_), gone, i)


## Alone through the hallway, out of it, through the burning rooms to the glass hall. quick: after the landing.
const LEAP := 1.95   # seconds in the air
const APART := {"a": [0.5, 5.2], "k": [0.72, 6.8], "v": [0.95, 5.6], "s": [1.18, 7.1]}   # seconds after him, and where in x they leap

func _alone(quick: float) -> D23Track:
	var w := D23Track.new(v(0, 0, -4.0), _hand, (men["p"] as Man).rig)
	w.speed = E._e("speed")
	w.mark("gate")
	w.run(-22.0)
	w.mark("rpg")
	w.run(E.EDGE + 0.5)
	w.mark("rocket")
	w.event("off", 1.3)
	w.play("jl/soar", 1.9)
	w.clips.append([w.t + 0.02, TURN, 1.7, 1.0])
	w.clips.append([w.t + LEAP - 0.26, "ten/divein", 0.26, 1.0])
	w.go(v(0, 0, -75.6), LEAP, "", 2.0)
	w.event("land", 2.4)
	w.roll()
	w.mark("burn")
	w.speed = quick
	w.over("kong", E.BURNING[0], 0.85)
	w.over("slide", E.BURNING[1], 0.82)
	w.over("vault", E.BURNING[2], 0.82, 0.8)
	w.run(-111.0)
	w.mark("taken")
	return w


func _rocket_beats() -> Array:
	var out: Array = []
	solo = _alone(E._e("speed"))
	var quick := 0.0
	var others_ := {}
	for q: String in APART:  # each of them just so fast that he is where the next step begins
		quick = E._e("speed")
		others_[q] = _alone(quick)
		while quick < 15.0 and (others_[q] as D23Track).when("taken") + float(APART[q][0]) > solo.when("taken") + float(LAG[q]):
			quick += 0.2
			others_[q] = _alone(quick)
	var run := D23Track.RUN
	var main := way
	way = solo
	var rest_ := {}
	for q: String in ["a", "k", "v", "s"]:
		rest_[q] = [others_[q], APART[q][0], [[1000, APART[q][1]], [-60, APART[q][1]], [-76, APART[q][1] - 1.2], [-83.0, {"a": 3.0, "k": 1.7, "v": 1.0, "s": 2.4}[q]], [-100, {"a": 1.4, "k": 0.9, "v": -0.8, "s": 1.6}[q]], [-109, BESIDE[q]]]]

	# 5a. A grate comes down between him and the others.
	var held := {}
	for q: String in ["a", "k", "v", "s"]:
		var x: float = {"a": 0.75, "k": -0.7, "v": 1.05, "s": -0.1}[q]
		var z: float = {"a": -11.9, "k": -12.2, "v": -10.9, "s": -10.8}[q]
		held[q] = {"path": [[0, v(x, 0, z + 14.0)], [1.35, v(x, 0, z)]], "clips": [[0, run, 0, 1.68], [1.32, "jl/grip" if q == "k" else ("jl/speak" if q == "a" else "jl/stand"), 0, 1.4]]}
	var falls := 0.75
	out.append(_chase("gate", "gate", "rpg", ["solo"], {"alone": true, "men": held,
		"cam": [[0, "z", [v(0.4, 1.5, 3.3), v(0, 0.9, -5), 72, 3], [v(-0.2, 1.5, 3.2), v(0, 0.9, -5), 72, -3]],
			[0.6, "", [v(1.2, 1.25, -18.0), v(-0.2, 1.3, -11.0), 62, -5], [v(1.15, 1.3, -16.4), v(-0.25, 1.3, -11.0), 48, 3]]],
		"slow": [[0.75, 1.0, 0.3], [1.45, 1.92, 0.24]],
		"do": [[falls, cue("door_slam", 0.8)], [falls + 0.59, func() -> void:
				_weird = true
				bump(1.4, v(0, 0, E.GRATE_Z), 1.2)
				AudioCues.play("door_slam", 0.5)
				AudioCues.play("pk_land_heavy", 0.7)
				place.spark(v(0, 0.1, E.GRATE_Z), true)], [1.42, line("split")], [1.6, func() -> void: place.spark(Vector3.ZERO, false)]],
		"each": func(t_: float) -> void: yard.grate(t_ - falls)}))

	# 5b. One comes out of a side room with an RPG on his shoulder, and after him. At the end: JUMP.
	var end := solo.when("rocket") - solo.when("rpg")
	out.append(_chase("rpg", "rpg", "rocket", ["solo", "gap"], {"alone": true,
		"men": {"g1": {"path": [[0, v(-4.0, 0, -27.0), -90], [0.75, v(-4.0, 0, -27.0), -90], [1.25, v(-0.9, 0, -27.1), -60], [1.55, v(0.1, 0, -28.6), 0], [end, v(0.1, 0, -51.5), 0]], "clips": [[0, "jl/rpgaim"], [0.7, "jl/rpgrun"]]}},
		"cam": [[0, "z", [v(0.4, 1.5, 3.3), v(0, 0.9, -5), 72, 3], [v(0.0, 1.45, 3.1), v(0, 0.9, -5), 72, -2]],
			[0.85, "", [v(1.15, 1.2, -31.6), v(-1.4, 1.35, -27.0), 60, -6], [v(0.9, 1.1, -32.4), v(-0.1, 1.35, -28.0), 52, 4]],
			[1.75, "z", [v(-0.75, 1.35, -2.9), v(0.1, 1.2, 4.0), 62, 4], [v(-0.6, 1.3, -2.5), v(0.1, 1.2, 4.0), 56, -3]],
			[2.6, "z", [v(0.3, 1.5, 3.3), v(0, 0.9, -5), 74, -3], [v(0.0, 1.6, 3.4), v(0, 0.7, -5), 76, 2]]],
		"slow": [[1.05, 1.5, 0.45]],
		"do": [[0.8, cue("door_slam", 0.8)], [1.1, line("where")], [1.75, cue("intro_heartbeat")], [1.95, line("rpg")]],
		"each": func(t_: float) -> void: _shoulders(0.0),
		"ask": [end - 0.14, "JUMP", 2.0]}))

	# 5c. In the air: round, SHOOT. Both fire at once. The rocket goes under his back into the house ahead; the others leap from theirs.
	var fire := 0.5
	var hit_ := fire + 0.13
	var boom := fire + 0.6
	var there := v(0.1, 0, -55.3)
	var into := v(0.6, 3.3, -72.0)
	out.append(_chase("rocket", "rocket", "burn", ["solo", "gap", "fire"], {"alone": true,
		"men": {"g1": {"path": [[0, v(0.1, 0, -51.5), 0], [0.38, there, 0], [hit_ + 0.12, there, 0], [hit_ + 0.6, there + v(0, 0, 0.55), 0]], "clips": [[0, "jl/rpgrun"], [0.36, "jl/rpgaim"], [hit_, "jl/headshot", 0.85]]}},
		"cam": [[0, "p", [v(0, 1.6, 3.4), v(0, 0.6, -6), 76, 2], [v(0.0, 1.5, 2.1), v(0, 0.8, -4), 78, 0]],
			[0.2, "p", [v(0.0, 1.5, 2.1), v(0, 0.8, -4), 78, 0], [v(0.3, 1.6, 2.5), v(-0.2, 0.7, -4), 66, -4], 0.0, 150.0],
			[0.4, "p", [v(0.3, 1.6, 2.5), v(-0.2, 0.7, -4), 66, -4], [v(0.3, 1.5, 2.9), v(-0.2, 0.75, -5), 56, 2], 150.0, 164.0],
			[fire + 0.012, "b", [v(0.16, 0.1, -0.62), v(0, -0.02, 3), 56, 0], [v(0.12, 0.07, -0.42), v(0, 0, 3), 44, 8]],
			[hit_ - 0.012, "", [there + v(-1.35, 1.74, -0.5), there + v(0.05, 1.66, 0.1), 46, -3], [there + v(-1.4, 1.7, 0.1), there + v(0.05, 1.55, 0.35), 52, 3]],
			[hit_ + 0.075, "p", [v(3.3, 0.35, -1.3), v(0.1, 1.0, 0.5), 60, -6], [v(3.0, 0.75, -1.9), v(0, 0.75, -0.6), 64, 5]],
			[boom - 0.045, "p", [v(-1.7, 1.75, 4.6), v(1.7, 0.7, -6), 76, 5], [v(-0.9, 1.9, 4.0), v(1.2, 0.3, -6), 76, -3]],
			[boom + 0.26, "", [v(9.8, 1.2, -67.6), v(5.4, 2.1, -60.0), 62, -6], [v(9.2, 1.7, -69.8), v(5.4, 2.1, -61.8), 62, 3]],  # the others, out of their own hallway
			[boom + 0.66, "p", [v(-0.5, 1.8, 3.9), v(0.6, 0.4, -6), 76, -3], [v(0.2, 1.7, 3.5), v(0.2, 0.6, -6), 74, 2]]],
		"fx": [[0, 2.0, 0.6, 0.8]],
		"slow": [[0.04, 0.36, 0.5], [0.36, fire + 0.012, 0.25], [fire + 0.012, hit_ - 0.012, 0.13], [hit_ - 0.012, hit_ + 0.012, 0.05], [hit_ + 0.012, hit_ + 0.075, 0.075], [hit_ + 0.075, boom - 0.045, 0.2], [boom - 0.045, boom + 0.26, 0.3], [boom + 0.26, boom + 0.66, 0.34]],
		"do": [[0.2, cue("blade_take", 1.2)], [fire, func() -> void: shot("p", _eye("g1", false, 0.0)); bump(0.6)],
			[fire + 0.02, func() -> void:
				_rpg.puff(_tip, (into - _tip).normalized())
				AudioCues.play("car_crash_2", 1.2)
				AudioCues.play("dash_whoosh", 0.45)],
			[hit_, func() -> void:
				bump(0.8, Vector3.INF)
				AudioCues.play("fin_punch_crunch", 0.8)
				AudioCues.play("heavy_hit", 0.7)
				_gore.headshot((men["g1"] as Man).rig, _eye("g1", false, 0.0), _eye("g1", true, 0.0), (_eye("g1", false, 0.0) - _from).normalized(), 0.0)],
			[hit_ + 0.09, cue("near_miss", 0.6)],
			[boom, func() -> void:
				_rpg.blast(into, v(0, 0, 1))
				bump(2.2, into, 2.2, 5.0)
				rush.chips(into, "stone", 2.0)
				for pitch: float in [0.35, 0.55]:
					AudioCues.play("car_crash_2", pitch)
				AudioCues.play("pool_boom", 0.7)
				AudioCues.play("wood_break", 0.5)]],
		"each": func(t_: float) -> void:
			yard.glass("rocket", t_ - boom, 0.0)
			_shoulders(t_ - hit_, t_ < fire + 0.02)
			if t_ < fire:
				_from = b_at("p", "RightHand")
			if t_ < fire + 0.02:
				_tip = _rpg.tip()
			var w := (t_ - fire - 0.02) / (boom - fire - 0.02)
			_rpg.fly(_tip.lerp(into, w) if w >= 0.0 and w < 1.0 else Vector3.INF, into - _tip)
			if t_ < hit_:
				_aimed = _eye("g1", false, 0.0)
			var b: Man = men["b"]
			b.node.visible = t_ > fire and t_ < hit_ + 0.1
			b.node.position = _from.lerp(_aimed, clampf((t_ - fire) / (hit_ - fire), 0.0, 1.0)) + (_aimed - _from).normalized() * maxf(t_ - hit_, 0.0) * 14.0
			b.node.look_at_from_position(b.node.position + position, to_global(b.node.position + _aimed - _from)),
		"ask": [0.33, "SHOOT", 2.0]}, rest_))

	# 5d. Over what burns, to the door at the end: there the hallway with the glass begins.
	var since := solo.when("burn") - solo.when("rocket") - boom
	var sl := solo.passes(E.BURNING[1] + 1.2) - solo.when("burn")
	out.append(_chase("burn", "burn", "taken", ["gap", "fire", "glass"], {"alone": true,
		"cam": [[0, "p", [v(-0.9, 1.3, 3.2), v(1.2, 0.8, -5), 72, 3], [v(-0.4, 1.4, 3.3), v(0.6, 0.8, -5), 72, -3]],
			[sl - 0.3, "p", [v(-0.4, 1.4, 3.3), v(0.6, 0.8, -5), 72, -3], [v(-1.7, 0.95, 1.7), v(0.4, 0.75, -1.4), 70, 7]],
			[sl + 0.42, "z", [v(-1.7, 1.75, -4.4), v(1.3, 0.75, 4), 64, 5], [v(-1.3, 1.6, -3.4), v(1.2, 0.8, 4), 58, -3]],  # all five over the fire
			[sl + 1.05, "z", [v(-0.4, 1.4, 3.3), v(0.2, 0.8, -5), 72, 3], [v(-0.6, 1.5, 3.2), v(0.2, 0.9, -5), 70, 0]]],
		"slow": [[sl + 0.05, sl + 0.24, 0.4], [sl + 0.42, sl + 0.9, 0.5]],
		"do": [[0.35, line("was")], [2.3, line("dont")]],
		"each": func(t_: float) -> void: yard.glass("rocket", since + t_, 0.0)}, rest_))
	way = main
	return out


## The launcher on the shoulder of him with the RPG; since the shot in his head (above 0) it falls.
func _shoulders(since: float, loaded := true) -> void:
	_gun((men["g1"] as Man).rig).visible = false
	if since > 0.0:
		_rpg.launcher.position += v(0.1, -1.0, 0.25) * minf(since, 0.4) * 0.06 / maxf(Engine.time_scale, 0.05) * Engine.time_scale
		_rpg.launcher.position.y = maxf(_rpg.launcher.position.y, 0.08)
		_rpg.launcher.rotation.x = lerpf(_rpg.launcher.rotation.x, 0.5 if _rpg.launcher.position.y > 0.3 else 0.0, 0.06)
		return
	var way_ := v(sin(men["g1"].node.rotation.y) * -1.0, 0.1, -cos(men["g1"].node.rotation.y))
	_rpg.hold(b_at("g1", "RightArm") + v(0, 0.13, 0), way_, loaded)


# --- the steps out of it --------------------------------------------------------------------------------------------------------

## Everybody on the way from mark to mark. who: {name: [track, seconds behind, lane]}
func _chase(named: String, from: String, to: String, sets: Array, more: Dictionary, who := {}) -> Dictionary:
	var t0 := way.when(from)
	var secs := way.when(to) - t0
	var crowd := {"p": way.slice(t0)}
	for q: String in who:
		crowd[q] = (who[q][0] as D23Track).slice(t0 + float(who[q][3]) if (who[q] as Array).size() > 3 else t0, who[q][1], who[q][2])
	for q: String in crowd:
		if q != "p":
			crowd[q]["clips"] = (crowd[q]["clips"] as Array).filter(func(c: Array) -> bool: return c[1] != TURN).map(func(c: Array) -> Array: return [c[0], "ten/vortex"] + c.slice(2) if c[1] == "ten/vortex2" else c)
	crowd.merge(more.get("men", {}), true)
	var guns: Array = more.get("guns", [])
	if D23Hunt.on() and not more.get("alone", false):
		var more_ := hunt.crowd(t0, named)
		crowd.merge(more_)
		guns = guns + more_.keys()
	var must: Array = []  # RUN has to be held where he runs
	for i in way.clips.size():
		if way.clips[i][1] == D23Track.RUN:
			var a := float(way.clips[i][0]) - t0 + 0.05
			var z := (float(way.clips[i + 1][0]) if i + 1 < way.clips.size() else way.t) - t0
			if z > 0.05 and a < secs and z - a > 0.1:
				must.append([maxf(a, 0.0), minf(z, secs)])
	var does: Array = more.get("do", [])
	for e: Array in way.events:
		var at_ := float(e[0]) - t0
		if at_ >= 0.0 and at_ < secs:
			does.append([at_, _felt.bind(e[1], e[2])])
	does.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out := {"name": named, "secs": secs, "sets": sets, "run": must, "men": crowd, "do": does, "guns": guns if D23Hunt.on() else []}
	for k: String in more:
		if not out.has(k):
			out[k] = more[k]
	return out


## What one hears and feels of a move.
func _felt(kind: String, power: float) -> void:
	var here := at("p")
	match kind:
		"land":
			bump(power, here, 0.5 + 0.45 * power, 3.0 if power > 1.9 else 0.0)
			AudioCues.play("pk_land_heavy" if power >= 0.8 else "pk_land", randf_range(0.9, 1.02))
			if power >= 1.0:
				AudioCues.play("grab_grunt", 0.85)
				rush.chips(here, "stone", 0.4 + 0.3 * power)
		"iron":
			bump(power, here, 0.5)
			AudioCues.play("pk_land_heavy", 0.9)
			AudioCues.play("door_slam", 1.5)
			place.spark(here, true)
			get_tree().create_timer(0.12).timeout.connect(func() -> void: place.sparks.emitting = false)
		"blow":
			bump(power, here + v(0, 0.8, 0), 0.6)
			AudioCues.play("heavy_hit")
			AudioCues.play("driver_yell", 1.0)
		"cloth":
			bump(power, here, 0.9)
			AudioCues.play("cloth_change", 0.6)
			AudioCues.play("wood_break_light", 0.8)
			AudioCues.play("hit_cloth", 0.7)
			rush.chips(here, "wood", 0.7)
		"kick":
			bump(0.45 * power / 0.55, here, 0.5)
			rush.chips(here, "stone", 0.35, true)
			AudioCues.play("pk_land", randf_range(0.85, 1.1))
		"off":
			bump(power, here, 0.6)
			AudioCues.play("dash_whoosh", randf_range(0.85, 1.05))
		"hand":
			bump(power)
			AudioCues.play("pk_catch", randf_range(0.95, 1.1))
		"catch":
			bump(power)
			AudioCues.play("pk_catch", 0.9)
			AudioCues.play("climb_grunt", randf_range(0.85, 1.0))
			rush.chips(b_at("p", "RightHand"), "stone", 0.3, true)
		"whoosh": AudioCues.play("dash_whoosh", randf_range(0.95, 1.2))
		"grunt": AudioCues.play("climb_grunt", 0.95)
		"roll": AudioCues.play("pk_roll")
		"slide":
			bump(0.8, here, 0.6)
			AudioCues.play("cloth_change", 1.1)


func _crash_door() -> void:
	bump(1.1, at("p") + v(0, 0.4, -1.4), 1.0)
	AudioCues.play("door_slam", 0.7)
	AudioCues.play("door_break", 0.85)
	rush.chips(at("p") + v(0, 1.2, -1.6), "wood", 1.0)


func _smash(power: float, pitch := 0.6) -> Callable:
	return func() -> void:
		bump(power, Vector3.INF)
		AudioCues.play("glass_break", pitch)
		AudioCues.play("glass_break", pitch * 1.5)


## A guard goes down: when, hit at the head or the body.
func _down(who: String, named := "heavy_hit") -> Callable:
	return func() -> void:
		bump(0.7, at(who), 0.6)
		AudioCues.play(named, randf_range(0.9, 1.1))
		AudioCues.play("driver_hurt" if randf() < 0.5 else "driver_yell", randf_range(1.0, 1.12))


func _fire(who: String, whom: String, named: String) -> Callable:
	return func() -> void:
		shot(who, b_at(whom, named))
		var to := bone(whom, named)
		D22Wounds.hit((men[whom] as Man).rig, "head" if named == "Head" else "chest", to, to - bone(who, "RightHand"))


## His right eye, and the back of his head behind it.
func _eye(who: String, back := false, side := 0.05) -> Vector3:
	var head: Node3D = (men[who] as Man).rig.joints["head"]
	return to_local(head.global_transform * (Vector3(side * 0.6, 0.12, -0.135) if back else Vector3(side, 0.13, 0.12)))


## The way is rounded off a little everywhere, so that no move starts or ends with a jerk.
func _walk(m: Man, path: Array, at_: float) -> void:
	super(m, path, at_)
	var soft := E._e("soft")
	if soft <= 0.0:
		return
	var here := m.node.position
	var turn := m.node.rotation
	super(m, path, at_ - soft)
	var a := m.node.position
	super(m, path, at_ + soft)
	var z := m.node.position
	m.node.rotation = turn
	m.node.position = here if a.distance_to(here) > 1.2 or z.distance_to(here) > 1.2 else (a + here * 2.0 + z) / 4.0


## Through moments: [[t, place], ...] as one round curve.
static func _curve(keys: Array, at_: float) -> Vector3:
	var i := 0
	while i < keys.size() - 2 and at_ >= float(keys[i + 1][0]):
		i += 1
	var from := float(keys[i][0])
	var long := float(keys[i + 1][0]) - from
	var a: Array = keys[maxi(i - 1, 0)]
	var z: Array = keys[mini(i + 2, keys.size() - 1)]
	return (keys[i][1] as Vector3).cubic_interpolate_in_time(keys[i + 1][1], a[1], z[1], clampf((at_ - from) / long, 0.0, 1.0),
			long, float(a[0]) - from if i > 0 else -long, float(z[0]) - from if i + 2 < keys.size() else long * 2.0)


## Stands there from `at_`, falls at `t_`.
static func _falls(place_: Vector3, t_: float, back := 1.3, yaw := HALF, before := "pal/aim2") -> Dictionary:
	return {"path": [[0, place_, yaw], [t_, place_, yaw, 0.15], [t_ + 0.42, place_ + v(0, 0, -back), yaw]], "clips": [[0, before], [t_, "jl/tackled", 0.42], [t_ + 0.42, "jl/flatback"]]}


func _sets(which: Array) -> void:
	_gore.tidy()
	_rpg.tidy()
	_weird = false  # from the moment the gate has parted them on (step "gate" itself: see there)
	for k in n:
		if beats[k]["name"] == ("gate" if D23Rpg.on() else "dine"):
			_weird = true
	for who: String in men:
		var one: D4Rig = (men[who] as Man).rig
		if one:
			D22Wounds.clear(one)
	(men["g3"] as Man).rig.scale = Vector3.ONE * (E._e("brute") if now() == "taken" else 1.0)
	yard.show_rooms(which)
	yard.rest()
	yard.moon.visible = which.has("city")
	var out := which.has("city") or which.has("gap")
	cam.environment.background_color = Config.value("d23_event2", "night") if out else Color(0.012, 0.018, 0.04)
	cam.environment.fog_light_color = cam.environment.background_color
	cam.environment.ambient_light_energy = E._e("ambient_out") if out else D23Jailer._p("ambient")
	cam.environment.fog_density = 0.0022 if which.has("city") else 0.011
	var i := n
	var step := func(named: String) -> int:
		for k in beats.size():
			if beats[k]["name"] == named:
				return k
		return 999
	yard.box.visible = i <= int(step.call("inject"))
	if i > int(step.call("smash")):
		yard.leaf("second", 9.0)
	for q: String in ["p", "k", "v", "s", "a"]:
		armed(q, now() in ["dodge", "clock"] or now() == "back" and q == "p" or now() == "hand" and q != "a" or q == "p" and now() in ["stop", "rocket"])
	for k in 4:
		armed("g%d" % k, not now() in ["taken", "lounge"])
	for who: String in ["h0", "h1", "h2"]:
		if men.has(who):
			armed(who, true)
	hunt.rest()
	(men["b"] as Man).node.visible = false
	_to_strange = float({"strange": 1.0, "dodge": 0.55, "clock": 0.45, "shaft": 0.3, "balcony": 0.2}.get(now(), 0.0))
	if _hard:
		strange = 0.0 if now() != "dodge" else 0.5


func _film(shots: Array, at_: float, end: float) -> void:
	super(shots, at_, end)
	var close := E._e("near") if not (beats[n].get("run", []) as Array).is_empty() else 0.0
	for who: String in men:  # nobody runs through the camera
		var m: Man = men[who]
		if m.rig and who != "p":
			m.rig.visible = who.begins_with("g") or cam.position.distance_to(m.node.position + v(0, 1.1, 0)) > close  # (whom the camera looks at stays)
	if strange > 0.01:  # everything breathes and tilts
		var c := Time.get_ticks_msec() * 0.001
		cam.fov += strange * (5.0 * sin(c * 2.6) + 2.5 * sin(c * 5.7))
		cam.rotate_object_local(Vector3.BACK, strange * 0.07 * sin(c * 1.9))


func _process(delta: float) -> void:
	if n < 0:
		if running and part0:
			part0.step(delta)
		return
	var real := delta / maxf(Engine.time_scale, 0.001)
	strange = move_toward(strange, _to_strange, real * 0.7)
	if cam and cam.environment:
		cam.environment.adjustment_saturation = lerpf(D23Jailer._p("color"), E._e("strange_color"), strange)
	super(delta)
	if running and D23Hunt.on():
		hunt.step(self, delta)


func _beats() -> Array:
	_ways()
	if D23Hunt.on():
		hunt.ways(self)
	var out: Array = []
	var run := D23Track.RUN
	var five := {"a": [way_a, LAG["a"], [[1000, BESIDE["a"]], [-72, BESIDE["a"]], [-79, 0.0]]]}
	for q: String in ["k", "v", "s"]:
		five[q] = [way, LAG[q], [[1000, BESIDE[q]]]]
	var four := {}
	for q: String in ["k", "v", "s"]:
		four[q] = [way, LAG[q], [[1000, BESIDE[q]]]]
	var L := func(mark: String, from: String) -> float: return way.when(mark) - way.when(from)

	# 1. The last two are free, but hurt.
	out.append({"name": "found", "secs": 11.4, "sets": ["cell"], "men": {
		"v": {"path": [[0, v(-0.75, 0, 0.3), -15]], "clips": [[0, "jl/sit"]]}, "s": {"path": [[0, v(0.35, 0, 0.8), 15]], "clips": [[0, "jl/sit", 0, 0.8]]},
		"p": {"path": [[0, v(1.5, 0, -1.6), 140]], "clips": [[0, "jl/stand"]]}, "k": {"path": [[0, v(-1.5, 0, -1.7), 215]], "clips": [[0, "jl/stand", 0, 0.8]]},
		"a": {"path": [[0, v(0.4, 0, -6.6), HALF], [1.7, v(0.2, 0, -2.4), HALF], [9.0, v(0.2, 0, -2.4), HALF], [9.4, v(0.1, 0, -2.0), HALF]], "clips": [[0, run, 0, 0.8], [1.7, "jl/speak"], [5.6, "jl/stand"], [9.0, "jl/speak", 0, 1.4]]}},
		"cam": [[0, "", [v(1.3, 1.1, 2.9), v(0.2, 0.9, -3.0), 52], [v(1.0, 1.2, 2.5), v(0.1, 1.1, -3.0), 44]],
			[5.4, "", [v(0.9, 0.65, -2.1), v(-0.3, 0.6, 0.6), 50], [v(0.7, 0.6, -1.7), v(-0.25, 0.6, 0.6), 44]],
			[8.9, "", [v(0.75, 1.3, -0.3), v(0.1, 1.5, -2.2), 44], [v(0.65, 1.35, -0.6), v(0.1, 1.5, -2.2), 36]]],
		"do": [[0.0, cue("intro_heartbeat")], [0.9, line("more")], [5.6, line("leave")], [9.2, line("noway")]]})

	# 2. A shiny green box; five injections.
	var jab: Array = []
	for i in 5:
		jab.append([5.0 + i * 1.05, func() -> void: AudioCues.play("spark_zap", 1.7); AudioCues.play("taunt_exhale", 1.1); bump(0.45)])
	out.append({"name": "inject", "secs": 12.2, "sets": ["cell"], "men": {
		"v": {"path": [[0, v(-0.75, 0, 0.3), -15], [9.4, v(-0.75, 0, 0.3), -15], [10.2, v(-0.9, 0, 0.0), -25]], "clips": [[0, "jl/sit"], [9.4, "jl/getup", 0.8], [10.2, "jl/stand"]]},
		"s": {"path": [[0, v(0.35, 0, 0.8), 15], [9.5, v(0.35, 0, 0.8), 15], [10.3, v(0.5, 0, 0.4), 20]], "clips": [[0, "jl/sit", 0, 0.8], [9.5, "jl/getup", 0.8], [10.3, "jl/stand"]]},
		"p": {"path": [[0, v(1.5, 0, -1.6), 140], [0.5, v(1.5, 0, -1.8), 0], [1.4, v(2.15, 0, -2.9), -40], [5.8, v(2.15, 0, -2.9), -40], [6.9, v(1.27, 0, -1.6), 90], [10.0, v(1.27, 0, -1.6), 90], [10.4, v(1.27, 0, -1.7), 10]], "clips": [[0, "jl/stand"], [0.5, "walk"], [1.4, "hg/use"], [2.6, "jl/stand"], [5.8, "walk"], [6.9, "jl/stand"]]},
		"k": {"path": [[0, v(-1.5, 0, -1.7), 215], [3.6, v(-0.85, 0, -0.45), HALF], [5.6, v(-0.85, 0, -0.45), HALF], [5.9, v(0.25, 0, 0.08), HALF], [6.7, v(0.25, 0, 0.08), HALF], [7.0, v(0.35, 0, -1.6), -10], [7.95, v(0.35, 0, -1.6), -10], [8.1, v(0.35, 0, -1.6), -90], [9.0, v(0.35, 0, -1.6), -90], [9.2, v(0.35, 0, -1.6), -20], [12.2, v(0.35, 0, -1.6), -10]], "clips": [[0, "jl/stand"], [3.2, "jl/inject"], [7.0, "jl/jab", 1.0], [8.05, "jl/jab", 1.0], [9.05, "jl/selfjab", 1.0], [10.05, "jl/stand"]]},
		"a": {"path": [[0, v(0.1, 0, -2.0), HALF], [6.8, v(0.1, 0, -2.0), HALF], [7.0, v(0.18, 0, -2.5), 170], [10.0, v(0.18, 0, -2.5), 170], [10.4, v(0.2, 0, -3.2), 0]], "clips": [[0, "jl/stand"], [10.4, "jl/speak"]]}},
		"cam": [[0, "", [v(1.7, 1.55, -1.1), v(2.9, 0.95, -3.6), 54], [v(2.2, 1.3, -2.3), v(2.9, 0.98, -3.6), 34]],
			[2.4, "", [v(1.55, 1.35, -4.2), v(2.3, 1.5, -2.9), 44], [v(1.6, 1.38, -4.0), v(2.3, 1.5, -2.9), 38]],
			[4.0, "", [v(0.35, 0.95, -0.9), v(-0.72, 0.72, 0.0), 40], [v(0.2, 0.92, -0.75), v(-0.72, 0.74, 0.05), 30]],
			[5.75, "", [v(-0.8, 0.8, -0.5), v(0.35, 0.65, 0.6), 44], [v(-0.7, 0.75, -0.4), v(0.35, 0.65, 0.6), 38]],
			[6.95, "", [v(-1.5, 1.5, -1.5), v(0.5, 1.32, -1.95), 50], [v(-1.35, 1.5, -1.2), v(0.6, 1.32, -1.8), 46]],
			[10.0, "", [v(1.3, 1.0, 3.4), v(0, 1.1, -2.5), 54], [v(1.0, 1.05, 3.0), v(0, 1.1, -3.5), 50]]],
		"do": [[0.1, cue("convo_start")], [0.7, line("kit")], [1.7, cue("choice_tick", 0.7)]] + jab + [[9.6, func() -> void: AudioCues.play("door_slam", 0.6); AudioCues.play("driver_yell", 0.8)], [10.2, line("here")], [10.4, cue("intro_heartbeat")]],
		"each": func(t_: float) -> void:
			yard.box.rotation.y = -0.9
			_injects(t_)})

	# 3. Through the door, over the tables, out of the window into the next house.
	var d1: float = L.call("door", "smash") + 0.14
	var w1: float = L.call("window", "smash") + 0.15
	var d2: float = L.call("door2", "smash") + 0.14
	out.append(_chase("smash", "smash", "stop", ["cell", "c1", "c2"], {
		"cam": [[0, "z", [v(0.9, 1.2, 3.4), v(0, 0.9, -5), 66, 3], [v(0.3, 1.45, 3.4), v(0, 0.8, -5), 70, -3]],
			[L.call("door", "smash") + 0.5, "z", [v(-0.4, 1.5, 3.2), v(0, 0.7, -5), 72, -4], [v(0.4, 1.4, 3.2), v(0, 0.7, -5), 72, 4]],
			[L.call("diveroll", "smash") - 0.3, "z", [v(0.4, 1.4, 3.2), v(0, 0.7, -5), 72, 4], [v(-0.5, 1.15, 3.0), v(0, 0.6, -5), 70, -4]],
			[w1 - 0.35, "", [v(1.35, 0.7, -36.6), v(-0.1, 1.2, -31), 64, 6], [v(1.5, 0.4, -37.4), v(-0.1, 1.0, -33), 56, -4]],
			[w1 + 0.62, "z", [v(0.5, 1.2, 3.2), v(0, 0.7, -5), 70, 4], [v(0.0, 1.5, 3.3), v(0, 0.8, -5), 70, 0]]],
		"slow": [[L.call("diveroll", "smash") + 0.16, L.call("diveroll", "smash") + 0.42, 0.4], [w1 - 0.04, w1 + 0.24, 0.32]],
		"do": [[d1 - 0.42, _crash_door], [w1 - 0.42, _smash(1.2, 0.6)], [d2 - 0.42, _crash_door]],
		"each": func(t_: float) -> void:
			yard.leaf("out", t_ - d1 + 0.42)
			yard.leaf("second", t_ - d2 + 0.42)
			yard.glass("window", t_ - w1 + 0.42, 0.0)}, five))

	# 4. “STOP!”: SHOOT, the camera flies with the bullet.
	var fire: float = L.call("draw", "stop") + 0.4
	var g_at := v(-1.45, 0, -69.5)
	var hit_ := fire + 0.3
	out.append(_chase("stop", "stop", "dine", ["c2", "dine"], {
		"men": {"g0": {"path": [[0, v(-1.2, 0, -72.0), HALF], [0.5, g_at, HALF], [hit_ + 0.12, g_at, HALF], [hit_ + 0.6, g_at + v(0.05, 0, -0.55), HALF]], "clips": [[0, run, 0, 0.8], [0.45, "pal/aim2"], [hit_, "jl/headshot", 0.85]]}},
		"cam": [[0, "z", [v(0.0, 1.5, 3.3), v(0, 0.9, -5), 70, 0], [v(0.75, 1.5, 2.2), v(-0.3, 1.1, -6), 60, 2]],
			[fire + 0.02, "b", [v(0.28, 0.12, 0.75), v(-0.05, 0, -3), 58, 0], [v(0.2, 0.1, 0.55), v(0, 0, -3), 50, 12]],
			[hit_ - 0.035, "", [g_at + v(1.35, 1.72, -0.1), g_at + v(0, 1.66, -0.12), 44, 3], [g_at + v(1.5, 1.6, -0.55), g_at + v(0, 1.45, -0.55), 52, -3]],
			[hit_ + 0.2, "", [g_at + v(1.5, 1.6, -0.55), g_at + v(0, 1.45, -0.55), 52, -3], [g_at + v(1.55, 1.25, -0.6), g_at + v(0, 0.55, -0.95), 58, 0]],
			[hit_ + 0.62, "z", [v(0.5, 1.3, 3.2), v(0, 0.8, -5), 70, 3], [v(0.1, 1.5, 3.4), v(0, 0.8, -6), 72, 0]]],
		"slow": [[fire + 0.02, hit_ - 0.035, 0.16], [hit_ - 0.035, hit_ + 0.02, 0.05], [hit_ + 0.02, hit_ + 0.2, 0.12], [hit_ + 0.2, hit_ + 0.62, 0.45]],
		"do": [[0.1, line("stop")], [fire - 0.35, cue("blade_take", 1.3)], [fire, func() -> void: shot("p", b_at("p", "RightHand") + v(0, 0, -0.6)); bump(0.6)], [hit_, func() -> void:
				bump(0.8, Vector3.INF)
				AudioCues.play("fin_punch_crunch", 0.8)
				AudioCues.play("heavy_hit", 0.7)
				_gore.headshot((men["g0"] as Man).rig, _eye("g0"), _eye("g0", true), (_eye("g0") - v(0.42, 1.42, -57.5)).normalized(), 0.0)], [hit_ + 0.5, cue("knockdown")]],
		"each": func(t_: float) -> void:
			var from := v(0.42, 1.42, -57.5)
			var to := _eye("g0") if t_ < hit_ else _aimed
			_aimed = to
			var b: Man = men["b"]
			var far := (t_ - fire) / 0.3
			b.node.position = from.lerp(to, clampf(far, 0.0, 1.0)) + (to - from).normalized() * maxf(t_ - hit_, 0.0) * 14.0
			b.node.look_at_from_position(b.node.position + position, to_global(to + (to - from)))
			b.node.visible = t_ > fire and t_ < hit_ + 0.16,
		"quiet": [[0.0, hit_ + 0.8]],
		"ask": [L.call("draw", "stop") - 0.02, "SHOOT", 2.0]}, five))

	# 5. The dining hall: Arjun's knee, then both kick from their tables: JUMP.
	var up: float = L.call("table", "dine")
	var kick: float = L.call("kick", "dine")
	var a0 := -way.when("dine") + float(LAG["a"])
	var a_knee := way_a.when("knee") + a0 + 0.3
	var a_kick := way_a.when("kick") + a0 + 0.36
	var p_kick := kick + 0.36
	var others := {"a": five["a"]}
	for q: String in ["k", "v", "s"]:
		others[q] = [way_f, LAG[q], [[1000, BESIDE[q]], [-74, BESIDE[q]], [-79, {"k": -2.5, "v": -1.8, "s": -2.2}[q]], [-103, {"k": -2.5, "v": -1.8, "s": -2.2}[q]], [-110, BESIDE[q]]]]
	out.append(_chase("dine", "dine", "taken", ["c2", "dine", "glass"], {
		"men": {"g0": {"path": [[0, v(0.1, 0, -100.6), HALF], [p_kick, v(0.1, 0, -100.6), HALF, 0.35], [p_kick + 0.5, v(-1.3, 0, -104.4), 165]], "clips": [[0, "pal/aim2"], [p_kick, "jl/tackled", 0.5], [p_kick + 0.5, "jl/flatback"]]},
			"g1": {"path": [[0, v(3.3, 0, -83.9), HALF], [a_knee, v(3.3, 0, -83.9), HALF, 0.2], [a_knee + 0.45, v(5.0, 0, -85.4), 150]], "clips": [[0, "pal/aim2"], [a_knee, "jl/tackled", 0.45], [a_knee + 0.45, "jl/flatback"]]},
			"g2": {"path": [[0, v(3.2, 0, -101.8), HALF], [a_kick, v(3.2, 0, -101.8), HALF, 0.35], [a_kick + 0.5, v(4.6, 0, -105.6), 195]], "clips": [[0, "pal/aim2"], [a_kick, "jl/tackled", 0.5], [a_kick + 0.5, "jl/flatback"]]}},
		"cam": [[0, "p", [v(-0.4, 1.5, 3.3), v(0.6, 0.7, -5), 70, 0], [v(-0.9, 1.4, 2.7), v(1.2, 0.8, -5), 70, -3]],
			[up + 0.12, "p", [v(-2.2, 0.7, -1.2), v(0.3, 0.9, -0.6), 66, -4], [v(-2.3, 0.6, -2.2), v(0.3, 0.9, 0.2), 64, 4]],
			[kick - 0.1, "", [v(-2.0, 0.75, -101.3), v(0.5, 1.2, -98.0), 66, 6], [v(-2.3, 0.55, -102.6), v(0.4, 1.1, -100.5), 56, -3]],
			[kick + 0.8, "p", [v(0.6, 1.3, 3.0), v(0, 0.8, -5), 70, 4], [v(0.0, 1.5, 3.3), v(0, 0.8, -5), 70, 0]]],
		"slow": [[a_knee - 0.05, a_knee + 0.06, 0.4], [p_kick - 0.12, p_kick + 0.1, 0.2]],
		"do": [[0.2, _burst("g0", 0.5)], [0.45, _burst("g2", 0.9)], [a_knee, _down("g1")], [a_kick, _down("g2", "fin_punch_crunch")], [p_kick, func() -> void: bump(1.5, v(0.1, 1.0, -100.4), 0.8); AudioCues.play("heavy_hit", 0.9); AudioCues.play("fin_punch_crunch"); AudioCues.play("driver_yell", 0.9)], [p_kick + 0.45, cue("knockdown")]],
		"ask": [up - 0.35, "JUMP", 2.0]}, others))

	if D23Rpg.on():
		out.append_array(_rocket_beats())

	# 6. A giant comes through the wall on the left, a shoulder into Arjun, and takes him through the glass.
	var grab := 1.13
	var over_ := func(t_: float) -> void:
		yard.glass("rocket", 60.0, 0.0)
		yard.glass("wall", t_ - grab + 0.17, 0.0)
		yard.glass("hall", t_ - grab - 0.24, 0.0 if t_ < grab + 0.24 else -26.0)
		if t_ < grab - 0.26:
			return
		# The middle of his shoulders goes this way, whatever his body does.
		var to := _curve([[grab - 0.26, v(-3.75, 1.5, -126.1)], [grab - 0.15, v(-2.35, 1.6, -126.0)], [grab, v(-0.52, 1.3, -125.75)], [grab + 0.1, v(0.35, 1.32, -125.95)], [grab + 0.25, v(1.8, 1.5, -126.3)],
				[grab + 0.5, v(4.3, 1.15, -127.0)], [grab + 0.9, v(8.0, -2.2, -128.2)], [grab + 1.7, v(13.5, -18.5, -130.5)]], t_)
		var big: Man = men["g3"]
		var mid := b_at("g3", "LeftArm").lerp(b_at("g3", "RightArm"), 0.5)
		big.node.position += (to - mid) * smoothstep(grab - 0.26, grab - 0.16, t_)
		if t_ < grab:
			return
		# Arjun hangs over that shoulder: his belly on it.
		var on := b_at("g3", "LeftArm").lerp(b_at("g3", "RightArm"), 0.66)
		var ahead := (on - b_at("g3", "Spine")).normalized()
		(men["a"] as Man).node.position += (on + ahead * 0.27 - b_at("a", "Spine1")) * smoothstep(grab, grab + 0.035, t_)
	out.append(_chase("taken", "taken", "lab", ["fire" if D23Rpg.on() else "dine", "glass", "lab"], {"alone": D23Rpg.on(),
		"men": {"a": {"path": [[0, v(0.6, 0, -115.0)], [grab - 0.17, v(0.15, 0, -124.2)], [grab, v(0.0, 0, -125.6), 25], [grab + 0.09, v(0.3, 0, -125.8), 82], [grab + 0.9, v(8, 0, -126), 96], [grab + 1.7, v(13, 0, -126), 110]], "clips": [[0, run, 0, 1.68], [grab - 0.17, "jl/braced", 0.6], [grab, "jl/speared", 1.7]]},
			"g3": {"path": [[0, v(-7.3, 0, -126.2), -90], [grab - 0.55, v(-7.3, 0, -126.2), -90], [grab - 0.26, v(-4.0, 0, -126.1), -90], [grab + 1.7, v(-4.0, 0, -126.1), -90]], "clips": [[0, "jl/stand"], [grab - 0.55, run, 0, 1.7], [grab - 0.26, "jl/spear", 1.96]]}},
		"cam": [[0, "z", [v(-0.6, 1.5, 3.2), v(0.2, 0.9, -5), 70, 0], [v(-0.9, 1.45, 2.7), v(0.4, 1.0, -5), 62, 0]],
			[grab - 0.24, "", [v(0.9, 1.05, -130.3), v(-1.5, 1.35, -125.9), 60, -6], [v(0.75, 1.0, -129.6), v(-0.2, 1.3, -125.8), 48, 0]],
			[grab + 0.0, "", [v(0.75, 1.0, -129.6), v(-0.2, 1.3, -125.8), 48, 0], [v(0.1, 1.15, -129.3), v(1.7, 1.4, -126.2), 50, 6]],
			[grab + 0.27, "", [v(-1.5, 1.5, -123.2), v(3.0, 0.9, -127.0), 62, 4], [v(-1.1, 1.55, -124.2), v(6.4, -2.0, -128.4), 54, 0]],
			[grab + 0.75, "p", [v(-0.55, 1.45, -2.1), v(0.1, 1.45, 0), 46, 0], [v(-0.6, 1.4, -2.4), v(0.1, 1.4, 0), 42, 3]]],
		"slow": [[grab - 0.2, grab - 0.04, 0.26], [grab - 0.04, grab + 0.12, 0.1], [grab + 0.12, grab + 0.72, 0.2], [grab + 0.75, grab + 1.1, 0.45]],
		"do": [[grab - 0.55, cue("driver_yell", 0.6)], [grab - 0.17, func() -> void:
				bump(1.7, v(-1.6, 0.2, -126), 2.2, 2.6)
				AudioCues.play("car_crash_2", 0.6)
				AudioCues.play("wood_break", 0.6)
				AudioCues.play("pk_land_heavy", 0.6)
				rush.puff(v(-2.0, 1.3, -125.2), 1.8)
				rush.puff(v(-2.0, 1.6, -126.8), 1.8)
				rush.chips(v(-2.0, 1.6, -126), "stone", 1.7)],
			[grab + 0.01, func() -> void: bump(2.0, v(0, 0.9, -125.7), 0.9, 2.4); AudioCues.play("heavy_hit", 0.55); AudioCues.play("fin_punch_crunch", 0.7); AudioCues.play("grab_grunt", 0.7)],
			[grab + 0.24, _smash(1.9, 0.45)], [grab + 0.3, line("taken")], [grab + 0.5, cue("driver_yell", 0.7)], [grab + 0.76, cue("intro_heartbeat")]],
		"each": over_}, four))

	# 7. A big leap into the long lab, bench after bench.
	var da: float = L.call("dashbomb", "lab")
	var sl: float = way.passes(E.BENCHES[4] + 1.2) - way.when("lab")
	var ro: float = L.call("rollbomb", "lab")
	out.append(_chase("lab", "lab", "strange", ["glass", "lab"], {
		"cam": [[0, "p", [v(0.6, 1.9, 2.8), v(0, 0.4, -4), 74, -4], [v(-0.5, 2.1, 2.6), v(0, 0.3, -5), 72, 6]],
			[0.95, "z", [v(-0.5, 1.5, 3.2), v(0, 0.75, -5), 72, 3], [v(0.3, 1.45, 3.2), v(0, 0.75, -5), 72, -3]],
			[da - 0.05, "z", [v(0.3, 1.45, 3.2), v(0, 0.75, -5), 72, -3], [v(1.2, 1.35, 3.1), v(-0.3, 0.75, -5), 70, 4]],
			[sl - 0.3, "p", [v(1.0, 1.35, 2.9), v(-0.3, 0.7, -3), 70, -3], [v(1.7, 1.0, 1.5), v(-0.2, 0.75, -1.2), 68, -8]],
			[sl + 0.42, "z", [v(-0.3, 1.5, 3.2), v(0, 0.7, -5), 72, 3], [v(0.3, 1.4, 3.2), v(0, 0.7, -5), 72, -3]],
			[ro - 0.05, "p", [v(3.4, 1.0, -1.8), v(-0.1, 0.9, 0.0), 68, 3], [v(3.6, 1.0, -0.6), v(-0.1, 0.9, 0.0), 66, -3]],
			[ro + 1.5, "z", [v(0.3, 1.4, 3.2), v(0, 0.7, -5), 72, -3], [v(0.0, 1.5, 3.2), v(0, 0.8, -5), 70, 0]]],
		"slow": [[0.3, 0.5, 0.4], [da + 0.62, da + 0.9, 0.35], [sl + 0.05, sl + 0.24, 0.35], [ro + 0.78, ro + 1.04, 0.38]],
		"do": [[1.0, line("oh")]]}, four))

	# 8. “Something is wrong!” Two floors down.
	var e8: float = L.call("edge", "strange")
	out.append(_chase("strange", "strange", "dodge", ["lab", "yard"], {
		"cam": [[0, "p", [v(0.35, 1.5, -1.9), v(0, 1.52, 0), 50, 4], [v(-0.25, 1.55, -1.35), v(0, 1.55, 0), 62, -7]],
			[e8 - 0.12, "p", [v(0.4, 2.3, 2.4), v(0, -0.8, -2.5), 76, -5], [v(0.2, 2.8, 1.6), v(0, -2.5, -2.0), 78, 5]],
			[e8 + 0.16, "p", [v(5.2, 0.4, -2.6), v(0, 0.9, -0.2), 58, 5], [v(4.6, 0.7, -2.8), v(0, 0.9, 0), 58, -3]],
			[e8 + 1.92, "p", [v(0.7, 1.1, 3.4), v(0, 0.8, -5), 70, 4], [v(0.2, 1.5, 3.3), v(0, 0.9, -6), 72, 0]]],
		"fx": [[0, 3.0, 1.0, 1.0]],
		"slow": [[0.0, minf(0.62, e8 - 0.1), 0.24], [e8 + 0.42, e8 + 0.86, 0.36]],
		"do": [[0.02, func() -> void: AudioCues.play("fin_powerup", 0.7); AudioCues.play("intro_heartbeat")], [0.06, line("wrong")]]}, four))

	# 9. Four guards: two fall to the friends; the third shoots: DODGE.
	var gz := -240.5
	var slip: float = L.call("slip", "dodge")
	out.append(_chase("dodge", "dodge", "clock", ["yard"], {"alone": true,
		"men": {"g0": _falls(v(-5.4, Y1, gz), 0.27), "g3": _falls(v(5.4, Y1, gz), 0.82),
			"g1": {"path": [[0, v(-2.2, Y1, gz), HALF]], "clips": [[0, "pal/aim2"]]}, "g2": {"path": [[0, v(2.2, Y1, gz), HALF]], "clips": [[0, "pal/aim2"]]}},
		"cam": [[0, "p", [v(0.7, 1.55, 2.8), v(0, 1.0, -8), 62, 2], [v(0.8, 1.5, 2.4), v(0.3, 1.0, -8), 56, -2]],
			[0.24, "", [v(-3.7, Y1 + 1.25, gz - 2.3), v(-5.2, Y1 + 1.4, gz + 2), 52, 4], [v(-3.6, Y1 + 1.1, gz - 2.4), v(-5.3, Y1 + 1.0, gz), 48, 0]],
			[0.5, "", [v(3.6, Y1 + 1.25, gz - 2.3), v(5.2, Y1 + 1.4, gz + 2), 52, -4], [v(3.5, Y1 + 1.1, gz - 2.4), v(5.3, Y1 + 1.0, gz), 48, 0]],
			[0.93, "p", [v(-0.55, 1.5, -2.6), v(0.05, 1.35, 0), 46, 0], [v(-0.35, 1.45, -1.7), v(0.05, 1.4, 0), 44, 6]]],
		"fx": [[0, 3, 0.5, 0.4]],
		"slow": [[0.2, 0.34, 0.4], [0.78, 0.92, 0.45], [slip, slip + 0.3, 0.13]],
		"do": [[0.02, cue("blade_take", 1.2)], [0.25, _fire("k", "g0", "Head")], [0.27, _down("g0")], [0.55, _fire("v", "g3", "Spine2")], [0.58, cue("driver_hurt")], [0.8, _fire("v", "g3", "Head")], [0.82, _down("g3")], [slip + 0.02, func() -> void: AudioCues.play("car_crash_2", 1.8); AudioCues.play("near_miss", 0.6)]],
		"each": func(t_: float) -> void:  # the bullet between his shoulder and his head
			var b: Man = men["b"]
			var s_ := (t_ - slip) / 0.24
			b.node.visible = s_ > 0.0 and s_ < 1.6
			var from := v(-2.0, Y1 + 1.4, gz + 0.8)
			var past := v(-0.17, Y1 + 1.5, -225.4)
			b.node.position = from + (past - from) * s_
			b.node.look_at_from_position(b.node.position + position, to_global(b.node.position + past - from)),
		"ask": [slip - 0.12, "DODGE", 2.0]}, four))

	# 10. SHOOT: up like a backflip, the left one, the clock roll, the right one in the air.
	var s1 := 0.5
	var s2 := 1.0
	out.append(_chase("clock", "clock", "shaft", ["yard"], {"alone": true,
		"men": {"g0": _falls(v(-5.4, Y1, gz), -1.0), "g3": _falls(v(5.4, Y1, gz), -1.0), "g1": _falls(v(-2.2, Y1, gz), s1 + 0.04), "g2": _falls(v(2.2, Y1, gz), s2 + 0.04)},
		"cam": [[0, "p", [v(0.75, 1.5, 3.1), v(-0.2, 1.1, -6), 62, 0], [v(1.0, 1.55, 2.75), v(-0.5, 1.0, -6), 56, -5]],  # behind him: his feet are nearest
			[s1 + 0.06, "p", [v(1.0, 1.55, 2.75), v(-0.5, 1.0, -6), 56, -5], [v(-1.0, 1.35, 2.85), v(0.5, 0.95, -6), 58, 7]],
			[1.5, "p", [v(-0.8, 1.2, 3.1), v(0, 0.7, -4), 68, 3], [v(0.0, 1.5, 3.4), v(0, 0.9, -5), 70, 0]]],
		"fx": [[0.1, 1.5, 0.8, 1.0]],
		"slow": [[0.3, 1.3, 0.24]],
		"do": [[s1, _fire("p", "g1", "Spine2")], [s1 + 0.04, _down("g1")], [s2, _fire("p", "g2", "Spine2")], [s2 + 0.04, _down("g2")]],
		"ask": [0.02, "SHOOT", 2.0]}, four))

	# 11. Up a wall, from wall to wall up the shaft, up the next wall.
	var one_by_one := {}
	for q: String in ["k", "v", "s"]:
		one_by_one[q] = [way, {"k": 0.62, "v": 1.2, "s": 1.75}[q], [[1000, BESIDE[q]], [-243, BESIDE[q]], [-249, 0.0], [-255, 0.0], [-256, 0.0], [-272, 0.0], [-276, BESIDE[q]]]]
	var h1: float = L.call("high", "shaft")
	var g1: float = L.call("giant", "shaft")
	out.append(_chase("shaft", "shaft", "balcony", ["yard", "shaft", "balcony"], {
		"cam": [[0, "p", [v(0.5, 1.2, 3.3), v(0, 1.3, -5), 70, 3], [v(1.1, 0.4, 2.7), v(0, 2.2, -1.4), 72, -4]],
			[1.55, "", [v(0.55, E.Y2 + 0.35, -251.0), v(-0.1, E.Y2 + 3.6, -253.2), 84, 5], [v(-0.4, E.Y2 + 0.8, -251.0), v(0.1, E.Y2 + 7.0, -253.4), 80, -8]],
			[h1 - 1.75, "p", [v(0.5, -2.2, 1.75), v(0, 1.6, -0.6), 80, -8], [v(-0.2, -1.6, 1.9), v(0, 1.8, -0.6), 76, 4]],
			[h1 - 0.1, "p", [v(-0.2, 1.5, 3.0), v(0, 0.9, -5), 72, 3], [v(0.3, 1.4, 3.1), v(0, 1.2, -5), 72, -3]],
			[g1 + 0.35, "", [v(1.9, E.Y3 + 1.5, -254.9), v(0, 9.3, -259.5), 82, -3], [v(1.7, E.Y3 + 2.0, -255.4), v(0, 9.2, -259.7), 80, 3]],
			[g1 + 2.3, "p", [v(-0.5, 1.4, 3.1), v(0, 0.9, -4), 70, -3], [v(0.5, 1.4, 3.1), v(0, 0.8, -4), 70, 3]]],
		"fx": [[0.3, h1, 0.5, 0.7], [g1, g1 + 2.6, 0.7, 1.0]],
		"slow": [[g1 + 1.12, g1 + 1.5, 0.42]],
		"do": [[1.9, cue("driver_yell", 0.9)], [h1 + 0.3, line("shoot")]]}, one_by_one))

	# 12. Over the rail of the balcony, onto the wall of the next house, and up.
	var wall_men := {}
	for q: String in ["k", "v", "s"]:
		wall_men[q] = [way, {"k": 0.45, "v": 0.85, "s": 1.25}[q], [[1000, BESIDE[q]], [-284, BESIDE[q]], [-290, {"k": -1.8, "v": 1.8, "s": 3.4}[q]]]]
	out.append(_chase("balcony", "balcony", "front", ["shaft", "balcony", "front", "city"], {
		"cam": [[0, "z", [v(0.5, E.Y4 + 1.4, 3.2), v(0, E.Y4 + 0.8, -5), 70, 3], [v(0.2, E.Y4 + 1.7, 2.9), v(0, E.Y4 + 0.5, -5), 74, -3]],
			[0.98, "", [v(5.5, 7.0, -284.8), v(0, 11.0, -287), 66, -5], [v(6.0, 7.6, -286), v(0, 10.6, -289.6), 60, 3]],
			[1.95, "p", [v(1.5, -2.6, 4.2), v(0, 2.0, -0.4), 70, 5], [v(2.4, -3.0, 5.0), v(0, 2.8, -0.4), 66, -3]]],
		"slow": [[1.1, 1.34, 0.35]]}, wall_men))
	out.append(_chase("front", "front", "roof", ["front", "roof", "city"], {
		"cam": [[0, "", [v(4.6, 36.0, -283.5), v(0, 27.0, -290.0), 66, -4], [v(3.4, 38.0, -285.0), v(0, 30.0, -290.5), 62, 3]],
			[1.24, "p", [v(-1.3, 3.3, -1.0), v(0.1, 1.5, 0.4), 68, 4], [v(-1.5, 2.6, -2.2), v(0.1, 1.0, 0.2), 60, 0]]]}, wall_men))

	# 13. As high as the sniper tower. The whole palace from above; then they run.
	var aw: float = L.call("away", "roof")
	var roof_men := {}
	for q: String in ["k", "v", "s"]:
		roof_men[q] = [way, {"k": 0.3, "v": 0.5, "s": 0.8}[q], [[1000, {"k": -1.7, "v": 1.7, "s": 3.0}[q]], [-318, {"k": -1.7, "v": 1.7, "s": 3.0}[q]], [-333, BESIDE[q]]]]
	out.append(_chase("roof", "roof", "crane", ["front", "roof", "crane", "city"], {"quiet": [[0.0, aw + 1.5]],
		"cam": [[0, "", [v(2.2, YR + 1.5, -296.8), v(0, YR + 1.0, -292), 56, 0], [v(1.6, YR + 1.6, -296.0), v(0, YR + 1.3, -293), 48, 0]],
			[1.7, "", [v(1.2, YR + 1.5, -290.5), v(0.8, 8.0, -288.0), 60, 5], [v(1.0, YR + 1.0, -290.3), v(1.6, 0, -287.0), 72, -5]],
			[3.0, "", [v(-1.9, YR + 1.5, -291.6), v(1.2, YR + 1.45, -294.0), 50, 0], [v(-1.9, YR + 1.6, -291.8), v(1.2, YR + 1.5, -294.0), 44, 0]],
			[aw - 0.1, "", [v(3.5, YR + 2.2, -288.0), v(0, YR + 0.8, -300), 60, 0], [v(46, YR + 38, -246), v(-6, YR - 14, -340), 58, 0]],
			[aw + 2.75, "p", [v(0.6, 1.5, 3.4), v(0, 0.9, -6), 72, 3], [v(0.1, 1.7, 3.4), v(0, 0.7, -6), 74, 0]]],
		"do": [[0.8, line("high")], [3.1, line("tower")], [aw - 0.25, func() -> void: AudioCues.play("driver_yell", 0.9); AudioCues.play("car_crash_2", 2.2)], [aw + 1.9, line("crane")]]}, roof_men))

	# 14. Out on the arm of the crane, way up in the sky, guards behind them: JUMP where the planks are gone.
	var up_there := {}
	for q: String in ["k", "v", "s"]:
		up_there[q] = [way, {"k": 0.42, "v": 0.8, "s": 1.18}[q], [[1000, {"k": -0.3, "v": 0.3, "s": -0.15}[q]]]]
	var hole: float = L.call("hole", "crane")
	var under: float = L.call("under", "crane")
	var ga: float = L.call("gainer", "crane")
	var hole2: float = L.call("hole2", "crane")
	out.append(_chase("crane", "crane", "tip", ["roof", "crane", "slope", "city"], {
		"cam": [[0, "p", [v(0.5, 1.6, 3.4), v(0, 0.3, -6), 74, 0], [v(-0.4, 2.2, 2.9), v(0, -0.6, -5), 78, 5]],
			[ga + 0.12, "", [v(-8.0, YR + 0.6, -339.6), v(0, YR + 0.5, -337.4), 58, 4], [v(-7.4, YJ + 1.4, -342.6), v(0, YJ + 1.4, -340.4), 54, -3]],
			[ga + 1.55, "p", [v(-0.5, 2.2, 3.3), v(0, 0.2, -4), 72, -3], [v(1.6, 7.4, 3.0), v(0, -1.5, -1.8), 76, 5]],
			[ga + 2.7, "p", [v(1.6, 7.4, 3.0), v(0, -1.5, -1.8), 76, 5], [v(-1.2, 6.2, 3.4), v(0, -1.0, -2.4), 76, -5]],
			[hole + 0.06, "", [v(7.2, YJ + 2.0, -374.0), v(0, YJ + 1.7, -373.6), 58, -4], [v(6.6, YJ + 2.4, -376.4), v(0, YJ + 1.7, -376.2), 58, 3]],
			[hole + 2.42, "p", [v(-1.0, 5.2, 3.6), v(0, -0.6, -2.4), 76, -4], [v(0.9, 6.8, 2.8), v(0, -1.4, -1.6), 78, 5]],
			[hole2 + 0.75, "p", [v(0.9, 6.8, 2.8), v(0, -1.4, -1.6), 78, 5], [v(-0.4, 2.0, 3.3), v(0, 0.5, -5), 74, -3]],
			[under - 0.2, "p", [v(-0.4, 1.1, 3.3), v(0, 0.8, -5), 74, -3], [v(0.4, 0.7, 3.0), v(0, 0.6, -5), 74, 4]]],
		"slow": [[ga + 0.42, ga + 0.86, 0.36], [hole + 0.98, hole + 1.4, 0.34], [under + 0.2, under + 0.38, 0.35]],
		"do": [[1.5, line("shoot")], [under - 0.5, snd("chain", 0.5)], [under + 0.25, cue("heavy_swing", 0.5)]],
		"each": func(t_: float) -> void:
			yard.girder(0.32 * cos((t_ - under - 0.3) * 1.5 + PI / 2))
			rush.skid(at("p"), t_ > under + 0.08 and t_ < under + 0.55),
		"ask": [hole - 0.12, "JUMP", 2.0]}, up_there))

	# 15. The end of the arm: LEAP.
	var off: float = L.call("off_crane", "tip")
	var side := {}
	for q: String in ["k", "v", "s"]:
		side[q] = [way, {"k": 0.42, "v": 0.8, "s": 1.18}[q], [[1000, {"k": -0.3, "v": 0.3, "s": -0.15}[q]], [-424, 0.0], [-431.4, 0.0], [-437, {"k": -1.8, "v": 1.8, "s": -3.6}[q]]]]
	out.append(_chase("tip", "tip", "slide", ["crane", "slope", "box", "city"], {
		"cam": [[0, "p", [v(0.4, 1.8, 3.3), v(0, 0.5, -5), 74, 3], [v(-0.8, 7.0, 3.0), v(0, -1.5, -1.8), 78, -4]],
			[off + 0.05, "p", [v(-0.6, 2.4, 2.6), v(0, -0.6, -4), 78, 6], [v(-1.2, 3.0, 2.0), v(0, -1.6, -3), 78, -6]],
			[off + 0.36, "", [v(8.4, E.YS + 3.6, -430.0), v(0, E.YS + 4.2, -428.0), 58, 4], [v(7.2, E.YS + 2.2, -432.6), v(0, E.YS + 2.2, -430.4), 54, -2]],
			[off + 2.14, "p", [v(-0.3, 1.2, 3.4), v(0, 0.7, -5), 70, -4], [v(-0.1, 1.6, 3.6), v(0, 0.3, -6), 72, 0]]],
		"slow": [[off + 0.5, off + 0.92, 0.33]],
		"ask": [off - 0.12, "LEAP", 2.0]}, side))

	# 16. The slanting roof is made of glass: SLIDE.
	var row := {}
	for q: String in ["k", "v", "s"]:
		var x_: float = {"k": -1.8, "v": 1.8, "s": -3.6}[q]  # wide apart in the air: nobody hides the breaking roof
		row[q] = [way, {"k": 0.12, "v": 0.22, "s": 0.3}[q], [[1000, x_], [-437, x_], [-445, x_ * 1.6], [-462, x_ * 1.6], [-471, x_ * 2.8], [-492, x_ * 1.8], [-506, x_]]]
	out.append(_chase("slide", "slide", "launch", ["crane", "slope", "box", "city"], {
		"cam": [[0, "p", [v(-0.1, 1.7, 3.6), v(0, 0.2, -6), 72, 0], [v(0, 1.8, 3.2), v(0, -0.8, -6), 74, -4]],
			[0.62, "p", [v(-3.6, 1.0, -3.4), v(-0.2, 0.3, 0.6), 66, 5], [v(-2.4, 0.2, -4.0), v(-0.4, 0.5, 0.8), 70, -4]]],
		"fx": [[0.3, 2.0, 1.0, 0.8]],
		"do": [[0.42, cue("pk_slow_air", 1.3)]],
		"each": func(t_: float) -> void: rush.skid(at("p"), t_ > 0.35),
		"ask": [0.08, "SLIDE", 2.0]}, row))

	# 17. Off the lower edge, up and far over the street: JUMP.
	var fly: float = L.call("fly", "launch")
	out.append(_chase("launch", "launch", "back", ["slope", "box", "city"], {
		"cam": [[0, "p", [v(0, 1.8, 3.2), v(0, -0.4, -6), 74, -3], [v(0, 1.6, 3.2), v(0, 0.2, -6), 76, 3]]],
		"fx": [[0, 3.0, 1.0, 1.0]],
		"do": [[fly, func() -> void: bump(1.2, at("p"), 1.0); AudioCues.play("dash_whoosh", 0.6); AudioCues.play("heavy_swing", 0.6)], [fly + 0.1, cue("pk_slow_air", 0.8)]],
		"each": func(t_: float) -> void: rush.skid(at("p"), t_ < fly - 0.1),
		"ask": [fly - 0.34, "JUMP", 2.0]}, row))

	# 17b. In the air: SHOOT. He rolls onto his back and fires past his feet, the camera goes round with him; the roof behind him breaks under the guards.
	var hit2 := 0.52
	var lean := -rad_to_deg(atan2(E.YS - E.YE, 20.0))
	var on_roof := {}
	var spots := {"h0": [0.0, -452.0, -455.6, 0.02], "h1": [-4.0, -449.4, -452.9, 0.08], "h2": [4.0, -449.4, -452.9, 0.06], "g0": [2.0, -447.3, -450.0, 0.1], "g1": [6.0, -451.6, -455.6, 0.12], "g2": [-2.0, -456.0, -458.6, 0.04]}
	for q: String in spots:
		var s_: Array = spots[q]
		var here := v(s_[0], lerpf(E.YS, E.YE, (-440.0 - float(s_[2])) / 20.0), s_[2])
		var from_ := v(s_[0], lerpf(E.YS, E.YE, (-440.0 - float(s_[1])) / 20.0), s_[1])
		var off_: float = hit2 + float(s_[3])
		var skid: bool = q in ["h0", "g1"]
		var down: Array = [[0, from_, 0.0, 0.0, 0.0, lean if skid else 0.0], [off_, here, 0.0, 0.0, 0.0, lean if skid else 0.0]]
		if q == "g1":  # over the side
			down.append_array([[off_ + 0.5, here + v(2.2, -0.9, -1.0), 0.0, 0.0, 0.0, 0.0], [off_ + 2.4, here + v(6.0, -24.0, -3.0)]])
			down[1] = [off_, here, 0.0, 0.3, 0.0, lean]
		elif q == "g2":  # over the lower edge
			down[1] = [off_, here, 0.0, 0.9, 0.0, 0.0]
			down.append_array([[off_ + 0.6, v(-2.0, E.YE + 1.0, -465.8), 0.0, 0.0], [off_ + 2.4, v(-2.0, E.YE - 20.0, -470.0)]])
		else:  # through it: free fall to the floor of the room
			var deep: float = here.y - E.SLOPE_FLOOR
			down[1] = [off_, here, 0.0, deep / 4.0, 0.0, lean if skid else 0.0]
			down.append([off_ + sqrt(deep / 4.9), here + v(0, -deep, -0.5)])
		on_roof[q] = {"path": down, "clips": [[0, "jl/skate" if skid else "jl/runaim"], [off_, "jl/blown", 1.5]]}
	out.append(_chase("back", "back", "glass", ["slope", "box", "city"], {"men": on_roof, "guns": ["g0", "g2"], "quiet": [[hit2 - 0.12, 99.0]],
		"cam": [[0, "p", [v(0, 1.6, 3.2), v(0, 0.2, -6), 76, 3], [v(0.2, 1.9, 3.3), v(-3.8, -0.5, -2.2), 62, -5], 0.0, 104.0],
			[0.4, "p", [v(0.2, 1.9, 3.3), v(-3.8, -0.5, -2.2), 62, -5], [v(0.2, 1.8, 2.9), v(-3.8, -0.6, -2.4), 58, 2], 104.0, 114.0],
			[0.64, "p", [v(0.2, 1.8, 2.9), v(-3.8, -0.6, -2.4), 58, 2], [v(-9.57, -1.2, -1.85), v(-14.9, -9.0, -7.1), 54, -3], 114.0, 114.0],
			[1.0, "p", [v(-9.57, -1.2, -1.85), v(-14.9, -9.0, -7.1), 54, -3], [v(0.2, 1.3, 3.5), v(-3.0, 0.2, -2.6), 60, 0], 114.0, 116.0],
			[1.22, "p", [v(0.2, 1.3, 3.5), v(-3.0, 0.2, -2.6), 60, 0], [v(0.2, 1.4, 3.4), v(-1.6, 0.5, -4), 62, 3], 116.0, 128.0],
			[1.42, "p", [v(0.2, 1.4, 3.4), v(-1.6, 0.5, -4), 62, 3], [v(0, 1.9, 3.3), v(0, -0.6, -6), 74, 0], 128.0, 360.0],
			[1.8, "p", [v(0, 1.9, 3.3), v(0, -0.6, -6), 74, 0], [v(0.3, 2.1, 3.3), v(0, -1.4, -6), 76, -4]],
			[2.05, "p", [v(3.4, 1.4, -2.6), v(0, 0.9, 0), 66, 6], [v(3.0, 2.0, -0.6), v(0, 0.8, 0), 64, -8]],
			[2.75, "p", [v(0, 3.2, 3.2), v(0, -2.2, -4.5), 78, -5], [v(0, 3.4, 2.6), v(0, -3.0, -4), 80, 4]]],
		"slow": [[0.04, 0.42, 0.34], [0.42, 0.66, 0.2], [0.66, 1.02, 0.24], [1.2, 1.75, 0.45], [2.15, 2.5, 0.36]],
		"do": [[0.2, cue("blade_take", 1.2)], [0.5, func() -> void: shot("p", v(0, lerpf(E.YS, E.YE, 0.52), -450.4)); bump(0.7)], [hit2, _smash(1.8, 0.45)], [hit2 + 0.08, _smash(0.6, 0.6)], [hit2 + 0.14, func() -> void: AudioCues.play("driver_yell", 0.9)], [hit2 + 0.22, _smash(0.4, 0.75)], [hit2 + 0.3, func() -> void: AudioCues.play("driver_hurt", 1.05)]],
		"each": func(t_: float) -> void:
			for i in 8:
				yard.glass("slope%d" % i, t_ - hit2 - [0.1, 0.03, 0.03, 0.12, 0.06, 0.0, 0.0, 0.08][i], E.SLOPE_FLOOR),
		"ask": [0.02, "SHOOT", 2.0]}, row))

	# 18. Through the glass ceiling, slowly, down onto the half floor.
	var br: float = L.call("break", "glass")
	var waiting := {}
	for i in 4:
		waiting["g%d" % i] = {"path": [[0, v(E.LANES[i], YH, -521.1), HALF]], "clips": [[0, "jl/stand"], [br + 0.5, "jl/cower"]]}
	out.append(_chase("glass", "glass", "fence", ["box", "city"], {"men": waiting, "guns": ["g0", "g1", "g2", "g3"], "quiet": [[br - 0.2, 99.0]],
		"cam": [[0, "", [v(-4.8, YH + 0.7, -516.8), v(0, E.YC - 0.6, -508.5), 74, 7], [v(-4.2, YH + 0.6, -517.2), v(0, E.YC - 1.6, -510.0), 68, -3]],
			[br + 0.3, "", [v(4.8, YH + 0.45, -517.6), v(0.2, YH + 1.9, -512.4), 66, -5], [v(4.4, YH + 0.5, -518.0), v(0, YH + 0.5, -514.2), 58, 0]]],
		"fx": [[0, br + 0.6, 0.7, 0.7]],
		"slow": [[br - 0.05, br + 0.36, 0.17]],
		"do": [[br, _smash(2.2, 0.5)], [br + 0.12, _smash(0.5, 0.75)], [br + 0.3, _smash(0.4, 0.65)], [br + 0.7, line("gate")]],
		"each": func(t_: float) -> void:
			for i in 4:
				yard.glass("roof%d" % i, t_ - br - [0.3, 0.12, 0.0, 0.22][i], YH)}, row))

	# 19. Up, at them, over the fence with them: JUMP. Down on the lower floor on top of them.
	var ta: float = L.call("tackle", "fence")
	var pairs := {}
	for i in 4:
		var d: float = [0.3, 0.12, 0.0, 0.22][i] * 0.5
		var x: float = E.LANES[i]
		var c := ta + 0.36 + d
		pairs["g%d" % i] = {"path": [[0, v(x, YH, -521.1), HALF], [c, v(x, YH, -521.1), HALF], [c + 0.2, v(x, YH + 1.02, -522.4), HALF, 1.0], [c + 1.06, v(x, YL, -526.5), HALF]], "clips": [[0, "jl/cower"], [HURT - 0.5 + d, "pal/aim2"], [c, "jl/speared", 1.06], [c + 1.06, "jl/flatback"]]}
	var row2 := {}
	for q: String in ["k", "v", "s"]:
		row2[q] = [way, {"k": 0.06, "v": 0.11, "s": 0.15}[q], [[1000, {"k": -1.8, "v": 1.8, "s": -3.6}[q]]]]
	out.append(_chase("fence", "fence", "lounge", ["box", "city"], {"men": pairs, "guns": ["g0", "g1", "g2", "g3"], "quiet": [[0.0, HURT], [ta - 0.05, 99.0]],
		"cam": [[0, "", [v(-3.6, YH + 0.45, -518.6), v(0.4, YH + 0.45, -514.6), 58, 4], [v(-2.7, YH + 0.75, -518.3), v(0.3, YH + 0.85, -514.8), 52, 0]],
			[HURT - 0.3, "p", [v(-0.9, 1.3, 3.2), v(-0.6, 0.8, -5), 68, 3], [v(-0.7, 1.4, 3.2), v(-0.6, 0.8, -5), 72, -2]],
			[ta + 0.05, "", [v(5.6, YH + 0.9, -523.4), v(0.4, YH + 1.0, -520.4), 62, -5], [v(5.8, YH - 0.2, -525.0), v(0.2, YH + 0.6, -522.2), 62, 4]],
			[ta + 0.74, "", [v(5.6, YL + 0.5, -530.4), v(0.2, YL + 4.4, -524.2), 74, 6], [v(4.9, YL + 0.6, -531.0), v(0.2, YL + 0.5, -526.6), 62, 0]]],
		"fx": [[ta, ta + 1.4, 0.8, 0.9]],
		"slow": [[ta + 0.12, ta + 0.6, 0.3], [ta + 0.92, ta + 1.1, 0.35]],
		"do": [[0.4, cue("grab_grunt", 0.75)], [1.3, cue("grab_grunt", 0.65)], [HURT, line("shoot")], [ta + 0.36, cue("fin_punch_crunch", 0.8)], [ta + 0.42, cue("wood_break_light", 0.9)], [ta + 1.48, _down("g1", "knockdown")], [ta + 1.54, _down("g3", "knockdown")]],
		"each": func(t_: float) -> void:  # each of them hangs over the shoulder of him who has him round the chest
			for i in 4:
				var c_: float = ta + 0.36 + [0.3, 0.12, 0.0, 0.22][i] * 0.5
				var w: float = smoothstep(c_, c_ + 0.05, t_) * (1.0 - smoothstep(c_ + 0.75, c_ + 1.05, t_))
				if w > 0.0:
					var by: String = ["s", "k", "p", "v"][i]
					var on := b_at(by, "LeftArm").lerp(b_at(by, "RightArm"), 0.66)
					(men["g%d" % i] as Man).node.position += (on + (on - b_at(by, "Spine")).normalized() * 0.2 - b_at("g%d" % i, "Spine1")) * w,
		"ask": [ta - 0.1, "JUMP", 2.0]}, row2))

	# 20. Over the furniture and out through the glass front: JUMP.
	var fg: float = L.call("front_glass", "lounge")
	var lying := {}
	for i in 4:
		lying["g%d" % i] = {"path": [[0, v(E.LANES[i], YL, -526.5), HALF]], "clips": [[0, "jl/flatback"]]}
	out.append(_chase("lounge", "lounge", "canopy", ["box", "city", "end"], {"men": lying,
		"each": func(t_: float) -> void: yard.glass("front", t_ - fg - 0.19, -36.0),
		"cam": [[0, "p", [v(-1.8, 0.8, 3.0), v(-0.4, 0.6, -4), 66, 3], [v(-0.8, 1.4, 3.3), v(-0.4, 0.7, -5), 70, -3]],
			[HURT - 0.2, "p", [v(-0.8, 1.4, 3.3), v(-0.4, 0.7, -5), 70, -3], [v(-0.3, 1.5, 3.2), v(-0.3, 0.7, -5), 74, 3]]],
		"do": [[0.3, cue("grab_grunt", 0.7)], [1.4, cue("grab_grunt", 0.62)]],
		"quiet": [[0.0, HURT]],
		"slow": [[fg + 0.16, fg + 0.3, 0.3]],
		"ask": [fg - 0.1, "JUMP", 2.0]}, row2))

	# 21. Much, much further down; two canopies break the fall.
	var land_ := 1.35
	out.append(_chase("canopy", "canopy", "end", ["box", "city", "end"], {
		"cam": [[0, "", [v(-5.8, 2.6, -555.0), v(0, YL + 1.6, -548.0), 70, 6], [v(-5.2, 1.4, -555.6), v(0, YL + 0.6, -550), 66, -4]],
			[0.36, "p", [v(-0.7, 2.6, 1.8), v(-0.3, -4.0, -2.4), 80, -6], [v(-0.4, 2.8, 1.2), v(-0.3, -4.0, -1.6), 84, 6]],
			[0.98, "", [v(7.6, YB + 0.7, -563.6), v(0, YB + 6.5, -555.6), 66, -5], [v(6.8, YB + 0.7, -564.4), v(0.3, YB + 0.7, -559.0), 56, 0]],
			[2.95, "", [v(-2.6, YB + 0.9, -568.0), v(0.6, YB + 0.8, -561.0), 58, 0], [v(-2.2, YB + 1.3, -569.0), v(0.3, YB + 1.1, -564), 52, 0]]],
		"fx": [[0, 2.0, 1.0, 1.0]],
		"slow": [[0.0, 0.3, 0.16], [land_ - 0.06, land_ + 0.12, 0.35]],
		"quiet": [[land_ + 0.3, 99.0]],  # they fall back: there is time to talk
		"do": [[0.0, _smash(2.0, 0.5)], [0.1, _smash(0.4, 0.7)], [0.36, cue("pool_fall")], [land_ + 0.9, line("down")]],
		"each": func(t_: float) -> void:
			yard.glass("front", t_ + 0.07, -36.0)
			yard.canopy(0, t_ - land_)
			yard.canopy(1, t_ - land_ - 0.26)}, row2))

	# 22. A hand at the right edge of the roof. Everybody aims.
	var stand := {"p": v(0.9, YB, -565.6), "k": v(-0.9, YB, -565.4), "v": v(2.7, YB, -565.2), "s": v(-2.7, YB, -565.0)}
	var on_him := -120.0
	var hx := 9.0
	var hz := -573.0
	var ay := YB - _hand
	var men22 := {"a": {"path": [[0, v(hx + 0.3, ay, hz), 90], [6.6, v(hx + 0.3, ay, hz), 90], [7.5, v(hx + 0.25, YB - 0.5, hz), 90], [8.0, v(hx - 0.55, YB, hz), 90]], "clips": [[0, "jl/dangle"], [2.2, "pk/hang"], [6.6, "pk/mantle", 1.4], [8.0, "jl/stand"]]}}
	for q: String in ["p", "v", "s"]:
		men22[q] = {"path": [[0, stand[q]], [1.7, stand[q]], [2.2, stand[q], on_him], [6.0, stand[q], on_him], [8.2, v({"p": 5.6, "v": 5.2, "s": 3.6}[q], YB, {"p": -572.0, "v": -569.8, "s": -570.6}[q]), -80]], "clips": [[0, "jl/stand"], [1.9, "pal/aim2"], [5.8, "walk", 0, 1.4], [8.2, "jl/stand"]]}
	men22["k"] = {"path": [[0, stand["k"]], [1.7, stand["k"]], [2.0, stand["k"], on_him], [4.6, stand["k"], on_him], [6.3, v(hx - 1.15, YB, hz), -90], [8.0, v(hx - 1.7, YB, hz), -90]], "clips": [[0, "jl/stand"], [1.8, "pal/aim2"], [4.6, run, 0, 1.0], [6.3, "pal/reach"], [6.7, "pal/pull", 0, 1.3], [8.0, "jl/stand"]]}
	out.append({"name": "hand", "secs": 8.6, "sets": ["city", "end"], "men": men22,
		"cam": [[0, "", [v(7.9, YB + 0.35, hz + 1.0), v(hx, YB - 0.05, hz), 44], [v(8.0, YB + 0.3, hz + 0.8), v(hx, YB, hz), 36]],
			[1.75, "", [v(4.2, YB + 1.2, -569.8), v(-0.2, YB + 1.3, -565.2), 54], [v(3.9, YB + 1.2, -569.4), v(-0.2, YB + 1.3, -565.2), 48]],
			[4.7, "", [v(5.6, YB + 1.3, -575.8), v(7.8, YB + 0.7, -572.6), 58, 3], [v(6.2, YB + 1.2, -575.6), v(8.5, YB + 0.6, -573), 50, 0]]],
		"do": [[0.0, cue("intro_heartbeat")], [0.9, hit(0.4, "pk_catch", 0.7)], [1.9, func() -> void: talk("aim"); AudioCues.play("blade_take", 1.2)], [4.5, line("itsarjun")], [6.4, cue("grab_grunt")], [7.9, cue("pk_land", 0.8)]],
		"each": func(t_: float) -> void: (men["a"] as Man).node.visible = t_ > 0.86})

	# 23. “You're OKAY!!” Then shots from behind.
	out.append({"name": "arjun", "secs": 12.3, "sets": ["city", "end"], "men": {
		"a": {"path": [[0, v(8.0, YB, hz), 90], [7.35, v(8.0, YB, hz), 90], [7.7, v(7.3, YB, hz - 1.6), 20], [9.2, v(2.9, YB, -584.5), 10], [10.86, v(2.5, YB, -597.5), 0, 2.1], [12.4, v(2.4, YB - 3.0, -611.5), 0]], "clips": [[0, "jl/stand"], [2.2, "jl/speak"], [5.4, "jl/stand"], [6.6, "jl/speak", 0, 1.3], [7.5, run, 0, 1.68], [10.86, "pk/leap", 1.3]]}, "p": {"path": [[0, v(6.4, YB, -572.7), -95], [7.5, v(6.4, YB, -572.7), -95], [7.85, v(5.9, YB, -573.9), 20], [9.2, v(0.9, YB, -583.0), 10], [11.05, v(0.55, YB, -597.4), 0, 2.4], [12.5, v(0.5, YB - 3.0, -610.5), 0]], "clips": [[0, "jl/speak"], [2.2, "jl/stand"], [7.7, run, 0, 1.68], [11.05, "pk/fly", 1.4]]},
		"k": {"path": [[0, v(6.8, YB, -574.2), -60], [7.45, v(6.8, YB, -574.2), -60], [7.8, v(6.4, YB, -575.6), 20], [9.2, v(1.9, YB, -586.0), 10], [10.71, v(1.6, YB, -597.4), 0, 2.2], [12.3, v(1.5, YB - 3.2, -612.0), 0]], "clips": [[0, "jl/stand"], [7.6, run, 0, 1.68], [10.71, "pk/frontflip", 1.1]]}, "v": {"path": [[0, v(5.4, YB, -571.0), -110], [7.6, v(5.4, YB, -571.0), -110], [7.95, v(4.6, YB, -572.2), 20], [9.2, v(-0.3, YB, -581.5), 10], [11.19, v(-0.6, YB, -597.4), 0, 2.2], [12.6, v(-0.6, YB - 3.0, -610.0), 0]], "clips": [[0, "jl/stand", 0, 0.8], [7.8, run, 0, 1.68], [11.19, "pk/leap", 1.3]]}, "s": {"path": [[0, v(4.8, YB, -573.6), -90], [7.5, v(4.8, YB, -573.6), -90], [7.85, v(4.1, YB, -574.9), 20], [9.2, v(-1.4, YB, -585.0), 10], [10.79, v(-1.75, YB, -597.4), 0, 2.2], [12.4, v(-1.8, YB - 3.2, -612.0), 0]], "clips": [[0, "jl/stand", 0, 1.1], [7.7, run, 0, 1.68], [10.79, "pk/leap_r", 1.3]]}},
		"cam": [[0, "", [v(7.7, YB + 1.5, -571.6), v(6.3, YB + 1.45, -572.8), 44], [v(7.6, YB + 1.5, -571.7), v(6.3, YB + 1.45, -572.8), 40]],
			[2.1, "", [v(6.3, YB + 1.5, -571.7), v(8.0, YB + 1.45, -573), 42], [v(6.5, YB + 1.5, -571.8), v(8.0, YB + 1.45, -573), 36]],
			[5.6, "", [v(8.7, YB + 1.8, -577.0), v(5.0, YB + 1.0, -569), 56, 0], [v(8.4, YB + 1.7, -576.4), v(5.0, YB + 1.0, -569), 52, 3]],
			[7.55, "", [v(5.6, YB + 1.35, -568.4), v(5.8, YB + 1.0, -574), 66, 3], [v(1.6, YB + 1.45, -579.5), v(0.8, YB + 0.9, -588), 72, -3]],
			[9.2, "p", [v(0.7, 1.45, 3.5), v(-0.1, 0.9, -5), 72, -3], [v(0.2, 1.5, 3.6), v(0, 0.9, -5), 74, 2]]],
		"do": [[0.3, line("okay")], [2.4, line("weird")], [6.0, func() -> void: AudioCues.play("car_crash_2", 2.2); place.spark(v(6.0, YB + 0.05, -570.4), true); bump(0.5)], [6.15, func() -> void: place.spark(Vector3.ZERO, false)], [6.4, cue("car_crash_2", 2.0)], [6.7, line("run")], [7.6, cue("dash_whoosh", 0.8)], [10.75, cue("dash_whoosh", 0.9)], [11.05, cue("dash_whoosh", 0.75)], [11.8, func() -> void: fade(1.0, 0.45)]]})
	return out

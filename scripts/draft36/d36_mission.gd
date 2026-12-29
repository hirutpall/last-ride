class_name D36Mission
extends Node3D
## Draft 36: the order of the finale in the port, its people and its checkpoints. So far M3: "scout" (D36Scout), "cover" (D36Cover, from
## roof to roof); M4: "down", "yard", "gate" (D36Sneak); M5: "boss", "hundred"
## (D36Hundred); "done" (he walks about; M6 comes next). `turn` + 1 ends whatever is running (D36Man). Switch: [d36_mission] enabled.

signal tick(delta: float)

const STEPS := ["scout", "cover", "down", "yard", "gate", "boss", "hundred", "done"]

static var kept := {}         # {step, roof}: where RESTART FROM CHECKPOINT goes on
static var real := false      # he came from the story: the checkpoint is also written into the file

var scene: D36Scene
var eye: D36Eye
var turn := 0
var step := ""
var _run := 0                 # a new one ends the order that was running
var roof := 0
var friends: Array[D36Man] = []      # Arjun, Vikram, Sameer, Kiran
var ramanna: D36Man
var rebels: Array[D36Man] = []       # Basava, Manja, Deva, Hussain
var scout: D36Scout
var cover: D36Cover
var sneak: D36Sneak
var hundred: D36Hundred


static func on() -> bool:
	return Config.has_value("d36_mission", "enabled") and bool(Config.value("d36_mission", "enabled"))


static func m_(key: String) -> Variant:
	return Config.value("d36_mission", key)


func begin(s: D36Scene) -> void:
	scene = s
	eye = D36Eye.new()
	s.add_child(eye)
	eye.begin(s)
	await _cast()
	scout = D36Scout.new()
	scout.mission = self
	add_child(scout)
	await scout.make()
	cover = D36Cover.new()
	cover.mission = self
	add_child(cover)
	await cover.make()
	sneak = D36Sneak.new()
	add_child(sneak)
	sneak.make(self)
	if D36Hundred.on():
		hundred = D36Hundred.new()
		add_child(hundred)
		hundred.make(self)
	if D41Guide.on():
		var guide := D41Guide.new()
		add_child(guide)
		guide.begin(self)


func _process(delta: float) -> void:
	tick.emit(minf(delta, 0.1))
	if D36Steps.on() and step in ["yard", "gate", "done"] and not scene.walk.filmed:      # (on the rooftops he looks from far away)
		for m in rebels:
			if m.visible and not m.rig.in_air:
				if m.steps == null:
					m.steps = D36Steps.new(str(m.name))
				m.steps.hear(m.rig, m.position, scene.walk.at, delta)


func _cast() -> void:
	var spots: Array = m_("friends_at")
	for i in 4:
		var r := D4Rig.new()
		r.setup(HumanoidRig.Look.PLAYER, Config.value("d18_opening", "friend_shirts")[i], false, Config.value("d18_opening", "friend_trousers")[i])
		var m := D36Man.make(self, r, ["Arjun", "Vikram", "Sameer", "Kiran"][i])
		D18Suit.friend(r, i)
		_at(m, spots[i])
		friends.append(m)
		await get_tree().process_frame
	var d := D24Rebel.clothes(Config.value("d24_story", "driver"))
	ramanna = D36Man.make(self, d, str(D36Finale.t_("driver_name")))
	D27Cast.one(d, "island_driver", 0)
	_at(ramanna, m_("ramanna_at"))
	var list: Array = Config.value("d24_quests", "rebels")
	for i in 4:
		var plain: Dictionary = (list[i] as Dictionary).duplicate()
		plain["scarf"] = not D24Blaze.allowed()
		var r := D24Rebel.clothes(plain)
		var m := D36Man.make(self, r, str(plain["name"]))
		if D24Blaze.allowed():
			D24Blaze.wear(r, i)
		_at(m, (m_("rebels_at") as Array)[i])
		rebels.append(m)
		await get_tree().process_frame


## `spot`: [place, yaw in degrees, clip].
func _at(m: D36Man, spot: Array) -> void:
	m.moves()
	scene.port.shape_light(m.rig)
	m.home = spot[0]
	m.home_yaw = deg_to_rad(spot[1])
	m.doing = spot[2]
	m.reset()


## The people on his own roof; nobody sees them while he looks at the port.
func up_here(yes: bool) -> void:
	for m: D36Man in friends + [ramanna]:
		D19Street.sleep(m.rig, not yes)


func run(from := {}) -> void:
	_run += 1
	var mine := _run
	step = str(from.get("step", "scout"))
	roof = int(from.get("roof", 0))
	if not step in STEPS or step in ["boss", "hundred"] and hundred == null:
		step = "scout"
	var fresh := true      # (from a checkpoint or skipped to: he is put there)
	while step != "done":
		if step != "hundred":      # (that one keeps more: D36Hundred._keep)
			keep(step, roof)
		turn += 1
		if not step in ["scout", "cover"]:
			_down_there()
		match step:
			"scout":
				await scout.play()
			"cover":
				await cover.play(roof)
			"down":
				await sneak.down()
			"yard":
				await sneak.yard(fresh)
			"gate":
				await sneak.gate(fresh)
			"boss":
				await hundred.boss(fresh)
			"hundred":
				await hundred.hundred(fresh, from)
		if _run != mine:      # (skipped: another one goes on)
			return
		fresh = false
		_next()
	_done(fresh)


func _next() -> void:
	if step == "cover" and roof < D36Cover.ACTS.size() - 1:
		roof += 1
		return
	roof = 0
	step = STEPS[STEPS.find(step) + 1]
	if step in ["down", "yard", "gate"] and not bool(D36Sneak.s_("enabled")):
		step = "boss"
	if step in ["boss", "hundred"] and hundred == null:
		step = "done"


## The scouting and the rifle are over: everybody is awake and about.
func _down_there() -> void:
	if eye.mode != "" or sneak.company == null:
		cover.all_clear()
		eye.stop()
		if sneak.company == null:
			up_here(true)
	scene.show_test(step == "done")


func eye_dark(to: float, seconds: float) -> void:
	eye.visible = true
	await eye.dark(to, seconds)
	if to == 0.0 and eye.mode == "":
		eye.visible = false


func _done(fresh := true) -> void:
	step = "done"
	turn += 1
	keep("done", 0)
	_down_there()
	if hundred:
		hundred.at_goal(fresh)
	else:
		sneak.inside(fresh)
	var me := turn
	for l: Array in m_("done"):
		scene.say("%s:  %s" % [l[0], l[1]] if l[0] != "" else l[1])
		await get_tree().create_timer(4.5, false).timeout
		if turn != me:
			return


## SKIP AREA: the rest of this step.
func skip() -> bool:
	if step == "done":
		return false
	turn += 1
	_run += 1
	match step:
		"scout":
			scout.tidy()
		"cover":
			cover.clear_roof(roof)
		_:
			sneak.tidy()
			if hundred:
				hundred.stop()
	eye._dark.color.a = 0.0
	_next()
	run({"step": step, "roof": roof})
	return true


static func keep(step_: String, roof_: int, more := {}) -> void:
	kept = {"step": step_, "roof": roof_}
	kept.merge(more)
	if real and D28Checkpoint.on():
		D28Checkpoint.write("port", kept)
	print("[D36Mission] checkpoint %s %d (d36_mission.gd keep)" % [step_, roof_])

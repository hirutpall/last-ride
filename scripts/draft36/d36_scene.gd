class_name D36Scene
extends Node3D
## Draft 36: the port of the finale (scenes/port.tscn). So far M2 in grey blocks: Player 1 walks and climbs in it, nobody else is there.
## From the pause menu: PORT (TEST) ([d36_port] button). D36Test: the buttons for trying it out.

var port: D36Port
var walk: D22Walk
var watch: D24Watch
var test: D36Test
var mission: D36Mission
var ready_ := false


static func on() -> bool:
	return D36Port.on()


static func go(tree: SceneTree) -> void:
	D17GameSpeed.reset()
	AudioCues.stop_all()
	D22Swap.to(tree, str(Config.value("d36_port", "scene")))


func _ready() -> void:
	D18Story.suit = true
	var cover := D36Loading.on_top(self)
	await get_tree().process_frame
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	port = D36Port.new()
	add_child(port)
	await port.build()
	walk = D22Walk.new()
	add_child(walk)
	await walk.begin(port, D36Plan.START, 0.0)
	walk.cam.far = D36Port.p_("far_low" if D19Detail.low() else "far")
	watch = D36Watch.new() if D36Mission.on() else D29Watch.new()
	add_child(watch)
	await watch.begin(walk)
	watch.safe = {"at": D36Plan.START, "yaw": 0.0}
	if D36Test.on():
		test = D36Test.new()
		add_child(test)
		test.begin(self)
	var from := D28Checkpoint.take("port")
	if D36Mission.on():
		if from.is_empty() and not again:      # (new here)
			D36Mission.real = from_story
		elif not from.is_empty():
			D36Mission.real = true
			D36Mission.kept = from["data"]
		mission = D36Mission.new()
		add_child(mission)
		await mission.begin(self)
	print("[D36Scene] ready after %d ms (d36_scene.gd)" % (Time.get_ticks_msec() - t))
	ready_ = true
	cover.queue_free()
	if mission:
		var goes_on := again or not from.is_empty()
		again = false
		from_story = false
		mission.run(D36Mission.kept if goes_on else {})
		return
	for s: String in Config.value("d36_port", "hints"):
		say(s)
		await get_tree().create_timer(6.5, false).timeout


func say(s: String) -> void:
	watch.sniper.say(s)


## Puts him there at once; there he also wakes up after a fall.
func go_to(p: Vector3, yaw: float) -> void:
	watch.safe = {"at": p, "yaw": yaw}
	walk.put(p + Vector3.UP * 0.05, yaw)


static var again := false          # RESTART: on from the last checkpoint
static var from_story := false     # BEGIN THE FINALE on the island


## RESTART FROM CHECKPOINT / RESTART SCENE of the pause menu.
static func restart(tree: SceneTree, film: bool) -> void:
	again = not film
	D17GameSpeed.reset()
	AudioCues.stop_all()
	D22Swap.again(tree)


## The buttons of the test are only there while he walks about.
func show_test(yes: bool) -> void:
	if test:
		test.visible = yes


## SKIP AREA in the pause menu: on to the next part.
func skip_area() -> void:
	if mission and mission.skip():
		return
	if test:
		test.next_place()


func _process(_delta: float) -> void:
	if ready_ and not walk.busy and walk.at.y < -3.0:
		walk.put(watch.safe["at"], watch.safe["yaw"])

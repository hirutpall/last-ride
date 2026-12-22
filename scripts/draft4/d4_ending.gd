class_name D4Ending
extends Node
## How a Draft 4 fight ends (GDD "Endings in Draft 4"), Milestone 9:
##  - Player 1 is defeated (health 0): he falls, the drivers stand down, and
##    after [defeat] police_delay the police arrive; the game ends (for now).
##  - "Drivers left" reaches 0 (every driver out for good): after the same
##    pause the police arrive and the mission ends (designer decision, kept
##    from Draft 3).
##  - Milestone 10: the 180 s countdown ([countdown]) reaches 00:00: the
##    police arrive and the mission ends. It runs in game time (a hit freeze
##    or debug slow motion slows it too), is paused for the whole of every
##    finisher (its hit stops included), and stops for good when Player 1
##    is defeated or the last driver goes out (even mid-finisher).
## The police car (Draft 3's PoliceCar) drives in from the side and stops in
## front of Player 1 as the camera sees it; then the end screen shows with
## Restart.
##   var ending := D4Ending.new(); add_child(ending); ending.begin(fight, hud, camera)
## Numbers: [defeat] and [d4_health] in the data file.

signal police_called(reason: String)
signal ended(reason: String)

var fight: D4Fight
var hud: D4Hud
var camera: Node3D
var police: PoliceCar
## True once the police are called.
var is_over := false
## "defeated", "all_out" or (Milestone 10) "time_up"; "" until then.
var reason := ""
## Milestone 10: seconds left on the countdown; false once it has stopped.
var time_left := 180.0
var counting := false
## Draft 17: set by the tutorial: no countdown and the police never come.
var no_police := false
## Draft 18 (D18Fight): called with "all_out" or "defeated" instead of the police.
var story_end: Callable
## Draft 6 (designer decision): the last driver's finisher ends the fight,
## even if hostile NPCs still fight. false: Draft 5 (every enemy out).
var end_on_last_driver := false
## Draft 10 Y4: when set ([from, to], world points), the police drive in along
## this route (the fight yard's far-end gap to just past the fight) instead
## of across the camera's view. Set by main.gd after a lane run.
var police_route: Array = []
var police_route_time := 3.0


func begin(f: D4Fight, h: D4Hud, cam: Node3D) -> void:
	fight = f
	hud = h
	camera = cam
	police = PoliceCar.new()
	police.name = "Police"
	add_child(police)
	police.visible = false
	# Milestone 11: the siren is the police_siren cue (audio folder) when its
	# file is there; otherwise the car keeps its own built-in siren.
	var siren := AudioCues.stream_of("police_siren")
	if siren:
		police._siren.stream = siren
	time_left = float(Config.value("countdown", "duration"))
	counting = true
	h.set_countdown(time_left)
	f.player_defeated.connect(func() -> void:
		counting = false
		_call_after_pause("defeated"))
	f.driver_out.connect(func(_d: Node3D) -> void:
		if (f.drivers_left() == 0 if end_on_last_driver else f.enemies_left() == 0) and not f.player.is_defeated():
			counting = false  # the clock stops at the last driver out
			_call_after_pause("all_out"))


func _call_after_pause(why: String) -> void:
	if is_over or no_police:
		return
	await get_tree().create_timer(float(Config.value("defeat", "police_delay")), true, false, true).timeout
	if story_end.is_valid():
		is_over = true
		reason = why
		story_end.call(why)
		ended.emit(why)
		return
	police_arrive(why)


## The police drive in and the fight ends. `why`: "defeated", "all_out" or
## "time_up".
func police_arrive(why: String) -> void:
	if is_over or no_police:
		return
	is_over = true
	counting = false
	reason = why
	police_called.emit(why)
	fight.end_fight()
	# In front of Player 1 as the camera sees it, driving across the view.
	var p := fight.player.global_position
	var forward := Vector3.FORWARD
	var across := Vector3.RIGHT
	if camera:
		forward = -camera.global_transform.basis.z
		across = camera.global_transform.basis.x
	forward.y = 0.0
	across.y = 0.0
	forward = forward.normalized() if forward.length() > 0.01 else Vector3.FORWARD
	across = across.normalized() if across.length() > 0.01 else Vector3.RIGHT
	var stop := p + forward * float(Config.value("d4_health", "police_side"))
	stop.y = 0.0
	police.visible = true
	if police_route.size() == 2:  # Draft 10 Y4: in through the yard's far end
		police.arrive(police_route[0], police_route[1], police_route_time)
	else:
		police.arrive(stop - across * float(Config.value("defeat", "police_start_behind")), stop,
				float(Config.value("defeat", "police_drive_time")))
	await police.arrived
	await get_tree().create_timer(float(Config.value("defeat", "end_screen_delay")), true, false, true).timeout
	var total := fight.drivers.filter(func(d: Node3D) -> bool: return not d.is_npc).size()
	var out := maxi(total - fight.drivers_left(), 0)
	if why == "defeated":
		hud.show_end_screen("THE POLICE ARRIVED",
			"Player 1 was beaten down. Drivers put out: %d of %d.\nThe police broke up the fight. Game over (for now)." % [out, total])
	elif why == "all_out":
		hud.show_end_screen("THE POLICE ARRIVED",
			"All %d drivers put out with %s left on the clock.\nThe police broke up the fight. Mission over." % [total, D4Hud.clock(time_left)])
	else:
		hud.show_end_screen("THE POLICE ARRIVED",
			"Time's up. Drivers put out: %d of %d.\nThe police broke up the fight. Mission over." % [out, total])
	ended.emit(why)


## Milestone 10: the countdown. Game time; nothing while a finisher plays.
func _process(delta: float) -> void:
	if not counting or fight == null or no_police:
		return
	if fight.finisher_running:
		return  # paused for the finisher (GDD)
	if fight.countdown_hold:
		return  # Draft 7: paused for the cigarette taunt's animation (D7Taunt)
	time_left = maxf(time_left - delta, 0.0)
	hud.set_countdown(time_left)
	if time_left <= 0.0:
		police_arrive("time_up")


## DEBUG: takes `seconds` off the countdown.
func skip_time(seconds: float) -> void:
	if counting:
		time_left = maxf(time_left - seconds, 0.0)
		hud.set_countdown(time_left)

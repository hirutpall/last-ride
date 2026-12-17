class_name FreeflowEnding
extends Node
## How a Draft 3 fight ends: the police arrive (GDD "Fight endings").
##  - The visible 180 s countdown starts when the fight begins (begin()).
##    At 00:00 the police arrive and the mission ends.
##  - Player 1 defeated: he falls, the drivers stand down, and after a short
##    pause the police arrive early.
##  - "Drivers left" reaches 0 (every driver put out, none on the way): after
##    the same short pause the police arrive early (designer decision).
## The police car drives in along the road from behind and stops beside the
## fight; then everyone stops and the end screen shows.
## Numbers come from [countdown] and [defeat] in the data file.

signal police_called(reason: String)
signal ended(reason: String)

var fight: FreeflowFight
var hud: FreeflowHud
var police: PoliceCar
var is_over := false
## Seconds left on the countdown.
var time_left := 180.0
## False until begin(), and once the police are called.
var counting := false
## A point on the road and the road's direction (the way traffic drives).
var road_point := Vector3.ZERO
var road_direction := Vector3.FORWARD

var _start_behind: float
var _drive_time: float
var _end_delay: float


## Starts the countdown and watches `f` for Player 1's defeat; shows the end
## screen on `h`. The police use the road through `on_road` along `along`.
func begin(f: FreeflowFight, h: FreeflowHud, on_road := Vector3.ZERO, along := Vector3.FORWARD) -> void:
	fight = f
	hud = h
	road_point = on_road
	road_direction = Vector3(along.x, 0, along.z).normalized()
	_start_behind = Config.value("defeat", "police_start_behind")
	_drive_time = Config.value("defeat", "police_drive_time")
	_end_delay = Config.value("defeat", "end_screen_delay")
	police = PoliceCar.new()
	police.name = "Police"
	add_child(police)
	f.player_defeated.connect(func() -> void:
		await get_tree().create_timer(Config.value("defeat", "police_delay")).timeout
		police_arrive("defeated"))
	f.drivers_left_changed.connect(_on_drivers_left_changed)
	time_left = Config.value("countdown", "duration")
	counting = true
	h.set_countdown(time_left)


func _process(delta: float) -> void:
	if not counting:
		return
	time_left = maxf(time_left - delta, 0.0)
	hud.set_countdown(time_left)
	if time_left <= 0.0:
		police_arrive("time_up")


## Every driver is out and none are on the way: call the police.
func _on_drivers_left_changed(count: int) -> void:
	if count > 0 or is_over:
		return
	counting = false  # the clock stops at the last finisher
	await get_tree().create_timer(Config.value("defeat", "police_delay")).timeout
	police_arrive("all_out")


## DEBUG: takes `seconds` off the countdown.
func skip_time(seconds: float) -> void:
	if counting:
		time_left = maxf(time_left - seconds, 0.0)


## The police drive in and the fight ends. `reason`: "defeated", "all_out"
## or "time_up".
func police_arrive(reason: String) -> void:
	if is_over:
		return
	is_over = true
	counting = false
	police_called.emit(reason)
	fight.end_fight()
	# Along the road from behind, stopping level with the fight.
	var p := fight.player.global_position
	var along := (p - road_point).dot(road_direction)
	var stop := road_point + road_direction * (along - 4.0)
	stop.y = 0.0
	police.arrive(stop - road_direction * _start_behind, stop, _drive_time)
	await police.arrived
	await get_tree().create_timer(_end_delay).timeout
	if reason == "defeated":
		hud.show_end_screen("THE POLICE ARRIVED",
			"Player 1 was beaten down.\nThe police broke up the fight. Game over (for now).")
	elif reason == "all_out":
		hud.show_end_screen("THE POLICE ARRIVED",
			"All %d drivers put out with %s left on the clock.\nThe police broke up the fight. Mission over." % [
				fight.out_drivers.size(), hud.countdown_label.text])
	else:
		var out := fight.out_drivers.size()
		hud.show_end_screen("THE POLICE ARRIVED",
			"Time's up. Drivers put out: %d of %d.\nThe police broke up the fight. Mission over." % [
				out, out + fight.drivers.size()])
	ended.emit(reason)

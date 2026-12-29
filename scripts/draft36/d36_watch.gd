class_name D36Watch
extends D24Watch
## Draft 36: the guards of the port who walk about on the ground (D22Sentry, as in the palace): their rounds are in [d36_sneak] guards.
## `asleep`: they are not there yet (scouting, the rooftops). Whoever is sure of Player 1 calls `on_seen`: then this part begins again.

var asleep := true
var on_seen := Callable()
var fights := false          # M5: seen = a fight (D22Shootout), not from anew


func begin(w: D22Walk) -> void:
	await super(w)
	blind = true


func _new_sniper() -> D22Sniper:
	return D29Watch.D29Nurse.new()


func _plan_rounds() -> void:
	var list: Array = Config.value("d36_sneak", "guards")
	for i in list.size():      # one guard: [[place, seconds, looks to (degrees), what he does], ...]
		var round_: Array = (list[i] as Array).map(func(e: Array) -> Array: return [e[0], e[1], Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(e[2])), e[3]])
		var g := D22Sentry.new()
		add_child(g)
		g.setup(self, i, -1, 0, round_)
		g.visible = false
		guards.append(g)
		walk.enemies.append(g)      # (near one of them he goes bent low)


func wake(yes: bool) -> void:
	asleep = not yes
	blind = not yes
	for g in guards:
		g.visible = yes


## Other guards from now on (M5: the hundred).
func use(men: Array[D22Sentry]) -> void:
	for g in guards:
		g.show_him(false)
		g.visible = false
		walk.enemies.erase(g)
	guards = men
	for g in guards:
		if not g in walk.enemies:
			walk.enemies.append(g)


func all_back() -> void:
	for g in guards:
		g.reset()


func _process(delta: float) -> void:
	if not asleep:
		super(delta)


func can_be_seen() -> bool:
	return not asleep and super()


## In M5 he wakes up at the checkpoint, not at the last quiet place.
func _remember(delta: float) -> void:
	if not fights:
		super(delta)


## No tokens here: who begins again would get them twice.
func _bounty() -> void:
	pass


func spotted(g: D22Sentry) -> void:
	if fights:
		super(g)
		return
	if blind or first and first.spoils(g):
		return
	AudioCues.play("heavy_warning", 0.9)
	caught.emit(g)
	print("[D36Watch] seen by %s at %s (d36_watch.gd spotted; [d36_sneak] guards)" % [g.name, walk.at.snapped(Vector3.ONE * 0.1)])
	if on_seen.is_valid():
		on_seen.call()

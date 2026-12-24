class_name D5Glow
extends Node
## The Draft 5 glows (GDD "Glows"): a soft, cheap tint laid over a body's
## boxes (a material overlay; never a full-screen effect).
##  - red: the enemy Player 1 would hit next. Asked every frame with the very
##    same choice his strike uses (D4Fight.pick_target with his stick
##    direction, or the nearest in front of the camera with the stick
##    untouched); while a strike is under way, the one he is striking.
##  - blue: allies (set_glow(body, "blue"), for as long as they fight).
##  - yellow: Player 1 during his taunt (set_glow(player, "yellow")).
## Colours, strength and the slow pulse: [d5_glow].
##
##   var glow := D5Glow.new(); add_child(glow); glow.watch(fight, camera)

signal target_changed(target: Node3D)

const KINDS := ["red", "blue", "yellow", "orange"]  # (orange: Draft 6 power-up taunt)

var fight: D4Fight
var view: Node3D
var enabled := true
## The enemy now glowing red (null: none).
var target: Node3D
## Bodies with a blue or yellow glow: body -> kind.
var marked := {}

var _materials := {}
var _lit := {}  # body -> the kind its boxes show now ("" = none)
var _t := 0.0


func watch(f: D4Fight, camera: Node3D) -> void:
	fight = f
	view = camera
	for kind: String in KINDS:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Config.value("d5_glow", kind)
		_materials[kind] = m


## Gives `body` (Player 1, a driver, an NPC) a "blue" or "yellow" glow, or
## takes it away with "".
func set_glow(body: Node3D, kind: String) -> void:
	if kind == "":
		marked.erase(body)
	else:
		marked[body] = kind


func _process(delta: float) -> void:
	if fight == null:
		return
	_t += delta
	# The slow pulse: every glow of a colour breathes together.
	var rate := float(Config.value("d5_glow", "pulse_rate"))
	var amount := float(Config.value("d5_glow", "pulse_amount"))
	for kind: String in KINDS:
		var base: Color = Config.value("d5_glow", kind)
		var c := base
		c.a = base.a * (1.0 - amount * 0.5 + amount * 0.5 * sin(TAU * rate * _t))
		(_materials[kind] as StandardMaterial3D).albedo_color = c
	var now := _pick()
	if now != target:
		target = now
		target_changed.emit(target)
	var want := {}
	if enabled:
		for body: Node3D in marked:
			if is_instance_valid(body):
				want[body] = marked[body]
		if target:
			want[target] = "red"  # red wins over a body's other glow
	for body: Node3D in _lit.keys():
		if not want.has(body):
			_tint(body, "")
	for body: Node3D in want:
		if _lit.get(body, "") != want[body]:
			_tint(body, want[body])


## Who Player 1 would hit next (none once the fight is over or he is down).
func _pick() -> Node3D:
	var p := fight.player
	if p == null or fight.over or p.is_defeated():
		return null
	if p.state in [D4Player.State.STRIKE, D4Player.State.DASH_IN, D4Player.State.FINISHER] \
			and p.target and is_instance_valid(p.target) and not p.target.is_out():
		return p.target
	return fight.pick_target(p, p.move_direction(), view)


func _tint(body: Node3D, kind: String) -> void:
	if not is_instance_valid(body):
		_lit.erase(body)
		return
	var rig: Node = body.get("rig") if body.get("rig") != null else body
	if rig is D4Rig:
		var m: Material = _materials[kind] if kind != "" else null
		for piece: MeshInstance3D in rig._pieces:
			piece.material_overlay = m
		if D19Clothes.of(rig):
			for part in D19Clothes.of(rig).skins():
				part.material_overlay = m
	if kind == "":
		_lit.erase(body)
	else:
		_lit[body] = kind

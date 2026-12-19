class_name D7FistSparks
extends Node
## Draft 7 Milestone 5: fist sparks (GDD "Fist sparks"). On every
## counter-strike a small burst of sparks (CPU particles, no light) flies off
## the fist that strikes. The fists alternate left, right, left...; one chain
## starts with the left fist and the next with the right. A chain restarts
## after [d7_sparks] chain_restart seconds without a counter-strike, or when
## Player 1 takes a hit.
## The left fist really throws the punch: before each counter-strike this
## sets D4Player.counter_fist, and D4Player._begin_strike plays the mirrored
## clip (D7MirrorAnim) for "Left".
##
##   var s := D7FistSparks.new(); add_child(s); s.watch(fight)
##
## Log line per spark: "[D7FistSparks] Left fist (chain 2, strike 1)".

const B := "mixamorig_"

var fight: D4Fight
## For tests: the fists so far, in order, and the chain count.
var fists: Array[String] = []
var chains := 0

var _in_chain := 0       # counter-strikes so far in this chain
var _chain_start := "Right"  # flips at each new chain (the first is Left)
var _since := 1000.0     # game seconds since the last counter-strike
var _fist := "Right"     # the fist of the counter-strike under way
var _mesh: SphereMesh


func watch(f: D4Fight) -> void:
	fight = f
	if bool(Config.value("d7_sparks", "mirror")):
		D7MirrorAnim.install(f.player.rig)
	f.counter_strike_started.connect(_on_counter_strike)
	f.counter_landed.connect(func(_d: Node3D, _p: int) -> void: _burst())
	f.counter_blocked.connect(func(_d: Node3D) -> void: _burst())
	f.player_hit.connect(func(_d: Node3D) -> void: _in_chain = 0)
	_mesh = SphereMesh.new()
	var s := float(Config.value("d7_sparks", "size"))
	_mesh.radius = s
	_mesh.height = s * 2.0
	_mesh.radial_segments = 4
	_mesh.rings = 2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Config.value("d7_sparks", "color")
	_mesh.material = m


func _process(delta: float) -> void:
	_since += delta


## A counter-strike begins: which fist throws it.
func _on_counter_strike(_d: Node3D) -> void:
	if not bool(Config.value("d7_sparks", "enabled")):
		fight.player.counter_fist = ""
		return
	if _in_chain == 0 or _since > float(Config.value("d7_sparks", "chain_restart")):
		_in_chain = 0
		_chain_start = "Left" if _chain_start == "Right" else "Right"
		chains += 1
	var left_turn := _in_chain % 2 == 0
	_fist = _chain_start if left_turn else ("Right" if _chain_start == "Left" else "Left")
	_in_chain += 1
	_since = 0.0
	fight.player.counter_fist = _fist if bool(Config.value("d7_sparks", "mirror")) else "Right"
	if not bool(Config.value("d7_sparks", "mirror")):
		_fist = "Right"


## The blow lands (or is blocked): sparks at that fist.
func _burst() -> void:
	if not bool(Config.value("d7_sparks", "enabled")):
		return
	var p := fight.player
	var sk: Skeleton3D = p.rig.skeleton
	var bi := sk.find_bone(B + _fist + "Hand")
	if bi < 0:
		return
	var at := (sk.global_transform * sk.get_bone_global_pose(bi)).origin
	var n := func(k: String) -> float: return float(Config.value("d7_sparks", k))
	var e := CPUParticles3D.new()
	e.mesh = _mesh
	e.amount = int(n.call("count"))
	e.one_shot = true
	e.explosiveness = 1.0
	e.lifetime = n.call("life")
	e.direction = -p.global_transform.basis.z
	e.spread = 70.0
	e.initial_velocity_min = n.call("speed") * 0.4
	e.initial_velocity_max = n.call("speed")
	e.gravity = Vector3(0, -6.0, 0)
	e.scale_amount_min = 0.5
	e.scale_amount_max = 1.2
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fight.add_child(e)
	e.global_position = at
	e.emitting = true
	e.finished.connect(e.queue_free)
	fists.append(_fist)
	print("[D7FistSparks] %s fist (chain %d, strike %d) (d7_fist_sparks.gd; [d7_sparks])" % [_fist, chains, _in_chain])

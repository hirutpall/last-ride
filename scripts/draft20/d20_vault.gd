class_name D20Vault
extends RefCounted
## Draft 20: somebody else than Player 1 goes over a low thing on the roof (D20Roof.LOW):
## the enemies (D20Enemy) and the friends (D20Friend). The clips are those of the parkour.
##   var v := D20Vault.start(body, rig, roof, way, room)   null: nothing there, or no place to land
##   if v.step(delta): v = null                            every physics frame; true = he has landed

var body: Node3D
var rig: D4Rig
var from := Vector3.ZERO
var to := Vector3.ZERO
var up := 0.3
var secs := 0.5
var _t := 0.0
static var _turn := 0

## His moves over it, in turn: clip -> how much lower than the thing his hips' way may be
## (as D20Parkour._vault). With a weapon in his hands only those that need one hand or none.
const LOW_ONES := {"hurdle": 0.4, "hurdle_r": 0.4}
const HIGH_ONES := {"vault": 0.55, "vault_r": 0.55, "kong": 0.4, "stepon": -0.02, "dive": 0.3}
const ARMED_ONES := {"vault": 0.55, "stepon": -0.02, "stepon_r": -0.02}


## `way`: where he goes (length 1); `room`: metres he may use at most.
static func start(who: Node3D, his: D4Rig, roof: D20Roof, way: Vector3, room: float, armed := false) -> D20Vault:
	var o := roof.obstacle(who.global_position, way, 1.1)
	if o.is_empty() or float(o.far) > room:
		return null
	var after := 1.1
	while not roof.clear(who.global_position + way * (float(o.far) + after)):  # (a shorter or longer landing)
		after = 0.75 if after == 1.1 else (1.6 if after == 0.75 else 9.0)
		if after > 2.0:
			return null
	var long := float(o.far) + after
	var list: Dictionary = LOW_ONES if float(o.high) <= 0.55 else (ARMED_ONES if armed else HIGH_ONES)
	_turn += 1
	var kind: String = list.keys()[_turn % list.size()]
	var v := D20Vault.new()
	v.body = who
	v.rig = his
	v.from = who.global_position
	v.to = who.global_position + way * long
	v.up = maxf(float(o.high) - float(list[kind]), 0.3)
	v.secs = long / D20Parkour._f("enemy_over_speed")
	who.rotation.y = atan2(-way.x, -way.z)
	var clip := "pk/" + kind
	his.play(clip, his.length_of(clip) / v.secs, 0.0)
	return v


func step(delta: float) -> bool:
	_t += delta
	var k := clampf(_t / secs, 0.0, 1.0)
	var p := from.lerp(to, k)
	body.global_position = Vector3(p.x, 0.0, p.z)
	rig.position.y = up * 4.0 * k * (1.0 - k)
	if k < 1.0:
		return false
	land()
	return true


## Also when something hits him in the air.
func land() -> void:
	rig.position.y = 0.0

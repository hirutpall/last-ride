class_name D7ChargeAura
extends Node
## Draft 7 designer change: a purple aura (D5Aura's ring and rising sparks,
## in [d7_charge_aura] color) round a brute from the start of his shoulder
## charge (the rage over the warning) until the charge is over (run and
## recovery, or cut short). It fades out, then is freed.
##
##   var a := D7ChargeAura.new(); add_child(a); a.watch(fight)
##
## The charges come from D6Attacks.running (fight.specials).

var fight: D4Fight
## For tests: driver -> his aura.
var auras := {}


func watch(f: D4Fight) -> void:
	fight = f


func _process(_delta: float) -> void:
	if fight == null or not bool(Config.value("d7_charge_aura", "enabled")):
		return
	var attacks: Variant = fight.get("specials")
	var charging := {}
	if attacks != null:
		for d: Node3D in attacks.running:
			if is_instance_valid(d) and (attacks.running[d] as Dictionary).kind == "charge":
				charging[d] = true
	for d: Node3D in charging:
		if not auras.has(d):
			var aura := D5Aura.new()
			aura.name = "ChargeAura"
			aura.color = Config.value("d7_charge_aura", "color")
			d.add_child(aura)
			aura.set_on(true)
			auras[d] = aura
	for d: Node3D in auras.keys():
		if charging.has(d) and is_instance_valid(d):
			continue
		var aura: D5Aura = auras[d]
		auras.erase(d)
		if is_instance_valid(aura):
			aura.set_on(false)
			get_tree().create_timer(float(Config.value("d7_charge_aura", "fade_out"))).timeout.connect(func() -> void:
				if is_instance_valid(aura):
					aura.queue_free())

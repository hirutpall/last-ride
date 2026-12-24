class_name HumanoidBody
extends RefCounted
## Gives a ride-and-shop character (Player, Driver) a jointed humanoid
## instead of its old capsule, so Player 1 and Driver A look the same in the
## auto, at the shops, at the snap and in the fight. With [draft4] fight on
## that is the Draft 4 model (D4Rig: Player 1's look, Driver A as the Fat
## build); otherwise the Draft 3 one (HumanoidRig).
##
##   rig = HumanoidBody.dress(model_node, HumanoidBody.Who.PLAYER)
##   HumanoidBody.animate(rig, character_velocity)   # every physics frame
##
## The capsule meshes in the Model node are hidden; the rig is added to the
## Model node, so it turns with it.

enum Who { PLAYER, DRIVER_A }

## Speed (m/s) above which the character plays its walk.
const WALK_ABOVE := 0.3


## True when the real game uses the Draft 4 models and fight.
static func draft4() -> bool:
	return bool(Config.value("draft4", "fight"))


## A humanoid in the outfit of `who` (Driver A: khaki shirt, his own
## trousers and towel), added to `model`. Hides the old capsule meshes.
static func dress(model: Node3D, who: Who) -> Node3D:
	for child in model.get_children():
		if child is MeshInstance3D:
			child.visible = false
	var rig := make(who)
	rig.name = "Humanoid"
	model.add_child(rig)
	rig.play("idle")
	return rig


## A humanoid (not yet in the scene) in the outfit of `who`.
static func make(who: Who) -> Node3D:
	if draft4():
		var d4 := D4Rig.new()
		if who == Who.PLAYER:
			d4.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
			D25Hero.put(d4, "casual")  # Draft 25: the figure made in Blender
		else:
			d4.build = D4Builds.from_name(str(Config.value("d4_builds", "driver_a_build")))
			var towels: Array = Config.value("humanoid", "driver_towels")
			var trousers: Array = Config.value("humanoid", "driver_trouser_colors")
			d4.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"), towels[0], trousers[0])
		return d4
	var rig := HumanoidRig.new()
	outfit(rig, who)
	return rig


## Sets up `rig` in the outfit of `who` (also used for the seated pair in
## the auto).
static func outfit(rig: HumanoidRig, who: Who) -> void:
	if who == Who.PLAYER:
		rig.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	else:
		var towels: Array = Config.value("humanoid", "driver_towels")
		var trousers: Array = Config.value("humanoid", "driver_trouser_colors")
		rig.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"), towels[0], trousers[0])


## Walk while moving, stand while still.
static func animate(rig: Node3D, velocity: Vector3) -> void:
	if rig == null:
		return
	var moving := Vector2(velocity.x, velocity.z).length() > WALK_ABOVE
	var want := "walk" if moving else "idle"
	if rig.current() != want:
		rig.play(want)

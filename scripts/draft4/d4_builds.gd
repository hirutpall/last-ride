class_name D4Builds
extends RefCounted
## Draft 4 driver body builds (GDD "Driver builds"): Fat, Normal, Thin and
## tall. All share one skeleton and one animation set; only the body shape
## and (from Milestone 4) the fighting numbers differ. Every number is in
## [d4_builds] in the data file.
##
## Driver A, the original auto driver, is always the Fat build. Drivers B to
## F get a build at random each fight.

enum Build { FAT, NORMAL, THIN }


## The build's name in the data file ("fat", "normal", "thin").
static func name_of(build: int) -> String:
	return str(Config.value("d4_builds", "names")[build])


## A build index from its name in the data file.
static func from_name(build_name: String) -> int:
	var names: Array = Config.value("d4_builds", "names")
	var i := names.find(build_name)
	return i if i >= 0 else Build.NORMAL


## Builds for Drivers A to F for one fight: A from the data file (Fat),
## B to F at random.
static func pick_for_fight(rng: RandomNumberGenerator) -> Array[int]:
	var builds: Array[int] = [from_name(str(Config.value("d4_builds", "driver_a_build")))]
	for i in 5:
		builds.append(rng.randi_range(0, Build.size() - 1))
	return builds


## Body-shape scales of `build` (see [d4_builds] in the data file).
static func shape(build: int) -> Dictionary:
	var out := {}
	for key: String in ["width", "torso_width", "depth", "limbs", "leg_length", "torso_length", "arm_length"]:
		out[key] = float(Config.value("d4_builds", key)[build])
	return out


## Damage per hit on Player 1 for `build` (used from Milestone 4).
static func damage(build: int) -> float:
	return Config.value("d4_builds", "damage")[build]


## Seconds between swings for `build`, before randomising (Milestone 4).
static func swing_interval(build: int) -> float:
	return Config.value("d4_builds", "swing_interval")[build]

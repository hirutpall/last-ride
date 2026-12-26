class_name D28Stick
extends RefCounted
## Draft 28: how far the stick on the screen is pushed decides how he goes: below `walk_below` (0.7) he walks, right through
## (`full`) he sprints, between them from the one to the other. Used by D22Walk._step_walk (palace, roofs, island) and
## D21Hangar._step_walk; RUN (D22Walk.run_on) is what switches the parkour on. The fights: [d4_player] run_from_stick.
## Keyboard: walks, SHIFT = RUN. Parkour events do not ask here. Numbers: [d28_stick].

const JOG := 0.3    # from this part of the way on he runs, not walks


static func on() -> bool:
	return Config.has_value("d28_stick", "enabled") and bool(Config.value("d28_stick", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d28_stick", key))


## 0 = walks .. 1 = sprints.
static func push(length: float) -> float:
	return clampf(inverse_lerp(f("walk_below"), f("full"), length), 0.0, 1.0) if on() else 0.0

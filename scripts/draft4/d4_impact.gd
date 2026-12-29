class_name D4Impact
extends Node3D
## Impact feel for the Draft 4 fight (GDD "Impact feel"), cheap on phones:
##  - a flash and a few sparks at the contact point of every hit;
##  - a small camera shake (bigger on heavy hits and when Player 1 is hit);
##  - a tiny hit freeze on heavy hits (the chain's big hit; knockdowns call
##    freeze() from Milestone 7).
## It only listens to D4Fight's signals:
##   var impact := D4Impact.new(); add_child(impact); impact.watch(fight, camera)
## Numbers: [d4_impact] in the data file.

## For tests: flashes shown so far, and whether a freeze is running.
var flashes := 0
var frozen := false

var fight: D4Fight
var camera: D4Camera
var _n := {}
var _flash_mesh: QuadMesh
var _spark_mesh: QuadMesh
var _freeze_until := 0
# Milestone 8: the finisher's hit stops (real-time ms; the speed to go back to).
var _stop_until := 0
var stopping := false


func _ready() -> void:
	for key: String in ["flash_size", "heavy_flash_size", "flash_time", "spark_speed", "spark_time",
			"spark_size", "contact_offset", "shake_light", "shake_heavy", "shake_player_hit",
			"freeze_time", "freeze_speed"]:
		_n[key] = float(Config.value("d4_impact", key))
	for key: String in ["spark_count", "heavy_spark_count"]:
		_n[key] = int(Config.value("d4_impact", key))
	_flash_mesh = QuadMesh.new()
	_flash_mesh.size = Vector2.ONE
	_flash_mesh.material = _glow_material(Config.value("d4_impact", "flash_color"), BaseMaterial3D.BILLBOARD_ENABLED)
	_spark_mesh = QuadMesh.new()
	_spark_mesh.size = Vector2.ONE * _n.spark_size
	_spark_mesh.material = _glow_material(Config.value("d4_impact", "spark_color"), BaseMaterial3D.BILLBOARD_PARTICLES)
	process_mode = Node.PROCESS_MODE_ALWAYS


func watch(f: D4Fight, cam: D4Camera) -> void:
	fight = f
	camera = cam
	f.strike_landed.connect(_on_strike_landed)
	f.player_hit.connect(_on_player_hit)
	# Milestone 5: the camera pushes in on each counter-strike.
	f.counter_strike_started.connect(_on_counter_strike)
	# The hit freeze on knockdowns too (GDD "Impact feel").
	f.driver_knocked_down.connect(_on_knocked_down)
	f.finisher_started.connect(_on_finisher_started)
	f.finisher_landed.connect(_on_finisher_landed)
	f.finisher_ended.connect(_on_finisher_ended)


func _on_strike_landed(driver: Node3D, heavy: bool) -> void:
	if fight.finisher_running:
		_finisher_blow(driver, false)
		return
	var part := "spine" if driver.last_reaction == "hit_body" else "head"
	var met: D20Contact = fight.player.contact
	var at: Vector3 = met.point if met and met.point != Vector3.INF and met._who == driver else _contact(driver, part, fight.player)
	hit_at(at, heavy)
	D28Puff.at(self, at, fight.player.global_position.direction_to(driver.global_position), heavy)
	var hot := D42Combo.heat(fight.player.combo)      # Draft 42: harder with every hit in a row
	if camera and (heavy or hot > 0.25):
		camera.punch.hit((1.0 if heavy else 0.0) + hot * (0.35 if heavy else 0.6))
	if heavy:
		freeze()


func _on_player_hit(driver: Node3D) -> void:
	var at := _contact(fight.player, "head", driver)
	_flash(at, _n.flash_size)
	if camera:
		camera.shake(_n.shake_player_hit)


## Flash, sparks and a shake at `at`.
func hit_at(at: Vector3, heavy: bool) -> void:
	if not _d7_waves_instead():
		_flash(at, _n.heavy_flash_size if heavy else _n.flash_size)
		_sparks(at, _n.heavy_spark_count if heavy else _n.spark_count)
	if camera:
		camera.shake((_n.shake_heavy if heavy else _n.shake_light) * (1.0 + D42Combo.heat(fight.player.combo) * (D42Combo.f("punch") - 1.0) if fight else 1.0))


## The hit freeze: the game nearly stops for a moment (real time), then
## goes on at the speed it had (slow motion stays slow motion).
func freeze(time := -1.0) -> void:
	if fight and fight.finisher_running:
		return  # the finisher owns the game speed (Milestone 8)
	if time <= 0.0:
		time = _n.freeze_time
	if not frozen:
		frozen = true
	_freeze_until = maxi(_freeze_until, Time.get_ticks_msec() + int(time * 1000.0))
	D17GameSpeed.slow("hit_freeze", _n.freeze_speed)


func _process(_delta: float) -> void:
	if stopping and Time.get_ticks_msec() >= _stop_until:
		stopping = false
		D17GameSpeed.clear("hit_stop")
	if not frozen:
		return
	# Real time: the game's own clock is nearly stopped.

	if Time.get_ticks_msec() >= _freeze_until:
		frozen = false
		D17GameSpeed.clear("hit_freeze")


func _exit_tree() -> void:
	if stopping:
		D17GameSpeed.clear("hit_stop")
	if frozen:
		D17GameSpeed.clear("hit_freeze")


## A point just in front of `who`'s body part, towards `from`.
func _contact(who: Node3D, part: String, from: Node3D) -> Vector3:
	var at: Vector3 = who.global_position + Vector3.UP * 1.3
	if who.rig and who.rig.joints.has(part):
		at = who.rig.joints[part].global_position
		if part == "head":
			at += Vector3.UP * 0.1
	var toward := from.global_position - who.global_position
	toward.y = 0.0
	if toward.length() > 0.01:
		at += toward.normalized() * _n.contact_offset
	return at


func _flash(at: Vector3, size: float) -> void:
	flashes += 1
	var m := MeshInstance3D.new()
	m.mesh = _flash_mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = at
	m.scale = Vector3.ONE * size * 0.4
	var t := m.create_tween()
	t.set_parallel(true)
	t.tween_property(m, "scale", Vector3.ONE * size, _n.flash_time).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "transparency", 1.0, _n.flash_time).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(m.queue_free)


func _sparks(at: Vector3, count: int, speed := -1.0) -> void:
	if speed <= 0.0:
		speed = _n.spark_speed
	var p := CPUParticles3D.new()
	p.mesh = _spark_mesh
	p.amount = count
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = _n.spark_time
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## An unlit, see-through, always-on-top glowing material.
static func _glow_material(color: Color, billboard: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	m.billboard_mode = billboard
	m.no_depth_test = true
	m.disable_receive_shadows = true
	m.albedo_texture = _glow_texture()
	return m


static var _glow: GradientTexture2D


## A soft round spot: white in the middle, see-through at the edge.
static func _glow_texture() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.8))
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 64
		_glow.height = 64
	return _glow


func _on_counter_strike(_driver: Node3D) -> void:
	if camera:
		camera.punch.hit(0.7)
		camera.push()


func _on_knocked_down(driver: Node3D, _number: int) -> void:
	hit_at(_contact(driver, "spine", fight.player), true)
	freeze()


## The finisher takes over the game speed: any hit freeze lets go first.
func _on_finisher_started(_driver: Node3D) -> void:
	if frozen:
		frozen = false
		D17GameSpeed.clear("hit_freeze")


## The finisher's last blow: the biggest hit of the fight.
func _on_finisher_landed(driver: Node3D) -> void:
	_finisher_blow(driver, true)


## Milestone 8 (designer change: more massive and aggressive): every blow of
## the finisher gets a big flash, a burst of fast sparks, a minute camera
## shake and a short hit stop; the last ([d4_finisher] final_*) more so.
func _finisher_blow(driver: Node3D, last: bool) -> void:
	var f := func(k: String) -> float: return float(Config.value("d4_finisher", k))
	var part := "head" if driver.last_reaction == "hit_head" else "spine"
	var at := _contact(driver, part, fight.player)
	var met: D20Contact = fight.player.contact
	if met and met.point != Vector3.INF and met._who == driver:
		at = met.point
	if not _d7_waves_instead():
		_flash(at, f.call("final_flash_size" if last else "blow_flash_size"))
		_sparks(at, int(f.call("final_sparks" if last else "blow_sparks")), f.call("blow_spark_speed"))
	if camera:
		camera.shake(f.call("final_shake" if last else "blow_shake"))
	_hit_stop(f.call("final_stop" if last else "blow_stop"), f.call("stop_speed"))


## The game nearly stops for `time` seconds (real time), then goes on at the
## finisher's slow-motion speed. (The player's move is shortened to match,
## so the finisher still lasts its duration.)
func _hit_stop(time: float, speed: float) -> void:
	if not stopping:
		stopping = true
	_stop_until = Time.get_ticks_msec() + int(time * 1000.0)
	D17GameSpeed.slow("hit_stop", speed)


## The finisher has put the game speed back: a hit stop still running just
## ends (without putting back the slow-motion speed it saved).
func _on_finisher_ended(_driver: Node3D, _heal: float) -> void:
	stopping = false
	D17GameSpeed.clear("hit_stop")


## Draft 7 designer change ([d7_blur] waves_instead_of_sparks): hits on
## enemies show D7Blur's shockwave rings instead of the yellow flash and
## sparks (Player 1 being hit keeps his flash).
func _d7_waves_instead() -> bool:
	return bool(Config.value("d7_blur", "enabled")) and bool(Config.value("d7_blur", "waves_instead_of_sparks"))

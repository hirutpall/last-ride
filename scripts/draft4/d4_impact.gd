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
var _saved_speed := 1.0
var _freeze_until := 0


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


func _on_strike_landed(driver: Node3D, heavy: bool) -> void:
	var part := "spine" if driver.last_reaction == "hit_body" else "head"
	hit_at(_contact(driver, part, fight.player), heavy)
	if heavy:
		freeze()


func _on_player_hit(driver: Node3D) -> void:
	var at := _contact(fight.player, "head", driver)
	_flash(at, _n.flash_size)
	if camera:
		camera.shake(_n.shake_player_hit)


## Flash, sparks and a shake at `at`.
func hit_at(at: Vector3, heavy: bool) -> void:
	_flash(at, _n.heavy_flash_size if heavy else _n.flash_size)
	_sparks(at, _n.heavy_spark_count if heavy else _n.spark_count)
	if camera:
		camera.shake(_n.shake_heavy if heavy else _n.shake_light)


## The hit freeze: the game nearly stops for a moment (real time), then
## goes on at the speed it had (slow motion stays slow motion).
func freeze(time := -1.0) -> void:
	if time <= 0.0:
		time = _n.freeze_time
	if not frozen:
		_saved_speed = Engine.time_scale
		frozen = true
	_freeze_until = maxi(_freeze_until, Time.get_ticks_msec() + int(time * 1000.0))
	Engine.time_scale = _saved_speed * _n.freeze_speed


func _process(_delta: float) -> void:
	if not frozen:
		return
	# Real time: the game's own clock is nearly stopped.

	if Time.get_ticks_msec() >= _freeze_until:
		frozen = false
		Engine.time_scale = _saved_speed


func _exit_tree() -> void:
	if frozen:
		Engine.time_scale = _saved_speed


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


func _sparks(at: Vector3, count: int) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _spark_mesh
	p.amount = count
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = _n.spark_time
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = _n.spark_speed * 0.5
	p.initial_velocity_max = _n.spark_speed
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
		camera.push()


func _on_knocked_down(driver: Node3D, _number: int) -> void:
	hit_at(_contact(driver, "spine", fight.player), true)
	freeze()

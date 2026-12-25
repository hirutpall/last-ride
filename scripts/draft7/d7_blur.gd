class_name D7Blur
extends Node
## Draft 7 designer change: motion blur and shockwaves (numbers: [d7_blur]).
##
##  - Kicked attackers (the power-up taunt's kicks, D6LegStrike.flights):
##    fading see-through copies of their whole body trail behind them as
##    they fly and fall, and for body_after_land seconds after.
##  - A shockwave: a ring that grows out of the hit point and warps and
##    blurs the screen behind it. Small on every punch or kick of Player 1's
##    that lands on an enemy (D4Fight.body_hit from Player 1), big where a
##    power-up kick lands (D6LegStrike.struck).
##  - Player 1's punches and kicks: fading copies of the fist (forearm and
##    hand) or foot (shin and foot) moving fastest, while he strikes and it
##    moves faster than limb_speed m/s.
##
##   var b := D7Blur.new(); add_child(b); b.watch(fight, leg_strike)
##
## Phone load: lower body_every / limb_every rates (bigger numbers), or
## enabled = false. If a ring looks wrong: wave_* in [d7_blur].

const WAVE_SHADER := """
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, blend_mix, shadows_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float progress = 0.0;
uniform float strength = 0.03;
uniform float width = 0.22;
uniform float blur = 0.006;
uniform float disc = 0.0;
uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);

void vertex() {
	// a billboard that keeps the node's scale
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 c = UV - 0.5;
	float d = length(c) * 2.0;
	float ring = 1.0 - smoothstep(0.0, width, abs(d - progress));
	if (disc > 0.5) {
		ring = 1.0 - smoothstep(0.35, 1.0, d);  // a soft blurred disc (the dash smear)
	}
	float fade = 1.0 - progress;
	float k = ring * fade;
	vec2 dir = d > 0.001 ? c / (d * 0.5) : vec2(0.0);
	vec2 uv = SCREEN_UV - dir * k * strength;
	float b = blur * k;
	vec3 col = texture(screen_tex, uv).rgb * 0.36;
	col += texture(screen_tex, uv + vec2(b, 0.0)).rgb * 0.16;
	col += texture(screen_tex, uv - vec2(b, 0.0)).rgb * 0.16;
	col += texture(screen_tex, uv + vec2(0.0, b)).rgb * 0.16;
	col += texture(screen_tex, uv - vec2(0.0, b)).rgb * 0.16;
	ALBEDO = mix(col, tint.rgb, tint.a * ring);
	ALPHA = clamp(k * 1.5, 0.0, 1.0);
}
"""

var fight: D4Fight
var leg_strike: D6LegStrike
## For tests: rings made (small, big) and ghosts made (body, limb).
var waves_small := 0
var waves_big := 0
var waves_finisher := 0
var waves_taunt := 0
var dash_smears := 0
var dash_waves := 0
var _dash_t := 0.0
var _was_dashing := false
var body_ghosts := 0
var limb_ghosts := 0

var _shader: Shader
var _trail := {}  # body -> {t: seconds since its last ghost, left: seconds after landing (-1 still flying)}
var _limb_t := 0.0
var _last := {}  # joint -> last global position


func watch(f: D4Fight, ls: D6LegStrike) -> void:
	fight = f
	leg_strike = ls
	_shader = Shader.new()
	_shader.code = WAVE_SHADER
	f.body_hit.connect(_on_body_hit)
	if ls:
		ls.struck.connect(_on_kicked)
		ls.finisher_kick.connect(_on_finisher_kick)
		ls.landed.connect(_on_landed)


func _f(key: String) -> float:
	return float(Config.value("d7_blur", key))


func _on() -> bool:
	return bool(Config.value("d7_blur", "enabled"))


# --- shockwaves ---------------------------------------------------------------

## Player 1's punch or kick landed on an enemy: a small ring at the contact.
func _on_body_hit(who: Node3D, from: Node3D, _move: String, heavy: bool, _damage: float) -> void:
	if not _on() or fight.player == null or from != fight.player or who == fight.player:
		return
	if fight.player.unbreakable:
		# Draft 7: during the taunt ability, every blow gets the power-up kick's
		# ring, wave_taunt_scale (0.85) of it, light blue
		waves_taunt += 1
		var s := _f("wave_taunt_scale")
		wave(_contact(who), _f("wave_big_size") * s, _f("wave_big_time"), _f("wave_big_strength") * s, false, _taunt_tint())
		return
	waves_small += 1
	var k := _f("wave_heavy_scale") if heavy else 1.0  # a heavy hit: a bigger, stronger ring
	wave(_contact(who), _f("wave_small_size") * k, _f("wave_small_time"), _f("wave_small_strength") * k)


## A power-up kick landed: a big ring there.
func _on_kicked(d: Node3D) -> void:
	if not _on() or not is_instance_valid(d):
		return
	waves_big += 1
	wave(_contact(d), _f("wave_big_size"), _f("wave_big_time"), _f("wave_big_strength"), false, _taunt_tint())
	_trail[d] = {"t": 0.0, "left": -1.0}


## The power-up kick finished the last driver: the biggest ring.
func _on_finisher_kick(d: Node3D) -> void:
	if not _on() or not is_instance_valid(d):
		return
	waves_finisher += 1
	wave(_contact(d), _f("wave_finisher_size"), _f("wave_finisher_time"), _f("wave_finisher_strength"), false, _taunt_tint())
	_trail[d] = {"t": 0.0, "left": -1.0}


## The hit point: the enemy's chest, on the side facing Player 1.
func _contact(who: Node3D) -> Vector3:
	var to := fight.player.global_position - who.global_position
	to.y = 0.0
	var at := who.global_position + Vector3.UP * 1.25
	if to.length() > 0.01:
		at += to.normalized() * 0.25
	return at


## A ring growing to `size` metres across over `time` seconds at `at`.
func wave(at: Vector3, size: float, time: float, strength: float, disc := false, tint := Color(1, 1, 1, 0)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Shockwave"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mi.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("width", _f("wave_width"))
	mat.set_shader_parameter("blur", _f("dash_blur") if disc else _f("wave_blur"))
	mat.set_shader_parameter("disc", 1.0 if disc else 0.0)
	mat.set_shader_parameter("tint", tint)
	mat.render_priority = 10
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fight.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * size
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.05, 1.0, time) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mi.queue_free)
	return mi


# --- trails -------------------------------------------------------------------

func _on_landed(d: Node3D) -> void:
	if _trail.has(d):
		_trail[d].left = _f("body_after_land")


func _process(delta: float) -> void:
	if fight == null or not _on():
		return
	# kicked bodies: flying (left -1), then a moment after landing
	for d: Node3D in _trail.keys():
		var e: Dictionary = _trail[d]
		if not is_instance_valid(d):
			_trail.erase(d)
			continue
		if e.left >= 0.0:
			e.left -= delta
			if e.left < 0.0:
				_trail.erase(d)
				continue
		e.t -= delta
		if e.t <= 0.0:
			e.t = _f("body_every")
			body_ghosts += 1
			if D19Clothes.of(d.rig) is D27Cast:  # Draft 27: a real body
				var g := D20Trail.copy(d.rig)
				fight.add_child(g)
				D20Trail.fade(g, d.velocity.normalized(), _f("body_life"))
			else:
				_ghost(d.rig._pieces, _f("body_alpha"), _f("body_life"))
	_limbs(delta)
	_dash(delta)


## Player 1 striking: the fastest fist or foot leaves fading copies.
func _limbs(delta: float) -> void:
	var p := fight.player
	if p == null or delta <= 0.0:
		return
	var striking := p.state in [D4Player.State.STRIKE, D4Player.State.COUNTER, D4Player.State.FINISHER, D4Player.State.EXECUTE, D4Player.State.DASH_IN]
	var best := ""
	var best_speed := _f("limb_speed")
	for j: String in ["r_wrist", "l_wrist", "r_ankle", "l_ankle"]:
		var n: Node3D = p.rig.joints.get(j)
		if n == null:
			continue
		var at := n.global_position
		if _last.has(j) and striking:
			var speed: float = (at - _last[j]).length() / delta
			if speed > best_speed:
				best_speed = speed
				best = j
		_last[j] = at
	_limb_t -= delta
	if best == "" or _limb_t > 0.0:
		return
	_limb_t = _f("limb_every")
	var side := best.substr(0, 2)
	var parts: Array = [side + ("elbow" if best.ends_with("wrist") else "knee"), best]
	var pieces: Array = []
	for j: String in parts:
		var n: Node3D = p.rig.joints.get(j)
		if n:
			for m in n.get_children():
				if m is MeshInstance3D:
					pieces.append(m)
	limb_ghosts += 1
	_ghost(pieces, _f("limb_alpha"), _f("limb_life"))


## One fading see-through copy of `pieces` where they are now.
func _ghost(pieces: Array, alpha: float, life: float) -> void:
	if pieces.is_empty():
		return
	var ghost := Node3D.new()
	ghost.name = "Blur"
	fight.add_child(ghost)
	var mats := {}  # one copy per source material
	for m in pieces:
		var mi := m as MeshInstance3D
		if mi == null or not is_instance_valid(mi) or not mi.is_visible_in_tree() or mi.layers == 0:
			continue
		var src := mi.get_active_material(0)
		if not mats.has(src):
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var col: Color = (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE
			col.a = alpha
			mat.albedo_color = col
			mats[src] = mat
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		copy.material_override = mats[src]
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(copy)
		copy.global_transform = mi.global_transform
	var tw := ghost.create_tween().set_parallel(true)
	for mat: StandardMaterial3D in mats.values():
		tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(ghost.queue_free)


## Player 1's dash (and counter dodges, counter-strikes: the blue afterimages
## of D4Blur): a soft blurred disc smeared behind him every dash_every s,
## and a very faint ring as the dash starts.
func _dash(delta: float) -> void:
	var p := fight.player
	if p == null:
		return
	var dashing := p.state == D4Player.State.DASH or p.state == D4Player.State.DASH_IN \
			or p.state == D4Player.State.COUNTER or (p.state == D4Player.State.STRIKE and p.move == "counter_strike")
	var chest := p.global_position + Vector3.UP * 1.0
	if dashing and not _was_dashing:
		dash_waves += 1
		wave(chest, _f("dash_wave_size"), _f("dash_wave_time"), _f("dash_wave_strength"))
		_dash_t = 0.0
	_was_dashing = dashing
	if not dashing:
		return
	_dash_t -= delta
	if _dash_t <= 0.0:
		_dash_t = _f("dash_every")
		dash_smears += 1
		wave(chest, _f("dash_smear_size"), _f("dash_smear_time"), 0.0, true)


## The taunt and power-up rings' light blue ([d7_blur] taunt_tint; alpha =
## how strongly the ring is tinted).
func _taunt_tint() -> Color:
	return Config.value("d7_blur", "taunt_tint")

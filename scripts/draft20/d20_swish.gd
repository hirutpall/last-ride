class_name D20Swish
extends MeshInstance3D
## Draft 20: blur and warp behind a stick that swings or spins. The surface its two ends
## swept in the last moment smears the picture behind it along the way it went and pushes it
## along (like air), and draws a white crescent on it. [d20_stick] swish_*.
##   var w := D20Swish.new(); rig.add_child(w); each frame w.draw(place, long, delta)

const CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec4 tint : source_color = vec4(0.72, 0.93, 1.0, 0.8);
uniform float blur = 1.0;
uniform float warp = 1.0;
uniform float power = 1.0;
uniform int steps = 6;
varying vec2 way;
void vertex() {
	// (which way it went, on the screen)
	vec4 a = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 b = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX + NORMAL * 0.3, 1.0);
	way = (b.xy / max(b.w, 0.05) - a.xy / max(a.w, 0.05)) * vec2(0.5, -0.5);
	way *= min(1.0, 0.09 / max(length(way), 0.0001));
}
void fragment() {
	float k = COLOR.a * power;
	float wave = sin(UV.y * 19.0 + UV.x * 9.0);
	vec2 at = SCREEN_UV - way * warp * k * (0.55 + 0.3 * wave);
	vec3 c = vec3(0.0);
	for (int i = 0; i < steps; i++) {
		c += texture(screen, clamp(at - way * blur * k * (float(i) / float(steps - 1) - 0.3), vec2(0.002), vec2(0.998))).rgb;
	}
	c /= float(steps);
	float edge = smoothstep(0.0, 0.4, UV.y);
	// The white crescent of the sword and spear video: broad behind the stick, then only
	// two thin lines, whiter at the front, bluish at the end.
	float from = mix(0.62, 1.02, smoothstep(0.0, 0.85, UV.x));
	float moon = smoothstep(from, from + 0.1, UV.y);
	moon = max(moon, smoothstep(0.965, 0.985, UV.y));
	moon = max(moon, 0.7 * smoothstep(0.02, 0.0, abs(UV.y - 0.86 - 0.05 * UV.x)));
	moon *= tint.a * smoothstep(0.0, 0.35, k) * COLOR.r;
	ALBEDO = mix(c, mix(vec3(1.0), tint.rgb, clamp(UV.x * 1.6, 0.0, 1.0)), moon);
	ALPHA = max(clamp(k * 1.6, 0.0, 1.0) * edge, moon);
}
"""

static var _mat: ShaderMaterial
static var _ring: ArrayMesh

var _im := ImmediateMesh.new()
var _seen := []  # [place, second, how fast 0..1], the newest first
var _clock := 0.0
var _was := Transform3D.IDENTITY
var _begun := false


static func _f(key: String) -> float:
	var v: Variant = Config.value("d20_stick", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = CODE
	_mat.set_shader_parameter("tint", Config.value("d20_stick", "swish_color"))
	_mat.set_shader_parameter("blur", _f("swish_blur"))
	_mat.set_shader_parameter("warp", _f("swish_warp"))
	_mat.set_shader_parameter("steps", int(_f("swish_steps")))
	return _mat


## A low ring, for the stick rammed into the ground (D20Feel.slam).
static func ring() -> ArrayMesh:
	if _ring == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 32:
			for e: Array in [[i, 0], [i, 1], [i + 1, 0], [i + 1, 0], [i, 1], [i + 1, 1]]:
				var a := TAU * float(e[0]) / 32.0
				st.set_color(Color(1, 1, 1, 1.0 - float(e[1])))
				st.set_uv(Vector2(a, 0.5 + 0.35 * float(e[1])))
				st.set_normal(Vector3(cos(a), 0.4, sin(a)).normalized())
				st.add_vertex(Vector3(cos(a) * (0.75 + 0.25 * float(e[1])), 0.04 + 0.35 * float(e[1]), sin(a) * (0.75 + 0.25 * float(e[1]))))
		_ring = st.commit()
	return _ring


func _init() -> void:
	mesh = _im
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ignore_occlusion_culling = true


func _ready() -> void:
	material_override = material()
	global_transform = Transform3D.IDENTITY


func draw(at: Transform3D, long: float, delta: float, ends := [1.0, -1.0]) -> void:
	_clock += delta
	if delta > 0.0:
		var half := at.basis.z * long * 0.5
		var speed := maxf((at.origin + half).distance_to(_was.origin + _was.basis.z * long * 0.5), (at.origin - half).distance_to(_was.origin - _was.basis.z * long * 0.5)) / delta
		var from := _f("swish_speed")
		var fast := clampf((speed - from) / maxf(_f("swish_full") - from, 0.1), 0.0, 1.0) if _begun and speed < 90.0 else 0.0
		if fast > 0.0 or not _seen.is_empty():
			# (so many steps in between that a fast spin stays round)
			var n := clampi(ceili(_was.basis.z.angle_to(at.basis.z) / 0.16), 1, 12)
			var before := float(_seen[0][2]) if not _seen.is_empty() else 0.0
			for i in range(1, n + 1):
				var k := float(i) / n
				_seen.push_front([_was.interpolate_with(at, k), _clock - delta * (1.0 - k), lerpf(before, fast, k)])
		_was = at
		_begun = true
	var life := _f("swish_time")
	while not _seen.is_empty() and _clock - float(_seen[-1][1]) > life:
		_seen.pop_back()
	_im.clear_surfaces()
	if _seen.size() < 3 or not _seen.any(func(e: Array) -> bool: return float(e[2]) > 0.02):
		if _seen.size() < 3 or _clock - float(_seen[0][1]) > life:
			_seen.clear()
		return
	for end: float in ends:
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in _seen.size():
			var e: Array = _seen[i]
			var t: Transform3D = e[0]
			var other: Transform3D = _seen[mini(i + 1, _seen.size() - 1)][0]
			var here: Transform3D = t if i + 1 < _seen.size() else _seen[i - 1][0]
			var k := (1.0 - (_clock - float(e[1])) / life) * float(e[2])
			for v: Array in [[0.5, 1.0], [0.1, 0.0]]:
				var far := long * float(v[0]) * end
				var went := (here.origin + here.basis.z * far) - (other.origin + other.basis.z * far)
				_im.surface_set_color(Color(1.0 if end > 0.0 else 0.45, 1, 1, k))
				_im.surface_set_uv(Vector2((_clock - float(e[1])) / life, v[1]))
				_im.surface_set_normal(went.normalized() if went.length() > 0.0001 else Vector3.UP)
				_im.surface_add_vertex(t.origin + t.basis.z * far)
		_im.surface_end()

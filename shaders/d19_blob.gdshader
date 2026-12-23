shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Draft 19 M7: a soft dark patch on the ground (D19Blob).
instance uniform float strength = 0.6;
// Under a person: the square is `wide` times as big as the soft spot, and each foot that
// stands on the ground has its own dark spot (metres from the middle; `grip`: how dark).
instance uniform float wide = 1.0;
instance uniform vec2 metres = vec2(1.0);
instance uniform vec4 spots = vec4(0.0);
instance uniform vec2 grip = vec2(0.0);
instance uniform float foot_size = 0.17;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	vec2 p = abs(q) * wide;
	float d = length(max(p - 0.25, 0.0)) / 0.75;
	float a = 1.0 - smoothstep(0.0, 1.0, d);
	a = a * a * strength;
	vec2 m = q * metres;
	float l = (1.0 - smoothstep(0.35, 1.0, length(m - spots.xy) / foot_size)) * grip.x;
	float r = (1.0 - smoothstep(0.35, 1.0, length(m - spots.zw) / foot_size)) * grip.y;
	ALBEDO = vec3(0.0);
	ALPHA = 1.0 - (1.0 - a) * (1.0 - l) * (1.0 - r);
}

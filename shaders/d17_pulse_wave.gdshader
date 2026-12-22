// Draft 17: the power-up pulse as a wave (D15PowerL2._pulse_wave). A flat
// disc: at its growing edge (`front`, 0..1) ripples run outward that blur and
// bend the scene behind them, tinted aqua on the crests; nothing in the middle.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float front = 0.0;
uniform float fade = 1.0;
uniform float blur = 3.0;
uniform float bend = 0.03;
uniform float ripples = 3.0;
uniform float tail = 0.4;
uniform vec4 tint : source_color = vec4(0.1, 0.9, 1.0, 0.6);

varying vec2 flat_dir;

void vertex() {
	flat_dir = VERTEX.xz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float behind = (front - r) / tail;  // 0 at the edge, 1 at the end of the tail
	float body = smoothstep(-0.06, 0.04, behind) * (1.0 - smoothstep(0.35, 1.0, behind));
	float wave = cos(behind * ripples * TAU);
	vec2 dir = (VIEW_MATRIX * MODEL_MATRIX * vec4(flat_dir.x, 0.0, flat_dir.y, 0.0)).xy;
	dir = length(dir) > 0.0001 ? normalize(dir) : vec2(0.0);
	vec2 uv = SCREEN_UV + vec2(dir.x, -dir.y) * wave * bend * body * fade;
	vec3 col = textureLod(screen_tex, uv, blur * body * fade).rgb;
	float crest = 0.25 + 0.75 * smoothstep(0.2, 1.0, wave);
	ALBEDO = mix(col, tint.rgb, tint.a * crest);
	ALPHA = body * fade;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Draft 24: the hot air round the boosters (D24Fire): a square that faces the camera; what is behind it swims, stretches away
// from the flame and is smeared. `way` = where the flames blow on the screen. HIGH only.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float power = 0.0;
uniform vec2 way = vec2(0.0, 1.0);

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float m = smoothstep(1.0, 0.25, length(p)) * power;
	vec2 q = p * 4.5 - way * TIME * 9.0;
	vec2 n = vec2(noise(q), noise(q + 17.3)) - 0.5;
	vec2 at = SCREEN_UV + n * 0.034 * m;
	vec2 pull = -p * 0.02 * m + way * 0.012 * m;
	vec3 c = vec3(textureLod(screen_tex, at + pull * 0.2, 0.0).r, textureLod(screen_tex, at + pull * 0.7, 0.0).g, textureLod(screen_tex, at + pull * 1.2, 0.0).b);
	c = mix(c, (textureLod(screen_tex, at + pull * 1.7, 0.0).rgb + textureLod(screen_tex, at + pull * 2.6, 0.0).rgb) * 0.5, 0.45);
	ALBEDO = c * (1.0 + 0.1 * m);
	ALPHA = clamp(m * 2.0, 0.0, 1.0);
}

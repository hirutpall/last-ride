shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Draft 22: the trail of a bullet (d22_trail.gd): clear air that bends and blurs what is behind it, with a
// breath of light. The band turns to the eye; UV.y = 0 at the gun, 1 at the end; UV.x across.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 colour : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float wide = 0.07;   // half (m)
uniform float len = 10.0;    // metres
uniform float head = 1.0;    // how far the bullet is (share)
uniform float fade = 1.0;    // 1 fresh .. 0 gone
uniform float warp = 0.02;
uniform float blur = 2.5;
uniform float light = 0.1;
uniform float clear = 0.55;  // how much of the bent picture covers the real one
varying vec2 across;
void vertex() {
	vec3 a = (MODEL_MATRIX * vec4(0.0, 0.0, 0.5, 1.0)).xyz;
	vec3 b = (MODEL_MATRIX * vec4(0.0, 0.0, -0.5, 1.0)).xyz;
	vec3 p = mix(a, b, UV.y);
	vec3 way = normalize(b - a);
	vec3 side = cross(way, CAMERA_POSITION_WORLD - p);
	side = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	p += side * (UV.x * 2.0 - 1.0) * wide * (1.0 + (1.0 - fade) * 0.8);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	across = (VIEW_MATRIX * vec4(side, 0.0)).xy;
}
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float m = UV.y * len;
	float edge = 1.0 - smoothstep(0.25, 1.0, abs(x));
	float on = step(UV.y, head) * smoothstep(0.0, 0.25, m) * fade;
	float wave = sin(m * 9.0 - TIME * 31.0) * 0.6 + sin(m * 21.0 + TIME * 17.0 + x * 2.0) * 0.4;
	vec2 side = vec2(across.x, -across.y) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	float near = clamp(4.0 / max(-VERTEX.z, 0.5), 0.35, 2.0);
	vec2 uv = SCREEN_UV + side * (wave + x * 0.8) * warp * near * edge;
	vec3 col = vec3(0.0);
	for (int i = -2; i <= 2; i++) {
		col += textureLod(screen, uv + side * float(i) * 0.007 * near * edge, blur * edge).rgb;
	}
	col /= 5.0;
	ALBEDO = col + colour.rgb * light * exp(-abs(x) * 3.0);
	ALPHA = edge * on * clear;
}

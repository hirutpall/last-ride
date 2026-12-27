shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Draft 28: moonlight through a window: its picture on the floor and the haze on the way there. No light, only pictures.
// COLOR.r: pattern (0 bars, 0.5 blinds, 1 branches), COLOR.g: 1 = haze, COLOR.a: strength. UV.x along the window, UV.y up it.
uniform vec3 tint : source_color = vec3(0.45, 0.6, 1.0);
uniform float power = 0.3;
uniform float haze = 0.05;
varying float near_;
void vertex() { near_ = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
void fragment() {
	vec2 u = UV;
	float e = smoothstep(0.0, 0.07, u.x) * smoothstep(1.0, 0.93, u.x);
	float p;
	if (COLOR.r < 0.25) {
		p = smoothstep(0.02, 0.05, abs(u.x - 0.5)) * smoothstep(0.02, 0.045, abs(u.y - 0.36)) * smoothstep(0.02, 0.045, abs(u.y - 0.7));
	} else if (COLOR.r < 0.75) {
		p = mix(smoothstep(0.18, 0.42, abs(fract(u.y * 11.0) - 0.5)), 1.0, 0.12);
	} else {
		vec2 q = u * vec2(3.0, 4.0) + 0.05 * sin(TIME * vec2(0.7, 0.9) + u.yx * 5.0);
		float b = abs(sin(q.x * 1.7 + sin(q.y * 1.3) * 1.2)) * 0.8 + 0.35 * abs(sin(q.y * 3.1 + q.x * 4.0));
		p = smoothstep(0.18, 0.5, b) * smoothstep(0.02, 0.05, abs(u.x - 0.5));
	}
	float k;
	if (COLOR.g > 0.5) {
		float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float dust = 0.75 + 0.25 * sin(u.x * 23.0 + TIME * 0.3) * sin(UV2.y * 9.0 - TIME * 0.21);
		k = haze * e * mix(p, 1.0, 0.5) * dust * smoothstep(0.02, 0.4, face) * (1.0 - UV2.y * 0.8) * smoothstep(0.5, 2.5, near_);
	} else {
		k = power * e * p * smoothstep(0.0, 0.05, u.y) * smoothstep(1.0, 0.95, u.y);
	}
	ALBEDO = tint * k * COLOR.a;
}

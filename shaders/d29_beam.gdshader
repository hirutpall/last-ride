shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Draft 29.3: the light of the lamps over the Bihu stage: cones that swing in time with the drum. COLOR = the light's colour, UV.y 0 at the lamp .. 1
// at the end; UV2 = where the lamp hangs (x, z), CUSTOM0.xy = its height and its own moment.
uniform float power = 0.16;
varying vec3 tone;

void vertex() {
	vec3 lamp = vec3(UV2.x, CUSTOM0.x, UV2.y);
	float t = TIME * 0.82 + CUSTOM0.y * 6.283;
	float s = sin(t) * 0.42;
	float f = sin(t * 0.7 + 1.0) * 0.3;
	vec3 q = VERTEX - lamp;
	q.xy = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * q.xy;
	q.yz = mat2(vec2(cos(f), sin(f)), vec2(-sin(f), cos(f))) * q.yz;
	VERTEX = lamp + q;
	tone = COLOR.rgb;
}

void fragment() {
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tone * power * pow(1.0 - UV.y, 1.4) * smoothstep(0.0, 0.9, rim);
}

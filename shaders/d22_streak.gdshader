shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Draft 22: the light trails (d22_streak.gd). A clear band like running water: it bends, blurs and
// smears the picture behind it along the trail; in its middle a hair-thin, half clear line.
// UV.x = across, 0 .. 1; UV.y = 1 at him, 0 at the end; NORMAL = the way of the trail;
// COLOR.a = strength.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 colour : source_color = vec4(0.1, 0.2, 0.75, 1.0);
uniform float light = 0.8;
uniform float line = 0.05;    // the red line, part of the band's half width
uniform float glow = 0.3;
uniform float warp = 0.02;
uniform float smear = 0.05;
uniform float blur = 1.5;
uniform float liquid = 0.12;  // the glints on the water
varying vec3 way;

// The surface of the water: how high it stands at a place.
float water(vec2 p) {
	float t = TIME;
	return sin(p.y * 17.0 + t * 7.0 + sin(p.x * 3.1 + t * 2.3) * 1.4) * 0.5
		+ sin(p.y * 31.0 - t * 5.0 + p.x * 4.7) * 0.25 + sin(p.x * 6.3 - t * 3.1 + p.y * 9.0) * 0.25;
}
void vertex() {
	way = (VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float edge = 1.0 - smoothstep(0.35, 1.0, abs(x));
	// Along the trail on the screen (towards the eye it runs out from its vanishing point).
	vec2 d = way.xy * -VERTEX.z + VERTEX.xy * way.z;
	d.y = -d.y;
	d = length(d) > 0.0001 ? normalize(d) : vec2(0.0, 1.0);
	d.x *= VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	vec2 side = vec2(-d.y, d.x);
	float near = clamp(3.0 / max(-VERTEX.z, 0.5), 0.3, 1.6);
	vec2 at = vec2(x, UV.y);
	float h = water(at);
	vec2 slope = vec2(water(at + vec2(0.08, 0.0)) - h, water(at + vec2(0.0, 0.02)) - h) * 2.2;
	vec2 uv = SCREEN_UV + (side * (slope.x + h * 0.5 + x * 0.7) + d * slope.y) * warp * near * edge;
	vec3 col = vec3(0.0);
	for (int i = 0; i < 7; i++) {
		col += textureLod(screen, uv + d * (float(i) - 3.0) / 3.0 * smear * near * edge, blur).rgb;
	}
	col /= 7.0;
	float hair = exp(-pow((x - h * 0.06) / (line * max(-VERTEX.z / 4.0, 1.0) * (1.0 + 0.5 * h)), 2.0));  // (it sways with the water)
	float glint = pow(clamp(0.5 + slope.x * 0.9 + slope.y * 0.6, 0.0, 1.0), 6.0) * edge * liquid;
	float halo = exp(-abs(x) * 5.0) * glow;
	// The line is laid over the picture (so that navy blue shows on light ground too), glow and
	// glints are added.
	float k = (0.75 + 0.25 * h) * UV.y * COLOR.a;
	col = mix(col, colour.rgb, clamp(hair * light * k, 0.0, 1.0));
	col += (colour.rgb * halo + mix(colour.rgb, vec3(1.0), 0.35) * glint) * k;
	ALBEDO = col;
	ALPHA = edge * smoothstep(0.0, 0.35, UV.y) * COLOR.a;
}

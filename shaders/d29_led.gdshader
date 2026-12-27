shader_type spatial;
render_mode unshaded, cull_back;
// Draft 29.3: the screens of the Bihu stage (scripts/draft29/d29_stage.gd): a rising sun with turning rays, the red pattern of the gamosa that
// runs along the edges, the words of the board in the middle. `cloth` = assets/textures/gauhati/cloth.res. All our own.
uniform sampler2D cloth : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 size = vec2(20.0, 7.0);   // metres
uniform float words = 1.0;             // 1 = the words in the middle, 0 = a side screen
uniform float power = 1.15;
uniform float beat = 0.48;

void fragment() {
	vec2 p = UV * size;
	vec2 m = p - vec2(size.x * 0.5, size.y * 0.86);
	float a = atan(m.y, m.x);
	float r = length(m) / size.y;
	float ray = smoothstep(-0.1, 0.1, sin(a * 18.0 + TIME * 0.7));
	vec3 c = mix(vec3(0.34, 0.02, 0.04), vec3(0.75, 0.12, 0.05), ray);
	c = mix(vec3(1.0, 0.72, 0.2), c, smoothstep(0.1, 1.3, r));
	float hit = pow(1.0 - fract(TIME / beat), 3.0);
	c = mix(c, vec3(1.0, 0.88, 0.45), 1.0 - smoothstep(0.2 + 0.03 * hit, 0.23 + 0.03 * hit, r));
	c += vec3(0.5, 0.25, 0.05) * smoothstep(0.02, 0.0, abs(r - 0.25 - fract(TIME / beat / 2.0) * 0.9)) * 0.6;
	// the gamosa's pattern (the lower part of its picture) above and below
	float edge = min(p.y, size.y - p.y);
	if (edge < 1.15) {
		vec2 g = vec2(fract((p.x + TIME * 0.5) / 2.6) * 0.5, mix(0.74, 0.96, edge / 1.15));
		c = texture(cloth, g).rgb;
	}
	if (words > 0.5) {
		vec2 q = (p - (size - vec2(12.4, 2.9)) * 0.5) / vec2(12.4, 2.9);
		if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
			c = texture(cloth, vec2(0.502 + q.x * 0.496, 0.002 + q.y * 0.191)).rgb;
		}
	}
	vec2 px = abs(fract(p * 12.0) - 0.5);      // the little lamps of the wall, seen from near
	float near = 1.0 - smoothstep(0.02, 0.09, fwidth(p.x));
	vec2 panel = abs(fract(p) - 0.5);
	c *= mix(1.0, 1.25 - 1.1 * smoothstep(0.3, 0.5, max(px.x, px.y)), near) * (1.0 - 0.25 * smoothstep(0.488, 0.496, max(panel.x, panel.y)));
	ALBEDO = c * power;
}

shader_type canvas_item;
// Draft 18 nitrous: the sides of the screen are smeared outwards, the middle
// (the road and the car) stays sharp. Strength comes from D18Drive.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.0;
uniform float clear = 0.4;    // how far from the centre stays sharp (1 = the side edge)
uniform float streaks = 0.0;  // faint bright speed lines
uniform vec4 tint : source_color = vec4(0.6, 0.85, 1.0, 1.0);

void fragment() {
	vec2 d = SCREEN_UV - vec2(0.5);
	float m = smoothstep(clear, 1.05, length(d * vec2(2.0, 1.1)));
	float jitter = fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584))));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		float k = (float(i) + jitter) / 9.0;
		sum += textureLod(screen, vec2(0.5) + d * (1.0 - strength * m * k), 0.0).rgb;
	}
	vec3 c = sum / 9.0;
	float a = atan(d.y, d.x) * 28.0;
	float id = floor(a);
	float r = fract(sin(id * 91.7) * 4375.5);
	float line = smoothstep(0.5, 0.0, abs(fract(a) - 0.5)) * step(0.62, r);
	float run = fract(r * 7.0 + length(d) * 1.3 - TIME * (2.2 + r));
	c += tint.rgb * line * smoothstep(0.75, 1.0, run) * m * streaks;
	COLOR = vec4(c, 1.0);
}

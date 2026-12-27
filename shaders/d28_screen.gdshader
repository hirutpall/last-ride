shader_type spatial;
// Draft 28: pictures that move by themselves on the front (+z) of a box. COLOR.a: 0.1 a guard's monitor, 0.5 a neon board,
// 0.9 the storey sign of the lift. The rest of the box is dark.
uniform float shine = 1.6;
varying vec3 v;
varying vec3 n;
varying float ph;
varying vec4 col;
void vertex() { v = VERTEX; n = NORMAL; ph = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.71); col = COLOR; }
float box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return max(d.x, d.y); }
void fragment() {
	vec3 c = vec3(0.0);
	vec2 u = v.xy + 0.5;
	if (n.z > 0.5) {
		if (col.a < 0.3) {                 // a corridor, somebody goes through it, lines run down
			vec2 p = u - 0.5;
			float r = max(abs(p.x) * 0.8, abs(p.y));
			float walls = smoothstep(0.02, 0.0, abs(r - 0.18)) + smoothstep(0.015, 0.0, abs(abs(p.x) * 0.8 - abs(p.y))) * step(0.18, r);
			float x = fract(TIME * 0.07 + ph) * 1.6 - 0.8;
			float man = smoothstep(0.02, 0.0, box(p - vec2(x, -0.12), vec2(0.035, 0.12))) + smoothstep(0.045, 0.03, length(p - vec2(x, 0.045)));
			float run = 0.75 + 0.25 * smoothstep(0.0, 0.1, abs(fract(u.y - TIME * 0.22) - 0.5));
			float k = (0.2 + 0.35 * walls - 0.16 * man) * run * (0.85 + 0.15 * sin(u.y * 220.0));
			c = col.rgb * k * step(box(p, vec2(0.46, 0.44)), 0.0);
		} else if (col.a < 0.7) {          // a row of chevrons runs along, a frame that breathes
			vec2 p = vec2(u.x * 5.0, u.y);
			float a = abs(fract(p.x - TIME * 0.45 - abs(u.y - 0.5) * 1.1) - 0.5);
			float run = smoothstep(0.17, 0.1, a) * step(box(u - 0.5, vec2(0.44, 0.27)), 0.0);
			float d = abs(box(u - 0.5, vec2(0.475, 0.4)));
			float frame = smoothstep(0.03, 0.0, d) * (0.7 + 0.3 * sin(TIME * 2.0 + ph * 6.0));
			float bad = mix(1.0, step(0.25, fract(sin(floor(TIME * 13.0) + ph * 91.0) * 437.5)), step(0.93, fract(TIME * 0.09 + ph)));
			c = (col.rgb * run + col.gbr * frame) * bad;
		} else {                           // small lamps one above the other, one is lit after the other
			float row = floor(u.y * 9.0);
			float lit = step(abs(row - floor(mod(TIME * 1.6, 9.0))), 0.1);
			float dot_ = smoothstep(0.4, 0.28, length(vec2((u.x - 0.5) * 1.4, fract(u.y * 9.0) - 0.5)));
			c = col.rgb * dot_ * (0.08 + lit);
		}
	}
	ALBEDO = vec3(0.03);
	ROUGHNESS = 0.35;
	EMISSION = c * shine;
}

shader_type spatial;
// Draft 22: bullet holes and blood on a body, drawn over his skin and cloth (scripts/draft22/d22_wounds.gd).
// Every wound has its own space, glued to the bone: z = the way the bullet went, y = up when it hit him.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

const int MOST = 8;
uniform int count = 0;
uniform mat4 into[MOST];
uniform vec4 info[MOST];  // how far the blood soaks (m), radius of the hole (m), how far it has run 0..1, + 1 = it also came out behind; a number of its own
uniform vec4 blood : source_color = vec4(0.3, 0.008, 0.008, 1.0);

float some(float a) { return fract(sin(a * 12.9898) * 43758.5453); }

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 out_ = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float red = 0.0;
	float dark = 0.0;
	for (int i = 0; i < count; i++) {
		vec3 q = (into[i] * vec4(world, 1.0)).xyz;
		if (dot(q, q) > 0.3) { continue; }
		float face = normalize(mat3(into[i]) * out_).z;
		float seed = info[i].w;
		bool through = info[i].z >= 1.999 || info[i].z > 1.0;
		float run = through ? info[i].z - 1.0 : info[i].z;
		float r = length(q.xy);
		float w = atan(q.y, q.x);
		float ragged = 0.78 + 0.13 * sin(w * 3.0 + seed) + 0.09 * sin(w * 7.0 - seed * 2.0) + 0.06 * sin(w * 13.0 + seed * 3.0);
		float wide = info[i].x * ragged * (0.35 + 0.65 * run);
		float front = smoothstep(0.15, -0.2, face);
		float a = (1.0 - smoothstep(wide * 0.72, wide, r)) * front;
		for (int k = 0; k < 4; k++) {  // it runs down
			float s = some(seed + float(k) * 3.7);
			float x = (float(k) - 1.5) * info[i].x * 0.42 + (s - 0.5) * 0.02;
			float far = info[i].x * (1.3 + 2.4 * s) * run;
			float thick = 0.0045 + 0.005 * some(seed + float(k)) + 0.004 * smoothstep(far * 0.8, far, -q.y);
			a = max(a, step(q.y, 0.0) * step(-q.y, far) * (1.0 - smoothstep(thick * 0.7, thick, abs(q.x - x - 0.004 * sin(q.y * 50.0 + seed)))) * front);
		}
		vec2 cell = floor(q.xy / 0.022);  // small drops round it
		float drop = some(cell.x * 7.1 + cell.y * 3.3 + seed);
		vec2 mid = (cell + 0.5) * 0.022;
		a = max(a, step(0.86, drop) * step(length(q.xy - mid), 0.007 * drop) * step(length(mid), info[i].x * 2.1) * front * 0.95);
		if (through) {
			float behind = smoothstep(-0.1, 0.25, face);
			float w2 = info[i].x * 1.5 * (0.7 + 0.2 * sin(w * 5.0 + seed) + 0.12 * sin(w * 11.0)) * (0.5 + 0.5 * run);
			a = max(a, (1.0 - smoothstep(w2 * 0.8, w2, r)) * behind);
		}
		red = max(red, a);
		float hole = info[i].y * (0.92 + 0.1 * sin(w * 6.0 + seed));
		dark = max(dark, (1.0 - smoothstep(hole * 0.85, hole * 1.15, r)) * front);
		red = max(red, (1.0 - smoothstep(hole * 1.5, hole * 1.9, r)) * front);
	}
	red = max(red, dark);
	if (red < 0.02) { discard; }
	ALBEDO = mix(blood.rgb, vec3(0.006, 0.002, 0.002), dark);
	ROUGHNESS = mix(0.32, 1.0, dark);
	SPECULAR = 0.5 * (1.0 - dark);
	ALPHA = red * mix(blood.a, 1.0, dark);
}

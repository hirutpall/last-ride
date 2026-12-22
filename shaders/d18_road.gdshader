shader_type spatial;
render_mode specular_schlick_ggx;
// Draft 18: the wet road at night. UV = metres (right of the centre, along
// the road), TANGENT = the road's right. Asphalt grain, tyre tracks, repairs,
// cracks, seams, and puddles. What the puddles mirror is worked out: the
// street lights (they stand at known places) and the lit windows. No
// reflection probe or extra camera, so it is cheap.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 color : source_color = vec4(0.3, 0.3, 0.315, 1.0);
uniform float fill = 0.4;       // how much of the grey is seen without any light
uniform float puddles = 0.45;   // 0 none .. 1 everywhere
uniform float wet = 0.3;        // shine of the road between the puddles
uniform float half_width = 7.5;
uniform float lamp_gap = 24.0;  // 0 = no lamps
uniform float lamp_side = 5.8;
uniform float lamp_height = 7.9;
uniform vec4 lamp_color : source_color = vec4(1.0, 0.8, 0.52, 1.0);
uniform float lamp_power = 2.2;
uniform float windows = 0.5;
varying vec3 at;
varying vec3 right;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9, 78.2))) * 4375.5);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	right = (MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz;
}

void fragment() {
	vec2 road = UV;
	float broad = texture(noise, road / 41.0).r;
	float grain = texture(noise, road * 1.3).r;
	float far = clamp(length(at - CAMERA_POSITION_WORLD) / 60.0, 0.0, 1.0);
	vec3 c = color.rgb * (0.78 + 0.34 * broad + (grain - 0.5) * 0.5 * (1.0 - far));
	// Two darker, polished tyre tracks in each of the three lanes.
	float lane = half_width * 2.0 / 3.0;
	float x = mod(road.x + half_width, lane) - lane * 0.5;
	c *= 1.0 - 0.2 * exp(-pow((abs(x) - 0.85) / 0.3, 2.0));
	c *= 1.0 - 0.12 * exp(-pow(x / 0.35, 2.0)) * broad;  // oil in the middle
	// Repairs: squares of newer tar with a seam round them.
	vec2 cell = vec2((road.x + half_width) / (lane * 0.5), road.y / 6.5);
	vec2 f = fract(cell);
	float fixed_ = step(0.88, hash(floor(cell)));
	vec2 edge = min(f, 1.0 - f) * vec2(lane * 0.5, 6.5);
	float in_ = step(0.18, edge.x) * step(0.5, edge.y);
	float seam = in_ * (1.0 - step(0.24, edge.x) * step(0.56, edge.y));
	c = mix(c, c * 0.68, fixed_ * in_);
	c = mix(c, c * 0.35, fixed_ * seam);
	// Cracks, and a joint across the road every 18 m.
	float crack = smoothstep(0.016, 0.004, abs(texture(noise, road / 9.0).r - 0.5)) * smoothstep(0.5, 0.62, broad);
	float joint = smoothstep(0.05, 0.02, abs(mod(road.y + 9.0, 18.0) - 9.0));
	c *= 1.0 - 0.55 * max(crack, joint * 0.7) * (1.0 - far);

	// Water.
	float level = texture(noise, road * vec2(0.075, 0.034) + vec2(0.31, 0.77)).r;
	float t0 = 0.8 - puddles * 0.55;
	float water = smoothstep(t0, t0 + 0.035, level + (grain - 0.5) * 0.015);
	float shine = mix(wet, 1.0, water);
	vec3 r_ = normalize(right);
	vec3 f_ = normalize(cross(vec3(0.0, 1.0, 0.0), r_));
	vec3 v = normalize(at - CAMERA_POSITION_WORLD);
	vec2 wave = vec2(texture(noise, road * 0.55 + TIME * vec2(0.13, 0.21)).r, texture(noise, road * 0.55 + vec2(0.5, 0.2) - TIME * vec2(0.17, 0.12)).r) - 0.5;
	vec2 bump = wave * mix(0.22, 0.05, water);
	vec3 n = normalize(vec3(0.0, 1.0, 0.0) + r_ * bump.x + f_ * bump.y);
	vec3 r = reflect(v, n);
	r.y = max(r.y, 0.015);
	vec2 dir = vec2(dot(r, r_), dot(r, f_));
	float fres = 0.12 + 0.88 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 4.0);
	vec3 seen = vec3(0.012, 0.015, 0.028) * water;
	if (lamp_gap > 0.0) {
		float way = lamp_height / r.y;
		vec2 hit = road + dir * way;
		float da = (fract(hit.y / lamp_gap + 0.5) - 0.5) * lamp_gap;
		float ds = abs(hit.x) - lamp_side;
		vec2 soft = mix(vec2(2.2, 4.5), vec2(0.9, 1.5), water);
		float g = exp(-pow(ds / soft.x, 2.0) - pow(da / soft.y, 2.0));
		seen += lamp_color.rgb * g * lamp_power * exp(-way / 140.0);
	}
	if (windows > 0.0 && water > 0.01) {
		float side = (sign(dir.x) * (half_width + 7.0) - road.x) / (abs(dir.x) < 0.001 ? 0.001 : dir.x);
		vec2 wall = vec2(road.y + dir.y * side, r.y * side);
		vec2 w = wall / vec2(2.6, 3.2);
		vec2 q = fract(w);
		float glass = smoothstep(0.15, 0.28, q.x) * smoothstep(0.85, 0.72, q.x) * smoothstep(0.2, 0.34, q.y) * smoothstep(0.88, 0.74, q.y);
		seen += vec3(1.0, 0.72, 0.38) * glass * step(0.74, hash(floor(w))) * step(wall.y, 15.0) * windows * exp(-side / 60.0);
	}
	ALBEDO = mix(c, c * 0.5, water);
	ROUGHNESS = mix(0.72, 0.08, water);
	SPECULAR = 0.5;
	EMISSION = c * fill * mix(1.0, 0.55, water) + seen * fres * shine;
}

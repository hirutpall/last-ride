shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Draft 28: steam over a grate: three upright cards one in the other, always turned to the eye; the cloud on them rises.
uniform vec3 tint : source_color = vec3(0.6, 0.65, 0.75);
uniform float power = 0.2;
varying float near_;
varying float ph;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	ph = float(INSTANCE_ID) * 3.7;
	vec3 to = CAMERA_POSITION_WORLD - o;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x) + vec3(0.0001));
	float up = UV.y;
	vec3 w = o + side * VERTEX.x * length(MODEL_MATRIX[0]) * (0.5 + up) + vec3(0.0, 1.0, 0.0) * VERTEX.y * length(MODEL_MATRIX[1]);
	w.xz += vec2(0.35, 0.18) * up * up + 0.1 * up * sin(TIME * 0.6 + ph);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	near_ = length(to);
}
void fragment() {
	vec2 u = UV;
	float c = noise(u * vec2(2.4, 1.7) + vec2(ph, -TIME * 0.55)) * 0.65 + noise(u * vec2(5.0, 3.6) + vec2(ph, -TIME * 0.95)) * 0.35;
	float e = smoothstep(0.0, 0.35, u.x) * smoothstep(1.0, 0.65, u.x) * smoothstep(0.0, 0.12, u.y) * smoothstep(1.0, 0.3, u.y);
	ALBEDO = tint;
	ALPHA = smoothstep(0.3, 0.8, c) * e * power * smoothstep(0.6, 3.0, near_) * smoothstep(45.0, 30.0, near_);
}

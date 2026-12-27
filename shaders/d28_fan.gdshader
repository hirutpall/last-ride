shader_type spatial;
// Draft 28: the outside box of an air conditioner; the fan on its front (+z) turns in the picture only.
varying vec3 v;
varying vec3 n;
varying float ph;
void vertex() { v = VERTEX; n = NORMAL; ph = MODEL_MATRIX[3].x + MODEL_MATRIX[3].z; }
void fragment() {
	vec3 c = vec3(0.32, 0.31, 0.28);
	c *= 0.8 + 0.2 * sin(v.y * 90.0) * step(abs(n.z), 0.5);
	if (n.z > 0.5) {
		vec2 p = (v.xy + vec2(0.1, 0.0)) * vec2(0.85, 0.6) / 0.24;
		float r = length(p);
		if (r < 1.0) {
			float a = atan(p.y, p.x) + TIME * (5.0 + mod(ph, 3.0)) ;
			float blade = smoothstep(0.1, 0.35, abs(sin(a * 1.5 + r * 0.8)));
			c = mix(vec3(0.02), vec3(0.13, 0.13, 0.14), blade * step(0.2, r));
			c = mix(c, vec3(0.25), step(0.9, sin(r * 38.0)) * 0.7);
			c = mix(c, vec3(0.3), step(r, 0.2));
		}
	}
	ALBEDO = c;
	ROUGHNESS = 0.7;
}

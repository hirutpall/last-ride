shader_type spatial;
// Draft 18 M8: the buildings along the driving map: rows of windows worked
// out from the box itself, so 100 buildings are one mesh and no texture.
uniform float floor_h = 3.2;
uniform float window_w = 2.6;
varying vec3 at;
varying vec3 nrm;
varying vec4 tint;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = (VERTEX + 0.5) * size;
	nrm = NORMAL;
	tint = COLOR;
}

void fragment() {
	float along = abs(nrm.x) > 0.5 ? at.z : at.x;
	vec2 cell = vec2(along / window_w, at.y / floor_h);
	vec2 f = fract(cell);
	float inside = step(0.22, f.x) * step(f.x, 0.78) * step(0.3, f.y) * step(f.y, 0.78) * step(abs(nrm.y), 0.5);
	float lit = step(0.72, fract(sin(dot(floor(cell), vec2(12.9, 78.2)) + tint.r * 91.0) * 4375.5)) * inside;
	ALBEDO = mix(tint.rgb * (0.86 + 0.14 * step(0.06, f.y)), vec3(0.09, 0.11, 0.14), inside);
	EMISSION = vec3(1.0, 0.75, 0.4) * lit * 0.55;
	ROUGHNESS = mix(0.9, 0.2, inside);
}

shader_type spatial;
// Draft 27: d24_ground.gdshader with photo grain ([d27_real] places). The ground of the island: sand, dry grass, and from the picture `plan` (D24Island._ground_picture; r = road,
// g = trodden earth, b = the beach) dirty roads with ruts, holes and puddles. 
uniform sampler2D plan : filter_linear, repeat_disable;
uniform vec4 area;       // x, z, width, depth of the picture in metres
varying vec3 w;
varying vec3 n0;

#include "res://shaders/d27_place.gdshaderinc"

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = w.xz;
	vec4 t = texture(pb, p * 0.42);
	float a = cloud(p * 0.043), b = cloud(p * 0.12 + 0.4);
	float g = clamp(0.5 + (t.g - 0.5) * 2.2, 0.0, 1.2);
	float tar = clamp(0.5 + (t.b - 0.5) * 2.0, 0.0, 1.2);
	vec4 m = texture(plan, (p + (vec2(b, a) - 0.5) * 0.9 - area.xy) / area.zw);
	vec3 grass = mix(vec3(0.045, 0.055, 0.02), vec3(0.11, 0.085, 0.045), a) * (0.6 + 0.7 * g);
	vec3 earth = mix(vec3(0.13, 0.08, 0.045), vec3(0.2, 0.13, 0.075), b) * (0.7 + 0.45 * g);
	vec3 sand = vec3(0.3, 0.235, 0.14) * (0.75 + 0.35 * b);
	vec3 road = mix(vec3(0.05, 0.047, 0.043), vec3(0.085, 0.075, 0.062), b) * (0.6 + 0.8 * tar);
	float hole = smoothstep(0.62, 0.7, a * 0.55 + b * 0.45);                 // the tar is gone: earth, and in the deepest places water
	road = mix(road, earth * 0.75, hole);
	vec3 c = mix(grass, earth, smoothstep(0.2, 0.7, m.g + (b - 0.5) * 0.5));
	c = mix(c, sand, smoothstep(0.35, 0.65, m.b + (b - 0.5) * 0.3));
	float on = smoothstep(0.4, 0.6, m.r);
	c = mix(c, road, on);
	float puddle = on * smoothstep(0.72, 0.76, a * 0.55 + b * 0.45);
	ALBEDO = mix(c, vec3(0.02, 0.024, 0.03), puddle);
	ROUGHNESS = mix(0.95, 0.12, puddle);
	SPECULAR = mix(0.2, 0.7, puddle);
	if (bumps > 0.5) {
		NORMAL = normalize(mix(relief(VERTEX, NORMAL, mix(t.g, t.b, on * (1.0 - hole)), 0.035), NORMAL, puddle));
	}
}

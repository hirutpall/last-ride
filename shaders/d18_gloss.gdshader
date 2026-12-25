shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Draft 18: glossy car paint and glass (scripts/draft18/d18_supercar.gd).
// The sky is a flat overcast grey, so a made-up "showroom" is reflected
// instead: a bright horizon, two long light strips overhead and a dark
// ground. No reflection probe, no texture: cheap on a phone.

uniform vec4 color : source_color = vec4(0.7, 0.02, 0.02, 1.0);
uniform float metal : hint_range(0.0, 1.0) = 0.45;
uniform float rough : hint_range(0.0, 1.0) = 0.2;
uniform float gloss : hint_range(0.0, 2.0) = 1.0;
uniform float flake : hint_range(0.0, 1.0) = 0.25;
uniform float night : hint_range(0.0, 1.0) = 0.0;  // less to reflect, the colour stays
uniform float look = 0.0;  // Draft 19 M7: street lamps sweep over the paint, flakes sparkle
uniform float painted : hint_range(0.0, 1.0) = 0.0;  // Draft 27: 1 = the colours of the mesh itself
varying vec3 place;
varying vec3 own;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
}

float room(vec3 r) {
	float up = r.y;
	float sky = smoothstep(-0.02, 0.12, up) * mix(0.75, 0.3, smoothstep(0.1, 0.9, up));
	float buildings = smoothstep(0.1, 0.0, abs(up - 0.08)) * step(0.35, fract(atan(r.x, r.z) * 3.1)) * 0.35;
	float strips = smoothstep(0.09, 0.04, abs(abs(r.x / max(up, 0.05)) - 0.55)) * smoothstep(0.35, 0.6, up);
	return max(sky - buildings, 0.0) + strips * 1.6 + 0.03;
}

void fragment() {
	vec3 paint = color.rgb * mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), painted);
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz);
	float fresnel = 0.07 + 0.75 * pow(1.0 - facing, 4.0);
	float seen = room(r);
	// Darker at the edges, brighter where it faces you: depth in the paint.
	ALBEDO = paint * mix(0.62, 1.08, facing);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.6;
	EMISSION = vec3(seen) * fresnel * gloss * mix(vec3(1.0), vec3(0.16, 0.18, 0.26), night)
			+ paint * (seen * flake * facing * mix(1.0, 0.7, night) + 0.09 * night);
	if (look > 0.5) {
		ROUGHNESS = rough * 0.75;
		SPECULAR = 0.75;
		if (r.y > 0.02) {  // the lamps over the road (one every 24 m), seen in the roof and bonnet
			vec2 hit = place.xz + r.xz * (7.5 / r.y);
			float lamp = exp(-pow((fract(hit.y / 24.0) - 0.5) * 24.0 / 1.6, 2.0)) * smoothstep(0.75, 0.35, abs(abs(r.x / r.y) - 0.7));
			EMISSION += vec3(1.0, 0.78, 0.5) * lamp * (fresnel + 0.12) * gloss * night * 1.6;
		}
		vec3 cell = floor(own * 260.0);
		float speck = fract(sin(dot(cell, vec3(12.9, 78.2, 37.7))) * 43758.5);
		EMISSION += paint * step(0.965, speck) * pow(facing, 3.0) * flake * (1.0 - smoothstep(3.0, 7.0, -VERTEX.z)) * mix(0.9, 0.5, night);
	}
}

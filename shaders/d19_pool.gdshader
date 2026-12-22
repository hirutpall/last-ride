shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
// Draft 19 parkour: the hotel's pool (D19Pool). Light from below, a moving net of
// bright lines, rings where someone fell in. It reads no screen, so it is cheap.
uniform vec4 deep : source_color = vec4(0.0, 0.2, 0.32, 1.0);
uniform vec4 bright : source_color = vec4(0.12, 0.75, 0.85, 1.0);
uniform float glow = 0.9;
uniform vec4 rings[6];  // x, z in the pool, seconds since, size 0..1
varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec2 p = at;
	float rise = 0.0;
	float foam = 0.0;
	for (int i = 0; i < 6; i++) {
		if (rings[i].w > 0.0 && rings[i].z < 3.5) {
			vec2 to = p - rings[i].xy;
			float far = length(to);
			float front = rings[i].z * 4.2;
			float fade = rings[i].w * exp(-rings[i].z * 1.1);
			float wave = sin((far - front) * 5.0) * exp(-abs(far - front) * 0.9) * fade;
			rise += wave;
			p += to / max(far, 0.1) * wave * 0.35;
			foam += fade * smoothstep(1.7, 0.0, abs(far - front * 0.45)) * (0.55 + 0.45 * sin(to.x * 9.0 + sin(to.y * 7.0 + TIME * 3.0) * 1.7) * sin(to.y * 8.0 + sin(to.x * 6.0 - TIME * 2.0) * 1.7));
		}
	}
	// The net of light: two warped sheets of waves.
	vec2 q = p * 1.35 + vec2(sin(p.y * 1.7 + TIME * 0.9), cos(p.x * 1.5 - TIME * 0.8)) * 0.45;
	float a = abs(sin(q.x + TIME * 0.5) + sin(q.y * 1.1 - TIME * 0.4));
	float b = abs(sin(q.x * 0.8 - q.y * 0.9 + TIME * 0.6) + cos(q.y * 0.9 + q.x * 0.5 + TIME * 0.3));
	float net = pow(clamp(1.0 - min(a, b), 0.0, 1.0), 4.0);
	float look = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(bright.rgb, deep.rgb, clamp(look + 0.25 - rise * 0.4, 0.0, 1.0)) + vec3(0.7, 1.0, 1.0) * net * 0.3;
	c = mix(c, vec3(0.9, 0.98, 1.0), clamp(foam, 0.0, 0.85));
	ALBEDO = c * 0.25;
	EMISSION = c * glow;
	ALPHA = mix(0.3, 0.85, clamp(look + foam, 0.0, 1.0));
	ALPHA = clamp(ALPHA + net * 0.25, 0.0, 0.95);
	ROUGHNESS = 0.2;
}

// Draft 27, step 4: what the street's surfaces have in common (scripts/draft27/d27_road.gd).
// Pictures lie on the world (metres), so neighbours fit together. LIGHT: the LOW setting.
#ifdef LIGHT
#define TILE repeat_enable, filter_linear_mipmap
#else
#define TILE repeat_enable, filter_linear_mipmap_anisotropic
#endif
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt_color : source_color, TILE;
uniform sampler2D dirt_normal : TILE;
uniform vec3 dirt_tint = vec3(1.0);
uniform float wet = 0.0;       // 0 dry .. 1 rain (EnvRain)
uniform float puddles = 0.5;   // how much of it stands in water when it rains
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 bump(sampler2D t, vec2 uv) {  // slope along world x and z
	vec2 n = texture(t, uv).rg * 2.0 - 1.0;
	return vec2(n.x, -n.y);
}

vec3 dirt_at(vec2 w, vec4 big, out float height) {
	vec4 t = texture(dirt_color, w / 2.3);
	height = t.a;
	vec3 c = t.rgb * dirt_tint * (0.62 + 0.66 * big.r) * mix(1.0, 0.62, smoothstep(0.50, 0.75, big.a));
	return mix(vec3(dot(c, vec3(0.33))) * vec3(1.06, 1.0, 0.92), c, 0.35 + 0.5 * big.b);  // pale dust here, red earth there
}

// rain: darker, shiny, and standing water in the low places
void soak(vec4 big, float height, float level, inout vec3 c, inout float rough, inout vec2 n) {
	float water = wet * smoothstep(0.70 - puddles * 0.25, 0.75 - puddles * 0.25, big.a + level - height * 0.10);
	c *= mix(1.0, 0.58, wet);
	c = mix(c, c * 0.45 + vec3(0.010, 0.011, 0.012), water);
	rough = mix(mix(rough, 0.42, wet), 0.05, water);
	n *= 1.0 - 0.93 * water;
}

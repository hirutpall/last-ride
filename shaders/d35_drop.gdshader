shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
// Draft 35 (d35_drops.gd): a raindrop close to the eye. One sees through it: the picture behind it is bent like in a lens and a
// little blurred (4 reads of the one picture of the screen that all drops share, no pass over the whole screen).
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float warp = 0.03;      // how far it bends the picture (part of the screen's height, at 1 m)
uniform float blur = 0.004;
uniform float shine = 0.22;
uniform float alpha = 0.9;
uniform vec2 size = vec2(0.02, 0.14);
varying float gone;

void vertex() {
	vec3 along = normalize(MODEL_MATRIX[1].xyz);
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD - mid;
	vec3 x = normalize(cross(along, eye) + vec3(0.00001));
	vec3 at = mid + x * VERTEX.x * size.x * 2.0 + along * VERTEX.y * size.y * 2.0;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	float far = length(eye);
	gone = smoothstep(0.35, 0.8, far) * (1.0 - smoothstep(4.0, 6.0, far));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.x /= mix(1.0, 0.45, smoothstep(-0.2, 1.0, -p.y));      // thinner towards its upper end
	float r = dot(p, p);
	if (r > 1.0) {
		discard;
	}
	vec2 wide = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) / max(-VERTEX.z, 0.6);
	vec2 uv = SCREEN_UV - p * (0.35 + 0.65 * r) * vec2(1.0, 0.6) * warp * wide;
	vec2 b = blur * wide;
	vec3 c = textureLod(screen, uv + b * vec2(0.9, 0.4), 0.0).rgb + textureLod(screen, uv + b * vec2(-0.4, 0.9), 0.0).rgb
		+ textureLod(screen, uv + b * vec2(-0.9, -0.4), 0.0).rgb + textureLod(screen, uv + b * vec2(0.4, -0.9), 0.0).rgb;
	c *= 0.25;
	c *= 1.0 - 0.28 * smoothstep(0.55, 1.0, r);                 // the darker rim of water
	c += shine * smoothstep(0.35, 0.0, length(p - vec2(-0.35, 0.35)));      // the sky in it
	ALBEDO = c;
	ALPHA = alpha * gone * (1.0 - smoothstep(0.75, 1.0, r));
}

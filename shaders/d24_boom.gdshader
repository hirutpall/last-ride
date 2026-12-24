shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Draft 24: the ring of pressed air he flies through when he boosts, and that runs over the ground when he comes down hard
// (D24Fire.ring): a flat square; `k` 0 -> 1.
uniform float k = 0.0;
uniform vec3 colour : source_color = vec3(1.0, 0.8, 0.55);

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float at = 0.12 + 0.8 * k;
	float w = mix(0.05, 0.16, k);
	float ring = exp(-pow((d - at) / w, 2.0));
	ALBEDO = colour * (ring * 0.8 + 0.25 * smoothstep(at, at * 0.4, d) * (1.0 - k)) * pow(1.0 - k, 1.4) * smoothstep(1.0, 0.9, d);
}

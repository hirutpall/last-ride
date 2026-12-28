shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
// Draft 35 (d35_flash.gd): the blue lightning behind him. UV.x across 0 .. 1; COLOR.a = strength; UV.y = 1 the thin core, 0 its glow.
void fragment() {
	float x = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = mix(vec3(0.03, 0.22, 1.0), vec3(0.72, 0.9, 1.0), UV.y * smoothstep(0.25, 0.8, x));
	ALPHA = COLOR.a * mix(x * x * 0.55, smoothstep(0.0, 0.5, x), UV.y);
}

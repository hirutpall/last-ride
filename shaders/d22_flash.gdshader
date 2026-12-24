shader_type spatial;
// Draft 22: the muzzle flash (scripts/draft22/d22_flash.gd). COLOR.r of the mesh: 1 = star seen from ahead, 0 = flame from the side.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 colour : source_color = vec4(1.0, 0.62, 0.22, 1.0);
uniform float shine = 2.0;
uniform float k = 1.0;     // 1 = just shot, 0 = gone
uniform float roll = 0.0;  // another shape for every shot

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a;
	if (COLOR.r > 0.5) {
		float r = length(p);
		float w = atan(p.y, p.x);
		float ray = 0.42 + 0.34 * pow(abs(cos(w * 2.5 + roll)), 5.0) + 0.16 * pow(abs(cos(w * 3.5 - roll * 1.7)), 7.0);
		a = 1.0 - smoothstep(0.0, ray, r);
	} else {  // UV.x: 0 = at the barrel, 1 = the tip
		float x = UV.x;
		float wide = (0.2 + 0.55 * sqrt(x)) * (1.0 - x) * 1.5 + 0.07 * sin(x * 21.0 + roll * 5.0) * x * (1.0 - x) * 4.0;
		a = (1.0 - smoothstep(0.0, max(wide, 0.001), abs(p.y))) * smoothstep(1.0, 0.6, x);
	}
	a = clamp(a, 0.0, 1.0) * k;
	ALBEDO = mix(colour.rgb, vec3(1.0, 0.95, 0.8), a * a) * shine;
	ALPHA = a * colour.a;
}

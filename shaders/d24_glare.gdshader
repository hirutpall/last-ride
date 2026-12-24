shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Draft 24: the glare at a nozzle of the jetpacks (D24Fire): a square that faces the camera; a burning middle, a soft halo, a
// long thin line across as in a camera lens. `power` 0 .. 1.5.
uniform float power = 0.0;
uniform float seed = 0.0;
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 fire : source_color = vec3(1.0, 0.42, 0.08);

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, 0.12, 0.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float quick = 0.86 + 0.14 * sin(TIME * 47.0 + seed * 5.0) * sin(TIME * 31.0 + seed);
	float a = max(1.0 - d, 0.0);
	vec3 c = core * pow(a, 9.0) * 3.2 + fire * pow(a, 2.6) * 0.5;
	c += mix(fire, core, 0.4) * exp(-abs(p.y) * 38.0) * pow(max(1.0 - abs(p.x), 0.0), 2.0) * 0.6;
	ALBEDO = c * quick * power;
}

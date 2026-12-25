shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Draft 27, step 5: a far tree is one picture that turns to the camera. It shows itself only
// beyond `from` metres, where D27Trees' real model stops. UV.x 0..0.5 and 0.5..1: two sides.
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float from = 80.0;
uniform float size = 11.9;    // metres of the picture
uniform vec3 middle = vec3(0.0, 4.3, 0.0);  // where the model's distance is measured
uniform float light = 1.0;
varying vec3 tint;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float big = length(MODEL_MATRIX[1].xyz);
	vec3 centre = (MODEL_MATRIX * vec4(middle, 1.0)).xyz;
	vec3 to = CAMERA_POSITION_WORLD - foot;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x) + vec3(0.0001, 0.0, 0.0));
	float show = step(from, distance(CAMERA_POSITION_WORLD, centre));
	float h = fract(sin(dot(foot.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float turned = h > 0.5 ? -1.0 : 1.0;  // (mirrored in the picture: a mirrored card would be lit from behind)
	vec3 p = foot + (side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0)) * size * big * show;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * (normalize(to) * 0.35 + vec3(0.0, 1.0, 0.0)));
	UV.x = (turned > 0.0 ? UV.x : 1.0 - UV.x) * 0.5 + (fract(h * 7.0) > 0.5 ? 0.5 : 0.0);
	tint = COLOR.rgb;
}

void fragment() {
	vec4 c = texture(picture, UV);
	ALBEDO = c.rgb * mix(vec3(1.0), tint, smoothstep(0.0, 0.06, c.g - c.r)) * light;  // (the bark keeps its colour)
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.43;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}

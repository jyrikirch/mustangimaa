// A far tree: one of eight pictures of the real model, taken from eight sides in the game's own light
// (tools/art/make_far_trees.gd). The quad turns to the camera and shows the side the camera sees.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying flat vec2 cell;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 f = CAMERA_POSITION_WORLD - o;
	f.y = 0.0;
	f = normalize(f);
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	vec2 k = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	float side = mod(floor(atan(f.x, f.z) / 6.2831853 * 8.0 + 8.5), 8.0);
	cell = vec2(mod(side, 4.0), floor(side / 4.0));
	vec3 w = o + r * VERTEX.x * k.x + vec3(0.0, VERTEX.y * k.y, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 t = texture(tex, (cell + clamp(UV, vec2(0.02), vec2(0.98))) * vec2(0.25, 0.5));
	ALBEDO = t.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}

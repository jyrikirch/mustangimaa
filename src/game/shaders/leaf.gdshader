// Leaves, flowers and grass: a cut-out picture that moves a little in the wind and is lit mostly from above.
// The wind uses the game's own clock (global wind_time), so a paused game stands still.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.04;
uniform float up = 0.6;
global uniform float wind_time;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(wind_time * 1.4 + w.x * 0.6 + w.z * 0.5) + 0.5 * sin(wind_time * 3.1 + w.x * 1.7);
	VERTEX.x += s * sway * clamp(VERTEX.y * 0.6, 0.0, 1.5);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), up));
}

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = t.rgb * tint;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 1.0;
}

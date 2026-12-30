// Grass, sand and trodden earth on one ground mesh. Kept to five texture reads and no normal maps: this shader
// covers most of the screen and decides the frame rate on integrated graphics.
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D grass_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_c : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D mask : filter_linear, repeat_disable;   // r = sand, g = trodden earth
uniform vec4 area;                                         // x, z, width, depth of the mask on the ground
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float big = texture(noise, p * 0.011).r;
	float mid = texture(noise, p * 0.07).r;
	vec2 m = texture(mask, (p + (mid - 0.5) * 1.4 - area.xy) / area.zw).rg;
	vec3 g = texture(grass_c, p * 0.33).rgb * mix(vec3(0.62, 0.66, 0.52), vec3(0.98, 0.84, 0.62), big) * mix(0.75, 1.15, mid);
	vec3 s = texture(sand_c, p * 0.3).rgb * mix(0.85, 1.1, mid);
	vec3 c = mix(g, s * vec3(0.62, 0.50, 0.38), smoothstep(0.25, 0.75, m.g) * 0.85);
	ALBEDO = mix(c, s * vec3(0.95, 0.88, 0.76), smoothstep(0.35, 0.65, m.r));
	ROUGHNESS = 1.0;
}

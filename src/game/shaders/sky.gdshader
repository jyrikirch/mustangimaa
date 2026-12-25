shader_type sky;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.70, 0.82, 0.92), vec3(0.16, 0.38, 0.74), pow(h, 0.55));
	float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	c += vec3(1.0, 0.85, 0.6) * (pow(sun, 8.0) * 0.12 + pow(sun, 900.0) * 6.0);
	if (EYEDIR.y > 0.01) {
		vec2 uv = EYEDIR.xz / (EYEDIR.y + 0.18);
		float n = texture(noise, uv * 0.10).r * 0.62 + texture(noise, uv * 0.27 + 0.4).r * 0.26 + texture(noise, uv * 0.8).r * 0.12;
		float d = smoothstep(0.50, 0.72, n) * smoothstep(0.01, 0.22, EYEDIR.y);
		float shade = texture(noise, uv * 0.10 + LIGHT0_DIRECTION.xz * 0.02).r;
		c = mix(c, mix(vec3(1.02, 1.0, 0.97), vec3(0.72, 0.77, 0.85), smoothstep(0.45, 0.85, shade)), d * 0.9);
	}
	if (EYEDIR.y < 0.0) c = mix(c, vec3(0.45, 0.52, 0.38), smoothstep(0.0, -0.1, EYEDIR.y));
	COLOR = c;
}

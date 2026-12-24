shader_type sky;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 zenith : source_color; uniform vec3 horizon : source_color; uniform vec3 sun_col : source_color;
uniform vec3 sun_dir; uniform float cover = 0.4; uniform float stars = 0.0;
void sky() {
	vec3 d = EYEDIR; float y = max(d.y, 0.0);
	vec3 c = mix(horizon, zenith, pow(y, 0.45));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_col * (pow(s, 900.0) * 6.0 * (1.0 - cover * 0.9) + pow(s, 8.0) * 0.10 + pow(s, 60.0) * 0.12) * (1.0 - stars * 0.6);
	if (d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.14);
		float n = texture(noise_tex, uv * 0.07).r * 0.74 + texture(noise_tex, uv * 0.16).a * 0.26;
		float k = smoothstep(0.64 - cover * 0.28, 0.90 - cover * 0.30, n) * smoothstep(0.0, 0.16, d.y);
		float lit = n + texture(noise_tex, uv * 0.07 + normalize(sun_dir).xz * 0.03).r - 0.35;
		vec3 cl = mix(mix(horizon, zenith, 0.35) * 0.75, (horizon * 0.6 + sun_col * 0.55), clamp(1.25 - lit * 0.9, 0.0, 1.0));
		cl *= mix(1.0, 0.25, stars);
		c = mix(c, cl, k * 0.88);
		float st = texture(noise_tex, uv * 1.4).g;
		c += vec3(0.8, 0.9, 1.0) * smoothstep(0.90, 0.99, st) * stars * (1.0 - k) * 1.2;
	} else { c = mix(horizon, horizon * vec3(0.55, 0.48, 0.40), smoothstep(0.0, -0.25, d.y)); }
	COLOR = c;
}

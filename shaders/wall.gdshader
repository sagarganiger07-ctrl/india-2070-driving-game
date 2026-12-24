shader_type spatial;
// Painted plaster / cast concrete with monsoon streaks, damp bases and grain.
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grime = 0.7;
uniform float grain = 0.1;
uniform float forms = 0.0;
global uniform float wetness;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 h = abs(wn.y) > 0.6 ? wp.xz : vec2(abs(wn.x) > abs(wn.z) ? wp.z : wp.x, wp.y);
	vec4 a = texture(noise_tex, h * 0.11);
	vec4 b = texture(noise_tex, h * 0.6);
	vec4 st = texture(noise_tex, h * vec2(0.16, 0.022));
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	float vertical = 1.0 - smoothstep(0.4, 0.8, abs(wn.y));
	float streak = smoothstep(0.55, 0.95, st.a * 0.75 + a.r * 0.25) * vertical * smoothstep(0.1, 0.7, a.a);
	float damp = (1.0 - smoothstep(0.0, 1.3, wp.y + (a.r - 0.5) * 1.6)) * vertical;
	float blot = smoothstep(0.5, 0.85, a.a);
	col *= 1.0 + (b.g - 0.5) * grain * 4.0;
	col = mix(col, col * vec3(0.42, 0.40, 0.36), clamp(streak * 0.75 + blot * 0.32 + damp * 0.6, 0.0, 1.0) * grime);
	col *= mix(1.0, 0.72, (1.0 - vertical) * blot);
	if (forms > 0.5) {
		vec2 g = abs(fract(h / vec2(2.4, 1.2)) - 0.5);
		col *= 1.0 - 0.28 * smoothstep(0.488, 0.498, max(g.x, g.y));
	}
	ALBEDO = col * mix(1.0, 0.7, wetness);
	ROUGHNESS = mix(0.93, 0.5, wetness * (1.0 - vertical * 0.6));
	SPECULAR = 0.3;
}

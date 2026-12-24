shader_type spatial;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float wetness;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float hw = COLOR.b * 20.0;
	vec4 big = texture(noise_tex, wp.xz * 0.025);
	vec4 med = texture(noise_tex, wp.zx * 0.13);
	vec4 fine = texture(noise_tex, wp.xz * 0.8);
	if (hw - abs(UV.x) < med.a * 1.3) discard;
	vec3 col = mix(vec3(0.27, 0.125, 0.062), vec3(0.42, 0.25, 0.135), big.a);
	col *= 0.6 + fine.g * 0.5 + med.r * 0.3;
	float track = smoothstep(0.62, 0.2, abs(abs(UV.x) - 0.95) + (med.r - 0.5) * 0.4);
	col *= 1.0 - 0.28 * track;
	float grass = smoothstep(0.5, 0.75, med.r) * smoothstep(0.5, 0.1, abs(UV.x));
	col = mix(col, vec3(0.10, 0.13, 0.04) * (0.6 + fine.g), grass * 0.7);
	float pud = smoothstep(0.5, 0.62, big.r * 0.4 + med.r * 0.6) * wetness;
	ALBEDO = col * mix(1.0, 0.5, wetness);
	ROUGHNESS = mix(mix(0.97, 0.6, wetness), 0.05, pud);
	SPECULAR = 0.25;
}

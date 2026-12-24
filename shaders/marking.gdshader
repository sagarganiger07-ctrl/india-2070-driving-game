shader_type spatial;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise_tex, wp.xz * 0.22).a * 0.6 + texture(noise_tex, wp.xz * 0.9).g * 0.45;
	if (n > 0.66) discard;   // worn paint
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (0.55 + 0.4 * texture(noise_tex, wp.xz * 0.5).g);
	ROUGHNESS = 0.75;
}

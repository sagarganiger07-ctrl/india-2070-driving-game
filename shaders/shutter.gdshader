shader_type spatial;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	float r = UV.y * 11.0;
	float w = sin(r * 6.2831);
	vec4 n = texture(noise_tex, UV * vec2(0.2, 0.5) + COLOR.rg);
	vec3 col = pow(COLOR.rgb, vec3(2.2)) * (0.78 + 0.22 * w);
	col = mix(col, vec3(0.16, 0.07, 0.03), smoothstep(0.55, 0.8, n.a) * 0.7);
	ALBEDO = col; ROUGHNESS = 0.6; METALLIC = 0.35;
}

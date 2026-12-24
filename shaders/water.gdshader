shader_type spatial;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.06;
	vec4 a = texture(noise_tex, p + TIME * 0.012);
	vec4 b = texture(noise_tex, p.yx * 1.7 - TIME * 0.016);
	vec3 n = normalize(vec3((a.a - 0.5) * 0.35, 1.0, (b.a - 0.5) * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = vec3(0.018, 0.05, 0.045);
	ROUGHNESS = 0.05; METALLIC = 0.1; SPECULAR = 0.6;
}

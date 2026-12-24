shader_type spatial;
// COLOR.r: 0 = city dust, 1 = green countryside. COLOR.g: ploughed field amount.
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float wetness;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 big = texture(noise_tex, wp.xz * 0.008);
	vec4 med = texture(noise_tex, wp.xz * 0.06);
	vec4 fine = texture(noise_tex, wp.zx * 0.55);
	vec3 soil = mix(vec3(0.21, 0.125, 0.075), vec3(0.34, 0.235, 0.15), med.a) * (0.62 + fine.g * 0.7);
	vec3 grass = mix(vec3(0.085, 0.13, 0.03), vec3(0.20, 0.20, 0.07), big.a * 0.6 + med.r * 0.5) * (0.5 + fine.g * 0.9);
	float g = smoothstep(0.42, 0.62, COLOR.r * 0.55 + med.r * 0.45 + (big.r - 0.5) * 0.5);
	vec3 col = mix(soil, grass, g);
	ALBEDO = col * mix(1.0, 0.55, wetness);
	ROUGHNESS = mix(0.97, 0.6, wetness);
	SPECULAR = 0.2;
}

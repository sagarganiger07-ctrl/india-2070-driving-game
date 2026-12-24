shader_type spatial;
// COLOR.a marks limbs: 1.0 = static, 0.75/0.65 = legs, 0.55/0.45 = arms, 0.9 = tinted cloth.
// INSTANCE_CUSTOM: rgb = cloth tint, a = walk phase offset; phase speed in MODEL scale is constant.
uniform sampler2D noise_tex;
varying float cloth;
void vertex() {
	float a = COLOR.a; float s = 0.0; float piv = 0.86;
	if (a < 0.8 && a > 0.7) s = 1.0; else if (a < 0.7 && a > 0.6) s = -1.0;
	else if (a < 0.6 && a > 0.5) { s = -0.8; piv = 1.38; } else if (a < 0.5 && a > 0.4) { s = 0.8; piv = 1.38; }
	float amp = INSTANCE_CUSTOM.a >= 2.0 ? 0.06 : 0.55;
	float ang = sin(TIME * 5.6 + INSTANCE_CUSTOM.a * 40.0) * s * amp;
	float y = VERTEX.y - piv; float z = VERTEX.z;
	VERTEX.y = piv + y * cos(ang) - z * sin(ang);
	VERTEX.z = y * sin(ang) + z * cos(ang);
	cloth = (a > 0.85 && a < 0.95) || (a < 0.6 && a > 0.4) ? 1.0 : 0.0;
	COLOR.rgb = mix(COLOR.rgb, COLOR.rgb * INSTANCE_CUSTOM.rgb, cloth);
}
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)); ROUGHNESS = 0.9; SPECULAR = 0.2; }

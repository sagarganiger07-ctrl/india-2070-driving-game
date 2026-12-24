shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.3 + w.x * 0.35 + w.z * 0.27) * 0.05 + sin(TIME * 3.1 + w.x) * 0.015;
	VERTEX.xz += vec2(s, s * 0.6) * clamp(VERTEX.y * 0.25, 0.0, 1.5);
	COLOR *= INSTANCE_CUSTOM.a > 0.0 ? vec4(INSTANCE_CUSTOM.rgb, 1.0) : vec4(1.0);
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));
	ALBEDO = t.rgb * COLOR.rgb;
	NORMAL = FRONT_FACING ? NORMAL : NORMAL * -1.0;
	BACKLIGHT = t.rgb * 0.5;
	ROUGHNESS = 0.8; SPECULAR = 0.15;
}

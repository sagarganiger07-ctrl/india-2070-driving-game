shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, shadows_disabled;
global uniform float night;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
void fragment() {
	vec3 c = texture(atlas, UV).rgb;
	float l = 0.75 + 0.25 * sin(UV.y * 9000.0 + TIME * 8.0);
	ALBEDO = (c * 0.9 + vec3(0.02, 0.10, 0.14)) * l * (0.7 + 0.5 * night) * (0.94 + 0.06 * sin(TIME * 23.0));
	ALPHA = 0.82;
}

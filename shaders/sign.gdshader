shader_type spatial;
global uniform float night;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
void fragment() { vec3 c = texture(atlas, UV).rgb; ALBEDO = c * 0.85; ROUGHNESS = 0.55; EMISSION = c * night * 0.75; }

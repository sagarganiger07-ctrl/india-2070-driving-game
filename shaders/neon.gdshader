shader_type spatial;
global uniform float night;
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)); ROUGHNESS = 0.4; EMISSION = pow(COLOR.rgb, vec3(2.2)) * (0.25 + night * 3.2); }

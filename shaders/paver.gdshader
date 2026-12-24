shader_type spatial;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float wetness;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec4 m = texture(noise_tex, wp.xz * 0.1);
	vec4 f = texture(noise_tex, wp.xz * 0.8);
	vec3 col;
	if (wn.y > 0.5) {
		vec2 p = wp.xz / vec2(0.4, 0.4);
		vec2 id = floor(p); vec2 q = abs(fract(p) - 0.5);
		float chk = mod(id.x + id.y, 2.0);
		col = mix(vec3(0.30, 0.13, 0.085), vec3(0.33, 0.28, 0.20), chk) * (0.65 + f.g * 0.6);
		float fw = clamp(length(fwidth(p)), 0.0, 1.0);
		col *= 1.0 - 0.5 * smoothstep(0.44, 0.49, max(q.x, q.y)) * (1.0 - fw);
		col = mix(col, vec3(0.30, 0.21, 0.13), smoothstep(0.4, 0.75, m.a) * 0.75);
	} else {
		float along = abs(wn.x) > abs(wn.z) ? wp.z : wp.x;   // black/yellow kerb
		col = mix(vec3(0.03), vec3(0.62, 0.40, 0.03), step(0.5, fract(along * 0.5))) * (0.55 + f.g * 0.5);
		col = mix(col, vec3(0.25, 0.17, 0.10), m.a * 0.55);
	}
	ALBEDO = col * mix(1.0, 0.6, wetness);
	ROUGHNESS = mix(0.92, 0.4, wetness);
}

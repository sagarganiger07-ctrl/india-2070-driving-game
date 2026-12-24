shader_type spatial;
// UV.x = metres from the centre line, UV.y = metres along.
// COLOR.r = damage, COLOR.g = dust, COLOR.b = half width / 20.
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float wetness;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float dmg = COLOR.r; float dust = COLOR.g; float hw = COLOR.b * 20.0;
	vec4 big = texture(noise_tex, wp.xz * 0.018);
	vec4 med = texture(noise_tex, wp.zx * 0.09);
	vec4 fine = texture(noise_tex, wp.xz * 0.9);
	float edge = hw - abs(UV.x);
	// crumbling edge
	if (edge < (med.a - 0.35) * 1.1 * (0.35 + dmg)) discard;
	vec3 col = mix(vec3(0.030, 0.030, 0.033), vec3(0.085, 0.082, 0.078), big.a * 0.7 + med.r * 0.4);
	col *= 0.72 + fine.g * 0.6;
	float rough = 0.88;
	// repaired patches: darker, smoother rectangles with a tar rim
	vec2 cell = vec2(3.1, 5.3);
	vec2 id = floor(vec2(UV.x + 40.0, UV.y) / cell);
	vec2 f = fract(vec2(UV.x + 40.0, UV.y) / cell);
	float h = hash(id);
	if (h < 0.05 + dmg * 0.16) {
		vec2 lo = vec2(hash(id + 3.0), hash(id + 7.0)) * 0.3 + 0.06;
		vec2 hi = 1.0 - vec2(hash(id + 11.0), hash(id + 13.0)) * 0.3 - 0.06;
		vec2 q = min(f - lo, hi - f) * cell + (med.a - 0.5) * 0.35;
		float d = min(q.x, q.y);
		float inside = smoothstep(0.0, 0.05, d);
		col = mix(col, vec3(0.022, 0.022, 0.024) * (0.8 + fine.g * 0.5), inside * 0.85);
		col = mix(col, vec3(0.010), inside * (1.0 - smoothstep(0.06, 0.13, d)));
	}
	// alligator cracks where the damage is worst
	float zone = smoothstep(0.62 - dmg * 0.34, 0.72 - dmg * 0.2, big.r);
	float crack = max(texture(noise_tex, wp.xz * 0.13).b, texture(noise_tex, wp.xz * 0.31 + 0.3).b * zone);
	col = mix(col, vec3(0.008), crack * (zone * 0.9 + dmg * 0.12));
	// wheel tracks and oil line
	float lane = abs(abs(UV.x) - hw * 0.5);
	col *= 1.0 - 0.18 * smoothstep(0.7, 0.1, abs(lane - 0.75));
	// dust drifting in from the shoulders
	float shoulder = 1.0 - smoothstep(0.0, 1.7, edge + (med.a - 0.5) * 2.2);
	float dd = clamp(shoulder * 0.85 + dust * smoothstep(0.25, 0.75, med.r * 0.6 + big.a * 0.6), 0.0, 1.0);
	col = mix(col, vec3(0.30, 0.205, 0.125) * (0.7 + fine.g * 0.55), dd * 0.86);
	// rain
	float pud = smoothstep(0.52, 0.62, big.r * 0.5 + med.r * 0.5) * wetness;
	col *= mix(1.0, 0.55, wetness);
	rough = mix(rough, 0.42, wetness);
	rough = mix(rough, 0.04, pud);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	col += 0.025;   // no sky reflections in browsers, so shaded roads would be black
#endif
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = mix(0.35, 0.6, wetness);
	float e = 0.004;
	float gx = texture(noise_tex, wp.xz * 0.9 + vec2(e, 0.0)).g - fine.g;
	float gz = texture(noise_tex, wp.xz * 0.9 + vec2(0.0, e)).g - fine.g;
	vec3 n = normalize(vec3(-gx, 1.6, -gz) * vec3(1.0 - pud, 1.0, 1.0 - pud));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

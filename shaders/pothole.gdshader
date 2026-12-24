shader_type spatial;
render_mode depth_draw_opaque;
// A flat quad that ray-marches a real bowl below the road surface, so holes show
// true depth and parallax without cutting the road mesh.
// INSTANCE_CUSTOM: x = depth (m), y = water 0/1, z = seed, w = radius (m).
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float wetness;
varying vec3 wp; varying vec2 lp; varying flat vec4 cd;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Browsers take very long to compile plain texture() inside a loop.
#define TEX(t, uv) textureLod(t, uv, 0.0)
#define STEPS 8
#else
#define TEX(t, uv) texture(t, uv)
#define STEPS 14
#endif
float bowl(vec2 p) {
	float a = TEX(noise_tex, p * 0.10 + cd.z).a - 0.5;
	float r = length(p) / cd.w * (1.0 - a * 0.95);
	float f = TEX(noise_tex, p * 0.5 + cd.z).a - 0.5;
	return cd.x * (1.0 - smoothstep(0.42, 0.86, r)) * (1.0 + f * 0.7);
}
void vertex() {
	cd = INSTANCE_CUSTOM; lp = VERTEX.xz * cd.w * 1.0;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float r = length(lp) / cd.w;
	float a0 = texture(noise_tex, lp * 0.10 + cd.z).a - 0.5;
	float rr = r * (1.0 - a0 * 0.95);
	float brk = texture(noise_tex, wp.xz * 0.45).b;
	float g0 = texture(noise_tex, wp.xz * 0.9).g;
	if (rr > 0.9 + (g0 - 0.5) * 0.35) discard;
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float iy = 1.0 / max(-dir.y, 0.12);
	vec2 stp = dir.xz * iy;
	float d = 0.0; vec2 p = lp; float dstep = cd.x * 1.35 / float(STEPS);
	for (int i = 0; i < STEPS; i++) { p = lp + stp * d; if (d >= bowl(p)) break; d += dstep; }
	float dep = bowl(p);
	float e = 0.05;
	vec3 n = normalize(vec3(bowl(p + vec2(e, 0.0)) - bowl(p - vec2(e, 0.0)), 2.0 * e, bowl(p + vec2(0.0, e)) - bowl(p - vec2(0.0, e))));
	float k = dep / cd.x;
	float g = texture(noise_tex, p * 0.9 + cd.z).g;
	float peb = texture(noise_tex, p * 0.35 + cd.z).b;
	vec3 asphalt = vec3(0.035, 0.034, 0.034) * (0.6 + g * 0.9);
	if (cd.y > 1.5) asphalt = vec3(0.20, 0.105, 0.055) * (0.6 + g * 0.8);
	vec3 gravel = mix(vec3(0.20, 0.135, 0.085), vec3(0.32, 0.25, 0.18), g) * (1.0 - peb * 0.6);
	vec3 col = mix(asphalt * (1.0 - brk * 0.8), gravel, smoothstep(0.12, 0.45, k));
	col *= mix(1.0, 0.5, smoothstep(0.05, 0.35, k) * (1.0 - smoothstep(0.5, 0.95, k)));  // rim shadow
	float rough = 0.95;
	float water = max(mod(cd.y, 2.0), step(0.4, wetness));
	if (water > 0.5 && bowl(lp) > cd.x * 0.42) {
		vec2 rp = wp.xz * 0.2 + TIME * 0.02;
		n = normalize(vec3((texture(noise_tex, rp).a - 0.5) * 0.12, 1.0, (texture(noise_tex, rp.yx).a - 0.5) * 0.12));
		col = mix(col * 0.35, vec3(0.10, 0.065, 0.035), 0.7);
		rough = 0.03;
	}
	ALBEDO = col; ROUGHNESS = rough; SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

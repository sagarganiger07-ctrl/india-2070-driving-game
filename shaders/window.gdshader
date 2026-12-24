shader_type spatial;
// Glass pane with grille bars; some rooms light up at night.
global uniform float night;
varying vec3 wp;
float hash(vec3 p) { return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.5); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = hash(floor(COLOR.rgb * 255.0 + 0.5));
	vec2 g = fract(UV * vec2(6.0, 1.0));
	float bars = COLOR.a > 0.6 ? step(0.86, g.x) + step(0.92, fract(UV.y * 5.0)) : 0.0;
	bars = clamp(bars, 0.0, 1.0);
	ALBEDO = mix(mix(vec3(0.02, 0.03, 0.04), vec3(0.07, 0.09, 0.10), UV.y), vec3(0.12, 0.10, 0.09), bars);
	ROUGHNESS = mix(0.08, 0.7, bars);
	METALLIC = mix(0.35, 0.0, bars);
	vec3 warm = mix(vec3(1.0, 0.72, 0.38), vec3(0.75, 0.9, 1.0), step(0.6, fract(r * 7.0)));
	EMISSION = warm * night * step(0.45, r) * (1.0 - bars * 0.9) * 1.3 * (0.6 + 0.4 * (1.0 - UV.y));
}

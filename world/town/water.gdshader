shader_type spatial;
render_mode cull_disabled;
// River: dark green-brown body, moving ripples, sky reflection via low roughness.
uniform vec3 deep : source_color = vec3(0.07, 0.11, 0.10);
uniform vec3 shallow : source_color = vec3(0.18, 0.22, 0.18);
uniform float flow = 0.35;
uniform float rain = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 17853.13); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * flow;
	float n1 = vnoise(p * 0.35 + vec2(t, 0.0));
	float n2 = vnoise(p * 1.3 - vec2(t * 1.7, t * 0.3));
	float n3 = vnoise(p * 4.0 + vec2(t * 3.0, 0.0)) * (0.3 + rain);
	ALBEDO = mix(deep, shallow, n1 * 0.6);
	ROUGHNESS = 0.06 + 0.1 * rain;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	vec2 g = vec2(n2 - 0.5, n3 - 0.5);
	NORMAL_MAP = normalize(vec3(g * 0.9, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}

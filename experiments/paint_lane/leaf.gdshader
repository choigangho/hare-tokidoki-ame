shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
global uniform float wind_time;
uniform sampler2D leaf_tex : filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
varying vec4 vc;
varying float blade;
void vertex() {
	wp = VERTEX; wn = NORMAL; vc = COLOR;
	blade = step(length(UV), 0.0001);
	float t = wind_time;
	float g = sin(t * 1.3 + wp.x * 0.8 + wp.z * 0.6) * 0.6 + sin(t * 2.9 + wp.x * 2.3 - wp.z * 1.7) * 0.3;
	VERTEX += vec3(0.9, -0.15, 0.4) * g * 0.028 * UV2.x;
	VERTEX += vec3(0.4, 0.5, 0.2) * sin(t * 5.0 + dot(wp, vec3(9.0, 7.0, 11.0))) * 0.006 * UV2.x;
}
void fragment() {
	vec3 n = normalize(wn);
	vec4 big = stroke_at(wp, vec3(0.0, 0.0, 1.0), 2.2);
	vec3 c = vc.rgb * (1.0 + (big.r - 0.5) * 0.35);
	c *= mix(vec3(0.86, 1.0, 1.10), vec3(1.14, 1.02, 0.80), big.g);
	if (blade < 0.5) {
		vec4 t = texture(leaf_tex, UV);
		ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
		c *= 0.62 + 0.72 * t.r;
	}
	vec3 b = normalize(n + (vec3(big.r, big.g, big.b) - 0.5) * 0.45);
	NORMAL = normalize((VIEW_MATRIX * vec4(b, 0.0)).xyz);
	LIGHT_VERTEX = VERTEX + (VIEW_MATRIX * vec4(n * 0.10 + (big.rgb - 0.5) * 0.1, 0.0)).xyz;
	ALBEDO = c; ROUGHNESS = 1.0;
	EMISSION = c * shade(b, vc.a) * vec3(0.86, 1.10, 1.02);
}
void light() {
	float l = dot(NORMAL, LIGHT);
	float a = smoothstep(0.25, 0.65, ATTENUATION);
	float lit = mix(smoothstep(-0.12, 0.10, l) * 0.55, 1.0, smoothstep(0.38, 0.62, l)) * a;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * mix(vec3(0.92, 1.0, 0.62), vec3(1.05, 1.02, 0.86), lit);
}

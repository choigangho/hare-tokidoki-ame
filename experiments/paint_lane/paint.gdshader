shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
uniform sampler2D streak : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp; varying vec3 wn; varying vec3 wt; varying vec4 vc; varying vec2 kind; varying float loud;
void vertex() { wp = VERTEX; wn = NORMAL; wt = TANGENT.xyz; vc = COLOR; kind = UV2; loud = 1.0 - UV.x; }
float h3(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise3(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y), mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
void fragment() {
	// 윤곽은 건드리지 않고, 면 안에서만 형태를 따라 길게 붓질함
	vec3 n = normalize(wn), t = normalize(wt), b = cross(n, t); float k = clamp(kind.x, 0.6, 40.0);
	vec2 uv = vec2(dot(wp, t) / 2.6, dot(wp, b) / 0.95) / k;
	vec4 s = texture(streak, uv), g = texture(streak, uv * 0.43 + 0.31);
	float area = noise3(wp * 1.1 / k + 7.0) * 0.65 + noise3(wp * 2.7 / k) * 0.35;
	float m = smoothstep(0.44, 0.56, area + (g.r - 0.5) * mix(0.20, 0.42, loud));
	vec3 c = vc.rgb * mix(vec3(0.84, 0.94, 0.98), vec3(1.09, 1.02, 0.90), m) * (1.0 + ((s.r - 0.5) * 0.14 + (g.g - 0.5) * 0.08) * loud);
	float ao = clamp(vc.a + (g.r - 0.5) * 1.1 * (1.0 - vc.a), 0.0, 1.0);
	c = mix(c, min(c * 1.35 + 0.03, vec3(1.0)), kind.y * step(0.45, s.g) * 0.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); LIGHT_VERTEX = VERTEX + (VIEW_MATRIX * vec4(n * 0.012, 0.0)).xyz;
	ALBEDO = c * mix(0.72, 1.0, ao); ROUGHNESS = 1.0; EMISSION = c * shade(n, ao) * (0.94 + 0.16 * g.r);
}
void light() {
	float a = ATTENUATION; if (abs(kind.x - 2.4) < 0.05) a = 0.0;   // 함석 울타리: 해가 뒤에 있음
	DIFFUSE_LIGHT += lit_tone(dot(NORMAL, LIGHT), a, LIGHT_COLOR);
}

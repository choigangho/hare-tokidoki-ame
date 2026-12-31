shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
// 넓은 붓질 몇 번으로 칠한 면. 윤곽은 모형 그대로 곧고, 붓질은 색 온도와 빛 경계만 흔듦
uniform sampler2D streak : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp; varying vec3 wn; varying vec3 wt; varying vec4 vc; varying vec2 kind; varying vec2 along;
void vertex() { wp = VERTEX; wn = NORMAL; wt = TANGENT.xyz; vc = COLOR; kind = UV2; along = UV; }
float h3(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise3(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y), mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
varying float push; varying float soft;
void fragment() {
	vec3 n = normalize(wn), t = normalize(wt - n * dot(wt, n)), b = cross(n, t); float k = clamp(kind.x, 0.6, 40.0);
	bool rod = along.y > 50.0; float across = rod ? along.y - 100.0 : dot(wp, b);
	vec2 uv = rod ? vec2(dot(wp, t) / 1.5, (across + (noise3(wp * vec3(5.0, 2.2, 5.0)) - 0.5) * 0.10 + dot(wp, t) * 0.035) / 0.62) : vec2(dot(wp, t) / 3.4, across / 1.5) / k;
	vec4 s = texture(streak, uv), g = texture(streak, uv * vec2(0.57, 0.61) + 0.37);
	float quiet = 1.0 - along.x * 0.5;
	// 색 온도: 따뜻한 회색과 찬 회색이 넓게 갈림
	float warm = (s.r - 0.5) * 0.9 + (g.g - 0.5) * 0.7 + (noise3(wp * 0.9 / k) - 0.5) * 0.8;
	vec3 c = vc.rgb * mix(vec3(1.0), warm > 0.0 ? vec3(1.07, 1.01, 0.91) : vec3(0.91, 0.96, 1.09), clamp(abs(warm) * 1.5, 0.0, 1.0) * quiet * 0.8) * (1.0 + (g.r - 0.5) * 0.16 * quiet);
	c = mix(c, min(c * 1.25 + 0.05, vec3(1.0)), max(s.b * 0.35 * quiet, kind.y * 0.45));
	float ao = clamp(vc.a, 0.0, 1.0);
	push = ((s.r - 0.5) * 0.34 + (g.r - 0.5) * 0.22) * (rod ? 1.7 : 1.0);
	if (rod) c *= mix(vec3(0.80, 0.83, 0.78), vec3(1.04), smoothstep(0.30, 0.52, s.g * 0.6 + g.r * 0.4));   // 군데군데 올리브빛 회색으로 덧칠 soft = smoothstep(0.35, 0.65, noise3(wp * vec3(2.3, 1.1, 2.3) + 3.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); LIGHT_VERTEX = VERTEX + (VIEW_MATRIX * vec4(n * 0.012, 0.0)).xyz;
	ALBEDO = c * mix(0.80, 1.0, ao); ROUGHNESS = 1.0;
	// 풀밭과 길에서 되비친 빛: 낮은 곳과 아래를 보는 면이 연두와 크림빛을 받음
	float low = clamp(0.5 - n.y * 0.9, 0.0, 1.0) * mix(0.45, 1.0, smoothstep(3.2, 0.2, wp.y));
	vec3 bounce = mix(vec3(0.30, 0.27, 0.20), vec3(0.24, 0.33, 0.10), smoothstep(0.40, 0.62, g.g + 0.05)) * low * mix(0.55, 1.5, smoothstep(-0.5, -0.9, n.y) * float(rod || abs(kind.x - 0.7) < 0.05 || abs(kind.x - 0.6) < 0.05));
	// 둥근 기둥: 빛이 끊기는 자리가 가장 어둡고, 반대쪽 끝은 되비친 빛으로 다시 밝아짐
	float f = dot(n, normalize(vec3(0.60, 0.70, 0.22))) + push * 0.35;
	float core = rod ? mix(1.0, 0.70, smoothstep(0.50, 0.10, f) * smoothstep(-0.95, -0.25, f)) : 1.0;
	EMISSION = c * (shade(n, ao) * mix(vec3(1.0), vec3(0.95, 0.96, 1.06), 1.0 - core) * core + bounce * ao) * (1.0 + (s.g - 0.5) * 0.16 * quiet);
}
void light() {
	float a = ATTENUATION; if (abs(kind.x - 2.4) < 0.05) a = 0.0;   // 함석 울타리: 해가 뒤에 있음
	DIFFUSE_LIGHT += lit_tone((dot(NORMAL, LIGHT) - (along.y > 50.0 ? 0.12 : 0.0)) * (along.y > 50.0 ? 1.25 : 1.0) + push * 0.55, a, LIGHT_COLOR, soft);
}

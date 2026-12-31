shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
varying vec4 vc;
varying vec2 kind;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; vc = COLOR; kind = UV2; }
void fragment() {
	vec3 n = normalize(wn);
	float k = max(kind.x, 0.01);
	vec4 big = stroke_at(wp, n, 2.6 * k);
	vec4 small = stroke_at(wp.zyx * vec3(1.0, 1.0, 1.0) + 3.7, n.zyx, 1.5 * k);
	float far = smoothstep(6.0, 30.0, length(VERTEX)) * step(k, 5.0);
	// 붓질 하나하나의 색이 조금씩 다름
	vec3 c = vc.rgb;
	float v = (big.r - 0.5) * 0.26 + (small.r - 0.5) * 0.08 * (1.0 - far) + (small.b - 0.5) * 0.05 * (1.0 - far);
	c *= 1.0 + v;
	c *= mix(vec3(1.0), mix(vec3(0.92, 0.98, 1.12), vec3(1.08, 1.01, 0.90), big.g), 0.75);
	float edge = kind.y * smoothstep(0.25, 0.7, small.r + 0.15);
	c = mix(c, min(c * 1.45 + 0.05, vec3(1.0)), edge * 0.55);
	// 면의 기울기도 붓질마다 조금씩
	vec3 b = normalize(n + (vec3(big.r, big.g, small.r) - 0.5) * 0.34 + (vec3(small.g, small.b, small.r) - 0.5) * 0.16);
	NORMAL = normalize((VIEW_MATRIX * vec4(b, 0.0)).xyz);
	// 그림자를 붓질 단위로 밀어 가장자리를 붓자국으로
	vec3 an = abs(n);
	vec2 suv = an.y > an.x && an.y > an.z ? wp.xz : (an.x > an.z ? wp.zy : wp.xy);
	vec4 soft = texture(stroke_tex, suv / 2.6 + 0.37, 2.0);
	vec3 push = (vec3(soft.r, soft.g, soft.r) - 0.5) * 0.13;
	push -= n * dot(push, n);
	LIGHT_VERTEX = VERTEX + (VIEW_MATRIX * vec4(push + n * 0.035, 0.0)).xyz;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	float ao = clamp(vc.a + (small.r - 0.5) * 0.22 * (1.0 - vc.a) * 2.0, 0.0, 1.0);
	EMISSION = c * shade(b, ao);
	AO = ao;
}
void light() {
	float l = dot(NORMAL, LIGHT);
	float a = smoothstep(0.30, 0.62, ATTENUATION);
	float lit = mix(smoothstep(0.02, 0.16, l) * 0.72, 1.0, smoothstep(0.42, 0.72, l)) * a;
	if (abs(kind.x - 2.4) < 0.05) lit = 0.0;   // 함석 울타리: 해가 뒤에 있어 길 쪽 면은 늘 그늘
	// 빛과 그늘이 만나는 띠는 살짝 붉게
	float band = 4.0 * lit * (1.0 - lit);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * mix(vec3(1.0), vec3(1.10, 0.90, 0.80), band * 0.6);
}

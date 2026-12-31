shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
varying vec4 vc;
varying vec2 kind;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; vc = COLOR; kind = UV2; }
void fragment() {
	// 밑칠: 조용한 바탕. 붓자국은 stroke.gdshader 가 위에 얹음
	vec3 n = normalize(wn); vec4 big = stroke_at(wp, n, 5.0 * max(kind.x, 0.4));
	vec3 c = vc.rgb * (1.0 + (big.r - 0.5) * 0.08);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	LIGHT_VERTEX = VERTEX + (VIEW_MATRIX * vec4(n * 0.03, 0.0)).xyz;
	ALBEDO = c; ROUGHNESS = 1.0; EMISSION = c * shade(n, vc.a);
}
void light() {
	float a = smoothstep(0.35, 0.6, ATTENUATION);
	if (abs(kind.x - 2.4) < 0.05) a = 0.0;   // 함석 울타리: 해가 뒤에 있어 길 쪽 면은 늘 그늘
	DIFFUSE_LIGHT += lit_tone(dot(NORMAL, LIGHT), a, LIGHT_COLOR);
}

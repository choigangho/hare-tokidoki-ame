shader_type spatial;
// 김. 점마다 따로 피어올라 흩어진다. 장마다 그린 그림이 아니라 흐르는 결을 점 크기로 끊은 것이다.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://pixel/fold.gdshaderinc"
uniform vec2 size = vec2(.8, 1.3);
uniform vec3 tint : source_color = vec3(1., .9, .76);
uniform float thick = .5;
uniform float seed = 0.;
uniform float ppm = 80.;      // 1 m 의 점. 눈앞에서 보는 김은 잘게
uniform vec2 close = vec2(.55, 1.25);      // 눈에서 이만큼 가까우면 비운다
void vertex() {
	VERTEX = (inverse(MODEL_MATRIX) * vec4(folded((MODEL_MATRIX * vec4(VERTEX, 1.)).xyz), 1.)).xyz;
}
void fragment() {
	vec2 n = floor(UV * size * ppm);
	vec2 p = (n + .5) / ppm;
	float t = floor(TIME * 14.) / 14.;
	float high = clamp(1. - p.y / size.y, 0., 1.);
	float x = p.x - size.x * .5;
	x += (soft(vec2(high * 2.2 - t * .75, seed)) - .5) * .42 * high + (soft(vec2(high * 6. - t * 1.5, seed + 9.)) - .5) * .12;
	float wide = mix(.07, .30, high) * size.x / .8;
	float body = 1. - smoothstep(wide * .3, wide, abs(x));
	float curl = soft(vec2(x * 9. + seed * 5., high * 5. * size.y - t * 2.1)) * .6 + soft(vec2(x * 21., high * 13. * size.y - t * 3.7 + seed)) * .4;
	float a = body * smoothstep(.16, .58, curl) * smoothstep(0., .06, high) * pow(1. - high, .65);
	a = floor(a * 5. + grid4(n)) / 5.;
	if (a <= 0.) discard;
	ALBEDO = tint * .9;
	ALPHA = min(a * thick * 1.7, .85) * smoothstep(close.x, close.y, -VERTEX.z);      // 눈앞의 김은 큰 네모로 보이니 비운다
}

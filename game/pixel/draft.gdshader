shader_type spatial;
// 후드로 빨려 드는 연기. steam 과 반대로 아래에서 넓게 피어 위로 갈수록 좁고 빨라지며, 후드 밖으로는 한 점도 새지 않는다.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://pixel/fold.gdshaderinc"
uniform vec2 size = vec2(1.2, .9);
uniform vec3 tint : source_color = vec3(.92, .84, .74);
uniform vec3 hot : source_color = vec3(1., .55, .26);      // 숯에 비친 아래쪽
uniform float thick = .5;
uniform float seed = 0.;
uniform float gust = 0.;       // 기름이 떨어져 확 피는 순간
void fragment() {
	vec2 n = floor(UV * size * 96.);
	vec2 p = (n + .5) / 96.;
	float t = floor(TIME * 15.) / 15.;
	float high = clamp(1. - p.y / size.y, 0., 1.);
	float reach = mix(.50, .24, smoothstep(0., .8, high)) * size.x;
	float x = (p.x - size.x * .5) / reach;
	float rise = high * high * 1.4 + high * .8;                 // 위로 갈수록 빨리 끌려간다
	x += (soft(vec2(rise * 2.6 - t * 1.1, seed)) - .5) * .5 * (1. - high * .6);
	float curl = soft(vec2(x * 3.4 + seed * 5., rise * 3.2 - t * 2.4)) * .6 + soft(vec2(x * 8., rise * 8. - t * 4.6 + seed)) * .4;
	float a = (1. - smoothstep(.55, 1., abs(x))) * smoothstep(.34 - gust * .16, .72, curl) * smoothstep(0., .05, high) * (.35 + .65 * high);
	a = floor(a * 5. + grid4(n)) / 5.;
	if (a <= 0.) discard;
	ALBEDO = mix(hot, tint, smoothstep(0., .4, high)) * (.62 + .2 * gust);
	ALPHA = min(a * thick * (1. + gust * .6), .8);
}

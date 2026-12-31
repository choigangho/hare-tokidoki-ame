shader_type spatial;
// 본편 은색 전철(HareLocal)의 도트 겉. 차에 붙은 점(1/64 m)마다 한 색을 읽고, 빛은 거리의 다른 도트와 같은 단으로 끊는다.
render_mode cull_back, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D skin : source_color, repeat_enable, filter_nearest_mipmap;
uniform bool skinned = false;
uniform vec3 tint : source_color = vec3(1.);
// 1 이면 골이 진 스테인리스
uniform float steel = 0.;
// 스스로 내는 빛: 객실 안, 등, 행선지판
uniform float glow = 0.;
uniform vec3 glow_tint : source_color = vec3(1.);
uniform float reach = 260.;
varying vec3 at;
varying vec3 way;
varying vec2 cell;
void vertex() { at = VERTEX; way = NORMAL; }
void fragment() {
	vec3 n = normalize(way);
	bool lid = abs(n.y) > .72, end = !lid && abs(n.x) > .72;
	vec2 q = lid ? at.xz : end ? at.zy : at.xy;
	const float PPM = 64.;
	cell = floor(q * PPM);
	vec3 c = (skinned ? texture(skin, UV).rgb : vec3(1.)) * tint;
	float far_dot = smoothstep(.6, 1.6, max(fwidth(q.x), fwidth(q.y)) * PPM);
	float tone = (hash(cell) - .5) * .10 + (hash(floor(cell / vec2(5., 2.))) - .5) * .10;
	// 위에서 흘러내린 빗물 자국
	tone -= step(.80, hash(vec2(floor(q.x * 13.), 4.))) * step(q.y, 2.9 - hash(vec2(floor(q.x * 13.), 9.)) * 1.6) * .10 * (lid ? 0. : 1.);
	if (steel > 0. && !lid) {
		float rib = fract(q.y * 8.5);
		tone += (rib < .16 ? -.16 : rib < .30 ? .10 : 0.) * step(q.y, 1.72);
	}
	c *= 1. + tone * (1. - .6 * far_dot);
	c = mix(vec3(dot(c, vec3(.3, .55, .15))), c, .85);
	if (steel > 0.) c *= vec3(.72, .655, .60);
	c = floor(c * 22. + .5) / 22.;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	// 쇠에 어린 노을: 옆면은 위쪽일수록 하늘빛이 밝게 묻는다
	float sky = steel > 0. ? .35 + .65 * floor(smoothstep(1., 3.6, at.y) * 5.) / 5. : .25;
	ALBEDO = c * (glow > 0. ? .3 : .85);
	EMISSION = c * shade(3.5, up) + c * HAZE * sky * .9 + c * glow_tint * glow;
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	EMISSION += haze(VERTEX, INV_VIEW_MATRIX, far) * (glow > 0. ? .4 : 1.);
	ROUGHNESS = 1.;
}
void light() {
	float a = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.) * ATTENUATION;
	a = sqrt(clamp(a, 0., 2.5));
	a = floor(a * 7. + mix(.5, grid4(cell), .7)) / 7.;
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}

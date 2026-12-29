shader_type spatial;
// 상점가의 유리 지붕 너머. 지붕 밖에 선 굴뚝과 거기서 나와 바람에 눕는 연기가, 보는 자리를 따라 유리 뒤에서 움직여 보인다.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://pixel/fold.gdshaderinc"
uniform vec3 flue = vec3(0., 8., 4.);        // 굴뚝 머리의 자리(세계)
uniform float milk = 0.;        // 1이면 철망 든 흐린 유리(RoofTown.gd). 굴뚝과 연기는 그림자로만 비친다
uniform vec3 tint = vec3(.42, .39, .30);        // 흐린 유리의 색
uniform float mesh_ = 1.;        // 유리에 든 철망의 짙기
uniform float cut = 0.;        // 1이면 그림자가 비치는 점만 그린다. 나머지는 그 뒤의 골판 그림이 그대로 보인다(RoofSato.gd)
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 way = normalize(at - CAMERA_POSITION_WORLD);
	// 굴뚝이 선 세로면과 만나는 자리. 유리가 낮아 닿지 않으면 멀리 본다
	float far = way.z * (flue.z - at.z) > 0. ? (flue.z - at.z) / way.z : 40.;
	vec3 hit = at + way * min(far, 40.);
	vec2 n = floor(vec2(hit.x - flue.x, hit.y - flue.y) * 24.);
	vec2 p = (n + .5) / 24.;
	float t = floor(TIME * 12.) / 12.;
	vec3 c = mix(vec3(.46, .24, .20), vec3(.17, .13, .22), clamp(way.y * 1.1, 0., 1.));
	c += vec3(.10, .05, .02) * step(.62, soft(vec2(hit.x * .35 + t * .02, hit.y * 1.2)));
	// 연기: 굴뚝에서 솟아 서쪽으로 눕는다
	float up = p.y - .1;
	float lean = .5 * up + .22 * up * up;
	float wide = .16 + .30 * max(up, 0.);
	float x = (p.x - lean + (soft(vec2(up * 1.4 - t * .7, 3.)) - .5) * .5) / wide;
	float puff = soft(vec2(x * 1.6, up * 2.2 - t * 1.3)) * .6 + soft(vec2(x * 4., up * 5. - t * 2.2)) * .4;
	float a = (1. - smoothstep(.5, 1.1, abs(x))) * smoothstep(.26, .6, puff) * step(0., up) * exp(-up * .28);
	a = floor(a * 4. + grid4(n)) / 4.;
	c = mix(c, vec3(.74, .56, .46), clamp(a, 0., 1.) * .75);
	// 굴뚝과 빗물막이 갓
	if (abs(p.x) < .17 && p.y < 0. || abs(p.x) < .30 && abs(p.y - .22) < .05 || abs(abs(p.x) - .15) < .025 && p.y < .22 && p.y >= 0.) c = vec3(.07, .05, .07);
	if (milk > 0.) {
		vec2 w = abs(fract(vec2(at.x, at.z) * 20.) - .5);
		vec3 pane = tint * (1. - .16 * mesh_ * step(.42, max(w.x, w.y)));
		float dim = abs(p.x) < .30 && p.y < .27 ? .5 : 1.;
		if (cut > 0. && mix(dim, .72, clamp(a, 0., 1.)) > .96) discard;
		c = pane * mix(1., mix(dim, .72, clamp(a, 0., 1.)), .75);
	}
	ALBEDO = c;
}

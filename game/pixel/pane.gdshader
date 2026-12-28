shader_type spatial;
// 미닫이 유리. 안쪽 김이 서려 있고, 맺힌 물방울이 가끔 주르륵 흐르며 지나간 자리를 맑게 닦는다.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://pixel/fold.gdshaderinc"
uniform vec2 size = vec2(.9, 1.3);
uniform vec3 tint : source_color = vec3(1., .82, .58);
instance uniform float mist = 1.;
instance uniform float shift = 0.;
void fragment() {
	vec2 n = floor(UV * size * 96.);
	float t = floor(TIME * 15.) / 15.;
	float col = floor(n.x / 3.) + shift * 41.;
	float r = hash(vec2(col, 3.));
	float life = t * (.10 + r * .16) + r * 7.;
	float turn = floor(life);
	float on = step(.74, hash(vec2(col, turn)));
	// 흐르다 멈칫거리는 물방울
	float y = fract(life); y = (y + .05 * sin(y * 40.)) * size.y * 96. * 1.2;
	float wob = floor(soft(vec2(n.y * .08, col)) * 2.);
	float inside = step(abs(mod(n.x, 3.) - wob), .5);
	float trail = on * inside * step(n.y, y) * step(y - 70., n.y);
	float bead = on * inside * step(abs(n.y - y), 2.);
	float fog = smoothstep(.15, 1., soft(n * .045 + shift * 9.) * .7 + UV.y * .55) * .5 + soft(n * .3) * .06;
	fog = floor(fog * 6. + grid4(n)) / 6.;
	float dew = step(.985, hash(n + shift * 7.)) * .5;
	vec3 c = tint;
	float a = fog * .36 * mist * (1. - trail) + dew * .35 * mist;
	if (bead > 0.) { c = vec3(1., .95, .85); a = .75; }
	// 비스듬히 스치는 거리 불빛
	float glint = step(.93, fract((n.x + n.y * .6) / 150. + shift * .3)) * step(.3, soft(n * .1));
	a = max(a, glint * .13);
	ALBEDO = c;
	ALPHA = a;
}

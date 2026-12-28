shader_type spatial;
// 볕 줄기에 뜬 먼지. 점마다 따로 떠다니며 빛을 받을 때만 반짝인다.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, blend_add;
#include "res://pixel/fold.gdshaderinc"
uniform vec2 size = vec2(2., 1.6);
uniform float seed = 0.;
// 빛줄기 자체의 옅은 빛. 0이면 먼지만
uniform float beam = 0.;
void fragment() {
	vec2 p = UV * size;
	float t = floor(TIME * 15.) / 15.;
	float a = 0.;
	for (int k = 0; k < 2; k++) {
		float s = seed + float(k) * 7.;
		vec2 q = p + vec2(sin(t * .13 + s) * .3 + t * .012, t * (.010 + .006 * float(k)));
		vec2 c = floor(q * 6.);
		vec2 o = vec2(hash(c + s), hash(c + s + 3.7));
		vec2 at = (c + .2 + .6 * o + .12 * vec2(sin(t * .7 + o.x * 20.), cos(t * .5 + o.y * 20.))) / 6.;
		vec2 d = abs(floor(q * 96.) - floor(at * 96.));
		a += step(max(d.x, d.y), .5) * step(.55, o.x) * (.35 + .65 * max(0., sin(t * (.5 + o.y) + o.x * 30.)));
	}
	vec2 e = smoothstep(vec2(0.), vec2(.25), UV) * smoothstep(vec2(0.), vec2(.25), 1. - UV);
	float haze = beam * (.8 + .4 * soft(p * vec2(1.2, 3.) + vec2(t * .10, -t * .05))) * e.y * (1. - .45 * UV.x) * smoothstep(1., .82, UV.x) * smoothstep(0., .05, UV.x);
	// 빛줄기 안에 들어서거나 결을 따라 보면 옅어진다.
	haze *= smoothstep(.3, 1.8, length(VERTEX)) * smoothstep(.10, .60, abs(dot(normalize(NORMAL), normalize(VERTEX))));
	a *= mix(1., smoothstep(.3, 1.4, length(VERTEX)), step(.001, beam));
	haze = floor(haze * 90. + grid4(floor(p * 96.))) / 90.;
	ALBEDO = vec3(1., .80, .52) * (a * e.x * e.y * .55 + haze);
}

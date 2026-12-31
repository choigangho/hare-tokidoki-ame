shader_type spatial;
// 본편에서 오려 온 집 뼈대(Frames.gd)의 밑칠. 면마다 본편의 벽·지붕 색 하나만 칠하고, 빛은 거리의 다른 도트와 같은 단으로 끊는다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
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
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * .72;      // 본편 색 그대로면 노을에 하얗게 떠서 한 단 낮춘다
	float far_dot = smoothstep(.6, 1.6, max(fwidth(q.x), fwidth(q.y)) * PPM);
	float tone = (hash(cell) - .5) * .10 + (hash(floor(cell / vec2(5., 2.))) - .5) * .10;
	c *= 1. + tone * (1. - .6 * far_dot);
	c = mix(vec3(dot(c, vec3(.3, .55, .15))), c, .74);
	c = pow(floor(pow(c, vec3(1. / 2.2)) * 28. + .5) / 28., vec3(2.2));
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	ALBEDO = c * .85;
	EMISSION = c * shade(3.5, up) + c * HAZE * .22;
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	EMISSION += HAZE * far;
	ROUGHNESS = 1.;
}
void light() {
	float a = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.) * ATTENUATION;
	a = sqrt(clamp(a, 0., 2.5));
	a = floor(a * 7. + mix(.5, grid4(cell), .7)) / 7.;
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}

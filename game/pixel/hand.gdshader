shader_type spatial;
// 일인칭의 내 손과 소매(Hands.gd). 진짜 입체이지만 겉은 도트다: 겉면을 촘촘한 칸으로 나누고, 칸마다 빛과 그늘을 한 번만 재어 몇 단의 색으로 끊는다.
// COLOR.r 재료(살, 손톱, 젓가락, 동전, 소매, 걷은 단), COLOR.g 손가락 사이와 접힌 데의 그늘
render_mode cull_back, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform float ppm = 290.;
const vec3 PAINT[6] = { vec3(.68, .395, .265), vec3(.80, .54, .42), vec3(.30, .165, .065), vec3(.50, .47, .40), vec3(.060, .092, .165), vec3(.085, .125, .215) };
varying vec3 here;
varying vec3 normal;

void vertex() { here = VERTEX; normal = NORMAL; }

float noise(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.5); }

void fragment() {
	vec3 a = abs(normalize(normal));
	vec3 cell = (floor(here * ppm) + .5) / ppm;
	vec3 off = cell - here;
	if (a.x > a.y && a.x > a.z) off.x = 0.; else if (a.y > a.z) off.y = 0.; else off.z = 0.;
	// 칸 가운데가 화면에서 어디인지 풀어, 그 자리의 결과 그늘을 쓴다
	vec3 hx = dFdx(here), hy = dFdy(here);
	float xx = dot(hx, hx), xy = dot(hx, hy), yy = dot(hy, hy), bx = dot(off, hx), by = dot(off, hy), det = max(xx * yy - xy * xy, 1e-16);
	vec2 k = clamp(vec2(bx * yy - by * xy, by * xx - bx * xy) / det, -9., 9.);
	vec3 n = normalize(NORMAL + dFdx(NORMAL) * k.x + dFdy(NORMAL) * k.y);
	float shut = clamp(COLOR.g + dFdx(COLOR.g) * k.x + dFdy(COLOR.g) * k.y, 0., 1.);
	LIGHT_VERTEX = VERTEX + dFdx(VERTEX) * k.x + dFdy(VERTEX) * k.y;
	int what = int(COLOR.r * 8. + .5);
	vec3 c = PAINT[clamp(what, 0, 5)];
	vec3 id = floor((here + off) * ppm + .01);
	float grain = noise(id) - .5;
	if (what >= 4) {      // 성긴 천: 씨줄과 날줄이 엇갈린다
		c *= mod(id.x + id.y + id.z, 2.) < 1. ? 1.10 : .90;
		if (what == 5 && shut < .8) c *= .6;
	}
	c *= 1. + grain * (what == 0 ? .05 : .09);
	float dim = .34 + .66 * smoothstep(.12, .95, shut + grain * .10);
	float rim = smoothstep(.05, .34, dot(n, normalize(-VERTEX)) + grain * .05);      // 윤곽은 한 줄 어둡게 돌아간다
	dim *= mix(.52, 1., rim);
	dim = floor(dim * 5. + .5) / 5.;
	c *= mix(vec3(1., .80, .76), vec3(1.), dim) * dim;      // 살의 그늘은 붉다
	NORMAL = n;
	ALBEDO = c;
	EMISSION = c * shade(1., (INV_VIEW_MATRIX * vec4(n, 0.)).y);
	ROUGHNESS = 1.;
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .72 + .28, 0., 1.);
	float a = sqrt(clamp(face * ATTENUATION, 0., 2.5));
	a = floor(a * 4.5 + .5) / 4.5;
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI * .66;
}

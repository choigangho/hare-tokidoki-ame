shader_type spatial;
// 마을 뼈대의 땅과 길, 돌담. 그림 자리를 세계 좌표에서 바로 셈하므로 모양에는 점의 자리만 있으면 된다.
// 누운 면은 art, 선 면은 side 를 입는다. 빛은 dot.gdshader 처럼 점 한가운데에서 셈한다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D side : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 dots = vec2(512.);
uniform vec2 dots_side = vec2(512.);
uniform float ppm = 64.;
uniform float ppm_side = 96.;
// 이보다 누운 면만 땅으로 본다
uniform float lying = .62;
uniform float fine = 1.;
uniform float reach = 420.;
uniform float open_sky = 3.5;
uniform float cut_from = 1e6;      // 촬영용으로 늘린 거리(Longer.gd)가 지나는 자리는 이 x 부터 땅을 비운다
// 풀·아스팔트·시멘트가 섞인 땅은 재료 지도(town_trim.py)를 보고 고른다. 길 가장자리의 턱도 여기서 긋는다
uniform float tread = 1.;      // 디딤면은 밝게, 챌면은 그늘지게
uniform bool mixed = false;
uniform bool grassy = false;
uniform sampler2D chart : filter_linear, repeat_disable;
uniform sampler2D art_g : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// 시장 맞은편 축대: 돌 대신 흙과 풀(Slope.gd)
uniform bool earthy = false;
uniform sampler2D art_e : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 dots_e = vec2(512., 384.);
uniform sampler2D art_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D art_s : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D art_y : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D art_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
const vec4 PLOT = vec4(-330., -300., 500., 462.5);
varying vec3 at;
varying vec2 cell;

float grid4(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.));
	const int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + .5) / 16.;
}

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }

void fragment() {
	if (at.x > cut_from && abs(at.z - .4) < 9.) discard;
	vec3 n = normalize(cross(dFdx(at), dFdy(at)));
	vec3 eye = CAMERA_POSITION_WORLD - at;
	if (dot(n, eye) < 0.) n = -n;
	bool flat_ = abs(n.y) > lying;
	bool east = abs(n.x) > abs(n.z);
	bool bank = grassy && abs(n.y) < .76 && textureLod(chart, (at.xz - PLOT.xy) / PLOT.zw, 0.).r < .3;      // 가파른 풀 언덕. 옆에서 입혀 늘어지지 않는다
	if (bank) flat_ = false;
	vec2 m = flat_ ? at.xz : vec2(east ? at.z : at.x, -at.y);
	float p = flat_ ? ppm : ppm_side;
	vec2 size = flat_ ? dots : dots_side;
	vec2 q = m * p;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / size;
	vec2 gx = dFdx(q) / size, gy = dFdy(q) / size;
	vec4 c = flat_ ? textureGrad(art, uv, gx, gy) : textureGrad(side, uv, gx, gy);
	if (bank) c = textureGrad(art_g, uv * size / 512., gx * size / 512., gy * size / 512.);
	float past = at.z + 39.2 + (at.x + 22.7) * .2667;      // 흰 난간 선에서 길 쪽으로 나온 거리
	if (earthy && n.y < .93 && at.x > -72. && at.x < -9. && past > (at.x > -44. && at.y < 4.2 ? -6. : -.6) && past < 9. && at.y > .95 && at.y < 6.2) {
		vec2 e = floor(m * 64.) + .5;
		c = textureGrad(art_e, e / dots_e, dFdx(m) * 64. / dots_e, dFdy(m) * 64. / dots_e);
	}
	if (mixed && flat_) {
		vec2 spot = (floor(q / 2.) * 2. + 1.) / p;
		vec2 here = (spot - PLOT.xy) / PLOT.zw;
		if (here == clamp(here, vec2(0.), vec2(1.))) {
			float rough = fract(sin(dot(floor(q / 2.), vec2(12.99, 78.23))) * 43758.5) - .5;
			vec4 w = textureLod(chart, here, 0.);
			float sand = w.g + w.b - 1.;      // 둘 다 진하면 학교 운동장의 흙
			w.r = 1. - w.g - w.b;
			w.r += rough * .05 + .04 * sin(spot.x * 2.3 + sin(spot.y * 1.7) * 2.);
			float road = w.g - max(w.r, w.b);
			if (sand > .5) c = textureGrad(art_y, uv * dots / 384., gx * dots / 384., gy * dots / 384.);
			else if (sand > .1) c = textureGrad(art_c, uv * dots / 384., gx * dots / 384., gy * dots / 384.);
			else if (road > 0.) {
				if (road < .40) { c = textureGrad(art_c, uv * dots / 384., gx * dots / 384., gy * dots / 384.) * 1.12; if (road > .28) c.rgb *= .6; }
				else c = textureGrad(art_t, uv, gx, gy);
			} else if (w.b > w.r) {
				c = textureGrad(art_s, uv * dots / 384., gx * dots / 384., gy * dots / 384.);
				if (w.b - w.r < .14) c.rgb *= .74;
			} else c = textureGrad(art_g, uv, gx, gy);
			if (sand < .1 && w.r < max(w.g, w.b)) c.rgb *= 1. + .55 * smoothstep(.35, .7, w.a);      // 닳아 밝은 디딤면
		}
	}
	c.rgb *= flat_ ? tread : tread * tread;
	cell = floor(q);
	vec2 off = (cell + .5 - q) / p;
	vec3 along = flat_ ? vec3(1., 0., 0.) : (east ? vec3(0., 0., 1.) : vec3(1., 0., 0.));
	vec3 down = flat_ ? vec3(0., 0., 1.) : vec3(0., -1., 0.);
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(at + along * off.x + down * off.y, 1.)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	ALBEDO = c.rgb;
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	far = mix(floor(far * 8. + grid4(FRAGCOORD.xy)) / 8., far, fine);
	// 마을 너머 산과 섬은 저녁 공기에 잠긴다
	float deep = 1. - exp(-max(length(VERTEX) - 90., 0.) / 420.);
	ALBEDO *= 1. - deep;
	EMISSION = c.rgb * shade(open_sky, (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y) * (1. - deep) + haze(VERTEX, INV_VIEW_MATRIX, far) * (1. + deep * .9);
	ROUGHNESS = 1.;
}

void light() {
	float a = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.) * ATTENUATION;
	a = sqrt(clamp(a, 0., 2.5));
	a = mix(floor(a * 6. + mix(.5, grid4(cell), .7)) / 6., a, fine);
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}

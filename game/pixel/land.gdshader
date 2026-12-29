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
varying vec3 at;
varying vec2 cell;

float grid4(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.));
	const int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + .5) / 16.;
}

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }

void fragment() {
	vec3 n = normalize(cross(dFdx(at), dFdy(at)));
	vec3 eye = CAMERA_POSITION_WORLD - at;
	if (dot(n, eye) < 0.) n = -n;
	bool flat_ = abs(n.y) > lying;
	bool east = abs(n.x) > abs(n.z);
	vec2 m = flat_ ? at.xz : vec2(east ? at.z : at.x, -at.y);
	float p = flat_ ? ppm : ppm_side;
	vec2 size = flat_ ? dots : dots_side;
	vec2 q = m * p;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / size;
	vec2 gx = dFdx(q) / size, gy = dFdy(q) / size;
	vec4 c = flat_ ? textureGrad(art, uv, gx, gy) : textureGrad(side, uv, gx, gy);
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
	EMISSION = c.rgb * shade(open_sky, (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y) * (1. - deep) + HAZE * far * (1. + deep * .9);
	ROUGHNESS = 1.;
}

void light() {
	float a = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.) * ATTENUATION;
	a = sqrt(clamp(a, 0., 2.5));
	a = mix(floor(a * 6. + mix(.5, grid4(cell), .7)) / 6., a, fine);
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}

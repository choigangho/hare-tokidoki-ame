shader_type spatial;
// 담에 붙어 사는 것들: 담쟁이, 고사리, 풀, 꽃. 잎마다 한 장이고, 매달린 줄기는 끝으로 갈수록 크게 흔들린다.
// CUSTOM0: x 흔들리는 폭(m), y 때, z 밝기, w 그늘
render_mode cull_disabled, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 dots = vec2(256.);
uniform float now = 0.;
uniform float open_sky = 3.5;
varying vec2 cell;
varying vec4 own;
varying vec3 face;

void vertex() {
	own = CUSTOM0;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float t = floor(now * 15.) / 15.;
	// 바람은 한쪽에서 밀려와 담을 훑고 지나간다
	float gust = .45 + .55 * sin(t * .9 - p.x * .55) + .25 * sin(t * 2.3 - p.x * 1.3 + 1.);
	float a = own.x * gust;
	VERTEX.x += a * (.75 + .25 * sin(t * 3.1 + own.y));
	VERTEX.z += abs(own.x) * .35 * sin(t * 2.1 + own.y * 1.7);
	VERTEX += vec3(sin(t * 5.3 + own.y * 5.), cos(t * 4.7 + own.y * 3.), 0.) * .0022 * smoothstep(0., .01, abs(own.x));
	face = (MODEL_MATRIX * vec4(NORMAL, 0.)).xyz;
}

void fragment() {
	vec2 q = UV * dots, wide = max(fwidth(q), vec2(1e-4)), seam = floor(q + .5);
	vec4 c = textureGrad(art, (seam + clamp((q - seam) / wide, -.5, .5)) / dots, dFdx(UV), dFdy(UV));
	if (c.a < .5) discard;
	cell = floor(q);
	c.rgb *= own.z;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(face), 0.)).xyz);
	ALBEDO = c.rgb;
	EMISSION = c.rgb * shade(open_sky, normalize(face).y) * (.25 + .75 * own.w);
	ROUGHNESS = 1.;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float a = max(clamp(n * .85 + .15, 0., 1.), clamp(-n, 0., 1.) * .8) * ATTENUATION * mix(.4, 1., own.w);
	a = floor(sqrt(clamp(a, 0., 2.5)) * 5. + .5) / 5.;
	vec3 through = n < 0. ? vec3(1.15, 1.25, .55) : vec3(1.);      // 뒤에서 든 볕은 잎을 비쳐 노랗게 나온다
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR * through / PI;
}

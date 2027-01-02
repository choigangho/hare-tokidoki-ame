shader_type spatial;
// 젖은 길바닥. 아래에서 올려다본 화면(mirror)을 점마다 한 번씩만 읽어 비침도 도트로 찍힌다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/dusk.gdshaderinc"
uniform float reach = 60.;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wet : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform vec2 dots = vec2(32.);
uniform float ppm = 64.;
// 길보다 낮은 방이 있는 자리(세계 x0, z0, x1, z1). 여기는 길바닥을 깔지 않는다.
uniform vec4 pit = vec4(0.);
uniform vec4 pit_book = vec4(0.);
uniform vec4 pit_fog = vec4(0.);
// 가는 배수구(Floor.gd): 두 줄의 가운데 z, 반 너비, 서쪽 끝과 동쪽 끝 x. 이만큼 길바닥을 파낸다.
uniform vec3 slit = vec3(0.);
uniform vec2 slit_x = vec2(0.);
// 1이면 도트 그림은 그대로 두고 빛만 매끄럽게(고운 화면), 0이면 빛과 안개도 점으로 끊는다.
uniform float fine = 1.;
// 0보다 크면 물기 없이 닳아 반들거리는 돌: 색이 짙어지지 않고 웅덩이도 물결도 없이, 낮게 볼 때만 이만큼 흐리게 비친다.
uniform float polish = 0.;
// 영상(Reel.gd)의 비: 0보다 크면 빗방울 하나하나가 둥근 물결을 만든다. now 는 그 컷의 시각
uniform float rainy = 0.;
uniform float now = 0.;
varying vec3 at;
varying vec3 across;
varying vec3 downward;
varying vec2 cell;
varying float many;      // 화면 한 점에 들어가는 그림 점의 수. 많으면 점 흩기를 화면에 맞춰 물결무늬를 막는다(dot.gdshader 와 같음)

float grid(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.));
	const int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + .5) / 16.;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// 물결의 기울기(xz)와 마루의 밝기(z)
vec3 rings(vec2 p) {
	vec3 sum = vec3(0.);
	for (int k = 0; k < 3; k++) {
		float size_ = .26 + .13 * float(k); vec2 g = p / size_ + float(k) * 7.3, id = floor(g);
		for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
			vec2 c = id + vec2(float(x), float(y)); float life = .55 + .35 * hash(c + 3.1), run = now / life + hash(c + float(k)), turn = floor(run), t = fract(run);
			vec2 o = (g - c - vec2(hash(c + turn * 1.7), hash(c + turn * 2.9 + 5.))) * size_; float r = length(o), front = t * .19 * (.6 + .6 * hash(c + turn));
			float w = (r - front) / (.007 + .010 * t), a = exp(-w * w * .5) * (1. - t) * (1. - t); sum.xy += o / max(r, .004) * a * -w; sum.z += a;
		}
	}
	return sum;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	across = (MODEL_MATRIX * vec4(TANGENT, 0.)).xyz;
	downward = (MODEL_MATRIX * vec4(BINORMAL, 0.)).xyz;
}

void fragment() {
	if (at.x > pit.x && at.z > pit.y && at.x < pit.z && at.z < pit.w) discard;
	if (at.x > pit_fog.x && at.z > pit_fog.y && at.x < pit_fog.z && at.z < pit_fog.w) discard;
	if (at.x > pit_book.x && at.z > pit_book.y && at.x < pit_book.z && at.z < pit_book.w) discard;
	if (slit.z > 0. && at.x > slit_x.x && at.x < slit_x.y && min(abs(at.z - slit.x), abs(at.z - slit.y)) < slit.z) discard;
	// 점 가운데의 색만 읽고, 고운 화면에서는 점과 점의 경계만 화면 한 점 너비로 잇는다.
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	vec2 gx = dFdx(UV), gy = dFdy(UV);
	vec4 c = textureGrad(art, uv, gx, gy);
	if (c.a < .5) discard;
	cell = floor(UV * dots);
	many = max(wide.x, wide.y);
	vec2 off = (cell + .5 - UV * dots) / ppm;
	vec3 snapped = at + across * off.x + downward * off.y;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(snapped, 1.)).xyz;
	float w = textureGrad(wet, uv, gx, gy).r;
	float puddle = step(.9, w);
	vec4 p0 = PROJECTION_MATRIX * vec4(VERTEX, 1.);
	vec4 p1 = PROJECTION_MATRIX * vec4(LIGHT_VERTEX, 1.);
	vec2 to = p1.xy / p1.w - p0.xy / p0.w;
	to.y *= sign((p0.y / p0.w) * (SCREEN_UV.y - .5) + 1e-9);
	vec2 look = SCREEN_UV + to * .5;
	look.y = 1. - look.y;
	float beat = floor(TIME * 7.);
	float n = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5);
	float near = clamp(6. / length(VERTEX), .15, 1.);
	// 웅덩이는 빗방울에 한 줄씩 흔들리고, 젖기만 한 돌은 위아래로 길게 번진다.
	vec3 clear = texture(mirror, look + vec2(sin(cell.y * 1.9 + cell.x * .35 + beat * 2.1) * .005 * near, sin(cell.x * .8 + beat * 1.7) * .004 * near)).rgb;
	vec3 ring = vec3(0.);
	if (rainy > 0. && length(VERTEX) < 22.) {
		ring = rings((floor(at.xz * 190.) + .5) / 190.) * smoothstep(22., 9., length(VERTEX)) * rainy;
		clear = texture(mirror, look + ring.xy * .030 * near + vec2(0., (n - .5) * .004 * near)).rgb;
	} else if (rainy > 0.) clear = texture(mirror, look).rgb;
	vec3 smear = vec3(0.);
	float sum = 0.;
	for (int i = -3; i < 9; i++) {
		float k = 1. - abs(float(i) - 1.) / 9.;
		vec3 s = texture(mirror, look + vec2((n - .5) * mix(.022, .012, fine), (float(i) + n - .5) * .026) * near).rgb;
		smear += s * s * k; sum += k;
	}
	smear = sqrt(smear / sum);
	float graze = pow(1. - clamp(dot(normalize(VIEW), NORMAL), 0., 1.), 1.6);
	vec3 seen = mix(smear * mix(.55 + .75 * n, .85 + .3 * n, fine), clear, puddle);
	seen *= 1. + clamp(ring.x + ring.y, -.6, 1.) * mix(.25, .5, puddle);
	seen += (vec3(.030, .040, .056) + seen * .5) * clamp(ring.z, 0., 1.) * mix(.35, 1., puddle);
	float amount = mix(clamp(w * 1.1, 0., 1.) * mix(.35, .95, graze), mix(.6, .95, graze), puddle);
	c.rgb *= mix(1., .5, w) * mix(1., .45, puddle);
	if (polish > 0.) {
		c.rgb = textureGrad(art, uv, gx, gy).rgb;
		seen = smear * (.94 + .12 * n);
		amount = polish * w * mix(.12, 1., graze);
	}
	ALBEDO = c.rgb;
	EMISSION = c.rgb * SHADE + seen * amount;
	float g = 0.;
	// 멀어질수록 노을빛 공기가 몇 단으로 끼운다.
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	far = mix(floor(far * 8. + grid(FRAGCOORD.xy)) / 8., far, fine);
	EMISSION += haze(VERTEX, INV_VIEW_MATRIX, far) * (1. - g * .7);
	ROUGHNESS = 1.;
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.);
	float a = face * ATTENUATION;
	// 여섯 단으로 끊고 사이는 점을 엇갈려 찍는다.
	a = sqrt(clamp(a, 0., 2.5));
	a = mix(floor(a * 6. + mix(.5, many > .7 ? grid(FRAGCOORD.xy) : grid(cell), .7)) / 6., a, fine);
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}

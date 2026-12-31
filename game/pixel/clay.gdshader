shader_type spatial;
// 점토처럼 빚은 덩어리(tools/pixel/clay.py). 겉면을 한 변 1/96 m 의 칸으로 나누고, 칸마다 가운데의 방향·그늘·색 하나만 쓴다.
// 붓으로 한 점씩 찍은 것처럼 보이면서 어느 쪽에서 봐도 진짜 모양이다.
render_mode specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform float fine = 1.;
uniform float ppm = 96.;
uniform float skin = 1.;        // 살과 머리카락의 점을 몇 배 잘게 찍나
uniform float reach = 60.;
uniform float open_sky = 1.;
uniform float wax = .35;
uniform float deep = 0.;        // 1 이면 골을 더 짙게 가른다
uniform float grain = .16;      // 점마다 다른 밝기(화강암은 크게)
uniform float carve = .9;      // 골과 등의 밝기 차이
// 재료마다 볼록한 데, 보통, 움푹한 데의 색 셋
uniform vec3 paint[18] : source_color;
uniform float rusty = 0.;       // 구리 녹이 번진 정도
uniform vec3 rust : source_color = vec3(.54, .37, .30);
uniform float wet = 0.;        // 비에 젖은 정도(Reel.gd). 짙어지고, 물줄기가 구불거리며 흘러내린다
varying float run;
varying vec3 at;
varying vec3 own;

float puff(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
	float a[8];
	for (int k = 0; k < 8; k++) { vec3 o = vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2)); a[k] = hash(i.xy + o.xy + (i.z + o.z) * vec2(37.3, 17.1)); }
	return mix(mix(mix(a[0], a[1], f.x), mix(a[2], a[3], f.x), f.y), mix(mix(a[4], a[5], f.x), mix(a[6], a[7], f.x), f.y), f.z);
}

void vertex() {
	own = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	// 칸 한가운데로 옮겨 읽는다. 면을 따라 움직인 만큼만 화면의 기울기로 되짚는다.
	int kind = clamp(int(round(COLOR.b * 255.)), 0, 5) * 3;
	float dots = ppm * (kind == 3 || kind == 6 ? skin : 1.);      // 얼굴과 손, 머리카락은 더 잘게 찍는다
	vec3 q = own * dots, n = normalize(cross(dFdy(own), dFdx(own)));
	vec3 mid = floor(q - .02 * n) + .5, off = (mid - q) / dots;
	vec3 dx = dFdx(own), dy = dFdy(own);
	float a = dot(dx, dx), b = dot(dx, dy), c = dot(dy, dy), e = dot(off, dx), f = dot(off, dy), det = max(a * c - b * b, 1e-14);
	vec2 s = clamp(vec2(c * e - b * f, a * f - b * e) / det, -40., 40.);
	float near = 1. - smoothstep(.45, 1.1, max(length(dx), length(dy)) * dots);      // 한 점이 화면 한 점보다 작아지면 그냥 읽는다
	s *= near;
	vec4 v = COLOR + dFdx(COLOR) * s.x + dFdy(COLOR) * s.y;
	vec3 nn = normalize(NORMAL + dFdx(NORMAL) * s.x + dFdy(NORMAL) * s.y);
	NORMAL = nn;
	vec3 cell = floor(q - .02 * n);
	float speck = hash(cell.xy + cell.z * vec2(3.1, 7.7));
	bool ink = v.r < .42;      // 눈과 입처럼 먹으로 찍은 자리
	float open_ = clamp(v.r, kind == 3 && !ink ? .76 : 0., 1.), bump = v.g;      // 살은 그늘져도 얼굴이 읽히게 덜 어둡다
	float up = (INV_VIEW_MATRIX * vec4(nn, 0.)).y;
	float tone = mix(open_ * .95, .60 + (open_ - .88) * 2.6, deep * (kind == 3 ? .35 : 1.)) + (bump - .5) * (kind == 3 ? min(carve, 1.1) : carve) + up * .10 + ((speck - .5) * grain + (puff(mid / dots * 9.) - .5) * .30) * (skin > 1. ? (kind == 3 ? .15 : .55) : 1.);      // 살결은 얼룩 없이 매끈하게
	if (kind == 3) tone = ink ? .06 : max(tone, .38);
	tone = floor(clamp(tone, 0., 1.) * 6. + .5) / 6.;
	vec3 col = tone > .62 ? mix(paint[kind + 1], paint[kind], (tone - .62) / .38) : mix(paint[kind + 2], paint[kind + 1], tone / .62);
	if (rusty > 0.) {
		float r = puff(vec3(mid.x, mid.y * .42, mid.z) / dots * 7.) * .7 + puff(mid / dots * 23.) * .3 + (speck - .5) * .12;
		r = floor(smoothstep(.44, .70, r + (.5 - open_) * .10) * 4. + .5) / 4.;
		col = mix(col, rust * (.35 + .8 * tone), r * rusty * (kind == 3 && skin > 1. ? .5 : 1.));
	}
	run = 0.;
	if (wet > 0.) {
		float t = floor(TIME * 30.) / 30.;
		vec2 lane = mid.xz / dots * 42. + vec2(sin(mid.y / dots * 21.), cos(mid.y / dots * 17.)) * .35;      // 물길 한 줄은 2.4cm
		vec2 id = floor(lane);
		float who = hash(id), side = length(fract(lane) - .5);
		float along = fract(mid.y / dots * (.9 + who) + t * (.10 + .32 * who) + who * 9.);      // 위에서 아래로
		float bead = .16 * smoothstep(.12, .0, along) + .34 * smoothstep(.55, .0, along);      // 물줄기 머리만 밝으면 옅은 조각이 떠 보인다
		run = bead * step(side, .30) * step(.52, who) * smoothstep(.9, .5, abs(up)) * (kind == 3 && skin > 1. ? .35 : 1.);
		float damp = wet * mix(.62, 1., puff(vec3(mid.x, mid.y * .3, mid.z) / dots * 11.));
		col *= mix(1., .66, damp);
		run = floor(run * 4. + .5) / 4. * wet * smoothstep(.05, .15, max(length(dx), length(dy)) * dots);      // 바짝 다가가면 한 칸이 커서 물줄기가 네모 조각으로 보인다
		col += vec3(.10, .12, .15) * run;
	}
	ALBEDO = col * mix(.45, 1., open_);
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(at + mat3(MODEL_MATRIX) * (dx * s.x + dy * s.y), 1.)).xyz;
	EMISSION = col * shade(open_sky, up) * mix(.35, 1., open_) * (fold.w < -1.5 ? fold.z : 1.);
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	far = mix(floor(far * 8. + grid4(FRAGCOORD.xy)) / 8., far, fine);
	EMISSION += HAZE * far;
	ROUGHNESS = 1.;
}

void light() {
	float a = clamp(dot(NORMAL, LIGHT) * .85 + .15, 0., 1.) * ATTENUATION;
	a = sqrt(clamp(a, 0., 2.5));
	a = floor(a * 9. + .5) / 9.;
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.), 26.) * step(0., dot(NORMAL, LIGHT));
	if (wet > 0.) {
		float g = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.), 60.) * 2.6 + pow(1. - max(dot(NORMAL, VIEW), 0.), 4.) * max(dot(NORMAL, LIGHT), 0.) * 1.6 + run * 1.2 * max(dot(NORMAL, LIGHT) + .3, 0.);
		SPECULAR_LIGHT += floor(min(g, 3.) * 5. + .5) / 5. * wet * .30 * ATTENUATION * LIGHT_COLOR / PI;
	}
	DIFFUSE_LIGHT += floor(s * 4. + .5) / 4. * wax * ATTENUATION * LIGHT_COLOR / PI;
}

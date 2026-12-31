shader_type spatial;
// 바람에 휘고 몰아치는 비(Squall.gd 가 세운다). 빛을 더하기만 하므로 어두운 데와 등불 곁에서만 보인다.
// 화면의 dot 점 칸에 맞춰 한 칸씩 찍고 밝기도 몇 단으로 끊는다. 그래서 바람에 누운 줄기가 계단진 도트 선이 된다.
// 바람: 세졌다 잦아드는 돌풍에 방울이 밀리고(가는 방울일수록 더 눕는다), 짙고 성긴 비의 장막이 바람을 타고 흘러간다.
// 본편 Rainfall.gdshader 의 셈(방울 크기와 빠르기, 돌풍에 따른 짙기, 튀는 물 밑의 물안개)을 도트로 옮기고 휘는 길과 장막을 더했다.
render_mode world_vertex_coords, unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// 1 빗줄기, 2 바닥에서 튀는 물, 3 처마에서 떨어지는 물, 4 우산에 부딪혀 튀는 물, 5 땅에 깔린 물안개
uniform int kind = 1;
uniform float now = 0.;
uniform float focus = 8.;
uniform float blur = .05;
uniform vec4 lamp_at[14];
uniform vec4 lamp_tone[14];
uniform int lamps = 0;
uniform vec4 shade_a = vec4(0., -9., 0., 0.);
uniform vec4 shade_b = vec4(0., -9., 0., 0.);
// 위에서 내려다본 높이 지도(Squall.gd)와 그 땅(x, z, 너비, 깊이), 처마 물이 떨어지는 자리들(x, 높이, z, 바닥)
uniform sampler2D tops : filter_nearest, repeat_disable;
uniform vec4 land = vec4(-62., -18., 64., 36.);
uniform sampler2D lips : filter_nearest, repeat_disable;
uniform int lip_count = 0;
uniform float gain = 1.;
// 바람(m/s): 불어 가는 쪽(x, z)과 평균 빠르기, 돌풍의 폭
uniform vec4 wind = vec4(.25, .97, 2.6, .8);
uniform float spot_ = 3.;
varying vec3 glow;
varying flat vec2 core;      // 네모 안에서 진짜 줄기가 차지하는 몫
varying flat float dim;
varying flat float cell_;      // 이 방울의 도트 한 칸(화면 점). 먼 것은 잘고 가까운 것은 굵다

float h1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
// 돌풍: 빠르기와 그때까지 밀려간 거리. 거리는 빠르기를 적분한 식이라 바람이 바뀌어도 방울이 튀지 않는다
float gust(float t) { return wind.z * (1. + wind.w * (.62 * sin(t * 1.15 + .4) + .38 * sin(t * 2.7 + 1.9))); }
float blown(float t) { return wind.z * (t + wind.w * (-.62 / 1.15 * cos(t * 1.15 + .4) - .38 / 2.7 * cos(t * 2.7 + 1.9))); }
// 바람을 타고 흘러가는 짙고 성긴 결. 0~1
float veil(vec2 p) {
	p -= wind.xy * blown(now) * 1.25; vec2 q = vec2(dot(p, wind.xy), dot(p, vec2(-wind.y, wind.x)));
	float a = sin(q.x * .95 + 1.3 * sin(q.y * .55 + .6)) * .5 + sin(q.x * 2.1 + q.y * .8 + 2. * sin(q.y * .33)) * .3 + sin(q.x * .37 - q.y * .6) * .35;
	return smoothstep(-.60, .80, a);
}
vec3 lit(vec3 p, vec3 eye) {
	vec3 c = vec3(.050, .068, .098);      // 저문 하늘
	vec3 v = normalize(p - eye);
	for (int i = 0; i < lamps; i++) {
		vec3 l = lamp_at[i].xyz - p;
		float d2 = dot(l, l), r = lamp_at[i].w;
		float back = .45 + 1.6 * pow(max(dot(v, l / sqrt(d2 + 1e-4)), 0.), 5.);      // 등을 마주 볼 때 더 빛난다
		c += lamp_tone[i].rgb * back / (.5 + d2) * smoothstep(r, r * .3, sqrt(d2));
	}
	return c / (1. + max(c.r, max(c.g, c.b)) * .75);      // 등 바로 곁에서도 하얗게 뭉치지 않게 눌러 준다
}
float top(vec2 p) {
	vec2 u = (p - land.xy) / land.zw;
	return u.x < 0. || u.y < 0. || u.x > 1. || u.y > 1. ? 0. : textureLod(tops, u, 0.).r;
}
// 방울이 온 길을 바람 쪽으로 거슬러 올라가며 지붕에 막히는지 본다. 그래서 바람받이 처마 밑으로는 비가 들이친다
bool inside(vec3 p, vec2 lean) {
	const float up[9] = {0., .22, .55, 1., 1.7, 2.7, 4.2, 6., 8.5};
	for (int i = 0; i < 9; i++) if (top(p.xz - lean * up[i]) > p.y + up[i] + .06) return true;
	return false;
}
// 바람이 불어 오는 쪽으로 비스듬히 거슬러 올라가 우산에 막히는지 본다
bool under(vec3 p, vec4 s, vec2 lean) { return p.y < s.y + .1 && length(p.xz - lean * (s.y - p.y) - s.xz) < .60; }
bool dry(vec3 p, vec2 lean) { return under(p, shade_a, lean) || under(p, shade_b, lean) || inside(p, lean); }
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	float id = float(INSTANCE_ID), a = h1(id * .731 + 1.3), b = h1(id * 1.317 + 7.1), c = h1(id * .417 + 3.7), e = h1(id * 2.113 + 9.2);
	float px = 2. / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);      // 거리 1m 에서 화면 한 점의 크기
	vec3 p; vec3 along = vec3(0., 1., 0.); float wide = .002, tall = .01, power = 1.; bool gone = false;
	vec2 air = wind.xy * gust(now); 
	if (kind == 1) {
		// 세 겹: 렌즈 앞 6m, 14m, 34m 상자를 되풀이한다. 앞은 드물고 뒤는 촘촘하다
		int band = INSTANCE_ID % 80 == 0 ? 0 : INSTANCE_ID % 80 < 16 ? 1 : 2;
		float side = band == 0 ? 6. : band == 1 ? 14. : 34., high = band == 2 ? 15. : 9.;
		float big = e * e, fast = mix(5.6, 9.4, big), push = mix(1.25, .8, big);
		float y = mod(c * high - now * fast, high), curl = id * 1.7;
		vec2 wave = vec2(sin(y * .9 + now * 2.1 + curl), cos(y * .7 - now * 1.7 + curl * 1.3)), turn = vec2(.10, .16) * wind.z * .30;      // 소용돌이에 휘는 길
		vec2 q = vec2(a, b) * side + wind.xy * blown(now) * push + wave * turn;
		q = mod(q - eye.xz, side) - side * .5 + eye.xz;
		vec2 bend = vec2(cos(y * .9 + now * 2.1 + curl) * (2.1 - .9 * fast), -sin(y * .7 - now * 1.7 + curl * 1.3) * (-1.7 - .7 * fast)) * turn;
		vec3 flight = vec3(0., -fast, 0.); flight.xz = air * push + bend + (vec2(h1(id + .5), h1(id + .7)) - .5) * .5;
		p = vec3(q.x, y, q.y); along = normalize(flight);
		float thick = veil(q), d = length(p.xz - eye.xz);
		wide = mix(.0012, .0030, big); tall = length(flight) / 30. * mix(.7, 1.15, h1(id + 2.)); power = mix(.55, 1.5, big) * mix(.45, 1.35, thick);
		gone = h1(id + 6.) > mix(.30, 1., thick) || dry(p, flight.xz / fast) || length(p - eye) < .8 || (band == 2 && d < 5.) || (band == 1 && d < 2.);
	} else if (kind == 2) {
		// 한 방울이 부서진다. 0 번은 땅을 치는 납작한 번쩍임, 1~2 번은 그 위의 물보라, 나머지는 튀는 알갱이
		float drop = floor(id / 8.), bead = id - drop * 8., life = .17 + .17 * h1(drop + 4.), run = now / life + h1(drop * 1.7), turn = floor(run), t = fract(run) * life;
		float near = drop < 2200. ? 7. : 20.;
		vec2 q = vec2(h1(drop * 3.1 + turn * 1.9), h1(drop * 5.3 + turn * 2.7)) - .5;
		q = q * near + (near < 10. ? eye.xz - normalize(INV_VIEW_MATRIX[2].xz + vec2(1e-4)) * 3.6 : vec2(-39., 0.));
		float ground = top(q), thick = veil(q), big = .30 + 1.0 * pow(h1(drop + turn), 4.);
		if (bead < .5) { p = vec3(q.x, ground + .008, q.y); wide = .034 * big * (.4 + fract(run)); tall = .003; power = .8 * (1. - smoothstep(.15, .45, fract(run))); }
		else {
			float way = (bead + h1(id + turn)) * .8976, up = (.55 + .85 * h1(id * 1.3 + turn)) * sqrt(big), out_ = (.10 + .36 * h1(id * 2.3 + turn)) * big;
			p = vec3(q.x + cos(way) * out_ * t, ground + .010 + up * t - 4.9 * t * t, q.y + sin(way) * out_ * t); p.xz += air * t * .22;
			wide = (.0014 + .0022 * h1(id * 3.3)) * big; tall = wide + abs(up - 9.8 * t) * .010; power = 1.0 * (1. - .6 * t / life);
		}
		gone = p.y < ground + .004 || ground > eye.y + 7. || h1(drop * 2.9 + turn) > mix(.35, 1., thick) || dry(vec3(q.x, ground + .1, q.y), air / 8.) || length(p - eye) < .6;
	} else if (kind == 3) {
		// 처마 끝에 맺혀 있다 떨어지는 물. 지도에서 찾은 턱마다 제 박자로 떨어지고 바람에 밀린다
		int spot = INSTANCE_ID / 4; vec4 lip = texelFetch(lips, ivec2(spot % max(lip_count, 1), 0), 0);
		float k = h1(float(spot) * 1.9), every = mix(.16, 1.5, k * k), t = mod(now + float(INSTANCE_ID % 4) * every + k * 9., every * 4.) - .25, f = max(t, 0.);
		p = lip.xyz; p.y -= 4.9 * f * f; p.xz += air * .30 * f * f; along = normalize(vec3(air.x * .6 * f, -9.8 * f - .01, air.y * .6 * f));
		wide = .0036; tall = .014 + 9.8 * f * .022; power = 1.7; gone = p.y < lip.w + .03 || t > 1.4;
	} else if (kind == 4) {
		// 우산 천(로컬 자리: 꼭대기 .88, 반지름 .62, 처짐 .27)
		float t, way = a * 6.2832; vec2 slip;
		if (INSTANCE_ID % 4 == 0) { t = mod(now + b * 1.3, 1.3) - .4; way = floor(a * 16.) / 16. * 6.2832; float f = max(t, 0.); p = vec3(cos(way) * .63, .60 - 4.9 * f * f, sin(way) * .63); slip = air * .35 * f * f; wide = .0030; tall = .012 + 9.8 * f * .024; power = 1.2; if ((MODEL_MATRIX * vec4(p.x, 0., p.z, 0.)).y > -.04 && e > .2) power = 0.; }      // 물은 기운 우산의 낮은 쪽으로 모인다
		else { float life = .15 + .1 * c, run = now / life + b, turn = floor(run); t = fract(run) * life; float r = sqrt(h1(id + turn)) * .6; way = h1(id * 1.7 + turn) * 6.2832; float w2 = h1(id * 2.7 + turn) * 6.2832; p = vec3(cos(way) * r + cos(w2) * .4 * t, .89 - .27 * r / .62 + (.35 + .6 * e) * t - 4.9 * t * t, sin(way) * r + sin(w2) * .4 * t); slip = air * .3 * t; wide = .0016; tall = .003; power = .7; }
		p = (MODEL_MATRIX * vec4(p, 1.)).xyz; p.xz += slip; gone = inside(p, air / 8.) || p.y < .02;
	} else {
		// 바닥을 쓸고 가는 물보라
		vec2 q = vec2(a * 20., b * 16.) + wind.xy * blown(now) * .55; q = mod(q, vec2(20., 16.)) + vec2(-48., -8.);
		p = vec3(q.x, .10 + .30 * c, q.y);
		wide = 1.8 + 2.2 * c; tall = .35 + .6 * e; power = .26 * veil(q); gone = inside(p, air / 8.) || length(p - eye) < 2.5;
	}
	vec3 to = p - eye; float d = length(to), one = d * px;
	vec3 side = normalize(cross(along, to));
	glow = lit(p, eye) * power * gain * exp(-d * .035);
	float fit = VIEWPORT_SIZE.y / 1080. * spot_ / 3., w = wide;
	cell_ = max(1., floor(fit * (kind == 5 ? 4. : kind == 2 || kind == 4 ? (d < 3.5 ? 3. : 2.) : d < 9. ? 3. : 2.) + .5)); float cell = cell_;
	if (kind < 5) {
		float fuzz = kind == 1 ? abs(1. / d - 1. / focus) * blur * .22 * d : 0.;      // 초점 밖에서 번지는 크기(m)
		w = max(max(wide, one * cell), min(fuzz, one * cell * 1.7)); tall = max(tall, w);
		glow *= clamp(wide / w * (kind == 2 ? 2.2 : 3.2), .10, 1.);
	}
	// 칸에 맞춰 찍을 자리가 모자라지 않게 네모는 한 칸씩 넓힌다
	vec2 full = vec2(w, tall) + one * cell * 2.; core = vec2(w, tall) / full; dim = h1(id + 11.);
	p += side * (UV.x - .5) * full.x + along * (.5 - UV.y) * full.y;
	VERTEX = gone ? vec3(0.) : p;
}
float grid(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.));
	const int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + .5) / 16.;
}
void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / cell_), off = (cell + .5) * cell_ - FRAGCOORD.xy;
	vec2 q = abs(UV + dFdx(UV) * off.x + dFdy(UV) * off.y - .5) * 2. / core;
	float k;
	if (kind == 5) { k = pow(max(0., 1. - length(q)), 1.5); k = floor(k * 5. + grid(cell)) / 5.; }
	else { if (q.x > 1. || q.y > 1.) discard; k = kind == 1 ? ceil((1. - q.y * q.y) * 3.) / 3. : 1.; }
	ALBEDO = glow * k;
}

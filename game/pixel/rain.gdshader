shader_type spatial;
// 바람에 휘고 몰아치는 비(Squall.gd 가 세운다). 빛을 더하기만 하므로 어두운 데와 등불 곁에서만 보인다.
// 화면의 dot 점 칸에 맞춰 한 칸씩 찍고 밝기도 몇 단으로 끊는다. 그래서 바람에 누운 줄기가 계단진 도트 선이 된다.
// 바람: 세졌다 잦아드는 돌풍에 방울이 밀리고(가는 방울일수록 더 눕는다), 짙고 성긴 비의 장막이 바람을 타고 흘러간다.
// 본편 Rainfall.gdshader 의 셈(방울 크기와 빠르기, 돌풍에 따른 짙기, 튀는 물 밑의 물안개)을 도트로 옮기고 휘는 길과 장막을 더했다.
render_mode world_vertex_coords, unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// 1 빗줄기, 2 바닥에서 튀는 물, 3 처마에서 떨어지는 물, 4 우산에 부딪혀 튀는 물, 5 땅에 깔린 물안개, 6 처마 홈통에서 넘쳐 쏟아지는 물줄기와 그 밑의 물튐
uniform int kind = 1;
uniform float now = 0.;
uniform float focus = 8.;
uniform float blur = .05;
uniform vec4 lamp_at[14];
uniform vec4 lamp_tone[14];
uniform int lamps = 0;
// 펴 든 우산들의 한가운데
uniform vec4 shades[8];
uniform int shade_count = 0;
// kind 4 의 우산: 걸어가는 빠르기(m/s)와 펴진 정도
uniform vec3 carry = vec3(0.);
uniform float open_ = 1.;
// 위에서 내려다본 높이 지도(Squall.gd)와 그 땅(x, z, 너비, 깊이), 처마 물이 떨어지는 자리들(x, 높이, z, 바닥)
uniform sampler2D tops : filter_nearest, repeat_disable;
uniform vec4 land = vec4(-62., -18., 64., 36.);
uniform sampler2D lips : filter_nearest, repeat_disable;
uniform int lip_count = 0;
// 넘치는 자리: x, 높이, z, 물의 양(0~1)
uniform vec4 spouts[8];
uniform int spout_count = 0;
// kind 7 이 튀는 겉면의 점과 그 방향(Squall.gd 의 soak), 물이 맺혀 떨어지는 점들
uniform sampler2D hide_at : filter_nearest, repeat_disable;
uniform sampler2D hide_way : filter_nearest, repeat_disable;
uniform sampler2D edge_at : filter_nearest, repeat_disable;
uniform int hides = 1;
uniform int edges_ = 1;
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
// 지붕 옆이 골목으로 트인 데(서쪽·동쪽 끝 x, 처마 끝 z, 처마 높이). 높이 지도만으로는 지붕 밑이 다 막힌 것이 되니 따로 셈한다
uniform vec4 gap = vec4(0.);
// 서쪽 어귀(지붕이 시작되는 x, 물방울이 날려 드는 깊이, 북쪽·남쪽 끝 z)
uniform vec4 mouth = vec4(0.);
bool inside(vec3 p, vec2 lean) {
	if (gap.w > 0. && p.x > gap.x && p.x < gap.y + 3. && p.z > gap.z && p.z < gap.z + 6. && p.y < gap.w) {
		if (lean.y < .03) return true;
		float up_ = (p.z - gap.z + .1) / lean.y; p = vec3(p.x - lean.x * up_, p.y + up_, p.z - lean.y * up_);      // 처마 끝을 지나던 때로 되돌린다
		if (p.y > gap.w || p.x < gap.x || p.x > gap.y) return true;
	}
	const float up[9] = {0., .22, .55, 1., 1.7, 2.7, 4.2, 6., 8.5};
	// 돌풍에는 낮은 데서만 밀린다. 높이 있을 때는 고른 바람을 따라 왔다. 돌풍마다 온 비가 한꺼번에 옆 건물에 가려지지 않게
	vec2 even = wind.xy * wind.z / 8., puff_ = lean - even;
	for (int i = 0; i < 9; i++) if (top(p.xz - even * up[i] - puff_ * min(up[i], 1.2)) > p.y + up[i] + .06) return true;
	return false;
}
// 바람이 불어 오는 쪽으로 비스듬히 거슬러 올라가 우산에 막히는지 본다
bool under(vec3 p, vec4 s, vec2 lean) { return p.y < s.y + .1 && length(p.xz - lean * (s.y - p.y) - s.xz) < .60; }
bool dry(vec3 p, vec2 lean) { for (int i = 0; i < shade_count; i++) if (under(p, shades[i], lean)) return true; return inside(p, lean); }
// 우산 천의 한 점(우산 자리)과 그 자리의 천이 보는 쪽. way 는 돌아간 각, s 는 꼭대기 0 에서 끝 1
vec3 cloth(float way, float s) { float sag = pow(abs(sin(way * 4.)), .7); float r = .62 * s * (1. - sag * s * .04); return vec3(cos(way) * r, .88 - .27 * pow(max(s, 0.), 1.7) + .025 * sag * s, sin(way) * r); }
vec3 cloth_way(float way, float s) {
	s = max(s, .06); vec3 n = cross(cloth(way + .03, s) - cloth(way - .03, s), cloth(way, s + .02) - cloth(way, s - .02));
	return normalize(n.y < 0. ? -n : n);
}
// 처마에서 떨어진 지 t 초 된 물이 지금 있는 자리
vec3 strand_at(float t, float fall, float spot, vec3 from) {
	float e_ = now - t + spot * 3.7, u = t / fall; vec3 p = from + vec3((sin(e_ * 1.9) * .6 + sin(e_ * 3.7 + 1.) * .3) * .055 * u, -4.9 * t * t, (sin(e_ * 2.3) * .05 + .02) * u);
	p.xz += wind.xy * gust(e_) * .11 * t * t; return p;
}
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	float id = float(INSTANCE_ID), a = h1(id * .731 + 1.3), b = h1(id * 1.317 + 7.1), c = h1(id * .417 + 3.7), e = h1(id * 2.113 + 9.2);
	float px = 2. / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);      // 거리 1m 에서 화면 한 점의 크기
	vec3 p; vec3 along = vec3(0., 1., 0.); float wide = .002, tall = .01, power = 1., glow_side = 1.; bool gone = false;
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
		float ground = top(q), thick = veil(q); if (gap.w > 0. && q.x > gap.x && q.x < gap.y + 3. && q.y > gap.z && q.y < gap.z + 6.) ground = 0.;
		float in_ = q.x - mouth.x; bool door = mouth.y > 0. && in_ > -.6 && in_ < mouth.y && q.y > mouth.z && q.y < mouth.w; if (door) ground = 0.;      // 트인 골목 앞은 지붕이 아니라 그 밑 바닥에 튄다
		float big = .30 + 1.0 * pow(h1(drop + turn), 4.);
		if (bead < .5) { p = vec3(q.x, ground + .008, q.y); wide = .034 * big * (.4 + fract(run)); tall = .003; power = .8 * (1. - smoothstep(.15, .45, fract(run))); }
		else {
			float way = (bead + h1(id + turn)) * .8976, up = (.55 + .85 * h1(id * 1.3 + turn)) * sqrt(big), out_ = (.10 + .36 * h1(id * 2.3 + turn)) * big;
			p = vec3(q.x + cos(way) * out_ * t, ground + .010 + up * t - 4.9 * t * t, q.y + sin(way) * out_ * t); p.xz += air * t * .22;
			wide = (.0014 + .0022 * h1(id * 3.3)) * big; tall = wide + abs(up - 9.8 * t) * .010; power = 1.0 * (1. - .6 * t / life);
		}
		gone = p.y < ground + .004 || ground > eye.y + 7. || h1(drop * 2.9 + turn) > mix(.35, 1., thick) || (dry(vec3(q.x, ground + .1, q.y), air / 8.) && !(door && h1(drop * 4.3 + turn) < .55 * pow(1. - max(in_, 0.) / mouth.y, 2.))) || length(p - eye) < .6;      // 어귀 안으로는 바람에 날린 방울이 드문드문
	} else if (kind == 3) {
		// 처마 끝에 맺혀 있다 떨어지는 물. 지도에서 찾은 턱마다 제 박자로 떨어지고 바람에 밀린다
		int spot = INSTANCE_ID / 4; vec4 lip = texelFetch(lips, ivec2(spot % max(lip_count, 1), 0), 0);
		float k = h1(float(spot) * 1.9), every = mix(.16, 1.5, k * k), t = mod(now + float(INSTANCE_ID % 4) * every + k * 9., every * 4.) - .25, f = max(t, 0.);
		p = lip.xyz; p.y -= 4.9 * f * f; p.xz += air * .30 * f * f; along = normalize(vec3(air.x * .6 * f, -9.8 * f - .01, air.y * .6 * f));
		wide = .0036; tall = .014 + 9.8 * f * .022; power = 1.7; gone = p.y < lip.w + .03 || t > 1.4;
	} else if (kind == 4) {
		// 우산 천(Brolly.gd 의 canopy 와 같은 모양)에 맞은 방울. 맞은 자리의 천이 보는 쪽으로 튀고, 살로 모여 흐르고, 살 끝 여덟 곳에서 떨어진다
		mat3 pose = mat3(MODEL_MATRIX); vec3 fallen = normalize(vec3(-air.x, 7.6, -air.y)); int job = INSTANCE_ID % 16; float still = step(open_, .85);
		if (job < 11) {
			// 한 번 맞으면 다섯 알과 천 위의 번쩍임 하나. 한 알이라도 같은 자리에서 나온다
			float hit = floor(id / 16.) * 2. + floor(float(job) / 6.), bead = float(job % 6), life = .13 + .15 * h1(hit + 4.), run = now / life + h1(hit * 1.7), turn = floor(run), t = fract(run) * life;
			float way = h1(hit * 3.1 + turn) * 6.2832, s = sqrt(h1(hit * 5.3 + turn * 1.3)) * .99, big = .45 + pow(h1(hit * 2.3 + turn), 3.);
			vec3 n = normalize(pose * cloth_way(way, s)), at_ = (MODEL_MATRIX * vec4(cloth(way, s), 1.)).xyz; float face = dot(n, fallen);
			if (bead < .5) { vec3 r = pose * vec3(-sin(way), 0., cos(way)); p = at_ + n * .004; along = normalize(cross(n, r)); wide = .017 * big * (.4 + fract(run)); tall = .006; power = 3.0 * (1. - smoothstep(.05, .34, fract(run))); }
			else {
				vec3 toss = vec3(h1(id * 1.3 + turn), h1(id * 2.7 + turn), h1(id * 3.9 + turn)) - .5; toss -= n * min(dot(toss, n), 0.);
				vec3 out_ = n * (.60 + 1.35 * h1(id * 4.1 + turn)) * sqrt(big) + toss * 1.5; vec3 v = out_ - vec3(0., 9.8 * t, 0.);
				p = at_ + n * .004 + out_ * t - vec3(0., 4.9 * t * t, 0.); p.xz += air * .9 * t * t; p -= carry * t * .6; along = normalize(v + vec3(0., 1e-4, 0.));
				float rim = 1. - max(dot(n, normalize(eye - at_)), 0.), old = t / life;      // 갓 튄 것만 밝고 곧 어두워진다. 천을 등진 것은 옅게, 우산 둘레에서 하늘을 등진 것은 밝게
				float edge = smoothstep(.40, .85, rim); wide = (.0014 + .0021 * h1(id * 3.3)) * big; tall = wide + length(v) * mix(.003, .008, edge); power = mix(1.5, 2.6, edge) * mix(1., mix(.14, .5, edge), smoothstep(.12, .75, old));
			}
			vec3 own = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz; float far_ = length(own.xz) / .62; bool sunk = far_ < 1. && own.y < .876 - .27 * pow(far_, 1.7);      // 천을 뚫고 떨어지지 않게
			gone = sunk || h1(hit * 7.7 + turn) > clamp(face, .06, 1.) || still > .5 || inside(at_, air / 8.);
		} else if (job < 14) {
			// 작고 어두운 방울로 맺혀 있다가 천의 기울기를 따라 살 곁이나 살 사이 골로 모여 끝까지 흐른다
			float span = 1.1 + 1.6 * b, run = now / span + a, turn = floor(run), u = fract(run); u += .035 * sin(u * 31. + id); u = clamp(u, 0., 1.);
			float way = h1(id * 1.9 + turn) * 6.2832, rib = job == 11 ? floor(way / .7854 + .5) * .7854 : (floor(way / .7854) + .5) * .7854 + (c - .5) * .16, s0 = h1(id * 2.3 + turn) * .7, s = mix(s0, 1., u * u * u), w2 = mix(way, rib, smoothstep(.0, .55, u)), ds = min(s + .03, 1.03);
			vec3 here = cloth(w2, s), next = cloth(mix(way, rib, smoothstep(.0, .55, u + .02)), ds); vec3 n = normalize(pose * cloth_way(w2, s));
			p = (MODEL_MATRIX * vec4(here, 1.)).xyz + n * .005; along = normalize(pose * (here - next)); wide = .0012 + .0014 * e; tall = wide + .030 * u * u * c; power = .34 + .30 * u; gone = still > .5 || h1(id * 5.7 + turn) > (job == 11 ? .26 : .60);
			glow_side = max(dot(n, normalize(eye - p)), 0.); if (glow_side <= .02) gone = true;
		} else {
			// 살 끝: 맺혀 부풀다가 떨어진다. 기운 우산은 낮은 쪽 살이 더 자주 떨어뜨린다
			float rib = float((INSTANCE_ID / 16) % 8), slot = floor(id / 128.) * 2. + float(job - 14); vec3 tip = cloth(rib * .7854, 1.), end_ = (MODEL_MATRIX * vec4(tip, 1.)).xyz;
			float low = clamp((MODEL_MATRIX[3].y + (pose * vec3(0., tip.y, 0.)).y - end_.y) * 2.6 + .5, .12, 1.), every = 1.05, run = (now + h1(rib * 3.3 + slot * 5.1) * every) / every, turn = floor(run), t = fract(run) * every - .35, f = max(t, 0.);
			p = end_ - vec3(0., .012 + 4.9 * f * f, 0.); p.xz += air * .34 * f * f; p -= carry * f * .7; along = normalize(vec3(air.x * .6 * f - carry.x * .7, -9.8 * f - .02, air.y * .6 * f - carry.z * .7) + vec3(0., t < 0. ? -1. : 0., 0.));
			float full_ = clamp(t / .35 + 1., 0., 1.); wide = .0034 * (.4 + .6 * full_); tall = t < 0. ? .006 + .008 * full_ : .010 + 9.8 * f * .020; power = 1.7; gone = h1(turn * 1.7 + rib + slot * 3.) > low || p.y < top(p.xz + vec2(0., .001)) * step(top(p.xz), 1.) + .02 || t > .65 || still > .5;
		}
	} else if (kind == 7) {
		// 빚은 덩어리(동상)의 겉에 부딪혀 부서지는 물. 비가 오는 쪽을 보는 면일수록 자주 맞고, 등진 면은 마른다
		vec3 fallen = normalize(vec3(-air.x, 7.6, -air.y));
		if (INSTANCE_ID % 8 < 7) {
			float hit = floor(id / 8.), bead = id - hit * 8., life = .12 + .16 * h1(hit + 4.), run = now / life + h1(hit * 1.7), turn = floor(run), t = fract(run) * life;
			int k = int(h1(hit * 3.1 + turn * 1.3) * float(hides)) % hides; ivec2 c2 = ivec2(k % 64, k / 64);
			vec3 at_ = texelFetch(hide_at, c2, 0).xyz, n = texelFetch(hide_way, c2, 0).xyz; float face = dot(n, fallen), big = .45 + pow(h1(hit * 2.3 + turn), 3.);
			if (bead < .5) { vec3 r = normalize(cross(n, vec3(.31, .2, .93))); p = at_ + n * .004; along = normalize(cross(n, r)); wide = .007 * big * (.4 + fract(run)); tall = .004; power = 5. * (1. - smoothstep(.05, .34, fract(run))); }
			else {
				vec3 toss = vec3(h1(id * 1.3 + turn), h1(id * 2.7 + turn), h1(id * 3.9 + turn)) - .5; toss -= n * min(dot(toss, n), 0.);
				vec3 out_ = n * (.50 + 1.15 * h1(id * 4.1 + turn)) * sqrt(big) + toss * 1.3 + vec3(0., .35, 0.); vec3 v = out_ - vec3(0., 9.8 * t, 0.);
				p = at_ + n * .004 + out_ * t - vec3(0., 4.9 * t * t, 0.); p.xz += air * .7 * t * t; along = normalize(v + vec3(0., 1e-4, 0.));
				float rim = 1. - abs(dot(n, normalize(eye - at_))); wide = (.0013 + .0015 * h1(id * 3.3)) * big; tall = wide + length(v) * .0028; power = mix(3., 8., smoothstep(.35, .85, rim)) * mix(1., .4, t / life);
			}
			gone = h1(hit * 7.7 + turn) > smoothstep(.05, .9, face) || inside(at_ + n * .05, air / 8.);
		} else {
			// 턱과 코, 소매 끝에 맺혀 부풀다가 떨어지는 물
			int k = int(h1(id * 1.9) * float(edges_)) % edges_; vec3 at_ = texelFetch(edge_at, ivec2(k, 0), 0).xyz;
			float every = .9 + 1.4 * h1(id * 2.7), run = now / every + h1(id * 4.3), t = fract(run) * every - .45, f = max(t, 0.);
			p = at_ - vec3(0., .008 + 4.9 * f * f, 0.); p.xz += air * .2 * f * f; along = vec3(0., -1., 0.); float full_ = clamp(t / .45 + 1., 0., 1.);
			wide = .0030 * (.4 + .6 * full_); tall = t < 0. ? .005 + .006 * full_ : .009 + 9.8 * f * .018; power = 1.8; gone = t > .5;
		}
	} else if (kind == 6) {
		// 위에서는 이어진 한 줄이다가 빨라지며 끊어져 토막과 방울이 된다. 나온 때마다 흔들림이 달라 줄이 휘청이며 내려온다
		int spot = INSTANCE_ID % max(spout_count, 1), n = INSTANCE_ID / max(spout_count, 1); vec4 s = spouts[spot];
		float ground = top(s.xz + vec2(0., .5)); ground = ground > 1. ? 0. : ground; float fall = sqrt(2. * (s.y - ground) / 9.8), strand = 170.;
		if (n % 2 == 0) {
			float t = fract(float(n / 2) / strand + now / fall) * fall, e_ = now - t + float(spot) * 3.7, v = 9.8 * t, u = t / fall;
			float flow = s.w * (.65 + .35 * sin(e_ * 2.1 + sin(e_ * .9) * 2.));
			p = strand_at(t, fall, float(spot), s.xyz); along = normalize(p - strand_at(t + .012, fall, float(spot), s.xyz));      // 이웃한 물과 이은 쪽으로 눕혀 꺾이지 않는다
			p.xz += (vec2(a, b) - .5) * .05 * u * u * u; float gap_ = (v + .3) * fall / strand;
			wide = mix(.0040, .0080, flow) * mix(1.15, .7, u) * mix(.85, 1.15, c); tall = gap_ * mix(2.8, 1.5, smoothstep(.45, 1., u)); power = mix(.50, .85, c);
			gone = h1(floor(e_ * 42.) + float(spot)) > flow + .9 - .7 * smoothstep(.55, 1., u) || p.y < ground + .01;
		} else {
			float life = .20 + .24 * c, run = now / life + b, turn = floor(run), t = fract(run) * life, way = h1(id + turn) * 6.2832, up = (.7 + 1.7 * h1(id * 1.3 + turn)) * sqrt(s.w), out_ = (.15 + .75 * h1(id * 2.3 + turn)) * sqrt(s.w);
			p = vec3(s.x, ground, s.z) + vec3(cos(way) * out_ * t, .01 + up * t - 4.9 * t * t, sin(way) * out_ * t); p.xz += wind.xy * gust(now) * (.11 * fall * fall + .2 * t);
			wide = mix(.0022, .0056, e * e); tall = wide + abs(up - 9.8 * t) * .012; power = 1.9 * (1. - .5 * t / life); gone = p.y < ground + .004;
		}
	} else {
		// 바닥을 쓸고 가는 물보라
		vec2 q = vec2(a * 20., b * 16.) + wind.xy * blown(now) * .55; q = mod(q, vec2(20., 16.)) + vec2(-48., -8.);
		p = vec3(q.x, .10 + .30 * c, q.y);
		wide = 1.8 + 2.2 * c; tall = .35 + .6 * e; power = .26 * veil(q); gone = inside(p, air / 8.) || length(p - eye) < 2.5;
	}
	vec3 to = p - eye; float d = length(to), one = d * px;
	vec3 side = cross(along, to); side /= max(length(side), 1e-5);
	glow = lit(p, eye) * power * gain * exp(-d * .035);
	if (kind == 4) glow *= min(1., pow(3.6 / d, 2.2));      // 먼 우산은 물방울이 한자리에 겹쳐 하얗게 탄다
	if (kind == 2) glow *= min(1., pow(8. / d, 2.));
	if (kind == 7) glow *= min(1., pow(2.4 / d, 2.)) * smoothstep(.36, .85, d);      // 코앞에서는 물방울 하나만 보이게
	float fit = VIEWPORT_SIZE.y / 1080. * spot_ / 3., w = wide;
	cell_ = max(1., floor(fit * (kind == 5 ? 4. : kind == 2 || kind == 4 || kind == 6 || kind == 7 ? (d < 3.5 ? 3. : 2.) : d < 9. ? 3. : 2.) + .5)); float cell = cell_;
	if (kind < 5 || kind == 7) {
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
	else { if (q.x > 1. || q.y > 1. || (kind == 7 && dot(q, q) > 1.15)) discard; k = kind == 1 ? ceil((1. - q.y * q.y) * 3.) / 3. : 1.; }
	ALBEDO = glow * k;
}

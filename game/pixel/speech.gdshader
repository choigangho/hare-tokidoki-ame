shader_type spatial;
// 말풍선 한 장. 몸통과 꼬리를 한 번에 그리되 도트 눈금(dots)에 맞춰 찍는다. 좌표는 몸통 가운데가 0, 위가 +y, 한 칸이 한 점이다.
// 자리와 방향은 Speech.gd 가 정한다. 벽·상·사람에 잘리지 않게 깊이를 보지 않는 대신, 말하는 사람 둘레가 모두 가려지면(벽 너머) 스스로 사라진다.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_always, fog_disabled;
uniform sampler2D ink : filter_nearest, repeat_disable;      // 빨강 = 글자, 초록 = 그 글자가 나타나는 때(0~1 이 span 초)
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 frame = vec4(-50., -30., 50., 30.);      // 그리는 네모(점): 왼쪽, 아래, 오른쪽, 위
uniform vec2 body = vec2(80., 20.);       // 몸통의 반너비와 반높이
uniform vec2 letters = vec2(150., 24.);   // 글자 그림의 크기
uniform vec2 tip = vec2(0., -40.);        // 꼬리 끝(입가)
uniform vec2 root = vec2(0., -10.);       // 꼬리가 몸통에서 나오는 곳
uniform vec2 bend = vec2(0., -25.);       // 꼬리가 휘는 곳
uniform vec2 side = vec2(2., -2.);        // 옆으로 돌 때 보이는 두께(점)
uniform vec2 grow = vec2(1.);             // 몸통이 펼쳐진 정도(가로, 세로)
uniform float reach = 1.;                 // 꼬리가 뻗은 정도
uniform float now = 0.;                   // 말하기 시작한 뒤(초)
uniform float span = 8.;
uniform float fade = 1.;
uniform float clear = 1.;                  // 글자가 읽히는 정도. 0 이면 점으로 흩어져 있다
uniform float bold = 1.6;                 // 테두리의 굵기
uniform float spike = 0.;                 // 외침: 가장자리가 뾰족하게 일어난 높이(점)
uniform float soft = 0.;                  // 망설임: 가장자리가 천천히 일렁인다
uniform float dash = 0.;                  // 숨기는 말: 테두리가 끊어진다
uniform vec3 mouth = vec3(0.);            // 입의 자리(세계)
// 사람마다 다른 것(speech_looks.json): cut 오린 모양, weave 바탕의 무늬
uniform int cut = 1;
uniform int weave = 0;
uniform float curl = 4.;                  // 모서리의 둥글기(점)
uniform vec3 paper : source_color = vec3(.965, .945, .915);
uniform vec3 line : source_color = vec3(.085, .055, .075);
uniform vec3 edge : source_color = vec3(.42, .10, .12);
uniform vec3 text : source_color = vec3(.085, .055, .075);
uniform vec3 warm : source_color = vec3(.62, .06, .05);      // 막 나온 글자의 색
varying float seen;

void vertex() {
	// 말하는 사람의 머리 둘레 스물다섯 자리를 재서 하나라도 보이면 띄운다
	vec4 m = VIEW_MATRIX * vec4(mouth, 1.);
	float hit = 0.;
	for (int i = 0; i < 25; i++) {
		vec4 c = PROJECTION_MATRIX * vec4(m.xyz + vec3(float(i % 5) - 2., float(i / 5) - 2., 0.) * vec3(.10, .09, 0.), 1.);
		vec2 u = c.xy / c.w * .5 + .5;
		if (c.w <= 0. || any(lessThan(u, vec2(0.))) || any(greaterThan(u, vec2(1.)))) { hit += 1.; continue; }
		vec4 p = INV_PROJECTION_MATRIX * vec4(u * 2. - 1., textureLod(deep, u, 0.).r, 1.);
		hit += step(-m.z - .40, -p.z / p.w);
	}
	seen = smoothstep(.5, 3.5, hit);
	// 늘 맨 앞에 그리고 깊이도 앞으로 적는다. 뒤가 흐려져도 말풍선은 흐려지지 않는다
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	POSITION.z = POSITION.w * .5;
}

float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float wave(float x) { return abs(fract(x) - .5) * 2.; }

// 오린 모양
float card(vec2 q, vec2 b) {
	if (cut == 1) { q.x -= q.y * .30; return box(q, b, .5); }                      // 비스듬히 자른 판
	if (cut == 2) return max(box(q, b, 2.), 5.5 - length(vec2(abs(q.x) - b.x - 1., q.y)));      // 차표: 양옆의 반달 홈
	if (cut == 3) {      // 문에 건 천: 위에 막대, 아래는 갈라진 폭
		float d = box(q + vec2(0., sin(q.x * .16) * 1.2 * step(q.y, 0.)), b, .5);
		float part = b.x * 2. / max(floor(b.x / 24.), 2.);
		float x = abs(mod(q.x + b.x + part * .5, part) - part * .5);
		d = max(d, min(1.6 - x, -q.y - b.y + 9. + (-1e3) * step(b.x - 4., abs(q.x))) );
		return min(d, box(q - vec2(0., b.y), vec2(b.x + 6., 1.6), .5));
	}
	if (cut == 4) {      // 공책에서 뜯은 종이: 위에 구멍 자국, 아래는 뜯긴 결
		float d = box(q, b + vec2(0., (hash(vec2(floor(q.x / 3.), 1.)) - .5) * 2.6 * step(q.y, 0.)), .5);
		return max(d, 2.6 - length(vec2(mod(q.x, 10.) - 5., q.y - b.y + .5)));
	}
	if (cut == 5) return max(box(q, b, .5), (abs(q.x) - b.x + abs(q.y) - b.y + 7.) * .707);      // 귀를 친 나무판
	if (cut == 6) return box(q, b, 6.) + 1.1 * sin(q.x * .31 + 2. * sin(q.x * .13)) + .9 * sin(q.y * .5 + q.x * .17);      // 그을린 쇳조각
	if (cut == 7) return box(q, b, 9.) - 1.3 * wave(q.x / 6.);      // 뜨개 가장자리
	if (cut == 8) return max(box(q, b, .5), -q.y - b.y + 3. * wave(q.x / 6.));      // 톱니로 끊은 주문표
	return box(q, b, min(curl, b.y));
}

// 바탕의 무늬. q 는 몸통 가운데에서의 자리, d 는 가장자리까지 거리
vec3 stuff(vec2 q, float d) {
	vec3 c = paper;
	float low = q.y / body.y;
	float check = mod(floor(q.x) + floor(q.y), 2.);
	if (low < -1.02) return c;      // 꼬리는 무늬 없이
	if (weave == 1) {      // 나뭇결과 못
		float y = q.y + 2.2 * sin(q.x * .035 + 1.) + 1. * sin(q.x * .09);
		float g = hash(vec2(floor(y / 2.), 3.));
		c *= .84 + .30 * g + .08 * hash(vec2(floor(q.x / 9.), floor(y)));
		vec2 n = abs(q) - body + vec2(9., 6.);
		if (length(n) < 1.7) c = vec3(.45, .36, .22);
		if (d > -2.) c *= 1.35;
	} else if (weave == 2) {      // 줄 친 공책과 붉은 세로줄
		if (mod(floor(q.y) + 4., 9.) < .5) c = mix(c, vec3(.33, .50, .68), .55);
		if (floor(q.x) == floor(-body.x + 9.)) c = mix(c, vec3(.75, .16, .16), .6);
	} else if (weave == 3) {      // 뜨개 코
		vec2 m = mod(floor(q), vec2(6., 4.));
		float v = abs(m.x - 2.5);
		c *= .90 + .20 * step(abs(mod(m.y - v + 4., 4.) - 1.), .6);
		if (d > -5. && d < -3.) c = mix(c, text, .65 * step(mod(floor(q.x) + floor(q.y), 5.), 2.5));
	} else if (weave == 4) {      // 공사장 표지판: 아랫단의 빗금과 볼트
		if (low < -.70) c = mod(floor(q.x) + floor(q.y), 12.) < 6. ? line : paper;
		else if (low < -.70 + 1. / body.y) c = line;
		vec2 n = abs(q) - body + vec2(6., 5.);
		if (q.y > 0. && length(n) < 1.6) c = line;
		c *= .93 + .12 * hash(floor(q / 2.));
	} else if (weave == 5) {      // 차표의 바탕 무늬
		float g = mod(floor(q.y + 1.8 * sin(q.x * .45)), 4.);
		if (g < .5) c *= vec3(.86, .92, .88);
		if (d > -4. && d < -3.) c = mix(c, edge, .7);
	} else if (weave == 6) {      // 천의 주름과 올
		c *= .92 + .16 * sin(q.x * .16 + .5) + .06 * check;
		if (low < -.78 && low > -.90) c = mix(c, text, .75);
	} else if (weave == 7) {      // 달궈진 쇠: 가장자리로 갈수록 불기운
		c *= .8 + .5 * hash(floor(q / 2.));
		float h = smoothstep(-6., 0., d) * (.55 + .45 * sin(now * 3. + q.x * .11));
		if (h > .25 + .5 * hash(floor(q))) c = mix(vec3(.55, .10, .02), vec3(1., .42, .08), h);
	} else if (weave == 8) {      // 바랜 꽃무늬 벽지
		vec2 g = vec2(q.x + 14. * mod(floor(q.y / 16.), 2.), q.y);
		vec2 m = mod(floor(g), vec2(28., 16.)) - vec2(13., 7.);
		float a = atan(m.y, m.x), r = length(m);
		if (r < 4. + 1.8 * cos(a * 4.) && r > 1.6) c *= vec3(.86, .80, .84);
		if (abs(m.x) < .6 && abs(m.y) > 5.) c *= vec3(.88, .82, .86);
		if (mod(floor(q.x) + 13., 28.) < .5) c *= .93;
		if (d > -4. && d < -3.) c = mix(c, edge, .6);
	} else if (weave == 9) {      // 주문표: 세로 괘선과 붉은 도장
		if (d > -4. && d < -3.) c = mix(c, vec3(.70, .16, .13), .55);
		c *= .95 + .07 * hash(floor(q / vec2(5., 1.)));
	} else if (low < -.80 || low < -.62 && check < .5) c *= vec3(.87, .82, .80);      // 아랫단은 등불이 덜 닿은 듯 가라앉는다
	return c;
}

// 몸통과 꼬리의 바깥선까지 거리(안이 음수)
float shape(vec2 p) {
	vec2 at = mix(root, vec2(0.), grow);      // 뿌리에서부터 펼쳐진다
	vec2 q = p - at, b = max(body * grow, vec2(.01));
	float d = grow.y < .02 ? 1e3 : card(q, b);
	if (d < 12. && spike + soft > .05) {      // 둘레를 따라 도는 자리마다
		float s = abs(q.x) / b.x > abs(q.y) / b.y ? q.y * sign(q.x) + b.x : q.x * sign(q.y);
		float n = floor(s / 13.);
		d -= spike * (.55 + .75 * hash(vec2(n, sign(q.y) + 3.))) * pow(1. - wave(s / 13. + .5), 1.4);
		d -= soft * sin(s * .13 + now * 2.6) * sin(s * .05 - now * 1.7);
	}
	// 꼬리: 뿌리에서 입가로 가늘어지는 굽은 칼날
	const float wide = 6.5;
	float t = 1e3;
	vec2 a = root;
	for (int i = 1; i <= 6; i++) {
		float u = float(i) / 6. * reach;
		vec2 e = mix(mix(root, bend, u), mix(bend, tip, u), u);
		vec2 s = e - a;
		float h = clamp(dot(p - a, s) / max(dot(s, s), .001), 0., 1.);
		float v = (float(i - 1) + h) / 6.;
		float w = wide * (1. - v);
		t = min(t, length(p - a - s * h) - w);
		a = e;
	}
	return min(d, t);
}

vec4 dot_at(vec2 q) {
	vec2 p = floor(q) + .5;
	float d = shape(p);
	vec2 at = mix(root, vec2(0.), grow);
	float w = bold;
	float back = min(shape(p - side), shape(p - side * .5));
	if (d > w) return back < w ? vec4(edge, 1.) : vec4(0.);
	if (d > 0. && mod(p.x + p.y, 9.) > 5.4 * dash) return vec4(line, 1.);
	if (d > 0.) return vec4(0.);
	vec3 c = stuff(p - at, d);
	// 글자. 한 자씩 두 점 떠오르며 붉게 배었다가 먹색으로 가라앉는다
	vec2 g = vec2(p.x - at.x + body.x - 16., body.y - 10. - (p.y - at.y));      // 글자는 왼쪽 위에 붙어 있고 몸통이 그만큼 자란다
	float best = 0., heat = 0.;
	for (int k = 0; k < 3 && d < -3.; k++) {      // k 점 아래에 떠 있는 글자
		ivec2 cell = ivec2(floor(g - vec2(0., float(k))));
		if (cell.x < 0 || cell.y < 0 || cell.x >= int(letters.x) || cell.y >= int(letters.y)) continue;
		vec2 v = texelFetch(ink, cell, 0).rg;
		float age = now - v.g * span;
		int off = age < .04 ? 2 : age < .08 ? 1 : 0;
		if (age >= 0. && off == k && v.r > best) { best = v.r; heat = 1. - smoothstep(.05, .22, age); }
	}
	if (hash(floor(g) + 7.) > .16 + .84 * clear) best = 0.;
	return vec4(mix(c, mix(text, warm, heat), best), 1.);
}

void fragment() {
	vec2 p = mix(frame.xy, frame.zw, vec2(UV.x, 1. - UV.y));
	vec2 dx = dFdx(p), dy = dFdy(p);
	vec4 sum = vec4(0.);
	for (int i = 0; i < 4; i++) {      // 점의 가장자리가 돌 때 떨리지 않게 네 번 나누어 본다
		vec2 o = vec2[](vec2(-.125, -.375), vec2(.375, -.125), vec2(-.375, .125), vec2(.125, .375))[i];
		vec4 c = dot_at(p + dx * o.x + dy * o.y);
		sum += vec4(c.rgb * c.a, c.a);
	}
	if (sum.a < .01) discard;
	ALBEDO = sum.rgb / sum.a;
	ALPHA = sum.a * .25 * fade * seen;
}

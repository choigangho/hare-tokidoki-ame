shader_type canvas_item;
// 시작 화면 「김 서린 창」 유리 — docs/ui/UI_v10.md 3-1b. 브라우저 시안 tools/ui/web/title_fog.html 과 같은 층:
//   ① 바깥(비 오는 마을, 마우스 쪽으로 조금 시차) ② 유리 바깥면 빗방울(속에 마을이 거꾸로) ③ 유리 안쪽 김(mask = 1 이면 김)
// mask 는 TitleFog.gd 의 SubViewport(손바닥·손가락 글씨·물줄기가 지우고, 매 프레임 조금씩 다시 서림).

uniform sampler2D town : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D live : source_color, filter_linear, repeat_disable;       // TitleTown 3D 바깥(있을 때)
uniform sampler2D live_blur : source_color, filter_linear, repeat_disable;  // 그 1/8 흐린 판
uniform float live_k = 0.0;             // 0 = 정지 그림, 1 = 3D 바깥(마을이 서면 TitleFog 가 1초에 걸쳐 올림)
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D drops : filter_linear_mipmap, repeat_disable;   // R,G = 방울 가운데(uv) · B = 방울 자리 · A = 반지름(px/16)
uniform vec2 res = vec2(1920.0, 1080.0);
uniform vec2 par = vec2(0.0);           // 바깥 시차(uv)
uniform vec4 runs[24];                  // 흘러내리는 큰 방울: x,y(uv), r(px), w = 세로 늘임(0 = 꺼짐)
uniform float sharpen = 0.28;           // 닦인 자리 바깥 또렷하게(3D 바깥일 때)
uniform float fog_bright = 1.14;
uniform float fog_white = 0.40;
uniform float rim_k = 0.30;             // 닦인 획 가장자리 물기 테
uniform float shade_k = 0.55;
uniform float streak_k = 1.0;           // 창 밖 빗줄기 세기(움직임 줄이기면 0.4)           // 글씨 쪽(왼쪽 위) 바깥 어둡게 → 닦인 글자가 읽힘

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// 창 밖 빗줄기: 깊이 세 겹(먼 것은 가늘고 촘촘·느림, 가까운 것은 굵고 드묾·빠름), 살짝 비스듬, 바람에 세기 출렁
float streaks(vec2 uv) {
	float a = 0.0;
	float gust = 0.75 + 0.25 * sin(TIME * 0.37) * sin(TIME * 0.11 + 1.7);
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float cols = 220.0 - fi * 70.0;                 // 가로 칸 수
		float len = 0.06 + fi * 0.05;                    // 줄 길이(화면 높이 비)
		float spd = 1.1 + fi * 0.9;                      // 1초에 화면 높이 몇 배
		vec2 p = uv;
		p.x += p.y * (0.06 + fi * 0.015);                // 비스듬
		p.x *= cols;
		float col = floor(p.x);
		float h = hash(vec2(col, fi * 13.0));
		float y = p.y / len + TIME * spd / len + h * 17.0;
		float cell = floor(y);
		float h2 = hash(vec2(col, cell + fi * 7.0));
		float fy = fract(y);
		float fx = fract(p.x) - 0.5 - (h - 0.5) * 0.5;
		float w = 0.08 + fi * 0.05;
		float line = smoothstep(w, 0.0, abs(fx)) * smoothstep(0.0, 0.25, fy) * smoothstep(1.0, 0.55, fy);
		a += line * step(0.55 + fi * 0.08, h2) * (0.35 + fi * 0.3);
	}
	return a * gust;
}

vec3 outside(vec2 uv) {
	vec2 t = (uv - 0.5) * 0.97 + 0.5 + par;
	vec3 c = texture(town, t).rgb;
	if (live_k > 0.0) {
		vec3 l = texture(live, uv).rgb;
		vec3 lb = texture(live_blur, uv).rgb;
		l = clamp(l + (l - lb) * sharpen, 0.0, 1.0);
		c = mix(c, l, live_k);
	}
	return c;
}

vec3 outside_any(vec2 iu) {
	vec3 c = texture(town, iu).rgb;
	if (live_k > 0.0) c = mix(c, texture(live, iu).rgb, live_k);
	return c;
}

vec3 outside_blur(vec2 fu, vec2 uv) {
	vec3 a = vec3(0.0);
	vec3 b = vec3(0.0);
	for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
		vec2 o = vec2(float(i), float(j)) * 0.012;
		a += textureLod(town, fu + o, 4.0).rgb;
		if (live_k > 0.0) b += texture(live_blur, uv + o).rgb;
	}
	return mix(a, b, live_k) / 9.0;
}

// 방울 하나: 속 = 바깥이 거꾸로(렌즈), 아래 어두운 테, 위 왼쪽 밝은 점
vec3 drop_col(vec3 base, vec2 uv, vec2 c, float r_px, float stretch) {
	vec2 lp = (uv - c) * res / r_px;            // -1..1
	if (lp.y < 0.0) lp.y /= stretch * stretch;  // 흐르는 방울은 위로 꼬리(머리는 둥글게)
	lp.x *= 1.0 + (stretch - 1.0) * 0.25;
	float L = length(lp * vec2(1.0, 1.0 / 1.08));
	if (L > 1.0) return base;
	vec2 iu = 0.5 + (c - 0.5) * 0.9 - (uv - c) / 0.22;
	vec3 col = outside_any(clamp(iu, 0.0, 1.0)) * 1.06;
	// 아래쪽 두꺼운 가장자리가 더 어둡고(빛이 꺾여 빠짐), 위쪽 가장자리는 가늘게
	float rimd = smoothstep(0.55, 1.05, L) * (0.55 + 0.45 * smoothstep(-0.6, 0.8, lp.y));
	col = mix(col, vec3(0.06, 0.08, 0.10), 0.55 * rimd);
	float hl = 1.0 - smoothstep(0.10, 0.22, length(lp - vec2(-0.30, -0.40)));
	col = mix(col, vec3(1.0), 0.75 * hl * smoothstep(1.2, 3.0, r_px));
	float under = (1.0 - smoothstep(0.0, 0.35, abs(L - 0.72))) * smoothstep(0.2, 0.9, lp.y) * 0.18;   // 밑에 맺힌 빛(초점된 밝은 반달)
	col += under;
	float edge = 1.0 - smoothstep(0.82, 1.0, L);
	return mix(base, col, edge);
}

void fragment() {
	vec2 uv = UV;
	// ── 바깥 + 왼쪽 위 그늘 ──
	vec3 sharp = outside(uv);
	sharp = mix(sharp, vec3(0.86, 0.89, 0.92), clamp(streaks(uv) * 0.10 * streak_k, 0.0, 0.25));
	vec2 d = vec2(0.62, 0.35) * res;
	float t = clamp(dot(uv * res, d) / dot(d, d), 0.0, 1.0);
	sharp = mix(sharp, vec3(0.07, 0.10, 0.133), shade_k * (1.0 - t));
	// ── 빗방울(유리 바깥면) ──
	vec3 bare = sharp;
	vec4 dr = texture(drops, uv);
	if (dr.b > 0.5) sharp = drop_col(sharp, uv, dr.rg, dr.a * 16.0, 1.0);
	for (int i = 0; i < 24; i++) {
		if (runs[i].w > 0.5) sharp = drop_col(sharp, uv, runs[i].xy, runs[i].z, runs[i].w);
	}
	float dmark = clamp(length(sharp - bare) * 3.0, 0.0, 1.0);   // 방울이 있는 자리
	// ── 김: 흐리고 밝은 막 + 알갱이 + 김 너머로 비치는 방울 그림자 ──
	vec2 fu = (uv - 0.5) * 0.97 + 0.5 + par * 0.6;
	vec3 fog = outside_blur(fu, uv);
	float gray = dot(fog, vec3(0.299, 0.587, 0.114));
	fog = mix(vec3(gray), fog, 0.7) * fog_bright;
	fog = mix(fog, vec3(0.894, 0.918, 0.941), fog_white);
	fog += (hash(floor(uv * res * 0.5)) - 0.5) * 0.035;
	// 바깥 방울은 김 너머로 흐린 얼룩으로 비침(어두운 테 + 옅은 속)
	float soft = textureLod(drops, uv, 1.5).b;
	fog = mix(fog, fog * 0.90, 0.45 * soft);
	fog = mix(fog, mix(fog, sharp, 0.6) + 0.03, 0.40 * dmark);
	// ── 섞기 ──
	vec2 px = 1.2 / res;
	float m = texture(mask, uv).r;
	float mb = (m + texture(mask, uv + vec2(px.x, 0)).r + texture(mask, uv - vec2(px.x, 0)).r
		+ texture(mask, uv + vec2(0, px.y)).r + texture(mask, uv - vec2(0, px.y)).r) / 5.0;
	vec3 col = mix(sharp, fog, mb);
	// 닦인 획 가장자리: 밀려난 물기가 가는 밝은 테로(손바닥처럼 넓고 옅게 닦인 곳은 기울기가 작아 테가 안 생김)
	float gx = texture(mask, uv + vec2(px.x * 1.5, 0)).r - texture(mask, uv - vec2(px.x * 1.5, 0)).r;
	float gy = texture(mask, uv + vec2(0, px.y * 1.5)).r - texture(mask, uv - vec2(0, px.y * 1.5)).r;
	float rim = smoothstep(0.12, 0.55, length(vec2(gx, gy)));
	col = mix(col, vec3(0.98, 0.99, 1.0), rim_k * rim);
	COLOR = vec4(col, 1.0);
}

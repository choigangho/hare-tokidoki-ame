shader_type canvas_item;
// 수동 SLR 파인더(초점 스크린) — 화면 전체 ColorRect 에 씌움. 언리얼 초안 finder_pp.hlsl 을 옮김.
// finder_a: 0~1 섞기(접안부가 눈에 닿는 마지막 18 %), split: 분할 원 어긋남(1080p 픽셀, 0 = 초점 맞음), black: 미러 암전.
// 파인더 안엔 글자·숫자가 없음(노출계도 없는 기계식).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float finder_a = 0.0;
uniform float split = 0.0;
uniform float black = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = texture(screen_tex, uv).rgb;
	if (finder_a <= 0.001) {
		COLOR = vec4(base, 0.0);
	} else {
		vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
		float asp = res.x / res.y;
		vec2 p = (uv - 0.5) * vec2(asp, 1.0);          // 세로 1 = 화면 높이
		// 파인더 창: 3:2, 화면 높이의 86 %, 모서리 살짝 둥글게
		vec2 hw = vec2(0.645, 0.43);
		vec2 q = abs(p) - hw + 0.018;
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.018;
		float inside = 1.0 - smoothstep(-0.004, 0.004, d);
		// 접안 렌즈 왜곡 + 가장자리 색 번짐
		vec2 c = p / hw;
		float k = dot(c, c);
		vec2 uvw = 0.5 + (p * (1.0 + 0.025 * k)) / vec2(asp, 1.0);
		float s1 = split / 1080.0;
		float r = length(p);
		vec3 col;
		if (r < 0.034) {
			// 가운데 분할 원: 위·아래 반이 서로 반대로 어긋남
			float side = p.y < 0.0 ? 1.0 : -1.0;
			col = texture(screen_tex, uvw + vec2(s1 * side, 0.0)).rgb * 0.93;
			col *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.0012, abs(p.y))) * clamp(abs(split) / 3.0, 0.0, 1.0);
		} else if (r < 0.068) {
			// 마이크로프리즘 고리: 초점이 안 맞으면 잘게 부서짐
			vec2 g = fract(p * 240.0) - 0.5;
			col = texture(screen_tex, uvw + g * s1 * 2.2).rgb;
		} else {
			float ca = 0.0012 * k;
			col.r = texture(screen_tex, uvw + c * ca).r;
			col.g = texture(screen_tex, uvw).g;
			col.b = texture(screen_tex, uvw - c * ca).b;
		}
		col *= 1.0 - 0.30 * (1.0 - smoothstep(0.0, 0.0022, abs(r - 0.034))) - 0.22 * (1.0 - smoothstep(0.0, 0.0022, abs(r - 0.068)));
		// 프레넬 동심원(아주 옅게) + 매트 결(고정) + 가운데 밝고 가장자리 어두움 + 따뜻한 기운
		float fres = 0.5 + 0.5 * sin(r * 900.0);
		float n = hash(floor(uv * res * 0.75));
		col *= (0.985 + 0.015 * fres) * (0.955 + 0.07 * n);
		col *= 1.06 - 0.42 * dot(c * vec2(0.9, 1.0), c * vec2(0.9, 1.0)) * 0.5;
		col *= vec3(1.02, 1.0, 0.95);
		// 창 밖 = 접안 테두리(거의 검정)
		vec3 rim = vec3(0.010, 0.010, 0.011) + 0.02 * (1.0 - smoothstep(0.0, 0.03, d));
		vec3 outc = mix(rim, col, inside);
		outc = mix(outc, vec3(0.0), black);
		COLOR = vec4(mix(base, outc, finder_a), 1.0);
	}
}

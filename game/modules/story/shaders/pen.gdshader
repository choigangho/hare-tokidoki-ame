shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;
// 펜 맛(일본 애니 배경 느낌) 화면 후처리. Pen10 이 카메라 앞 2×2 사각형에 씀. T 로 켜고 끔.
// 선 = 깊이 끊김 + 깊이로 다시 만든 면 방향 꺾임. 선 색 = 그 자리 색을 진하게(색 트레스, 검정 아님).
// 굵기는 화면 위 느린 잡음으로 들쭉날쭉, 멀수록 옅게. 그늘은 푸르스름·보랏빛으로 모으고 경계를 조금 또렷하게.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform float line_amt = 1.0;
uniform float shade_amt = 0.55;
uniform float far_fade = 55.0;
uniform vec3 shadow_tint = vec3(0.62, 0.66, 0.92);
uniform vec3 light_tint = vec3(1.04, 1.01, 0.96);

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 vpos(vec2 uv, mat4 inv_proj) {
	float d = texture(depth, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return v.xyz / v.w;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 col = texture(screen, uv).rgb;
	vec3 p0 = vpos(uv, INV_PROJECTION_MATRIX);
	float z0 = -p0.z;
	// 굵기 들쭉날쭉: 화면 위 느린 잡음(펜 누르는 힘) — 0.75~1.6 px
	float w = mix(1.0, 2.3, vnoise(uv * VIEWPORT_SIZE / 38.0));
	vec2 o = px * w;
	vec3 pl = vpos(uv - vec2(o.x, 0), INV_PROJECTION_MATRIX), pr = vpos(uv + vec2(o.x, 0), INV_PROJECTION_MATRIX);
	vec3 pd = vpos(uv - vec2(0, o.y), INV_PROJECTION_MATRIX), pu = vpos(uv + vec2(0, o.y), INV_PROJECTION_MATRIX);
	// 깊이 끊김(상대): 윤곽
	float zl = -pl.z, zr = -pr.z, zd = -pd.z, zu = -pu.z;
	float dz = max(abs(zl + zr - 2.0 * z0), abs(zd + zu - 2.0 * z0)) / max(z0, 0.1);
	float sil = smoothstep(0.004, 0.02, dz);
	// 면 꺾임: 양쪽 면 방향 차
	vec3 n1 = normalize(cross(pr - p0, pu - p0));
	vec3 n2 = normalize(cross(p0 - pl, p0 - pd));
	float crease = smoothstep(0.08, 0.3, 1.0 - abs(dot(n1, n2))) * (1.0 - sil);
	// 색 경계(창틀·간판 같은 그린 선): 밝기 차, 가까운 곳만 약하게
	float lc = dot(texture(screen, uv + vec2(o.x, 0)).rgb - texture(screen, uv - vec2(o.x, 0)).rgb, vec3(0.33))
	         + dot(texture(screen, uv + vec2(0, o.y)).rgb - texture(screen, uv - vec2(0, o.y)).rgb, vec3(0.33));
	float cedge = smoothstep(0.06, 0.16, abs(lc)) * (1.0 - smoothstep(6.0, 18.0, z0));
	float edge = max(max(sil, crease * 0.9), cedge * 0.45);
	// 멀수록 옅게, 하늘(먼 깊이)엔 없음
	float fade = 1.0 - smoothstep(far_fade * 0.35, far_fade, z0);
	if (z0 > 900.0) fade = 0.0;
	edge *= fade * line_amt;
	// 그늘 색: 밝기를 부드러운 두 단으로 모으고, 어두운 쪽은 푸르스름·보랏빛
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	float band = smoothstep(0.16, 0.24, lum) * 0.55 + smoothstep(0.42, 0.52, lum) * 0.45;
	vec3 chroma = col / max(lum, 0.02);
	vec3 shaded = chroma * mix(lum * 0.78, lum * 1.08, band) * mix(shadow_tint, light_tint, band);
	vec3 base = mix(col, shaded, shade_amt * (z0 > 900.0 ? 0.0 : 1.0));
	float bl = dot(base, vec3(0.3, 0.59, 0.11));
	base = mix(vec3(bl), base, 1.2) * 1.1;              // 애니 배경처럼 조금 맑고 밝게
	// 선 색: 바탕 색을 진하게·채도 올림(색 트레스)
	vec3 ink = pow(max(base, vec3(0.0)), vec3(1.6)) * 0.42 + vec3(0.02, 0.02, 0.05);
	ALBEDO = mix(base, ink, clamp(edge, 0.0, 0.92));
}

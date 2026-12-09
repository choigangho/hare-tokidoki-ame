// 수동 SLR 파인더(초점 스크린) 후처리 — 머티리얼 Custom 노드 본문. tools/ue/live/finder_material.py 가 M_PP_Finder 에 넣음.
// 입력: UV(ViewportUV), Split(분할 원 어긋남, 1080p 픽셀), FinderA(0~1 섞기), Seed(시간), Dummy(SceneTexture 노드를 묶어 두려고 — 안 씀)
// 출력: float3(톤 매핑 뒤 색). 2026·2036 같음(같은 카메라).
float2 res = View.ViewSizeAndInvSize.xy;
float2 p = (UV - 0.5) * float2(res.x / res.y, 1.0);        // 세로 1 = 화면 높이
float3 base = SceneTextureLookup(UV, 14, false).rgb;
if (FinderA <= 0.001) return base;

// 파인더 창: 3:2, 화면 높이의 86 %, 모서리 살짝 둥글게(실제 파인더는 약 92 % 시야라 가장자리 조금 잘림)
float2 hw = float2(0.645, 0.43);
float2 q = abs(p) - hw + 0.018;
float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.018;
float inside = 1.0 - smoothstep(-0.004, 0.004, d);

// 접안 렌즈 왜곡(가장자리가 아주 조금 굽음) + 가장자리 색 번짐
float2 c = p / hw; float k = dot(c, c);
float2 uvw = 0.5 + (p * (1.0 + 0.025 * k)) / float2(res.x / res.y, 1.0);
float s1 = Split / 1080.0;
float r = length(p);
float3 col;
if (r < 0.034)
{   // 가운데 분할 원: 위·아래 반이 서로 반대로 어긋남(초점 맞으면 0)
	float side = p.y < 0.0 ? 1.0 : -1.0;
	col = SceneTextureLookup(uvw + float2(s1 * side, 0.0), 14, false).rgb;
	col *= 0.93;                                               // 프리즘이 조금 어두움
	col *= 1.0 - 0.5 * smoothstep(0.0012, 0.0, abs(p.y)) * saturate(abs(Split) / 3.0);   // 어긋나면 가운데 선이 보임
}
else if (r < 0.068)
{   // 마이크로프리즘 고리: 초점이 안 맞으면 잘게 반짝이며 부서짐
	float2 g = frac(p * 240.0) - 0.5;
	col = SceneTextureLookup(uvw + g * s1 * 2.2, 14, false).rgb;
}
else
{   // 매트 스크린: 초점이 안 맞는 곳은 이미 장면 DOF 로 흐림. 여기선 결과 색만
	float ca = 0.0012 * k;
	col.r = SceneTextureLookup(uvw + c * ca, 14, false).r;
	col.g = SceneTextureLookup(uvw, 14, false).g;
	col.b = SceneTextureLookup(uvw - c * ca, 14, false).b;
}
// 고리 경계선
col *= 1.0 - 0.30 * smoothstep(0.0022, 0.0, abs(r - 0.034)) - 0.22 * smoothstep(0.0022, 0.0, abs(r - 0.068));
// 프레넬 렌즈 동심원(아주 옅게) + 매트 결(고정 — 움직이면 노이즈처럼 보임) + 가운데 밝고 가장자리 어두움
float fres = 0.5 + 0.5 * sin(r * 900.0);
float2 cell = floor(UV * res * 0.75);
float n = frac(sin(dot(cell, float2(12.9898, 78.233))) * 43758.5453);
col *= (0.985 + 0.015 * fres) * (0.955 + 0.07 * n);
col *= 1.06 - 0.42 * dot(c * float2(0.9, 1.0), c * float2(0.9, 1.0)) * 0.5;
col *= float3(1.02, 1.0, 0.95);                                // 초점 스크린의 따뜻한 기운
// 창 밖 = 접안 테두리(거의 검정, 가장자리에 고무 테 빛 조금)
float3 rim = float3(0.010, 0.010, 0.011) + 0.02 * smoothstep(0.03, 0.0, d) ;
float3 outc = lerp(rim, col, inside);
return lerp(base, outc, FinderA);

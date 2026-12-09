// v10 표면 재질 하나로 다 함(언리얼 M_Surface + M_Wet 를 합친 것). Mats10.gd 가 칸마다 값을 넣음.
//  ① 크기: 메시 UV(2 m 한 장) × 2 / tile_m → 스캔 한 장 = tile_m m. world_proj = 1 이면 월드 투영(땅).
//  ② 색 맞추기: 스캔 평균색(가장 작은 밉)을 칸 목표색(target)으로 balance 만큼 옮김.
//  ③ 거칠기: 스캔 평균 거칠기를 rough_target 으로.  ④ 큰 얼룩: 월드 macro_m 크기 잡음으로 밝기 ±macro_amt.
//  ⑤ 젖음(porosity > 0 인 칸만): 전역 rain_* 값(Director10 이 매 프레임) + 비 가림 지도(처마 밑 마름) + 웅덩이·파문.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

global uniform float rain_amount;
global uniform float rain_wet;
global uniform float rain_puddle;
global uniform float rain_ripple_fps;
global uniform sampler2D rain_occ;
global uniform vec4 rain_occ_rect;   // x0, z0, 크기(m), 0
global uniform vec2 rain_occ_z;      // 높이 0, 높이 폭(m)
global uniform sampler2D rain_puddle_mask;
global uniform sampler2D rain_ripple;

uniform sampler2D tex_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool has_tex = false;
uniform bool use_vcol = false;   // 마감 조각(tools/finish): 정점 색 rgb×2 = 돌마다 색, a = 접지 어둡게
uniform vec3 target : source_color = vec3(0.35, 0.35, 0.33);
uniform float tile_m = 2.0;
uniform float rot90 = 0.0;
uniform float balance = 0.85;
uniform float rough_target = 0.85;
uniform float normal_str = 1.0;
uniform float world_proj = 0.0;
uniform float macro_m = 9.0;
uniform float macro_amt = 0.08;
uniform float porosity = 0.0;
uniform float emission = 0.0;
uniform float win_glow = 0.0;    // 유리: 창 칸(약 1.6 m)마다 셋에 하나꼴로 안쪽 불빛(흐린 날·저녁에도 사는 집 느낌)

varying vec3 v_wpos;
varying vec3 v_wn;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 i) { return fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 u = UV;
	if (world_proj > 0.5) {
		vec3 a = abs(v_wn);
		vec3 p = v_wpos / 2.0;
		u = (a.y >= max(a.x, a.z)) ? vec2(p.x, -p.z) : ((a.x > a.z) ? vec2(-p.z, p.y) : vec2(p.x, p.y));
	}
	u *= 2.0 / max(tile_m, 0.05);
	if (rot90 > 0.5) u = vec2(u.y, -u.x);

	vec3 c = target;
	float r = rough_target;
	float ao = 1.0;
	vec3 nm = vec3(0.5, 0.5, 1.0);
	if (has_tex) {
		c = texture(tex_b, u).rgb;
		vec3 avg = textureLod(tex_b, vec2(0.5), 12.0).rgb;
		c *= mix(vec3(1.0), target / max(avg, vec3(0.02)), balance);
		vec3 o = texture(tex_orm, u).rgb;
		float ra = textureLod(tex_orm, vec2(0.5), 12.0).g;
		r = clamp(o.g * mix(1.0, rough_target / max(ra, 0.05), balance), 0.0, 1.0);
		ao = o.r;
		nm = texture(tex_n, u).rgb;
	}
	if (use_vcol) {
		c = clamp(c * COLOR.rgb * 2.0, 0.0, 1.0);
		c *= mix(1.0, COLOR.a, 0.65);
		ao *= COLOR.a;
	}
	// 큰 얼룩
	vec2 mp = v_wpos.xz / max(macro_m, 1.0);
	vec2 i = floor(mp); vec2 f = fract(mp); f = f * f * (3.0 - 2.0 * f);
	float n = mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
	c = clamp(c * (1.0 + macro_amt * (n * 2.0 - 1.0)), 0.0, 1.0);

	// 젖음
	if (porosity > 0.001 && (rain_wet > 0.001 || rain_puddle > 0.001)) {
		vec2 ou = (v_wpos.xz - rain_occ_rect.xy) / max(rain_occ_rect.z, 1.0);
		float dry = 0.0;
		if (ou.x > 0.0 && ou.y > 0.0 && ou.x < 1.0 && ou.y < 1.0) {
			float t = textureLod(rain_occ, ou, 0.0).r;
			dry = clamp((rain_occ_z.x + t * rain_occ_z.y - v_wpos.y - 0.4) / 0.3, 0.0, 1.0);
		}
		float up = clamp(v_wn.y * 2.0 - 0.6, 0.0, 1.0);
		float w = rain_wet * up * (1.0 - dry);
		float pm = texture(rain_puddle_mask, v_wpos.xz / 8.0).r;
		float pd = clamp((pm * ao - (1.0 - rain_puddle)) * 6.0, 0.0, 1.0) * clamp(v_wn.y * 4.0 - 3.0, 0.0, 1.0) * step(0.01, rain_puddle) * (1.0 - dry);
		c *= mix(1.0, 0.68, w * porosity);
		c *= mix(1.0, 0.55, pd);
		r = mix(mix(r, 0.22, w), 0.04, pd);
		float rr = rain_amount * (1.0 - dry);
		vec2 ru = fract(v_wpos.xz / 1.2);
		float k = mod(floor(TIME * rain_ripple_fps), 64.0);
		vec3 rip = texture(rain_ripple, (ru + vec2(mod(k, 8.0), floor(k / 8.0))) / 8.0).rgb;
		vec3 rn = mix(vec3(0.5, 0.5, 1.0), rip, rr);
		nm = mix(nm, rn, pd);
	}
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = 0.0;
	AO = ao;
	AO_LIGHT_AFFECT = 0.3;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = normal_str;
	EMISSION = c * emission;
	if (win_glow > 0.0) {
		vec3 wp = v_wpos + v_wn * 0.05;
		vec2 cell = floor(vec2(dot(wp.xz, vec2(0.62, 0.78)), wp.y) / vec2(1.6, 2.6));
		float h = hash(cell + floor(wp.xz / 9.0));
		if (h < 0.36) {
			float k = hash(cell * 1.7 + 3.1);
			vec3 warm = mix(vec3(1.0, 0.70, 0.42), vec3(0.95, 0.92, 0.85), step(0.75, k));   // 백열 주황 / 형광 흰빛
			ALBEDO = mix(ALBEDO, warm * 0.35, 0.6);
			EMISSION += warm * win_glow * (0.55 + 0.45 * k);
		}
	}
}

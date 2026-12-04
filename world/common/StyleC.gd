class_name StyleC
extends RefCounted
## 화풍 C(사실풍) 재질·하늘 — 견본(StyleLab)과 마을(Town9)이 함께 씀. 재질 이름(kind)은 Blender 쪽 vlib.py와 같음.

const CC0 := "res://assets/textures/cc0/"
const GEN := "res://assets/textures/gen/"   # tools/style/make_ground_tex.py 로 만든 바닥 무늬

# 기본 색(A·B 공통 바탕). 꼭짓점 색이 돌·판마다 곱해진다.
const BASE := {
	"polycarb": Color(0.92, 0.94, 0.9),
	"car_paint": Color(1, 1, 1),
	"blackboard": Color(0.11, 0.24, 0.16),
	"safelight": Color(1.0, 0.16, 0.08),
	"lantern_red": Color(0.92, 0.20, 0.12),
	"lantern_gold": Color(0.98, 0.88, 0.62),
	"shop_glow": Color(0.46, 0.36, 0.26),
	"vermilion": Color(0.78, 0.22, 0.12),
	"sign": Color(0.9, 0.9, 0.9), "bag": Color(0.95, 0.95, 0.95), "worn": Color(0.80, 0.78, 0.74),
	"road": Color(0.36, 0.37, 0.40), "paint": Color(0.92, 0.92, 0.88), "dirt": Color(0.62, 0.54, 0.42),
	"grass": Color(0.47, 0.55, 0.30), "hill": Color(0.40, 0.48, 0.30), "stone": Color(0.66, 0.63, 0.57),
	"stone_cut": Color(0.75, 0.73, 0.69), "mortar": Color(0.33, 0.31, 0.28), "concrete": Color(0.68, 0.67, 0.64),
	"concrete_pole": Color(0.74, 0.73, 0.70), "plaster": Color(0.93, 0.91, 0.86), "plaster_grey": Color(0.70, 0.69, 0.65),
	"wood": Color(0.44, 0.32, 0.22), "wood_dark": Color(0.20, 0.15, 0.12), "roof_tile": Color(0.34, 0.36, 0.40),
	"tin": Color(0.58, 0.27, 0.19), "metal_dark": Color(0.17, 0.25, 0.22), "metal_light": Color(0.80, 0.81, 0.80),
	"metal_gutter": Color(0.46, 0.48, 0.46), "glass": Color(0.20, 0.25, 0.29), "interior": Color(0.07, 0.06, 0.05),
	"water": Color(0.24, 0.38, 0.40), "bark": Color(0.30, 0.24, 0.19), "leaf": Color(0.46, 0.56, 0.30),
	"leaf_autumn": Color(0.92, 0.66, 0.36), "leaf_sakura": Color(0.96, 0.78, 0.84), "leaf_maple": Color(0.84, 0.24, 0.16),
	"leaf_pine": Color(0.20, 0.36, 0.22), "leaf_willow": Color(0.52, 0.68, 0.34),
	"fruit": Color(0.95, 0.45, 0.10), "grass_blade": Color(0.47, 0.56, 0.26),
	"leaf_fallen": Color(0.78, 0.60, 0.38), "pebble": Color(0.62, 0.60, 0.56), "pipe": Color(0.12, 0.12, 0.12),
	"porcelain": Color(0.90, 0.90, 0.88), "pot": Color(0.64, 0.37, 0.25), "cloth": Color(0.92, 0.92, 0.90),
	"stripe": Color(0.92, 0.76, 0.16), "lamp": Color(0.95, 0.95, 0.90), "wire": Color(0.07, 0.07, 0.07),
	"card_leaf": Color(0.46, 0.56, 0.30), "card_leaf_autumn": Color(0.92, 0.66, 0.36), "cloud": Color(0.97, 0.97, 0.98),
}
const SKY_C := """
shader_type sky;
uniform vec3 top = vec3(0.20, 0.40, 0.78);
uniform vec3 hor = vec3(0.70, 0.79, 0.88);
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float a = 0.5, s = 0.0; for (int i = 0; i < 6; i++){ s += a*n2(p); p = p*2.03 + 17.1; a *= 0.5; } return s; }
void sky(){
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 c = mix(hor, top, pow(y, 0.55));
	vec3 sd = LIGHT0_DIRECTION;
	float sa = max(dot(d, sd), 0.0);
	c += LIGHT0_COLOR * (pow(sa, 6.0) * 0.20 + pow(sa, 600.0) * 6.0);
	if (d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.08) * 1.6;
		float cov = fbm(uv * 0.9 + vec2(3.0, 1.0));
		float wisp = fbm(uv * vec2(3.0, 0.8) + 9.0);
		float m = smoothstep(0.52, 0.78, cov * 0.8 + wisp * 0.3);
		float th = fbm(uv * 0.9 + vec2(3.05, 1.04));              // 해 쪽으로 조금 옮겨 본 두께 → 구름 아래 그늘
		float shade = clamp(1.0 - (th - cov) * 6.0, 0.6, 1.1);
		vec3 cc = mix(vec3(0.78, 0.80, 0.86), vec3(1.05, 1.0, 0.95), shade - 0.6) + LIGHT0_COLOR * pow(sa, 8.0) * 0.4;
		m *= smoothstep(0.0, 0.12, d.y);                         // 지평선 근처는 옅게
		c = mix(c, cc, m * 0.92);
	}
	if (d.y < 0.0) c = hor * 0.85;
	COLOR = c;
}
"""


# [폴더, 색 곱, 한 장이 덮는 길이(m), 거칠기 곱, 법선 세기]
const PBR := {
	"stone": ["gen:p_granite_tread", Color(0.78, 0.76, 0.72), 1.0, 1.0, 1.0],
	"stone_cut": ["gen:p_granite_tread", Color(0.86, 0.85, 0.82), 1.0, 1.0, 0.8],
	"pebble": ["Rock030", Color(0.9, 0.88, 0.84), 0.5, 1.0, 1.0],
	"mortar": ["gen:p_conc_rough", Color(0.55, 0.53, 0.49), 1.0, 1.0, 1.0],
	"concrete": ["gen:p_conc_rough", Color(1, 1, 0.98), 2.0, 1.0, 1.0],
	"concrete_pole": ["gen:p_conc_rough", Color(1.08, 1.08, 1.06), 1.5, 1.0, 0.6],
	"road": ["gen:p_asphalt_fine", Color(1, 1, 1), 4.0, 1.0, 1.0],
	"dirt": ["gen:p_soil_weedy", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"grass": ["Ground037", Color(1.0, 1.0, 1.0), 2.5, 1.0, 1.0],
	"hill": ["Ground037", Color(0.85, 0.9, 0.8), 12.0, 1.0, 0.5],
	"plaster": ["gen:p_mortar_spray", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"plaster_grey": ["gen:p_mortar_spray", Color(0.78, 0.77, 0.74), 1.0, 1.0, 1.0],
	"wood": ["gen:p_wood_lap", Color(0.66, 0.52, 0.4), 1.82, 1.0, 1.0],
	"wood_dark": ["gen:p_wood_vertical", Color(0.36, 0.28, 0.22), 2.0, 1.0, 1.0],
	"bark": ["Bark001", Color(0.8, 0.75, 0.7), 1.0, 1.0, 1.2],
	"roof_tile": ["gen:p_kawara_ibushi", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"tin": ["gen:p_tin_wave", Color(0.62, 0.64, 0.62), 1.0, 1.0, 1.0],
	"metal_gutter": ["Metal064", Color(0.7, 0.72, 0.7), 1.0, 1.0, 0.3],
	"metal_dark": ["PaintedMetal006", Color(0.55, 0.6, 0.58), 1.0, 1.0, 0.5],
	"cloth": ["Fabric019", Color(1.1, 1.1, 1.1), 0.8, 1.0, 0.5],
	# 집 겉면 변형(빌드 스크립트 VAR 와 같은 이름) — ambientCG CC0, tools/style/fetch_cc0.py
	"plaster_2": ["gen:p_mortar_trowel", Color(1, 1, 1), 2.0, 1.0, 0.3],
	"plaster_3": ["gen:p_plaster_smooth", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"plaster_4": ["gen:p_siding_stone", Color(1, 1, 1), 1.82, 1.0, 1.0],
	"plaster_5": ["gen:p_siding_rib", Color(0.92, 0.92, 0.9), 1.0, 1.0, 1.0],
	"plaster_old": ["gen:p_mortar_old", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"plaster_old2": ["gen:p_plaster_smooth", Color(0.95, 0.94, 0.9), 2.0, 1.0, 1.0],
	"plaster_old3": ["gen:p_mortar_old", Color(0.92, 0.9, 0.86), 2.0, 1.0, 1.0],
	"plaster_old4": ["gen:p_mortar_trowel", Color(0.93, 0.91, 0.87), 2.0, 1.0, 0.3],
	"plaster_grey2": ["gen:p_conc_form", Color(1, 1, 1), 3.6, 1.0, 1.0],
	"plaster_grey3": ["gen:p_siding_stone", Color(0.85, 0.86, 0.86), 1.82, 1.0, 1.0],
	"plaster_grey4": ["gen:p_mortar_old", Color(0.8, 0.8, 0.78), 2.0, 1.0, 1.0],
	"apt_conc": ["gen:p_conc_form", Color(1, 1, 1), 3.6, 1.0, 1.0],
	"apt_conc2": ["gen:p_tile_mosaic", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"brick": ["gen:p_siding_brick", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"brick2": ["gen:p_tile_mosaic", Color(0.9, 0.85, 0.8), 1.0, 1.0, 1.0],
	"shop_tile": ["gen:p_tile_square", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"shop_tile2": ["gen:p_tile_mosaic", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"shop_tile3": ["Tiles020", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"wood_2": ["gen:p_wood_vertical", Color(0.62, 0.5, 0.4), 2.0, 1.0, 1.0],
	"wood_3": ["gen:p_wood_grey", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"wood_4": ["gen:p_wood_lap", Color(0.62, 0.55, 0.46), 1.82, 1.0, 1.0],
	"wood_dark2": ["gen:p_yakisugi", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"wood_dark3": ["gen:p_wood_lap", Color(0.32, 0.25, 0.2), 1.82, 1.0, 1.0],
	"roof_tile2": ["gen:p_kawara_glaze", Color(0.45, 0.3, 0.22), 2.0, 1.0, 1.0],
	"roof_tile3": ["gen:p_roof_slate", Color(0.55, 0.52, 0.5), 2.0, 1.0, 1.0],
	"roof_tile4": ["gen:p_roof_seam", Color(0.4, 0.45, 0.5), 2.0, 1.0, 1.0],
	"tin_2": ["gen:p_tin_wave", Color(0.55, 0.62, 0.7), 1.0, 1.0, 1.0],
	"tin_3": ["gen:p_siding_rib", Color(0.7, 0.7, 0.68), 1.0, 1.0, 1.0],
	"tin_4": ["gen:p_tin_wave", Color(0.72, 0.55, 0.42), 1.0, 1.0, 1.0],
	"tin_5": ["gen:p_roof_seam", Color(0.5, 0.56, 0.5), 2.0, 1.0, 1.0],
	"tin_6": ["gen:p_paint_metal", Color(0.62, 0.66, 0.64), 1.0, 1.0, 1.0],
	# 바닥(길·땅): gen/ 은 코드로 만든 무늬
	"asphalt": ["gen:p_asphalt_fine", Color(1, 1, 1), 4.0, 1.0, 1.0],
	"asphalt_old": ["gen:p_asphalt_patched", Color(1, 1, 1), 4.0, 1.0, 1.0],
	"gravel": ["Gravel023", Color(1.0, 0.98, 0.95), 1.2, 1.0, 1.0],
	"paving": ["PavingStones128", Color(1.0, 0.98, 0.95), 2.0, 1.0, 1.0],
	"dirtpath": ["gen:dirtpath", Color(1.0, 1.0, 1.0), 1.6, 1.0, 1.0],
	"ground": ["Ground037", Color(1.0, 1.0, 1.0), 3.0, 1.0, 0.8],
	"pave_conc": ["PavingStones037", Color(0.94, 0.92, 0.88), 1.85, 0.78, 1.25],
	# D 재질(코드 무늬, tools/style/bake_proc.py)
	"block": ["gen:p_block_cmu", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"kenchi": ["gen:p_stone_kenchi", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"rubble": ["gen:p_stone_rubble", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"ashlar": ["gen:p_stone_ashlar", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"riser": ["gen:p_stone_riser", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"conc_ring": ["gen:p_conc_ring", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"conc_broom": ["gen:p_conc_broom", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"conc_form": ["gen:p_conc_form", Color(1, 1, 1), 3.6, 1.0, 1.0],
	"shutter": ["gen:p_shutter", Color(0.85, 0.85, 0.83), 1.0, 1.0, 1.0],
	"paint_metal": ["gen:p_paint_metal", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"yakisugi": ["gen:p_yakisugi", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"wood_grey": ["gen:p_wood_grey", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"soil": ["gen:p_soil_weedy", Color(1, 1, 1), 2.0, 1.0, 1.0],
	# 일본 집 바깥벽(조사 반영)
	"lithin": ["gen:p_lithin", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"lithin_grey": ["gen:p_lithin", Color(0.82, 0.82, 0.80), 2.0, 1.0, 1.0],
	"fukitsuke": ["gen:p_fukitsuke", Color(1, 1, 1), 1.0, 1.0, 0.5],
	"juraku": ["gen:p_juraku", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"shikkui": ["gen:p_shikkui", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"shitami": ["gen:p_shitami", Color(1, 1, 1), 1.82, 1.0, 1.0],
	"kakunami": ["gen:p_kakunami", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tile_border": ["gen:p_tile_border", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tile_scratch": ["gen:p_tile_scratch", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tile_kahen": ["gen:p_tile_kahen", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tile_shop": ["gen:p_tile_shop", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"kakiotoshi": ["gen:p_kakiotoshi", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"araidashi": ["gen:p_araidashi", Color(1, 1, 1), 0.35, 1.0, 1.0],
	"kushibiki": ["gen:p_kushibiki", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"namako": ["gen:p_namako", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"alc": ["gen:p_alc", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"split_block": ["gen:p_split_block", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"siding_wood": ["gen:p_siding_wood", Color(1, 1, 1), 1.82, 1.0, 1.0],
	"tw_kouguchi_akacha": ["gen:p_tw_kouguchi_akacha", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_kouguchi_kogecha": ["gen:p_tw_kouguchi_kogecha", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_nichou_kogecha": ["gen:p_tw_nichou_kogecha", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_nichou_beige": ["gen:p_tw_nichou_beige", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_nichou_kahen": ["gen:p_tw_nichou_kahen", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_sanchou_grey": ["gen:p_tw_sanchou_grey", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_yonchou_odo": ["gen:p_tw_yonchou_odo", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_border_grey": ["gen:p_tw_border_grey", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_border_brown": ["gen:p_tw_border_brown", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_border_white": ["gen:p_tw_border_white", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_n45_greywhite": ["gen:p_tw_n45_greywhite", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m50_beige": ["gen:p_tw_m50_beige", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m50_kogecha": ["gen:p_tw_m50_kogecha", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m25_kahen": ["gen:p_tw_m25_kahen", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m25_ao": ["gen:p_tw_m25_ao", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m25_moss": ["gen:p_tw_m25_moss", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_scratch_brown": ["gen:p_tw_scratch_brown", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_scratch_yellow": ["gen:p_tw_scratch_yellow", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_tate_akacha": ["gen:p_tw_tate_akacha", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_tate_salmon": ["gen:p_tw_tate_salmon", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_tate_azuki": ["gen:p_tw_tate_azuki", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_shihan_white": ["gen:p_tw_shihan_white", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_shihan_kon": ["gen:p_tw_shihan_kon", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_fukurin_cream": ["gen:p_tw_fukurin_cream", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_yahazu_akacha": ["gen:p_tw_yahazu_akacha", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_ajiro_beige": ["gen:p_tw_ajiro_beige", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_brick_english": ["gen:p_tw_brick_english", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"tw_brick_flemish": ["gen:p_tw_brick_flemish", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"tw_brick_stretcher": ["gen:p_tw_brick_stretcher", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"tw_brick_header": ["gen:p_tw_brick_header", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"tw_nemuri_black": ["gen:p_tw_nemuri_black", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_rustic_split": ["gen:p_tw_rustic_split", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_kouguchi_yellow": ["gen:p_tw_kouguchi_yellow", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_thin_strip_grey": ["gen:p_tw_thin_strip_grey", Color(1, 1, 1), 1.2, 1.0, 1.0],
	# 사이딩·금속·나무판(bake_siding.py): 무늬 하나에 색 곱으로 판마다 한 색
	"sd_tile_white": ["gen:p_sd_tile", Color(0.98, 0.97, 0.95), 1.82, 1.0, 1.0],
	"sd_tile_beige": ["gen:p_sd_tile", Color(0.93, 0.86, 0.74), 1.82, 1.0, 1.0],
	"sd_tile_grey": ["gen:p_sd_tile", Color(0.7, 0.7, 0.69), 1.82, 1.0, 1.0],
	"sd_tile_dbrown": ["gen:p_sd_tile", Color(0.42, 0.34, 0.28), 1.82, 1.0, 1.0],
	"sd_tile_black": ["gen:p_sd_tile", Color(0.24, 0.24, 0.24), 1.82, 1.0, 1.0],
	"sd_hline_white": ["gen:p_sd_hline", Color(0.98, 0.97, 0.95), 1.82, 1.0, 1.0],
	"sd_hline_beige": ["gen:p_sd_hline", Color(0.93, 0.86, 0.74), 1.82, 1.0, 1.0],
	"sd_hline_grey": ["gen:p_sd_hline", Color(0.7, 0.7, 0.69), 1.82, 1.0, 1.0],
	"sd_hline_dbrown": ["gen:p_sd_hline", Color(0.42, 0.34, 0.28), 1.82, 1.0, 1.0],
	"sd_hline_black": ["gen:p_sd_hline", Color(0.24, 0.24, 0.24), 1.82, 1.0, 1.0],
	"sd_vline_white": ["gen:p_sd_vline", Color(0.98, 0.97, 0.95), 1.82, 1.0, 1.0],
	"sd_vline_beige": ["gen:p_sd_vline", Color(0.93, 0.86, 0.74), 1.82, 1.0, 1.0],
	"sd_vline_grey": ["gen:p_sd_vline", Color(0.7, 0.7, 0.69), 1.82, 1.0, 1.0],
	"sd_vline_dbrown": ["gen:p_sd_vline", Color(0.42, 0.34, 0.28), 1.82, 1.0, 1.0],
	"sd_vline_black": ["gen:p_sd_vline", Color(0.24, 0.24, 0.24), 1.82, 1.0, 1.0],
	"sd_plain_white": ["gen:p_sd_plain", Color(0.98, 0.97, 0.95), 1.82, 1.0, 1.0],
	"sd_plain_beige": ["gen:p_sd_plain", Color(0.93, 0.86, 0.74), 1.82, 1.0, 1.0],
	"sd_plain_grey": ["gen:p_sd_plain", Color(0.7, 0.7, 0.69), 1.82, 1.0, 1.0],
	"sd_plain_dbrown": ["gen:p_sd_plain", Color(0.42, 0.34, 0.28), 1.82, 1.0, 1.0],
	"sd_plain_black": ["gen:p_sd_plain", Color(0.24, 0.24, 0.24), 1.82, 1.0, 1.0],
	"sd_stucco_white": ["gen:p_sd_stucco", Color(0.98, 0.97, 0.95), 1.82, 1.0, 1.0],
	"sd_stucco_beige": ["gen:p_sd_stucco", Color(0.93, 0.86, 0.74), 1.82, 1.0, 1.0],
	"sd_stucco_grey": ["gen:p_sd_stucco", Color(0.7, 0.7, 0.69), 1.82, 1.0, 1.0],
	"sd_stucco_dbrown": ["gen:p_sd_stucco", Color(0.42, 0.34, 0.28), 1.82, 1.0, 1.0],
	"sd_stucco_black": ["gen:p_sd_stucco", Color(0.24, 0.24, 0.24), 1.82, 1.0, 1.0],
	"sd_stone_white": ["gen:p_sd_stone", Color(0.98, 0.97, 0.95), 1.82, 1.0, 1.0],
	"sd_stone_beige": ["gen:p_sd_stone", Color(0.93, 0.86, 0.74), 1.82, 1.0, 1.0],
	"sd_stone_grey": ["gen:p_sd_stone", Color(0.7, 0.7, 0.69), 1.82, 1.0, 1.0],
	"sd_stone_dbrown": ["gen:p_sd_stone", Color(0.42, 0.34, 0.28), 1.82, 1.0, 1.0],
	"sd_stone_black": ["gen:p_sd_stone", Color(0.24, 0.24, 0.24), 1.82, 1.0, 1.0],
	"sd_wood_oak": ["gen:p_sd_wood", Color(0.86, 0.7, 0.52), 1.82, 1.0, 1.0],
	"sd_wood_walnut": ["gen:p_sd_wood", Color(0.55, 0.42, 0.32), 1.82, 1.0, 1.0],
	"sd_wood_greywash": ["gen:p_sd_wood", Color(0.75, 0.73, 0.7), 1.82, 1.0, 1.0],
	"sd_wood_white": ["gen:p_sd_wood", Color(0.95, 0.94, 0.91), 1.82, 1.0, 1.0],
	"spandrel_silver": ["gen:p_spandrel", Color(0.85, 0.86, 0.86), 1.0, 1.0, 1.0],
	"spandrel_white": ["gen:p_spandrel", Color(0.95, 0.95, 0.94), 1.0, 1.0, 1.0],
	"spandrel_dark": ["gen:p_spandrel", Color(0.38, 0.39, 0.4), 1.0, 1.0, 1.0],
	"spandrel_black": ["gen:p_spandrel", Color(0.22, 0.22, 0.22), 1.0, 1.0, 1.0],
	"spandrel_brown": ["gen:p_spandrel", Color(0.45, 0.36, 0.3), 1.0, 1.0, 1.0],
	"kakunami_dark": ["gen:p_kakunami", Color(0.42, 0.43, 0.44), 1.0, 1.0, 1.0],
	"kakunami_black": ["gen:p_kakunami", Color(0.25, 0.25, 0.25), 1.0, 1.0, 1.0],
	"kakunami_brown": ["gen:p_kakunami", Color(0.5, 0.4, 0.34), 1.0, 1.0, 1.0],
	"tin_peel_red": ["gen:p_tin_peel", Color(0.7, 0.34, 0.26), 1.0, 1.0, 1.0],
	"tin_peel_blue": ["gen:p_tin_peel", Color(0.42, 0.55, 0.68), 1.0, 1.0, 1.0],
	"tin_peel_green": ["gen:p_tin_peel", Color(0.46, 0.6, 0.46), 1.0, 1.0, 1.0],
	"tin_peel_cream": ["gen:p_tin_peel", Color(0.95, 0.9, 0.78), 1.0, 1.0, 1.0],
	"tin_peel_brown": ["gen:p_tin_peel", Color(0.55, 0.38, 0.3), 1.0, 1.0, 1.0],
	"meita": ["gen:p_meita", Color(1, 1, 1), 1.82, 1.0, 1.0],
	"meita_dark": ["gen:p_meita", Color(0.6, 0.55, 0.5), 1.82, 1.0, 1.0],
	"wood_fade": ["gen:p_wood_fade", Color(1, 1, 1), 1.82, 1.0, 1.0],
	"lap_white": ["gen:p_wood_lap", Color(0.96, 0.95, 0.92), 1.82, 1.0, 1.0],
	"lap_mint": ["gen:p_wood_lap", Color(0.74, 0.86, 0.78), 1.82, 1.0, 1.0],
	"lap_blue": ["gen:p_wood_lap", Color(0.68, 0.76, 0.84), 1.82, 1.0, 1.0],
	"lap_cream": ["gen:p_wood_lap", Color(0.96, 0.9, 0.74), 1.82, 1.0, 1.0],
	"lap_green": ["gen:p_wood_lap", Color(0.4, 0.5, 0.42), 1.82, 1.0, 1.0],
	# 집 한 채씩 손본 재질(bake_hero.py, hero_shops.py)
	"doban": ["gen:p_doban", Color(1.0, 1.0, 1.0), 0.9, 1.0, 1.0],
	"tile100": ["gen:p_tile100", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_kouguchi_beige": ["gen:p_tw_kouguchi_beige", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_kouguchi_ivory": ["gen:p_tw_kouguchi_ivory", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_kouguchi_chairo": ["gen:p_tw_kouguchi_chairo", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_kouguchi_sumi": ["gen:p_tw_kouguchi_sumi", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_kouguchi_ochre": ["gen:p_tw_kouguchi_ochre", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_kouguchi_salmon": ["gen:p_tw_kouguchi_salmon", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_kouguchi_white": ["gen:p_tw_kouguchi_white", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_nichou_white": ["gen:p_tw_nichou_white", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_nichou_ivory": ["gen:p_tw_nichou_ivory", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_nichou_grey": ["gen:p_tw_nichou_grey", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_nichou_akacha": ["gen:p_tw_nichou_akacha", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_nichou_chairo": ["gen:p_tw_nichou_chairo", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_nichou_yellowb": ["gen:p_tw_nichou_yellowb", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_nichou_sumi": ["gen:p_tw_nichou_sumi", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_nichou_salmon": ["gen:p_tw_nichou_salmon", Color(1, 1, 1), 1.4, 1.0, 1.0],
	"tw_border_beige": ["gen:p_tw_border_beige", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_border_kogecha": ["gen:p_tw_border_kogecha", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_border_black": ["gen:p_tw_border_black", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_border_chairo": ["gen:p_tw_border_chairo", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_border_ivory": ["gen:p_tw_border_ivory", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_border_akacha": ["gen:p_tw_border_akacha", Color(1, 1, 1), 1.2, 1.0, 1.0],
	"tw_m50_white": ["gen:p_tw_m50_white", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m50_salmon": ["gen:p_tw_m50_salmon", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m50_grey": ["gen:p_tw_m50_grey", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m50_akacha": ["gen:p_tw_m50_akacha", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m50_ochre": ["gen:p_tw_m50_ochre", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_m50_chairo": ["gen:p_tw_m50_chairo", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_n45_beige": ["gen:p_tw_n45_beige", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_n45_kogecha": ["gen:p_tw_n45_kogecha", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_n45_akacha": ["gen:p_tw_n45_akacha", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_n45_ivory": ["gen:p_tw_n45_ivory", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_n45_chairo": ["gen:p_tw_n45_chairo", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"tw_n45_ao": ["gen:p_tw_n45_ao", Color(1, 1, 1), 1.0, 1.0, 1.0],
	"atlas_signh": ["gen:p_atlas_signh", Color(1, 1, 1), 1.0, 0.55, 0.0],
	"atlas_signv": ["gen:p_atlas_signv", Color(1, 1, 1), 1.0, 0.55, 0.0],
	"atlas_plate": ["gen:p_atlas_plate", Color(1, 1, 1), 1.0, 0.7, 0.0],
	"atlas_poster": ["gen:p_atlas_poster", Color(1, 1, 1), 1.0, 0.8, 0.0],
	"atlas_hero": ["gen:p_atlas_hero", Color(1, 1, 1), 1.0, 0.6, 0.0],
	# 소품·바닥 조각(빌드 스크립트 세부 층). 6번째 칸 true = 구멍 뚫린 재질(_ColorA.png, 잘라내기 투명)
	"manhole": ["MetalPlates006", Color(0.75, 0.75, 0.75), 0.6, 1.0, 1.0],
	"tactile": ["TactilePaving003", Color(1.0, 1.0, 1.0), 1.2, 1.0, 1.0],
	"terrazzo": ["Terrazzo005", Color(0.95, 0.95, 0.93), 1.0, 0.8, 0.5],
	"leaves_ground": ["ScatteredLeaves008", Color(1.0, 1.0, 1.0), 1.5, 1.0, 1.0],
	"leaves_brown": ["ScatteredLeaves001", Color(1.0, 1.0, 1.0), 1.5, 1.0, 1.0],
	"tin_rust": ["gen:p_tin_rust", Color(1, 1, 1), 2.0, 1.0, 1.0],
	"mail_red": ["PaintedMetal004", Color(0.85, 0.85, 0.85), 0.6, 1.0, 0.4],
	"plastic": ["Plastic010", Color(1.05, 1.05, 1.03), 1.0, 1.0, 0.3],
	"cardboard": ["Cardboard002", Color(1.0, 1.0, 1.0), 0.8, 1.0, 0.6],
	"steel_tread": ["DiamondPlate008C", Color(0.8, 0.8, 0.8), 0.6, 1.0, 1.0],
	"shoji": ["Paper001", Color(1.0, 0.98, 0.93), 0.8, 1.0, 0.3],
	"tatami": ["Tatami001", Color(0.95, 0.95, 0.85), 1.0, 1.0, 0.6],
	"floor_wood": ["WoodFloor043", Color(0.85, 0.82, 0.8), 2.0, 1.0, 0.8],
	"net": ["Net004A", Color(1.0, 1.0, 1.0), 0.5, 1.0, 0.0, true],
	# 지하 방수로·고속도로 하부·수종·학교/역 천장용 CC0 PBR 재질
	"culvert_conc": ["Concrete042A", Color(0.56, 0.58, 0.56), 2.4, 0.85, 1.2],
	"pier_conc": ["Concrete036", Color(0.78, 0.78, 0.76), 2.6, 1.0, 1.0],
	"girder_steel": ["MetalPlates013", Color(0.48, 0.53, 0.56), 1.8, 0.85, 0.9],
	"rust_iron": ["Rust004", Color(0.72, 0.52, 0.42), 1.2, 0.95, 1.1],
	"moss_wall": ["Moss002", Color(0.55, 0.65, 0.44), 1.6, 1.0, 1.0],
	"bark_cherry": ["Bark012", Color(0.65, 0.54, 0.48), 1.0, 1.0, 1.1],
	"bark_pine": ["Bark014", Color(0.78, 0.56, 0.42), 1.0, 1.0, 1.2],
	"office_ceiling": ["OfficeCeiling001", Color(0.95, 0.95, 0.93), 1.2, 1.0, 0.6],
}
const FLOOR := ["asphalt", "asphalt_old", "gravel", "paving", "dirtpath", "ground", "pave_conc", "dirt", "grass", "hill"]


# 비바람 자국: 위에서 흘러내린 세로 얼룩 + 밑동 이끼빛. 세로로 늘인 잡음을 곱함(detail, UV2 = 상자 투영).
static func _weather(m: BaseMaterial3D, k: String) -> void:
	var n := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.02
	fn.fractal_octaves = 5
	n.noise = fn
	n.seamless = true
	n.width = 512
	n.height = 512
	var gr := Gradient.new()
	var moss := Color(0.48, 0.53, 0.40) if k in ["stone", "mortar"] else Color(0.58, 0.56, 0.52)
	gr.set_color(0, moss)
	gr.add_point(0.4, Color(0.80, 0.79, 0.76))
	gr.set_color(gr.get_point_count() - 1, Color(1.02, 1.01, 1.0))
	n.color_ramp = gr
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_albedo = n
	var w := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color.WHITE)
	g2.set_color(1, Color.WHITE)
	w.gradient = g2
	m.detail_mask = w
	m.uv2_scale = Vector3(0.22, 0.035, 1.0)   # UV2(상자 투영) 세로로 길게 늘임 → 흘러내린 자국


## 넓은 바닥: 수십 m 단위 얼룩을 곱해 같은 무늬 반복이 안 보이게(detail, UV2 = 상자 투영).
static func _macro(m: BaseMaterial3D) -> void:
	var n := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	n.noise = fn
	n.seamless = true
	n.width = 512
	n.height = 512
	var gr := Gradient.new()
	gr.set_color(0, Color(0.78, 0.76, 0.72))
	gr.set_color(1, Color(1.10, 1.09, 1.06))
	n.color_ramp = gr
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_albedo = n
	var w := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color.WHITE)
	g2.set_color(1, Color.WHITE)
	w.gradient = g2
	m.detail_mask = w
	m.uv2_scale = Vector3(1.0 / 40.0, 1.0 / 40.0, 1.0)


static func _tex(set_name: String, suffix: String) -> Texture2D:
	if set_name.begins_with("gen:"):
		var g := "%s%s_%s.%s" % [GEN, set_name.substr(4), suffix, "jpg" if suffix == "ORM" else "png"]
		return load(g) if ResourceLoader.exists(g) else null
	var p := "%s%s/%s_1K-JPG_%s.jpg" % [CC0, set_name, set_name, suffix]
	return load(p) if ResourceLoader.exists(p) else null


## 사진 재질: 메시 UV(상자 투영, 1 = 1 m)로 한 번만 읽음. 그늘·거칠기·금속은 ORM 한 장(make_orm.py).
static func _make_pbr(k: String) -> Material:
	var p: Array = PBR[k]
	var m := ORMMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _tex(p[0], "Color")
	if p.size() > 5 and p[5]:
		m.albedo_texture = load("%s%s/%s_1K-JPG_ColorA.png" % [CC0, p[0], p[0]])
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
	m.albedo_color = p[1]
	var orm := _tex(p[0], "ORM")
	if orm != null:
		m.orm_texture = orm
		m.ao_enabled = true
	m.roughness = p[3]
	m.metallic = 1.0 if k in ["metal_gutter"] else 0.0
	if p[4] > 0.0:
		var nt := _tex(p[0], "NormalGL")
		if nt != null:
			m.normal_enabled = true
			m.normal_texture = nt
			m.normal_scale = p[4]
	m.uv1_scale = Vector3.ONE / float(p[2])
	if str(p[0]).begins_with("gen:p_"):
		if k in FLOOR: _macro(m)
	elif k in ["stone", "stone_cut", "concrete", "mortar"] or k.begins_with("plaster") or k.begins_with("apt"):
		_weather(m, k)
	elif k in FLOOR:
		_macro(m)
	return m


static func _make(k: String) -> Material:
	if PBR.has(k):
		return _make_pbr(k)
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	var b: Color = BASE.get(k, Color(0.7, 0.7, 0.7))
	m.albedo_color = b
	m.roughness = 0.8
	match k:
		"card_leaf", "card_leaf_autumn":
			m.roughness = 0.65
			if leaf_tex != null:
				m.albedo_texture = leaf_tex
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.5
				m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
			m.backlight_enabled = true
			m.backlight = Color(0.45, 0.4, 0.15)
			m.albedo_color = b * (Color(1.1, 1.05, 1.0) if k == "card_leaf_autumn" else Color(0.95, 0.95, 0.9))
		"leaf", "leaf_autumn", "leaf_sakura", "leaf_maple", "leaf_pine", "leaf_willow", "grass_blade":
			m.albedo_color = b * Color(0.85, 0.85, 0.85)
			m.roughness = 0.7
			m.backlight_enabled = true
			m.backlight = Color(0.35, 0.3, 0.1)
			var n := NoiseTexture2D.new()
			var fn := FastNoiseLite.new()
			fn.noise_type = FastNoiseLite.TYPE_CELLULAR
			fn.frequency = 0.08
			n.noise = fn
			n.seamless = true
			n.as_normal_map = true
			n.bump_strength = 6.0
			m.normal_enabled = true
			m.normal_texture = n
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 2.5
			if k != "grass_blade":
				m.albedo_color = b * (Color(0.95, 0.90, 0.92) if k == "leaf_sakura" else (Color(0.75, 0.78, 0.65) if k == "leaf_willow" else Color(0.45, 0.45, 0.4)))
				m.grow = true
				m.grow_amount = -0.05
				var a := NoiseTexture2D.new()
				var fa := FastNoiseLite.new()
				fa.noise_type = FastNoiseLite.TYPE_CELLULAR
				fa.frequency = 0.08
				fa.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
				a.noise = fa
				a.seamless = true
				var gr := Gradient.new()
				gr.set_color(0, Color(1, 1, 1, 1))
				gr.set_color(1, Color(1, 1, 1, 0))
				a.color_ramp = gr
				m.albedo_texture = a
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.35
		"water":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.10, 0.16, 0.15, 0.8)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.04
			m.metallic_specular = 0.6
			var wn := NoiseTexture2D.new()
			var fw := FastNoiseLite.new()
			fw.frequency = 0.05
			wn.noise = fw
			wn.seamless = true
			wn.as_normal_map = true
			wn.bump_strength = 3.0
			m.normal_enabled = true
			m.normal_texture = wn
			m.normal_scale = 0.4
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.25, 0.25, 0.08)
		"glass_clear":   # 가게 진열창: 안이 비치는 유리
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.55, 0.62, 0.66, 0.22)
			m.roughness = 0.04
			m.metallic_specular = 0.9
			m.vertex_color_use_as_albedo = false
		"polycarb":   # 아케이드 지붕 골판 폴리카보네이트: 젖빛 반투명, 양면
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.9, 0.93, 0.92, 0.74)
			m.roughness = 0.35
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.vertex_color_use_as_albedo = true
		"car_paint":   # 차·버스 칠: 매끈한 광택(꼭짓점 색이 칠 색)
			m.roughness = 0.28
			m.metallic = 0.25
			m.metallic_specular = 0.6
			m.clearcoat_enabled = true
			m.clearcoat = 0.5
			m.clearcoat_roughness = 0.15
		"glass":
			m.albedo_color = Color(0.05, 0.06, 0.07)
			m.roughness = 0.03
			m.metallic_specular = 0.8
		"metal_dark":   # 칠한 쇠: 짙은 녹색 칠, 살짝 바램
			m.albedo_color = Color(0.16, 0.22, 0.20)
			m.metallic = 0.3
			m.roughness = 0.45
		"metal_light":
			m.metallic = 0.85
			m.roughness = 0.38
			m.albedo_color = Color(0.78, 0.80, 0.80)
		"fruit":
			m.roughness = 0.35
		"leaf_fallen":
			m.roughness = 0.9
		"paint":
			m.roughness = 0.6
		"worn":   # 디딤돌 가운데 닳은 자국: 조금 밝고 매끈
			m.albedo_color = Color(0.82, 0.80, 0.76, 0.35)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.55
		"sign":
			m.roughness = 0.5
		"bag":
			m.roughness = 0.4
			m.albedo_color = Color(0.95, 0.95, 0.95, 0.9)
		"lamp":
			m.emission_enabled = true
			m.emission = Color(1, 1, 0.95)
			m.emission_energy_multiplier = 0.3
		"blackboard":
			m.roughness = 0.85
		"safelight":
			m.emission_enabled = true
			m.emission = Color(1.0, 0.14, 0.06)
			m.emission_energy_multiplier = 2.4
		"lantern_red":
			m.roughness = 0.72
			m.emission_enabled = true
			m.emission = Color(1.0, 0.26, 0.12)
			m.emission_energy_multiplier = 0.95
		"lantern_gold":
			m.roughness = 0.72
			m.emission_enabled = true
			m.emission = Color(1.0, 0.84, 0.46)
			m.emission_energy_multiplier = 0.85
		"shop_glow":
			m.roughness = 0.85
			m.emission_enabled = true
			m.emission = Color(0.90, 0.66, 0.36)
			m.emission_energy_multiplier = 0.40
		"vermilion":
			m.roughness = 0.52
	return m


static var leaf_tex: Texture2D
static var _cache := {}


## 같은 kind는 같은 재질 하나를 나눠 씀.
const SAME_AS := {"metal_fine": "metal_light", "metal_fine_dark": "metal_dark"}   # 잔부품(자전거·창살·환기살): 겉은 같고, 그림자·먼 거리는 끔

static func mat(k: String) -> Material:
	k = SAME_AS.get(k, k)
	if _cache.has(k): return _cache[k]
	if "--perf-flat" in OS.get_cmdline_user_args():   # 원인 재기: 텍스처·세면투영 없는 단색
		var f := StandardMaterial3D.new()
		f.albedo_color = BASE.get(k, Color(0.7, 0.7, 0.7))
		f.vertex_color_use_as_albedo = true
		_cache[k] = f
		return f
	if leaf_tex == null and ResourceLoader.exists("res://assets/style/leaf.png"):
		leaf_tex = load("res://assets/style/leaf.png")
	var m := _make(k)
	_cache[k] = m
	return m


static func sky() -> Sky:
	var sk := Sky.new()
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SKY_C
	sm.shader = sh
	sk.sky_material = sm
	return sk


# ------------------------------------------------------------------ 지형: 풀·흙·바위 섞기
## 꼭짓점 색 = 섞는 양(빨강 = 짙은 풀, 초록 = 맨흙, 파랑 = 바위, 나머지 = 바탕 땅). Town9._terrain 이 비탈·길 가·얼룩으로 정함.
## 각 사진의 밝기를 '높이'로 써서 경계가 매끈한 띠가 아니라 돌·풀 포기 모양으로 들쭉날쭉하게 섞임.
const TERRAIN_SH := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D base_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform vec4 size = vec4(3.0, 2.0, 2.0, 3.0);          // 바탕·풀·흙·바위 한 장 길이(m)
uniform vec3 base_t = vec3(0.95, 1.05, 0.78);
uniform vec3 grass_t = vec3(0.85, 0.9, 0.75);
uniform vec3 dirt_t = vec3(1.0, 0.95, 0.9);
uniform vec3 rock_t = vec3(1.0, 1.0, 1.0);
void fragment() {
	vec2 p = UV;
	float m = texture(macro, p / 41.0).r;               // 큰 얼룩(0..1)
	float m2 = texture(macro, p / 13.0 + 0.37).r;
	vec3 cb = texture(base_c, p / size.x).rgb * base_t;
	vec3 cg = texture(grass_c, p / size.y).rgb * grass_t;
	vec3 cd = texture(dirt_c, p / size.z).rgb * dirt_t;
	vec3 cr = texture(rock_c, p / size.w).rgb * rock_t;
	vec3 w3 = clamp(COLOR.rgb + vec3(m - 0.5, m2 - 0.5, 0.0) * vec3(0.7, 0.5, 0.0), 0.0, 1.0);
	float wb = max(1.0 - w3.r - w3.g - w3.b, 0.0);
	vec4 a = vec4(wb, w3) + vec4(dot(cb, vec3(0.6)), dot(cg, vec3(0.6)), dot(cd, vec3(0.6)), dot(cr, vec3(0.6))) * 0.5;
	float mx = max(max(a.x, a.y), max(a.z, a.w));
	vec4 b = max(a - mx + 0.18, 0.0);
	b /= (b.x + b.y + b.z + b.w);
	ALBEDO = (cb * b.x + cg * b.y + cd * b.z + cr * b.w) * mix(0.86, 1.08, m2);
	ROUGHNESS = mix(0.95, 0.8, b.w);
	vec3 nb = texture(base_n, p / size.x).rgb;
	vec3 nr = texture(rock_n, p / size.w).rgb;
	NORMAL_MAP = mix(mix(nb, vec3(0.5, 0.5, 1.0), b.y * 0.6), nr, b.w);
	NORMAL_MAP_DEPTH = 1.0;
}
"""

static func terrain_mat() -> Material:
	if "--perf-flat" in OS.get_cmdline_user_args():
		return mat("ground")
	if _cache.has("@terrain"): return _cache["@terrain"]
	var s := Shader.new()
	s.code = TERRAIN_SH
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("base_c", _tex("Ground037", "Color"))
	m.set_shader_parameter("base_n", _tex("Ground037", "NormalGL"))
	m.set_shader_parameter("grass_c", _tex("Grass004", "Color"))
	m.set_shader_parameter("dirt_c", _tex("Ground023", "Color"))
	m.set_shader_parameter("rock_c", _tex("Rocks011", "Color"))
	m.set_shader_parameter("rock_n", _tex("Rocks011", "NormalGL"))
	var n := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	n.noise = fn
	n.seamless = true
	n.width = 512
	n.height = 512
	n.generate_mipmaps = true
	m.set_shader_parameter("macro", n)
	_cache["@terrain"] = m
	return m

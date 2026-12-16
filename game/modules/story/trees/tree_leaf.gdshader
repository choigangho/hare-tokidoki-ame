shader_type spatial;
// 잎 카드: 알파 자름 + 양면 + 바깥 법선(덩어리 음영) + 뒤비침 + 비에 젖으면 어둡고 반짝.
render_mode cull_disabled, depth_draw_opaque, specular_schlick_ggx;
#include "res://modules/story/trees/tree_wind.gdshaderinc"

uniform sampler2D tex_leaf : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.7;
uniform float cutoff = 0.42;
uniform float back = 0.35;

void vertex() {
	VERTEX = tree_wind(VERTEX, NORMAL, COLOR, MODEL_MATRIX, TIME);
}

void fragment() {
	vec4 tx = texture(tex_leaf, UV);
	float ao = COLOR.r;
	vec3 a = tx.rgb * tint * mix(0.42, 1.0, ao);
	a *= 1.0 - 0.22 * rain_wet;
	ALBEDO = a;
	ALPHA = tx.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	ROUGHNESS = mix(rough, 0.32, rain_wet * 0.7);
	SPECULAR = 0.35;
	BACKLIGHT = tx.rgb * back * (0.6 + 0.4 * ao);
	AO = mix(0.6, 1.0, ao);
	AO_LIGHT_AFFECT = 0.25;
	if (!FRONT_FACING) NORMAL = -NORMAL;   // 바깥 법선을 앞뒤 같게(뒷면에서 뒤집히지 않게)
}

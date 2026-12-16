shader_type spatial;
// 줄기·가지: 껍질 텍스처 + 법선, 아래쪽 그늘, 비에 젖으면 어둡고 덜 거침(빗물 줄).
render_mode cull_back, specular_schlick_ggx;
#include "res://modules/story/trees/tree_wind.gdshaderinc"

uniform sampler2D tex_bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_bark_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);

void vertex() {
	VERTEX = tree_wind(VERTEX, NORMAL, COLOR, MODEL_MATRIX, TIME);
}

void fragment() {
	vec3 a = texture(tex_bark, UV).rgb * tint * mix(0.55, 1.0, COLOR.r);
	float wet = rain_wet * (0.75 + 0.25 * sin(UV.x * 40.0));
	ALBEDO = a * (1.0 - 0.35 * wet);
	NORMAL_MAP = texture(tex_bark_n, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(0.92, 0.45, wet);
	AO = mix(0.7, 1.0, COLOR.r);
}

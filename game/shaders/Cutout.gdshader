shader_type spatial;
// 벽면에 덧붙이는 모서리돌처럼 둘레를 오려 낸 면. 기본 재질의 오려 내기를 쓰면 공통 마감이 건너뛰어
// 볕이 정면으로 들 때 새까매진다. 여기서는 버릴 점만 버리고 빛과 젖음은 공통 마감에 맡긴다.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.);
uniform float dent_depth = 1.;

void fragment() {
	vec4 texel = texture(skin,UV);
	if (texel.a<.5) discard;
	ALBEDO = texel.rgb*tint*COLOR.rgb;
	NORMAL_MAP = texture(dents,UV).rgb;
	NORMAL_MAP_DEPTH = dent_depth;
	ROUGHNESS = .9;
}

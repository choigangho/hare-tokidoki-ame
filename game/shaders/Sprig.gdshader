shader_type spatial;
render_mode cull_disabled;
// 잔가지 그림을 두른 덤불과 넝쿨. 기본 재질은 볕이 정면으로 들면 밝기가 화면 버퍼의 한계를 넘어 새까매진다.
// 그래서 마을 공통의 light() 를 바로 쓴다. 공통 마감은 이 말이 든 셰이더를 건너뛴다.
#include "res://shaders/WetLeaf.gdshaderinc"
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color;
varying float finish_shine;
varying float finish_day;

void fragment() {
	vec4 texel = texture(foliage,UV);
	if (texel.a<.5) discard;
	ALBEDO = texel.rgb*tint;
	ALBEDO = wet_leaf(ALBEDO);
	ROUGHNESS = mix(.85,.45,wx_wet.x);
	SPECULAR = 0.;
	finish_shine = 0.;
	finish_day = 1.;
}
#include "res://shaders/FinishLight.gdshaderinc"

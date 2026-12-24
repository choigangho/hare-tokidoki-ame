shader_type spatial;
render_mode cull_disabled;
// 잔가지 그림을 두른 덤불과 넝쿨. 기본 재질은 볕이 정면으로 들면 밝기가 화면 버퍼의 한계를 넘어 새까매진다.
// 그래서 마을 공통의 light() 를 바로 쓴다. 공통 마감은 이 말이 든 셰이더를 건너뛴다.
global uniform vec4 wx_wet;
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color;
varying float finish_shine;
varying float finish_day;

void fragment() {
	vec4 texel = texture(foliage,UV);
	if (texel.a<.5) discard;
	ALBEDO = texel.rgb*tint;
	// 비에 젖은 잎은 하얗게 뜬 먼지가 씻겨 빛깔이 짙어지고 윤이 난다.
	vec3 rich = mix(vec3(dot(ALBEDO,vec3(.2126,.7152,.0722))),ALBEDO,1.3)*vec3(.80,.90,.76);
	ALBEDO = mix(ALBEDO,max(rich,vec3(0.)),wx_wet.x);
	ROUGHNESS = mix(.85,.45,wx_wet.x);
	SPECULAR = 0.;
	finish_shine = 0.;
	finish_day = 1.;
}
#include "res://shaders/FinishLight.gdshaderinc"

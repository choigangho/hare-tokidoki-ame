shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"
global uniform vec4 wx_wet;
uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_enable;
uniform float canopy_height;
uniform float cutoff;
uniform vec3 transmission : source_color = vec3(.35,.412,.216);

void vertex() {
	float reach = smoothstep(.05,1.,VERTEX.y / canopy_height);
	VERTEX += sway(VERTEX,MODEL_MATRIX,reach * min(.072,canopy_height*.032));
}

void fragment() {
	vec4 texel = texture(foliage,UV);
	if (texel.a<cutoff) discard;
	ALBEDO = texel.rgb;
	// 비에 젖은 잎은 하얗게 뜬 먼지가 씻겨 빛깔이 짙어지고 윤이 난다.
	vec3 rich = mix(vec3(dot(ALBEDO,vec3(.2126,.7152,.0722))),ALBEDO,1.3)*vec3(.80,.90,.76);
	ALBEDO = mix(ALBEDO,max(rich,vec3(0.)),wx_wet.x);
	ROUGHNESS = mix(.93,.42,wx_wet.x);
	// 뒤에서 비친 해는 잎 색을 띠고 나온다. 색을 곱하지 않으면 마주 볼 때 허옇게 뜬다.
	BACKLIGHT = texel.rgb*transmission*2.4;
}

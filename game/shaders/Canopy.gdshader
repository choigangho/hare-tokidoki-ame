shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"
uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_enable;
uniform float canopy_height;
uniform float cutoff;
uniform vec3 transmission : source_color = vec3(.35,.412,.216);

void vertex() {
	float reach = smoothstep(.05,1.,VERTEX.y / canopy_height);
	VERTEX += sway(VERTEX,MODEL_MATRIX,reach * min(.072,canopy_height*.032),TIME);
}

void fragment() {
	vec4 texel = texture(foliage,UV);
	if (texel.a<cutoff) discard;
	ALBEDO = texel.rgb;
	ROUGHNESS = .93;
	// 뒤에서 비친 해는 잎 색을 띠고 나온다. 색을 곱하지 않으면 마주 볼 때 허옇게 뜬다.
	BACKLIGHT = texel.rgb*transmission*2.4;
}

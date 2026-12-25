shader_type spatial;
render_mode cull_disabled;
// 스캔한 잎. 얇은 잎은 뒤에서 든 볕이 조금 비쳐 나온다. 밝기의 끝은 FinishLight 와 같게 둔다.
#include "res://shaders/Breeze.gdshaderinc"
#include "res://shaders/WetLeaf.gdshaderinc"
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.);
uniform float sway_reach = .02;
const float LEAF_PEAK = 1.7;

void vertex() {
	VERTEX += sway(VERTEX,MODEL_MATRIX,smoothstep(.02,.6,abs(VERTEX.y))*sway_reach)+tread(VERTEX,MODEL_MATRIX,abs(VERTEX.y)*length(MODEL_MATRIX[0].xyz),1.);
}

void fragment() {
	vec4 texel = texture(foliage,UV);
	if (texel.a<.42) discard;
	ALBEDO = wet_leaf(texel.rgb*tint);
	ROUGHNESS = mix(.7,.42,wx_wet.x);
	SPECULAR = .2;
	NORMAL_MAP = texture(dents,UV).rgb;
	NORMAL_MAP_DEPTH = .8;
}

void light() {
	float facing = dot(NORMAL,LIGHT);
	float amount = clamp(facing,0.,1.)+.45*clamp(-facing,0.,1.);
	vec3 lit = DIFFUSE_LIGHT+LIGHT_COLOR*ATTENUATION*amount/PI;
	vec3 body = lit*ALBEDO;
	DIFFUSE_LIGHT = lit*min(1.,LEAF_PEAK/max(max(body.r,max(body.g,body.b)),1e-3));
}

shader_type spatial;
render_mode cull_disabled;
// 직접 만든 잔가지와 조릿대(Brush.gd). 색은 점마다 들었고 UV.x 는 잎 너비, UV.y 는 잎 길이 방향이다. 줄기는 UV 가 음수다.
// 얇은 잎은 뒤에서 든 볕이 조금 비쳐 나온다. 밝기의 끝은 FinishLight 와 같게 둔다.
#include "res://shaders/Breeze.gdshaderinc"
#include "res://shaders/WetLeaf.gdshaderinc"
uniform float sway_reach = .03;
const float LEAF_PEAK = 1.7;

void vertex() {
	VERTEX += sway(VERTEX,MODEL_MATRIX,smoothstep(.02,.8,length(VERTEX))*sway_reach)+tread(VERTEX,MODEL_MATRIX,length(VERTEX)*length(MODEL_MATRIX[0].xyz),.8);
}

void fragment() {
	float leaf = step(0.,UV.x);
	float rib = (1.-smoothstep(.02,.09,abs(UV.x-.5)))*leaf;
	ALBEDO = wet_leaf(COLOR.rgb*(1.+.30*rib)*mix(1.,.80+.28*UV.y,leaf));
	ROUGHNESS = mix(mix(.9,.52,leaf),.40,wx_wet.x);
	SPECULAR = mix(.2,.35,leaf);
	if (!FRONT_FACING) ALBEDO = mix(ALBEDO,vec3(dot(ALBEDO,vec3(.333))),.25)*1.12;
}

void light() {
	float facing = dot(NORMAL,LIGHT);
	float amount = clamp(facing,0.,1.)+.40*clamp(-facing,0.,1.);
	vec3 lit = DIFFUSE_LIGHT+LIGHT_COLOR*ATTENUATION*amount/PI;
	vec3 body = lit*ALBEDO;
	DIFFUSE_LIGHT = lit*min(1.,LEAF_PEAK/max(max(body.r,max(body.g,body.b)),1e-3));
}

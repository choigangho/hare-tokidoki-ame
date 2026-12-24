shader_type spatial;
// 비 오는 날 젖은 바닥에 길게 번지는 창 불빛(world/Air.gd). 창을 땅 밑으로 뒤집어 놓은 네모를
// 화면에 보이는 바닥 위에만 더한다. 고인 물에서는 또렷하고 젖기만 한 바닥에서는 옅다.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/Finish.gdshaderinc"
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform float strength = 1.;
varying flat float ground;
varying flat vec3 front;
varying flat vec3 base;

void vertex() {
	ground = UV2.x;
	front = NORMAL;
	base = vec3(CUSTOM0.xyz);
	// 창이 등을 돌린 쪽이나 먼 곳에서는 그리지 않는다.
	vec3 way = CAMERA_POSITION_WORLD-base;
	if (dot(way,front)<.3 || dot(way,way)>2025. || way.y+base.y<ground) VERTEX = vec3(0.,-1e4,0.);
}

void fragment() {
	float d = textureLod(depth_map,SCREEN_UV,0.).r;
	// 하늘에는 바닥이 없다. 그대로 셈하면 끝없이 먼 점이 되어 값이 깨진다.
	if (d<=0.) discard;
	vec4 v = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,d,1.);
	v.xyz /= v.w;
	vec3 p = (INV_VIEW_MATRIX*vec4(v.xyz,1.)).xyz;
	vec3 n = normalize(cross(dFdx(p),dFdy(p)));
	float ahead = dot(p-base,front);
	float on = step(.93,abs(n.y))*(1.-smoothstep(.35,.7,abs(p.y-ground)))*smoothstep(0.,.4,ahead)*(1.-smoothstep(5.,13.,ahead));
	if (!(on>0.)) discard;
	on *= finish_open(p,vec3(0.,1.,0.),0.);
	float shore = finish_shore(wx_wet.x,wx_wet.y);
	float pool = smoothstep(shore,shore+.12,finish_basin(p.xz));
	// 거친 바닥에서는 옆으로 조금 흔들리고 위아래로 길게 늘어진다.
	float sway = (finish_noise(p.xz*9.)-.5)*.22*(1.-pool*.6);
	float x = UV.x+sway;
	float side = smoothstep(0.,.22,x)*smoothstep(1.,.78,x);
	float tail = smoothstep(0.,.16,UV.y)*pow(clamp(1.-UV.y,0.,1.),1.4);
	float graze = 1.-abs(normalize(p-CAMERA_POSITION_WORLD).y);
	ALBEDO = COLOR.rgb*side*tail*on*mix(.30,1.,pool)*(.35+.65*graze*graze)*strength*(1.-smoothstep(32.,45.,length(v.xyz)));
}

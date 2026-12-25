shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// 창 안쪽의 두꺼운 커튼. 모양은 world/Curtains.gd, 천의 무늬는 Drapery.gdshaderinc 에 있다.
global uniform float wx_day;
#include "res://shaders/PaneLife.gdshaderinc"
#include "res://shaders/Drapery.gdshaderinc"
#include "res://shaders/CurtainHang.gdshaderinc"

void vertex() {
	HANG_VERTEX(.085)
}

void fragment() {
	vec2 spot = hang_glass();
	vec2 inset = hang_code.yz*.5-abs(spot);
	if (min(inset.x,inset.y)<0.) discard;
	float seed = hang_seed();
	float dist = length(VERTEX);
	vec3 ray = mat3(INV_VIEW_MATRIX)*VIEW;
	float facing = clamp(dot(ray,hang_out),.12,1.);
	vec3 local = normalize(hang_norm);
	vec3 norm = hang_side*local.x+vec3(0.,local.y,0.)+hang_out*local.z;
	norm *= dot(norm,ray)<0. ? -1. : 1.;
	NORMAL = normalize(mat3(VIEW_MATRIX)*norm);
	float pixel = max(length(dFdx(UV)),length(dFdy(UV)));
	bool strap = UV2.y>.5;
	vec3 dye = drape_print(COLOR.rgb,UV,strap ? 0. : COLOR.a,floor(seed*255.)*.37,pixel);
	float open = UV2.x;
	// 그늘의 푸른 하늘빛에서도 천의 빛깔이 남게 한다.
	dye = max(mix(vec3(dot(dye,vec3(.3,.59,.11))),dye,1.45),vec3(.01));
	// 두 번 접어 박은 아랫단과 머리의 심지
	float down = UV.y;
	float near = 1.-smoothstep(5.,14.,dist);
	float hem = strap ? 1. : smoothstep(1.231,1.237,down);
	float seam = strap ? 0. : 1.-smoothstep(.0012,.0030+pixel,min(abs(down-1.234),abs(down-.075)));
	// 창틀이 천의 가장자리에 드리운 그늘
	float frame = .45+.55*smoothstep(0.,.13,min(inset.x,inset.y));
	ALBEDO = dye*mix(1.,open,.62)*(1.-.30*seam*near)*frame*(strap ? 1.10 : .98);
	AO = open*frame;
	AO_LIGHT_AFFECT = .55;
	// 천에 닿는 볕은 유리에서 재야 벽에 가려지지 않는다.
	LIGHT_VERTEX = VERTEX+VIEW*length(hang_eye-hang_at)*(.02-hang_at.z)/max(hang_eye.z-hang_at.z,.001);
	vec3 glow = hang_lamp(seed,CAMERA_VISIBLE_LAYERS);
	float pass = mix(.40,1.,open)*(strap ? .5 : mix(1.,.62,hem))*(1.-.4*seam);
	EMISSION = hang_sky(ray,facing,dist)*(lamp>0. ? .5 : 1.)+glow*dye*mix(vec3(1.),dye/max(dye.r,max(dye.g,dye.b)),.4)*pass*frame;
	ROUGHNESS = .92;
	SPECULAR = .12;
}

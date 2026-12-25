shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// 창 안쪽의 두꺼운 커튼(world/Curtains.gd)과, 가까운 창에 세우는 방의 모형(world/PaneRooms.gd).
// 천의 무늬는 Drapery.gdshaderinc 에 있고, 방의 색은 구워 둔 그림(tools/windows/solid.py)을 그대로 읽는다.
global uniform float wx_day;
#include "res://shaders/PaneLife.gdshaderinc"
#include "res://shaders/Drapery.gdshaderinc"
#include "res://shaders/CurtainHang.gdshaderinc"

// 방마다 한 겹씩. 방 하나에 재질을 따로 두지 않는다.
uniform sampler2DArray solid_day : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray solid_lamp : source_color, filter_linear_mipmap, repeat_disable;
uniform float room_dim = .26;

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
	if (solid>0.) {
		// 멀어지면 유리에 그린 방(Window)으로 점점이 넘어간다. 두 그림의 밝기는 같다.
		dist = distance(hang_eye,vec3(spot,0.));
		float share = 1.-smoothstep(8.,10.,dist);
		if (share<1. && fract(52.98*fract(dot(floor(FRAGCOORD.xy),vec2(.0671,.00584))))>=share) discard;
		vec3 by_day = pane_day(texture(solid_day,vec3(UV,COLOR.b)).rgb*pane_cast(seed),seed,dist);
		vec3 by_lamp = texture(solid_lamp,vec3(UV,COLOR.b)).rgb*pane_cast(seed);
		float rim = .53+.47*smoothstep(0.,.09,min(inset.x,inset.y));
		vec3 glow = (by_day*room_dim*1.45*wx_day+hang_sky(ray,facing,dist))*rim;
		float pick = fract(seed*97.31);
		if (lamp>0. && hang_code.y>.42 && pick<.36) {
			glow = glow*.35+lamp*by_lamp*mix(pane_bulb(seed),vec3(1.),.35)*rim;
		} else if (stirring>0. && lamp>0. && hang_code.y>.8 && hang_code.z>.7 && pick<.46) {
			vec2 from_set = (spot/hang_code.yz+.5-vec2(fract(seed*59.17)<.5 ? .22 : .78,.12))*hang_code.yz;
			glow = glow*.5+lamp*stirring*pane_screen(PANE_NOW,seed)*(.10+.95*exp(-dot(from_set,from_set)*.9))*rim*(.03+by_day*.8);
		}
		ALBEDO = vec3(0.);
		EMISSION = glow;
		NORMAL = normalize(mat3(VIEW_MATRIX)*hang_out);
		LIGHT_VERTEX = VERTEX+VIEW*length(hang_eye-hang_at)*(.02-hang_at.z)/max(hang_eye.z-hang_at.z,.001);
		ROUGHNESS = .39;
		SPECULAR = .27;
	} else {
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
}

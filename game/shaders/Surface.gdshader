shader_type spatial;
#include "res://shaders/Finish.gdshaderinc"
// 색 하나로 칠하던 부재의 공통 재질. Finish.gd 가 쓰임에 따라 SKIN(그림을 입힌 면), DENTS(그림의 요철), GLASS(창유리), PARTS(색만 있는 부재의 결)를 정의한다.
// 가장 많은 단색 면이 쓰지 않는 그림과 접선을 계산하지 않도록 나눠 둔다.
uniform vec4 tint : source_color = vec4(1.);
uniform float rough = .8;
uniform float metal = 0.;
uniform float shine = .5;
uniform bool vertex_tint = false;
uniform bool vertex_srgb = false;
varying vec3 place;
varying vec3 facing;
#ifdef GLASS
// 저녁에 켜는 방 안의 불. 하늘(world/weather/Sky.gd)이 넣는다.
global uniform float wx_lamp;
varying flat vec3 room;
varying flat vec2 room_size;
varying vec2 pane_at;
#endif
#ifdef SKIN
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// 1 메시 좌표, 2 마을 좌표, 3 물체 좌표
uniform int mapping = 1;
uniform vec3 uv_scale = vec3(1.);
uniform vec3 uv_offset = vec3(0.);
varying vec3 cloth_place;
varying vec3 cloth_facing;
#endif
#ifdef MARKS
// 그림마다 함께 만든 자료. r 틈의 그늘, g 거칠기, b 쇠의 정도
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
#ifdef DENTS
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dent_depth = 1.;
#endif
#ifdef PARTS
// 색만 있는 부재의 재질. 0 칠한 쇠, 1 나무, 2 시멘트, 3 회벽, 4 뒤가 안 비치는 창유리, 5 기와와 타일
uniform sampler2DArray parts : filter_linear_mipmap_anisotropic, repeat_enable;
// 결을 정해 둔 재질은 그 번호. -1 이면 색과 크기로 고르고, -2 는 창틀과 홈통처럼 가는 부재만 모은 메시다. -3 은 천이나 흙이라 결이 없다.
// -4 는 유리와 같은 색을 창틀에도 쓴 구역의 것이라, 넓은 판만 유리로 본다.
uniform float part = -1.;
// 0이면 결을 셈하지 않는다(--no-grain, HareFinish.set_grain).
uniform float parts_on = 1.;
varying flat float part_kind;
varying flat vec3 part_run;
varying flat float part_slip;

// 낮의 밝기. 창유리에 어리는 하늘빛이 해와 함께 저문다.
global uniform float wx_day;

#include "res://shaders/PartLook.gdshaderinc"
#include "res://shaders/GlassGleam.gdshaderinc"

// slim 은 두 번째로 긴 변, thin 은 가장 짧은 변(m)
float part_of(vec3 c,float slim,float thin) {
	float hi = max(c.r,max(c.g,c.b));
	float lo = min(c.r,min(c.g,c.b));
	float vivid = (hi-lo)/max(hi,.001);
	float lum = dot(c,vec3(.2126,.7152,.0722));
	if (metal>.05 || rough<.62 || hi<.03) return 0.;
	// 꼭짓점마다 색을 칠한 푸른 것은 잎이다. 칠한 쇠의 윤기를 주면 하늘이 비쳐 파래진다.
	if (vertex_tint && part>-1.5 && c.g>c.r*1.04 && c.g>c.b*1.25) return -1.;
	bool brown = c.r>=c.g && c.g>=c.b && c.g>c.r*.28 && c.g<c.r*.88;
	if (brown && vivid>(lum>.12 ? .60 : .36) && lum<.32) return 1.;
	// 가는 관과 살, 얇은 판, 허리 높이의 밝은 상자는 벽이 아니라 칠한 물건이다.
	if (vivid>.52 && lum<.45 || slim<.075 || thin<.045) return 0.;
	if (lum>.40) return slim<.9 ? 0. : 3.;
	return 2.;
}
#endif

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
#ifdef GLASS
	room = MODEL_MATRIX[3].xyz;
	room_size = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	pane_at = VERTEX.xy;
#endif
#ifdef SKIN
	cloth_place = mapping==2 ? place : VERTEX;
	cloth_facing = mapping==2 ? facing : NORMAL;
#endif
	if (vertex_srgb) COLOR.rgb = pow(COLOR.rgb,vec3(2.2));
#ifdef PARTS
	{
		// 상자 하나를 늘여 만든 부재는 가장 긴 쪽이 결의 방향이고 두 번째로 긴 변이 굵기다.
		vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
		float big = max(size.x,max(size.y,size.z));
		float thin = min(size.x,min(size.y,size.z));
		float slim = size.x+size.y+size.z-big-thin;
		bool whole = big-thin<.001;
		part_run = whole ? vec3(0.,1.,0.) : normalize(big==size.y ? MODEL_MATRIX[1].xyz : big==size.x ? MODEL_MATRIX[0].xyz : MODEL_MATRIX[2].xyz);
		part_kind = part>=0. ? part : part<-2.5 && part>-3.5 ? -1. : part<-3.5 && (whole || slim>.2) ? 4. : part_of(vertex_tint ? tint.rgb*COLOR.rgb : tint.rgb,part<-1.5 ? 0. : whole ? 1. : slim,whole ? 1. : thin);
		part_slip = whole ? 0. : fract(dot(MODEL_MATRIX[3].xyz,vec3(3.17,7.31,5.83)));
	}
#endif
}

void fragment() {
	vec3 outward = normalize(facing);
#ifdef TURN
	// 양면 재질에는 거꾸로 감긴 면도 있다. 지금 보이는 쪽을 삼각형에서 직접 재서 법선을 맞춘다.
	// 법선과 눈길만 견주면 둥근 물건의 가장자리까지 뒤집힌다.
	vec3 seen_side = cross(dFdx(VERTEX),dFdy(VERTEX));
	if (dot(seen_side,VIEW)<0.) seen_side = -seen_side;
	if (dot(mat3(VIEW_MATRIX)*outward,seen_side)<0.) outward = -outward;
	NORMAL = normalize(mat3(VIEW_MATRIX)*outward);
#endif
	vec3 col = tint.rgb;
	if (vertex_tint) col *= COLOR.rgb;
#ifdef SKIN
	if (mapping==1) {
		col *= texture(skin,UV*uv_scale.xy+uv_offset.xy).rgb;
	} else {
		vec3 w = pow(abs(normalize(cloth_facing)),vec3(4.));
		w /= w.x+w.y+w.z;
		vec3 q = cloth_place*uv_scale+uv_offset;
		col *= texture(skin,q.xy).rgb*w.z+texture(skin,q.xz).rgb*w.y+texture(skin,q.zy).rgb*w.x;
	}
#endif
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = shine;
#ifdef MARKS
	{
		vec3 kept = texture(marks,mapping==1 ? UV*uv_scale.xy+uv_offset.xy : finish_plane(place,normalize(facing))*uv_scale.xy).rgb;
		ROUGHNESS = mix(rough,kept.g,.8);
		METALLIC = max(metal,kept.b*.5);
		SPECULAR = max(shine,.5);
		col *= mix(1.,kept.r,.45);
	}
#endif
#ifdef DENTS
	{
		// 가장 넓게 보이는 방향 하나에서만 요철을 읽는다. 메시 좌표로 입힌 그림은 그 좌표를 따른다.
		vec3 n = outward;
		vec3 side = abs(n.y)>.7 ? vec3(1.,0.,0.) : normalize(vec3(n.z,0.,-n.x));
		vec3 up = vec3(0.,1.,0.);
		vec2 at = finish_plane(place,n)*uv_scale.xy;
		if (mapping==1) {
			side = (INV_VIEW_MATRIX*vec4(TANGENT,0.)).xyz;
			at = UV*uv_scale.xy+uv_offset.xy;
		}
		side = normalize(side-n*dot(side,n));
		up = mapping==1 ? normalize((INV_VIEW_MATRIX*vec4(BINORMAL,0.)).xyz) : cross(n,side);
		vec2 dent = (texture(dents,at).rg*2.-1.)*dent_depth;
		NORMAL = normalize(mat3(VIEW_MATRIX)*normalize(n+side*dent.x+up*dent.y));
	}
#endif
#ifdef PARTS
	vec3 pane_sheen = vec3(0.);
	float part_far = parts_on*(1.-smoothstep(30.,55.,length(VERTEX)));
	if (part_kind>3.5 && part_kind<4.5) {
		// 방 안은 색으로만 남기고 둘레의 집과 하늘을 비춘다. 판유리는 조금씩 휘어 비친 모습이 일렁인다.
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*gleam_wave(place,outward));
		// 일부러 뿌옇게 간 유리는 적어 둔 거칠기를 지킨다.
		ROUGHNESS = mix(rough,rough>.25 && rough<.6 ? rough : .028,parts_on);
		SPECULAR = mix(shine,mix(1.,.7,smoothstep(15.,30.,length(VERTEX))),parts_on);
		METALLIC = 0.;
		// 유리 너머라 커튼도 벽보다 어둡다. 바탕이 밝으면 비친 하늘이 묻힌다.
		col *= mix(1.,.66,parts_on);
		// 반사 상자가 닿지 않는 먼 유리에는 집 창(Window)처럼 하늘빛을 어림해 얹는다. 올려다보는 창일수록 하늘이 많이 비친다.
		float pane_up = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).y;
		float pane_rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		pane_sheen = mix(vec3(.012,.016,.019),vec3(.115,.160,.205),smoothstep(.02,.34,pane_up))*(.6+pane_rim)*wx_day*(1.-.8*gleam_near(length(VERTEX)))*parts_on;
	} else if (part_far>0. && part_kind>=0.) {
		vec3 n = outward;
		// 나무는 긴 쪽을, 나머지는 세로를 따른다. 마구리에서는 옆으로 돌린다.
		vec3 run = part_kind==1. ? part_run : vec3(0.,1.,0.);
		if (abs(dot(run,n))>.8) run = abs(n.y)>.7 ? vec3(0.,0.,1.) : vec3(0.,1.,0.);
		run = normalize(run-n*dot(run,n));
		vec3 side = cross(run,n);
		vec2 at = part_kind==1. ? vec2(dot(place,run),dot(place,side))+part_slip*vec2(1.7,2.3) : vec2(dot(place,side),-dot(place,run));
		vec4 look = part_look(parts,at,part_kind);
		look.xyw *= part_far;
		// 텍스처의 아래쪽이 v 의 양수이므로 요철의 세로를 되돌린다.
		vec3 lean = part_kind==1. ? run*look.x-side*look.y : side*look.x+run*look.y;
		NORMAL = normalize(mat3(VIEW_MATRIX)*normalize(n+lean));
		SPECULAR *= mix(1.,look.z,part_far);
		// 볕과 하늘을 되비추는 정도는 멀리서도 보인다. 칠한 쇠는 은은히 번들거리고 시멘트와 회벽은 빛을 흩는다.
		float base = part_kind==0. ? min(rough,.44) : part_kind==1. ? clamp(rough,.62,.80) : part_kind>4.5 ? min(rough,.46) : max(rough,.84);
		ROUGHNESS = clamp(mix(rough,base,part_far)+look.w,.16,1.);
	}
#endif
#ifdef GLASS
	// 옛 판유리는 조금씩 휘어 비친 하늘이 일렁인다.
	vec2 q = vec2(dot(place.xz,vec2(facing.z,-facing.x)),place.y);
	vec3 side = normalize(vec3(facing.z,0.,-facing.x));
	vec3 bend = side*sin(q.y*2.9+sin(q.x*1.7)*.8)*.006+vec3(0.,1.,0.)*sin(q.x*2.3+q.y*.9)*.005;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(bend,0.)).xyz);
	// 방 안은 어둡지만 새까맣지 않다. 먼지 앉은 유리라 비침도 조금 흐리다.
	ALBEDO = col*(.62+.25*(texture(finish_detail,q*.31).b-.5));
	ROUGHNESS = .13;
	SPECULAR = .62;
	// 다섯에 둘쯤 불이 켜진다. 등은 창 위쪽에 있고 거기서 멀어질수록 어둡다. 창 하나로 만든 유리에만 켠다.
	float luck = fract(sin(dot(floor(room*4.),vec3(12.9898,78.233,37.719)))*43758.5453);
	if (wx_lamp>0. && luck<.42 && room_size.x>.45 && room_size.y>.5) {
		float other = fract(luck*57.31);
		vec2 bulb = (pane_at-vec2(other*.5-.25,.30))*room_size;
		vec3 warm = mix(vec3(1.,.47,.15),vec3(1.,.66,.36),other);
		EMISSION = wx_lamp*warm*(.05+.34*exp(-dot(bulb,bulb)*.9))*smoothstep(-.52,-.40,pane_at.y);
	}
	finish_shine = SPECULAR;
#else
	if (dot(VERTEX,VERTEX)<1200.) {
		// 매끈한 칠과 쇠에는 때가 덜 앉는다.
		float worn = mix(.25,1.,smoothstep(.40,.80,rough));
#ifdef SKIN
		worn *= .4;
#endif
#ifdef PARTS
		// 결이 빛으로 드러나므로 색으로 그린 세로 얼룩은 나무에만 남긴다.
		if (part_kind>3.5 && part_kind<4.5) worn = 0.;
		else if (part_kind!=1.) worn *= mix(1.,.3,parts_on);
#endif
		col *= finish_tone(place,facing,worn);
	}
	ALBEDO = col;
	finish_surface(VERTEX,VIEW,INV_VIEW_MATRIX,VIEW_MATRIX,NORMAL,ALBEDO,ROUGHNESS,SPECULAR,TIME);
	finish_shine = SPECULAR;
#endif
	finish_day = finish_daylight(VERTEX,NORMAL,INV_VIEW_MATRIX);
#ifdef PARTS
	EMISSION = pane_sheen*finish_day;
#endif
	vec4 finish_roofed;
	vec4 finish_street;
	finish_gi = finish_bounced(VERTEX,NORMAL,INV_VIEW_MATRIX,finish_roofed,finish_street);
	AO = min(finish_day*(1.-.85*finish_roofed.a),1.);
	// 마을 길의 튕긴 빛은 하늘빛 자리에 넣어 구석 그늘과 비침이 전처럼 듣게 한다.
	IRRADIANCE = vec4(finish_street.rgb/max(AO,.1),finish_street.a);
	RADIANCE = finish_roofed;
	finish_sun = finish_sunlit(VERTEX,finish_mirrored(VIEWPORT_SIZE,PROJECTION_MATRIX),finish_day,finish_roofed.a);
	ALBEDO *= mix(vec3(1.),finish_bounce,clamp(1.-finish_day,0.,1.)*finish_sky_on);
}
#include "res://shaders/FinishLight.gdshaderinc"

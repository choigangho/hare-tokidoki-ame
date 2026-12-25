shader_type spatial;
#include "res://shaders/Finish.gdshaderinc"
// 색 하나로 칠하던 부재의 공통 재질. Finish.gd 가 쓰임에 따라 SKIN(그림을 입힌 면), DENTS(그림의 요철), GLASS(창유리)를 정의한다.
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
		col *= finish_tone(place,facing,worn);
	}
	ALBEDO = col;
	finish_surface(VERTEX,VIEW,INV_VIEW_MATRIX,VIEW_MATRIX,NORMAL,ALBEDO,ROUGHNESS,SPECULAR,TIME);
	finish_shine = SPECULAR;
#endif
	finish_day = finish_daylight(VERTEX,NORMAL,INV_VIEW_MATRIX);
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

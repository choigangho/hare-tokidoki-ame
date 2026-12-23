shader_type spatial;
#include "res://shaders/Finish.gdshaderinc"
// 색 하나로 칠하던 부재의 공통 재질. 결, 색의 고르지 않음, 창유리를 여기서 맡는다.
uniform vec4 tint : source_color = vec4(1.);
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// 0 그림 없음, 1 메시 좌표, 2 마을 좌표, 3 물체 좌표
uniform int mapping = 0;
uniform float dent_depth = 0.;
uniform float rough = .8;
uniform float metal = 0.;
uniform float shine = .5;
uniform vec3 uv_scale = vec3(1.);
uniform vec3 uv_offset = vec3(0.);
uniform bool vertex_tint = false;
uniform bool vertex_srgb = false;
uniform bool glass = false;
varying vec3 place;
varying vec3 facing;
varying vec3 local_place;
varying vec3 local_facing;

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
	local_place = VERTEX;
	local_facing = NORMAL;
	if (vertex_srgb) COLOR.rgb = pow(COLOR.rgb,vec3(2.2));
}

void fragment() {
	vec3 col = tint.rgb;
	if (vertex_tint) col *= COLOR.rgb;
	if (mapping==1) col *= texture(skin,UV*uv_scale.xy+uv_offset.xy).rgb;
	if (mapping>1) {
		vec3 w = pow(abs(normalize(mapping==2 ? facing : local_facing)),vec3(4.));
		w /= w.x+w.y+w.z;
		vec3 q = (mapping==2 ? place : local_place)*uv_scale+uv_offset;
		col *= texture(skin,q.xy).rgb*w.z+texture(skin,q.xz).rgb*w.y+texture(skin,q.zy).rgb*w.x;
	}
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = shine;
	if (dent_depth>0. && mapping==2) {
		// 마을 좌표로 입힌 그림은 가장 넓게 보이는 방향 하나에서만 요철을 읽는다.
		vec3 n = normalize(facing);
		vec3 side = abs(n.y)>.7 ? vec3(1.,0.,0.) : normalize(vec3(n.z,0.,-n.x));
		side = normalize(side-n*dot(side,n));
		vec2 dent = (texture(dents,finish_plane(place,n)*uv_scale.xy).rg*2.-1.)*dent_depth;
		NORMAL = normalize(mat3(VIEW_MATRIX)*normalize(n+side*dent.x+cross(n,side)*dent.y));
	} else if (dent_depth>0. && mapping<2) {
		NORMAL_MAP = texture(dents,UV*uv_scale.xy+uv_offset.xy).rgb;
		NORMAL_MAP_DEPTH = dent_depth;
	}
	if (glass) {
		// 옛 판유리는 조금씩 휘어 비친 하늘이 일렁인다.
		vec2 q = vec2(dot(place.xz,vec2(facing.z,-facing.x)),place.y);
		vec3 side = normalize(vec3(facing.z,0.,-facing.x));
		vec3 bend = side*sin(q.y*2.9+sin(q.x*1.7)*.8)*.006+vec3(0.,1.,0.)*sin(q.x*2.3+q.y*.9)*.005;
		NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(bend,0.)).xyz);
		// 방 안은 어둡지만 새까맣지 않다. 먼지 앉은 유리라 비침도 조금 흐리다.
		ALBEDO = col*(.62+.25*(texture(finish_detail,q*.31).b-.5));
		ROUGHNESS = .13;
		SPECULAR = .62;
	} else {
		ALBEDO = col*finish_tone(place,facing,mapping==0 ? 1. : .4);
		finish_surface(VERTEX,VIEW,INV_VIEW_MATRIX,VIEW_MATRIX,NORMAL,ALBEDO,ROUGHNESS,SPECULAR);
	}
}

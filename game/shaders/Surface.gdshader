shader_type spatial;
#include "res://shaders/Finish.gdshaderinc"
// 색 하나로 칠하던 부재의 공통 재질. Finish.gd 가 쓰임에 따라 SKIN(그림을 입힌 면), DENTS(그림의 요철), GLASS(창유리)를 정의한다.
// PAINT는 Batch.gd가 여러 부재를 한 메시로 묶은 것이다. 색과 거칠기를 재질 대신 정점에서 읽는다.
// 가장 많은 단색 면이 쓰지 않는 그림과 접선을 계산하지 않도록 나눠 둔다.
uniform vec4 tint : source_color = vec4(1.);
#ifndef PAINT
uniform float rough = .8;
uniform float metal = 0.;
uniform float shine = .5;
#endif
uniform bool vertex_tint = false;
uniform bool vertex_srgb = false;
varying vec3 place;
varying vec3 facing;
#ifdef PAINT
varying flat vec3 coat;
varying flat vec3 gloss;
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
#ifdef SKIN
	cloth_place = mapping==2 ? place : VERTEX;
	cloth_facing = mapping==2 ? facing : NORMAL;
#endif
#ifdef PAINT
	coat = CUSTOM0.rgb;
	gloss = vec3(UV,CUSTOM0.a);
#endif
	if (vertex_srgb) COLOR.rgb = pow(COLOR.rgb,vec3(2.2));
}

void fragment() {
#ifdef PAINT
	vec3 col = coat;
	float rough = gloss.x;
	float shine = gloss.y;
	float metal = gloss.z;
#else
	vec3 col = tint.rgb;
#endif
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
		vec3 n = normalize(facing);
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
	finish_surface(VERTEX,VIEW,INV_VIEW_MATRIX,VIEW_MATRIX,NORMAL,ALBEDO,ROUGHNESS,SPECULAR);
	finish_shine = SPECULAR;
#endif
}
#include "res://shaders/FinishLight.gdshaderinc"

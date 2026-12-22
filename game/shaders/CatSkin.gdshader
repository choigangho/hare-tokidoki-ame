shader_type spatial;
#include "Coat.gdshaderinc"
#include "CatLids.gdshaderinc"
varying vec3 rest;
varying vec3 way;
varying vec4 mask;
void vertex() {
	rest = vec3(UV,UV2.x);
	mask = COLOR;
	way = vec3(-TANGENT.z,TANGENT.y,TANGENT.x);
}
void fragment() {
	vec3 tint = coat(rest,mask,way);
	float strand = noise3(lie(rest,way,1900.));
	tint *= mix(1.,.62+.62*strand,smoothstep(.02,.2,mask.a));
	// 코와 귓속, 발바닥의 맨살
	vec3 flesh = leather*(.86+.2*noise3(rest*900.));
	tint = mix(tint,flesh,smoothstep(.25,.62,mask.b));
	// 눈 둘레: 눈꺼풀 가까이가 짙고 눈 앞머리에서 코 쪽으로 그늘이 흐른다
	vec2 e = eye_plane(rest);
	float near_eye = smoothstep(1.45,1.02,length(e*vec2(.95,1.12)))*step(.205,rest.x);
	tint *= 1.-.20*near_eye;
	float tear = smoothstep(.16,.03,abs(e.y+.10+(-1.-e.x)*.75))*smoothstep(-1.75,-1.05,e.x)*step(e.x,-.95)*step(.205,rest.x);
	tint *= 1.-.40*tear;
	float nose = smoothstep(.0004,-.0004,nose_leather(rest));
	tint = mix(tint,flesh*(.82+.30*smoothstep(.286,.292,rest.y)),nose);
	// 콧구멍과 수염 자리의 점
	float w = abs(rest.z);
	vec2 nostril = (vec2(w,rest.y)-vec2(.0031,.2879))*mat2(vec2(.85,.52),vec2(-.52,.85));
	tint = mix(tint,vec3(.07,.035,.035),smoothstep(1.,.55,length(nostril/vec2(.0014,.0007)))*step(.255,rest.x)*.9);
	for (int k = 0; k<3; k++) {
		float row = .2832-.0027*float(k);
		float col = clamp(round((w-.0074)/.0027-float(k)*.5),0.,3.);
		vec2 dot_at = vec2(.0074+(col+float(k)*.5)*.0027,row+col*.0003);
		tint *= 1.-.45*smoothstep(.00060,.00030,length(vec2(w,rest.y)-dot_at))*step(.240,rest.x);
	}
	// 입술 사이 골
	float lips = smoothstep(.0009,.0003,lip_line(rest));
	tint = mix(tint,vec3(.16,.09,.08),lips*.85);
	ALBEDO = tint;
	ROUGHNESS = mix(.88,.48,smoothstep(.4,.8,mask.b)*step(.262,rest.x));
	SPECULAR = .25;
	float bump = strand*.0006*mask.a;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy,NORMAL);
	vec3 r2 = cross(NORMAL,dx);
	float det = dot(dx,r1);
	vec3 grad = sign(det)*(dFdx(bump)*r1+dFdy(bump)*r2);
	NORMAL = normalize(abs(det)*NORMAL-grad*.6);
}

shader_type spatial;
#include "Coat.gdshaderinc"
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
	// 눈가의 검은 테. 눈을 감으면 가늘게 모인 선이 된다
	vec3 e = vec3(rest.x-.2350,rest.y-.3005,abs(rest.z)-.0225);
	float line = smoothstep(.0013,.0004,abs(e.y+.0032-.30*(-e.x*.4+e.z*.92)-15.*e.z*e.z))*smoothstep(.0148,.0120,length(e.xz));
	vec3 look = normalize(vec3(1.,.02,.40));
	float round_eye = length((e-look*dot(e,look))*vec3(1.,1.08,1.));
	float ring = smoothstep(.0141,.0130,round_eye)*step(length(e),.0300);
	float dark = mix(ring,line,smoothstep(.4,.9,blink));
	tint = mix(tint,vec3(.055,.036,.028),dark*.9);
	// 입술 사이 골
	float w = abs(rest.z);
	float curve = .2746-.0032*sin(PI*clamp(w/.0125,0.,1.15));
	float lips = smoothstep(.0009,.0003,abs(rest.y-curve))*smoothstep(.0142,.0120,w)*step(.2440,rest.x);
	lips = max(lips,smoothstep(.0008,.0003,w)*step(.2746,rest.y)*step(rest.y,.2850)*step(.2560,rest.x)*.8);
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
	// 감은 눈꺼풀은 펴진 면을 따라 빛을 받는다
	vec3 flat_side = normalize(cross(dx,dy));
	flat_side *= dot(flat_side,VIEW)<0. ? -1. : 1.;
	NORMAL = normalize(mix(NORMAL,flat_side,smoothstep(.0185,.0165,round_eye)*step(length(e),.0300)*smoothstep(.2,.7,blink)));
}

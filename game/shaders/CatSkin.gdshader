shader_type spatial;
#include "Coat.gdshaderinc"
varying vec3 rest;
varying vec3 way;
varying vec4 mask;
varying float rim;
void vertex() {
	rest = vec3(UV,UV2.x);
	rim = UV2.y;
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
	vec3 e = vec3(rest.x-.2375,rest.y-.3035,abs(rest.z)-.0195);
	float line = smoothstep(.0013,.0004,abs(e.y+.0032-.30*(-e.x*.4+e.z*.92)-15.*e.z*e.z))*smoothstep(.0115,.0095,length(e.xz));
	float dark = mix(smoothstep(.35,.75,rim),line,smoothstep(.4,.9,blink));
	tint = mix(tint,vec3(.035,.026,.022),dark*.93);
	// 입술 사이 골
	float lips = smoothstep(.0011,.0004,length(vec2(rest.y-.2742+max(0.,.2665-rest.x)*.09,0.)))*step(.2460,rest.x)*step(abs(rest.z),.0185)*step(rest.y,.279);
	tint = mix(tint,tint*.35,lips);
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

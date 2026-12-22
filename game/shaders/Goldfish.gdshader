shader_type spatial;
#include "Goldfish.gdshaderinc"
varying vec3 point;
varying vec3 face;
varying flat float who;
void vertex() {
	point = VERTEX;
	face = NORMAL;
	who = float(INSTANCE_ID);
	VERTEX = swim(VERTEX,who,0.,0.);
}
void fragment() {
	vec3 p = point;
	vec3 tint = koi(p,who);
	tint = mix(tint,vec3(.90,.66,.40),smoothstep(-.004,-.022,p.y)*.42);
	// 기왓장처럼 어긋나게 겹친 비늘. 머리에는 없다
	float scaled = smoothstep(.030,.022,p.x)*smoothstep(-.062,-.050,p.x);
	vec2 q = vec2(p.x/.0046,p.y/.0052);
	q.y += .5*mod(floor(q.x),2.);
	vec2 f = fract(q)-vec2(1.,.5);
	float r = length(f*vec2(.92,1.35));
	float rim = smoothstep(.70,.92,r);
	tint *= 1.-scaled*rim*.42;
	tint += scaled*(1.-rim)*smoothstep(.75,.2,r)*vec3(.10,.065,.022);
	float line = smoothstep(.0008,.0003,abs(p.y-.0045-.05*max(0.,p.x)))*scaled;
	tint *= 1.-.3*line;
	// 눈: 금빛 테와 검은 눈동자
	vec2 e = (p.xy-vec2(.0465,.0040))/.0052;
	float eye = length(e);
	float side = step(.0105,abs(p.z));
	vec3 ball = mix(vec3(.004),mix(vec3(.80,.55,.16),vec3(.32,.17,.05),smoothstep(.70,.98,eye)),smoothstep(.56,.64,eye));
	tint = mix(tint,ball,side*smoothstep(1.04,.96,eye));
	ALBEDO = tint;
	METALLIC = .12*scaled;
	ROUGHNESS = mix(.34,.06,side*step(eye,1.));
	SPECULAR = .6;
	// 수조 등이 비추는 만큼 밝힌다
	EMISSION = tint*(.40+.22*face.y);
}

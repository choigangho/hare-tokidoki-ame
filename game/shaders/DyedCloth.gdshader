shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"

uniform float panel;
uniform bool tea = false;
uniform bool sweets = false;
void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float gust = breeze(p);
	float curl = sin(4.1*wx_run.z + 2.2*panel + 3.7*UV.y + 2.6*UV.x);
	float hem = UV.y*UV.y;
	VERTEX.z += hem*(.035+.15*gust*across_cloth(MODEL_MATRIX)+.025*curl*(.5+gust))+.009*sin(18.*UV.x)*UV.y;
	VERTEX.y += hem*(.008+.014*gust+.009*curl);
	NORMAL = normalize(vec3(-.16*cos(18.*UV.x)*UV.y,.22*UV.y*(gust*across_cloth(MODEL_MATRIX)+.3),1.));
}

void fragment() {
	vec2 at = vec2(UV.x+panel,UV.y);
	float pixel = max(fwidth(at.x),fwidth(at.y));
	float fold = .94+.055*cos(at.x*18.)+.046*sin(at.x*6.+at.y*1.5);
	vec3 dye = mix(vec3(.019,.061,.126),vec3(.043,.185,.205),UV.y*.76);
	float ring = length((at-vec2(2.,.415))*vec2(.98,1.));
	// 네 폭 위로 이어지는 달과 물비늘. 아랫단에는 반원 두 줄을 겹쳐 찍는다.
	float moon = 1.-smoothstep(.316-pixel,.316+pixel,ring);
	float crest = .51+.038*sin(at.x*11.+.3)+.008*sin(at.x*22.);
	moon *= 1.-smoothstep(crest-pixel,crest+pixel,at.y);
	float wave = 0.;
	for(int j=0;j<3;j++){
		vec2 q=vec2(fract(at.x*2.+float(j)*.5)-.5,(at.y-.859-float(j)*.124)*2.);
		float d = length(q);
		float arc = abs(fract(d*8.)-.5);
		wave = max(wave,(1.-smoothstep(.086,.095+16.*pixel,arc))*(1.-smoothstep(.45,.475,d))*step(q.y,0.));
	}
	wave *= (1.-smoothstep(.007,.04,pixel))*.5;
	float edge = smoothstep(.964,.974,UV.y);
	vec3 ink = mix(dye,vec3(.84,.722,.445),moon);
	ink = mix(ink,vec3(.61,.71,.637),max(edge,wave));
	if(tea){
		vec2 leaf = at-vec2(2.,.45);
		vec2 q = vec2(abs(leaf.x)-.19,leaf.y);
		q = vec2(q.x-q.y*.59,q.y);
		float d = length(q*vec2(3.35,10.))+abs(q.x)*.98;
		float shape = (1.-smoothstep(.96-5.*pixel,1.+5.*pixel,d))*smoothstep(.004,.012+pixel,abs(q.y));
		ink = mix(vec3(.046,.133,.073),vec3(.922,.796,.523),max(edge,shape));
	}
	if(sweets){
		// 팥빛 천 가운데에 매화 다섯 잎을 물들인다.
		vec2 q = at-vec2(1.5,.48);
		float flower = 0.;
		for(int i=0;i<5;i++){
			float a = float(i)*1.256637;
			float d = length(q+.137*vec2(sin(a),cos(a)));
			flower = max(flower,1.-smoothstep(.113-pixel,.113+pixel,d));
		}
		flower *= smoothstep(.04-pixel,.04+pixel,length(q));
		ink = mix(vec3(.39,.055,.036),vec3(.95,.79,.51),max(edge,flower));
	}
	ALBEDO = ink*fold;
	ROUGHNESS = .93;
}

shader_type spatial;
// 역 앞 보도. UV 는 연석을 따라간 거리와 연석에서 안쪽으로 잰 거리(m)다. bumps 가 1이면 점자 띠(점), 2면 점자 띠(선)로 그린다.
uniform vec3 tint : source_color;
uniform vec2 slab = vec2(.6,.3);
uniform int bumps = 0;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}

void fragment() {
	vec2 p = UV;
	float px = max(.0004,length(fwidth(p)));
	vec2 cell = bumps>0 ? vec2(.3) : slab;
	vec2 q = p/cell;
	if (bumps==0) {
		q.x += .5*mod(floor(q.y),2.);
	}
	vec2 id = floor(q);
	vec2 edge = (.5-abs(fract(q)-.5))*cell;
	float joint = (1.-smoothstep(.002,.0045+px,min(edge.x,edge.y)))*(1.-smoothstep(.02,.12,px));
	float grit = noise(p*190.)*.6+noise(p*430.)*.4;
	float near = 1.-smoothstep(.002,.012,px);
	float stain = texture(grime,p*.21).r;
	float wide = texture(grime,p*.047+.4).r;
	vec3 tone = tint*(.90+.20*hash(id))*(1.+near*.28*(grit-.5));
	// 발길에 닳은 얼룩과 껌 자국
	tone *= 1.-.34*smoothstep(.46,.22,stain)-.22*smoothstep(.44,.26,wide);
	vec2 spot = fract(p*1.7+hash(floor(p*1.7))*.5)-.5;
	tone *= 1.-.25*step(.86,hash(floor(p*1.7)+3.))*(1.-smoothstep(.02,.035,length(spot)/1.7));
	vec2 slope = vec2(0.);
	if (bumps>0) {
		vec2 u = fract(p/.06)-.5;
		float lump = bumps==1 ? length(u) : max(abs(u.y)*1.15,abs(fract(p.x/.3)-.5)*1.05-.02);
		float top = 1.-smoothstep(.24,.33,lump);
		float ring = smoothstep(.20,.28,lump)*(1.-smoothstep(.30,.40,lump));
		float fade = 1.-smoothstep(.008,.03,px);
		// 튀어나온 자리부터 칠이 닳는다.
		float worn = smoothstep(.40,.62,noise(p*5.)*.6+noise(p*23.)*.4);
		tone = mix(tone,vec3(.21,.19,.16)*(.7+.5*grit),worn*(.25+.5*top)*.7);
		tone *= 1.-.35*ring*fade;
		slope = (bumps==1 ? u : vec2(0.,u.y))*ring*fade*2.2;
	}
	tone = mix(tone,tone*.36,joint);
	ALBEDO = tone;
	NORMAL = normalize(NORMAL+slope.x*TANGENT+slope.y*BINORMAL);
	ROUGHNESS = .88;
	SPECULAR = .35;
}

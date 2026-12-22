// 고양이 털빛. 자세가 바뀌어도 무늬가 몸에 붙어 있도록 서 있을 때의 자리(rest)로 계산한다.
uniform vec3 ground : source_color = vec3(.50,.405,.300);
uniform vec3 mark : source_color = vec3(.150,.112,.080);
uniform vec3 pale : source_color = vec3(.84,.79,.71);
uniform vec3 patch_a : source_color = vec3(.80,.42,.16);
uniform vec3 patch_b : source_color = vec3(.055,.05,.05);
uniform vec3 leather : source_color = vec3(.66,.45,.41);
uniform float striped = 1.;
uniform float whites = 1.;
uniform float patched = 0.;
uniform float seed = 0.;
uniform float share = .5;       // 삼색에서 짙은 얼룩이 차지하는 만큼

float hash3(vec3 p) {
	p = fract(p*vec3(.1031,.1030,.0973));
	p += dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}

// 털 한 올의 자리. 몸통은 앞뒤로, 다리는 위아래로 길게 누운 결
vec3 lie(vec3 rest,vec3 way,float fine) {
	vec3 s = abs(way.x)>abs(way.y)*1.15 ? vec3(.30,1.,1.) : vec3(1.,.30,1.);
	return rest*s*fine;
}

vec3 coat(vec3 rest,vec4 mask,vec3 way) {
	float frizz = noise3(lie(rest,way,2300.));
	vec3 q = rest+(frizz-.5)*.0035;
	float tick = noise3(lie(rest,way,900.));
	vec3 tint = mix(ground,ground*1.32,smoothstep(.55,.95,tick)*.55);
	tint = mix(tint,mark,smoothstep(.30,.72,mask.r+(frizz-.5)*.40)*striped*.92);
	tint = mix(tint,mark,(1.-smoothstep(.05,.35,tick))*.22*striped);
	if (patched>.5) {
		vec3 o = vec3(seed*3.1,seed*1.7,seed);
		// 작은 점이 아니라 등에 얹힌 큼직한 얼룩. 가장자리는 두 빛깔 털이 섞인다
		float a = noise3(q*vec3(11.,10.,12.)+o);
		float b = noise3(q*vec3(12.,11.,13.)+o+19.);
		float top = smoothstep(.150,.235,rest.y);
		vec3 white_coat = pale;
		white_coat = mix(white_coat,patch_a*(.88+.26*tick),smoothstep(.47,.53,a*mix(.62,1.12,top)));
		vec3 dusk = mix(patch_b,patch_b*1.55+patch_a*.10,smoothstep(.35,.85,tick)*.8);
		tint = mix(white_coat,dusk,smoothstep(1.02-share,1.10-share,b*mix(.66,1.08,top)));
	}
	tint = mix(tint,pale,smoothstep(.36,.66,mask.g+(frizz-.5)*.45)*whites);
	return tint;
}

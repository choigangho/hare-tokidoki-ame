shader_type spatial;
// 상점가 지붕의 윗면. 가운데는 직사광을 막는 하얀 골판이고 양옆은 건물 옥상으로 이어지는 초록 유리다(glass).
// UV*size 가 미터다. x는 길 방향, y는 길 가로.
uniform vec2 size = vec2(1.);
uniform vec3 tint : source_color = vec3(.80,.78,.62);
uniform float dirt = .5;
uniform float glass = 0.;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
const float RIB = .080;
const float LEAF = 1.85;

float dot_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	vec4 h = fract(sin(vec4(0.,1.,57.,58.)+dot(c,vec2(1.,57.)))*43758.5453);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

float cloud(vec2 q) {
	return .55*dot_noise(q)+.29*dot_noise(q*2.13+5.)+.16*dot_noise(q*4.41+11.);
}

void fragment() {
	vec2 p = UV*size;
	// 콘크리트 사진은 고르게 밝아 얼룩은 셈으로 만든다.
	float broad = cloud(p*vec2(.16,.42));
	float blot = cloud(p*vec2(.055,.21)+7.3);
	float run = cloud(p*vec2(2.6,.24)+3.1);
	float fine = texture(grain,p*.55).r;
	float leaf = fract(sin(floor(p.x/LEAF)*12.9898)*43758.5453);
	vec3 col = tint*(.90+.18*leaf)*(.62+1.03*fine);
	// 때는 넓게 얼룩지고 물이 흐르는 쪽으로 줄이 진다.
	float soil = .16+.50*smoothstep(.50,.74,broad)+.50*smoothstep(.50,.70,blot)+.42*smoothstep(.48,.78,run);
	col = mix(col,col*vec3(.36,.34,.30),clamp(soil,0.,1.)*dirt);
	// 갈아 끼운 판은 조금 희다.
	col *= mix(vec3(1.),vec3(1.10,1.13,1.24),step(.90,leaf));
	float w = fwidth(p.x);
	float near = 1.-smoothstep(.25,.7,w/RIB);
	float gap = abs(fract(p.x/RIB)-.5)*RIB;
	col *= mix(1.,1.-.42*near*(1.-smoothstep(.008,.026+w,gap)),1.-glass);
	float seam = abs(fract(p.x/LEAF)-.5)*LEAF;
	col *= 1.-.42*(1.-smoothstep(.02,.05+w,seam))*clamp(1.2-w*3.,.25,1.);
	ROUGHNESS = .78;
	SPECULAR = .25;
	if (glass>.5) {
		// 초록 유리판. 짙은 초록 살이 칸을 나누고, 판마다 바랜 정도와 앉은 먼지가 다르다.
		vec2 pane = vec2(p.x/(LEAF*.5),p.y/.93);
		float tone = fract(sin(dot(floor(pane),vec2(12.9898,78.233)))*43758.5453);
		vec2 off = (.5-abs(fract(pane)-.5))*vec2(LEAF*.5,.93);
		vec2 fw = fwidth(p);
		float dust = clamp(.10+.55*smoothstep(.46,.72,broad)+.35*smoothstep(.50,.76,run),0.,1.);
		col = tint*(.78+.44*tone);
		col = mix(col,vec3(.20,.22,.17),dust*dirt*.95);
		float bars = max(1.-smoothstep(.022,.030+fw.x,off.x),1.-smoothstep(.022,.030+fw.y,off.y));
		col = mix(col,vec3(.055,.10,.055),bars*clamp(1.25-max(fw.x,fw.y)*4.,.3,1.));
		ROUGHNESS = mix(.16,.62,max(dust*dirt,bars));
		SPECULAR = .55;
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
}

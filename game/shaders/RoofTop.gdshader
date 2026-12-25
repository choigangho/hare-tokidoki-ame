shader_type spatial;
// 상점가 지붕의 윗면(항공사진 기준). 바랜 크림색 판에 가로 골이 촘촘하고, 이음매마다 때가 앉았다.
// UV*size 가 미터다. x는 길 방향, y는 길 가로.
uniform vec2 size = vec2(1.);
uniform vec3 tint : source_color = vec3(.80,.78,.62);
uniform float dirt = .5;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
const float RIB = .31;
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
	col *= 1.-.30*near*(1.-smoothstep(.012,.03+w,gap));
	float seam = abs(fract(p.x/LEAF)-.5)*LEAF;
	col *= 1.-.42*(1.-smoothstep(.02,.05+w,seam))*clamp(1.2-w*3.,.25,1.);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	ROUGHNESS = .78;
	SPECULAR = .25;
}

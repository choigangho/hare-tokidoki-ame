shader_type spatial;
// 스캔한 재질 넷을 한 면에서 섞는다. 점의 색 r 은 둘째, g 는 셋째, b 는 넷째 재질이 올라오는 정도다.
// 경계는 그림의 밝고 어두운 결을 따라 들쭉날쭉하게 갈린다. 공통 마감(젖음, 빛)은 Finish.gd 가 이어 붙인다.
uniform sampler2D skin_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dent_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dent_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dent_c : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dent_d : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float size_a = 1.;
uniform float size_b = 1.;
uniform float size_c = 1.;
uniform float size_d = 1.;
uniform vec3 tint_a : source_color = vec3(1.);
uniform vec3 tint_b : source_color = vec3(1.);
uniform vec3 tint_c : source_color = vec3(1.);
uniform vec3 tint_d : source_color = vec3(1.);
// 재질마다 색의 진하기(1 이 원본)와 밝기. 스캔 원본이 우리 사진보다 진하고 어두울 때 맞춘다.
uniform vec4 keep = vec4(1.);
uniform vec4 gain = vec4(1.);
uniform float dent_depth = 1.2;
// 첫 재질에만 듣는 낡은 모습. 셋 다 0 이면 없다.
// chip: 떨어진 가장자리의 두께와 부스러기, stain: 아래로 흐른 물때, crack: 가는 금.
uniform float chip = 0.;
uniform float stain = 0.;
uniform float crack = 0.;

float sb_hash(vec2 p) {
	return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5453);
}

float sb_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(sb_hash(i),sb_hash(i+vec2(1.,0.)),f.x),mix(sb_hash(i+vec2(0.,1.)),sb_hash(i+vec2(1.,1.)),f.x),f.y);
}

vec3 sb_tone(vec3 c,vec3 tint,float hue,float power) {
	return mix(vec3(dot(c,vec3(.2126,.7152,.0722))),c,hue)*tint*power;
}

float sb_edge(float amount,float grain) {
	return smoothstep(.42,.58,amount+(grain-.5)*.55*(1.-abs(amount*2.-1.)));
}

// 금에서 떨어진 거리(m). 잡음이 0.5 인 자리를 이으면 구불구불한 선이 된다.
float sb_fissure(vec2 p) {
	vec2 bent = p*1.15+vec2(sb_noise(p*6.),sb_noise(p*6.+17.))*.22+vec2(sb_noise(p*27.),sb_noise(p*27.+9.))*.035;
	float level = sb_noise(bent);
	vec2 slope = vec2(sb_noise(bent+vec2(.01,0.)),sb_noise(bent+vec2(0.,.01)))-level;
	return abs(level-.5)/max(length(slope)*115.,.35);
}

void fragment() {
	// 같은 그림을 돌려 놓은 자리에서 한 번 더 읽어 되풀이되는 무늬를 흩는다.
	vec2 turned = mat2(vec2(.342,.940),vec2(-.940,.342))*UV+vec2(.37,.71);
	float swap = smoothstep(.40,.60,sb_noise(UV*1.7)*.6+sb_noise(UV*5.3)*.4);
	vec3 a = sb_tone(mix(texture(skin_a,UV/size_a).rgb,texture(skin_a,turned/size_a).rgb,swap),tint_a,keep.x,gain.x);
	vec3 b = sb_tone(texture(skin_b,UV/size_b).rgb,tint_b,keep.y,gain.y);
	vec3 c = sb_tone(texture(skin_c,UV/size_c).rgb,tint_c,keep.z,gain.z);
	vec3 d = sb_tone(texture(skin_d,UV/size_d).rgb,tint_d,keep.w,gain.w);
	float grain = sb_noise(UV*9.)*.5+sb_noise(UV*31.)*.3+sb_noise(UV*83.)*.2;
	// 가장자리에서 큰 조각이 떨어진 모양을 더하고, 떨어진 쪽에 시멘트 부스러기를 남긴다.
	float worn = COLOR.r+(sb_noise(UV*4.3+3.)-.5)*.34*chip*smoothstep(0.,.25,COLOR.r)*smoothstep(1.,.75,COLOR.r);
	float to_b = sb_edge(worn,grain);
	float crumb = smoothstep(.70,.76,sb_noise(UV*34.+5.))*smoothstep(.90,.66,worn)*chip;
	to_b *= 1.-crumb;
	float lip = smoothstep(.30,.50,worn)*smoothstep(.62,.50,worn)*chip;
	float under = smoothstep(.50,.56,worn)*smoothstep(.80,.58,worn)*chip;
	a = mix(a,mix(a,b,.45)*1.08,lip*.8);
	b *= 1.-.55*under;
	float runs = smoothstep(.42,.78,sb_noise(vec2(UV.x*8.,UV.y*.8))*.65+sb_noise(vec2(UV.x*29.,UV.y*1.7))*.35);
	float blot = smoothstep(.45,.75,sb_noise(UV*2.1+11.)*.7+sb_noise(UV*11.)*.3);
	a *= mix(vec3(1.),vec3(.47,.47,.41),stain*clamp(runs*.6+blot*.6,0.,1.));
	a = mix(a,a*vec3(1.05,.90,.70),stain*smoothstep(.55,.8,sb_noise(UV*1.6+31.)));
	float gap = 0.;
	if (crack>0.) {
		float reach = smoothstep(.44,.56,sb_noise(UV*.7+23.));
		gap = (1.-smoothstep(.0012,.0045,sb_fissure(UV)))*reach*crack;
		a *= 1.-.72*gap;
	}
	float to_c = sb_edge(COLOR.g,1.-grain);
	float to_d = sb_edge(COLOR.b,grain);
	ALBEDO = mix(mix(mix(a,b,to_b),c,to_c),d,to_d)*(.86+.28*sb_noise(UV*.9+4.));
	ROUGHNESS = .92;
	SPECULAR = .3;
	vec2 dent = mix(mix(texture(dent_a,UV/size_a).rg,texture(dent_b,UV/size_b).rg,to_b),texture(dent_c,UV/size_c).rg,to_c);
	dent = mix(dent,texture(dent_d,UV/size_d).rg,to_d);
	dent = (dent*2.-1.)*dent_depth;
	vec3 face = normalize(NORMAL+TANGENT*dent.x+BINORMAL*dent.y);
	if (chip+crack>0.) {
		// 시멘트 두께만큼 턱이 지게 기울인다.
		float height = ((1.-to_b)*.016*chip-gap*.006)*(1.-to_c);
		vec3 across = dFdx(VERTEX);
		vec3 along = dFdy(VERTEX);
		vec3 lean_x = cross(along,face);
		vec3 lean_y = cross(face,across);
		float area = dot(across,lean_x);
		vec3 pull = sign(area)*(dFdx(height)*lean_x+dFdy(height)*lean_y);
		face = normalize(abs(area)*face-clamp(pull,vec3(-abs(area)*1.6),vec3(abs(area)*1.6)));
	}
	NORMAL = face;
}

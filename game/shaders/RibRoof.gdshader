shader_type spatial;
// 볕이 비치는 골진 플라스틱 지붕. 장마다 색이 조금씩 다르고, 겹친 띠와 골 사이에 먼지가 앉았다.
// UV는 0~1이고 size가 판의 크기(미터). x는 골을 가로지르는 쪽, y는 골이 흐르는 쪽이다.
render_mode depth_draw_opaque;
uniform vec2 size = vec2(6.,5.);
uniform vec3 tint : source_color = vec3(.78,.82,.80);
uniform float glow = .30;
uniform float cover = .93;
// 뼈대에서 번진 녹과 골을 타고 흐른 검은 때. 0이면 없다(N297 H045·H090)
uniform float soot = 0.;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
const float RIB = .076;
const float LEAF = .66;
varying vec3 across;

void vertex() {
	across = normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(1.,0.,0.,0.)).xyz);
}

void fragment() {
	vec2 p = UV*size;
	float broad = texture(grain,p*vec2(.31,.17)).r;
	float fine = texture(grain,p*vec2(1.7,.6)).r;
	float leaf = floor(p.x/LEAF);
	float tone = fract(sin(leaf*12.9898)*43758.5453);
	float px = fwidth(p.x)/RIB;
	float show = 1.-smoothstep(.30,.80,px);
	float wave = sin(p.x/RIB*TAU);
	vec3 col = tint*(.90+.16*tone);
	// 골 안쪽은 어둡고, 눌러앉은 때가 줄로 비친다.
	col *= 1.-.46*show*smoothstep(-.1,1.,-wave);
	col *= mix(1.,smoothstep(.12,.55,broad*.65+fine*.35),.42);
	// 두 장이 겹친 누런 띠
	float lap = (1.-smoothstep(.055,.062+fwidth(p.x),abs(p.x-(leaf+.5)*LEAF)))*step(.72,tone);
	float row = abs(p.y-size.y*.24);
	lap = max(lap,1.-smoothstep(.10,.108+fwidth(p.y),row));
	col = mix(col,col*vec3(.82,.70,.47),lap*.8);
	// 낮은 끝에 모인 낙엽과 그을음
	float low = smoothstep(.80,1.,UV.y)*smoothstep(.35,.6,1.-broad);
	col *= 1.-.55*low;
	if (soot>0.) {
		float run = texture(grain,p*vec2(1.15,.07)).r*.6+texture(grain,p*vec2(3.1,.21)+.37).r*.4;
		col *= mix(vec3(1.),vec3(.74,.64,.49),soot*.75);
		float rust = (1.-smoothstep(.22,.42,run))*(.45+.55*smoothstep(.75,.15,abs(fract(p.y/1.05)-.5)*2.));
		float black = (1.-smoothstep(.20,.40,texture(grain,p*vec2(1.6,.11)+.61).r))*(.45+.55*UV.y);
		col = mix(col,col*vec3(.62,.38,.20),rust*soot*.85);
		col = mix(col,col*vec3(.30,.27,.22),black*soot*.75);
	}
	NORMAL = normalize(NORMAL+across*cos(p.x/RIB*TAU)*.45*show);
	ALBEDO = col;
	EMISSION = (OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col)*glow;
	ALPHA = mix(cover,.985,lap);
	ROUGHNESS = .42;
	SPECULAR = .3;
}

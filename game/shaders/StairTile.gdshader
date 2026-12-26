shader_type spatial;
// 육교 계단과 참의 타일. 육교 좌표로 칸을 나누어 부재 경계에서 끊기지 않는다.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform mat4 bridge_inverse;
uniform float rise = .1555;
uniform float base = 3.36;
uniform float cell = .128;
uniform bool flat_tile = false;
uniform bool deck = false;
// 세로 면의 밝고 어두운 칸을 얼마나 가깝게 섞을지
uniform float calm = 0.;
// 1이면 타일마다 기울기와 매끈함이 다르고 줄눈이 파인다(Finish.gd 의 set_grain).
uniform float parts_on = 1.;
varying vec3 p;
varying vec3 face;

void vertex() {
	mat4 axis = bridge_inverse*MODEL_MATRIX;
	p = (axis*vec4(VERTEX,1.)).xyz;
	face = normalize(mat3(axis)*NORMAL);
}

void fragment() {
	bool tread = abs(face.y)>.6;
	float broad = texture(grain,(tread?p.xz:p.zy)*.47).r;
	float fine = texture(grain,(tread?p.xz:p.zy)*2.6).r;
	vec2 q = tread ? p.xz/cell : vec2((p.y-base)/rise*1.5,p.z/cell);
	float row = tread ? floor(q.x) : floor((p.y-base+.001)/rise);
	if (!tread && fract(q.x/1.5)>.67) row += 1.;
	float light = mod(row+floor(q.y),2.);
	vec2 rim = abs(fract(q)-.5);
	vec2 px = fwidth(q);
	float joint = max(smoothstep(.5-.035-px.x,.5-.02+px.x,rim.x),smoothstep(.5-.035-px.y,.5-.02+px.y,rim.y));
	// 멀어지면 줄눈과 바둑무늬가 고른 회색으로 섞인다.
	float far = smoothstep(.35,.9,max(px.x,px.y));
	vec3 pale = tread ? vec3(.47,.49,.50) : vec3(.44,.39,.29);
	vec3 dark = tread ? vec3(.225,.24,.26) : vec3(.125,.10,.082);
	if (!tread) {
		pale = mix(pale,vec3(.36,.34,.30),calm);
		dark = mix(dark,vec3(.20,.19,.18),calm);
		// 위 단으로 갈수록 갈색 타일이 푸른 회색으로 바뀐다(N290 H000).
		float up = smoothstep(.6,2.2,p.y-base)*.7;
		pale = mix(pale,vec3(.45,.46,.46),up);
		dark = mix(dark,vec3(.150,.160,.175),up);
	}
	vec3 col = mix(dark,pale,mix(light,.5,far));
	col = mix(col,vec3(.13,.125,.12),joint*(1.-far)*.7);
	if (deck) {
		// N239. 큰 흰 정사각형 사이에 어두운 띠가 지나고 띠가 만나는 칸은 작은 흰 칸이다(N232 H090).
		const float MODULE = .30;
		const float WIDE = .195;
		vec2 at = fract(p.xz/MODULE)*MODULE;
		vec2 fuzz = fwidth(p.xz)*.7+.0012;
		vec2 band = smoothstep(vec2(WIDE)-fuzz,vec2(WIDE)+fuzz,at)*(1.-smoothstep(vec2(MODULE)-fuzz,vec2(MODULE),at));
		vec2 id = floor(p.xz/MODULE);
		float tone = fract(sin(dot(id,vec2(12.99,78.23)))*43758.5);
		vec3 square = vec3(.306,.340,.400)*(.86+.18*tone);
		vec3 strip = vec3(.052,.055,.064)*(.78+.42*fract(tone*7.3+band.x*.37));
		vec3 dot_tile = mix(vec3(.300,.325,.372),vec3(.320,.295,.305),step(.62,fract(tone*5.1)));
		col = mix(mix(square,strip,band.x+band.y-2.*band.x*band.y),dot_tile,band.x*band.y);
		vec2 line = min(min(at,MODULE-at),abs(at-WIDE));
		float seam = 1.-smoothstep(.002,.002+max(fuzz.x,fuzz.y),min(line.x,line.y));
		float away = smoothstep(.08,.25,max(fuzz.x,fuzz.y));
		col = mix(col,vec3(.17,.165,.165),seam*.55*(1.-away));
		col = mix(col,vec3(.225,.245,.265),away);
		// 난간 밑을 따라가는 황토색 세로 타일 한 줄
		float side = min(UV.x,UV.y-UV.x)-.075;
		float edge = 1.-smoothstep(.095,.095+max(fuzz.x,fuzz.y),side);
		float cut = smoothstep(.44,.49,abs(fract(p.x/.10)-.5));
		col = mix(col,mix(vec3(.20,.145,.10),vec3(.13,.11,.09),cut*(1.-away)),edge);
	}
	float dirt = smoothstep(.2,.42,broad*.7+fine*.3);
	if (deck) {
		// 발길이 뜸한 난간 쪽에 고인 묵은 때와 군데군데 번진 얼룩
		float cloud = texture(grain,p.xz*.13).r*.6+texture(grain,p.zx*.31).r*.4;
		float rim_side = min(UV.x,UV.y-UV.x);
		float soil = smoothstep(.55,.08,rim_side+(cloud-.3)*.9)*.42+smoothstep(.30,.16,cloud)*.22;
		col *= mix(vec3(1.),vec3(.58,.55,.49),soil);
	}
	ALBEDO = col*(.72+.55*fine+.3*broad)*mix(.84,1.,dirt);
	ROUGHNESS = .82;
	if (parts_on>0.) {
		// 구운 타일은 매끈하고 한 장마다 조금씩 틀어져 볕을 저마다 다르게 튕긴다. 가장자리는 줄눈 쪽으로 둥글게 꺼진다.
		vec2 id = floor(q);
		vec2 bevel = sign(fract(q)-.5)*smoothstep(.40,.49,rim);
		float groove = joint;
		float close = 1.-far;
		if (deck) {
			vec2 at = fract(p.xz/.30)*.30;
			vec2 wide = step(vec2(.195),at);
			vec2 low = wide*.195;
			vec2 high = mix(vec2(.195),vec2(.30),wide);
			id = floor(p.xz/.30)*2.+wide;
			bevel = smoothstep(vec2(.007),vec2(.001),high-at)-smoothstep(vec2(.007),vec2(.001),at-low);
			vec2 near = min(at-low,high-at);
			groove = 1.-smoothstep(.001,.003,min(near.x,near.y));
			close = 1.-smoothstep(.003,.012,max(fwidth(p.x),fwidth(p.z)));
		}
		vec2 skew = fract(sin(vec2(dot(id,vec2(91.7,17.3)),dot(id,vec2(23.1,71.9))))*4375.5)-.5;
		vec2 slope = (bevel*.35*close+skew*.045)*parts_on*(1.-smoothstep(12.,40.,length(VERTEX)));
		// 디딤판은 p.xz, 챌면은 높이와 폭을 따라 칸을 나눈다.
		vec3 along = tread ? vec3(slope.x,0.,slope.y) : vec3(0.,slope.x,slope.y);
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*inverse(mat3(bridge_inverse))*along);
		float glaze = .46+.30*fine+.10*skew.x;
		ROUGHNESS = mix(ROUGHNESS,mix(glaze,.95,groove*close),parts_on);
	}
}

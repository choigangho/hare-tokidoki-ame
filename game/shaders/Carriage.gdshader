shader_type spatial;
// 은색 전철의 겉면. 스테인리스, 금속 도장, 띠, 고무, 바닥 밑 기기를 차 좌표로 칠한다.
// 앞이 +X, 레일 윗면이 0이다. 때는 차에 붙어 함께 움직이도록 마을이 아니라 차 좌표로 셈한다.
uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool skinned = false;
uniform vec3 tint : source_color = vec3(1.);
// 0 스테인리스 벽, 1 금속 도장(앞머리), 2 띠와 색 필름, 3 고무, 4 바닥 밑과 대차, 5 매끈한 쇠, 6 지붕, 7 지붕 위 기기
uniform int kind = 0;
// 요철(r, g)과 결(b). 마을 공통 마감과 같은 그림이다.
uniform sampler2D grit : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 at;
varying vec3 way;

float mark(vec2 q) {
	return texture(grit,q).b;
}

// 굵은 얼룩. 잔 알갱이를 뭉갠 값을 0~1로 편다.
float soft(vec2 q) {
	return clamp((textureLod(grit,q,4.).b-.5)*9.+.5,0.,1.);
}

float cover(float d,float w) {
	return 1.-smoothstep(-w*.5,w*.5,d);
}

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

void fragment() {
	vec3 n = normalize(way);
	vec3 base = skinned ? texture(skin,UV).rgb*tint : tint;
	float dist = length(VERTEX);
	float near = 1.-smoothstep(9.,26.,dist);
	bool lid = abs(n.y)>.72;
	bool end = !lid && abs(n.x)>.72;
	vec2 q = lid ? at.xz : end ? at.zy : at.xy;
	vec2 w = max(fwidth(at.xy),vec2(.0005));
	float cloud = soft(q*.11+.37)*.6+soft(q*.31+.11)*.4;
	float fine = mark(q*2.3);
	// 위에서 아래로 흐른 빗물 자국
	float run = lid ? 0. : smoothstep(.55,.95,soft(vec2(q.x*.62,at.y*.020+.2))*.6+soft(vec2(q.x*1.9,at.y*.035))*.4);
	// 제동 때 날린 쇳가루. 대차 가까운 아래쪽에 짙다.
	float wheel = exp(-pow((abs(at.x)-6.9)*.42,2.));
	float low = smoothstep(1.75,.85,at.y);
	vec3 dust = vec3(.150,.112,.078);
	vec3 bend = vec3(0.);
	float rough = .4;
	float metal = 0.;
	float shine = .5;
	float mirror = 0.;
	float blur = .1;
	if (kind==0 || kind==6) {
		// 가로로 문지른 결. 멀어지면 고르게 풀린다.
		float show = clamp(1.6-w.y/.0016,0.,1.)*near;
		float line = mark(vec2(at.x*.10,at.y*7.3))*.6+mark(vec2(at.x*.23,at.y*17.))*.4-.5;
		base *= 1.+line*(.10+.26*show);
		rough = .19+.05*cloud+line*.10;
		base *= .92;
		metal = .62;
		shine = .9;
		mirror = .62;
		blur = .10;
		// 얇은 판이 살짝 우는 모양. 비친 그림자가 물결친다.
		vec2 wave = vec2(sin(at.x*1.7+sin(at.y*1.3)*1.4),sin(at.x*.9+at.y*3.1+sin(at.x*2.3)*.8))*.5;
		bend = vec3(wave.x*.010,wave.y*.014+line*.012*show,0.);
		if (kind==0) {
			// 창 사이의 짙은 판
			float panel = 0.;
			for (int i=0;i<2;i++) {
				float c = i==0 ? -3.5 : 3.5;
				float d = max(abs(abs(at.x-c)-2.38)-.40,abs(at.y-2.455)-.495);
				panel = max(panel,cover(d,max(w.x,w.y)));
			}
			base = mix(base,vec3(.068,.070,.078),panel);
			metal = mix(metal,.35,panel);
			rough = mix(rough,.24,panel);
			// 노랑에서 분홍으로 내려가는 여덟 줄
			vec3 tones[8] = {vec3(.92,.62,.050),vec3(.92,.60,.050),vec3(.92,.47,.075),vec3(.92,.38,.13),vec3(.92,.33,.22),vec3(.92,.32,.29),vec3(.92,.33,.33),vec3(.92,.38,.40)};
			float row = (1.84-at.y)/.049;
			int k = int(clamp(floor(row+.5),0.,7.));
			float stripe = cover(abs(at.y-1.84+float(k)*.049)-.0095,w.y)*step(-7.72,at.x);
			base = mix(base,tones[k],stripe);
			metal *= 1.-stripe;
			mirror *= 1.-stripe*.65;
			// 판의 이음과 문턱 위의 가로선
			float seam = min(abs(at.y-1.13),abs(at.y-3.06));
			for (int i=0;i<3;i++) {
				seam = min(seam,abs(abs(at.x-float(i-1)*7.)-.72));
			}
			base *= 1.-.55*cover(seam-.0016,w.y+w.x)*clamp(.006/max(w.x,w.y),0.,1.);
			run *= .35+.65*smoothstep(1.2,3.1,at.y);
			base = mix(base,base*vec3(.74,.73,.71),run*.34);
			rough = mix(rough,.58,run*.45);
		} else {
			// 집전 장치에서 떨어진 검은 가루
			float soot = smoothstep(.30,.72,cloud)*mix(.35,.80,exp(-pow((at.x+7.05)*.25,2.)));
			base = mix(base,vec3(.055,.052,.050),soot*.62);
			rough = mix(rough,.72,soot);
			metal *= 1.-.6*soot;
		}
	} else if (kind==1) {
		// 은빛 도장. 잔 금속 알이 반짝이고 겉은 매끈하다.
		float fleck = smoothstep(.60,.85,mark(q*21.))*clamp(1.4-w.y/.0012,0.,1.)*near;
		base *= .92+.05*cloud+.14*fleck;
		rough = .085+.04*cloud;
		// 앞얼굴의 분홍은 금속이 아니라 칠이다.
		float film = smoothstep(.10,.22,base.r-base.g);
		metal = mix(.46,.14,film);
		mirror = mix(.72,.30,film);
		// 앞을 보는 면은 옆면보다 은은하다. 비친 모습이 흐릿하게 번지는 만큼만 남긴다.
		float front = smoothstep(.25,.75,n.x);
		metal *= 1.-.55*front;
		rough = mix(rough,.30,front);
		mirror *= 1.-.4*front;
		base *= 1.-.12*front;
		blur = .045;
		shine = 1.;
		bend = vec3(sin(q.x*2.1+q.y*1.1),sin(q.y*2.7+q.x*.7),0.)*.0025;
		base = mix(base,base*vec3(.70,.69,.67),run*.16*smoothstep(3.6,2.2,at.y));
	} else if (kind==2) {
		rough = .08+.04*cloud;
		metal = .14;
		mirror = .34;
		blur = .05;
		shine = 1.;
		bend = vec3(sin(at.x*2.4+at.y*1.6)*.004,sin(at.y*3.3+at.x*1.2)*.006,0.);
		base *= .84+.08*cloud;
		base = mix(base,base*vec3(.80,.74,.69),run*.22);
	} else if (kind==3) {
		// 볕에 바랜 고무. 윗면과 모서리에 먼지가 앉는다.
		rough = .70+.16*cloud;
		shine = .38;
		base *= .80+.45*cloud;
		float chalk = smoothstep(.42,.75,cloud)*.22+.40*smoothstep(.45,.95,n.y)+run*.26;
		base = mix(base,vec3(.155,.142,.125),clamp(chalk,0.,.6));
		bend = vec3((fine-.5)*.05*near,(mark(q*2.3+.5)-.5)*.05*near,0.);
	} else if (kind==4) {
		rough = .74+.14*(cloud-.5);
		metal = .14;
		shine = .40;
		base *= 1.15+.6*cloud;
		// 위를 보는 면과 구석에 갈색 쇳가루가 쌓이고, 기름이 밴 자리는 검다.
		float cake = clamp(.10+.44*cloud+.34*smoothstep(.2,.9,n.y),0.,.86);
		base = mix(base,dust*(.95+.6*fine),cake*.55);
		float oil = smoothstep(.72,.92,soft(q*.43+.83));
		base = mix(base,vec3(.022,.020,.018),oil*.34);
		rough = mix(rough,.34,oil*.7);
		bend = vec3((fine-.5)*.16*near,(mark(q*2.3+.5)-.5)*.16*near,0.);
	} else if (kind==5) {
		rough = .20+.12*cloud;
		metal = .86;
		mirror = .6;
		blur = .06;
		base *= .90+.16*cloud;
	} else {
		rough = .56+.14*cloud;
		base = mix(base,vec3(.26,.245,.22),clamp(cloud*.28+run*.16,0.,.5));
	}
	if (kind!=4 && kind!=7) {
		float haze = low*(kind==1 || kind==2 || kind==5 ? .35 : .7)*(.02+.15*cloud+.08*run)*(.55+.65*wheel);
		haze = clamp(haze*(kind==3 ? .8 : 1.)+(kind==5 ? .08 : 0.),0.,.62);
		base = mix(base,vec3(.21,.185,.155),haze);
		rough = mix(rough,.80,haze);
		metal *= 1.-haze;
		mirror *= 1.-haze;
	}
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(bend,0.)).xyz);
	if (mirror>0.) {
		// 비친 곳이 하늘이면 밝고, 집과 땅이면 어둡다. 들쭉날쭉한 경계가 옆면을 따라 흐른다.
		vec3 seen = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
		vec3 spot = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		vec2 far = (spot+seen*14.).xz;
		float roofs = .04+.16*soft(far*.004)+.10*soft(far*.013+.4);
		float sky = smoothstep(roofs-blur,roofs+blur,seen.y);
		float ground = smoothstep(-.02-blur,-.10-blur*2.,seen.y);
		vec3 town = mix(vec3(.42,.43,.445),vec3(.74,.74,.735),ground);
		// 걷는 사람 둘레에서는 반사 상자(world/Look.gd)가 진짜 풍경을 비추니 어림한 비침은 물러난다.
		float guess = smoothstep(8.,15.,dist);
		base *= mix(vec3(1.),mix(vec3(1.10),town,(1.-sky)*mirror),guess);
	}
	ALBEDO = base;
	ROUGHNESS = clamp(rough,.08,1.);
	METALLIC = metal;
	SPECULAR = shine;
}

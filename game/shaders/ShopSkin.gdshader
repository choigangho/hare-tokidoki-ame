shader_type spatial;
// 가까이서 보는 상점가 앞면. 모양은 ShopKit.gd 가 만들고 여기서는 재질과 때를 입힌다.
// UV 는 미터(나무는 U 가 결 방향), UV2 는 벽 좌표(가로, 바닥에서 높이), CUSTOM0 은 칠 색과 난수, COLOR.a 는 때가 앉는 정도.
// 0 칠한 쇠, 1 나무, 2 타일, 3 모르타르, 4 플라스틱·종이, 5 무늬 유리, 6 천, 7 멀리서 보는 골판, 8 윤나는 타일, 9 나뭇결을 누른 외장 판, 10 오돌토돌한 뿜칠벽, 14 잔자갈을 박아 뿌린 벽, 15 같은 벽에 한 색으로 칠한 것, 20 내린 셔터의 살(번호는 뒷골목 재질과 겹치지 않게 띄움)
uniform int kind;
uniform float rust = 0.;
// 1이면 칠이 고르고 덜 번들거리는 새 철판. 얼룩과 물자국, 녹이 옅다.
uniform float neat = 0.;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float size = 1.;
// 색만 있는 부재의 결(Surface.gdshader 의 PARTS 와 같은 그림). Finish.gd 가 넣고 parts_on 을 켠다.
uniform sampler2DArray parts : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float parts_on = 0.;
// 1이면 물자국을 굵고 부드러운 줄기로 흘린다. 눕힌 면에는 줄기를 그리지 않는다.
uniform float soft = 0.;
// 윤나는 흰 타일(13)에 비치는 상점가 지붕. 자리와 길 방향은 HighStreet.gd, 유리 밝기는 Look.gd 가 넣는다. 0이면 비침을 셈하지 않는다.
uniform vec2 origin;
uniform vec2 along = vec2(1.,0.);
uniform float sky_glow = 0.;
varying vec3 place;
// 1에 가까울수록 뿜칠벽의 세로 물자국이 옅다.
uniform float calm = 0.;
// 스캔한 재질을 덧입힌다(HareScans). 길이가 0이면 쓰지 않는다. scan_tone 은 무늬, scan_deep 은 요철의 세기다.
uniform sampler2D scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scan_dent : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float scan_size = 0.;
uniform float scan_tone = 0.;
uniform float scan_deep = 1.;
varying float upright;
varying flat float seed;
varying vec3 paint;

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	seed = CUSTOM0.a;
	upright = 1.-smoothstep(.5,.8,abs((MODEL_NORMAL_MATRIX*NORMAL).y));
	paint = OUTPUT_IS_SRGB ? pow(CUSTOM0.rgb,vec3(1./2.2)) : CUSTOM0.rgb;
}

// 그림의 평균 색으로 나누어 무늬만 남긴다. 칠한 색이 그대로 지켜진다.
vec3 pattern(sampler2D map,vec2 q) {
	return texture(map,q).rgb/max(textureLod(map,vec2(.5),12.).rgb,vec3(.02));
}

#include "res://shaders/PartLook.gdshaderinc"

// 부드럽게 번지는 얼룩. 0~1
float hashed(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
float blot(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hashed(i),hashed(i+vec2(1.,0.)),f.x),mix(hashed(i+vec2(0.,1.)),hashed(i+1.),f.x),f.y);
}

// 가늘게 갈라지지 않도록 흐린 단계의 그림에서 읽는다.
float runnel(vec2 q) {
	float fade = max(4.4,log2(max(length(dFdx(q)),length(dFdy(q)))*1024.+1.));
	return textureLod(grain,q,fade).g/max(textureLod(grain,vec2(.5),12.).g,.02);
}

void fragment() {
	vec3 col = paint;
	vec2 q = UV;
	float soil = COLOR.a;
	// 눕힌 면은 높이가 하나라 벽 좌표로 읽으면 줄무늬가 된다.
	vec2 spread = soft>0. ? mix(UV,UV2,upright) : UV2;
	float fine = pattern(grain,spread*1.9+seed).g;
	float broad = pattern(grain,spread.yx*.23+.37).g;
	// 벽을 타고 내린 물자국. 위아래로 길게 늘인다.
	float streak = pattern(grain,vec2(UV2.x*2.6,UV2.y*.11)+seed).g;
	float thin = pattern(grain,vec2(UV2.x*9.,UV2.y*.37)+.21).g;
	if (kind==0 || kind==4) {
		// 눕힌 쇠판에는 흘러내린 줄이 없다.
		streak = mix(1.,streak,upright);
		thin = mix(1.,thin,upright);
	}
	float rough = .8;
	float shine = .5;
	float metal = 0.;
	if (kind==0 || kind==7) {
		if (kind==7) {
			// seed 에 골 사이 간격이 들어 있다. 화소보다 가는 골은 평균 어둡기로 돌아간다.
			float px = max(fwidth(UV2.x),.0005);
			// 얇은 철판이라 골이 위아래로 조금씩 휘어 있다.
			float warp = (pattern(grain,vec2(UV2.x*.10+.3,UV2.y*.15)).g-1.)*.030;
			float near = abs(fract((UV2.x+warp)/seed+.5)-.5)*seed;
			float line = 1.-smoothstep(.006-px*.5,.006+px*.5,near);
			col *= 1.-.42*mix(.012/seed,line,clamp(1.7-px*2.4/seed,0.,1.));
		}
		// 눕힌 면에 세로 줄을 그으면 나무판으로 보인다.
		col *= mix(1.,fine,mix(.22,.05,neat)*mix(.15,1.,upright))*mix(1.,broad,mix(.45,.16,neat)*mix(.4,1.,upright));
		rough = mix(.50+.22*(fine-1.),.70+.05*(broad-1.),neat);
		metal = mix(.12,0.,neat);
		shine = mix(.5,.38,neat);
	} else if (kind==20) {
		// 볕에 바랜 얼룩, 손이 닿는 높이의 손때, 짐에 긁힌 가로줄. 살의 턱에는 먼지가 앉는다.
		float fade = pattern(grain,UV2*vec2(.31,.19)+.6).g;
		col = mix(col,vec3(dot(col,vec3(.33)))*vec3(1.16,1.14,1.08),clamp((fade-.85)*1.5,0.,.55));
		col *= mix(1.,broad,.75)*mix(1.,fine,.35)*mix(1.,streak,.45);
		float hand = exp(-pow(abs(UV2.y-.95)*2.1,2.))*clamp((fine+broad-1.85)*2.,0.,1.);
		col *= 1.-.22*hand;
		vec2 row = vec2(UV2.x*.8,UV2.y*46.);
		float scrape = smoothstep(1.30,1.42,pattern(grain,row*vec2(.7,.11)+3.7).g*.6+pattern(grain,row*vec2(.21,.37)).g*.4);
		scrape *= smoothstep(2.1,.4,UV2.y);
		col = mix(col,vec3(.30,.29,.27),scrape*.55);
		rough = clamp(.52+.30*(fine-1.)+.25*(broad-1.)-.12*scrape,.3,.9);
		metal = .15;
	} else if (kind==1) {
		vec3 t = pattern(timber,q*vec2(.55,1.35)+vec2(seed*7.13,seed*3.7));
		float line = pattern(timber,q*vec2(.9,6.)+seed).g;
		col *= mix(vec3(1.),t,.62)*mix(1.,line,.40)*mix(1.,broad,.3);
		// 볕과 비에 칠이 닳아 회갈색 맨나무가 드러난다.
		float worn = smoothstep(1.02,1.35,line*.55+fine*.45+soil*.16);
		col = mix(col,vec3(dot(col,vec3(.34)))*vec3(1.45,1.36,1.24)+.012,worn*.55);
		rough = .82;
	} else if (kind==2) {
		col *= pattern(skin,q/size)*mix(1.,broad,.4);
		NORMAL_MAP = texture(relief,q/size).rgb;
		NORMAL_MAP_DEPTH = 1.2;
		rough = .52;
	} else if (kind==3) {
		col *= mix(vec3(1.),pattern(skin,q/size),mix(1.25,.72,soft))*mix(1.,fine,.30)*mix(1.,broad,.85);
		NORMAL_MAP = texture(relief,q/size).rgb;
		NORMAL_MAP_DEPTH = 1.1;
		rough = .93;
		shine = .3;
	} else if (kind==14 || kind==15) {
		// 굵은 모래와 잔자갈을 뿌려 붙인 벽. 알마다 색이 다르고, 화소보다 작아지면 평균 색으로 돌아간다.
		vec2 g = q/(kind==15 ? .015 : .021);
		vec2 cell = floor(g);
		float first = 9.;
		float second = 9.;
		vec2 toward = vec2(0.);
		float own = 0.;
		for (int j = -1; j<=1; j++) for (int i = -1; i<=1; i++) {
			vec2 c = cell+vec2(float(i),float(j));
			vec2 d = c+.5+(vec2(hashed(c),hashed(c+37.))-.5)*.8-g;
			float far = dot(d,d);
			if (far<first) { second = first; first = far; toward = d; own = hashed(c+91.); }
			else if (far<second) second = far;
		}
		float px = max(fwidth(g.x),fwidth(g.y));
		float close = 1.-smoothstep(.35,1.1,px);
		float gap = 1.-smoothstep(.04,.34,sqrt(second)-sqrt(first));
		vec3 stone = own<.30 ? vec3(.40,.34,.28) : (own<.62 ? vec3(1.,.93,.83) : (own<.84 ? vec3(.80,.80,.80) : vec3(1.85,1.80,1.70)));
		stone *= .85+.3*fract(own*17.3);
		if (kind==15) {
			// 칠이 덮여 알의 색은 거의 묻히고 오톨도톨한 그늘만 남는다.
			stone = mix(vec3(1.),stone,.16);
			gap *= .55;
		}
		col *= mix(vec3(.88),stone*(1.-.55*gap),mix(.35,.85,close))*mix(1.,broad,.45);
		NORMAL_MAP = normalize(vec3(-toward*vec2(1.,1.)*.9,1.))*.5+.5;
		NORMAL_MAP_DEPTH = close;
		rough = .92;
		shine = .3;
	} else if (kind==4) {
		col *= mix(1.,broad,.25*mix(.4,1.,upright));
		rough = .58;
	} else if (kind==8) {
		// 윤나는 큰 타일. 지붕의 빛이 희미하게 비친다.
		col *= mix(1.,broad,.16)*mix(1.,fine,.05);
		rough = .34;
		shine = .5;
	} else if (kind==13) {
		// 지붕의 천창과 형광등이 또렷이 비치는 타일. 장마다 조금씩 기울어 비친 줄이 이음매에서 어긋난다. seed 가 0보다 작으면 그만큼 윤이 죽은 타일이다.
		col *= mix(1.,broad,.12)*mix(1.,fine,.04);
		rough = .22;
		shine = .5;
		if (sky_glow>0.) {
			vec2 at = floor(UV2/vec2(.80,.78));
			vec3 out_way = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
			vec3 lean = vec3(hashed(at)-.5,hashed(at+7.)-.5,hashed(at+19.)-.5)*.016+vec3(0.,(fine-.8)*.006,0.);
			vec3 to_eye = normalize(mat3(INV_VIEW_MATRIX)*VIEW);
			vec3 way = reflect(-to_eye,normalize(out_way+lean));
			vec3 seen = vec3(.10,.092,.080)*sky_glow;
			if (way.y>.02) {
				// 지붕 치수는 StreetSlab.gdshader 의 overhead()와 같다.
				vec2 hit = place.xz+way.xz*(11.18-place.y)/way.y-origin;
				vec2 roof = vec2(dot(hit,along),dot(hit,vec2(-along.y,along.x)));
				roof.y -= .05*min(roof.x-5.,0.);
				vec2 px = fwidth(roof)+.02;
				float glass = smoothstep(-1.1-px.y,-1.1+px.y,roof.y)*(1.-smoothstep(2.2-px.y,2.2+px.y,roof.y));
				vec2 bar = abs(fract(vec2(roof.x/.92,roof.y/.82))-.5)*vec2(.92,.82);
				glass *= 1.-.55*max(smoothstep(.41-px.x,.44,bar.x),smoothstep(.36-px.y,.39,bar.y));
				vec2 off = (vec2(roof.y)-vec2(-1.87,2.77))/max(.05,px.y);
				float dash = 1.-smoothstep(1.2-px.x,1.2+px.x,abs(fract((roof.x+24.8)/5.5+.5)-.5)*5.5);
				float tubes = dot(exp(-off*off),vec2(1.))*dash*.05/max(.05,px.y);
				seen = mix(seen,mix(vec3(.16,.14,.115),vec3(.84,.87,.86),glass)*sky_glow+vec3(1.,.80,.55)*2.2*tubes,smoothstep(.02,.12,way.y));
			}
			float face = clamp(dot(to_eye,out_way),0.,1.);
			EMISSION = seen*(.07+.93*pow(1.-face,5.))*2.7*(1.-soil*.7)*(1.-max(-seed,0.));
			shine = .25;
		}
	} else if (kind==9) {
		// 눌러 찍은 나뭇결. 빛을 받는 쪽만 밝아져 가까이서 골이 읽힌다.
		vec2 g = vec2(q.x*1.9+seed*3.1,q.y*9.);
		float deep = pattern(timber,g).g*.6+pattern(timber,g*vec2(2.3,1.9)+.37).g*.4;
		float side = pattern(timber,g+vec2(.0,.030)).g*.6+pattern(timber,g*vec2(2.3,1.9)+vec2(.37,.427)).g*.4;
		float show = clamp(1.5-fwidth(q.y)*220.,0.,1.);
		NORMAL_MAP = vec3(.5,.5+clamp((deep-side)*.9,-.30,.30)*show,1.);
		NORMAL_MAP_DEPTH = 1.;
		col *= mix(1.,deep,.30*show)*mix(1.,broad,.75)*mix(1.,streak,.30)*mix(1.,thin,.12);
		// 윗널이 드리운 그늘과 닳아서 밝은 아랫단. 널 한 장은 18 cm다.
		float s = fract(q.y/.180)*.180;
		float seen = clamp(1.6-fwidth(q.y)*28.,0.,1.);
		float under = smoothstep(.115,.180,s);
		col *= mix(1.,(1.-.55*under*under)*(1.+.22*(1.-smoothstep(.006,.022,s))),seen);
		rough = .62;
		shine = .4;
	} else if (kind==11) {
		// 가는 골이 9.35 cm마다 선 함석. 골 옆은 그늘지고 판 가운데는 살짝 부풀어 밝다.
		const float PITCH = .0935;
		float px = max(fwidth(UV2.x),.0004);
		float seen = clamp(1.7-px*2.4/PITCH,0.,1.);
		float s = fract(UV2.x/PITCH);
		float bow = sin(3.14159*clamp((s-.20)/.80,0.,1.));
		float shadow = exp(-max(s-.19,0.)*9.)*step(.19,s);
		col *= mix(1.,(.80+.30*bow)*(1.-.34*shadow),seen);
		if (seed>0.) {
			float near = abs(s-.10)*PITCH;
			col *= 1.-.30*mix(.12,1.-smoothstep(.007-px*.5,.007+px*.5,near),seen);
		} else {
			NORMAL = normalize(NORMAL+TANGENT*cos(3.14159*clamp((s-.20)/.80,0.,1.))*-.16*step(.20,s)*seen);
		}
		// 이음과 못에서 세로로 번진 녹물. 골을 넘지 못해 칸마다 길이가 다르다.
		float cell = floor(UV2.x/PITCH);
		float flow = blot(vec2(cell*1.7+.35*s,UV2.y*.55+hashed(vec2(cell,3.))*9.));
		float wide = blot(vec2(UV2.x*.9,UV2.y*.5)+13.);
		float bleed = smoothstep(.45,.95,flow*.62+wide*.52+.18*(thin-1.));
		vec3 ochre = pow(vec3(.120,.066,.032),vec3(OUTPUT_IS_SRGB ? 1./2.2 : 1.));
		col = mix(col,ochre*(.75+.35*fine),bleed*.24);
		col *= mix(1.,fine,.26)*mix(1.,broad,.55)*mix(1.,streak,.30);
		rough = .66+.18*bleed;
		shine = .4;
		metal = .06*(1.-bleed);
	} else if (kind==10) {
		// 콩알만 한 알갱이가 돋은 뿜칠. 빗물이 스민 자리가 세로로 어둡게 번진다.
		float show = clamp(1.5-fwidth(q.y)*90.,0.,1.);
		vec3 grit = pattern(skin,q/size)*pattern(skin,q.yx/(size*.43)+.31);
		col *= mix(vec3(1.),grit,.60*show);
		vec2 w = UV2+vec2(.06*sin(UV2.y*2.1),0.);
		float damp = blot(w*vec2(2.4,.55))*.5+blot(w*vec2(6.5,1.1)+9.)*.3+blot(w*vec2(1.1,1.4)+3.)*.4;
		float run = blot(w*vec2(17.,.8)+5.)*blot(w*vec2(3.1,.5)+11.);
		col *= mix(1.08,mix(.70,.93,calm),smoothstep(.42,.95,damp+.12*(blot(q*34.)-.5)))*(1.-.30*(1.-calm)*smoothstep(.30,.75,run));
		col *= mix(1.,.80+.40*blot(q*95.),show)*(.94+.12*blot(q*21.));
		col = mix(col,col*vec3(1.03,1.0,.94),smoothstep(.5,.9,blot(w*vec2(1.7,.8)+21.))*.7);
		NORMAL_MAP = mix(vec3(.5,.5,1.),texture(relief,q/size).rgb,show);
		NORMAL_MAP_DEPTH = 2.2;
		rough = .95;
		shine = .25;
	} else if (kind==12) {
		// 매끈하게 칠한 외벽. 잔 요철만 있고 얼룩은 옅다.
		float show = clamp(1.5-fwidth(q.y)*90.,0.,1.);
		col *= mix(vec3(1.),pattern(skin,q/size),.22*show)*mix(1.,broad,.16)*mix(1.,streak,.08)*mix(1.,fine,.08);
		NORMAL_MAP = mix(vec3(.5,.5,1.),texture(relief,q/size).rgb,show);
		NORMAL_MAP_DEPTH = .7;
		rough = .90;
		shine = .25;
	} else if (kind==5) {
		vec2 c = q/.021;
		vec2 w = vec2(sin(c.x*2.1+sin(c.y*1.3)*1.7),sin(c.y*2.3+sin(c.x*1.1)*1.9));
		float show = clamp(1.6-max(fwidth(c.x),fwidth(c.y))*1.4,0.,1.);
		NORMAL_MAP = vec3(.5+.30*w*show,1.);
		NORMAL_MAP_DEPTH = 1.;
		col *= mix(1.,broad,1.1)*(1.+.22*w.x*w.y*show);
		rough = .16;
	} else {
		col *= mix(1.,fine,.14)*mix(1.,streak,.25);
		rough = .95;
		shine = .2;
	}
	if (scan_size>0.) {
		// 난수로 자리를 밀어 부재마다 다른 곳을 읽는다.
		vec2 at = q/scan_size+vec2(seed*3.17,seed*5.71);
		vec3 raw = texture(scan,at).rgb;
		vec3 mean = max(textureLod(scan,vec2(.5),12.).rgb,vec3(.02));
		float lum = dot(raw,vec3(.33))/dot(mean,vec3(.33));
		col *= mix(1.,clamp(lum,.35,1.7),scan_tone);
		NORMAL_MAP = texture(scan_dent,at).rgb;
		NORMAL_MAP_DEPTH = scan_deep;
		rough = clamp(rough+.22*(1.-lum)*scan_tone,.2,1.);
	}
	// 턱 아래와 바닥 가까이의 물때. 줄무늬로 갈라져 내린다.
	float mark = clamp(soil*1.35-.42+(streak-1.)*1.5+(thin-1.)*.8,0.,1.);
	if (soft>0.) {
		float thick = runnel(vec2(UV2.x*1.9,UV2.y*.07)+seed);
		float slim = runnel(vec2(UV2.x*5.3,UV2.y*.16)+.43);
		float cloudy = runnel(UV2*.31+.7);
		mark = clamp(soil*1.15-.34+((thick-1.)*2.6+(slim-1.)*1.7)*upright+(cloudy-1.)*1.8,0.,1.)*mix(.55,1.,upright);
	}
	if (parts_on>0. && scan_size<=0. && (kind==0 || kind==1 || kind==4 || kind==7 || kind==8 || kind==13 || kind==20)) {
		// 색만 있던 쇠와 나무에 요철과 거칠기를 준다. 유약을 바른 타일은 물결이 옅게 일고 손자국과 물때 자리만 윤이 죽는다.
		bool glazed = kind==8 || kind==13;
		vec4 look = part_look(parts,kind==1 ? q+vec2(seed*7.13,seed*3.7) : spread+seed,kind==1 ? 1. : glazed ? 5. : 0.);
		look.xy *= mix(1.,.6,neat)*(glazed ? .8 : 1.);
		if (glazed) {
			float film = clamp((broad-.86)*1.6+(streak-1.)*1.1*upright,0.,1.);
			col *= 1.-.24*film;
			rough += .22*film;
			// 이음매를 타고 내린 땟물. 장마다 위쪽 모서리에서 시작해 옅어진다.
			float run = smoothstep(1.02,1.30,thin*.55+streak*.45)*upright;
			col *= mix(vec3(1.),vec3(.70,.66,.58),.6*run);
		}
		shine *= look.z;
		rough = clamp(rough+look.w,.18,.98);
		NORMAL_MAP = vec3(look.xy*.5+.5,1.);
		NORMAL_MAP_DEPTH = 1.;
	}
	if (kind==0 || kind==3 || kind==7 || kind==2 || kind==8 || kind==13) {
		// 턱이 없는 맨 벽에도 빗물이 흐른 길이 남고, 바닥에서 튄 흙이 무릎 높이까지 앉는다.
		float trail = (soft>0. || kind==8 || kind==13 ? .5 : 1.)*smoothstep(1.06,1.42,streak*.55+thin*.45)*(.45+.55*smoothstep(.8,1.25,broad))*(1.-.75*neat)*(kind==0 ? upright : 1.);
		float splash = (1.-smoothstep(.04,.62+.35*(broad-1.),UV2.y))*clamp(.35+(fine-.8)*1.1,0.,1.)*(kind==0 ? upright : 1.);
		col *= 1.-.34*trail;
		col = mix(col,vec3(dot(col,vec3(.36)))*vec3(.86,.78,.66)*.72,.60*splash);
		mark = max(mark,.5*trail);
	}
	mark *= 1.-.55*neat;
	col *= 1.-.52*smoothstep(0.,.75,mark);
	if (rust>0.) {
		float hot = clamp((soil-.52)*2.2+(thin-1.)*1.5+(fine-1.)*1.0,0.,1.)*rust;
		// 못 자리와 흠집의 작은 녹
		float chip = smoothstep(1.24,1.34,fine*.62+thin*.38+soil*.05)*rust;
		hot = max(hot,chip*.8);
		col = mix(col,pow(mix(vec3(.050,.022,.012),vec3(.17,.066,.026),clamp(fine-.4,0.,1.)),vec3(OUTPUT_IS_SRGB ? 1./2.2 : 1.)),hot*.85);
		rough = mix(rough,.95,hot);
		metal *= 1.-hot;
	}
	if (!FRONT_FACING) col *= .6;
	ALBEDO = col;
	ROUGHNESS = clamp(rough+.25*mark,.05,1.);
	METALLIC = metal;
	SPECULAR = shine;
}

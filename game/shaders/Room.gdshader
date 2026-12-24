shader_type spatial;
// 실내 재질. 빛은 tools/rooms 가 미리 재어 둔 그림 넷(낮빛·등·해·안전등)을 섞어 쓴다.
render_mode unshaded,fog_disabled,shadows_disabled;
#include "Room.gdshaderinc"
uniform int kind = 0;
uniform float gloss = .0;
uniform float blur = .3;
uniform sampler2D art : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D map_day : filter_linear,repeat_disable;
uniform sampler2D map_tube : filter_linear,repeat_disable;
uniform sampler2D map_sun : filter_linear,repeat_disable;
uniform sampler2D map_safe : filter_linear,repeat_disable;
uniform sampler2D map_way : filter_linear,repeat_disable;
uniform bool relit = false;        // 빛이 오는 쪽을 구운 방. 결의 기울기에 빛이 걸린다
varying vec3 spot;
varying vec3 facing;
varying vec3 tint;
varying float age;                // 낡은 정도. 꼭짓점 색의 알파를 뒤집은 값

void vertex() {
	spot = VERTEX;
	facing = NORMAL;
	tint = COLOR.rgb*COLOR.rgb;
	age = 1.-COLOR.a;
}

const float LOG_SPAN = 9.;
uniform vec3 range = vec3(1.6,1.6,1.);

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p-i;
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

float cloud(vec2 p) {
	return noise(p)*.55+noise(p*2.7+3.1)*.30+noise(p*7.3+8.7)*.15;
}

// 이음매. 멀어지면 저절로 옅어진다.
float seam(float x,float width) {
	float d = abs(fract(x+.5)-.5);
	float w = fwidth(x);
	return (1.-smoothstep(width,width+w*1.2,d))*clamp(width*3./max(w,1e-5),0.,1.);
}

// 칠한 벽의 오톨도톨한 결. 위에서 빛이 비스듬히 스친다고 보고 밝고 어두운 쪽을 가른다.
float relief(vec2 uv,float px,float size) {
	float show = clamp(1.7-px/size*2.2,0.,1.);
	if(show<=0.) return 0.;
	vec2 p = uv/size;
	return (noise(p)-noise(p+vec2(.22,.45)))*show;
}

// 빛 그림은 어두운 곳의 단계가 뭉개지지 않게 로그로 담았다(tools/rooms/make.py).
vec3 unpack(vec3 v,float top) {
	return (exp2(v*LOG_SPAN)-1.)/(exp2(LOG_SPAN)-1.)*top;
}

// 체육관 코트의 선. 얇은 판을 깔면 멀리서 한 화소보다 가늘어 점선으로 끊기므로 마루에 바로 칠한다.
// 화소가 선보다 넓으면 덮은 만큼만 섞는다. d 는 선 가운데까지 거리, px 는 화소의 폭.
uniform vec3 court = vec3(0.);     // 가운데 x, z, 배드민턴 코트 가운데까지 거리. 0 이면 선이 없다

float mark(float d,float px,float width) {
	float h = width*.5;
	return clamp((min(abs(d)+px*.5,h)-max(abs(d)-px*.5,-h))/px,0.,1.);
}

// 네모의 네 변
float frame(vec2 p,vec2 px,vec2 size,float width) {
	float a = mark(p.x-size.x,px.x,width)*step(p.y,size.y+width*.5);
	float b = mark(p.y-size.y,px.y,width)*step(p.x,size.x+width*.5);
	return max(a,b);
}

float ring(vec2 p,vec2 px,float radius) {
	float far = max(length(p),1e-4);
	return mark(far-radius,dot(abs(p)/far,px),.05);
}

vec3 painted(vec3 base,vec2 at,vec2 px,float wear) {
	// 코트는 앞뒤와 양옆이 같아 네 쪽을 한 쪽으로 접는다
	vec2 p = abs(at-court.xy);
	px = max(px,vec2(1e-4));
	// 농구
	float white = frame(p,px,vec2(11.1,6.75),.05);
	white = max(white,mark(p.x,px.x,.05)*step(p.y,6.75));
	white = max(white,ring(p,px,1.8));
	white = max(white,frame(vec2(abs(p.x-8.2),p.y),px,vec2(2.9,2.45),.05));
	white = max(white,ring(p-vec2(5.3,0.),px,1.8)*step(p.x,5.3));
	white = max(white,ring(p-vec2(9.9,0.),px,5.9)*step(p.x,9.386));
	white = max(white,mark(p.y-5.88,px.y,.05)*step(9.35,p.x)*step(p.x,11.1));
	// 배구와 배드민턴
	float gold = max(frame(p,px,vec2(9.,4.5),.05),mark(p.x-3.,px.x,.05)*step(p.y,4.5));
	vec2 q = vec2(abs(p.x-court.z),p.y);
	float green = frame(q,px,vec2(3.05,6.7),.04);
	green = max(green,mark(q.y-1.98,px.y,.04)*step(q.x,3.05));
	green = max(green,mark(q.x,px.x,.04)*step(1.98,q.y)*step(q.y,6.7));
	green = max(green,mark(q.x-2.59,px.x,.04)*step(q.y,6.7));
	base = mix(base,vec3(0.791,0.761,0.658),white*wear);
	base = mix(base,vec3(0.584,0.361,0.045),gold*wear);
	return mix(base,vec3(0.050,0.195,0.122),green*wear);
}

// 재질마다 다른 겉의 높낮이(m). 화소보다 잔 것은 미리 옅어진다.
float fine(vec2 p,float px,float size) {
	float show = clamp(1.4-px/size*2.4,0.,1.);
	return show>0. ? (noise(p/size)-.5)*size*show : 0.;
}

// 나무껍질의 비늘. x 로 길쭉한 조각마다 가운데가 높고(1) 갈라진 골은 0
float crust(vec2 uv) {
	vec2 q = uv*vec2(17.,74.);
	q.x += .5*mod(floor(q.y),2.);
	vec2 id = floor(q);
	float a = 9.;
	float b = 9.;
	for(int y=-1;y<=1;y++)
		for(int x=-1;x<=1;x++) {
			vec2 c = id+vec2(float(x),float(y));
			vec2 d = c+.18+.64*vec2(hash(c),hash(c+13.))-q;
			float far = dot(d,d);
			if(far<a) {
				b = a;
				a = far;
			} else if(far<b)
				b = far;
		}
	return smoothstep(.0,.62,sqrt(b)-sqrt(a));
}

float bumps(vec2 uv,float px) {
	if(kind==1 || kind==5 || kind==6 || kind==22) {
		float g = texture(grain,uv.yx*vec2(1.6,.55)).g;
		return g*.0010*clamp(1.5-px*260.,0.,1.);
	}
	if(kind==4 || kind==7 || kind==16 || kind==30)
		// 칠한 문과 벽은 미장한 벽보다 매끈하다
		return (fine(uv,px,.0055)*.10+fine(uv,px,.019)*.12+fine(uv+3.,px,.11)*.035)*(kind==7 ? .32 : kind==16 ? 1.3 : .85);
	if(kind==9 || kind==21)
		return fine(uv*vec2(1.,3.),px,.0022)*.3+fine(uv,px,.045)*.10;
	if(kind==10)
		return fine(uv,px,.0034)*.22;
	if(kind==17)
		return fine(uv,px,.006)*.30;
	if(kind==19 || kind==20)
		return fine(uv,px,.012)*.030+fine(uv,px,.06)*.003;
	if(kind==25)
		return fine(uv,px,.034)*.20+fine(uv,px,.011)*.15;
	if(kind==26)
		return (sin(uv.y*6.2832/.0078)*.00022)*clamp(1.5-px*330.,0.,1.)+fine(uv*vec2(1.,2.),px,.09)*.018;
	if(kind==18)
		return fine(uv,px,.05)*.05;
	if(kind==28)
		return crust(uv+(vec2(noise(uv*vec2(23.,60.)),noise(uv*vec2(23.,60.)+7.))-.5)*vec2(.02,.012))*.0045*clamp(1.4-px*70.,0.,1.)+fine(uv,px,.006)*.2;
	if(kind==29)
		return fine(uv,px,.004)*.12;
	return 0.;
}

// 달아오른 정도(0~1)를 빛깔로. 검붉은색에서 주황, 노랑으로 간다
vec3 heat(float hot) {
	return mix(vec3(.30,.022,.002),mix(vec3(.85,.17,.018),vec3(1.35,.74,.22),smoothstep(.45,1.,hot)),smoothstep(.05,.5,hot))*hot;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 base = tint;
	vec2 uv = UV;
	float shine = gloss;
	float metal = 0.;
	float soft = blur;
	float near = clamp(1.-fwidth(uv.x+uv.y)*90.,0.,1.);
	float px = max(length(dFdx(uv)),length(dFdy(uv)));
	float rise = 0.;                 // 이음매처럼 재질을 칠하며 정한 높낮이(m)
	vec2 tip = vec2(0.);             // 널마다 조금씩 다른 기울기
	if(kind==1 || kind==5 || kind==6 || kind==22) {
		// 나무. 마룻널은 폭 9cm, 길이는 널마다 다르다.
		vec2 q = uv;
		float tone = 1.;
		float gap = 0.;
		if(kind==5) {
			float row = floor(uv.y/.09);
			float shift = hash(vec2(row,3.))*1.82;
			float board = floor((uv.x+shift)/1.82);
			tone = .84+.30*hash(vec2(row,board));
			// 낡은 마루는 널마다 바랜 정도가 다르다
			tone *= 1.+age*1.1*(hash(vec2(row+9.,board*3.))-.5)*step(.004,age);
			gap = max(seam(uv.y/.09,.012),seam((uv.x+shift)/1.82,.0008));
			tip = (vec2(hash(vec2(row,board+5.)),hash(vec2(row+7.,board)))-.5)*.022;
			rise = -.0009*gap*clamp(1.4-px*300.,0.,1.);
			q += vec2(hash(vec2(board,row))*7.,row*.31);
		}
		float g = texture(grain,q.yx*vec2(1.6,.55)).g;
		tone *= mix(1.,.62+g*1.55,.62);
		base *= tone*(1.-.55*gap);
		shine *= .55+.6*g;
		// 닳은 자리. 사람이 앉고 걷는 곳은 칠이 옅다.
		float use = kind==5 ? noise(spot.xz*.9)*.6+noise(spot.xz*3.1)*.4 : noise(uv*vec2(5.,9.));
		float worn = smoothstep(.45,.85,use)*(kind==6 || kind==22 ? .5 : kind==5 ? .30 : .06);
		base = mix(base,vec3(dot(base,vec3(.4)))*vec3(1.25,1.12,.92),worn);
		soft += worn*.25;
		if(kind==5 && age>.004) {
			// 사람이 다닌 길. 칠이 닳아 옅고 매끈한 기가 없다
			float tread = age*(.55+.45*smoothstep(.25,.70,cloud(spot.xz*vec2(5.,3.))));
			base = mix(base,vec3(dot(base,vec3(.4,.42,.18)))*vec3(1.62,1.38,1.12),tread*.80);
			base *= 1.-tread*.35*smoothstep(.74,.88,noise(uv*vec2(5.,240.)))*clamp(1.5-px*220.,0.,1.);
			shine *= 1.-.65*tread;
			soft += .15*tread;
		}
		if(kind==5 && court.x>0. && n.y>.9 && spot.x>0.)
			base = painted(base,spot.xz,fwidth(spot.xz),1.-age*.55*smoothstep(.35,.75,cloud(spot.xz*vec2(9.,7.))));
		if(kind!=5 && age>.004) {
			// 결을 따라 긁힌 자국, 손때, 볕과 먼지에 바랜 잿빛
			base = mix(base,vec3(dot(base,vec3(.35,.45,.2)))*vec3(1.08,1.02,.92),age*(.25+.55*cloud(uv*vec2(2.1,7.))));
			base *= 1.-age*.45*smoothstep(.70,.86,noise(uv*vec2(7.,310.)))*clamp(1.5-px*260.,0.,1.);
			base *= 1.-age*.50*smoothstep(.40,.80,cloud(uv*vec2(3.3,8.)+5.));
			shine *= 1.-.6*age;
		}
		if(kind==22) {
			// 계산대: 컵이 남긴 둥근 자국과 닦다 생긴 잔줄
			for(int k=0;k<2;k++) {
				vec2 cell = spot.xz/(k==0 ? .23 : .31)+float(k)*7.3;
				vec2 id = floor(cell);
				float pick = hash(id+float(k)*13.);
				if(pick>.40) continue;
				vec2 q = (fract(cell)-.36-.28*vec2(hash(id+3.),hash(id+9.)))*(k==0 ? .23 : .31);
				float r = .027+.010*hash(id+21.);
				float turn = atan(q.y,q.x);
				float line = abs(length(q)-r);
				float ring = (1.-smoothstep(.0006,.0024+px,line))*smoothstep(.22,.52,noise(vec2(turn*1.7+pick*40.,pick*9.)));
				base = mix(base,pick<.22 ? base*vec3(.46,.40,.36) : base*1.45+.012,ring*.62);
				soft += ring*.15;
			}
			float swirl = noise(vec2(length(fract(spot.xz*1.7)-.5)*310.,3.));
			soft += .10*swirl*near;
		}
	} else if(kind==2) {
		// 비닐 바닥. 자잘한 얼룩무늬와 이어 붙인 자리
		float a = noise(uv*170.)-.5;
		base *= 1.+a*.30*near+(noise(uv*2.3)-.5)*.13;
		base *= 1.-.30*seam(uv.y/1.05+.2,.0022);
		if(age>.004) {
			// 신발이 오간 자리는 윤기가 죽고 검은 뒷굽 자국이 남는다
			base *= 1.-age*.15*smoothstep(.36,.74,cloud(uv*vec2(2.1,4.3)+3.));
			vec2 w = uv+vec2(noise(uv*2.3),noise(uv*2.3+5.))*.24;
			float mark = max(smoothstep(.86,.93,noise(w*vec2(9.,130.)))*smoothstep(.58,.74,noise(uv*2.3+2.)),smoothstep(.87,.94,noise(w.yx*vec2(10.,115.)+9.))*smoothstep(.60,.76,noise(uv*2.7+8.)));
			base *= 1.-age*.45*mark*clamp(1.5-px*62.,0.,1.);
			shine *= 1.-.55*age;
			soft += .22*age;
		}
	} else if(kind==3) {
		// 벌레 먹은 무늬의 흡음 천장판 91×45cm
		vec2 cell = uv/vec2(.91,.455);
		// 짧은 벌레 자국과 바늘구멍. 멀어지면 평균 밝기로 옅어진다.
		vec2 w = uv+vec2(noise(uv*38.),noise(uv*38.+9.))*.016;
		float worm = smoothstep(.73,.82,noise(w*vec2(235.,140.)));
		float pin = smoothstep(.80,.88,noise(uv*270.+4.));
		float show = clamp(1.6-px*165.,0.,1.);
		base *= 1.-mix(.05,.30*max(worm,pin*.8),show);
		base *= 1.+.16*relief(uv,px,.012);
		base *= .955+.09*hash(floor(cell));
		base *= 1.-.32*max(seam(cell.x,.0032),seam(cell.y,.0064));
		// 오래된 비 샌 자국 하나
		float leak = length((spot.xz-vec2(9.6,1.3))*vec2(1.,1.25))+.10*noise(spot.xz*5.);
		base = mix(base,base*vec3(.80,.70,.52),.55*smoothstep(.50,.42,leak)*(.35+.65*smoothstep(.30,.47,leak)));
	} else if(kind==4 || kind==7 || kind==30) {
		// 회벽과 페인트. 30 은 칠한 콘크리트 블록이다
		bool painted_wall = kind!=4;
		float a = noise(uv*1.3)*.6+noise(uv*4.1)*.4;
		base *= .965+.07*a;
		// 롤러로 바른 결. 가까이서는 좁쌀 같은 돌기, 조금 떨어지면 세로로 지나간 자국이 보인다.
		base *= 1.+(painted_wall ? .10 : .12)*relief(uv,px,.0055)+(painted_wall ? .06 : .07)*relief(uv,px,.017);
		base *= 1.+.030*(noise(uv*vec2(26.,1.1))-.5)*clamp(1.6-px*26.,0.,1.);
		if(painted_wall) {
			float chip = smoothstep(.80,.83,noise(uv*13.)*.7+noise(uv*47.)*.3+.10*smoothstep(.22,.0,spot.y));
			// 낡은 정도를 적은 벽은 상한 자리에만 칠이 벗겨진다
			base = mix(base,age>.004 ? vec3(.60,.54,.45) : vec3(.42,.38,.31),chip*.7*(age>.004 ? smoothstep(.30,.60,age) : 1.));
		}
		// 바닥 가까이 때가 탄다
		base *= 1.-.16*smoothstep(.45,.0,spot.y)*noise(uv*vec2(4.,2.));
		if(age>.004 && abs(n.y)>.5) {
			// 오래된 시멘트 바닥: 흙손 자국, 모래알, 얼룩, 실금
			float stain = cloud(uv*1.9+2.);
			base *= 1.-age*.42*smoothstep(.42,.78,stain);
			base *= 1.+age*.22*(cloud(uv*vec2(5.,17.))-.5);
			float grit = noise(uv*260.);
			base *= 1.+age*near*(.26*step(.80,grit)-.34*step(.84,noise(uv*190.+7.)));
			vec2 w = uv*1.15+vec2(noise(uv*6.),noise(uv*6.+4.))*.16;
			float line = abs(noise(w)-.5)/max(fwidth(noise(w)),1e-4);
			float crack = (1.-smoothstep(.6,1.8,line))*smoothstep(.52,.62,noise(uv*.9+11.))*clamp(1.3-px*150.,0.,1.);
			base *= 1.-age*.60*crack;
		} else if(age>.004) {
			// 손때와 흘러내린 자국. 많이 낡은 자리는 칠이 들떠 밑의 회벽이 드러난다.
			float smear = cloud(uv*vec2(3.7,2.3)+1.7);
			base *= mix(vec3(1.),vec3(.62,.57,.49),age*smoothstep(.34,.74,smear)*.75);
			base *= 1.-age*.20*smoothstep(.55,.85,noise(uv*vec2(23.,1.3)))*smoothstep(.3,.7,noise(uv*vec2(2.,1.)+9.));
			float edge_of = 1.12-.68*age;
			float c0 = cloud(uv*6.5+4.)*.80+noise(uv*61.)*.20;
			float c1 = cloud((uv+vec2(.0,.0035))*6.5+4.)*.80+noise((uv+vec2(.0,.0035))*61.)*.20;
			float bare = smoothstep(edge_of-.008,edge_of+.008+px*2.,c0);
			float lip = smoothstep(edge_of-.008,edge_of+.008+px*2.,c1);
			base = mix(base,(painted_wall ? vec3(.60,.54,.45) : vec3(.40,.37,.32))*(.80+.35*noise(uv*150.)*near+.10*a),bare*.88);
			base *= 1.-.55*clamp(bare-lip,0.,1.)*near+.30*clamp(lip-bare,0.,1.)*near;
		}
		if(kind==30) {
			// 블록 39×19cm. 줄눈은 들어가고, 칠이 그 속에 고여 더 어둡다
			vec2 q = uv+(vec2(noise(uv*31.),noise(uv*31.+5.))-.5)*.004;
			float row = floor(q.y/.20);
			vec2 cell = vec2(q.x/.40+.5*mod(row,2.),q.y/.20);
			float joint = max(seam(cell.x,.012),seam(cell.y,.024));
			base *= .90+.20*hash(floor(cell)+7.);
			base *= 1.-.42*joint;
			rise = -.0032*joint*clamp(1.4-px*90.,0.,1.);
		}
	} else if(kind==8) {
		base = texture(art,uv).rgb;
	} else if(kind==9) {
		// 천
		base *= .90+.20*noise(uv*vec2(420.,90.))*near;
		base *= .96+.08*noise(uv*6.);
	} else if(kind==10) {
		// 코르크·흙알 무늬
		base *= .72+.55*noise(uv*230.)*near+.28*(1.-near);
	} else if(kind==11) {
		// 인조석 물받이
		float a = noise(uv*160.);
		float b = noise(uv*95.+7.);
		base *= 1.+near*(.30*step(.72,a)-.38*step(.74,b));
		if(age>.004) {
			// 구석과 모서리에 낀 검은 때, 물 흘린 얼룩
			float film = cloud(uv*3.1+4.);
			base *= mix(vec3(1.),vec3(.60,.56,.49),age*smoothstep(.30,.72,film));
			base *= 1.-age*.22*smoothstep(.55,.62,cloud(uv*1.7+12.));
			shine *= 1.-.5*age;
			soft += .2*age;
		}
	} else if(kind==12) {
		vec2 cell = uv/.098;
		base *= .93+.13*hash(floor(cell));
		base = mix(base,vec3(.40,.39,.36),max(seam(cell.x,.02),seam(cell.y,.02))*.8);
	} else if(kind==13) {
		base *= .60+.75*noise(uv*21.)*(.6+.8*noise(uv*90.));
	} else if(kind==25) {
		// 돌담. 알갱이와 정으로 쫀 자국, 마른 이끼 얼룩. 낡음을 적은 만큼 이끼가 돌을 넘어 이어서 덮는다
		base *= .74+.52*cloud(uv*3.1+1.);
		base *= 1.+.34*relief(uv*vec2(1.,1.6),px,.034)+.26*relief(uv,px,.011);
		float grit = noise(uv*310.);
		base *= 1.+near*(.20*step(.76,grit)-.30*step(.80,noise(uv*230.+5.)));
		base = mix(base,vec3(.30,.31,.27),.45*smoothstep(.66,.74,cloud(uv*8.+20.)));
		float deep = cloud(spot.zy*vec2(5.1,6.3)+2.)*.75+noise(spot.zy*38.)*.25;
		float cover = smoothstep(.0,.11,age*1.10+(deep-.5)*1.25-.50);
		vec3 fur = mix(vec3(.034,.050,.016),vec3(.105,.135,.038),noise(uv*150.)*.6+noise(spot.zy*9.)*.4);
		base = mix(base,fur,cover*.92);
		base *= 1.-.30*smoothstep(.0,.5,cover)*(1.-smoothstep(.5,1.,cover));
	} else if(kind==26) {
		// 다다미. 골풀은 짧은 변을 따라 눕고, 날실이 지나는 자리마다 긴 변을 따라 골이 진다
		float show = clamp(1.5-px*330.,0.,1.);
		float groove = cos(uv.y*6.2832/.0078);
		base *= 1.+.13*groove*show;
		// 한 올마다 바랜 정도가 다르다
		float rush = noise(vec2(uv.x*620.,floor(uv.y/.0156)*3.7));
		base *= 1.+(rush-.5)*.30*clamp(1.5-px*900.,0.,1.);
		base *= .90+.20*noise(vec2(uv.x*46.,uv.y*2.1));
		base = mix(base,base*vec3(1.10,.96,.74),.55*smoothstep(.35,.75,cloud(uv*vec2(3.,1.7))));
		// 쓸리고 터진 올, 곰팡이가 핀 자리
		float frayed = smoothstep(.72,.90,noise(uv*vec2(230.,21.)))*smoothstep(.30,.75,age);
		base = mix(base,base*1.42,frayed*.5*show);
		float mold = smoothstep(.56,.70,cloud(spot.xz*4.3+7.))*smoothstep(.35,.80,age);
		base *= 1.-mold*vec3(.42,.36,.30);
	} else if(kind==27) {
		// 창호지. 닥 섬유가 비치고 물 먹은 자국에 테가 진다
		vec2 w = uv+vec2(noise(uv*9.),noise(uv*9.+4.))*.05;
		float fiber = smoothstep(.80,.95,noise(w*vec2(26.,190.)))+smoothstep(.82,.95,noise(w.yx*vec2(22.,170.)+5.));
		base *= .95+.08*cloud(uv*4.)+.0;
		base *= 1.-.10*fiber*clamp(1.5-px*160.,0.,1.);
		float wet = cloud(uv*2.1+spot.zx+3.);
		base *= mix(vec3(1.),vec3(.86,.76,.58),age*smoothstep(.50,.56,wet));
		base *= 1.-.22*age*(1.-smoothstep(.0,.03,abs(wet-.53)));
	} else if(kind==14) {
		// 지구본
		vec2 w = uv+vec2(noise(uv*26.),noise(uv*26.+6.))*.018;
		float land = noise(w*vec2(9.,11.))*.62+noise(w*27.)*.20+noise(w*71.)*.12+noise(w*180.)*.06;
		float shore = smoothstep(.500,.506+px,land);
		base *= 1.-.22*smoothstep(.41,.50,land)*(1.-shore);
		base = mix(base,mix(vec3(.52,.43,.24),vec3(.33,.42,.22),smoothstep(.3,.7,noise(w*19.))),shore);
		// 가는 해안선과 경위도
		base *= 1.-.45*shore*(1.-smoothstep(.506,.522,land));
		base *= 1.-.30*max(seam(uv.x/.0759,.008),seam(uv.y/.036,.014));
	} else if(kind==15) {
		// 실험대 상판. 긁히고 약품이 스민 검은 칠
		float a = noise(uv*vec2(7.,5.));
		base *= .85+.5*a*noise(uv*40.);
		soft += .22*a;
		if(age>.004) {
			// 유리와 돌에 긁힌 흰 줄, 약품이 번져 뿌옇게 뜬 자리, 닳아 옅어진 가장자리
			float show = clamp(1.5-px*240.,0.,1.);
			vec2 w = mat2(vec2(.94,.34),vec2(-.34,.94))*uv;
			float cut = max(smoothstep(.86,.95,noise(w*vec2(17.,460.))),smoothstep(.90,.97,noise(w.yx*vec2(14.,390.)+4.)))*show;
			float spill = cloud(uv*3.6+9.);
			float bloom = smoothstep(.50,.66,spill)*(.55+.45*smoothstep(.74,.60,spill));
			base = mix(base,vec3(.115,.118,.112),age*(.55*bloom+.30*smoothstep(.45,.75,cloud(uv*9.))));
			base = mix(base,vec3(.17,.17,.16),cut*age*.45);
			soft += age*(.16*bloom+.10);
			shine *= 1.-.18*age*bloom;
		}
	} else if(kind==16) {
		// 벽돌 21×6cm. 한 줄씩 반 장 어긋난다. 장마다 구운 빛이 다르고 모서리가 고르지 않다.
		vec2 q = uv+(vec2(noise(uv*43.),noise(uv*43.+5.))-.5)*.0055+(vec2(noise(uv*140.),noise(uv*140.+3.))-.5)*.0022;
		float row = floor(q.y/.07);
		vec2 cell = vec2(q.x/.22+.5*mod(row,2.)+.05*(hash(vec2(row,1.))-.5),q.y/.07);
		vec2 id = floor(cell);
		float joint = max(seam(cell.x,.022),seam(cell.y,.066));
		float dirt = clamp(dot(tint,vec3(.333))/.080,.06,1.3);
		float pick = hash(id+3.);
		base *= mix(vec3(.55,.60,.68),vec3(1.05,1.02,.95),pick);
		base = mix(base,base*vec3(.42,.44,.50),step(.86,hash(id+17.)));
		base *= .74+.52*cloud(uv*27.);
		float pit = smoothstep(.76,.86,noise(uv*120.+9.));
		base *= 1.-.40*pit*near;
		// 물기가 마르며 배어 나온 흰 소금기, 불에 그은 얼룩
		base = mix(base,vec3(.36,.34,.31)*dirt,.42*smoothstep(.60,.78,cloud(uv*3.1+5.))*smoothstep(.35,.7,noise(uv*37.)));
		base *= 1.-.45*age*smoothstep(.40,.75,cloud(uv*vec2(2.3,1.7)+8.));
		base = mix(base,vec3(.105,.096,.084)*dirt*(.60+.75*noise(uv*170.)),joint*.92);
		rise = (-.0045*joint-.0012*pit)*clamp(1.4-px*150.,0.,1.);
	} else if(kind==17) {
		// 마대. 굵기가 고르지 않은 올이 5mm 간격으로 엇갈린다. 멀어지면 올은 옅어지고 굵은 올의 줄만 남는다.
		vec2 q = uv+vec2(noise(uv*vec2(9.,30.)),noise(uv*vec2(30.,9.)+5.))*.0035;
		vec2 cell = q/.005;
		vec2 id = floor(cell);
		vec2 f = fract(cell)-.5;
		float warp = mod(id.x+id.y,2.);
		float across = mix(f.y,f.x,warp);
		float along = mix(f.x,f.y,warp);
		float yarn = (1.-smoothstep(.22,.52,abs(across)+.10*hash(id)))*(1.-.45*smoothstep(.20,.50,abs(along)));
		float show = clamp(1.5-px/.005*1.6,0.,1.);
		base *= mix(1.,.46+.78*yarn,show);
		float slub = noise(q*vec2(120.,5.))*.5+noise(q*vec2(5.,120.)+3.)*.5;
		base *= .62+.76*slub;
		// 쓸려 바랜 자리와 손때
		base *= .84+.32*noise(uv*vec2(7.,5.)+1.);
	} else if(kind==21) {
		// 두꺼운 면 천. 올이 가로세로로 촘촘하고 접힌 데가 바랜다.
		vec2 cell = uv/.0024;
		float show = clamp(1.5-px/.0024*1.5,0.,1.);
		float weave = sin(cell.x*6.2832)*sin(cell.y*6.2832);
		base *= 1.+.16*weave*show;
		base *= .92+.16*(noise(uv*vec2(240.,14.))*.5+noise(uv*vec2(14.,240.))*.5);
		base *= .92+.16*cloud(uv*5.);
		base = mix(base,base*vec3(.58,.50,.42),age*smoothstep(.54,.72,cloud(uv*7.+3.)));
	} else if(kind==18) {
		// 골판지. 속골이 비치는 가는 줄, 쓸린 자리, 물 먹은 자국
		float flute = sin(uv.x*6.2832/.0065);
		base *= 1.+.055*flute*clamp(1.6-px*420.,0.,1.);
		base *= .90+.20*cloud(uv*4.3);
		float rub = smoothstep(.66,.84,noise(uv*vec2(19.,130.))*.6+noise(uv*vec2(140.,16.)+3.)*.4);
		base = mix(base,base*1.25+.035,rub*(.10+.40*age));
		float wet = cloud(uv*2.3+6.);
		base *= mix(vec3(1.),vec3(.66,.58,.48),age*smoothstep(.50,.56,wet));
		base *= 1.-age*.35*smoothstep(.52,.80,cloud(uv*9.+2.));
	} else if(kind==31) {
		// 오래 연기를 쐰 벽널. 폭 15cm, 널마다 빛깔이 다르고 못 머리에서 녹물이 흐른다
		float row = floor(uv.y/.15);
		float shift = hash(vec2(row,3.))*2.73;
		float board = floor((uv.x+shift)/2.73);
		vec2 id = vec2(row,board);
		float gap = max(seam(uv.y/.15,.014),seam((uv.x+shift)/2.73,.0009));
		vec2 q = uv+vec2(hash(id.yx)*7.,row*.31);
		float g = texture(grain,q.yx*vec2(1.6,.55)).g;
		base *= mix(1.,.52+g*1.8,.8)*(.62+.62*hash(id+2.));
		base = mix(base,vec3(dot(base,vec3(.35,.45,.2)))*vec3(1.04,1.,.94),.25+.55*hash(id+21.));
		vec2 knot = vec2(fract((uv.x+shift)/.91+hash(id))-.5,(fract(uv.y/.15)-.25-.5*hash(id+31.)))*vec2(.91,.15);
		float eye_far = length(knot*vec2(.7,1.))+(noise(uv*90.)-.5)*.004;
		base *= 1.-.62*(1.-smoothstep(.007,.015,eye_far))*step(.45,hash(id+41.));
		base *= 1.-.45*smoothstep(.72,.86,noise(uv*vec2(5.,260.)))*clamp(1.5-px*240.,0.,1.);
		// 널 위쪽에 앉은 그을음과 세로로 흘러내린 물자국
		float film = .55*smoothstep(.35,.75,cloud(uv*vec2(1.4,1.1)+3.))+.35*fract(uv.y/.15)*cloud(uv*vec2(3.,2.)+8.);
		float drip = smoothstep(.56,.80,noise(vec2(uv.x*11.,uv.y*.7)))*smoothstep(.30,.62,cloud(uv*vec2(1.9,.6)));
		base *= 1.-.62*film;
		base = mix(base,base*vec3(.52,.47,.43),drip*.75);
		vec2 nail = vec2(fract((uv.x+shift)/.91)-.5,fract(uv.y/.15)-.5);
		nail = vec2(nail.x*.91,(abs(nail.y)-.30)*.15);
		float head = 1.-smoothstep(.0026,.0036+px,length(nail));
		float weep = (1.-smoothstep(.002,.007,abs(nail.x)))*smoothstep(-.055,-.002,(fract(uv.y/.15)-.80)*.15)*step(fract(uv.y/.15),.80);
		base = mix(base,vec3(.10,.045,.022),clamp(weep*.55+head*.9,0.,1.)*clamp(1.6-px*260.,0.,1.));
		base *= 1.-.80*gap;
		rise = -.0035*gap*clamp(1.4-px*200.,0.,1.);
		soft += .15;
	} else if(kind==28) {
		// 나무껍질. uv.x 는 나무를 따라, uv.y 는 둘레를 따라 m. 세로로 갈라진 골 사이에 비늘 같은 등이 선다
		vec2 q = uv+(vec2(noise(uv*vec2(23.,60.)),noise(uv*vec2(23.,60.)+7.))-.5)*vec2(.02,.012);
		float ridge = crust(q);
		float show = clamp(1.4-px*70.,0.,1.);
		base *= mix(.78,.42+.62*ridge+.20*noise(uv*vec2(40.,210.)),show);
		base *= .70+.60*cloud(uv*vec2(9.,26.));
		base = mix(base,vec3(dot(base,vec3(.35,.45,.2)))*vec3(1.10,1.06,.96)*1.2,.65*smoothstep(.45,.70,cloud(uv*vec2(6.,9.)+4.)));
		base = mix(base,vec3(.17,.10,.055),.45*smoothstep(.72,.80,noise(uv*vec2(7.,19.)+9.)));
	} else if(kind==29) {
		// 톱으로 자른 마구리. uv 는 나무 고갱이에서 잰 m. 나이테와 말라 터진 금
		float far = length(uv);
		float turn = atan(uv.y,uv.x);
		float year = (far+(noise(uv*17.+tint.rg*40.)-.5)*.012)/.0052;
		base *= 1.+.24*sin(year*6.2832)*clamp(1.4-px/.0052*2.2,0.,1.);
		base = mix(base*vec3(.70,.56,.44),base,smoothstep(.006,.034,far+(noise(uv*40.)-.5)*.012));
		float split = abs(noise(vec2(turn*2.4+tint.r*90.,2.+far*4.))-.5);
		base *= 1.-.80*(1.-smoothstep(.0,.020+px*4.,split*(.25+far*14.)))*smoothstep(.004,.02,far)*smoothstep(.42,.60,noise(vec2(turn*1.3+tint.g*70.,4.)));
		base = mix(base,vec3(dot(base,vec3(.35,.45,.2)))*vec3(1.02,.97,.88),.25+.6*noise(tint.rg*300.+uv*9.));
		base *= .86+.28*cloud(uv*31.+tint.g*50.);
		base *= 1.+.12*sin((uv.x*.8+uv.y*.6)*900.)*clamp(1.4-px*900.,0.,1.);
		base *= 1.-age*.45*smoothstep(.40,.70,cloud(uv*23.+7.));
	} else if(kind==19) {
		// 맨 쇠: 잔 긁힘, 손자국과 그은 얼룩, 녹
		metal = 1.;
		float cut = max(smoothstep(.80,.93,noise(uv*vec2(720.,9.))),smoothstep(.82,.94,noise(uv*vec2(11.,640.)+5.)))*clamp(1.5-px*300.,0.,1.);
		float film = cloud(uv*8.+3.);
		base *= .88+.18*noise(uv*vec2(210.,5.));
		base *= mix(vec3(1.),vec3(.44,.38,.31),smoothstep(.36,.76,film)*(.25+.65*age));
		base = mix(base,base*1.7+.03,cut*.45);
		soft += .22*film;
		// 녹은 옅게 번진 자리 안에 짙은 점으로 핀다
		float bloom = cloud(uv*13.+8.);
		float rust = max(.55*smoothstep(.98-.46*age,1.20-.46*age,bloom+.10*noise(uv*60.)),smoothstep(1.16-.46*age,1.24-.46*age,bloom*.8+.42*noise(uv*150.)));
		base = mix(base,vec3(.19,.10,.05)*(.6+.8*noise(uv*170.)),rust);
		metal *= 1.-rust;
	} else if(kind==20) {
		// 칠한 쇠: 기름때가 앉고 모서리부터 까져 검은 쇠가 드러난다
		float film = cloud(uv*vec2(6.,4.)+2.);
		base *= .90+.16*noise(uv*3.1);
		base *= mix(vec3(1.),vec3(.42,.36,.28),age*smoothstep(.38,.74,film));
		soft += .30*age*film;
		float bare = smoothstep(1.03-.40*age,1.05-.40*age+px,cloud(uv*11.+6.)*.82+noise(uv*95.)*.18);
		base = mix(base,vec3(.12,.105,.09)*(.7+.7*noise(uv*140.)),bare);
		shine *= 1.-.55*bare;
		float cut = smoothstep(.86,.95,noise(uv*vec2(12.,560.)))*clamp(1.5-px*300.,0.,1.);
		base = mix(base,base*1.6+.02,cut*.6*age);
	}
	vec3 flat_n = n;
	float slope = 1.;
	if(relit) {
		float lift = bumps(uv,px)+rise;
		vec3 sx = dFdx(spot);
		vec3 sy = dFdy(spot);
		vec3 r1 = cross(sy,n);
		float det = dot(sx,r1);
		vec3 grad = sign(det)*(dFdx(lift)*r1+dFdy(lift)*cross(n,sx));
		// 비스듬히 보는 먼 면에서는 기울기가 튄다
		grad *= min(1.,.55*abs(det)/max(length(grad),1e-12));
		n = normalize(abs(det)*n-grad);
		vec3 way = texture(map_way,UV2).rgb*2.-1.;
		slope = clamp(max(dot(n,way),0.)/max(dot(flat_n,way),.12),.35,1.9);
		// 손이 닿고 먼지가 앉은 자리마다 윤기가 다르다
		float film = cloud(uv*vec2(4.3,5.1)+spot.yz*.7);
		soft += .06*smoothstep(.42,.75,film)*(1.-metal*.5);
		shine *= 1.-.22*smoothstep(.45,.80,film);
	}
	vec4 lamp = lamps(spot);
	vec2 at = UV2;
	vec3 d = texture(map_day,at).rgb;
	vec3 t = texture(map_tube,at).rgb;
	vec3 s = texture(map_sun,at).rgb;
	d = unpack(d,range.x);
	t = unpack(t,range.y);
	s *= s;
	float r = unpack(texture(map_safe,at).rrr,range.z).r;
	// 옆에서 거의 모서리로 보이는 세로 면(창 옆면 따위)은 한 화소보다 가늘어 볕이 흰 점선으로 끊긴다. 그만큼 눕혀 볼 때만 볕을 뺀다.
	float lean = abs(dot(normalize(spot-eye),n));
	s *= mix(smoothstep(.01,.06,lean),1.,smoothstep(.3,.7,abs(n.y)));
	vec3 light = (d*day+t*tube*lamp.x+r*safe)*slope+s*sun;
	vec3 color = base*light;
	// 한 화소보다 가는 모서리는 비침을 끈다. 켜 두면 멀리서 흰 점선으로 끊어져 보인다.
	shine *= 1.-smoothstep(.12,.55,length(fwidth(facing)));
	// 난간처럼 가는 나무 막대에는 등과 창이 흰 점 두어 개로만 비쳐 흠처럼 보인다
	if(!probed && metal<.5)
		shine *= 1.-smoothstep(16.,30.,length(fwidth(facing))/max(px,1e-5));
	shine *= glint;
	if(shine>.001) {
		vec3 look = normalize(spot-eye);
		// 칠한 벽의 잔 굴곡은 비침을 흩뜨릴 뿐 반짝이는 알갱이가 되지 않는다
		bool coat = relit && (kind==4 || kind==7 || kind==16 || kind==30);
		vec3 m = coat ? normalize(mix(flat_n,n,.22)) : n;
		if(coat)
			soft += .10;
		if(kind==5 || kind==2)
			m = normalize(n+vec3(noise(spot.xz*2.7)-.5,0.,noise(spot.zx*2.7+4.)-.5)*.009);
		if(relit && kind==5)
			m = normalize(m+vec3(tip.x,0.,tip.y));
		vec3 ray = reflect(look,m);
		float edge = pow(1.-clamp(-dot(look,m),0.,1.),5.);
		// 마루가 아니면 비스듬히 볼 때 번쩍이는 정도를 눌러 둔다. 가는 막대와 문틀 가장자리에 흰 점이 튀지 않는다.
		if(kind!=5 && kind!=2)
			edge = min(edge,probed ? .62 : .16);
		// 거친 면은 비스듬히 봐도 거울이 되지 않는다
		if(probed)
			edge *= 1.-.60*smoothstep(.12,.50,soft);
		// 어두운 틈에서는 비침도 죽는다.
		float open = smoothstep(.0,.05,dot(d+t+s,vec3(.33))+r);
		vec3 seen = mirror(spot,ray,soft);
		// 개수대 안처럼 제 벽이 비치는 쇠는 큐브맵의 먼 마루 대신 고른 방 빛을 받는다. 지학실에서만이고 옆 암실은 붉은 등만 비친다
		if(probed && !shop && spot.z<zone.y && spot.x<zone.x+.06)
			seen = max(seen,(day*.085+tube*lamps(spot).x*.095)*metal);
		seen *= open*shine;
		color = color*(1.-.62*metal)+seen*mix(vec3(.045+.75*edge),base*1.9+.10*edge,metal);
	}
	if(kind==23) {
		// 숯과 타는 장작. 검은 겉이 갈라진 사이로 속이 달아오른다
		float hot = cloud(uv*vec2(15.,11.)+3.)+.05*sin(TIME*1.1+spot.x*23.)*sin(TIME*.7+spot.z*31.);
		float split = 1.-smoothstep(.0,.10,abs(noise(uv*vec2(34.,19.)+hot)-.5));
		hot = clamp(smoothstep(.50,.86,hot)+.45*split*smoothstep(.34,.58,hot),0.,1.);
		color = color*.07+heat(hot)*safe.r*.52;
	} else if(kind==24) {
		// 아궁이 안쪽 벽 앞의 불길. uv 는 m, 밑에서 0
		float rise = TIME*.55;
		float sway = (noise(vec2(uv.y*7.-rise*5.,2.))-.5)*.10*uv.y/.3;
		float tongue = cloud(vec2((uv.x+sway)*13.,uv.y*6.-rise*3.));
		float tall = .16+.20*noise(vec2(uv.x*7.,rise*1.3));
		float burn = clamp(tongue*1.5+.25-uv.y/tall,0.,1.);
		color = color*.35+heat(burn)*safe.r*.55;
	}
	ALBEDO = color*gain;
}

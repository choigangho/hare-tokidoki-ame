// 창에서 움직이는 것. 밤에 비치는 텔레비전 불빛과 지나가는 사람, 비 오는 날 유리에 맺혀 흐르는 물방울이다.
// 창마다 seed 가 달라 때와 모양이 어긋난다. 마감(Finish.gd)은 시각을 읽는 셰이더를 거르므로 시각은 여기서 이름을 바꿔 넘긴다.
#define PANE_NOW TIME
// 마감을 입으면 비와 지붕을 그쪽에서 읽는다. 입지 않은 유리는 지붕이 없는 것으로 친다.
#ifndef BOUNCED
global uniform vec4 wx_wet;
#endif

float pane_hash(vec2 p) {
	p = fract(p*vec2(.1031,.1130));
	p += dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x*43.7);
}

// 유리가 비를 맞는 몫. 얕은 처마 밑에는 바람에 들이친 비만 조금 닿고, 상점가처럼 깊은 지붕 밑은 마른다.
float pane_open(vec3 place,vec3 norm) {
#ifdef BOUNCED
	float deep = finish_open(place+norm*2.4,norm,1.);
	return deep<=0. ? 0. : mix(.3,1.,finish_open(place+norm*.45,norm,0.));
#else
	return 1.;
#endif
}

// 맺힌 방울 한 겹. 방울 가운데에서 잰 방향(xy)과 방울이 덮은 몫(z)
vec3 pane_beads(vec2 p,float cell,float many,float now,float seed) {
	// 줄이 맞아 보이지 않게 칸을 세로줄마다 어긋나게 놓는다.
	p.y += cell*pane_hash(vec2(floor(p.x/cell),seed*97.));
	vec2 id = floor(p/cell);
	vec2 mark = id+floor(seed*251.)*vec2(7.,13.);
	float kind = pane_hash(mark);
	// 맺혀서 커지다가 이웃과 합쳐져 사라지고 다른 크기로 다시 맺힌다.
	float beat = now*mix(.02,.07,pane_hash(mark+5.7))+kind;
	float age = fract(beat);
	mark += floor(beat)*3.1;
	if (pane_hash(mark+2.3)>many) return vec3(0.);
	float r = cell*mix(.09,.27,pow(pane_hash(mark+9.1),1.6))*smoothstep(0.,.35,age)*(1.-smoothstep(.96,1.,age));
	vec2 middle = (id+.5+(vec2(pane_hash(mark+1.3),pane_hash(mark+4.9))-.5)*.46)*cell;
	vec2 d = (p-middle)/max(r,1e-5)*vec2(1.,.9);
	return vec3(d,1.-smoothstep(.72,1.,length(d)));
}

// 유리 위의 물. p 는 유리의 왼쪽 위에서 잰 자리(m, 아래가 +), pour 는 흐르는 줄기, held 는 맺힌 방울의 양
vec3 pane_water(vec2 p,float pour,float held,float now,float seed) {
	vec3 wet = pane_beads(p,.036,held*.8,now,seed);
	vec3 fine = pane_beads(mat2(vec2(.94,.34),vec2(-.34,.94))*p+.37,.0125,held*.8,now,seed+.31);
	if (fine.z>wet.z) wet = fine;
	const float WIDE = .078;
	const float LONG = 1.25;
	float lane = floor(p.x/WIDE);
	float h = pane_hash(vec2(lane,floor(seed*255.)));
	// 멈칫거리다 미끄러진다.
	float slide = now*mix(.07,.19,fract(h*17.3))+h*9.;
	slide += .11*sin(slide*9.+h*20.);
	float at = p.y/LONG-slide;
	if (pane_hash(vec2(lane+31.,floor(at)))<pour) {
		float x = mod(p.x,WIDE)-WIDE*(.5+.22*(fract(h*51.)-.5))-.006*sin(p.y*mix(7.,15.,fract(h*3.3))+h*30.)-.003*sin(p.y*mix(29.,47.,fract(h*5.9))+h*9.)-.0014*sin(p.y*113.+h*4.);
		float back = (fract(at)-.8)*LONG;
		float r = mix(.0058,.0095,fract(h*7.7));
		// 지나간 자리에는 가는 물길이 남고 맺힌 방울은 쓸려 나간다.
		float left = step(back,0.)*smoothstep(-.72,-.03,back);
		wet.z *= 1.-step(abs(x),r*1.3)*step(back,0.)*smoothstep(-.9,-.5,back);
		float thin = r*(.30+.34*left)*(.75+.35*sin(p.y*140.+h*40.));
		vec3 trail = vec3(x/thin,0.,(1.-smoothstep(.6,1.,abs(x)/thin))*smoothstep(.12,.45,left-.55*pane_hash(vec2(floor(p.y/.011),lane))));
		if (trail.z>wet.z) wet = trail;
		vec2 d = vec2(x,back<0. ? back*.62 : back)/r;
		float head = 1.-smoothstep(.75,1.,length(d));
		if (head>wet.z) wet = vec3(d,head);
	}
	return wet;
}

// 방 등의 빛깔. 백열등 빛, 조금 누런 흰빛, 푸르스름한 형광등이 섞인다. world/Air.gd 의 bulb 와 같아야 한다.
vec3 pane_bulb(float seed) {
	float pick = fract(seed*157.3);
	if (pick<.42) return mix(vec3(1.,.50,.19),vec3(1.,.62,.31),fract(seed*59.17));
	return pick<.76 ? vec3(.98,.80,.58) : vec3(.80,.90,.93);
}

// 텔레비전 불빛. 장면이 바뀔 때마다 밝기와 빛깔이 뚝뚝 바뀐다.
vec3 pane_screen(float now,float seed) {
	float shot = floor(now*.42+seed*71.);
	float cut = floor(now*1.15+.4*sin(now*.7+seed*40.)+seed*53.);
	float level = mix(.30,1.,pane_hash(vec2(shot,seed*91.)))*mix(.68,1.,pane_hash(vec2(cut,seed*37.)));
	level *= .95+.05*sin(now*11.+seed*60.);
	return mix(vec3(.34,.50,.92),vec3(.80,.78,.86),pane_hash(vec2(shot,seed*13.+4.)))*level;
}

// 방 안을 지나가는 사람. m 은 창 가운데에서 잰 가로와 바닥에서 잰 높이(m). 드리운 그림자의 짙기를 돌려준다.
float pane_person(vec2 m,float half_wide,float now,float seed) {
	float every = mix(38.,95.,fract(seed*43.7));
	float beat = now/every+fract(seed*83.1);
	vec2 turn = vec2(floor(beat),floor(seed*255.));
	if (pane_hash(turn)>.8) return 0.;
	float t = fract(beat)*every;
	float pace = mix(.55,.85,pane_hash(turn+1.7));
	float edge = half_wide+.45;
	// 셋에 하나는 창가에 잠깐 멈춰 선다.
	float spot = (pane_hash(turn+6.1)-.5)*half_wide;
	float halt = pane_hash(turn+3.3)<.34 ? mix(4.,9.,pane_hash(turn+8.2)) : 0.;
	float reach = (edge+spot)/pace;
	float x = t<reach ? pace*t-edge : t<reach+halt ? spot : spot+pace*(t-reach-halt);
	if (x>edge) return 0.;
	bool still = t>reach && t<reach+halt;
	if (still) x += .018*sin(t*1.3);
	m.x = pane_hash(turn+2.9)<.5 ? m.x-x : -m.x-x;
	float tall = mix(1.48,1.72,fract(seed*29.9))+(still ? 0. : .018*abs(sin(t*5.2)));
	float soft = mix(.022,.060,pane_hash(turn+7.4));
	// 걸을 때는 몸이 조금 앞으로 기운다.
	if (!still) m.x -= (m.y-1.)*.05;
	vec2 face = vec2(m.x-(still ? 0. : .025),m.y-tall+.115);
	float head = (length(face/vec2(.098,.122))-1.)*.11;
	float girth = (still ? .215 : .175)-(still ? .055 : .035)*smoothstep(tall-.38,tall-.62,m.y)+.03*smoothstep(tall-.66,tall-.90,m.y);
	float top = tall-.215;
	// 어깨는 목에서 비스듬히 내려온다.
	girth -= .085*smoothstep(top-.13,top-.01,m.y);
	vec2 trunk = vec2(abs(m.x)-girth+.085,m.y-top+.085);
	float body = length(max(trunk,0.))+min(max(trunk.x,trunk.y),0.)-.085;
	float neck = max(abs(m.x)-.058,abs(m.y-tall+.23)-.06);
	return 1.-smoothstep(-soft,soft,min(head,min(body,neck)));
}

// 같은 방이라도 집마다 벽지와 장판의 빛깔이 조금 다르다. 먼 창의 그림(Window)과 가까운 창의 모형(Curtain)이 함께 쓴다.
vec3 pane_cast(float seed) {
	return mix(vec3(1.10,.98,.86),vec3(.90,1.,1.08),fract(seed*127.1))*mix(.72,1.12,fract(seed*71.3));
}

// 볕이 드는 바깥에 견주면 방은 어둡고 푸르스름하다. 떨어져 보면 하늘이 비쳐 안이 묻히고 다가서면 드러난다.
vec3 pane_day(vec3 seen,float seed,float dist) {
	seen = mix(vec3(dot(seen,vec3(.3,.59,.11))),seen,.72)*vec3(.90,1.,1.10);
	return seen*mix(1.,.48,smoothstep(4.,17.,dist))*mix(.62,1.12,fract(seed*53.9));
}

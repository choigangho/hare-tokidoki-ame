shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled;
// 큰 유리벽에 건너편 비탈 마을과 하늘이 비친 모습(N295 H180). 보는 자리에 따라 비치는 곳이 달라진다.
// 60 m 앞에 세운 비탈 그림 한 장을 되비춘 것이라 실제 집 자리와는 다르다.
uniform vec3 along = vec3(1.,0.,0.);
uniform vec3 outward = vec3(0.,0.,1.);
uniform vec3 corner = vec3(0.);
uniform float bay = 1.6;
uniform vec2 bare = vec2(3.05,4.62);
varying vec3 at;

float dice(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1.,0.)),f.x),mix(dice(i+vec2(0.,1.)),dice(i+vec2(1.,1.)),f.x),f.y);
}
float inside(float v,float low,float high,float soft) {
	return smoothstep(low-soft,low+soft,v)*(1.-smoothstep(high-soft,high+soft,v));
}

// 비탈에 층층이 앉은 집들. p는 가로 자리와 높이(m)
vec3 town(vec2 p,vec2 soft) {
	float leaf = cloud(p*vec2(.55,.7))*.35+cloud(p*vec2(2.1,2.6))*.35+cloud(p*vec2(7.3,8.1))*.30;
	vec3 bush = mix(vec3(.030,.023,.013),vec3(.170,.110,.052),smoothstep(.28,.72,leaf));
	float ridge = 19.5+3.6*cloud(vec2(p.x*.06,1.))+1.1*cloud(vec2(p.x*.6,4.));
	vec3 above = mix(vec3(.62,.70,.78),vec3(.30,.44,.64),smoothstep(19.,52.,p.y));
	above = mix(above,vec3(.80,.82,.84),smoothstep(.52,.80,cloud(p*vec2(.05,.10)))*.7);
	float open = smoothstep(ridge-.3-soft.y,ridge+.3+soft.y,p.y);
	vec3 col = bush;
	// 뒤에서 앞으로 겹쳐 그린다.
	for (int k = 8; k>=0; k--) {
		float row = float(k);
		float wide = mix(11.2,7.4,row/8.);
		// 집 사이 간격이 고르면 유리 칸마다 같은 그림이 되풀이돼 보인다.
		float x = p.x/wide+row*.37+.30*sin(p.x*.071+row*2.3);
		float id = floor(x);
		float who = dice(vec2(id,row*7.3));
		float foot = 2.6+row*2.55+who*1.2;
		float tall = 1.9+1.3*dice(vec2(id+3.1,row));
		vec2 q = vec2((fract(x)-.5)*wide,p.y-foot);
		float half_w = wide*(.25+.17*dice(vec2(id,row+9.)));
		// 나무가 덮은 자리는 집이 없고 집은 몇 채씩 모여 있다.
		float there = step(.05+.42*smoothstep(.45,.72,cloud(vec2(id*wide*.047+row*.6,row*.45+3.))),who);
		float pale = step(.70,dice(vec2(id+1.7,row*3.1)));
		vec3 wall = mix(vec3(.13,.092,.060),vec3(.40,.36,.30),pale);
		wall *= .75+.4*cloud(p*vec2(1.3,.5));
		// 처마 밑 그늘
		wall *= 1.-.55*smoothstep(tall-.75,tall-.15,q.y);
		float body = inside(q.x,-half_w,half_w,.04+soft.x)*inside(q.y,-1.,tall,.04+soft.y);
		// 창
		vec2 pane = vec2(abs(fract(q.x/1.9+who)-.5),abs(q.y-tall*.48));
		float hole = (1.-smoothstep(.27,.31+soft.x,pane.x))*(1.-smoothstep(.36,.42+soft.y,pane.y))*step(abs(q.x),half_w-.4);
		wall = mix(wall,vec3(.035,.033,.032),hole*.92);
		col = mix(col,wall,body*there);
		float roof_y = (q.y-tall)/(1.05+.35*pale);
		float slope = half_w+.75-roof_y*1.5;
		float roof = step(0.,roof_y)*(1.-smoothstep(slope-.05-soft.x,slope+.05+soft.x,abs(q.x)))*(1.-smoothstep(.97-soft.y,1.03+soft.y,roof_y));
		vec3 tile = mix(vec3(.050,.047,.046),vec3(.125,.088,.062),dice(vec2(id,row+2.)));
		tile *= mix(.75+.5*step(.5,fract(q.y*3.2)),1.,smoothstep(.05,.2,soft.y))+.5*smoothstep(.90,.97,roof_y);
		col = mix(col,tile,roof*there);
		// 집 발치를 가리는 덤불
		float hedge = smoothstep(.50,.62,cloud(p*vec2(1.7,2.1)+vec2(row*5.,0.))*.5+cloud(p*vec2(5.1,5.7)+vec2(0.,row))*.3+.42-q.y*.42);
		col = mix(col,bush*1.05,hedge);
	}
	// 비탈 밑의 흰 난간 담과 길
	col = mix(col,vec3(.42,.40,.37)*(.8+.3*cloud(p*1.4)),inside(p.y,1.9,2.5,.05+soft.y));
	col = mix(col,vec3(.10,.097,.094),1.-smoothstep(1.75-soft.y,1.85+soft.y,p.y));
	// 두꺼운 유리에 비친 것이라 짙고 옅은 차이가 눌리고 먼지 빛이 섞인다.
	float tone = dot(col,vec3(.30,.59,.11));
	col = mix(vec3(.060,.057,.054),mix(vec3(tone),col,.55),.50);
	return mix(col,above,open);
}

void vertex() { at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }

void fragment() {
	vec3 look = normalize(at-CAMERA_POSITION_WORLD);
	vec2 here = vec2(dot(at-corner,along),at.y-corner.y);
	// 유리는 칸마다 아주 조금씩 다르게 끼워져 비친 모습이 이음에서 어긋난다.
	vec2 cell = vec2(floor(here.x/bay),step(bare.x,here.y)+step(bare.y,here.y));
	vec3 way = outward;
	way += along*(dice(cell)-.5)*.007+vec3(0.,(dice(cell+7.)-.5)*.006,0.);
	way += along*.0016*sin(here.y*4.1+cell.x)+vec3(0.,.0014*sin(here.x*5.3),0.);
	way = normalize(way);
	vec3 far = reflect(look,way);
	float ahead = max(dot(far,outward),.10);
	vec2 p = here+vec2(dot(far,along),far.y)*(60./ahead);
	vec2 soft = clamp(fwidth(p)*1.4+.10,vec2(.12),vec2(1.4));
	vec3 seen = town(p,soft);
	float edge = 1.-clamp(-dot(look,way),0.,1.);
	float gloss = .15+.70*pow(edge,3.);
	// 가리개가 없는 가운데 단은 속이 어두워 거울처럼 또렷하다.
	float mirror = inside(here.y,bare.x,bare.y,.02);
	ALBEDO = vec3(0.);
	EMISSION = seen*mix(.85,1.,mirror);
	ALPHA = clamp(mix(gloss,.78,mirror),0.,.95);
	ROUGHNESS = .06;
	SPECULAR = .5;
}

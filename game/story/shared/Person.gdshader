shader_type spatial;
render_mode cull_disabled;
// 새 게임 인물의 살과 옷. 처음 자세의 자리(UV, UV2.x)로 결을 그려서 움직여도 무늬가 미끄러지지 않는다.
// kind: 0 살, 1 짠 옷감, 2 가죽, 3 머리카락, 4 눈
uniform int kind = 0;
uniform vec3 tone : source_color = vec3(.62,.44,.34);
uniform float rough = .6;
// 옷감 올의 굵기(m)와 도드라짐
uniform float thread = .0011;
uniform float relief = .5;
// 낡고 얼룩진 정도, 수염 자국, 젖은 정도
uniform float worn = .0;
uniform float beard = .0;
uniform float wet = .0;
// 흙이 묻은 정도
uniform float mud = .0;
// 손끝 열 군데의 자리와 뻗은 쪽. 여기에 손톱을 그린다. grime 은 손톱 밑에 낀 흙
uniform vec3 tips[10];
uniform vec3 ways[10];
uniform float grime = .0;
// 1인칭 몸으로 쓸 때 눈에 바짝 붙은 데를 잘라 낸다. player/body/Suit.gdshader 와 같은 일
uniform float veil = .0;
// 가슴과 배는 팔보다 넓게 잘라 낸다. 내려다볼 때 제 몸통이 화면을 막지 않는다. 손과 팔뚝은 거의 자르지 않는다.
uniform float core = .0;
varying vec3 at;

float hash(vec3 p) {
	p = fract(p*vec3(.1031,.1030,.0973));
	p += dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}

float value(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}

float cloud(vec3 p) {
	return value(p)*.55+value(p*2.1+7.)*.3+value(p*4.3+3.)*.15;
}

float height(vec3 p) {
	if (kind==0) return value(p*2600.)*.00006+value(p*900.)*.00010;
	if (kind==1) {
		float dense = (sin(p.x*TAU/thread)*sin(p.y*TAU/thread)+sin((p.x+p.z)*TAU/thread))*.25;
		return dense*thread*.10*relief+cloud(p*38.)*.0030*relief+cloud(p*120.)*.0007*relief;
	}
	if (kind==2) return cloud(p*70.)*.0010+value(p*700.)*.00012;
	return 0.;
}

void vertex() {
	at = vec3(UV,UV2.x);
}

void fragment() {
	if (!IN_SHADOW_PASS && length(VERTEX)<(abs(at.x)>.48 ? veil*.4 : ((abs(at.x)<.206 || (abs(at.x)<.32 && at.y<1.2)) && at.y>(core>.6 ? .83 : .86) ? max(veil,core) : veil))) discard;
	if (veil>0. && !FRONT_FACING) NORMAL = normalize(-VERTEX);
	vec3 c = tone;
	float r = rough;
	SPECULAR = .5;
	if (kind==0) {
		vec3 h = at-vec3(0.,1.678,.020);
		float blood = cloud(at*55.);
		c *= mix(vec3(.93,.90,.88),vec3(1.05,.99,.96),blood);
		// 볼, 코끝, 귀, 입술의 붉은 기
		vec2 s = vec2(abs(h.x),h.y);
		float front = smoothstep(.03,.06,h.z);
		float red = front*exp(-dot((s-vec2(.040,-.030))/vec2(.020,.018),(s-vec2(.040,-.030))/vec2(.020,.018)))*.35;
		red += exp(-pow(length((h-vec3(0.,-.034,.104))/vec3(.014)),2.))*.35;
		red += smoothstep(.070,.079,s.x)*step(-.06,h.y)*step(h.y,.04)*.35;
		c = mix(c,c*vec3(1.10,.74,.68),red);
		vec2 m = vec2(s.x/.0265,(h.y+.0683+.0008*s.x/.02)/.0098);
		float lip = front*(1.-smoothstep(.65,1.05,length(m)));
		c = mix(c,c*vec3(.86,.58,.55),lip*.8);
		r = mix(r,.42,lip);
		// 눈 밑 그늘
		vec2 bag = (s-vec2(.030,-.016))/vec2(.017,.008);
		c *= 1.-front*exp(-dot(bag,bag))*(.10+.22*beard);
		// 수염 자국
		float chin = smoothstep(-.040,-.058,h.y-.45*max(0.,s.x-.035))*smoothstep(-.155,-.120,h.y)*smoothstep(-.02,.03,h.z)*(1.-lip);
		chin *= .55+.45*step(.55,value(at*1500.))+.2*cloud(at*90.);
		c = mix(c,vec3(.055,.050,.050),chin*beard*.42);
		r -= .10*exp(-pow(length((h-vec3(0.,.03,.085))/vec3(.035,.05,.05)),2.));
		SSS_STRENGTH = .25;
		if (abs(at.x)>.62) {
			for (int k=0;k<10;k++) {
				vec3 q = at-tips[k];
				if (dot(q,q)>.0009) continue;
				bool thumb = k%5==4;
				vec3 up = thumb ? vec3(0.,.72,.69) : vec3(0.,1.,0.);
				up = normalize(up-ways[k]*dot(up,ways[k]));
				vec3 wide = cross(ways[k],up);
				vec2 u = vec2(dot(q,ways[k]),dot(q,wide));
				float size = thumb ? 1.25 : 1.;
				vec2 h = abs(u-vec2(-.0035,0.))-vec2(.0062,.0047)*size+.003;
				float d = length(max(h,0.))+min(max(h.x,h.y),0.)-.003;
				float over = step(.0025,dot(q,up));
				float nail = over*(1.-smoothstep(-.0003,.0004,d));
				float rim = over*smoothstep(.0015,.0002,abs(d));
				c = mix(c,mix(vec3(.52,.36,.30),vec3(.40,.31,.24),grime),nail*.8);
				r = mix(r,.32+.3*grime,nail);
				c = mix(c,mix(c*.6,vec3(.030,.018,.012),grime),rim*(.5+.5*grime));
			}
		}
	} else if (kind==1) {
		float old = cloud(at*9.)*.6+cloud(at*31.)*.4;
		c *= mix(1.,.55+.8*old,.25+.55*worn);
		c = mix(c,c*vec3(.55,.50,.42),worn*smoothstep(.55,.75,cloud(at*6.+4.)));
		c *= .90+.20*value(at*vec3(900.,900.,900.));
	} else if (kind==2) {
		c *= .75+.5*cloud(at*24.);
		r = mix(r,.8,worn*smoothstep(.4,.7,cloud(at*30.)));
		c = mix(c,vec3(.16,.14,.12),worn*.6*smoothstep(.055,.01,at.y));
	} else if (kind==3) {
		c *= .7+.6*value(at*vec3(420.,60.,420.));
		SPECULAR = .18;
		// 머리카락 다발은 앞뒤 어느 쪽에서 봐도 머리 바깥을 향한 빛을 받는다.
		if (!FRONT_FACING) NORMAL = -NORMAL;
	} else {
		vec3 e = vec3(abs(at.x)-.0315,at.y-1.678,at.z-.0885);
		float d = length(e.xy);
		vec3 white = mix(vec3(.66,.62,.57),vec3(.58,.36,.31),smoothstep(.006,.013,d)*.7);
		vec3 iris = mix(vec3(.050,.026,.014),vec3(.012),smoothstep(.0044,.0056,d));
		iris = mix(vec3(.004),iris,smoothstep(.0019,.0024,d));
		c = mix(iris,white,smoothstep(.0053,.0060,d));
		r = .08;
	}
	if (mud>0. && kind<4) {
		// 무릎, 정강이, 팔꿈치 아래와 손에 많이, 나머지는 얼룩으로
		float low = smoothstep(1.02,.30,at.y)*.34+.22*exp(-pow((at.y-.50)/.09,2.))*smoothstep(-.02,.06,at.z);
		float arm = smoothstep(.40,.74,abs(at.x))*.36;
		float cake = cloud(at*13.)*.62+cloud(at*47.)*.38;
		float m = mud*smoothstep(.62,.80,cake+low+arm+(kind==0 ? (abs(at.x)<.3 ? .03 : 0.) : .15));
		if (kind==0 && abs(at.x)>.3) m = mud*.94*smoothstep(.43,.55,cloud(at*80.)*.55+cloud(at*230.)*.45);
		float dry = value(at*260.);
		c = mix(c,mix(vec3(.040,.025,.014),vec3(.115,.078,.048),dry*smoothstep(.35,.70,cloud(at*21.))),m*(kind==0 ? .92 : .93))*(kind==0 ? mix(1.,.45,m) : 1.);
		r = mix(r,.93,m);
	}
	r = mix(r,r*.45,wet);
	c = mix(c,c*.6,wet*(kind==1 ? 1. : .2));
	// 결의 높낮이로 겉면을 기울인다.
	if (kind<3) {
		float far = clamp(-VERTEX.z*.35,0.,1.);
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		float hh = height(at);
		float hx = height(at+dFdx(at))-hh;
		float hy = height(at+dFdy(at))-hh;
		vec3 n = normalize(NORMAL);
		vec3 a = cross(py,n);
		vec3 b = cross(n,px);
		float det = dot(px,a);
		vec3 tilt = sign(det)*(hx*a+hy*b);
		NORMAL = normalize(abs(det)*n-tilt*mix(1.,.6,far));
	}
	ALBEDO = c;
	ROUGHNESS = clamp(r,.05,1.);
}

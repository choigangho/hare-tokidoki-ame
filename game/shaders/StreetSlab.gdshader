shader_type spatial;
// 상점가의 화강석 포장. N290 P-25 네 방향에서 판 크기, 흰 띠, 양쪽 배수선을 읽었다.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 origin;
uniform vec2 along;
uniform vec2 iron;
varying vec2 g;

void vertex() {
	g = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

float hash(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}

vec2 hash2(vec2 c) {
	return fract(sin(vec2(dot(c,vec2(127.1,311.7)),dot(c,vec2(269.5,183.3))))*43758.5453);
}

// 화강석 알갱이. 가장 가까운 씨앗을 찾아 모양이 제각각인 알로 나눈다. 화소보다 작아지면 평균 밝기로 돌아간다.
float grit(vec2 q,float size) {
	float show = clamp(1.7-max(fwidth(q.x),fwidth(q.y))/size,0.,1.);
	if (show<=0.) {
		return .5;
	}
	vec2 u = q/size;
	vec2 c = floor(u);
	vec2 f = u-c;
	float best = 9.;
	float next = 9.;
	float tone = .5;
	float other = .5;
	for (int y=-1;y<=1;y++) {
		for (int x=-1;x<=1;x++) {
			vec2 at = vec2(float(x),float(y));
			vec2 r = at+hash2(c+at)-f;
			float d = dot(r,r);
			// 검은 알과 밝은 알이 뚜렷이 갈리되 평균은 그대로다.
			float t = smoothstep(.22,.78,hash(c+at+17.));
			if (d<best) {
				next = best;
				other = tone;
				best = d;
				tone = t;
			} else if (d<next) {
				next = d;
				other = t;
			}
		}
	}
	// 알 사이 경계를 조금 풀어 계단처럼 각지지 않게 한다.
	float soft = max(max(fwidth(q.x),fwidth(q.y))/size,.12);
	float edge = (sqrt(next)-sqrt(best))/soft;
	return mix(.5,mix((tone+other)*.5,tone,clamp(edge,0.,1.)),show);
}

// 넓게 도는 밝기 차이는 부드러운 무늬로 섞는다.
float cloud(vec2 q,float size) {
	vec2 u = q/size;
	vec2 c = floor(u);
	vec2 f = u-c;
	f = f*f*(3.-2.*f);
	return mix(mix(hash(c),hash(c+vec2(1.,0.)),f.x),mix(hash(c+vec2(0.,1.)),hash(c+vec2(1.,1.)),f.x),f.y);
}

float line(float x,float half_width) {
	float px = max(fwidth(x),.0005);
	return 1.-smoothstep(half_width,half_width+px*1.3,abs(x));
}

float box(vec2 q,vec2 lo,vec2 hi) {
	vec2 px = max(fwidth(q),vec2(.001));
	vec2 a = smoothstep(lo-px,lo+px,q)*(1.-smoothstep(hi-px,hi+px,q));
	return a.x*a.y;
}

void fragment() {
	vec2 rel = g-origin;
	vec2 across = vec2(-along.y,along.x);
	vec2 q = vec2(dot(rel,along),dot(rel,across));
	// 잔 알과 굵은 알을 겹친다. 굵은 알은 몇 걸음 떨어진 데서도 남는다.
	float speck = .58*grit(q,.0068)+.42*grit(q*mat2(vec2(.8,.6),vec2(-.6,.8))+3.1,.0145);
	float fine = texture(grain,q*1.7).r;
	float broad = texture(stone,q*.17).r;
	float side = step(2.72,abs(q.y));
	vec2 size = mix(vec2(.90,.60),vec2(.60,.60),side);
	float row = floor(q.y/size.y);
	vec2 cell = vec2(q.x/size.x+mod(row,2.)*.5,q.y/size.y);
	float id = fract(sin(dot(floor(cell),vec2(41.7,289.3)))*4371.);
	vec2 near = (.5-abs(fract(cell)-.5))*size;
	vec2 px = max(fwidth(q),vec2(.0006));
	float joint = max(1.-smoothstep(.003,.004+px.x,near.x),1.-smoothstep(.003,.004+px.y,near.y));
	joint *= clamp(1.4-max(px.x,px.y)*9.,0.,1.);
	vec3 col = mix(vec3(.022,.0205,.019),vec3(.187,.1745,.158),speck)*(.82+.26*id+.40*fine);
	col *= mix(1.,.86,side);
	// 계단 쪽으로 건너는 띠. 길 방향으로 눕고 끝이 조금씩 어긋난다.
	float pale = 0.;
	for (int i=0;i<7;i++) {
		float y = -3.02+float(i)*.93;
		float shift = float(i)*-.17+(i%2==0?.09:-.06);
		pale = max(pale,box(q,vec2(-1.75+shift,y),vec2(1.95+shift,y+.44)));
	}
	pale = max(pale,box(q,vec2(4.55,-1.35),vec2(4.98,1.45)));
	pale = max(pale,box(q,vec2(-4.90,-2.2),vec2(-4.47,1.55)));
	col = mix(col,mix(vec3(.285,.262,.222),vec3(.39,.365,.315),speck)*(.84+.36*fine),pale);
	// 양쪽 점포 앞의 어두운 배수 덮개
	float drain = max(line(q.y-2.80,.075),line(q.y+3.10,.075));
	float slot = step(.55,fract(q.x/.034))*clamp(1.4-px.x*50.,0.,1.);
	col = mix(col,vec3(.062,.065,.066)*(1.-.45*slot),drain);
	float d = distance(g,iron);
	float cover = 1.-smoothstep(.31,.315+px.x,d);
	float ring = line(d-.285,.012)+line(d-.17,.008);
	col = mix(col,vec3(.105,.10,.094)*(.7+.7*speck)*(1.-.35*min(ring,1.)),cover);
	col *= 1.-.60*joint*(1.-cover)*(1.-drain);
	col *= .86+.34*broad;
	// N269·N265·N277 사진의 누런 기를 맞춘다.
	// 서쪽 어귀(N295·N297)로 갈수록 푸른 회색이 된다.
	// 동쪽 N269·N265 는 사진처럼 누런 기를 남긴다.
	vec3 inner = mix(vec3(1.90,1.88,1.82),vec3(2.15,2.02,1.80),smoothstep(5.,18.,q.x));
	col *= mix(vec3(1.92,2.02,2.14),inner,smoothstep(-15.,-2.,q.x));
	// 지붕 밑에서 오래 밟힌 돌은 때가 배어 한 톤 어둡다. 가게 쪽 가장자리가 조금 더 짙다.
	col *= vec3(.80,.775,.735)*(1.-.16*smoothstep(1.6,3.4,abs(q.y+.15)));
	// 사람이 많이 다닌 가운데는 닳아 조금 매끈하다.
	float worn = (1.-smoothstep(.5,2.3,abs(q.y+.15)))*(.75+.5*broad);
	// 호환 렌더러는 색을 화면 값으로 셈한다. 확인용 그림에서만 쓰인다.
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	ROUGHNESS = mix(.88,.56,clamp(worn,0.,1.));
}

shader_type spatial;
// 상점가의 화강석 포장. N290 P-25 네 방향에서 판 크기, 흰 띠, 양쪽 배수선을 읽었다.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 origin;
uniform vec2 along;
uniform vec2 iron;
varying vec2 g;
// 육교 계단 앞의 밝은 돌 띠(왼쪽 끝, 위, 오른쪽 끝, 아래. 길 방향과 가로 방향 m). N290 사진 여덟 장을 바닥으로 펴서 쟀다.
const vec4 BANDS[12] = {
	vec4(-1.42,-3.89,1.62,-3.43),vec4(-1.42,-2.90,2.09,-2.46),vec4(-1.96,-2.08,2.15,-1.61),
	vec4(-1.73,-1.15,2.22,-.69),vec4(-1.91,-.21,2.24,.24),vec4(-1.86,.73,2.26,1.18),
	vec4(-1.70,1.64,2.33,2.09),vec4(-1.40,2.43,1.06,2.88),vec4(1.80,2.40,2.47,2.85),
	vec4(-1.42,3.28,2.46,3.76),vec4(-3.86,-2.25,-3.38,.46),vec4(4.02,.38,4.48,3.04)
};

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
	// 배수선은 N290·N269·N297 사진을 바닥으로 펴서 쟀다. 서쪽 어귀는 길이 넓어 북쪽 선이 물러난다.
	float bend = smoothstep(0.,21.,q.x);
	float north = mix(mix(-3.10,-2.38,smoothstep(-13.,-4.,q.x)),-2.58,bend);
	float south = mix(3.12,2.80,bend);
	float side = max(step(south,q.y),step(q.y,north));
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
	// 계단 앞의 밝은 돌 띠.
	float pale = 0.;
	for (int i=0;i<BANDS.length();i++) {
		pale = max(pale,box(q,BANDS[i].xy,BANDS[i].zw));
	}
	col = mix(col,mix(vec3(.225,.207,.176),vec3(.355,.332,.287),speck)*(.84+.36*fine),pale);
	// 양쪽 점포 앞의 어두운 배수 덮개
	float drain = max(line(q.y-south,.055),line(q.y-north,.055));
	float slot = step(.55,fract(q.x/.034))*clamp(1.4-px.x*50.,0.,1.);
	col = mix(col,vec3(.062,.065,.066)*(1.-.45*slot),drain);
	float d = distance(g,iron);
	float cover = 1.-smoothstep(.31,.315+px.x,d);
	col = mix(col,vec3(.10,.094,.086)*(.35+1.3*speck)*(1.-.65*min(line(d-.30,.012),1.)),cover);
	// 사진 N252·N242·N233 의 줄눈은 가늘고 옅다.
	float east = smoothstep(26.,40.,q.x);
	col *= 1.-mix(.60,.34,east)*joint*(1.-cover)*(1.-drain);
	col *= .86+.34*broad;
	// N269·N265·N277 사진의 누런 기를 맞춘다.
	// 서쪽 어귀(N295·N297)로 갈수록 푸른 회색이 된다.
	// 동쪽 N269·N265 는 사진처럼 누런 기를 남긴다.
	vec3 inner = mix(vec3(1.90,1.88,1.82),vec3(2.15,2.02,1.80),smoothstep(5.,18.,q.x));
	col *= mix(vec3(1.92,2.02,2.14),inner,smoothstep(-15.,-2.,q.x));
	// 지붕 밑에서 오래 밟힌 돌은 때가 배어 한 톤 어둡다. 가게 쪽 가장자리가 조금 더 짙다.
	col *= vec3(.80,.775,.735)*(1.-.16*smoothstep(1.6,3.4,abs(q.y+.15)));
	col *= mix(vec3(1.),vec3(1.06,1.,.86),east);
	// 사람이 많이 다닌 가운데는 닳아 조금 매끈하다.
	float worn = (1.-smoothstep(.5,2.3,abs(q.y+.15)))*(.75+.5*broad);
	// 호환 렌더러는 색을 화면 값으로 셈한다. 확인용 그림에서만 쓰인다.
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	ROUGHNESS = mix(.88,.56,clamp(worn,0.,1.));
}

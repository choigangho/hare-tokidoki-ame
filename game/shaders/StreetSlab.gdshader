shader_type spatial;
// 상점가의 화강석 포장. N290 P-25 네 방향에서 판 크기, 흰 띠, 양쪽 배수선을 읽었다.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// 실물을 찍은 화강석(내려받은 맥에만 있다). 없으면 셈으로 만든 알갱이를 쓴다. 한 장이 0.4m 인데, 사진의 알이 조금 굵어 0.56m 로 편다.
uniform sampler2D scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scan_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool scanned = false;
// 잔돌이 드러난 돌을 찍은 것. 한 장이 1.2 m 다.
uniform sampler2D chips : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D chips_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool chipped = false;
const vec3 SCAN_MEAN = vec3(.296,.270,.242);
uniform vec2 origin;
uniform vec2 along;
uniform vec2 iron;
// 지붕의 유리 밝기(Look.gd). 0이면 비침을 셈하지 않는다.
uniform float sky_glow = 0.;
// 비 오는 날 입구에서 신발과 우산에 묻어 들어온 물
uniform float tracked = 0.;
// 바닥에 비치는 불 켜진 가게 유리. 가운데와 반 높이, 옆으로 반 폭(world/Look.gd)
uniform int lit_count = 0;
uniform vec4 lit_at[4];
uniform vec3 lit_side[4];
uniform float lit_glow = 0.;
// 이음매를 진짜 홈처럼 파 보인다. 0이면 평평하다.
uniform float sink = 1.;
varying vec2 g;
varying float floor_y;
// 판마다 다른 기울기. sag 는 꺼진 정도와 부품(0 돌, 1 옆면, 2 배수선 쇠판, 3 빈 속, 4 맨홀 테, 5 맨홀 뚜껑). world/Slabs.gd 가 싣는다.
varying vec3 lay;
varying vec2 sag;
// 가게 벽에서 떨어진 거리(m)
varying float wall_gap;
// 육교 계단 앞의 밝은 돌 띠(왼쪽 끝, 위, 오른쪽 끝, 아래. 길 방향과 가로 방향 m). N290 사진 여덟 장을 바닥으로 펴서 쟀다.
const vec4 BANDS[12] = {
	vec4(-1.42,-3.89,1.62,-3.43),vec4(-1.42,-2.90,2.09,-2.46),vec4(-1.96,-2.08,2.15,-1.61),
	vec4(-1.73,-1.15,2.22,-.69),vec4(-1.91,-.21,2.24,.24),vec4(-1.86,.73,2.26,1.18),
	vec4(-1.70,1.64,2.33,2.09),vec4(-1.40,2.43,1.06,2.88),vec4(1.80,2.40,2.47,2.85),
	vec4(-1.42,3.28,2.46,3.76),vec4(-3.86,-2.25,-3.38,.46),vec4(4.02,.38,4.48,3.04)
};

void vertex() {
	vec3 placed = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	g = placed.xz;
	floor_y = placed.y;
	lay = mat3(MODEL_MATRIX)*NORMAL;
	sag = UV;
	wall_gap = UV2.x;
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

// 겉이 닳아 드러난 잔돌. 원본의 바닥은 1cm 안팎의 밝은 돌 사이에 검은 틈이 촘촘하다(N297·N277).
// x 는 돌의 밝기, y 는 돌 사이 틈, zw 는 둥근 겉면의 기울기. 화소보다 작아지면 평균으로 돌아간다.
vec4 pebble(vec2 q,float size) {
	float show = clamp(1.7-max(fwidth(q.x),fwidth(q.y))/size,0.,1.);
	if (show<=0.) {
		return vec4(.5,.27,0.,0.);
	}
	vec2 u = q/size;
	vec2 c = floor(u);
	vec2 f = u-c;
	float best = 9.;
	float next = 9.;
	float tone = .5;
	vec2 from = vec2(0.);
	for (int y=-1;y<=1;y++) {
		for (int x=-1;x<=1;x++) {
			vec2 at = vec2(float(x),float(y));
			vec2 r = at+.12+.76*hash2(c+at+53.)-f;
			float d = dot(r,r);
			if (d<best) {
				next = best;
				best = d;
				from = r;
				tone = hash(c+at+71.);
			} else if (d<next) {
				next = d;
			}
		}
	}
	float edge = sqrt(next)-sqrt(best);
	float soft = max(max(fwidth(q.x),fwidth(q.y))/size,.08);
	float gap = 1.-smoothstep(.10-soft*.5,.24+soft,edge);
	return vec4(mix(.5,tone,show),mix(.27,gap,show),-from*show);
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

#include "ArcadeDeep.gdshaderinc"

// 잔돌이 드러난 돌은 이 길 전체에 깐다. 도중에 옛 바닥과 만나는 줄이 없다. 견줄 때 chips_on 을 0 으로 끈다.
uniform float chips_on = 1.;
const vec3 STONE = vec3(.43,.44,.44);

// 바닥에서 튕긴 눈길이 만나는 상점가 지붕의 밝기. 치수는 Arcade.gd 와 같다. soft 는 거칠기 때문에 번지는 각도.
vec3 overhead(vec2 q,vec3 way,float soft) {
	float base = floor_y-3.28;
	float t = (7.9-base)/max(way.y,.02);
	vec2 hit = q+way.xz*t;
	// 휘어지는 곳 서쪽의 지붕은 북쪽으로 조금 물러난다.
	float z = hit.y-.05*min(hit.x-5.,0.);
	float wide = .10+soft*min(t,40.);
	float glass = smoothstep(-1.1-wide,-1.1+wide,z)*(1.-smoothstep(2.2-wide,2.2+wide,z));
	float inside = smoothstep(-27.-wide*2.,-27.+wide*2.,hit.x)*(1.-smoothstep(88.-wide*2.,88.+wide*2.,hit.x));
	// 등 두 줄. 번질수록 넓고 옅어진다.
	float rod = max(.03,wide*.55);
	vec2 off = (vec2(z)-vec2(-1.87,2.77))/rod;
	float dash = mix(1.-smoothstep(1.2-wide,1.2+wide,abs(fract((hit.x+24.8)/5.5+.5)-.5)*5.5),.44,clamp(wide*.5,0.,1.));
	float tubes = dot(exp(-off*off),vec2(1.))*dash*.06/rod;
	vec3 roof = mix(vec3(.045,.038,.030),vec3(.82,.84,.80)*sky_glow*mix(1.,.62,smoothstep(-6.,38.,hit.x)),glass)+vec3(1.,.55,.20)*1.6*tubes;
	return mix(vec3(.62,.66,.68)*sky_glow,roof,inside);
}

// 튕긴 눈길이 가게 유리에 닿는 만큼. 젖은 돌의 잔물결 때문에 위아래로 길게 늘어진다.
float shop_glow(vec3 from,vec3 way,float soft) {
	float sum = 0.;
	for (int i=0;i<lit_count;i++) {
		vec3 side = lit_side[i];
		float half_wide = length(side);
		side /= half_wide;
		vec3 out_way = cross(side,vec3(0.,1.,0.));
		vec3 d = lit_at[i].xyz-from;
		float gap = -dot(d,out_way);
		float toward = -dot(way,out_way);
		if (gap<.02 || gap>14. || toward<.03) continue;
		float t = gap/toward;
		vec3 hit = way*t-d;
		// 돌이 고르지 않아 비친 가장자리는 멀수록 흐트러진다.
		float wide = .16+(soft*1.8+.05)*t;
		float x = abs(dot(hit,side));
		float y = abs(hit.y);
		sum += (1.-smoothstep(half_wide-wide,half_wide+wide,x))*(1.-smoothstep(lit_at[i].w-wide*2.5,lit_at[i].w+wide*2.5,y))
			// 문살 사이로 나뉜 빛
			*mix(1.,.45+.55*smoothstep(.02,.10,abs(fract((dot(hit,side)+half_wide)/.79)-.5)),clamp(1.-wide*3.,0.,1.))*exp(-.10*t);
	}
	return sum;
}

// 서쪽 어귀의 판은 길을 가로질러 놓인다. 치수는 Slabs.gd 의 JOIN·WIDE·START 와 같다.
const float JOIN = -3.87;
vec2 laid(vec2 q) {
	return q.x<JOIN ? vec2(q.y-.02,q.x+13.97) : q;
}

// 이음매 가운데 1, 판 위 0. 모서리는 닳아 둥글다.
float groove(vec2 q,vec2 size) {
	q = laid(q);
	float row = floor(q.y/size.y);
	vec2 cell = vec2(q.x/size.x+mod(row,2.)*.5,q.y/size.y);
	vec2 near = (.5-abs(fract(cell)-.5))*size;
	return 1.-smoothstep(.002,.011,min(near.x,near.y));
}

void fragment() {
	vec2 rel = g-origin;
	vec2 across = vec2(-along.y,along.x);
	vec2 q = vec2(dot(rel,along),dot(rel,across));
	float fine = texture(grain,q*1.7).r;
	float broad = texture(stone,q*.17).r;
	// 배수선은 N290·N269·N297 사진을 바닥으로 펴서 쟀다. 서쪽 어귀는 길이 넓어 북쪽 선이 물러난다.
	float bend = smoothstep(0.,21.,q.x);
	float north = mix(mix(-3.10,-2.38,smoothstep(-13.,-4.,q.x)),-2.58,bend);
	float south = mix(3.12,2.80,bend);
	bool mouth = q.x<JOIN;
	if (mouth) {
		north = q.x>-12.3 ? -2.38 : -9.;
		south = q.x>-12.3 ? 3.12 : 9.;
	}
	float side = max(step(south,q.y),step(q.y,north));
	vec2 size = mouth ? vec2(1.06,.79) : mix(vec2(.90,.60),vec2(.60,.60),side);
	// 계단 앞의 밝은 돌 띠. 제 길이대로 끊긴 돌이라 둘레 판의 줄눈이 지나가지 않는다.
	float pale = 0.;
	float cut = 9.;
	for (int i=0;i<BANDS.length();i++) {
		float inside_band = box(q,BANDS[i].xy,BANDS[i].zw);
		if (inside_band>pale) {
			pale = inside_band;
			vec2 long_way = BANDS[i].zw-BANDS[i].xy;
			float run = long_way.x>long_way.y ? q.x-BANDS[i].x : q.y-BANDS[i].y;
			float whole = max(long_way.x,long_way.y);
			float piece = whole/max(1.,floor(whole/.9+.5));
			cut = min(abs(fract(run/piece+.5)-.5)*piece,9.);
			if (run<piece*.5 || run>whole-piece*.5) cut = 9.;
		}
	}
	// 홈의 깊이는 9mm. 눈길을 따라 조금씩 내려가며 돌에 닿는 자리를 찾는다. 일곱 걸음 밖에서는 하지 않는다.
	float sunk = 0.;
	vec2 lean = vec2(0.);
	float close_by = sink*(1.-smoothstep(4.,7.,length(VERTEX)))*(1.-step(.5,pale));
	if (close_by>0.) {
		vec3 look = mat3(INV_VIEW_MATRIX)*normalize(VERTEX);
		vec2 slide = vec2(dot(look.xz,along),dot(look.xz,across))/max(-look.y,.18)*.009*close_by/8.;
		vec2 seen = q;
		for (int i=0;i<8;i++) {
			if (groove(seen,size)<=float(i)/8.) break;
			seen += slide;
		}
		q = seen;
		// 군데군데 흙이 메워 얕다.
		close_by *= mix(1.,.35,smoothstep(.40,.70,cloud(q+27.,.55)));
		sunk = groove(q,size)*close_by;
		vec2 gap = vec2(.0022,0.);
		lean = vec2(groove(q+gap.xy,size)-groove(q-gap.xy,size),groove(q+gap.yx,size)-groove(q-gap.yx,size))*close_by;
	}
	vec2 set = laid(q);
	float row = floor(set.y/size.y);
	vec2 cell = vec2(set.x/size.x+mod(row,2.)*.5,set.y/size.y);
	float id = fract(sin(dot(floor(cell),vec2(41.7,289.3)))*4371.);
	vec2 near = (.5-abs(fract(cell)-.5))*size;
	if (mouth) near = near.yx;
	if (pale>.5) near = vec2(cut,9.);
	// 입구(N297)는 기준 장면이라 그대로 두고, 그 안쪽부터 줄눈과 알갱이를 또렷하게 한다.
	float inside = mouth ? .8 : smoothstep(-6.,2.,q.x);
	float speck;
	vec3 cast = vec3(1.);
	vec2 bumps = vec2(0.);
	if (scanned) {
		// 판마다 다른 자리를 네 방향으로 돌려 읽어 같은 무늬가 되풀이되지 않는다.
		float turn = floor(fract(id*91.3)*4.)*1.5707963;
		mat2 spin = mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
		vec2 at = spin*q/.56;
		vec2 dx = dFdx(q)*spin[0].x+dFdx(q.yx)*vec2(-spin[0].y,spin[0].y);
		vec2 dy = dFdy(q)*spin[0].x+dFdy(q.yx)*vec2(-spin[0].y,spin[0].y);
		at += hash2(floor(cell)+13.);
		vec3 tone = textureGrad(scan,at,dx/.56,dy/.56).rgb/SCAN_MEAN;
		float level = dot(tone,vec3(.2126,.7152,.0722));
		speck = clamp(.5+(level-1.)*1.05,0.,1.);
		cast = mix(vec3(1.),tone/max(level,.05),.8);
		bumps = ((textureGrad(scan_relief,at,dx/.56,dy/.56).xy*2.-1.)*vec2(1.,-1.))*spin;
	} else {
		// 잔 알과 굵은 알을 겹친다. 굵은 알은 몇 걸음 떨어진 데서도 남는다.
		speck = .64*grit(q,.0046)+.36*grit(q*mat2(vec2(.8,.6),vec2(-.6,.8))+3.1,.0088);
		// 가게 거리(N277·N269)는 서너 걸음 밖에서도 검고 흰 알이 뭉쳐 보인다.
		speck = clamp(speck+(grit(q+7.3,.015)-.5)*.30*inside,0.,1.);
	}
	vec2 px = max(fwidth(q),vec2(.0006));
	// 줄눈은 흙이 메워 돌과 비슷한 밝기다. 군데군데만 벌어져 짙다.
	float joint = max(1.-smoothstep(.003,.004+px.x,near.x),1.-smoothstep(.003,.004+px.y,near.y));
	joint *= clamp(1.4-max(px.x,px.y)*9.,0.,1.);
	vec3 col = mix(vec3(.022,.0205,.019),vec3(.187,.1745,.158),speck)*(.83+.07*id+.44*fine);
	col *= cast;
	// 가운데는 밟혀 메워지고 가게 앞은 잔돌이 그대로 거칠다.
	float raw = mix(.72,1.,max(side,smoothstep(1.2,2.8,abs(q.y+.15))));
	vec4 bead = pebble(q,.0125);
	vec4 clump = pebble(q*mat2(vec2(.8,.6),vec2(-.6,.8))+5.3,.027);
	// 돌은 흰빛, 누런빛, 잿빛이 섞이고 틈은 검다. 멀리서는 굵은 무리만 남는다.
	vec3 shade = mix(vec3(.90,.91,.92),vec3(1.72,1.64,1.50),smoothstep(.15,.95,bead.x))*mix(1.12,.36,bead.y);
	shade *= mix(1.13,.72,clump.y)*mix(.90,1.10,clump.x);
	// 어귀의 돌은 알이 잘고 닳아 얼룩이 부드럽다.
	col *= mix(vec3(1.),shade,raw*(mouth ? .58 : 1.));
	// 새 돌: 잔돌 하나하나가 볼록하고 틈은 파였다(N297 P-25). 색은 돌의 종류만 정하고 나머지는 빛이 만든다.
	// top 은 드러난 잔돌 1, 사이의 시멘트 0.
	float trial = chips_on*(1.-pale)*(1.-step(1.5,floor(sag.y+.5)));
	float top = 1.-bead.y;
	vec2 dome = bead.zw*.5;
	vec3 kind = mix(vec3(.105,.098,.090),vec3(.215,.190,.156),smoothstep(.10,.8,bead.x));
	float flint = step(bead.x,.3);
	if (trial>0. && chipped) {
		vec2 at = q/1.2+hash2(floor(cell)+29.);
		vec2 dx = dFdx(q)/1.2;
		vec2 dy = dFdy(q)/1.2;
		vec3 seen = textureGrad(chips,at,dx,dy).rgb;
		dome = (textureGrad(chips_relief,at,dx,dy).xy*2.-1.)*vec2(1.,-1.);
		float bright = dot(seen,vec3(.2126,.7152,.0722));
		// 시멘트는 밝고 고르다. 그보다 어둡거나 빛깔이 있거나 기울어진 데가 잔돌이다.
		float tint = max(seen.r,max(seen.g,seen.b))-min(seen.r,min(seen.g,seen.b));
		top = clamp(smoothstep(.20,.15,bright)+smoothstep(.05,.09,tint)+smoothstep(.16,.50,length(dome))*.7,0.,1.);
		flint = smoothstep(.11,.05,bright);
		// 돌의 빛깔은 옅게만 남긴다.
		kind = mix(vec3(1.),clamp(seen/max(bright,.02),.7,1.3),.30);
	} else {
		kind = vec3(1.);
	}
	// 깨끗한 돌: 어디서나 같은 잿빛이고 돌과 틈의 밝기만 조금 다르다. 때와 얼룩, 누런 기는 넣지 않는다. 누런 느낌은 천창과 등의 빛이 만든다.
	kind *= STONE*mix(1.,.84,flint)*mix(.94,1.06,smoothstep(.10,.85,bead.x))*mix(.62,1.,top)*(.97+.06*id);
	// 판마다 돌 빛깔이 조금씩 다르다.
	float id2 = fract(id*37.7);
	col *= mix(vec3(.98,1.,1.03),vec3(1.02,1.,.975),id2);
	col *= mix(1.,.86,side);
	col = mix(col,mix(vec3(.225,.207,.176),vec3(.355,.332,.287),speck)*(.70+.36*fine),pale);
	// 배수선의 쇠판과 틈, 맨홀은 모형이다. 여기서는 빛깔만 정한다(N277·N290).
	float part = floor(sag.y+.5);
	float iron_part = step(1.5,part)*step(part,4.5);
	float hollow_part = step(2.5,part)*step(part,3.5);
	float drain = iron_part;
	float cover = iron_part+step(4.5,part);
	// 쇠판은 푸른 녹이 돌고 2 m 마다 이어진다.
	float seam_at = line(fract(q.x/2.)*2.-1.,.002);
	vec3 steel = mix(vec3(.040,.047,.045),vec3(.066,.060,.048),smoothstep(.4,.8,cloud(q+3.,.7)))*(.75+.5*fine)*(1.-.7*seam_at);
	if (mouth) {
		// 어귀의 배수선은 누렇게 때 탄 쇠판에 작은 구멍이 어긋나게 줄지어 뚫렸다. 멀어지면 고른 어둠으로 풀린다.
		steel = mix(vec3(.088,.083,.070),vec3(.060,.052,.038),smoothstep(.35,.75,cloud(q+3.,.5)))*(.72+.56*fine)*(1.-.75*seam_at);
		float slot_y = q.y-(abs(q.y-north)<abs(q.y-south) ? north : south);
		vec2 grid = vec2(q.x/.024,slot_y/.0165);
		grid.x += .5*mod(floor(grid.y+.5),2.);
		vec2 hole = (fract(grid+vec2(0.,.5))-.5)*vec2(.024,.0165);
		float r = length(hole);
		float seen = 1.-smoothstep(.004,.012,max(px.x,px.y));
		float open = (1.-smoothstep(.0040,.0052+px.x*.7,r))*step(abs(slot_y),.040);
		float lip = (1.-smoothstep(.0052,.0072+px.x*.7,r))*step(abs(slot_y),.040);
		steel *= mix(.80,1.,seen);
		steel *= 1.-seen*.35*lip;
		steel = mix(steel,vec3(.004),open*seen);
	}
	col = mix(col,mix(steel,vec3(.004),hollow_part),iron_part);
	// 쇠와 맞닿은 돌 가장자리에는 모래와 때가 낀다.
	float meet = min(min(abs(q.y-south),abs(q.y-north))-.050,distance(g,iron)-.333);
	float filth = (1.-smoothstep(.0,.030+.03*cloud(q+6.,.4),max(meet,0.)))*(1.-cover);
	col = mix(col,vec3(.050,.043,.033)*(.6+.8*speck),filth*.72);
	// 벽 밑은 비질이 닿지 않아 누런 흙때가 번지고, 바로 밑은 검다(N297 H045·N277 H045).
	float hem = wall_gap+.16*(cloud(q+13.,.55)-.5)+.05*(fine-.5);
	float dusty = (1.-smoothstep(.05,.46,hem))*(1.-cover);
	col = mix(col,vec3(.112,.082,.048)*(.55+.9*speck),dusty*.55);
	col *= 1.-.55*(1.-smoothstep(.0,.09,hem))*(1.-cover);
	// 흰 돌은 따로 끼운 돌이라 둘레에 때 낀 이음매가 돈다.
	float rim = 0.;
	for (int i=0;i<BANDS.length();i++) {
		vec2 out_by = max(BANDS[i].xy-q,q-BANDS[i].zw);
		rim = max(rim,1.-smoothstep(.002,.005+px.x*.8,abs(max(out_by.x,out_by.y))));
	}
	col *= 1.-.6*rim*clamp(1.4-px.x*25.,.2,1.);
	// 사진 N252·N242·N233 의 줄눈은 가늘고 옅다.
	float east = smoothstep(26.,40.,q.x);
	col *= 1.-mix(.04,.26,smoothstep(.45,.75,cloud(q+5.,.8)))*mix(1.,.7,east)*joint*(1.-cover)*(1.-drain);
	// 사진 N269·N277 의 이음매는 폭 4mm 안팎의 짙은 금이다. 드문드문 흙이 메워 옅어진다.
	float seam = max(1.-smoothstep(.0015,.0025+px.x*.8,near.x),1.-smoothstep(.0015,.0025+px.y*.8,near.y));
	col *= 1.-inside*seam*mix(.62,.30,smoothstep(.35,.75,cloud(q+15.,1.3)))*clamp(1.5-max(px.x,px.y)*30.,.25,1.)*(1.-cover)*(1.-drain)*(1.-.5*pale);
	col *= mix(.86+.30*broad,.86+.34*broad,east);
	// 오래 밟혀 밴 얼룩. 넓은 얼룩, 흘린 자국, 눌어붙은 껌.
	float wide = cloud(q,2.7)*.6+cloud(q*mat2(vec2(.8,.6),vec2(-.6,.8)),1.1)*.4;
	float spill = smoothstep(.60,.78,cloud(q+9.,.62)*.65+cloud(q-4.,.21)*.35);
	col *= mix(.92,1.06,smoothstep(.20,.80,wide))*(1.-.12*spill);
	vec2 gum_at = q/.55;
	vec2 gum_cell = floor(gum_at);
	vec2 gum_mid = .2+.6*hash2(gum_cell+31.);
	float gum = step(.55,hash(gum_cell+7.))*(1.-smoothstep(.022,.034,length((gum_at-gum_cell-gum_mid)*vec2(1.,1.25))+.006*fine));
	col *= 1.-.42*gum*(1.-drain);
	// 가게 앞에 배어 굳은 검은 때. 가장자리가 뭉개진 얼룩으로 드문드문 앉는다.
	float grime = smoothstep(.56,.80,cloud(q+33.,.9)*.55+cloud(q*1.3-8.,.33)*.45)*mix(.45,1.,side);
	col *= 1.-.20*grime*(1.-drain)*(1.-.6*pale);
	// N269·N265·N277 사진의 누런 기를 맞춘다.
	// 서쪽 어귀(N295·N297)로 갈수록 푸른 회색이 된다.
	// 동쪽 N269·N265 의 돌은 잿빛이다. 누런 기는 등과 때 탄 천창의 빛이 만든다.
	vec3 inner = mix(vec3(1.90,1.88,1.82),vec3(2.30,2.48,2.78),smoothstep(3.,16.,q.x));
	col *= mix(vec3(1.92,2.02,2.14),inner,smoothstep(-15.,-2.,q.x));
	// 어귀의 돌은 등빛을 받아도 잿빛이다(N297 H225·H270).
	// 지붕 끝에 가까울수록 밟혀 바랜 돌이 하늘빛을 받아 밝고 푸르스름하다(N297 H270·H315).
	col *= mix(mix(vec3(1.12,1.24,1.42),vec3(.86,.80,.69),smoothstep(-13.,-8.,q.x)),vec3(1.),smoothstep(-7.,mix(-1.5,14.,trial),q.x));
	// 지붕 밑에서 오래 밟힌 돌은 때가 배어 한 톤 어둡다. 가게 쪽 가장자리가 조금 더 짙다.
	col *= vec3(1.20,1.185,1.150)*(1.-.16*smoothstep(1.6,3.4,abs(q.y+.15)));
	col *= mix(vec3(1.),vec3(1.,1.,.96),east);
	// 상점가 끝(N222)의 돌은 누런 기가 없는 회색이다.
	col *= mix(vec3(1.),vec3(.90,.97,1.17),smoothstep(48.,70.,q.x));
	// 안쪽은 볕에 바래지 않고 때가 배어 더 짙다(N297 H090).
	float deep = arcade_deep(g);
	col *= mix(vec3(1.),vec3(.80,.79,.76),deep);
	// 지붕이 끝난 바깥은 볕을 바로 받는다. 지붕 밑 밝기로 두면 하얗게 날아가므로 낮추고, 검은 알과 이음매를 살린다(N295).
	float open_air = 1.-smoothstep(-17.5,-13.5,q.x);
	col *= mix(vec3(1.),vec3(.42,.485,.58)*mix(.45,1.55,speck)*(1.-.45*seam*clamp(1.5-max(px.x,px.y)*30.,.25,1.)),open_air*(1.-cover));
	// 새 돌은 위의 자리마다 다른 빛깔과 때를 받지 않고 이음매만 남긴다. 볕을 바로 받는 바깥만 하얗게 날지 않게 천천히 낮춘다.
	kind *= 1.-.45*seam*clamp(1.5-max(px.x,px.y)*30.,.25,1.);
	kind *= 1.-.45*rim*clamp(1.4-px.x*25.,.2,1.);
	kind *= mix(.46,1.,smoothstep(-20.,14.,q.x));
	col = mix(col,kind,trial);
	// 사람이 많이 다닌 가운데는 닳아 조금 매끈하다.
	float worn = (1.-smoothstep(.5,2.3,abs(q.y+.15)))*(.75+.5*broad);
	float rough = clamp(mix(.90,.50,clamp(worn*(.55+.75*wide),0.,1.))-.10*spill+.25*(fine-.5),.32,.95);
	// 서쪽 어귀는 젖은 발자국으로 번들거리고, 안으로 들어갈수록 마른다.
	// 천창 밑은 이음매로 샌 물이 떨어져 길 가운데가 띄엄띄엄 젖는다.
	float puddle = cloud(q*vec2(.45,1.)+2.,1.3)*.6+cloud(q+11.,.37)*.4;
	// 꺼진 자리에 먼저 고이고 볼록한 자리는 먼저 마른다.
	puddle += .30*(sag.x-.35);
	float mouth_wet = (1.-smoothstep(9.,24.,q.x+27.))*smoothstep(.16,.44,puddle);
	float leak = (1.-smoothstep(1.2,2.1,abs(q.y-.55)))*smoothstep(.42,.60,puddle)*.9;
	float damp = tracked*max(mouth_wet,leak)*(1.-.6*pale);
	vec3 spot = vec3(g.x,floor_y,g.y);
	for (int i=0;i<lit_count;i++) {
		// 드나드는 문 앞은 늘 젖어 있다.
		float near_door = 1.-smoothstep(1.2,3.4,length((spot-lit_at[i].xyz).xz));
		damp = max(damp,tracked*near_door*(.55+.45*smoothstep(.3,.6,cloud(q+4.,.7))));
	}
	col *= mix(1.,.58,damp);
	rough = mix(rough,.17+.12*speck,damp);
	rough = mix(rough,.62+.25*fine,iron_part);
	// 돌마다 거칠기가 다르다. 검은 돌과 밟힌 머리는 매끈하고 틈의 흙은 빛을 되비치지 않는다.
	// 돌이 화소보다 작아지면 볼록함이 거칠기로 넘어간다.
	float blur = smoothstep(.15,1.1,max(fwidth(q.x),fwidth(q.y))/.0125);
	float polish = top*mix(1.,.55,blur)*mix(.45,1.,worn);
	float stone_rough = mix(.94,mix(.58,.30,flint),polish);
	rough = mix(rough,mix(stone_rough,.17+.12*speck,damp),trial);
	if (sky_glow>0.) {
		vec3 to_eye = normalize(mat3(INV_VIEW_MATRIX)*VIEW);
		// 돌 하나하나가 조금씩 기울어 비친 모양이 판마다 어긋난다.
		vec2 tilt = (hash2(floor(cell)+3.)-.5)*.018+(vec2(fine,broad)-.5)*.05*rough;
		vec3 up = normalize(lay+vec3(tilt.x,0.,tilt.y));
		vec3 way = reflect(-to_eye,up);
		vec3 along_way = vec3(dot(way.xz,along),way.y,dot(way.xz,across));
		float face = clamp(dot(to_eye,up),0.,1.);
		float sheen = .04+.96*pow(1.-face,5.);
		// 마른 돌은 비스듬히 봐도 거칠어서 천창을 옅게만 되비친다. 젖은 자리만 또렷하다.
		sheen *= mix(1.,.10,smoothstep(.15,.92,rough))*mix(.12,1.,damp);
		EMISSION = overhead(q,along_way,rough*rough*.55)*min(1.,sheen*mix(1.,1.7,damp))*(1.-joint*.8)*(1.-hollow_part);
		EMISSION += vec3(1.,.56,.24)*lit_glow*shop_glow(spot,way,rough*rough*.5+.03)*min(1.,sheen*mix(1.,2.6,damp))*(1.-joint*.8)*(1.-hollow_part);
		// 비침은 위에서 셈했다. 엔진의 비침까지 세면 마른 바닥이 멀리서 하얗게 뜬다.
		SPECULAR = mix(.08,.25,damp);
	}
	SPECULAR = mix(SPECULAR,mix(.04,.42,polish),trial*(1.-damp));
	if (sunk>0.) {
		// 홈 안은 빛이 덜 들고 모서리는 기울어 빛을 달리 받는다.
		col *= 1.-.55*sunk*(1.-cover);
	}
	if (scanned) {
		// 줄눈과 쇠 덮개를 뺀 돌 면만 오톨도톨하다. 물이 고이면 평평해진다.
		vec2 slope = (along*(bumps.x*.85+bead.z*.42*raw)+across*(bumps.y*.85+bead.w*.42*raw))*(1.-damp*.7)*(1.-iron_part);
		// 새 돌은 잔돌의 볼록한 겉과 그 위의 잔 요철이 볕을 받는다.
		dome = dome*1.5+bumps*.35;
		slope = mix(slope,(along*dome.x+across*dome.y)*(1.-damp*.6)*(1.-iron_part),trial);
		slope += (along*lean.x+across*lean.y)*.55*(1.-cover);
		NORMAL = normalize(mat3(VIEW_MATRIX)*normalize(lay+vec3(slope.x,0.,slope.y)));
	} else if (sunk>0.) {
		vec2 slope = (along*lean.x+across*lean.y)*.55*(1.-cover);
		NORMAL = normalize(mat3(VIEW_MATRIX)*normalize(lay+vec3(slope.x,0.,slope.y)));
	}
	// 이음매에는 군데군데 누런 모래가 차 있다.
	float sand = (1.-smoothstep(.002,.007+px.x,min(near.x,near.y)))*smoothstep(.52,.72,cloud(q+41.,.45))*clamp(1.4-px.x*40.,0.,1.)*(1.-cover);
	col = mix(col,vec3(.125,.105,.074)*(.6+.8*fine),sand*(mouth ? .22 : .65)*(1.-trial));
	// 이웃보다 솟은 판의 옆면은 때가 끼어 어둡다.
	col *= mix(1.,.40,step(.5,part)*step(part,1.5));
	// 호환 렌더러는 색을 화면 값으로 셈한다. 확인용 그림에서만 쓰인다.
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	// 이음매 둘레의 낮은 자리를 정수 자리에 싣는다. 공통 마감(Finish)이 읽고 떼어 내어 빗물을 고이게 한다.
	float low = 1.-smoothstep(.005,.016+.014*fine+max(px.x,px.y),min(near.x,near.y));
	low *= clamp(1.4-max(px.x,px.y)*9.,0.,1.)*smoothstep(.30,.62,cloud(q+21.,.5))*(1.-cover);
	ROUGHNESS = min(rough,.95)+2.+floor(low*8.);
}

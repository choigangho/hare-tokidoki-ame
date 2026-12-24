shader_type spatial;
// 섬과 뭍 사이 좁은 물길. 하늘빛은 하늘 그림에서 그대로 비쳐 와 시각과 날씨를 따라간다.
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"
global uniform vec4 wx_wet;
uniform sampler2D shore : hint_default_white, filter_linear, repeat_disable;
uniform sampler2D relief : hint_default_black, filter_linear, repeat_disable;
uniform vec4 ferry;
uniform vec4 tug = vec4(-5000.,-5000.,1.,0.);
uniform vec2 tug_wake[8];
uniform float thrust;
uniform vec4 berth = vec4(-5000.,-5000.,1.,0.);
// 물 밑에서 올려다본 그림(world/districts/harbor/Afloat.gd). 가까이 있을 때만 쓰고 멀면 아래의 어림으로 넘어간다.
uniform sampler2D mirror_view : hint_default_transparent, filter_linear, repeat_disable;
uniform float mirror_on = 0.;
// 매어 둔 배의 자리(xy)와 뱃머리 쪽(zw, 길이는 배의 크기)
uniform vec4 hulls[10];
// 물결의 시계(초). 배가 같은 물결을 타도록 Afloat.gd 가 넣는다. 음수면 엔진의 시계를 쓴다.
uniform float clock = -1.;
// 물결을 실제로 솟게 하는 부두 앞(world/districts/harbor/Swell.gd). 부두 좌표로 가운데(xy)와 반폭(zw)
uniform vec4 lively = vec4(0.);
// 물결 64개의 붙박이 값(HareSwell.table). 방향에 파수를 곱한 것(xy), 빠르기(z), 파수의 역수(w). 화소마다 다시 셈하지 않는다.
uniform vec4 ways[64];
varying vec2 sea;
varying float lift;
// 햇빛 계산에 넘기는 값: 물결 면(시점 기준), 면의 거칠기, 거품과 안개를 뺀 물의 몫
varying vec3 facet;
varying float spread;
varying float bare;
// 격자는 512칸마다 되풀이된다. 오래 흘러도 무늬가 뭉개지지 않는다.
float hash(vec2 p) {
	vec3 q = fract(mod(p,512.).xyx*vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 b = floor(p);
	vec2 u = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(hash(b),hash(b+vec2(1,0)),u.x),mix(hash(b+vec2(0,1)),hash(b+vec2(1,1)),u.x),u.y);
}
// 값(x)과 기울기(yz)를 함께 돌려주는 결
vec3 noise_slope(vec2 p) {
	vec2 b = floor(p);
	vec2 f = fract(p);
	vec2 u = f*f*(3.-2.*f);
	vec2 du = 6.*f*(1.-f);
	float a = hash(b), c = hash(b+vec2(1,0)), d = hash(b+vec2(0,1)), e = hash(b+vec2(1,1));
	float k = a-c-d+e;
	return vec3(mix(mix(a,c,u.x),mix(d,e,u.x),u.y),du*vec2(c-a+k*u.y,d-a+k*u.x));
}

// 실제로 솟는 물결은 1.4m 보다 긴 다섯 겹이다. 그보다 짧은 것은 결로만 그린다.
const int SWELL_BANDS = 5;
// 짧은 물길에서 자라는 풍랑. 물길 1.5km 기준으로 유의파고는 풍속의 약 .02배,
// 가장 센 물결의 길이는 .8*풍속^(2/3) m 다(SMB 식). 3m/s 에 6cm, 9m/s 에 18cm.
// 방향과 길이는 붙박아 두고 세기만 바람을 따르게 해, 바람이 돌아도 무늬가 휩쓸리지 않는다.
// 돌려주는 값: 기울기(xy), 높이(z), 화소보다 잘아 못 그린 기울기의 분산(w)
vec4 wind_waves(vec2 p,vec2 px,vec2 py,float steady,float local,float open_water,float rain,float t,int bands) {
	vec4 sum = vec4(0.);
	float peak = .8*pow(max(steady,.3),.667)*mix(.6,1.,open_water);
	float length_m = 8.7;
	vec2 at = p;
	for (int i=0;i<bands;i++) {
		// 긴 물결은 평균 풍속을, 잔물결은 지나가는 돌풍을 바로 따른다.
		float quick = smoothstep(2.6,.6,length_m);
		float u = mix(steady,local,quick);
		float ratio = length_m/peak;
		float energy = .00040*u*exp(-1.1*ratio*ratio)*(1.+1.5*exp(-7.*(ratio-.75)*(ratio-.75)));
		// 바람이 약하면 잔물결이 아예 일지 않는다.
		energy *= mix(1.,smoothstep(.7,2.6,u),quick);
		// 굵은 비는 짧은 물결을 눌러 죽인다.
		energy *= 1.-.5*rain*smoothstep(1.6,.5,length_m);
		// 바람이 없어도 지나간 배와 조류의 느린 일렁임은 남는다.
		energy += .00005*smoothstep(1.2,3.,length_m);
		for (int j=0;j<8;j++) {
			float n = float(i*8+j);
			vec4 way = ways[i*8+j];
			vec2 wave = way.xy;
			vec2 dir = wave*way.w;
			float facing = max(0.,dot(dir,wx_wind.xy));
			// 바람을 거스르는 잔물결은 없는 것과 같다.
			if (i>3 && facing<=0.) continue;
			float share = .30*facing*facing+.012;
			float grain = abs(dot(px,wave))+abs(dot(py,wave));
			float seen = 1.-smoothstep(.9,2.8,grain);
			float power = energy*share*2.;
			sum.w += power*.5*(1.-seen*seen);
			if (seen<=0.) continue;
			float slope = sqrt(power)*seen;
			float phase = dot(at,wave)-way.z*t+n*2.4;
			float s = sin(phase), c = cos(phase);
			// 마루는 좁고 골은 넓게 모은다.
			at += dir*(s*slope*way.w*.9);
			sum.xy += dir*c*slope;
			sum.z += s*slope*way.w;
		}
		length_m *= .64;
	}
	return sum;
}

float sea_clock() {
	return clock<0. ? mod(TIME,3600.) : clock;
}

// 그 자리의 바람과 물가. 휘어짐(x), 얼룩(y), 돌풍(z), 풍속(w)
vec4 wind_over(vec2 p) {
	float bend = noise(p*.021)-.5;
	float gust = gust_wave(p+vec2(34.,-27.)*bend);
	float patches = noise(p*.047-mod(wx_run.xy*.035,512.))+.5*noise(p*.13-mod(wx_run.xy*.09,512.))-.75;
	return vec4(bend,patches,gust,wx_wind.z*max(.06,1.+wx_wind.w*(gust+1.1*patches)));
}

float offing(vec2 p,vec4 air) {
	vec2 uv = (vec2(p.x,-p.y)+vec2(2105.,2205.)+6.*air.xy)/vec2(4560.,3610.);
	return textureLod(shore,uv,0.).r;
}

void vertex() {
	sea = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
	lift = 0.;
	if (lively.z>0.) {
		// 메시는 부두에 맞춰 놓여 있어 VERTEX 가 곧 부두 좌표다.
		vec2 inside = lively.zw-abs(VERTEX.xz-lively.xy);
		float share = smoothstep(1.,11.,min(inside.x,inside.y));
		if (share>0.) {
			vec4 air = wind_over(sea);
			// 격자가 성긴 먼 줄에서는 칸보다 잔 물결을 빼야 삐죽거리지 않는다. HareSwell.gap 과 같은 식이다.
			vec2 along = normalize(MODEL_MATRIX[0].xz)*.33;
			vec2 away = normalize(MODEL_MATRIX[2].xz)*clamp((VERTEX.z-13.)*(VERTEX.z-13.)/500.,.25,3.);
			lift = share*wind_waves(sea,along*.5,away*.5,wx_wind.z,air.w,smoothstep(0.,.5,offing(sea,air)),wx_wet.y,sea_clock(),SWELL_BANDS).z;
			VERTEX.y += lift;
		}
	}
}

// 부서지는 물마루. 한 번 부서지면 바람 쪽으로 달리다 멎고, 지나온 자리에 거품을 남긴다.
// 돌려주는 값: 거품의 짙기(x), 갓 부서진 물마루(y), 거품 무늬를 입힐 자리(zw, 바람 방향으로 늘어짐)
vec4 whitecaps(vec2 p,float local,float crest,float t) {
	const float CELL = 4.6;
	vec4 best = vec4(0.,0.,p);
	float often = smoothstep(4.6,15.,local)*.62;
	if (often<=0.) return best;
	vec2 across = vec2(-wx_wind.y,wx_wind.x);
	vec2 cell = floor(p/CELL);
	for (int i=0;i<9;i++) {
		vec2 b = cell+vec2(float(i%3),float(i/3))-1.;
		float one = hash(b+5.);
		float beat = t/(4.6+1.8*one)+one*23.;
		float turn = floor(beat);
		float pick = hash(b+turn*3.7+11.);
		if (pick>often) continue;
		float age = fract(beat)*(4.6+1.8*one);
		vec2 off = p-(b+.15+.7*vec2(hash(b.yx+turn*2.3),hash(b+turn*5.1+3.)))*CELL;
		float big = mix(.45,1.25,hash(b+turn*1.9+7.))*mix(.75,1.15,smoothstep(6.,13.,local))*smoothstep(0.,.12,often-pick+.02);
		float a = dot(off,wx_wind.xy);
		float c = dot(off,across);
		// 물마루는 곧지 않고 안쪽으로 휘며 군데군데 끊긴다.
		float wander = noise(vec2(c*1.3,one*40.+turn))*.65+noise(vec2(c*3.9,one*70.-turn))*.35-.5;
		const float SPEED = 1.75;
		const float RUN = 1.05;
		float front = SPEED*min(age,RUN)-.11*c*c/big+.95*wander;
		float width = 1.25*big*smoothstep(-.1,.45,age)*(1.+.12*age);
		float inside = 1.-smoothstep(width*.3,width,abs(c)+.6*wander);
		if (inside<=0.) continue;
		float ahead = a-front;
		float live = 1.-smoothstep(RUN*.7,RUN*1.25,age);
		float lip = smoothstep(-.42*big,-.04,ahead)*(1.-smoothstep(-.02,.07,ahead))*inside*live*smoothstep(-.6,.7,crest);
		// 거품은 먼저 부서진 뒤쪽부터 삭는다.
		float past = age-clamp((a+.11*c*c/big)/SPEED,0.,RUN);
		float left = (1.-smoothstep(-.25,.05,ahead))*smoothstep(-1.1-.25*age,.15,a+.11*c*c/big)*inside;
		left *= .66*exp(-max(past,0.)*.62)*(1.-smoothstep(3.6,4.6,age));
		float thick = max(lip,left);
		if (thick>best.x) best = vec4(thick,lip,vec2(a*(1.-.10*min(age,3.)),c)+vec2(one,pick)*31.);
	}
	return best;
}

// 거품막. 크고 작은 방울이 맞닿은 그물로, 구멍이 뚫려 가며 사라진다. 0(구멍)~1(막)
float froth(vec2 p,float size_m) {
	vec2 q = p/size_m;
	vec2 b = floor(q);
	vec2 f = q-b;
	float first = 9., second = 9.;
	for (int i=0;i<9;i++) {
		vec2 o = vec2(float(i%3),float(i/3))-1.;
		vec2 d = o+.1+.8*vec2(hash(b+o),hash((b+o).yx+37.))-f;
		float len = dot(d,d);
		if (len<first) { second = first; first = len; }
		else second = min(second,len);
	}
	return 1.-clamp((sqrt(second)-sqrt(first))*1.55,0.,1.);
}

// 빗방울이 만든 동그란 물결. 기울기(xy)와 튀어 오른 물방울(z)
vec3 rain_rings(vec2 p,float size_m,float share,float t,float seed) {
	vec2 cell = floor(p/size_m);
	vec3 sum = vec3(0.);
	for (int i=0;i<4;i++) {
		vec2 b = cell+vec2(float(i&1),float(i>>1))-step(fract(p/size_m),vec2(.5));
		float one = hash(b+seed);
		float beat = t*(1.3+.6*one)+one*17.;
		float turn = floor(beat);
		float age = fract(beat);
		vec2 luck = vec2(hash(b+turn*3.1+seed),hash(b.yx+turn*5.3+seed));
		if (hash(b+turn*7.7+seed)>share) continue;
		vec2 off = p-(b+.25+.5*luck)*size_m;
		float r = length(off);
		float edge = r-age*size_m*.62;
		float ring = sin(edge*TAU/(size_m*.17))*exp(-edge*edge*90./(size_m*size_m));
		sum.xy += off/max(r,.001)*ring*(1.-age)*(1.-age);
		sum.z += (1.-smoothstep(.004,.016,r))*(1.-smoothstep(.0,.16,age));
	}
	return sum;
}

// 수면에서 시선을 위로 꺾어 맞은편 지형과 수관에 닿는지 본다.
// 첫 표본은 해안까지의 최단 거리에서 시작하고 먼 산으로 갈수록 간격을 벌린다.
float bank_image(vec2 ray, float slope, float deep, float jitter) {
	float reach = max(3.,deep*212.5-6.);
	float cover = 0.;
	float stride = 9.;
	for (int i=0;i<14;i++) {
		float step_m = reach+stride*jitter;
		vec2 at = sea+step_m*ray;
		vec2 uv = (vec2(at.x,-at.y)+vec2(2105.,2205.))/vec2(4560.,3610.);
		float roof = textureLod(relief,uv,0.).r*255.;
		float height = step_m*slope;
		float hit = smoothstep(-1.4,2.1,roof-height)*smoothstep(.25,3.,roof);
		cover = max(cover,hit*(1.-smoothstep(64.,540.,step_m)));
		reach += stride;
		stride *= 1.22;
	}
	return cover;
}

// 배의 길이와 폭을 바라보는 방향에 투영해, 옆에서 본 선실과 뱃머리의 폭을 달리한다.
vec4 ferry_image(vec4 tone, vec2 ray, vec2 rel, float slope, vec2 chop) {
	float ahead = -dot(rel,ray);
	if (ahead<1. || ahead>640.) {
		return tone;
	}
	vec2 side = vec2(-ray.y,ray.x);
	vec2 facing = abs(vec2(dot(side,ferry.zw),dot(ray,ferry.zw)));
	float span_m = dot(facing,vec2(14.4,5.));
	float depth_m = dot(facing,vec2(5.,14.4));
	float x = abs(dot(rel,side)+chop.x*min(5.,1.1+.055*ahead));
	float y = (ahead-depth_m)*slope+chop.y*1.7;
	float body = (1.-smoothstep(span_m-1.,span_m+1.,x))*(1.-smoothstep(1.6,2.2,y));
	float cabin = (1.-smoothstep(-.6,.6,x-dot(facing,vec2(9.7,4.))))*(1.-smoothstep(4.5,5.1,y));
	float bridge = (1.-smoothstep(2.8,4.,x))*(1.-smoothstep(6.6,7.6,y));
	vec3 tint = mix(vec3(.26,.051,.026),vec3(.03,.16,.155),smoothstep(1.3,2.,y));
	tint = mix(tint,vec3(.62,.68,.64),.78*smoothstep(2.9,4.5,y));
	float fade = smoothstep(-.4,.45,y)*(1.-smoothstep(46.,305.,ahead));
	return mix(tone,vec4(tint*.45,1.),max(body,max(cabin,bridge))*.62*fade);
}

// 안벽의 윗면보다 높이 보이는 등실과 기둥만 색을 드리운다.
vec4 pier_image(vec4 tone, vec2 ray, vec2 offset, float slope, vec2 chop, vec3 paint) {
	float ahead = dot(offset,ray);
	float height = ahead*slope+chop.y*1.35;
	float side = abs(dot(offset,vec2(-ray.y,ray.x))+chop.x*(.65+ahead*.092));
	float edge = 1.-smoothstep(.42,1.1+ahead*.026,side);
	float visible = smoothstep(1.94,2.84,height)*(1.-smoothstep(8.,9.1,height));
	return mix(tone,vec4(paint,1.),edge*visible*.67*(1.-smoothstep(24.,92.,ahead)));
}

// 가까운 항적 구간을 따라 물거품이 넓어진다. 선회할 때도 선미와 항적이 이어진다.
vec4 tug_image(vec4 tone,vec2 ray,float slope,vec2 chop){
	vec2 offset = sea-tug.xy;
	float ahead = -dot(offset,ray);
	if(ahead>0. && ahead<205.){
		vec2 side = vec2(-ray.y,ray.x);
		float span_m = 3.4+6.1*abs(dot(side,tug.zw));
		float x = abs(dot(offset,side)+chop.x*(.63+.038*ahead));
		float h = max(0.,ahead-span_m*.55)*slope+chop.y*1.27;
		float hull = (1.-smoothstep(span_m-.6,span_m+1.,x))*(1.-smoothstep(1.32,2.49,h));
		float cabin = (1.-smoothstep(2.3,4.86,x))*(1.-smoothstep(5.3,6.45,h));
		vec3 paint = mix(vec3(.017,.089,.101),vec3(.64,.71,.63),smoothstep(1.6,2.9,h));
		paint = mix(paint,vec3(.735,.42,.13),smoothstep(4.8,5.6,h));
		tone = mix(tone,vec4(paint*.45,1.),.65*max(hull,cabin)*(1.-smoothstep(42.,205.,ahead)));
	}
	return tone;
}

// 예인선 밑 그늘(x)과 항적의 거품(y)
vec2 tug_track(vec2 chop,float foam) {
	vec2 offset = sea-tug.xy;
	if(dot(offset,offset)>5184.)return vec2(1.,0.);
	float along = dot(offset,tug.zw);
	float across = abs(dot(offset,vec2(-tug.w,tug.z)));
	float shadow = (1.-smoothstep(8.,12.,abs(along)))*(1.-smoothstep(3.,6.,across+chop.x));
	float dim = 1.-.64*shadow;
	float dist = 1e5;
	float trail = 0.;
	for(int i=0;i<7;i++){
		vec2 a = sea-tug_wake[i];
		vec2 b = tug_wake[i+1]-tug_wake[i];
		float u = clamp(dot(a,b)/max(.01,dot(b,b)),0.,1.);
		vec2 delta = a-b*u;
		float d = dot(delta,delta);
		if(d<dist){
			dist = d;
			trail = float(i)+u;
		}
	}
	float speed = length(tug_wake[1]-tug_wake[0])/9.;
	// 항적이 오래될수록 잔물결이 희게 부서진 자리를 잠식한다.
	float age = smoothstep(1.25,7.,trail);
	float bubbles = noise(sea*vec2(1.68,1.32)+vec2(-.17,.22)*TIME);
	float swirl = noise(sea*.46+chop*.35+TIME*.054);
	float radius = sqrt(dist)+foam*1.74+(swirl-.5)*(1.15+3.5*age);
	float bow = (1.-smoothstep(.23,1.45,abs(across-3.76+.213*along+foam)))*smoothstep(-3.,1.,along)*(1.-smoothstep(8.,11.,along));
	float axis = radius-3.42-1.95*trail*speed;
	float ripple_edge = abs(axis+.57*sin(4.2*trail+chop.y));
	float crest = (1.-smoothstep(.24,1.92,ripple_edge))*smoothstep(-2.,0.,-along);
	float inner = (1.-smoothstep(.22,1.47,abs(axis+2.2)))*smoothstep(1.,3.,trail);
	float jet = radius/(1.1+.54*trail);
	float churn = smoothstep(7.,10.,-along)*(1.-smoothstep(.24,1.65,jet));
	float broken = smoothstep(.1+.38*age,.68+.14*age,.45*swirl+.39*bubbles+.16*foam+.12);
	float wake = max(churn,max(crest,inner*.53))*(1.-age)*(.23+.77*broken);
	return vec2(dim,clamp(speed*max(bow,wake)*(.75+.23*foam),0.,1.));
}

// 가장 가까운 뱃전까지의 거리(m). 물 밑은 음수
float hull_gap() {
	float best = 50.;
	for (int i=0;i<10;i++) {
		vec2 off = sea-hulls[i].xy;
		if (dot(off,off)>49.) continue;
		float big = max(length(hulls[i].zw),.01);
		vec2 dir = hulls[i].zw/big;
		vec2 p = vec2(dot(off,dir),abs(dot(off,vec2(-dir.y,dir.x))))/big;
		// 뒤는 뭉툭하고 앞은 뾰족하다. 물에 닿는 높이의 폭을 따른다.
		float wide = .98*sqrt(clamp(1.-pow(max(p.x+.6,0.)/4.95,2.6),0.,1.))*mix(.80,1.,smoothstep(-4.,-1.2,p.x));
		float gap = max(p.y-wide,max(-4.02-p.x,p.x-4.35));
		best = min(best,gap*big);
	}
	return best;
}

void fragment() {
	float d = length(VERTEX);
	float t = sea_clock();
	vec2 px = dFdx(sea);
	vec2 py = dFdy(sea);
	vec2 sight = sea-CAMERA_POSITION_WORLD.xz;
	float range_m = max(.01,length(sight));
	vec2 bearing = sight/range_m;
	vec2 side = vec2(-bearing.y,bearing.x);
	float slope = max(.0,CAMERA_POSITION_WORLD.y-.25)/range_m;
	float falling = wx_wet.y;

	// 물 위의 바람. 돌풍이 지난 자리는 잔물결이 일어 어둡고, 비껴간 자리는 매끈하다.
	vec4 air = wind_over(sea);
	float gust = air.z;
	float local = air.w;
	float deep = offing(sea,air);
	float bank = 1.0-smoothstep(.03,.34,deep);

	vec4 waves = wind_waves(sea,px,py,wx_wind.z,local,smoothstep(0.,.5,deep),falling,t,8);
	vec2 tilt = waves.xy;
	float loose = waves.w;
	// 손바닥만 한 잔결. 돌풍을 따라 짙어진다.
	float pixel = max(length(px),length(py));
	float fine = sqrt(.0011*local*smoothstep(.6,2.4,local)*(1.-.5*falling));
	float near = 1.-smoothstep(.05,.22,pixel);
	if (near>0.) {
		vec2 drift = wx_run.xy;
		// 셋을 서로 다른 쪽으로 돌려 겹쳐 격자가 드러나지 않게 한다.
		vec2 a = noise_slope(sea*3.7-mod(drift*.62+vec2(.31,.17)*t,512.)).yz;
		mat2 turn = mat2(vec2(.6,.8),vec2(-.8,.6));
		vec2 b = noise_slope(turn*sea*8.3-mod(turn*drift*1.2+vec2(-.42,.53)*t,512.)).yz*turn;
		vec2 c = noise_slope(turn*turn*sea*17.-mod(turn*turn*drift*2.1+vec2(.6,.35)*t,512.)).yz*turn*turn;
		tilt += (a+b+c*.7*smoothstep(.10,.03,pixel))*fine*1.15*near;
	}
	loose += fine*fine*(1.2-near);
	// 멀어서 낱낱이 보이지 않는 물결은 화소에 맞춘 크기의 결로 남겨, 바다가 민판이 되지 않게 한다.
	float blur = sqrt(max(length(px)*length(py),1e-6))*3.;
	float level = log2(max(blur,.12));
	float size_m = exp2(floor(level));
	vec2 flow = vec2(.23,-.31)*t;
	vec2 grain = mix(noise_slope((sea-flow)/size_m).yz,noise_slope((sea-flow)/(size_m*2.)).yz,fract(level));
	tilt += grain*sqrt(loose)*.62;
	loose *= .72;

	// 비. 가까이는 동그란 물결, 멀리는 고르게 거칠어져 윤기가 죽는다.
	float drops = 0.;
	float rim_light = 0.;
	if (falling>0.) {
		float seen = 1.-smoothstep(.02,.075,pixel);
		if (seen>0.) {
			float share = mix(.18,.95,falling);
			vec3 ring = rain_rings(sea,.46,share,t,3.)+rain_rings(sea+.13,.29,share,t,41.)+rain_rings(sea-.07,.19,share*falling,t,83.);
			tilt += ring.xy*.62*seen;
			// 물결 테두리는 하늘이 밝은 쪽만 희게 도드라진다.
			rim_light = dot(ring.xy,vec2(.6,.8))*seen;
			drops = ring.z*seen;
		}
		loose += mix(.0015,.020,falling)*(1.-.6*seen);
	}

	// 흰 파도. 돌풍이 5m/s 를 넘으면 드문드문 부서지고, 세질수록 문턱이 낮아진다.
	float rms = .005*max(wx_wind.z,.5);
	float swell = clamp(waves.z/rms,-3.,3.);
	vec2 slide = wx_run.xy*.03;
	float torn = noise(sea*2.6-mod(slide*2.6,512.))*.42+noise(sea*6.7-mod(slide*6.7,512.)+.8*waves.xy)*.33+noise(sea*17.3-mod(slide*17.3,512.))*.25;
	float far_crest = smoothstep(1.1,3.,pixel);
	float foam = 0.;
	if (far_crest<1.) {
		vec4 cap = whitecaps(sea,local*(1.-.10*falling),swell,t);
		if (cap.x>.01) {
			vec2 at = cap.zw+.22*vec2(torn-.5,noise(sea*3.1+7.)-.5)+.10*waves.xy;
			// 가까이서는 방울까지, 멀어지면 짙기만 남긴다.
			float fine_seen = 1.-smoothstep(.02,.07,pixel);
			float web = froth(at*vec2(.62,1.),.30);
			web = web*.55+.45*mix(.5,froth(at*vec2(.75,1.)+3.7,.105),fine_seen);
			web = mix(web*.72+torn*.42,.55,smoothstep(.08,.5,pixel));
			float cut = 1.-cap.x;
			foam = smoothstep(cut-.06,cut+.24,web)*mix(.55,1.,smoothstep(.2,.8,cap.x));
			foam = max(foam,cap.y*(.72+.28*torn));
		}
	}
	if (far_crest>0.) {
		// 아주 멀면 부서진 자리만 희끗한 점으로 남는다.
		float group = noise(sea*.23-mod(wx_run.xy*.028,512.))+noise(sea*.41+vec2(.13,-.09)*t)-1.;
		float rise = (noise(sea*vec2(.71,.63)-mod(wx_run.xy*.09,512.))*2.-1.)*2.5+group*1.35;
		float speck = smoothstep(.1,1.2,rise-15./max(local,.5)-.35*falling+(torn-.5)*2.-2.*smoothstep(6.5,4.5,local));
		foam = mix(foam,speck*.8,far_crest);
	}

	// 맞은편 산과 지붕, 배가 비친다. 물결이 거칠수록 세로로 길게 부서진다.
	vec2 chop = clamp(vec2(dot(tilt,side),dot(tilt,bearing))*6.,vec2(-1.7),vec2(1.7));
	float calm = 1.-smoothstep(.006,.05,loose+dot(tilt,tilt)*.3);
	vec4 mirror = vec4(0.);
	float rough_guess = 1.-mirror_on;
	if (d<1250. && slope<.39 && rough_guess>0.) {
		vec2 ray = bearing+side*chop.x*.071;
		float tilted = max(.001,slope*(1.+.44*chop.y)+.082*chop.y+.5*sqrt(loose));
		float image = bank_image(ray,tilted,deep,clamp(.47+.29*chop.x,.04,.96));
		float strength = mix(.55,.86,calm)*(1.-smoothstep(.07,.39,slope))*(1.-smoothstep(650.,1250.,d));
		mirror = vec4(.035,.058,.040,1.)*image*strength*rough_guess;
	}
	float shade = 1.;
	float ripple = chop.x*.7;
	float glitter = .5+.4*chop.y;
	// 배와 안벽이 드리우는 그늘. 물결의 방향에 맞춰 가장자리만 흔들린다.
	vec2 offset = sea-berth.xy;
	if (dot(offset,offset)<676.) {
		vec2 local_at = vec2(dot(offset,berth.zw),dot(offset,vec2(-berth.w,berth.z)));
		float land = (1.-smoothstep(-1.95,.49,local_at.y+.2*chop.y))*(1.-smoothstep(17.6,19.,abs(local_at.x+2.4)));
		float hull = length((local_at-vec2(.09,.04)+vec2(ripple*.19,chop.y*.2))/vec2(4.69,1.51));
		shade *= 1.-.54*max(land,1.-smoothstep(.58,1.43,hull));
	}
	// 부두와 같은 좌표계에서 양쪽 안벽까지 거리를 잰다.
	if (dot(offset,offset)<16384.) {
		vec2 across_pier = vec2(-berth.w,berth.z);
		vec2 quay = vec2(dot(offset,berth.zw),dot(offset,across_pier))+vec2(2.4,17.935);
		vec2 ray = vec2(dot(bearing,berth.zw),dot(bearing,across_pier));
		vec2 left = max(abs(quay-vec2(-52.5,30.5))-vec2(23.5,12.5),vec2(0.));
		vec2 right = max(abs(quay-vec2(74.,32.5))-vec2(28.,12.5),vec2(0.));
		float gap = min(length(left),length(right));
		shade *= .47+.53*smoothstep(.15,6.8,gap+chop.x*.98);
		// 물결이 밀려와 닿은 안벽에만 가는 거품이 인다.
		float brink = quay.x>18. ? 20. : quay.x<-18. ? 18. : 16.;
		float wall = min(gap,max(0.,quay.y-brink));
		if (wall<1.2) {
			float slap = smoothstep(3.5,11.,wx_wind.z);
			float reach = .05+slap*(.10+.45*smoothstep(-.3,1.8,swell));
			foam = max(foam,slap*(1.-smoothstep(reach*.4,reach,wall+.5*(torn-.5)))*smoothstep(.28,.62,torn+.12));
		}
		mirror = pier_image(mirror,ray,vec2(-31.5,40.)-quay,slope,chop,vec3(.12,.022,.015));
		mirror = pier_image(mirror,ray,vec2(49.,42.)-quay,slope,chop,vec3(.37,.36,.32));
	}
	// 수리장 선체 아래 그늘과 파도에 끊어지는 반영. 선체 앞면까지 시선을 연장한다.
	vec2 yard = sea-vec2(342.,271.);
	if (abs(yard.x)<36. && abs(yard.y)<15.) {
		float edge = max(abs(yard.x)-26.,abs(yard.y)-5.+max(0.,-yard.x-14.)*.29);
		shade *= 1.-.65*(1.-smoothstep(-.7,5.,edge+ripple*1.35));
	}
	if (sight.y>0. && sea.y<266. && sea.y>55.) {
		float ratio = (266.-sea.y)/max(.01,sight.y);
		vec2 image = vec2(sea.x+ratio*sight.x,(CAMERA_POSITION_WORLD.y-.25)*ratio);
		image += vec2(4.*ripple,1.35*ripple+2.2*glitter-.97);
		float metal = (1.-smoothstep(25.,29.,abs(image.x-342.)))*(1.-smoothstep(3.6,6.,image.y));
		float cabin = (1.-smoothstep(3.,6.,abs(image.x-362.)))*(1.-smoothstep(9.,13.,image.y));
		float seen = smoothstep(55.,191.,sea.y)*mix(.22,.62,calm);
		mirror = mix(mirror,vec4(.022,.040,.048,1.),metal*seen);
		mirror = mix(mirror,vec4(.27,.31,.31,1.),cabin*seen*.64);
	}
	// 양방향 연락선. 항적은 출발할 때 길어지고 접안하면서 짧아진다.
	vec2 rel = sea-ferry.xy;
	mirror = ferry_image(mirror,bearing,rel,slope,chop);
	mirror = tug_image(mirror,bearing,slope,chop);
	float along = dot(rel,ferry.zw);
	float across = abs(dot(rel,vec2(-ferry.w,ferry.z)));
	float speed = abs(thrust);
	float stern = -along*sign(thrust)-11.0;
	float turbulence = .9*(torn-.5)+.35*chop.y;
	float trail = 1.0-smoothstep(13.0*speed,80.0*speed+.01,stern);
	float churn = smoothstep(-4.0,3.0,stern)*(1.0-smoothstep(1.3,5.8,across+1.9*turbulence));
	float bow = stern+24.0;
	float crest = abs(across-3.8-.245*bow+1.18*turbulence);
	float arms = (1.0-smoothstep(.38,2.45,crest))*smoothstep(-1.0,4.0,bow);
	float shadow = (1.0-smoothstep(11.,16.,abs(along)))*(1.0-smoothstep(4.,9.,across+ripple));
	shade *= 1.0-.57*shadow;
	foam = max(foam,clamp(speed*trail*max(churn,arms)*(.75+.23*turbulence),0.,1.)*smoothstep(.1,.6,torn+.25));
	vec2 track = tug_track(chop,turbulence);
	shade *= track.x;
	mirror *= rough_guess;
	// 뱃전 둘레의 어두운 틈과, 물결이 부딪쳐 생기는 가는 거품 선
	float gap = hull_gap()+.05*chop.y;
	if (gap<2.) {
		shade *= .42+.58*smoothstep(-.05,.55,gap);
		float slap = smoothstep(.8,7.,wx_wind.z);
		float line = smoothstep(-.10,.0,gap)*(1.-smoothstep(.03+.05*slap,.09+.30*slap,gap+.18*slap*(torn-.5)));
		foam = max(foam,line*mix(.16,.75*smoothstep(.3,.6,torn+.12),slap));
	}
	foam = max(foam,track.y);

	// 물빛. 물가는 옅은 녹색, 물길 가운데는 짙은 청록. 큰비에는 흙물이 섞여 탁해진다.
	vec3 body = mix(vec3(.026,.049,.038),vec3(.011,.043,.053),smoothstep(.05,.7,deep));
	body += vec3(.006,.030,.026)*smoothstep(.4,2.6,swell)*smoothstep(2.,9.,wx_wind.z)*near;
	body = mix(body,vec3(.060,.070,.052),smoothstep(.35,1.,falling*wx_wet.x)*mix(.6,.3,deep));
	// 부서지는 빗방울이 수면을 뿌옇게 한다.
	body += vec3(.050,.056,.058)*falling*falling*(.7+.5*clamp(gust,-1.,1.));
	body *= shade;
	body = max(body*(1.+.5*rim_light)+vec3(.050,.055,.056)*rim_light,vec3(.004));

	// 멀수록 하늘 끝의 빛깔로 풀린다. 하늘 그림을 그대로 비춰, 하늘이 바뀌어도 수평선이 맞는다.
	float haze = 1.-exp(-d*.00086);
	vec2 edge = abs(sea-vec2(175.,400.))/vec2(2260.,1780.);
	float rim = max(smoothstep(.83,1.,max(edge.x,edge.y)),smoothstep(2040.,2550.,d));
	haze = mix(haze,1.,rim);

	// 비스듬히 보면 이쪽으로 기운 물결 면만 보인다. 비친 하늘이 물결의 거칠기만큼 위로 올라간다.
	vec3 eye = normalize(vec3(-sight.x,CAMERA_POSITION_WORLD.y-.25,-sight.y));
	vec2 wave_tilt = tilt;
	tilt *= 1.-haze;
	vec3 n = normalize(vec3(-tilt.x,1.,-tilt.y));
	vec3 r = reflect(-eye,n);
	// 바람이 멎은 물의 느린 일렁임은 낮은 하늘까지 끌어와 비춘다. 저녁에 발밑의 물에도 노을빛이 든다.
	float still = 1.-smoothstep(.4,2.6,wx_wind.z);
	r.y = max(abs(r.y)*mix(1.,.34,still*smoothstep(.12,.6,eye.y)),.015)+1.15*sqrt(loose)*(1.-smoothstep(.1,.6,eye.y))*(1.-haze);
	n = normalize(normalize(r)+eye);

	float white = max(foam*mix(1.,.72,falling),min(1.,drops)*.30)*(1.-haze);
	vec3 skin = mix(body*(1.-mirror.a)+mirror.rgb,vec3(.74,.78,.77)*mix(.75,1.,shade),white)*(1.-haze);
	// 안개의 몫만큼 거울이 되게 하되, 물빛은 남은 몫만큼만 햇빛을 받게 나눈다.
	ALBEDO = skin+haze;
	METALLIC = haze/(haze+dot(skin,vec3(.3333))+.0001);
	facet = normalize((VIEW_MATRIX*vec4(-wave_tilt.x,1.,-wave_tilt.y,0.)).xyz);
	spread = 2.*loose+.0025+.0006*local;
	bare = (1.-white)*(1.-haze)*shade;
	// 잔잔한 물은 거울에 가깝다. 바람이 멎을수록 하늘과 배가 또렷이 비친다.
	float clear_water = (1.-white)*mix(.45,1.,shade);
	vec4 seen_below = vec4(0.);
	if (mirror_on>0.) {
		// 물결 면이 이쪽으로 기울수록 더 높은 곳이 비친다. 못 그린 잔결만큼 위아래로 번진다.
		vec2 lens = vec2(PROJECTION_MATRIX[0][0],abs(PROJECTION_MATRIX[1][1]))*.5;
		vec2 bend_uv = vec2(2.*eye.y*dot(wave_tilt,side),-2.*dot(wave_tilt,bearing))*lens;
		// 솟은 물은 그만큼 배의 높은 곳을 비춘다.
		bend_uv.y -= 2.*lift/max(d,.5)*lens.y;
		vec2 at = vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+bend_uv;
		float smear = 1.6*sqrt(loose)*lens.y;
		float jitter = hash(floor(FRAGCOORD.xy))-.5;
		for (int i=0;i<5;i++) {
			float o = (float(i)-2.+jitter*.9)*.5;
			seen_below += textureLod(mirror_view,clamp(at+vec2(.12*o,o)*smear,vec2(.001),vec2(.999)),0.)*.2;
		}
		seen_below *= mirror_on;
	}
	SPECULAR = mix(.27,.94,still)*(1.-mirror.a)*clear_water*(1.-seen_below.a);
	float base = mix(.02,.14,still);
	float face = clamp(dot(eye,normalize(vec3(-wave_tilt.x,1.,-wave_tilt.y))),.04,1.);
	EMISSION = seen_below.rgb*(base+(1.-base)*pow(1.-face,5.))*clear_water*(1.-haze);
	ROUGHNESS = mix(clamp(pow(2.*loose+.0006,.25),.10,.62),.85,white);
	ROUGHNESS = mix(ROUGHNESS,.35,haze);
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	// 하늘이 트인 물 위다. AO 를 직접 적어 두면 Finish.gd 가 지붕 밑 그늘을 덧입히지 않는다.
	AO = 1.;
}

// 햇빛은 물결 면의 기울기가 고르게 흩어진 만큼만 되비친다. 바람이 잔잔하면 좁고 눈부시고, 세면 넓고 엷다.
void light() {
	float lit = max(dot(NORMAL,LIGHT),0.);
	DIFFUSE_LIGHT += lit*ATTENUATION*LIGHT_COLOR/PI;
	if (SPECULAR_AMOUNT>0.) {
		vec3 h = normalize(VIEW+LIGHT);
		float c = max(dot(facet,h),.05);
		float lean = (1.-c*c)/(c*c);
		float share = exp(-lean/spread)/(PI*spread*c*c*c*c);
		float f = .02+.98*pow(1.-clamp(dot(VIEW,h),0.,1.),5.);
		float glint = share*f/(4.*max(dot(facet,VIEW),.12));
		// 구름에 가려 약해진 해는 수면에 둥근 빛을 남기지 않는다.
		float open_sun = smoothstep(.5,1.7,max(LIGHT_COLOR.r,LIGHT_COLOR.g)/PI);
		SPECULAR_LIGHT += open_sun*min(glint*.6,1.1)*bare*step(0.,dot(facet,LIGHT))*ATTENUATION*LIGHT_COLOR*SPECULAR_AMOUNT;
	}
}

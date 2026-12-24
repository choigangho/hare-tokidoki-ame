shader_type sky;
render_mode use_half_res_pass;
// 낮의 파란 하늘, 해가 낮을 때의 노을과 박명, 뭉게구름, 비구름, 별과 달. 값은 world/weather/Sky.gd 가 넣는다.
#include "res://shaders/CloudField.gdshaderinc"

uniform vec3 sun_at = vec3(-.36,.73,.58);
uniform vec3 sun_tint = vec3(1.,.84,.62);
uniform float sun_disc = 0.;
// 해가 낮을 때는 tools/sky/bake.py 가 셈한 표를 읽는다. 0이면 낮 하늘의 식만 쓴다.
uniform sampler2D air_table : filter_linear, repeat_disable;
uniform float low_sun = 0.;
uniform float low_light = .5;
const float AIR_LOW = -18.;
const float AIR_HIGH = 30.;
const float AIR_ROWS = 33.;
const float AIR_RANGE = 4.;
// 비구름이 덮은 몫과 빛깔, 밑면의 굴곡, 지평선 쪽에 트인 밝은 띠
uniform float overcast = 0.;
uniform vec3 gloom = vec3(.52,.61,.72);
uniform float relief = 0.;
uniform float rift = 0.;
uniform vec3 rift_tint = vec3(.62,.68,.72);
// 비구름 아래를 빠르게 지나가는 조각구름
uniform float scud = 0.;
// 구름 속에서 번쩍이는 번개의 밝기와 방향
uniform float bolt = 0.;
uniform vec3 bolt_at = vec3(0.,.15,1.);
// 조각구름이 더 낮고 크게 찢기는 정도(태풍)
uniform float shred = 0.;
uniform vec3 scud_tint = vec3(.2,.23,.27);
// 뭉게구름. cover 는 늘어나는 몫, tall 은 두께(m)
uniform float cover = 0.;
uniform float tall = 250.;
uniform vec3 cloud_sun = vec3(1.,.95,.86);
uniform vec3 cloud_shade = vec3(.42,.545,.68);
uniform vec3 veil_tint = vec3(.132,.122,.108);
// 가는 결까지 담은 3차원 구름 결
uniform sampler3D billows : filter_linear_mipmap, repeat_enable;
// 밤
uniform float stars = 0.;
uniform vec3 night = vec3(0.);
uniform vec3 town_glow = vec3(0.);
uniform vec3 moon_at = vec3(0.,1.,0.);
uniform float moon = 0.;
// 바다에서 밀려온 안개가 하늘을 가리는 몫과 빛깔
uniform float mist = 0.;
uniform vec3 mist_tint = vec3(.8);
// 하늘빛을 모을 때만 쓴다. 지평선 아래를 햇빛 받은 땅빛으로 채운다.
uniform float ground_light = 0.;
uniform vec3 earth = vec3(.30,.265,.215);

float chance(vec3 p) {
	p = fract(p*.1031);
	p += dot(p,p.zyx+31.32);
	return fract((p.x+p.y)*p.z);
}

vec3 air_row(vec2 at,float row) {
	vec3 v = textureLod(air_table,vec2(at.x*(63./64.)+.5/64.,(row+(at.y*47.+.5)/48.)/AIR_ROWS),0.).rgb;
	return v*v*AIR_RANGE;
}

// 해의 높이와 해에서 돌아간 방위에 맞는 하늘빛
vec3 low_air(vec3 look,float h) {
	float up = degrees(asin(clamp(sun_at.y,-1.,1.)));
	float row = clamp((up-AIR_LOW)/(AIR_HIGH-AIR_LOW),0.,1.)*(AIR_ROWS-1.);
	vec2 flat_look = look.xz*inversesqrt(max(1e-6,dot(look.xz,look.xz)));
	vec2 flat_sun = sun_at.xz*inversesqrt(max(1e-6,dot(sun_at.xz,sun_at.xz)));
	vec2 at = vec2(acos(clamp(dot(flat_look,flat_sun),-1.,1.))/PI,sqrt(asin(clamp(h,0.,1.))/(PI*.5)));
	float first = min(floor(row),AIR_ROWS-2.);
	return mix(air_row(at,first),air_row(at,first+1.),row-first);
}

// 구름 한 점의 짙기. 밑은 평평하고 위는 그 자리의 두께만큼 부풀었다가 뭉글뭉글하게 깎인다.
float puff(vec2 uv,float high,float edge,float lod,bool fine) {
	float d = (textureLod(summer_clouds,uv,lod).r-edge)*5.;
	if (d<=0.) return 0.;
	// 돔처럼 둥근 윗면. 가운데로 갈수록 천천히 높아진다.
	float body = sqrt(min(d,1.)*(2.-min(d,1.)))*(.55+.45*min(d,1.))-high;
	if (body<=0.) return 0.;
	float rise = high*tall/1536.;
	float curl = textureLod(billows,vec3(uv,rise)*4.,lod).r;
	if (fine) {
		curl = curl*.58+.28*textureLod(billows,vec3(uv,rise)*11.+.37,lod).r+.14*textureLod(billows,vec3(uv,rise)*29.+.61,lod+.4).r;
	}
	// 밑은 평평하게 두고 위로 갈수록 깊게 깎는다.
	body -= (1.-curl)*(.16+.50*smoothstep(0.,.5,high+.25*body));
	return smoothstep(0.,.13,body)*smoothstep(-.02,.06,high);
}

// 구름층을 비스듬히 가로지르며 빛을 모은다. 직접 받은 햇빛, 둘레에서 받은 하늘빛, 뒤를 가린 몫을 돌려준다.
// Mobile 렌더러의 반쪽 그림은 알파가 두 비트뿐이라 세 값을 색 칸에 담는다.
// early 는 첫 칸을 옮기는 몫(0~1)이다. 화소마다 달리 주어 칸의 경계가 가로줄로 모이지 않게 한다.
vec3 cumulus(vec3 eye,vec3 look,float h,float early) {
	float slant = 1./(.12+h);
	// 낮게 볼수록 구름층을 길게 지나므로 더 잘게 나눈다.
	int steps = int(mix(88.,52.,smoothstep(.06,.45,h)));
	vec2 near = cloud_at(eye,look);
	vec2 along = look.xz*tall*slant/1536.;
	float edge = .512+.092*h-cover;
	float lod = 2.6*(1.-smoothstep(.02,.22,h));
	// 구름층 안에서 해 쪽으로 올라가는 길. 해가 낮으면 옆으로 길게 지난다.
	vec3 sun = moon>.5 ? moon_at : sun_at;
	vec2 aside = sun.xz/max(.22,sun.y)*tall/1536.;
	float through = 1.;
	vec2 sum = vec2(0.);
	float deep = min(tall*slant,tall*3.2)/float(steps)*.052;
	for (int i=0;i<steps;i++) {
		float high = (float(i)+early)/float(steps);
		vec2 uv = near+along*high;
		float thick = puff(uv,high,edge,lod,true);
		if (thick<=.004) continue;
		float block = 0.;
		float hop = .055;
		float at = 0.;
		for (int j=0;j<5;j++) {
			at += hop;
			block += puff(uv+aside*at,high+at,edge,lod+.7,j<2)*hop;
			hop *= 1.6;
		}
		block *= tall*.052*min(4.5,1./max(.22,sun.y));
		// 여러 번 튄 빛은 천천히 준다.
		float lit = .62*exp(-block)+.30*exp(-block*.28)+.08*exp(-block*.07);
		lit *= 1.-.45*exp(-thick*3.-block*1.4);
		vec2 tone = vec2(lit,.52+.48*high);
		float part = 1.-exp(-thick*deep);
		sum += through*part*tone;
		through *= 1.-part;
		if (through<.02) break;
	}
	return vec3(sum,1.-through);
}

vec2 below(vec3 eye,vec3 look,float height) {
	return (eye.xz+look.xz*((height-eye.y*.3)/(.09+max(0.,look.y))))/1536.+cloud_origin;
}

void sky() {
	float h = max(EYEDIR.y,0.);
	bool wide = AT_CUBEMAP_PASS;
	if (AT_HALF_RES_PASS) {
		COLOR = vec3(0.);
		ALPHA = 0.;
		if (!wide && overcast<.93 && h>.02 && mist<.97) {
			COLOR = cumulus(POSITION,EYEDIR,h,fract(52.9829*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584)))));
			ALPHA = 1.;
		}
	} else {
		float glow = max(0.,dot(EYEDIR,sun_at));
		vec3 air = mix(vec3(.66,.797,.869),vec3(.056,.284,.584),1.-exp(-h*4.3));
		if (low_sun>0.) air = mix(air,low_air(EYEDIR,h)*low_light,low_sun);
		air += night*(.55+.45*exp(-h*3.));
		air += town_glow*exp(-h*7.);
		if (!wide) {
			// 높은 구름의 가는 결은 바람에 조금 더 빨리 흐른다.
			vec2 thin = cloud_at(POSITION,EYEDIR)*vec2(1.,2.)-vec2(1.,-1.)*(TIME/3600.);
			float veil = textureLod(summer_clouds,thin,1.).r;
			veil = smoothstep(.43,.79,veil)*smoothstep(.09,.45,h);
			if (stars>0.) {
				// 하늘을 칸으로 나눠 칸마다 별을 하나씩 두고 밝기를 고르지 않게 한다.
				vec3 cell = floor(EYEDIR*95.);
				float luck = chance(cell);
				vec3 spot = normalize((cell+.5+.55*(vec3(chance(cell+7.),chance(cell+19.),chance(cell+31.))-.5))/95.);
				float away = length(cross(EYEDIR,spot));
				float bright = pow(luck,24.)*(.85+.15*sin(TIME*(2.+5.*luck)+luck*90.));
				vec3 hue = mix(vec3(1.,.80,.62),vec3(.72,.84,1.),chance(cell+3.));
				air += hue*bright*stars*smoothstep(.0012,.0004,away)*smoothstep(.02,.35,h)*(1.-.7*veil)*2.2;
			}
			if (moon>0.) {
				float off = acos(clamp(dot(EYEDIR,moon_at),-1.,1.));
				float face = smoothstep(.0088,.0080,off)*(1.-smoothstep(.45,.9,overcast));
				float seas = textureLod(billows,EYEDIR*5.+.3,0.).r;
				air = mix(air,vec3(1.35,1.28,1.12)*(.62+.5*seas),face*moon);
				air += vec3(.55,.62,.74)*moon*(.11*exp(-off*16.)+.05*exp(-off*3.6))*(1.-face);
			}
			air += veil_tint*veil;
		}
		air += sun_tint*(.102*pow(glow,9.)+1.3*pow(glow,620.)*(1.-sun_disc));
		if (sun_disc>0.) {
			float off = acos(clamp(glow,0.,1.));
			air += sun_tint*sun_disc*(5.*smoothstep(.0078,.0066,off)+.55*exp(-off*26.))*smoothstep(-.012,.004,EYEDIR.y);
		}
		if (!wide) {
			vec3 c = HALF_RES_COLOR.rgb*smoothstep(.028,.205,h);
			// 해를 마주 보는 얇은 가장자리는 은빛으로 빛난다.
			float facing = moon>.5 ? max(0.,dot(EYEDIR,moon_at)) : glow;
			float phase = .62+.50*pow(facing,6.)+1.5*pow(facing,60.)*(1.-.7*c.z);
			air = air*(1.-c.z)+cloud_sun*c.x*phase*1.62+cloud_shade*c.y;
		}
		vec3 cover_tone = gloom*(.94-.48*h);
		if (!wide && overcast>0. && relief>0.) {
			// 비구름의 밑면. 큰 덩이가 처지고 그 사이로 둥근 주름이 잡힌다. 처진 데가 어둡고 밝은 지평선을 보는 쪽이 환하다.
			vec2 uv = cloud_at(POSITION,EYEDIR);
			float lod = 2.+2.6*(1.-smoothstep(.02,.28,h));
			vec2 side = EYEDIR.xz*.018/max(.2,length(EYEDIR.xz));
			float big = textureLod(summer_clouds,uv+.31,lod).r;
			float ahead = textureLod(summer_clouds,uv+.31+side,lod).r;
			float fold = textureLod(billows,vec3(uv*3.+big*.35,big*1.3),lod*.6-.6).r;
			float fold2 = textureLod(billows,vec3(uv*8.+fold*.12,big*2.),lod*.8-.6).r;
			float fray = textureLod(summer_clouds,uv*4.+.2*fold,lod+.3).r;
			float lumps = (.5-big)*2.3+(big-ahead)*5.+(.55-fold)*.75+(.55-fold2)*.28+(fray-.5)*.45;
			cover_tone *= 1.+relief*clamp(lumps,-.85,1.1)*smoothstep(.0,.16,h);
		}
		cover_tone = mix(cover_tone,rift_tint,rift*exp(-h*h*150.));
		if (!wide && bolt>0.) {
			// 번개 둘레의 구름이 안에서부터 환해진다. 구름 결을 곱해 두께가 드러나게 한다.
			float off = 1.-dot(EYEDIR,bolt_at);
			float seen = textureLod(summer_clouds,cloud_at(POSITION,EYEDIR)*1.7+.13,2.5+4.*(1.-smoothstep(.03,.38,h))).r;
			// 밤에는 눈이 어둠에 익어 있으니 약하게 넣는다.
			float dim = mix(.20,2.6,smoothstep(.0,.16,gloom.g));
			cover_tone += vec3(.62,.70,.88)*bolt*dim*(.28+.95*exp(-off*7.)*smoothstep(.76,.36,seen)+.30*exp(-off*26.));
		}
		air = mix(air,cover_tone,overcast);
		if (!wide && scud>0. && h>.01) {
			// 높이가 다른 세 겹이 서로 어긋나 두께가 보인다. 낮아서 위의 구름보다 훨씬 빨리 지나간다.
			float torn = 0.;
			float thick = 0.;
			float grain = 0.;
			for (int i=0;i<4;i++) {
				vec2 uv = below(POSITION,EYEDIR,mix(150.,92.,shred)+float(i)*13.)*2.-wx_cloud.xy*4.5;
				float lump = textureLod(summer_clouds,uv,1.6+2.*(1.-smoothstep(.02,.2,h))).r;
				float tear = textureLod(billows,vec3(uv*5.,float(i)*.07),0.).r*.6+.4*textureLod(billows,vec3(uv*14.,float(i)*.17),.5).r;
				float part = smoothstep(mix(.56,.465,shred),mix(.74,.66,shred),lump+mix(.34,.62,shred)*(tear-.5));
				thick += part;
				grain += (tear-.5)*part+(lump-.6)*part;
				torn = 1.-(1.-torn)*(1.-part*.5);
			}
			torn *= scud*smoothstep(.03,.20,h);
			// 두꺼운 가운데는 어둡고 찢긴 가장자리는 위의 빛이 비친다.
			air = mix(air,scud_tint*(1.5-.17*thick-1.1*shred*grain/max(thick,.5)),torn);
		}
		if (mist>0.) {
			// 옅으면 지평선만, 짙으면 머리 위까지 하얗다. 위쪽은 햇빛이 번져 조금 더 밝다.
			float hide = mist>=1. ? 1. : 1.-exp(-mist/(1.-mist)*1.1/(h*2.4+.10));
			air = mix(air,mist_tint*(1.+.10*h+.16*pow(glow,5.)),hide);
		}
		COLOR = air;
		if (wide && ground_light>0. && EYEDIR.y<0.) {
			COLOR = mix(COLOR,earth*mix(1.,.62,overcast),ground_light*smoothstep(0.,.10,-EYEDIR.y));
		}
	}
}

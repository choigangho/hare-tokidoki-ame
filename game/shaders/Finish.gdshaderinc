// 마을 전체가 함께 쓰는 마감. world/Finish.gd 가 구역 셰이더의 끝에 이어 붙인다.
// 요철(r, g)과 결(b). 셋 다 .5 가 평균이다. 면마다 한 번만 읽도록 한 장에 모았다.
uniform sampler2D finish_detail : filter_linear_mipmap, repeat_enable;
// 날씨(world/weather/Weather.gd). 젖음, 비의 세기, 비가 내리는 중인지
global uniform vec4 wx_wet;
// 바람. 방향(동, 남)과 풍속
global uniform vec4 wx_wind;
// 풀과 흙, 자갈은 물이 스며들어 고이지도 번들거리지도 않는다(1).
uniform float finish_drain = 0.;
// 위에서 본 지붕 높이(16을 더한 값)와 그 넓이(서쪽, 북쪽, 폭의 역수)
uniform sampler2D finish_cover : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 finish_area = vec4(0.);
// 빛을 셈할 때 쓰는 비침의 세기. fragment 끝에서 넘겨준다.
varying float finish_shine;
// 튕긴 빛. 빛 계산에서 땅에서 되비친 빛 차례에 더한다.
varying vec4 finish_gi;
#define BOUNCED
#include "res://shaders/Daylight.gdshaderinc"

vec2 finish_plane(vec3 p,vec3 n) {
	vec3 a = abs(n);
	if (a.y>a.x && a.y>a.z) return p.xz;
#ifdef AGED
	// 둥근 돌에서 자리마다 방향이 달라지면 물때가 나뭇결처럼 휜다. 여덟 방향으로 끊어 곧게 내린다.
	float turn = round(atan(n.z,n.x+1e-5)*1.27324+.17)*.785398-.1335;
	return vec2(dot(p.xz,vec2(sin(turn),-cos(turn))),p.y);
#else
	return vec2(dot(p.xz,normalize(vec2(n.z,-n.x)+vec2(1e-5,0.))),p.y);
#endif
}

#include "res://shaders/Puddle.gdshaderinc"

// 물결에 되비친 햇빛(world/weather/Glint.gd). 빛이 나아가는 쪽과 또렷한 정도, 빛깔과 물결의 시계. 해가 없으면 세기가 0이다.
global uniform vec4 wx_glint;
global uniform vec4 wx_glint_tone;
const float FINISH_SEA = .25;

// 물결이 렌즈처럼 빛을 모은 그물. 평균은 1 안팎이고, 물에서 멀어질수록 흐려져 고른 빛이 된다.
float finish_web(vec2 q,float t,float sharp) {
	q += .34*sin(q.yx*1.7+vec2(.9,-.7)*t+vec2(0.,2.1));
	q += .19*sin(q.yx*3.3+vec2(-1.3,1.1)*t+vec2(1.7,.4));
	q += .09*sin(q.yx*6.9+vec2(1.9,2.3)*t);
	float a = abs(sin(dot(q,vec2(1.9,.8))+.35*t));
	float b = abs(sin(dot(q,vec2(-1.1,2.3))-.28*t+1.3));
	float line = 1.-min(a,b);
	line *= line;
	line *= line;
	return mix(1.,.18+2.9*line*line,sharp);
}

// 안벽과 뱃전, 갑판 밑에 어른거리는 물빛. 그 자리로 빛을 되비춘 수면을 찾아, 거기가 트인 물일 때만 밝힌다.
vec3 finish_glint(vec3 vertex,vec3 normal,mat4 to_world) {
	if (wx_glint.w<=0. || finish_area.z==0.) return vec3(0.);
	vec3 p = (to_world*vec4(vertex,1.)).xyz;
	float rise = p.y-FINISH_SEA;
	if (rise<-.4 || rise>5.) return vec3(0.);
	float face = -dot(normalize(mat3(to_world)*normal),wx_glint.xyz);
	float far = 1.-smoothstep(35.,60.,length(vertex));
	if (face<=0. || far<=0.) return vec3(0.);
	vec2 q = p.xz-wx_glint.xz/wx_glint.y*max(rise,0.);
	vec2 at = (q+.12*sin(q.yx*5.+wx_glint_tone.w)-finish_area.xy)*finish_area.z;
	if (any(lessThan(at,vec2(0.))) || any(greaterThan(at,vec2(1.)))) return vec3(0.);
	if (textureLod(finish_cover,at,0.).r-16.>FINISH_SEA+.15) return vec3(0.);
	// 물에 붙은 데서는 아직 모이지 않았고, 한 길쯤 위에서 가장 또렷하다.
	float sharp = wx_glint.w*mix(.45,1.,smoothstep(0.,.7,rise))*mix(1.,.35,smoothstep(1.8,5.,rise))*mix(.4,1.,far);
	return wx_glint_tone.rgb*(face*finish_web(q*1.15,wx_glint_tone.w,sharp)*far*exp(-max(rise,0.)*.38)*(1.-smoothstep(3.6,5.,rise)));
}

// 빗방울이 떨어진 자리에서 퍼지는 물결. 기울기(x, y)와 물마루의 밝은 선(z).
// 세 겹이 서로 다른 박자로 겹친다. 비가 약하면 동그라미가 드물다.
// 구역 셰이더의 uniform 과 이름이 겹치면 엔진이 잘못 읽으므로 앞에 ring_ 을 붙인다.
vec3 finish_ring(vec2 q,float now,float ring_pour) {
	vec3 ring_sum = vec3(0.);
	for (int i=0;i<3;i++) {
		vec2 ring_cell = floor(q);
		float ring_late = finish_hash(ring_cell+float(i)*17.);
		float ring_beat = now*1.25+ring_late;
		float ring_turn = floor(ring_beat);
		float ring_age = fract(ring_beat);
		float ring_on = step(finish_hash(ring_cell+ring_turn*1.7+float(i)*9.),mix(.35,1.,ring_pour));
		vec2 ring_drop = vec2(finish_hash(ring_cell+ring_turn*3.1),finish_hash(ring_cell.yx+ring_turn*5.3+7.))*.2+.4;
		vec2 ring_way = fract(q)-ring_drop;
		float r = length(ring_way);
		// 바깥 고리 하나와 뒤따르는 옅은 고리
		float ring_off = (r-ring_age*.38)*34.;
		float ring_fade = (1.-ring_age)*(1.-ring_age)*ring_on;
		ring_sum.xy += ring_way/max(r,.001)*sin(clamp(ring_off,-6.28,3.14))*step(-6.28,ring_off)*step(ring_off,3.14)*ring_fade*(ring_off<-3.14 ? .5 : 1.);
		// 한쪽 비탈만 하늘을 밝게 받는다.
		ring_sum.z += (1.-smoothstep(.2,1.5,abs(ring_off)))*ring_fade*(.55+.6*ring_way.y/max(r,.001));
		q = q*1.31+vec2(.43,.71);
	}
	return ring_sum;
}

// 비가 닿으면 1, 지붕 밑이면 0. 들이치는 비만큼 가장자리는 흐리다.
float finish_open(vec3 p,vec3 n,float far) {
	if (finish_area.z==0.) return 1.;
	vec2 at = p.xz+n.xz*.22;
	if (far>.99) return step(textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.,p.y+1.7);
	// 지붕이 높을수록 비가 멀리 들이쳐 마른 자리의 가장자리가 흐려진다.
	float gap = textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.-p.y;
	// 바람에 기운 비는 바람받이 쪽 처마 밑까지 들이치고, 반대쪽은 그만큼 더 마른다.
	at -= wx_wind.xy*(wx_wind.z*.085*wx_wet.z*clamp(gap,0.,6.));
	// 격자의 네 귀퉁이를 부드럽게 섞는다. 단계가 나뉘면 바닥에 등고선 같은 자국이 진다.
	// 벽에서는 이 가장자리가 위아래로 길게 이어지므로 더 흐리게 한다.
	float fw_grid = gap>2.5 || abs(n.y)<.5 ? .8 : .3;
	at += fw_grid*(vec2(finish_noise(p.xz*2.1),finish_noise(p.zx*2.1+9.))-.5);
	at = at/fw_grid-.5;
	vec2 fw_part = fract(at);
	fw_part = fw_part*fw_part*(3.-2.*fw_part);
	float open = 0.;
	for (int i=0;i<4;i++) {
		vec2 fw_corner = vec2(float(i%2),float(i/2));
		vec2 fw_share = mix(1.-fw_part,fw_part,fw_corner);
		vec2 uv = ((floor(at)+fw_corner+.5)*fw_grid-finish_area.xy)*finish_area.z;
		open += fw_share.x*fw_share.y*step(textureLod(finish_cover,uv,0.).r-16.,p.y+1.7);
	}
	return open;
}

// 한 색으로 칠한 면의 손때와 빗자국. 평균 밝기는 바꾸지 않는다.
float finish_tone(vec3 p,vec3 n,float amount) {
	vec2 q = finish_plane(p,n);
	// 벽은 위아래로 길게 늘여 빗물 자국처럼 읽는다.
	float mark = texture(finish_detail,q*mix(vec2(.62,.13),vec2(.23),abs(n.y))+.41).b-.5;
	return 1.+amount*clamp(mark*1.25,-.3,.25);
}

#ifdef AGED
#include "res://shaders/FinishAge.gdshaderinc"
#endif

void finish_surface(vec3 vertex,vec3 view,mat4 to_world,mat4 to_view,inout vec3 normal,inout vec3 albedo,inout float rough,inout float specular,float now) {
	// 판석 바닥(StreetSlab)은 거칠기의 정수 자리에 이음매의 깊이를 실어 보낸다. 2는 판, 10은 이음매 한가운데.
	float fw_slab = floor(rough+.002)-1.;
	if (fw_slab>=1.) rough = fract(rough);
	// 재질마다 들쭉날쭉하던 흑백의 끝을 실제 물건의 범위로 모은다.
	float lum = dot(albedo,vec3(.2126,.7152,.0722));
	albedo = mix(albedo,vec3(lum),.10*smoothstep(.25,.6,(max(albedo.r,max(albedo.g,albedo.b))-min(albedo.r,min(albedo.g,albedo.b)))));
	albedo = clamp(albedo,vec3(.018),vec3(.80));
	float near = 1.-smoothstep(6.,18.,length(vertex));
	// 멀고 마른 면은 결이 보이지 않으므로 여기서 끝낸다.
#ifdef AGED
	float fade = 1.-smoothstep(35.,60.,length(vertex));
	if (fade<=0. && wx_wet.x<=0.) return;
#else
	if (near<=0. && wx_wet.x<=0.) return;
#endif
	vec3 p = (to_world*vec4(vertex,1.)).xyz;
	vec3 n = normalize(mat3(to_world)*normal);
	vec2 q = finish_plane(p,n);
	float lie = n.y;
	float coarse = smoothstep(.45,.92,rough);
	float bite = 1.;
#ifdef AGED
	if (fade>0.) finish_age(p,n,q,coarse,fade,albedo,rough,specular,bite);
#endif
	if (near>0.) {
		// 거친 면일수록 결이 깊다. 매끈한 칠과 쇠는 거의 평평하게 둔다.
		vec3 detail = texture(finish_detail,q*.83).rgb-.5;
		vec3 side = abs(n.y)>.7 ? vec3(1.,0.,0.) : normalize(vec3(n.z,0.,-n.x));
		side = normalize(side-n*dot(side,n));
		vec3 up = cross(n,side);
		n = normalize(n+(side*detail.x+up*detail.y)*mix(.12,1.15,coarse)*near*bite);
		rough = clamp(rough+detail.b*.12*near,.05,1.);
	}
	float far = smoothstep(8.,40.,length(vertex));
	float wet = wx_wet.x;
	float fw_in = wet>0. ? finish_open(p,n,far) : 0.;
	wet *= fw_in;
	if (wet>0. && wet<.995) {
		// 젖을 때는 얼룩얼룩 번지고, 마를 때는 도드라진 곳부터 하얗게 마른다. 웅덩이 둘레가 끝까지 남는다.
		float fw_lag = .62*finish_noise(p.xz*.95+3.)+.38*finish_noise(p.xz*4.3+p.y);
		float fw_low = smoothstep(.40,.62,finish_basin(p.xz))*smoothstep(.97,.995,lie);
		fw_lag = clamp(fw_lag-.45*fw_low,0.,1.);
		wet = mix(smoothstep(fw_lag*.5,fw_lag*.5+.5,wet),wet,far);
	}
	if (wet>0.) {
		float flat_up = smoothstep(.55,.95,n.y);
		// 낮고 평평한 곳에만 얕게 고인다. 벽은 세로로 젖은 줄이 진다.
		// 지붕이나 비탈에는 고이지 않는다. 멀리서는 하얗게 뭉치므로 옅어진다.
		float level = smoothstep(.975,.996,lie)*(1.-.85*far);
		float pool = level*smoothstep(.02,.35,wet)*(1.-finish_drain);
		// 지붕 밑으로 들이친 비는 바닥을 적실 뿐 고이지 않는다.
		pool *= smoothstep(.45,.95,fw_in);
		// 물이 마를수록 웅덩이가 가운데로 줄어든다.
		float fw_shore = finish_shore(wx_wet.x,wx_wet.y);
		if (pool>0.) pool *= smoothstep(fw_shore,fw_shore+.2,finish_basin(p.xz));
		// 판석은 돌이 먼저 넓게 짙어지고 물은 낮은 이음매에만 고인다.
		if (fw_slab>=1.) pool = level*fw_in*(1.-finish_drain)*smoothstep(.45,.9,wet)*(fw_slab-1.)/8.;
		float streak = .35;
		if (flat_up<.5 && far<.99) streak = smoothstep(.35,.75,finish_noise(q*vec2(6.,.5)));
		streak *= 1.-step(.5,flat_up);
		float damp = wet*(n.y<-.3 ? 0. : mix(clamp(.35+.4*streak-dot(n.xz,wx_wind.xy)*wx_wind.z*.10*wx_wet.z,.1,1.),1.,flat_up));
		// 물을 먹는 재질일수록 짙어진다. 벽은 물이 흘러내려 바닥만큼 짙어지지 않는다.
		albedo *= mix(1.,mix(.88,mix(.76,.60,flat_up),coarse),damp);
		rough = mix(rough,mix(rough*.6,mix(mix(.19,.50,far),.62,finish_drain),flat_up),damp);
		rough = mix(rough,.07,pool);
		n = normalize(mix(n,vec3(0.,1.,0.),pool*.93));
		if (wx_wet.z>0. && level>.5) {
			float close = 1.-smoothstep(7.,15.,length(vertex));
			// 고이지 않은 젖은 바닥에도 얇은 물막이 있어 옅게 인다.
			if (close>0.) {
				vec3 wave = finish_ring(p.xz*3.6,now,wx_wet.y)*close*wx_wet.z*wet*(1.-finish_drain);
				n.xz += wave.xy*mix(.07,.26,pool)*mix(1.,.6,wx_wet.y);
				// 물마루가 하늘을 받아 옅게 빛난다. 비친 모습을 일그러뜨리는 일은 Mirror.gdshader 가 한다.
				albedo += vec3(.09,.10,.105)*wave.z*pool*mix(1.,.6,wx_wet.y);
				n = normalize(n);
				// 물결마다 해가 하얗게 튀지 않게 조금 흐린다.
				rough = max(rough,.24*min(1.,length(wave.xy)*1.2));
			}
		}
		if (wx_wet.y>.3) {
			// 센 비에는 비탈을 따라 얇은 물이 주름지며 흘러내린다. lie 는 결을 더하기 전 면의 기울기다.
			vec2 fw_down = normalize((to_world*vec4(normal,0.)).xz+vec2(1e-5,0.));
			vec2 fw_at = vec2(dot(p.xz,vec2(-fw_down.y,fw_down.x)),dot(p.xz,fw_down));
			float fw_on = smoothstep(.9985,.988,lie)*flat_up*wet*(1.-finish_drain)*(1.-far)*smoothstep(.3,.9,wx_wet.y);
			vec3 fw_wave = texture(finish_detail,vec2(fw_at.x*.9,fw_at.y*.28-now*.5)).rgb-.5;
			n = normalize(n+vec3(fw_wave.x,0.,fw_wave.y)*.8*fw_on);
			// 쏟아지는 비에 튄 물이 길을 희뿌옇게 덮어 거울 같은 비침이 사라진다.
			float fw_churn = damp*flat_up*smoothstep(.45,1.,wx_wet.y);
			rough = mix(rough,.40+fw_wave.b*.5,fw_churn*.75);
			albedo = mix(albedo,vec3(.13,.134,.138),fw_churn*(.35+.3*fw_wave.b));
		}
		// 좁은 골목에서는 담만 비쳐 물이 검은 얼룩으로 보인다. 비스듬히 볼수록 흐린 하늘빛을 조금 섞는다.
		float graze = 1.-max(dot(view,mat3(to_view)*n),0.);
		albedo = mix(albedo,vec3(.24,.27,.30),.35*pool*graze*graze);
		// 둘레의 집과 담이 비치는 일은 Mirror.gdshader 가 한다. 여기서 하늘을 세게 비추면 좁은 골목이 눈 덮인 듯 하얘진다.
		specular = mix(specular,mix(.34,.16,far),max(damp*flat_up*(1.-finish_drain),pool));
	}
	normal = normalize(mat3(to_view)*n);
}

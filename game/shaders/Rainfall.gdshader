shader_type spatial;
// 빗줄기, 바닥에 튀는 물, 지붕 끝에서 떨어지는 물방울(world/Air.gd). 메시 하나를 보는 사람 둘레로 옮겨 가며 그린다.
// 지붕 높이 지도를 읽어 지붕 밑에는 내리지 않는다. 먼 비의 장막은 Contact.gdshader 가 맡는다.
render_mode unshaded, skip_vertex_transform, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/Breeze.gdshaderinc"
#include "res://shaders/Puddle.gdshaderinc"
// 빗방울이 바람에 실려 간 거리(m)와 보는 사람 자리의 바람(m/s). 동, 남
global uniform vec4 wx_rain;
// 젖음, 비의 세기, 비가 내리면 1
global uniform vec4 wx_wet;
uniform sampler2D finish_cover : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 finish_area = vec4(0.);
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
// 빗방울은 둘레의 하늘을 뒤집어 비춘다. 하늘과 같은 빛깔이라 어두운 벽과 나무 앞에서만 또렷하다.
// 비의 세기. 0 은 보슬비, 1 은 퍼붓는 비.
uniform float pour = .35;
uniform vec3 tint : source_color = vec3(.77,.80,.83);
// 우산을 쓰면 1. 눈앞의 비와 발밑에 튀는 물을 걷는다. 우산이 생기면 그쪽에서 켠다.
uniform float umbrella : hint_range(0.,1.) = 0.;
// 빗방울이 도는 상자(m). 눈앞일수록 빽빽하게 세 겹으로 겹친다. 폭은 HareWeather.WRAP 을 나누어떨어뜨려야 한다.
const vec3 BOX = vec3(22.,12.,22.);
const float BOX_MID = 11.;
const float BOX_NEAR = 5.5;
// 물방울을 떨어뜨릴 지붕 끝을 찾는 칸(m). 지도의 한 점과 같다.
const float CELL = .25;
varying flat float seen;
varying flat float round_drop;
varying flat float fall_len;
varying flat float mark;

float roof(vec2 at) {
	return textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.;
}

// 바람을 거슬러 올라가며 비가 온 길이 트여 있는지 본다. lean 은 1m 떨어지는 동안 옆으로 가는 거리.
// 처마 밑이라도 비스듬히 들이칠 수 있고, 바람을 막는 높은 집 뒤에는 덜 내린다.
bool reaches(vec3 p,vec2 lean) {
	float over = roof(p.xz)-p.y;
	if (over>0.) {
		float back = roof(p.xz-lean*over)-p.y;
		if (back>over-.35) return false;
	}
	return roof(p.xz-lean*2.5)<p.y+2.5 && roof(p.xz-lean*6.)<p.y+6.;
}

// 유리 지붕은 깊이를 남기지 않는다. 지붕 밑에서 올려다볼 때 그 위로 내리는 비를 지운다.
bool above_glass(vec3 eye,vec3 p) {
	float top = roof(p.xz);
	if (top<eye.y+.8) return false;
	for (int i=0;i<3;i++) {
		vec3 q = mix(eye,p,i==0 ? .35 : i==1 ? .6 : .8);
		float over = roof(q.xz);
		if (over>q.y+.3 && abs(over-top)<1.5) return true;
	}
	return false;
}

// 눈에 닿을 듯한 것은 화면을 가르는 막대로 보여 지운다. 우산 밑에서는 from 에서 to 까지 옅어진다.
float close_by(float range_m,float from,float to) {
	return smoothstep(.45,1.1,range_m)*mix(1.,smoothstep(from,to,range_m),umbrella);
}

float chance(vec2 p) {
	vec3 q = fract(p.xyx*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

// VERTEX 는 상자 안의 자리(0~1), UV 는 네 귀퉁이, UV2.x 는 0 빗줄기(소수 .1 은 11m, .2 는 5.5m 상자) 1 튀는 물(1.2 는 5.5m 상자) 2 지붕 끝의 물방울(VERTEX.xz 가 칸 번호)
// 3 나무 잎 끝의 물방울(VERTEX 가 마을 안의 자리).
// UV2.y 는 세기가 이만큼 올라야 나타나는 차례(0~1)
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 seed = VERTEX;
	vec2 corner = UV*2.-1.;
	float pixel = 2./(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
	vec3 p = vec3(0.,-1e4,0.);
	seen = 0.;
	round_drop = 0.;
	fall_len = 1.;
	mark = 0.;
	if (finish_area.z==0. || UV2.y>mix(.18,1.,pour)) {
		p = vec3(0.,-1e4,0.);
	} else if (UV2.x<.5) {
		// 굵은 방울일수록 빨리 떨어지고 길게 번져 보인다. 굵은 것은 드물다.
		float big = pow(seed.x,mix(4.,1.4,pour));
		float speed = mix(5.5,9.,big);
		// 옆으로는 바람만큼, 아래로는 방울의 크기만큼 빠르다. 그래서 가는 비일수록 더 눕는다.
		vec3 flight = vec3(wx_rain.z,-speed,wx_rain.w)+vec3(seed.z-.5,0.,seed.y-.5)*(.25+.05*wx_wind.z);
		vec3 fall = normalize(flight);
		vec3 box = UV2.x<.05 ? BOX : vec3(UV2.x<.15 ? BOX_MID : BOX_NEAR);
		p = seed*box+vec3(wx_rain.x,-speed*TIME,wx_rain.y);
		p = eye+mod(p-eye,box)-box*vec3(.5,.42,.5);
		float range_m = distance(p,eye);
		float real = mix(.0007,mix(.0018,.0022,pour),big);
		float wide = max(real,pixel*range_m*.45);
		// 화소보다 가는 줄기는 굵게 그린 만큼 옅게 한다. 비는 바람을 따라 성기었다 짙었다 한다.
		float gust = clamp(.72+.42*gust_fine(p.xz,1.7),.25,1.3);
		seen = mix(.30,mix(.62,.40,pour),big)*mix(.22,1.,min(1.,real/wide*1.3))*gust;
		seen *= close_by(range_m,.7,2.4)*(1.-smoothstep(.36,.5,range_m/box.x));
		if (!reaches(p,flight.xz/speed) || above_glass(eye,p)) seen = 0.;
		vec3 side = normalize(cross(fall,p-eye));
		p += side*corner.x*wide-fall*corner.y*length(flight)*.0085;
	} else if (UV2.x<1.5) {
		// 한 방울은 .22초 동안 튀고 다른 자리로 옮긴다.
		float beat = TIME/mix(.22,.27,pour)+seed.y*7.;
		float turn = floor(beat);
		float age = fract(beat);
		float span = UV2.x<1.1 ? 16. : BOX_NEAR;
		vec2 at = fract(seed.xz+turn*vec2(.7548,.5698))*span;
		at = eye.xz+mod(at-eye.xz,span)-span*.5;
		float h = roof(at);
		p = vec3(at.x,h,at.y);
		float range_m = distance(p,eye);
		seen = mix(.65,.95,pour)*(1.-age)*(1.-age)*close_by(range_m,.8,1.8)*(1.-smoothstep(.4,.5,distance(at,eye.xz)/span));
		// 눈보다 높은 것은 지붕이다. 낮은 담과 차 위에는 튄다.
		seen *= step(h,eye.y-.15)*step(eye.y-5.,h);
		// 바람을 막는 담 바로 뒤에는 덜 떨어진다.
		if (!reaches(p,wx_rain.zw*.13)) seen = 0.;
		p.xz += wx_rain.zw*(age*.012);
		float size = mix(.014,mix(.030,.046,pour),seed.x*seed.z);
		mark = age;
		fall_len = seed.x*61.+turn*2.4;
		bool pool = finish_basin(at)>finish_shore(wx_wet.x,pour)+.1;
		float tall = size;
		if (pool) {
			tall = mix(.012,.036,seed.x*seed.z)*(4.*age*(1.-age)+.15);
			size = mix(.003,.006,seed.z);
			seen = min(1.,seen*1.25);
		}
		vec3 side = normalize(cross(vec3(0.,1.,0.),p-eye));
		p += side*corner.x*max(size,pixel*range_m*.6)+vec3(0.,(.5-.5*corner.y)*max(tall,pixel*range_m),0.);
		round_drop = 2.;
		// 고인 물에서는 가는 물기둥이 솟았다 떨어지고, 아스팔트와 돌에서는 낮게 부서진다.
		if (pool) round_drop = 4.;
	} else if (UV2.x>2.5) {
		// 비가 오는 동안에는 자주, 그친 뒤에는 젖은 만큼만 드문드문 떨어진다.
		float near_tree = distance(seed.xz,eye.xz);
		float low = roof(seed.xz);
		if (near_tree<14. && seed.y-low>.6 && seed.y-low<8. && chance(seed.xz*7.1)<max(wx_wet.z,smoothstep(.1,.7,wx_wet.x))) {
			float luck = chance(seed.xz*3.3);
			float every = mix(1.2,4.,luck)*(wx_wet.z>0. ? .7 : 1.6);
			float t = mod(TIME+luck*19.,every);
			// 잎 끝에서 잠깐 부풀었다 떨어진다. 떨어지기 전까지는 매달려 있다.
			float free = max(0.,t-every*.35);
			p = seed-vec3(0.,4.9*free*free,0.);
			p.xz += wx_rain.zw*(.42*free*free);
			float range_m = distance(p,eye);
			if (p.y>low) {
				float wide = max(.0017*min(1.,t/every*3.),pixel*range_m*.5);
				seen = .6*close_by(range_m,.7,2.6)*(1.-smoothstep(10.,14.,range_m));
				vec3 side = normalize(cross(vec3(0.,1.,0.),p-eye));
				p += side*corner.x*wide+vec3(0.,corner.y*(.004+9.8*free*.007),0.);
			}
		}
	} else {
		// 지붕 높이가 뚝 떨어지는 칸이 처마 끝이다. 자리마다 다른 사이로 한 방울씩 맺혀 떨어진다.
		vec2 cell = floor(eye.xz/CELL)+seed.xz;
		vec2 at = (cell+.5)*CELL;
		float low = roof(at);
		vec2 best = vec2(0.);
		float edge = -1e3;
		for (int i=0;i<4;i++) {
			vec2 step_to = i<2 ? vec2(i==0 ? CELL : -CELL,0.) : vec2(0.,i==2 ? CELL : -CELL);
			float h = roof(at+step_to);
			if (h>edge) { edge = h; best = step_to; }
		}
		float luck = chance(cell);
		float fed = wx_wet.z>0. ? mix(.7,1.,pour) : .55*smoothstep(.12,.75,wx_wet.x);
		if (edge-low>1.4 && edge-low<9. && luck<fed) {
			// 센 비에는 물방울이 이어져 가는 물줄기로 흘러내린다.
			// 바람이 세면 물줄기가 이어지지 못하고 방울로 흩어진다.
			float torn = smoothstep(1.5,6.,length(wx_rain.zw));
			// 눈높이보다 낮은 옹벽 끝에서는 물이 벽을 타고 내리니 줄기를 세우지 않는다.
			bool stream = wx_wet.z>0. && edge>eye.y+.4 && chance(cell+2.7)<smoothstep(.45,1.,pour)*mix(.75,.22,torn);
			float every = mix(.4,1.3,chance(cell+7.3))*(wx_wet.z>0. ? mix(1.25,.5,pour) : 3.2);
			float t = mod(TIME+luck*9.,every);
			// 처마 끝에 맺힌 동안에는 매달려 있다.
			float drop = 4.9*t*t;
			vec2 off = (vec2(chance(cell+3.1),chance(cell+5.7))-.5)*CELL*.8*(1.-abs(sign(best)));
			p = vec3(at.x+best.x*.42+off.x,edge-.06-drop,at.y+best.y*.42+off.y);
			// 처마를 떠난 굵은 방울도 떨어질수록 바람에 밀린다.
			p.xz += wx_rain.zw*(.42*t*t);
			float range_m = distance(p,eye);
			if (stream) {
				vec3 top = vec3(p.x,edge-.04,p.z);
				float range_m = distance(vec3(top.x,eye.y,top.z),eye);
				fall_len = min(top.y-low,mix(9.,1.1,torn));
				mark = luck*37.;
				round_drop = 3.;
				seen = mix(.55,.38,torn)*close_by(range_m,.9,2.2)*(1.-smoothstep(10.,13.,range_m));
				vec3 side = normalize(cross(vec3(0.,1.,0.),top-eye));
				p = top+side*corner.x*max(mix(.004,.010,luck),pixel*range_m*.7)-vec3(0.,UV.y*fall_len,0.);
				p.xz += wx_rain.zw*(.05*UV.y*UV.y*fall_len);
			} else if (p.y>low) {
				float wide = max(.0017,pixel*range_m*.5);
				seen = .6*close_by(range_m,.7,2.6)*(1.-smoothstep(10.,13.,range_m));
				vec3 side = normalize(cross(vec3(0.,1.,0.),p-eye));
				p += side*corner.x*wide+vec3(0.,corner.y*(.006+9.8*t*.009),0.);
			}
		}
	}
	if (seen<=0.) p = vec3(0.,-1e4,0.);
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz;
	// 지도의 높이는 3cm 단위라 튀는 물이 바닥에 묻히곤 한다. 화면의 자리는 두고 눈 쪽으로만 당긴다.
	if (round_drop==2. || round_drop==4.) VERTEX *= 1.-min(.5,.09/max(.01,-VERTEX.z));
	POSITION = PROJECTION_MATRIX*vec4(VERTEX,1.);
}

void fragment() {
	vec2 q = UV*2.-1.;
	ALBEDO = tint;
	// 줄기는 가운데가 짙고 양 끝으로 스러진다.
	float line = (1.-q.x*q.x)*(1.-q.y*q.y);
	float crown = 0.;
	if (round_drop==2.) {
		// 튀는 물은 덩어리가 아니라 사방으로 튀었다 떨어지는 잔방울 몇 알과 그 밑의 옅은 물안개다.
		vec2 spot = vec2(q.x,1.-UV.y);
		vec2 texel = fwidth(spot);
		for (int i=0;i<5;i++) {
			float luck = fract(sin(float(i)*12.9+fall_len)*437.5);
			vec2 at = vec2((float(i)*.45-.9+(luck-.5)*.4)*mark,.05+mix(1.2,3.4,luck)*mark*(1.-mark));
			// 화소보다 작은 방울은 한 화소로 그리되 그만큼 옅게 한다.
			vec2 grain = max(vec2(mix(.045,.085,luck)),texel*.8);
			float thin = mix(.045,.085,luck)/max(grain.x,grain.y);
			crown = max(crown,(1.-smoothstep(.45,1.,length((spot-at)/grain)))*mix(.35,1.,thin));
		}
		vec2 puff = vec2(q.x*1.1,spot.y*1.8);
		crown = max(crown*.85,.20*max(0.,1.-dot(puff,puff)));
	} else if (round_drop==4.) {
		// 밑동이 넓고 끝에 방울이 맺힌 기둥. UV.y 는 위가 0
		float stem = mix(.28,.75,UV.y*UV.y);
		line = max((1.-smoothstep(stem*.5,stem,abs(q.x)))*.75,.7-.7*smoothstep(.4,.9,length(vec2(q.x,(UV.y-.12)*6.))));
	} else if (round_drop>2.) {
		// 떨어질수록 빨라지며 물줄기가 끊긴다. 위쪽은 이어져 있고 아래로 갈수록 방울진다.
		float fell = UV.y*fall_len;
		float since = sqrt(max(fell,0.)/4.9);
		float bead = .5+.5*sin((TIME-since)*61.+mark+2.*sin((TIME-since)*17.+mark));
		float thin = 1.-.45*smoothstep(0.,1.2,fell);
		line = (1.-smoothstep(thin*.5,thin,abs(q.x+.25*sin(fell*9.-TIME*11.+mark))))*mix(1.,bead*bead*1.2,smoothstep(.15,1.1,fell))*(1.-smoothstep(.55,1.,UV.y));
	}
	// 방울은 하늘빛을 띠므로 밝은 하늘과 뿌연 먼 곳 앞에서는 묻히고 어두운 벽 앞에서만 드러난다.
	float depth = textureLod(depth_map,SCREEN_UV,0.).r;
	float behind = depth<=0. ? 1e4 : 1./max(.0001,dot(vec2(depth,1.),vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w)));
	float plain = mix(1.,.1,smoothstep(9.,70.,behind));
	ALPHA = clamp(plain*seen*(round_drop==2. ? crown : line),0.,1.);
}

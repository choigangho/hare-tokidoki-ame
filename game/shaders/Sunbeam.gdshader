shader_type spatial;
// 창이나 천창으로 든 햇살 줄기. 기둥 모양 상자의 뒷면에 그리며, 눈에서 나간 선이 볕을 지나는 길이만큼 공기가 뿌옇게 빛난다.
// 상자는 창의 네모(u, v)를 볕이 가는 쪽(way)으로 민 것이다. HareBeam 이 만든다.
// lamp 를 켜면 가로등 밑에 퍼지는 빛을 그린다(world/weather/Lamps.gd). 셰이더 종류를 늘리지 않으려고 한 파일에 둔다.
render_mode unshaded,blend_add,fog_disabled,shadows_disabled,cull_front,depth_draw_never,depth_test_disabled;
#include "Sunbeam.gdshaderinc"
uniform sampler2D scene : hint_depth_texture,filter_nearest,repeat_disable;
uniform float dense = .10;         // 볕 속을 1 m 지날 때 더해지는 밝기
const int STEPS = 14;
varying vec3 far_point;
// 가로등. 등마다 INSTANCE_CUSTOM: r 흰 등이면 1, 전구면 0. g 지금 밝기
uniform bool lamp = false;
uniform vec3 cool = vec3(1.);
uniform vec3 warm = vec3(1.);
uniform float murk = 0.;           // 공기의 뿌연 정도. 맑은 밤에도 0 은 아니다
global uniform vec4 wx_wet;        // y 비의 세기, z 비가 오는 중
global uniform vec4 wx_wind;
const int LAMP_STEPS = 8;
varying flat vec4 bulb;            // 등의 자리와 빛이 닿는 거리
varying flat vec3 glow;

void vertex() {
	far_point = VERTEX;
	if (lamp) {
		bulb = vec4(MODEL_MATRIX[3].xyz,length(MODEL_MATRIX[1].xyz));
		far_point = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float away = distance(CAMERA_POSITION_WORLD,bulb.xyz);
		glow = mix(warm,cool,INSTANCE_CUSTOM.r)*INSTANCE_CUSTOM.g*(1.-smoothstep(45.,75.,away));
		if (away>75. || INSTANCE_CUSTOM.g<=0.) VERTEX = vec3(0.);
	}
}

float swirl(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p-i;
	f = f*f*(3.-2.*f);
	vec4 a = fract(sin(vec4(0.,1.,57.,58.)+dot(i,vec3(1.,57.,113.)))*43758.55);
	vec4 b = fract(sin(vec4(113.,114.,170.,171.)+dot(i,vec3(1.,57.,113.)))*43758.55);
	vec4 c = mix(a,b,f.z);
	return mix(mix(c.x,c.y,f.x),mix(c.z,c.w,f.x),f.y);
}

// 눈길이 등 밑의 공기를 지나며 받는 빛. 등에 가까운 곳일수록 촘촘히 살핀다.
vec3 lamp_air(vec3 eye,vec3 ray,float stop,vec3 side) {
	vec3 to = bulb.xyz-eye;
	float mid = dot(to,ray);
	float off = dot(to,to)-mid*mid;
	float half_way = sqrt(max(0.,bulb.w*bulb.w-off));
	float from = max(mid-half_way,.2);
	float end = min(mid+half_way,stop);
	if (end<=from) return vec3(0.);
	float gap = sqrt(max(off,0.)+.01);
	float a = atan((from-mid)/gap);
	float b = atan((end-mid)/gap);
	float air = 0.;
	float drops = 0.;
	for (int i=0;i<LAMP_STEPS;i++) {
		float t = mid+gap*tan(mix(a,b,(float(i)+.5)/float(LAMP_STEPS)));
		vec3 p = eye+ray*t-bulb.xyz;
		float r = length(p);
		float fall = 1.-min(r/bulb.w,1.);
		// 갓이 옆을 가려 빛은 아래로만 퍼지고 가장자리는 흐리다.
		float lit = smoothstep(.60,.93,-p.y/max(r,.001))*fall*(.25+.5*r);
		// 짙은 안개는 덩어리져 천천히 흐른다.
		float drift = mix(1.,.45+1.1*swirl((p+bulb.xyz)*.9-vec3(wx_wind.x,0.,wx_wind.y)*TIME*.25),smoothstep(.1,.5,murk));
		air += lit*drift;
		if (wx_wet.z>0.) {
			// 등 밑을 지나는 순간에만 빗줄기가 하얗게 드러난다.
			float x = (dot(p,side)+p.y*dot(side.xz,wx_wind.xy)*wx_wind.z*.05)*17.+float(i)*7.3;
			float line = floor(x);
			float who = fract(sin(line*12.9898+float(i)*78.2)*43758.55);
			float y = fract(p.y*.55+TIME*(4.2+who)+who*9.);
			drops += lit*(1.-smoothstep(.05,.22,abs(fract(x)-.5)))*smoothstep(.0,.1,y)*smoothstep(.42,.15,y)*step(who,.25+.6*wx_wet.y);
		}
	}
	return glow*(air*murk+drops*wx_wet.z*.9)*(b-a)/gap/float(LAMP_STEPS);
}

void fragment() {
	if (lamp) {
		vec4 wall = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(scene,SCREEN_UV).r,1.);
		// 하늘은 깊이가 0 이라 끝없이 멀다.
		float clear = abs(wall.w)<1e-6 ? 1e5 : length(wall.xyz/wall.w);
		ALBEDO = lamp_air(CAMERA_POSITION_WORLD,normalize(far_point-CAMERA_POSITION_WORLD),clear,INV_VIEW_MATRIX[0].xyz);
		ALPHA = 1.;
	} else {
		mat4 inside = inverse(MODEL_MATRIX);
		vec3 eye = (inside*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
		vec3 ray = normalize(far_point-eye);
		// 벽이나 물건에 가린 뒤쪽은 세지 않는다
		vec4 hit = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(scene,SCREEN_UV).r,1.);
		float stop = length(hit.xyz/hit.w);
		mat3 frame = inverse(mat3(u,v,way));
		vec3 a = frame*(eye-corner);
		vec3 b = frame*ray;
		b = mix(vec3(1e-5),b,step(vec3(1e-5),abs(b)));
		vec3 t0 = (vec3(0.)-a)/b;
		vec3 t1 = (vec3(1.)-a)/b;
		vec3 near3 = min(t0,t1);
		vec3 far3 = max(t0,t1);
		float from = max(max(near3.x,near3.y),max(near3.z,0.));
		float to = min(min(far3.x,far3.y),min(far3.z,stop));
		float sum = 0.;
		if(to>from) {
			float each = (to-from)/float(STEPS);
			float jitter = fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
			for(int i=0;i<STEPS;i++) {
				float t = from+(float(i)+jitter)*each;
				vec3 q = a+b*t;
				vec3 p = eye+ray*t;
				float air = .55+.90*swirl(p*2.3+vec3(TIME*.05,-TIME*.03,TIME*.04));
				// 숲에서 줄기 속으로 걸어 들어가면 눈앞이 뿌옇게 덮이지 않게 가까운 몫을 뺀다
				sum += daylight(q)*air*each*(leaves>0. ? smoothstep(.4,3.,t) : 1.);
			}
		}
		// 볕을 마주 볼수록 먼지가 밝다
		float ahead = pow(max(dot(ray,-normalize(way)),0.),3.);
		ALBEDO = sun*dense*sum*(.55+2.2*ahead);
		ALPHA = 1.;
	}
}

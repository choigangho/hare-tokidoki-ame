shader_type spatial;
// 창이나 천창으로 든 햇살 줄기. 기둥 모양 상자의 뒷면에 그리며, 눈에서 나간 선이 볕을 지나는 길이만큼 공기가 뿌옇게 빛난다.
// 상자는 창의 네모(u, v)를 볕이 가는 쪽(way)으로 민 것이다. HareBeam 이 만든다.
render_mode unshaded,blend_add,fog_disabled,shadows_disabled,cull_front,depth_draw_never,depth_test_disabled;
#include "Sunbeam.gdshaderinc"
uniform sampler2D scene : hint_depth_texture,filter_nearest,repeat_disable;
uniform float dense = .10;         // 볕 속을 1 m 지날 때 더해지는 밝기
const int STEPS = 14;
varying vec3 far_point;

void vertex() {
	far_point = VERTEX;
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

void fragment() {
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

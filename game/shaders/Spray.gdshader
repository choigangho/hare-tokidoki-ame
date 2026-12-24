shader_type spatial;
// 거센 바람에 물결이 안벽을 때려 튀는 물보라(world/districts/harbor/Spray.gd). 물방울과 뿌연 물안개를 한 번에 그린다.
render_mode cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, specular_disabled;
#include "res://shaders/Breeze.gdshaderinc"
uniform float clock = 0.;
varying flat vec4 seed;
varying flat float cover;
varying flat float kind;

float chance(vec2 p) {
	vec3 q = fract(p.xyx*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 b = floor(p);
	vec2 u = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(chance(b),chance(b+vec2(1,0)),u.x),mix(chance(b+vec2(0,1)),chance(b+vec2(1,1)),u.x),u.y);
}

// VERTEX 는 네 귀퉁이(-1~1). MODEL_MATRIX 는 안벽의 자리로, x 는 안벽을 따라, z 는 물 쪽.
// INSTANCE_CUSTOM: 자리 번호, 방울 번호, 종류(0 물방울, 1 물안개), 자리 폭(m)
void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 along = MODEL_MATRIX[0].xyz;
	vec3 out_ = MODEL_MATRIX[2].xyz;
	float slot = INSTANCE_CUSTOM.x;
	float one = chance(vec2(slot*7.1,3.));
	float period = 2.3+1.9*one;
	float beat = clock/period+one*13.;
	float turn = mod(floor(beat),499.);
	float age = fract(beat)*period;
	vec2 key = vec2(INSTANCE_CUSTOM.y*7.31,slot*19.7+turn*5.3);
	vec4 r = vec4(chance(key),chance(key.yx+31.7),chance(key*1.37+11.3),chance(key.yx*1.61+53.9));
	vec3 wind = vec3(wx_wind.x,0.,wx_wind.y)*wind_speed(foot+vec3(0.,14.,0.));
	// 안벽을 마주 보고 부는 바람일 때 가장 크게 튄다. 등진 자리에는 되돌아온 물결만 찰싹인다.
	float facing = -dot(wind,out_);
	float punch = max(facing,.42*length(wind));
	punch = smoothstep(3.,8.5,punch)*mix(.45,1.,chance(vec2(turn*1.3,slot+5.)));
	if (chance(vec2(turn,slot*2.3))>.30+.60*punch) punch = 0.;
	bool mist = INSTANCE_CUSTOM.z>.5;
	// 물결이 안벽을 훑고 지나가므로 옆자리는 조금 늦게 튄다.
	float x = (r.x-.5)*INSTANCE_CUSTOM.w*1.5;
	age -= .30*(x/INSTANCE_CUSTOM.w+.5)+(mist ? .05 : .16)*r.y;
	cover = 0.;
	kind = INSTANCE_CUSTOM.z;
	seed = r;
	vec3 p = vec3(0.,-1e4,0.);
	if (punch>.03 && age>0.) {
		float up = mix(1.9,6.8,punch)*(mist ? mix(.25,.95,r.z) : mix(.30,1.,sqrt(r.z)));
		vec3 v = vec3(0.,up,0.)+along*(r.w-.5)*1.9+out_*mix(.25,1.5,r.y);
		// 잔 물안개는 금세 바람에 실리고 굵은 방울은 제 갈 길을 간다.
		float drag = mist ? 2.6 : .45+.8*r.y;
		float gravity = mist ? 3.4 : 9.8;
		float eased = (1.-exp(-drag*age))/drag;
		vec3 term = wind*.85+vec3(0.,-gravity/drag,0.);
		p = foot+along*x+out_*(mist ? .30 : .08)+term*age+(v-term)*eased;
		vec3 now = term+(v-term)*exp(-drag*age);
		vec3 eye = CAMERA_POSITION_WORLD;
		vec3 look = normalize(eye-p);
		float range_m = distance(eye,p);
		float pixel = 2./(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y)*range_m;
		if (mist) {
			float size_m = (.16+.75*(1.-exp(-1.7*age)))*mix(.65,1.35,r.y)*(.55+.45*punch);
			vec3 right = normalize(cross(vec3(0.,1.,0.),look));
			vec3 top = cross(look,right);
			p += (right*VERTEX.x+top*VERTEX.y*mix(1.5,1.,smoothstep(0.,.6,age)))*size_m;
			cover = .34*sqrt(punch)*smoothstep(0.,.10,age)*exp(-1.25*age)*smoothstep(.35,1.3,range_m);
		} else {
			// 셔터가 열린 동안 지나간 만큼 길게 번진다.
			float real = mix(.004,.014,r.w*r.w);
			float wide = max(real,pixel*.55);
			vec3 axis = normalize(now);
			vec3 side = normalize(cross(axis,look)+vec3(1e-5,0.,0.));
			p += side*VERTEX.x*wide+axis*VERTEX.y*(wide+length(now)*.010);
			cover = .8*min(1.,real/wide*1.5)*smoothstep(0.,.05,age)*step(foot.y,p.y);
		}
		cover *= step(foot.y-.05,p.y);
	}
	UV = VERTEX.xy;
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz;
	NORMAL = normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
}

void fragment() {
	float r = length(UV);
	float body = 1.-smoothstep(.2,1.,r);
	if (kind>.5) {
		// 가장자리가 찢긴 물안개
		float torn = noise(UV*2.1+seed.xy*40.)*.55+noise(UV*5.3+seed.zw*40.)*.30+noise(UV*12.+seed.yx*40.)*.15;
		body *= smoothstep(.38,.78,torn+.25*(1.-r));
	}
	ALBEDO = vec3(.80,.84,.86);
	ROUGHNESS = 1.;
	AO = 1.;
	ALPHA = cover*body;
	// 물방울 뒤로 하늘빛이 비쳐 든다.
	BACKLIGHT = vec3(.35);
}

shader_type spatial;
// 우묵한 곳에 깔려 낮은 데로 흘러내리는 안개(world/weather/Mist.gd). 엔진의 입체 안개를 쓰지 않고 눈길을 열여섯 번만 짚는다.
// 둘레 땅보다 우묵한 만큼 두껍게 고이고 등성이는 저절로 비켜 간다. 눈높이 위로는 옅어 하늘과 먼 집은 가리지 않는다.
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
global uniform vec4 wx_run;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// 땅의 높이(r)와 우묵한 깊이(g). 자리는 finish_area 로 찾는다.
uniform sampler2D vale : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D finish_cover : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 finish_area = vec4(0.);
uniform float strength = 0.;
uniform vec3 tint : source_color = vec3(.8);
// 해가 있는 쪽과 그쪽 안개가 환해지는 몫
uniform vec3 sun_ray = vec3(0.,1.,0.);
uniform float sun_glow = 0.;
// 비탈을 타고 내려온 몫. 바람과 따로 흐른다.
uniform float slide = 0.;
const float REACH = 130.;
// 땅에 닿기 앞의 이만큼은 촘촘히 짚는다. 위에서 내려다볼 때 얇은 안개를 건너뛰지 않는다.
const float LAST = 14.;
// 눈앞은 비워 둔다. 발밑까지 뿌옇지 않다.
const float NEAR = 2.5;

void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}

float thick(vec3 q) {
	vec2 at = (q.xz-finish_area.xy)*finish_area.z;
	vec2 land = textureLod(vale,at,0.).rg;
	float high = q.y-land.r;
	float deep = smoothstep(0.,4.,land.g);
	if (deep<=0. || high>5.) return 0.;
	// 높이를 무늬의 자리에 더하면 무늬가 비탈 아래로 흐른다.
	vec2 flow = (q.xz-wx_run.xy*.35)*.017+vec2(.021,.013)*(land.r+slide);
	float broad = textureLod(grain,flow,0.).r;
	float fine = textureLod(grain,flow*4.3+vec2(.3,.7)+slide*.004-high*.05,0.).r;
	// 짙은 덩이는 높이 부풀고 그 사이는 바닥이 드러난다.
	float lump = smoothstep(.36,.68,.68*broad+.32*fine);
	float tall = mix(.35,1.9,lump)*mix(.6,1.25,deep);
	float body = exp(-max(high,0.)*max(high,0.)/(tall*tall))*mix(.12,1.,lump)*deep;
	// 상점가처럼 지붕을 덮은 길에는 들지 않는다.
	return body*step(textureLod(finish_cover,at,0.).r-16.,q.y+.4);
}

void fragment() {
	float d = textureLod(depth_map,SCREEN_UV,0.).r;
	vec3 ray = (INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,1.,1.)).xyz;
	ray /= -ray.z;
	float z = d<=0. ? 1e4 : 1./max(.0001,dot(vec2(d,1.),vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w)));
	float far = min(length(ray)*z,REACH);
	vec3 look = normalize(mat3(INV_VIEW_MATRIX)*ray);
	float jitter = .25+.5*fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float split = max(NEAR,far-LAST);
	float sum = 0.;
	float before = NEAR;
	for (int i=0;i<8;i++) {
		float next = mix(NEAR,split,pow(float(i+1)/8.,1.5));
		sum += thick(CAMERA_POSITION_WORLD+look*mix(before,next,jitter))*(next-before);
		before = next;
	}
	float part = max(0.,far-split)/8.;
	for (int i=0;i<8;i++) sum += thick(CAMERA_POSITION_WORLD+look*(split+(float(i)+jitter)*part))*part;
	float veil = 1.-exp(-sum*strength*.13);
	float toward = pow(max(0.,dot(look,sun_ray)),6.);
	ALBEDO = tint*(1.+sun_glow*toward);
	ALPHA = min(veil,.86);
}

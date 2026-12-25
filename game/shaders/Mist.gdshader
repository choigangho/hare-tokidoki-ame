shader_type spatial;
// 우묵한 곳에 깔려 낮은 데로 흘러내리는 안개(world/weather/Mist.gd). 엔진의 입체 안개를 쓰지 않고 눈길을 열두 번만 짚는다.
// 안개의 윗면은 둘레 땅의 평균 높이다. 그보다 낮은 골짜기에는 두껍게 고이고 등성이는 저절로 비켜 간다.
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
global uniform vec4 wx_run;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// 안개의 윗면(m)과 그 넓이(서쪽, 북쪽, 폭의 역수)
uniform sampler2D vale_top : filter_linear, repeat_disable, hint_default_black;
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

void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}

float thick(vec3 q) {
	vec2 at = (q.xz-finish_area.xy)*finish_area.z;
	float top = textureLod(vale_top,at,0.).r;
	if (q.y>top+2.6) return 0.;
	// 높이를 무늬의 자리에 더하면 무늬가 비탈 아래로 흐른다.
	vec2 flow = (q.xz-wx_run.xy*.35)*.011+vec2(.021,.013)*(top+slide);
	float broad = textureLod(grain,flow,0.).r;
	float fine = textureLod(grain,flow*3.7+vec2(.3,.7)+slide*.004,1.).r;
	float body = 1.-smoothstep(-2.6,1.,q.y-top-(broad-.5)*5.);
	body *= smoothstep(.30,.72,.7*broad+.3*fine);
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
	float jitter = fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float split = max(1.5,far-LAST);
	float sum = 0.;
	float before = 1.5;
	for (int i=0;i<6;i++) {
		float next = mix(1.5,split,pow(float(i+1)/6.,1.5));
		sum += thick(CAMERA_POSITION_WORLD+look*mix(before,next,jitter))*(next-before);
		before = next;
	}
	float part = max(0.,far-split)/6.;
	for (int i=0;i<6;i++) sum += thick(CAMERA_POSITION_WORLD+look*(split+(float(i)+jitter)*part))*part;
	float veil = 1.-exp(-sum*strength*.055);
	float toward = pow(max(0.,dot(look,sun_ray)),6.);
	ALBEDO = tint*(1.+sun_glow*toward);
	ALPHA = min(veil,.86);
}

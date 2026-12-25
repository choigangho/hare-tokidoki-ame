shader_type spatial;
// 도랑을 타고 흐르는 물(world/weather/Runnel.gd). UV 는 가운데에서 옆으로, 흘러 내려온 쪽으로 잰 거리(m).
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
#include "res://shaders/Puddle.gdshaderinc"
// 젖음, 비의 세기, 비가 내리면 1, 도랑에 흐르는 물
global uniform vec4 wx_wet;
// 흐르는 빠르기(m/s)
uniform float speed = .7;
varying float fill;

void vertex() {
	fill = smoothstep(.02,.75,wx_wet.w);
	VERTEX.y += mix(.022,.075,fill);
}

// 흐르는 쪽으로 늘어난 물결의 높이. 굵은 결은 천천히, 잔결은 빨리 떠내려간다.
float swell(vec2 at) {
	float run = TIME*speed;
	// 옆 벽에 부딪혀 비스듬히 엇갈리는 결
	float braid = finish_noise(vec2(at.x*17.+at.y*3.1,at.y*4.2-run*2.6))+finish_noise(vec2(at.x*17.-at.y*3.1+9.,at.y*4.2-run*3.1));
	float fine = finish_noise(vec2(at.x*46.,at.y*13.-run*13.));
	return braid*.38+fine*.24;
}

void fragment() {
	if (wx_wet.w<.02) discard;
	float far = smoothstep(6.,22.,-VERTEX.z);
	const float NIP = .006;
	float h = swell(UV);
	vec2 tilt = vec2(swell(UV+vec2(NIP,0.))-h,swell(UV+vec2(0.,NIP*2.))-h)/vec2(NIP,NIP*2.);
	tilt *= mix(.012,.040,fill)*(1.-.8*far);
	NORMAL = normalize(NORMAL*(FRONT_FACING ? 1. : -1.)-TANGENT*tilt.x-BINORMAL*tilt.y);
	// 빠른 물은 높은 결을 따라 하얗게 부서지며 줄지어 떠내려간다.
	float froth = finish_noise(vec2(UV.x*62.+2.*sin(UV.y*5.),UV.y*8.-TIME*speed*8.))*finish_noise(vec2(UV.x*140.+4.,UV.y*46.-TIME*speed*46.));
	float edge = smoothstep(.55,1.,abs(UV2.x));
	float foam = smoothstep(.46,.95,froth+.16*edge+.30*(h-.5))*smoothstep(.35,1.4,speed+.5*fill)*fill*(1.-.6*far);
	float graze = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	// 흐린 하늘은 고르게 밝아 비침만으로는 물결이 드러나지 않는다. 하늘 쪽으로 기운 비탈을 밝힌다.
	float sheen = smoothstep(-.10,.30,tilt.y*.8+tilt.x*.35);
	ALBEDO = mix(mix(vec3(.030,.030,.025),vec3(.135,.142,.140),sheen),vec3(.27,.29,.29),foam*.8);
	ROUGHNESS = mix(.07,.5,foam)+.15*far;
	SPECULAR = .5;
	// 하늘빛 지도의 칸이 도랑보다 굵어 땅속으로 읽힌다. AO 를 적어 두면 공통 마감이 그 지도를 덧대지 않는다.
	AO = .55;
	// 얕은 물이라 내려다보면 바닥이 비치고, 비스듬히 보면 하늘을 비춘다. 양 끝은 스며들 듯 옅어진다.
	ALPHA = clamp(mix(.30,.62,fill)+.45*pow(graze,3.)+foam*.5,0.,.96)*UV2.y*smoothstep(.02,.08,wx_wet.w);
}

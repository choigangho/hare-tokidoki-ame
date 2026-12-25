shader_type spatial;
// 아케이드 천창의 뿌연 유리를 밑에서 본 면(Arcade.gd). 바깥 빛이 유리에 퍼져 스스로 빛나는 것처럼 보인다.
render_mode unshaded, shadows_disabled, depth_draw_never, cull_back;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float day = 1.;
uniform vec3 sky_tint : source_color = vec3(.94,.95,.93);
global uniform vec4 wx_wet;
varying vec3 place;
#include "ArcadeDeep.gdshaderinc"

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float speck(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	vec4 h = fract(sin(vec4(dot(i,vec2(127.1,311.7)),dot(i+vec2(1.,0.),vec2(127.1,311.7)),dot(i+vec2(0.,1.),vec2(127.1,311.7)),dot(i+vec2(1.,1.),vec2(127.1,311.7))))*4375.85);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

void fragment() {
	vec2 q = place.xz;
	// 빗물에 쓸린 때가 고르지 않게 남고, 유리 장마다 때 탄 정도가 다르다.
	float broad = texture(grain,q*.11).r;
	float fine = texture(grain,q*.9+.3).r;
	float dirt = clamp((broad*.7+fine*.45-.42)*1.6,0.,1.);
	float sheet_tone = fract(sin(dot(floor(q/vec2(1.6,1.6)),vec2(41.7,289.3)))*4371.);
	vec3 col = sky_tint*day*mix(.62,1.06,1.-dirt)*mix(.86,1.04,sheet_tone);
	col = mix(col,col*vec3(.93,.95,.80),dirt*.8);
	// 우툴두툴한 불투명 유리라 속이 자잘하게 얼룩진다(N297 H270·H045). 멀어지면 고르게 풀어 반짝임을 막는다.
	float blur = max(length(dFdx(q)),length(dFdy(q)));
	float rough = (speck(q*24.)-.5)*.62*(1.-smoothstep(.012,.035,blur))+(speck(q*52.+7.)-.5)*.46*(1.-smoothstep(.006,.018,blur))+(speck(q*vec2(6.5,8.))-.5)*.20*(1.-smoothstep(.05,.14,blur));
	col *= .74+rough*.95;
	col = mix(col,col*vec3(.90,.97,.95),.7);
	// 안쪽 천창은 때가 두껍게 앉아 빛이 덜 든다. 입구에서 보면 안으로 갈수록 어둑하다. 유리는 때 탄 회색이다(N222).
	col *= mix(1.,.62,arcade_deep(q))*mix(1.,.60,smoothstep(16.,75.,length(VERTEX)));
	if (wx_wet.x>.05) {
		// 유리 위로 흐르는 물이 빛을 휘어 어두운 줄기와 밝은 줄기로 어른거린다. 비가 그치면 느려지며 사라진다.
		float run_down = TIME*mix(.05,.22,wx_wet.y)*(q.y>.55 ? -1. : 1.);
		float stream = texture(grain,vec2(q.x*1.9+.06*sin(q.y*3.),q.y*.13+run_down)).r-texture(grain,vec2(q.x*1.9+.03,q.y*.13+run_down)).r;
		col *= 1.+clamp(stream*1.6,-.28,.28)*wx_wet.x;
		// 유리를 두드리는 방울
		vec2 tile = q*7.;
		float beat = TIME*5.+fract(sin(dot(floor(tile),vec2(12.9,78.2)))*4375.)*9.;
		float hit = fract(sin(dot(floor(tile)+floor(beat),vec2(39.3,11.1)))*2437.);
		float ring = 1.-smoothstep(.05,.14,abs(length(fract(tile)-.5)-fract(beat)*.4));
		col *= 1.-.22*ring*(1.-fract(beat))*step(1.-.5*wx_wet.y,hit)*wx_wet.z;
	}
	ALBEDO = col;
	ALPHA = .93;
}

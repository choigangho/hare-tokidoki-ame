shader_type spatial;
// 아케이드 천창을 밑에서 본 면(Arcade.gd). 직사광을 막는 하얀 골판이 덮여 가는 검은 줄이 길을 가로질러 촘촘하고,
// 살 둘레에는 녹이, 겹친 자리에는 누런 띠가 앉았다. 바깥 빛이 퍼져 스스로 빛나는 것처럼 보인다.
render_mode unshaded, shadows_disabled, depth_draw_never, cull_back;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float day = 1.;
uniform vec3 sky_tint : source_color = vec3(.94,.95,.93);
// Arcade.gd 의 단면 좌표와 같다. x는 길 방향, y는 길 가로.
uniform float bend = 0.;
uniform float lean = 0.;
const float STEP = 3.7;
const float FIRST = -26.6;
const float RIB = .080;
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

vec2 in_street(vec2 w) {
	vec2 d = w-vec2(278.6,-78.);
	vec2 p = vec2(dot(d,vec2(.9285,-.3714)),dot(d,vec2(.3714,.9285)));
	if (p.x<bend) {
		float a = atan(lean);
		vec2 r = p-vec2(bend,0.);
		p = vec2(bend+r.x*cos(a)+r.y*sin(a),r.y*cos(a)-r.x*sin(a));
	}
	return p;
}

void fragment() {
	vec2 q = place.xz;
	vec2 s = in_street(q);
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
	col *= .97+rough*.42;
	col = mix(col,col*vec3(.92,.97,.93),.7);
	// 골판의 줄. 멀어지면 같은 밝기의 고른 면으로 풀린다.
	float w = fwidth(s.x);
	vec2 cell = vec2(floor((s.x-FIRST)/(STEP*.5)),floor((s.y+1.1)/.84));
	float pick = fract(sin(dot(cell,vec2(12.9898,78.233)))*43758.5453);
	float wobble = (speck(q*vec2(9.,9.))-.5)*.10;
	float ridge = abs(fract(s.x/RIB+wobble)-.5)*2.;
	float slit = 1.-smoothstep(.36-.30*w/RIB,.46+.30*w/RIB,ridge);
	float near = 1.-smoothstep(.28,.62,w/RIB);
	float line = mix(.38,slit,near)*(.86+.22*speck(q*vec2(14.,14.)+2.));
	// 칸마다 바랜 정도가 달라 줄이 조금씩 옅거나 짙다.
	line *= .72+.28*pick;
	col = mix(col,col*vec3(.022,.026,.034),clamp(line,0.,1.)*.97);
	// 얇은 살 옆에 두 장이 겹친 누런 띠
	float to_arch = mod(s.x-FIRST,STEP);
	float strap = 1.-smoothstep(.030,.036+w,abs(to_arch-STEP*.5-.17));
	strap = max(strap,.7*(1.-smoothstep(.014,.020+w,abs(to_arch-STEP*.5-.25))));
	col = mix(col,vec3(.17,.125,.055)*day*(.7+.6*fine),strap*.85);
	// 뼈대와 용마루를 따라 번진 녹과 때
	float side_z = abs(s.y-.6);
	float brink = min(min(abs(side_z-.10),abs(side_z-1.66)),min(to_arch-.09,STEP-.09-to_arch));
	float eaten = (1.-smoothstep(.02,.07+.13*speck(q*5.),brink))*(.62+.38*speck(q*vec2(3.1,2.7)+9.));
	col = mix(col,vec3(.085,.043,.018)*day,clamp(eaten,0.,1.)*.9);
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

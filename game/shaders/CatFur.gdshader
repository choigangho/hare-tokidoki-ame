shader_type spatial;
// 살갗 위로 겹겹이 띄운 막에 털 단면을 남긴다. 바깥 막일수록 털이 가늘고 결을 따라 눕는다.
// 털은 몇 가닥씩 뭉치고 끝이 밝아 폭신해 보인다.
render_mode cull_back,diffuse_lambert_wrap;
#include "Coat.gdshaderinc"
#include "CatLids.gdshaderinc"
uniform float layer = 0.;
uniform float longest = .028;   // 가장 긴 털(m)
varying vec3 rest;
varying vec3 way;
varying vec4 mask;
void vertex() {
	rest = vec3(UV,UV2.x);
	mask = COLOR;
	way = vec3(-TANGENT.z,TANGENT.y,TANGENT.x);
	float tall = COLOR.a*longest;
	VERTEX += NORMAL*tall*layer*.74+TANGENT.xyz*tall*layer*layer*.62;
	// 안쪽 굴곡보다 겉의 둥근 덩어리가 보이도록 아래로 처진다
	VERTEX.y -= tall*layer*layer*.10;
}
void fragment() {
	if (mask.a<.025) {
		discard;
	}
	// 눈 위로는 털이 넘어오지 않는다
	if (rest.x>.205 && length(eye_plane(rest)*vec2(.93,1.02/max(.8,eye_open)))<1.06 || lip_line(rest)<.0008+.0006*layer || nose_leather(rest)<.0003) {
		discard;
	}
	float clump = noise3(lie(rest,way,300.));
	float lock = noise3(rest*95.);
	// 칸이 줄지어 보이지 않게 자리를 흩뜨린다
	vec3 stray = vec3(noise3(rest*820.),noise3(rest*820.+31.),noise3(rest*820.+67.))-.5;
	vec3 p = lie(rest,way,1900.)+stray*3.2+(clump-.5)*layer*2.;
	vec3 cell = floor(p);
	vec3 f = fract(p)-.5;
	float h = hash3(cell+seed*7.);
	float reach = .34+.34*h+.30*clump+.16*lock;
	float thick = .74*(1.-layer/reach);
	if (layer>reach || length(f)>thick+.16*(1.-layer)) {
		discard;
	}
	vec3 tint = coat(rest,mask,way);
	ALBEDO = tint*mix(.74,1.12,smoothstep(0.,.75,layer))*(.96+.08*h);
	ROUGHNESS = 1.;
	SPECULAR = .08;
	BACKLIGHT = tint*.30*layer;
}

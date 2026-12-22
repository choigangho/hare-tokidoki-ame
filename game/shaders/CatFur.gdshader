shader_type spatial;
// 살갗 위로 겹겹이 띄운 막에 털 단면을 남긴다. 바깥 막일수록 털이 가늘고 결을 따라 눕는다.
render_mode cull_back;
#include "Coat.gdshaderinc"
uniform float layer = 0.;
varying vec3 rest;
varying vec3 way;
varying vec4 mask;
void vertex() {
	rest = vec3(UV,UV2.x);
	mask = COLOR;
	way = vec3(-TANGENT.z,TANGENT.y,TANGENT.x);
	float tall = COLOR.a*.014;
	VERTEX += NORMAL*tall*layer*.62+TANGENT.xyz*tall*layer*layer*.85;
}
void fragment() {
	if (mask.a<.06) {
		discard;
	}
	vec3 p = lie(rest,way,1650.);
	vec3 cell = floor(p);
	vec3 f = fract(p)-.5;
	float h = hash3(cell+seed*7.);
	float tuft = noise3(rest*240.);
	float reach = .45+.45*h+.22*tuft;
	float thick = .62*(1.-layer/reach);
	if (layer>reach || length(f)>thick+.12*(1.-layer)) {
		discard;
	}
	vec3 tint = coat(rest,mask,way);
	ALBEDO = tint*mix(.62,1.06,layer)*(.92+.16*h);
	ROUGHNESS = .86;
	SPECULAR = .22;
	BACKLIGHT = tint*.12*layer;
}

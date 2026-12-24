shader_type spatial;
// 바람에 날리는 잎(world/weather/Litter.gd). 보는 사람 둘레의 상자 안에서만 그리고, 셀 때만 늘어난다.
render_mode cull_disabled, skip_vertex_transform, shadows_disabled;
#include "res://shaders/Breeze.gdshaderinc"
global uniform vec4 wx_rain;
global uniform vec4 wx_wet;
uniform sampler2D finish_cover : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 finish_area = vec4(0.);
// wx_rain 의 거리는 44m 마다 되돌아가므로 상자 폭은 그 절반이어야 한다.
const vec3 BOX = vec3(22.,7.,22.);
varying flat vec4 leaf;

float roof(vec2 at) {
	return textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.;
}

mat3 turned(vec3 a) {
	vec3 s = sin(a);
	vec3 c = cos(a);
	return mat3(vec3(c.y*c.z,c.y*s.z,-s.y),vec3(s.x*s.y*c.z-c.x*s.z,s.x*s.y*s.z+c.x*c.z,s.x*c.y),vec3(c.x*s.y*c.z+s.x*s.z,c.x*s.y*s.z-s.x*c.z,c.x*c.y));
}

// VERTEX 는 상자 안의 자리, UV 는 네 귀퉁이, UV2 는 나타나는 차례와 빛깔, COLOR.r 은 1이면 바닥을 구르는 잎
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 seed = VERTEX;
	float blow = length(wx_rain.zw);
	vec3 p = vec3(0.,-1e4,0.);
	leaf = vec4(UV2,seed.y,0.);
	vec3 n = vec3(0.,1.,0.);
	// 여름 바닷바람에는 어쩌다 하나, 태풍의 돌풍에는 줄지어 난다. 젖은 바닥에는 잎이 달라붙는다.
	float share = smoothstep(2.5,12.,wx_wind.z*(1.+wx_wind.w));
	bool low = COLOR.r>.5;
	if (finish_area.z>0. && UV2.x<mix(.015,1.,share)*(low ? 1.-.8*wx_wet.x : 1.)) {
		float clock = wx_run.z;
		p = seed*BOX;
		p.xz += wx_rain.xy*(low ? .5 : 1.);
		p.xz += vec2(sin(clock*1.7+seed.z*40.),cos(clock*1.3+seed.x*40.))*(low ? .12 : .45);
		p.xz = eye.xz+mod(p.xz-eye.xz,BOX.xz)-BOX.xz*.5;
		float ground = roof(p.xz);
		vec3 spin = vec3(clock*mix(2.,6.,seed.x),clock*mix(1.,3.,seed.y),clock*mix(1.,4.,seed.z))+seed*20.;
		if (low) {
			// 바닥의 잎은 돌풍이 올 때만 들썩이며 미끄러진다.
			float hop = abs(sin(clock*5.+seed.x*30.))*smoothstep(3.,8.,blow);
			p.y = ground+.012+.10*hop;
			spin.xz *= .0;
			spin.x = 1.2*hop;
		} else {
			float fall = seed.y*BOX.y-TIME*.75+.35*sin(clock*2.3+seed.x*30.);
			p.y = eye.y+mod(fall-eye.y,BOX.y)-2.2;
			if (p.y<ground+.05) leaf.w = -1.;
		}
		float range_m = distance(p,eye);
		if (leaf.w<0. || ground>eye.y+1.2 || range_m<.9 || range_m>11.) {
			p = vec3(0.,-1e4,0.);
		} else {
			mat3 turn = turned(spin);
			float size = mix(.016,.034,fract(UV2.y*7.3))*(1.-smoothstep(9.,11.,range_m));
			vec2 c = (UV*2.-1.)*vec2(.52,1.)*size;
			p += turn*vec3(c.x,abs(c.x)*.5,c.y);
			n = turn[1];
		}
	}
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX)*n);
}

void fragment() {
	vec2 q = UV*2.-1.;
	// 끝이 뾰족한 잎
	float wide = (1.-q.y*q.y)*(1.-.25*q.y);
	if (abs(q.x)>wide*.92) discard;
	float vein = 1.-smoothstep(.02,.10,abs(q.x));
	vec3 tint = leaf.y<.45 ? vec3(.10,.17,.045) : leaf.y<.75 ? vec3(.20,.21,.06) : vec3(.23,.135,.055);
	ALBEDO = tint*(.8+.4*leaf.z)*(1.+.35*vein);
	ROUGHNESS = .8;
	BACKLIGHT = tint*.8;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

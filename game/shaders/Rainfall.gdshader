shader_type spatial;
// 보는 사람을 둘러싼 상자 안에서 되풀이되는 빗줄기와 바닥에 튀는 물방울(world/Air.gd). 지붕 밑에는 내리지 않는다.
render_mode unshaded, skip_vertex_transform, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D finish_cover : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 finish_area = vec4(0.);
uniform vec3 tint : source_color = vec3(.80,.85,.90);
uniform float strength = 1.;
const vec3 BOX = vec3(15.,9.,15.);
const float SPEED = 8.5;
const vec3 LEAN = vec3(.055,-1.,.035);
varying flat float seen;

float roof(vec2 at) {
	return textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.;
}

// VERTEX 는 상자 안의 자리(0~1), UV 는 네 귀퉁이, UV2.x 는 0 빗줄기 1 물방울
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 seed = VERTEX;
	vec2 corner = UV*2.-1.;
	float pixel = 2./(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
	vec3 p;
	seen = 0.;
	if (finish_area.z==0.) {
		p = vec3(0.,-1e4,0.);
	} else if (UV2.x<.5) {
		p = seed*BOX;
		p += LEAN*SPEED*(.85+.3*seed.x)*TIME;
		p = eye+mod(p-eye,BOX)-BOX*vec3(.5,.45,.5);
		float range_m = distance(p,eye);
		float wide = max(.0013,pixel*range_m*.5);
		// 가는 줄기는 굵게 그린 만큼 옅게 한다.
		seen = .34*(.0013/wide*.4+.6)*smoothstep(1.2,2.8,range_m)*(1.-smoothstep(5.,7.5,range_m));
		seen *= step(roof(p.xz),p.y+.1);
		vec3 along = normalize(LEAN);
		vec3 side = normalize(cross(along,p-eye));
		p += side*corner.x*wide-along*corner.y*(.17+.13*seed.z);
	} else {
		// 한 방울은 .28초 동안 튀고 다른 자리로 옮긴다.
		float beat = TIME/.28+seed.y*7.;
		float turn = floor(beat);
		float age = fract(beat);
		vec2 at = fract(seed.xz+turn*vec2(.7548,.5698))*12.;
		at = eye.xz+mod(at-eye.xz,12.)-6.;
		float h = roof(at);
		p = vec3(at.x,h,at.y);
		float range_m = distance(p,eye);
		seen = .30*(1.-age)*smoothstep(.8,1.8,range_m)*(1.-smoothstep(4.,6.,range_m));
		// 눈보다 높은 것은 지붕이다.
		seen *= step(h,eye.y-.5)*step(eye.y-4.,h);
		float size = .005+.012*age;
		vec3 side = normalize(cross(vec3(0.,1.,0.),p-eye));
		p += side*corner.x*max(size,pixel*range_m*.7)+vec3(0.,(.5-.5*corner.y)*size*1.5,0.);
	}
	VERTEX = p;
	if (seen<=0.) VERTEX = vec3(0.,-1e4,0.);
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(VERTEX,1.);
	VERTEX = (VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 q = abs(UV*2.-1.);
	ALBEDO = tint;
	ALPHA = seen*strength*(1.-q.x*q.x)*(1.-smoothstep(.3,1.,q.y));
}

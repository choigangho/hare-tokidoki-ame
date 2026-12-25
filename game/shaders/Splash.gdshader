shader_type spatial;
// 처마 끝에서 이어져 떨어지는 물줄기와 그 자리의 튐, 웅덩이를 밟을 때 튀는 물(world/weather/Splash.gd).
// 한 방울씩 떨어지는 물은 Rainfall.gdshader 가, 물에 비친 모습이 일그러지는 일은 Mirror.gdshader 가 맡는다.
render_mode unshaded, skip_vertex_transform, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/Puddle.gdshaderinc"
global uniform vec4 wx_rain;
global uniform vec4 wx_wet;
uniform sampler2D finish_cover : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 finish_area = vec4(0.);
// 지붕의 재질(Cover.gdshader). 2 기와, 3 양철
uniform sampler2D skins : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 tint : source_color = vec3(.77,.80,.83);
// 밟은 자리(x, y, z)와 밟은 때. tread_now 와 같은 시계
uniform vec4 treads[8];
uniform float tread_now = 0.;
// 지붕 높이 지도의 한 점(m). 기와 한 장의 폭과 비슷해 물줄기도 이 사이로 늘어선다.
const float CELL = .25;
varying flat float seen;
varying flat float what;
varying flat float mark;
varying flat float fall_len;
varying flat float torn;

float roof(vec2 at) {
	return textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.;
}

// VERTEX.y 는 0 물줄기, 1 떨어진 자리의 튐, 2 퍼지는 고리, 3 밟아서 튀는 방울.
// 0~2 는 VERTEX.xz 가 보는 사람에게서 센 칸의 번호, 3 은 x 가 몇째 걸음, z 가 방울의 씨앗이다.
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec2 corner = UV*2.-1.;
	float pixel = 2./(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
	vec3 p = vec3(0.,-1e4,0.);
	seen = 0.;
	what = VERTEX.y;
	mark = 0.;
	fall_len = 1.;
	torn = 0.;
	if (finish_area.z>0. && what>2.5) {
		vec4 step_at = treads[int(VERTEX.x+.5)];
		float t = tread_now-step_at.w;
		float shore = finish_shore(wx_wet.x,wx_wet.y);
		if (t>0. && t<.45 && finish_basin(step_at.xz)>shore && roof(step_at.xz)<step_at.y+1.5) {
			float luck = finish_hash(vec2(VERTEX.z,step_at.w*7.));
			float way = VERTEX.z*.7+luck;
			// 발 둘레에서 낮게 옆으로 튄다.
			vec3 toss = vec3(cos(way),0.,sin(way))*mix(.35,1.1,luck)+vec3(0.,mix(.6,1.5,finish_hash(vec2(luck,VERTEX.z))),0.);
			p = step_at.xyz+vec3(cos(way),0.,sin(way))*.07+toss*t-vec3(0.,4.9*t*t,0.);
			if (p.y>step_at.y) {
				float range_m = distance(p,eye);
				float real = mix(.003,.007,luck*luck);
				float wide = max(real,pixel*range_m*.6);
				seen = .75*min(1.,real/wide*1.4);
				vec3 side = normalize(cross(vec3(0.,1.,0.),p-eye));
				p += side*corner.x*wide+normalize(cross(p-eye,side))*corner.y*wide*1.5;
			}
		}
	} else if (finish_area.z>0. && wx_wet.w>.03) {
		vec2 cell = floor(eye.xz/CELL)+VERTEX.xz;
		vec2 at = (cell+.5)*CELL;
		float low = roof(at);
		vec2 best = vec2(0.);
		float edge = -1e3;
		for (int i=0;i<4;i++) {
			vec2 step_to = i<2 ? vec2(i==0 ? CELL : -CELL,0.) : vec2(0.,i==2 ? CELL : -CELL);
			float h = roof(at+step_to);
			if (h>edge) { edge = h; best = step_to; }
		}
		// 홈통이 받아 내는 처마는 새지 않는다. 몇 미터씩 이어져 넘치는 곳과 멀쩡한 곳이 갈린다.
		float luck = finish_hash(cell+2.7);
		float spill = smoothstep(.40,.72,finish_noise(cell*.075+3.))*mix(.25,1.,sqrt(luck))*step(.18,luck);
		// 옹벽이나 담의 끝에서는 물이 면을 타고 내리니 줄기를 세우지 않는다. 기와와 양철 지붕에서만 떨어진다.
		float skin = textureLod(skins,(at+best*1.6-finish_area.xy)*finish_area.z,0.).g;
		if (skin<1.5 || skin>3.5) spill = 0.;
		// 물이 줄면 약한 줄기부터 끊기고, 남은 줄기도 가늘어진다.
		float full = smoothstep(0.,.35,wx_wet.w*1.15-(1.-spill));
		if (full>0. && edge-low>1.6 && edge-low<9. && edge>eye.y+.4 && low<eye.y+.6) {
			torn = max(smoothstep(2.,7.,length(wx_rain.zw)),1.-smoothstep(0.,.55,full));
			mark = finish_hash(cell+7.3)*37.;
			vec2 away = -best/CELL;
			vec3 top = vec3(at.x+best.x*.42,edge-.03,at.y+best.y*.42);
			top.xz += best.yx/CELL*(finish_hash(cell+5.1)-.5)*.07;
			fall_len = top.y-low;
			float late = sqrt(fall_len/4.9);
			float push = mix(.08,.34,full*luck);
			// 떨어지는 동안 바람에 밀린다. 굵은 줄기일수록 덜 밀린다.
			vec2 blown = wx_rain.zw*mix(.10,.04,full);
			float range_m = distance(vec3(top.x,eye.y,top.z),eye);
			float near = smoothstep(.25,.7,range_m)*(1.-smoothstep(9.5,12.5,range_m));
			vec3 land = vec3(top.x,low,top.z);
			land.xz += away*push*late+blown*late*late;
			// 밀려난 자리의 바닥이 다르면(계단, 담) 그 높이에 맞춘다.
			float under = roof(land.xz);
			if (under<low && under>low-1.5) land.y = under;
			if (what<.5) {
				float t = late*sqrt(UV.y);
				p = top-vec3(0.,min(4.9*t*t,fall_len),0.);
				p.xz += away*push*t+blown*t*t;
				float real = mix(.0013,.0040,full*mix(.5,1.,luck))*mix(1.,.62,UV.y);
				float wide = max(real,pixel*range_m*.65);
				seen = mix(.42,.66,full)*near*min(1.,real/wide*1.5);
				p += normalize(cross(vec3(0.,1.,0.),p-eye))*corner.x*wide;
			} else if (what<1.5) {
				p = land;
				seen = .75*full*near;
				float size = mix(.05,.11,full);
				p += normalize(cross(vec3(0.,1.,0.),p-eye))*corner.x*size+vec3(0.,(1.-UV.y)*size*1.1,0.);
			} else {
				p = land+vec3(corner.x,0.,corner.y)*.20+vec3(0.,.012,0.);
				seen = .5*full*near*(1.-smoothstep(5.,9.,range_m));
			}
		}
	}
	if (seen<=0.) p = vec3(0.,-1e4,0.);
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz;
	// 지도의 높이는 3cm 단위라 바닥에 붙는 것은 눈 쪽으로 조금 당긴다.
	if (what>.5) VERTEX *= 1.-min(.3,.07/max(.01,-VERTEX.z));
	POSITION = PROJECTION_MATRIX*vec4(VERTEX,1.);
}

void fragment() {
	vec2 q = UV*2.-1.;
	float body = 0.;
	float light = 1.;
	if (what<.5) {
		// 위쪽은 이어진 물막대, 아래로 갈수록 방울로 끊긴다. 방울은 떨어지는 빠르기로 내려간다.
		float fell = UV.y*fall_len;
		float since = sqrt(fell/4.9);
		float beat = TIME-since;
		float bead = .5+.5*sin(beat*47.+mark+2.2*sin(beat*13.+mark));
		float split = mix(smoothstep(1.2,3.6,fell),smoothstep(.05,.6,fell),torn);
		float thin = mix(1.,.35+.65*bead,.35+.65*split);
		body = (1.-smoothstep(thin*.55,thin,abs(q.x)))*mix(1.,smoothstep(.25,.7,bead),split);
		// 물막대의 한쪽은 하늘을 받아 희고 다른 쪽은 뒤의 어둠을 비춘다.
		light = mix(.62,1.12,smoothstep(.7,-.5,q.x));
	} else if (what<1.5) {
		vec2 spot = vec2(q.x,1.-UV.y);
		vec2 texel = fwidth(spot);
		for (int i=0;i<7;i++) {
			float beat = TIME*4.3+float(i)*.143+mark;
			float age = fract(beat);
			float luck = fract(sin(floor(beat)*7.7+float(i)*12.9+mark)*437.5);
			vec2 at = vec2((luck*2.-1.)*age*.95,.03+mix(1.4,3.6,fract(luck*7.3))*age*(1.-age));
			vec2 grain = max(vec2(mix(.05,.10,fract(luck*3.7))),texel*.8);
			body = max(body,(1.-smoothstep(.45,1.,length((spot-at)/grain)))*(1.-age*.6)*min(1.,.07/max(grain.x,grain.y)+.2));
		}
		vec2 puff = vec2(q.x*1.2,spot.y*2.4);
		body = max(body,.30*max(0.,1.-dot(puff,puff)));
	} else if (what<2.5) {
		float r = length(q);
		for (int i=0;i<2;i++) {
			float age = fract(TIME*1.7+mark+float(i)*.5);
			float off = abs(r-age*.95)*14.;
			body += (1.-smoothstep(.2,1.,off))*(1.-age)*(1.-age)*(.45-.55*q.y/max(r,.05));
		}
		body = max(0.,body)*(1.-smoothstep(.85,1.,r));
	} else {
		body = 1.-smoothstep(.4,1.,length(q));
		light = mix(.7,1.15,smoothstep(.6,-.5,q.y));
	}
	float depth = textureLod(depth_map,SCREEN_UV,0.).r;
	float behind = depth<=0. ? 1e4 : 1./max(.0001,dot(vec2(depth,1.),vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w)));
	ALBEDO = tint*light;
	ALPHA = clamp(body*seen*mix(1.,.25,smoothstep(9.,70.,behind)),0.,1.);
}

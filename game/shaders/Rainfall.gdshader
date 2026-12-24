shader_type spatial;
// 빗줄기, 바닥에 튀는 물, 지붕 끝에서 떨어지는 물방울(world/Air.gd). 메시 하나를 보는 사람 둘레로 옮겨 가며 그린다.
// 지붕 높이 지도를 읽어 지붕 밑에는 내리지 않는다. 먼 비의 장막은 Contact.gdshader 가 맡는다.
render_mode unshaded, skip_vertex_transform, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D finish_cover : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 finish_area = vec4(0.);
// 빗방울은 둘레의 하늘을 뒤집어 비춘다. 하늘과 같은 빛깔이라 어두운 벽과 나무 앞에서만 또렷하다.
uniform vec3 tint : source_color = vec3(.70,.75,.79);
const vec3 LEAN = vec3(.055,-1.,.035);
const vec3 BOX = vec3(22.,12.,22.);
// 물방울을 떨어뜨릴 지붕 끝을 찾는 칸(m). 지도의 한 점과 같다.
const float CELL = .25;
varying flat float seen;
varying flat float round_drop;

float roof(vec2 at) {
	return textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.;
}

float chance(vec2 p) {
	vec3 q = fract(p.xyx*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

// VERTEX 는 상자 안의 자리(0~1), UV 는 네 귀퉁이, UV2.x 는 0 빗줄기 1 튀는 물 2 지붕 끝의 물방울(VERTEX.xz 가 칸 번호)
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 seed = VERTEX;
	vec2 corner = UV*2.-1.;
	float pixel = 2./(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
	vec3 p = vec3(0.,-1e4,0.);
	seen = 0.;
	round_drop = 0.;
	if (finish_area.z==0.) {
		p = vec3(0.,-1e4,0.);
	} else if (UV2.x<.5) {
		// 굵은 방울일수록 빨리 떨어지고 길게 번져 보인다. 굵은 것은 드물다.
		float big = seed.x*seed.x*seed.x;
		float speed = mix(5.5,9.,big);
		// 바람이 조금씩 바뀌며 함께 기운다.
		vec3 fall = normalize(LEAN+vec3(.045,0.,.03)*sin(TIME*.37+seed.z*.8)+vec3(.02,0.,-.02)*(seed.y-.5));
		p = seed*BOX+LEAN*speed*TIME;
		p = eye+mod(p-eye,BOX)-BOX*vec3(.5,.42,.5);
		float range_m = distance(p,eye);
		float real = mix(.0009,.0024,big);
		float wide = max(real,pixel*range_m*.5);
		// 화소보다 가는 줄기는 굵게 그린 만큼 옅게 한다. 비는 바람을 따라 성기었다 짙었다 한다.
		float gust = .7+.5*sin(p.x*.31+p.z*.23-TIME*.9)*sin(p.z*.17+TIME*.41);
		seen = mix(.30,.60,big)*mix(.55,1.,min(1.,real/wide*1.6))*gust;
		seen *= smoothstep(.7,2.4,range_m)*(1.-smoothstep(8.,11.,range_m))*step(roof(p.xz),p.y+.05);
		vec3 side = normalize(cross(fall,p-eye));
		p += side*corner.x*wide-fall*corner.y*speed*.0105;
	} else if (UV2.x<1.5) {
		// 한 방울은 .22초 동안 튀고 다른 자리로 옮긴다. 낮은 왕관처럼 퍼지며 사라진다.
		float beat = TIME/.22+seed.y*7.;
		float turn = floor(beat);
		float age = fract(beat);
		vec2 at = fract(seed.xz+turn*vec2(.7548,.5698))*14.;
		at = eye.xz+mod(at-eye.xz,14.)-7.;
		float h = roof(at);
		p = vec3(at.x,h,at.y);
		float range_m = distance(p,eye);
		seen = .62*(1.-age)*(1.-age)*smoothstep(.8,1.8,range_m)*(1.-smoothstep(5.,7.,range_m));
		// 눈보다 높은 것은 지붕이다. 낮은 담과 차 위에는 튄다.
		seen *= step(h,eye.y-.15)*step(eye.y-5.,h);
		float size = mix(.009,.028,seed.x*seed.z)*(.5+age);
		vec3 side = normalize(cross(vec3(0.,1.,0.),p-eye));
		p += side*corner.x*max(size,pixel*range_m*.6)+vec3(0.,(.5-.5*corner.y)*max(size*1.1,pixel*range_m),0.);
		round_drop = 2.;
	} else {
		// 지붕 높이가 뚝 떨어지는 칸이 처마 끝이다. 자리마다 다른 사이로 한 방울씩 맺혀 떨어진다.
		vec2 cell = floor(eye.xz/CELL)+seed.xz;
		vec2 at = (cell+.5)*CELL;
		float low = roof(at);
		vec2 best = vec2(0.);
		float edge = -1e3;
		for (int i=0;i<4;i++) {
			vec2 step_to = i<2 ? vec2(i==0 ? CELL : -CELL,0.) : vec2(0.,i==2 ? CELL : -CELL);
			float h = roof(at+step_to);
			if (h>edge) { edge = h; best = step_to; }
		}
		float luck = chance(cell);
		if (edge-low>1.4 && edge-low<9. && luck<.8) {
			float every = mix(.4,1.3,chance(cell+7.3));
			float t = mod(TIME+luck*9.,every);
			// 처마 끝에 맺힌 동안에는 매달려 있다.
			float drop = 4.9*t*t;
			vec2 off = (vec2(chance(cell+3.1),chance(cell+5.7))-.5)*CELL*.8*(1.-abs(sign(best)));
			p = vec3(at.x+best.x*.42+off.x,edge-.06-drop,at.y+best.y*.42+off.y);
			float range_m = distance(p,eye);
			if (p.y>low) {
				float wide = max(.0028,pixel*range_m*.6);
				seen = .8*smoothstep(.5,1.2,range_m)*(1.-smoothstep(10.,13.,range_m));
				vec3 side = normalize(cross(vec3(0.,1.,0.),p-eye));
				p += side*corner.x*wide+vec3(0.,corner.y*(.006+9.8*t*.009),0.);
			}
		}
	}
	if (seen<=0.) p = vec3(0.,-1e4,0.);
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz;
	POSITION = PROJECTION_MATRIX*vec4(VERTEX,1.);
}

void fragment() {
	vec2 q = UV*2.-1.;
	ALBEDO = tint;
	// 줄기는 가운데가 짙고 양 끝으로 스러진다. 튀는 물은 가장자리가 솟은 왕관 모양이다.
	float line = (1.-q.x*q.x)*(1.-q.y*q.y);
	float crown = (1.-smoothstep(.6,1.,abs(q.x)))*(1.-smoothstep(.2+.7*abs(q.x),.35+.75*abs(q.x),UV.y));
	ALPHA = seen*(round_drop>1. ? crown : line);
}

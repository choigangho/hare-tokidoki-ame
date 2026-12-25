shader_type spatial;
// 젖은 바닥과 웅덩이에 비치는 하늘과 집(world/Air.gd). 불투명한 물체를 다 그린 화면을 깊이로 되짚어,
// 바닥에서 튕긴 눈길이 닿는 곳의 색을 가져온다. 화면 밖의 것은 화면 가장자리의 빛깔로 어림한다.
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/Finish.gdshaderinc"
global uniform vec4 wx_run;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D facing : hint_normal_roughness_texture, repeat_disable, filter_nearest;
#endif
uniform float strength = 1.;
// 밟은 자리(x, y, z)와 밟은 때(world/weather/Splash.gd). tread_now 와 같은 시계
uniform vec4 treads[8];
uniform float tread_now = -1000.;

// 발을 디딘 자리에서 퍼지는 물결. 기울기(x, y)와 물마루(z)
vec3 tread_ring(vec3 p) {
	vec3 sum = vec3(0.);
	for (int i=0;i<8;i++) {
		float age = tread_now-treads[i].w;
		if (age<=0. || age>2.6 || abs(p.y-treads[i].y)>.4) continue;
		vec2 way = p.xz-treads[i].xz;
		float r = length(way);
		// 앞선 물결이 초속 45cm 로 나아가고 잔물결 서너 줄이 뒤따른다.
		float behind = age*.45+.05-r;
		if (behind<0. || behind>.42) continue;
		float power = 1.8*exp(-age*1.1)*smoothstep(0.,.03,behind)*(1.-smoothstep(.10,.42,behind))/(1.+r*1.2);
		float wave = sin(behind*62.);
		sum.xy += way/max(r,.01)*wave*power;
		sum.z += max(0.,wave)*power*(.55+.6*way.y/max(r,.01));
	}
	return sum;
}

void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}

float mirror_far(vec2 uv,vec2 unpack) {
	float d = textureLod(depth_map,uv,0.).r;
	return d<=0. ? 1e5 : 1./max(.0001,dot(vec2(d,1.),unpack));
}

void fragment() {
	if (wx_wet.x<.08 || finish_area.z==0.) discard;
	vec2 unpack = vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
	float z = mirror_far(SCREEN_UV,unpack);
	if (z>70.) discard;
	vec3 v = vec3((SCREEN_UV*2.-1.)*vec2(INV_PROJECTION_MATRIX[0].x,INV_PROJECTION_MATRIX[1].y),-1.)*z;
	vec3 p = (INV_VIEW_MATRIX*vec4(v,1.)).xyz;
	// 바다(높이 .25)와 그 물결은 스스로 하늘을 비춘다(Channel). 걸을 수 있는 땅은 모두 2 m 위에 있다.
	if (p.y<1.6) discard;
	vec3 look = normalize(p-CAMERA_POSITION_WORLD);
	if (look.y>-.01) discard;
	vec3 facet = normalize(cross(dFdx(p),dFdy(p)));
	float level = smoothstep(.955,.992,abs(facet.y));
	// 풀에는 물이 고이지 않는다. 재질은 알 수 없으니 화면의 빛깔로 가린다.
	vec3 base = textureLod(picture,SCREEN_UV,0.).rgb;
	level *= 1.-smoothstep(1.08,1.22,base.g/max(.001,max(base.r,base.b)));
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// 흙과 자갈, 낙엽은 젖어도 거칠다. 마감(Finish)이 매긴 거칠기를 읽어 그런 바닥을 뺀다.
	level *= 1.-smoothstep(.48,.60,textureLod(facing,SCREEN_UV,0.).w);
#endif
	if (!(level>0.)) discard;
	float open = finish_open(p,vec3(0.,1.,0.),0.);
	float wet = open*wx_wet.x*level;
	if (wx_wet.x<.995 && z<40.) wet *= mix(finish_drying(finish_dries(p,open,1.)).y,1.,smoothstep(20.,40.,z));
	if (wet<=.02) discard;
	float shore = finish_shore(wx_wet.x,wx_wet.y);
	float pool = smoothstep(shore,shore+.09,finish_basin(p.xz))*smoothstep(.3,.8,wet);
	// 웅덩이는 동그라미가 지나갈 때만 일그러지고, 젖기만 한 바닥은 늘 거칠게 흩어진다.
	float close = 1.-smoothstep(9.,20.,z);
	vec2 slope = vec2(0.);
	vec3 ring = vec3(0.);
	if (wx_wet.z>0. && close>0. && pool>0.) ring = finish_ring(p.xz*3.6,TIME,wx_wet.y)*close*pool;
	float trod_most = 0.;
	if (pool>0. && z<12.) {
		vec3 trod = tread_ring(p)*pool;
		slope += trod.xy*.22;
		ring.z += trod.z;
		// 발밑은 내려다보게 되어 비침이 옅다. 물결이 선 자리만 물낯이 드러나게 한다.
		trod_most = min(1.,length(trod.xy));
	}
	slope += ring.xy*.20;
	vec2 rough = vec2(finish_noise(p.xz*7.),finish_noise(p.zx*7.+5.))-.5;
	slope += rough*mix(.035,.003,pool);
	// 물 위를 스치는 바람
	slope += (vec2(finish_noise((p.xz-wx_run.xy*.2)*5.),finish_noise((p.zx-wx_run.yx*.17)*5.+9.))-.5)*.02*smoothstep(1.,6.,wx_wind.z)*pool;
	vec3 up = normalize(vec3(slope.x,1.,slope.y));
	vec3 way = reflect(look,up);
	way.y = max(way.y,.004);
	vec3 way_v = mat3(VIEW_MATRIX)*way;
	vec2 lens = vec2(PROJECTION_MATRIX[0].x,PROJECTION_MATRIX[1].y);
	float t = .12+z*.012;
	float before = 0.;
	vec2 at = vec2(-1.);
	bool hit = false;
	bool outside = false;
	float reach = 40.;
	for (int i=0;i<30;i++) {
		vec3 q = v+way_v*t;
		if (q.z>-.05) { outside = true; break; }
		vec2 uv = q.xy*lens/-q.z*.5+.5;
		at = clamp(uv,.004,.996);
		if (uv!=clamp(uv,0.,1.)) { outside = true; break; }
		float gap = -q.z-mirror_far(uv,unpack);
		if (gap>0. && gap<(t-before)*1.6+.25) { hit = true; break; }
		before = t;
		t = t*1.24+.05;
	}
	if (hit) {
		float lo = before;
		float hi = t;
		for (int i=0;i<5;i++) {
			float mid = (lo+hi)*.5;
			vec3 q = v+way_v*mid;
			if (-q.z>mirror_far(q.xy*lens/-q.z*.5+.5,unpack)) hi = mid; else lo = mid;
		}
		vec3 q = v+way_v*hi;
		at = q.xy*lens/-q.z*.5+.5;
		reach = hi;
	} else if (!outside && way_v.z<-.02) {
		// 아무것도 만나지 않으면 하늘이다.
		at = way_v.xy*lens/-way_v.z*.5+.5;
		if (all(greaterThan(at,vec2(0.))) && all(lessThan(at,vec2(1.))) && mirror_far(at,unpack)<400.) at = vec2(-1.);
	}
	float seen = at.x<0. ? 0. : outside ? .85 : 1.;
	// 비스듬히 볼수록 거울이 되고, 내려다보면 물 밑의 바닥이 보인다.
	float graze = 1.-clamp(dot(-look,up),0.,1.);
	float share = mix(.50*pow(graze,2.4),.10+.86*pow(graze,1.7),pool);
	share = max(share,.55*trod_most);
	vec3 tone = base;
	if (seen>0.) {
		// 젖기만 한 바닥에서는 비친 모습이 위아래로 길게 번진다. 멀리서 온 빛일수록 더 번진다.
		float blur = mix(.055,.0015,pool)*reach/(reach+z)*1.6;
		if (outside) blur = max(blur,.06);
		tone = vec3(0.);
		float sum = 0.;
		float turn = fract(52.98*fract(dot(FRAGCOORD.xy,vec2(.0671,.00584))))-.5;
		for (int i=0;i<9;i++) {
			float k = (float(i)-4.+turn)/4.;
			vec2 tap = at+vec2(fract(float(i)*.618+turn)*.5-.25,k)*blur*vec2(.55,1.);
			float w = exp(-k*k*1.6);
			// 밝은 등불이 점으로 튀지 않게 누른다.
			tone += min(textureLod(picture,clamp(tap,.001,.999),0.).rgb,vec3(4.))*w;
			sum += w;
		}
		tone /= sum;
		// 물결의 한쪽 비탈은 하늘을 받아 밝고 뒤쪽은 어둡다.
		tone *= 1.+.9*ring.z-.35*length(ring.xy)-.3*trod_most;
	}
	ALBEDO = tone;
	ALPHA = clamp(share*seen*wet*strength*(1.-smoothstep(50.,70.,z)),0.,.96);
}

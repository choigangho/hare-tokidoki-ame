// 창문 속 방. 유리 한 장에 구워 둔 방의 그림과 깊이를 읽어, 보는 자리에 따라 벽과 물건이 따로 움직여 보이게 한다.
// 방 열여섯 가지가 그림 다섯 장에 모여 있고(tools/windows), 재질에는 Interiors.gd 가 넣는다. 방을 늘려도 셰이더는 늘지 않는다.
uniform sampler2D room_day : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D room_lamp : source_color, filter_linear_mipmap, repeat_disable;
// 앞에 놓인 물건을 걷어 낸 벽과 바닥. 비스듬히 보아 물건 뒤가 드러날 때 쓴다.
uniform sampler2D room_day_back : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D room_lamp_back : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D room_deep : filter_nearest, repeat_disable;
// 방마다 폭, 높이, 깊이(m)와, 그림에 옆면이 없는 물건을 두껍게 치는 몫(m)
uniform vec4 room_size[16];
// 0 이면 방을 그리지 않고 예전의 어두운 유리로 둔다.
uniform float rooms = 0.;
const vec2 ROOM_GRID = vec2(4.,4.);
const float ROOM_REACH = 3.; // 그림을 뽑은 눈의 자리. make.py 의 REACH 와 같다

float room_depth(vec2 cell,vec2 p) {
	// 네 점의 깊이를 그대로 섞으면 물건과 벽 사이가 이어져 버린다. 가까운 쪽과 먼 쪽을 가른 뒤
	// 더 많이 차지한 쪽을 골라, 물건 가장자리가 그림의 네모난 칸을 따라 각지지 않게 한다.
	vec2 at = (cell+clamp(p,vec2(.003,.005),vec2(.997,.995)))/ROOM_GRID*vec2(textureSize(room_deep,0))-.5;
	ivec2 i = ivec2(floor(at));
	vec2 f = at-floor(at);
	vec4 d = vec4(texelFetch(room_deep,i,0).r,texelFetch(room_deep,i+ivec2(1,0),0).r,texelFetch(room_deep,i+ivec2(0,1),0).r,texelFetch(room_deep,i+ivec2(1,1),0).r);
	vec4 share = vec4((1.-f.x)*(1.-f.y),f.x*(1.-f.y),(1.-f.x)*f.y,f.x*f.y);
	float low = min(min(d.x,d.y),min(d.z,d.w));
	float high = max(max(d.x,d.y),max(d.z,d.w));
	if (high-low<.03) return dot(d,share);
	vec4 near = share*step(d,vec4((low+high)*.5));
	float sum = near.x+near.y+near.z+near.w;
	return sum>.5 ? dot(d,near)/sum : dot(d,share-near)/(1.-sum);
}

// at 은 방 앞면의 왼쪽 아래에서 잰 자리(m), way 는 눈길(오른쪽, 위, 바깥). wide_x, wide_y 는 화면 한 점이 앞면에서 차지하는 폭.
void look_in(vec2 at,vec3 way,int id,bool turned,vec2 wide_x,vec2 wide_y,int steps,out vec3 day,out vec3 lit) {
	vec3 size = room_size[id].xyz;
	if (turned) {
		at.x = size.x-at.x;
		way.x = -way.x;
	}
	way.x = abs(way.x)<1e-4 ? 1e-4 : way.x;
	way.y = abs(way.y)<1e-4 ? 1e-4 : way.y;
	way.z = min(way.z,-1e-3);
	vec3 out_at = vec3((step(0.,way.xy)*size.xy-at)/way.xy,-size.z/way.z);
	vec3 far = vec3(at,0.)+way*max(0.,min(out_at.x,min(out_at.y,out_at.z)));
	// 원근으로 누른 자리에서는 눈길이 곧은 선이라 고르게 나누어 훑으면 된다.
	float k = ROOM_REACH/(ROOM_REACH-far.z);
	vec3 a = vec3(at/size.xy,0.);
	vec3 b = vec3(.5+(far.xy/size.xy-.5)*k,(1.-k)*(ROOM_REACH+size.z)/size.z);
	a.y = 1.-a.y;
	b.y = 1.-b.y;
	vec2 cell = vec2(float(id%4),float(id/4));
	vec2 low = vec2(.003,.005);
	float before = 0.;
	float now = 1.;
	bool behind = false;
	for (int i=1;i<=steps;i++) {
		float s = float(i)/float(steps);
		vec3 p = mix(a,b,s);
		if (p.z<=room_depth(cell,p.xy)) {
			behind = false;
			before = s;
			continue;
		}
		if (behind) continue;
		// 처음 뒤로 넘어간 자리를 좁힌다.
		float hi = s;
		for (int j=0;j<5;j++) {
			float mid = (before+hi)*.5;
			vec3 q = mix(a,b,mid);
			if (q.z>room_depth(cell,q.xy)) hi = mid; else before = mid;
		}
		vec3 q = mix(a,b,hi);
		float near = 1.-q.z*size.z/(ROOM_REACH+size.z);
		// 물건 가장자리를 스쳐 한참 뒤로 들어간 눈길은 그 물건에 닿은 것이 아니다.
		if (q.z-room_depth(cell,q.xy)<room_size[id].w*near*near*(ROOM_REACH+size.z)/(ROOM_REACH*size.z)) {
			// 벽과 바닥은 상자에서 셈한 자리가 더 곧다. 깊이 그림의 칸이 물결로 보이지 않게 그쪽을 쓴다.
			if (distance(q,b)>.03) now = hi;
			behind = false;
			break;
		}
		behind = true;
	}
	vec3 hit = mix(a,b,now);
	if (!behind && now>=1.) {
		// 벽 그림에서 앞 물건과 맞닿은 줄에는 물건 빛깔이 번져 있다. 물건 반대쪽으로 조금 비켜 읽는다.
		vec2 rim = 1.6*ROOM_GRID/vec2(textureSize(room_deep,0));
		float edge = hit.z-.05;
		hit.x += rim.x*1.5*(step(room_depth(cell,hit.xy-vec2(rim.x,0.)),edge)-step(room_depth(cell,hit.xy+vec2(rim.x,0.)),edge));
		hit.y += rim.y*1.5*(step(room_depth(cell,hit.xy-vec2(0.,rim.y)),edge)-step(room_depth(cell,hit.xy+vec2(0.,rim.y)),edge));
	}
	vec2 uv = (cell+clamp(hit.xy,low,1.-low))/ROOM_GRID;
	float shrink = 1.-hit.z*size.z/(ROOM_REACH+size.z);
	wide_x *= shrink/size.xy/ROOM_GRID;
	wide_y *= shrink/size.xy/ROOM_GRID;
	if (!behind || now<1.) {
		day = textureGrad(room_day,uv,wide_x,wide_y).rgb;
		lit = textureGrad(room_lamp,uv,wide_x,wide_y).rgb;
	} else {
		day = textureGrad(room_day_back,uv,wide_x,wide_y).rgb;
		lit = textureGrad(room_lamp_back,uv,wide_x,wide_y).rgb;
	}
}

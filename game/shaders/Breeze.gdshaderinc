// 바람 하나를 천, 잎, 전선, 비, 안개가 함께 읽는다. 값은 world/weather/Weather.gd 가 매 프레임 넣는다.
// 방향(동, 남), 평균 풍속(m/s), 돌풍의 폭(0~1)
global uniform vec4 wx_wind;
// 돌풍 무늬가 흘러간 거리(m, 동·남), 흔들림의 시계(초, 바람이 셀수록 빠름), 바람개비가 돈 각도
global uniform vec4 wx_run;

// 바람을 타고 흘러가는 돌풍 무늬. -1 안팎에서 1.2 안팎. Weather.gd 의 gust_wave 와 같아야 한다.
float gust_wave(vec2 at) {
	vec2 q = at-wx_run.xy;
	float slow = dot(q,vec2(.041,-.026));
	float g = .50*sin(slow+1.2*sin(dot(q,vec2(-.019,-.033))));
	g += .32*sin(dot(q,vec2(.071,.112))+1.7+.8*sin(slow));
	g += .18*sin(dot(q,vec2(-.235,.171))+4.1);
	// 돌풍은 갑자기 세지고 길게 잦아든다.
	return g+.45*g*abs(g);
}

// 같은 무늬를 many 배 잘게. 흘러가는 빠르기는 바람과 같다.
float gust_fine(vec2 at, float many) {
	return gust_wave((at-wx_run.xy)*many+wx_run.xy);
}

// 그 자리의 풍속(m/s). 낮은 골목은 집에 막혀 약하고 언덕 위는 세다.
float wind_speed(vec3 p) {
	return wx_wind.z*max(.08,1.+wx_wind.w*gust_wave(p.xz))*mix(.72,1.15,smoothstep(4.,60.,p.y));
}

// 풍속을 물건이 밀리는 정도로 바꾼다. 여름 바닷바람(3m/s)이 .4쯤이고, 센 바람에는 더 휘지 않고 버틴다.
float breeze(vec3 p) {
	float push = .34*pow(wind_speed(p)*.4,1.5);
	return push/(1.+.30*push);
}

// 자락 끝은 위쪽보다 조금 늦게 같은 돌풍을 맞는다.
float breeze_late(vec3 p, float seconds) {
	return breeze(p-vec3(wx_wind.x,0.,wx_wind.y)*(wx_wind.z*seconds));
}

// 걸어 둔 천의 앞뒤(z)로 미는 몫. 뒤에는 대개 문이나 벽이 있어 조금만 밀린다.
float across_cloth(mat4 model) {
	float side = dot(normalize(model[2].xz+vec2(1e-5,0.)),wx_wind.xy);
	return side<0. ? side*.45 : max(side,.12);
}

vec3 sway(vec3 local, mat4 model, float weight) {
	vec3 p = (model*vec4(local,1.)).xyz;
	float gust = breeze(p);
	float clock = wx_run.z;
	// 줄기는 바람 쪽으로 누운 채 천천히 되튀고, 잎은 잘게 떤다.
	float swing = sin(2.1*clock+dot(p.xz,vec2(.31,.23)));
	float ripple = sin(4.7*clock+dot(p,vec3(2.3,2.1,1.2)));
	float lean = gust*(1.+.30*swing);
	vec3 shift = vec3(wx_wind.x,-.10*lean,wx_wind.y)*lean+vec3(.21,-.17,.09)*ripple*(.35+.75*gust);
	weight *= 1.+1.1*smoothstep(.6,2.,gust);
	// 수목은 균일 배율이다. 회전된 인스턴스도 바람의 방향은 마을 좌표에 맞춘다.
	return transpose(mat3(model))*shift*(weight*inversesqrt(dot(model[0].xyz,model[0].xyz)));
}

// 걷는 사람이 밟은 자리(world/nature/Tread.gd). 지금 선 자리와 지나온 세 자리(x, 발 높이, z)와 풀이 누운 정도.
global uniform vec4 wx_tread_a;
global uniform vec4 wx_tread_b;
global uniform vec4 wx_tread_c;
global uniform vec4 wx_tread_d;

// 지나온 길 한 토막이 풀을 미는 쪽과 세기
vec2 tread_part(vec2 at, vec4 to, vec4 from) {
	vec2 way = to.xz-from.xz;
	float share = clamp(dot(at-from.xz,way)/max(dot(way,way),1e-4),0.,1.);
	vec2 off = at-from.xz-way*share;
	float gap = length(off);
	// 발밑 한가운데의 풀은 걸어가는 쪽으로 눕는다.
	vec2 aside = normalize(off+way*(.12/max(length(way),.05))+vec2(1e-4,0.));
	return aside*(1.-smoothstep(.10,.58,gap))*mix(from.w,to.w,share);
}

// 발에 밀려 누운 풀. rise 는 뿌리에서 잰 높이(m), give 는 눕는 정도(나무처럼 뻣뻣하면 0). 뿌리는 그대로 두고 길이도 지킨다.
vec3 tread(vec3 local, mat4 model, float rise, float give) {
	if (give<=0. || rise<=0.) return vec3(0.);
	vec3 p = (model*vec4(local,1.)).xyz;
	vec2 near = p.xz-wx_tread_a.xz;
	if (dot(near,near)>12. || abs(p.y-wx_tread_a.y)>1.8) return vec3(0.);
	vec2 lean = tread_part(p.xz,wx_tread_a,wx_tread_b);
	vec2 other = tread_part(p.xz,wx_tread_b,wx_tread_c);
	if (dot(other,other)>dot(lean,lean)) lean = other;
	other = tread_part(p.xz,wx_tread_c,wx_tread_d);
	if (dot(other,other)>dot(lean,lean)) lean = other;
	// 담 위의 풀은 다리에 닿지 않는다.
	float foot = p.y-wx_tread_a.y;
	lean *= give*.88*(1.-smoothstep(.7,1.2,foot))*smoothstep(-1.2,-.5,foot);
	float tall = min(rise,.5);
	vec3 shift = vec3(lean.x,sqrt(max(1.-dot(lean,lean),0.))-1.,lean.y)*tall;
	return transpose(mat3(model))*shift/max(dot(model[0].xyz,model[0].xyz),1e-6);
}

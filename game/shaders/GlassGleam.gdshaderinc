// 투명한 유리에 비치는 둘레. 따라다니는 반사 상자(world/Look.gd)를 또렷하게 받는다. 새 그림은 쓰지 않는다.
// 맑은 유리(NightPane)와 집 창(Window)이 함께 쓴다. 세기 0이면 예전 유리와 같다.
global uniform float wx_glass;

// 유리가 되비추는 몫. 앞뒤 두 면을 합쳐, 마주 보면 일곱에 하나쯤이고 비스듬할수록 거울이 된다.
float gleam_share(float gleam_facing) {
	float gleam_one = .08+.92*pow(1.-clamp(gleam_facing,0.,1.),5.);
	return 2.*gleam_one/(1.+gleam_one);
}

// 반사 상자는 걷는 사람 둘레만 찍는다. 그 끝에 닿기 전에 예전 유리로 돌아간다.
float gleam_near(float gleam_far) {
	return min(wx_glass,1.)*(1.-smoothstep(8.,15.,gleam_far));
}

// 판유리는 조금씩 휘어 있어 비친 처마와 전선이 살짝 일렁인다. 마을 좌표의 기울기를 돌려준다.
vec3 gleam_wave(vec3 gleam_place,vec3 gleam_out) {
	vec3 gleam_side = normalize(vec3(gleam_out.z,0.,-gleam_out.x)+vec3(1e-5,0.,0.));
	vec2 q = vec2(dot(gleam_place,gleam_side),gleam_place.y);
	return gleam_side*sin(q.y*2.9+sin(q.x*1.7)*.8)*.006+vec3(0.,1.,0.)*sin(q.x*2.3+q.y*.9)*.005;
}

// 평평한 벽의 줄눈을 정말 파인 것처럼 보이게 하는 공통 부분(Masonry, Blockwork).
// 줄눈의 깊이를 식으로 아는 셰이더에서 눈길을 따라 벽 속으로 들어가며 돌에 닿는 자리를 찾는다. 높이 그림은 쓰지 않는다.
// 1 켬, 0 끔(견줄 때만). 가까운 벽에만 쓰고 멀어지면 저절로 사라진다.
uniform float carve = 1.;
const float CARVE_NEAR = 5.;
const float CARVE_FAR = 9.;
const int CARVE_STEPS = 8;

float carve_fade(vec3 vertex) {
	return carve*(1.-smoothstep(CARVE_NEAR,CARVE_FAR,length(vertex)));
}

// 벽에 편 좌표(at, 미터)가 면 위에서 늘어나는 방향 둘. 좌표를 어떻게 폈든 화면에서 바로 잰다.
void carve_frame(vec3 vertex,vec3 normal,vec2 at,out vec3 across,out vec3 up) {
	vec3 carve_dx = dFdx(vertex);
	vec3 carve_dy = dFdy(vertex);
	vec3 carve_a = cross(carve_dy,normal);
	vec3 carve_b = cross(normal,carve_dx);
	float carve_area = dot(carve_dx,carve_a);
	carve_area = abs(carve_area)<1e-12 ? 1e-12 : carve_area;
	vec2 carve_u = vec2(dFdx(at.x),dFdy(at.x));
	vec2 carve_v = vec2(dFdx(at.y),dFdy(at.y));
	across = (carve_a*carve_u.x+carve_b*carve_u.y)/carve_area;
	up = (carve_a*carve_v.x+carve_b*carve_v.y)/carve_area;
}

// 벽 속으로 1 m 들어갈 때 벽에 편 좌표가 밀리는 거리. 아주 비스듬히 보면 무늬가 늘어지므로 끝을 둔다.
vec2 carve_slide(vec3 vertex,vec3 normal,vec3 across,vec3 up) {
	vec3 carve_look = normalize(vertex);
	vec2 carve_way = vec2(dot(carve_look,across),dot(carve_look,up))/max(-dot(carve_look,normal),.2);
	return carve_way*min(1.,3./max(length(carve_way),.001));
}

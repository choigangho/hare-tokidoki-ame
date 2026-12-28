// 가게 안이 바깥에서는 그림 한 장처럼 납작하게 눌려 있다가, 문이 열리면 그림이 뒤로 물러나며 물건을 제자리에 하나씩 남긴다.
// fold: 문이 선 자리(세계 z), 안쪽 방향(±1, 0이면 접지 않음), 그림이 물러난 깊이(m), 자리를 잡을 때 통 튀는 높이(m)
// 접지 않는 가게는 넷째 값이 -1이고 셋째 값이 안쪽 공기의 짙기다. 물건은 한 점도 움직이지 않고, 김과 역광에 가려 그림자로만 보이다가
// 다가갈수록 공기가 맑아지며 빛과 옆면이 살아난다.
// 넷째 값이 -2이면 캄캄한 방이다. 셋째 값은 눈이 어둠에 익은 정도로, 바탕빛에만 곱한다.
instance uniform vec4 fold = vec4(0.);
const vec3 MURK = vec3(.66, .335, .105);

vec3 folded(vec3 w) {
	if (fold.y == 0. || fold.w < 0.) return w;
	float d = (w.z - fold.x) * fold.y;
	if (d <= 0.) return w;
	float p = fold.z;
	float k = clamp(p * .8, .001, .55);
	float h = clamp(.5 + .5 * (p - d) / k, 0., 1.);
	float m = mix(p, d, h) - k * h * (1. - h) + max(d - p, 0.) * .012;
	float after = p - d;
	if (after > 0. && fold.w > 0.) w.y += fold.w * exp(-after * 3.2) * abs(sin(after * 7.));
	w.z = fold.x + fold.y * max(m, d * .012);
	return w;
}

float grid4(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.));
	const int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + .5) / 16.;
}

// 안쪽으로 d m 들어간 점에서 눈까지 오는 빛의 몫과, 그 사이 공기가 스스로 띠는 빛
vec2 murk(vec3 w) {
	if (fold.w >= 0. || fold.w < -1.5) return vec2(1., 0.);
	float d = max((w.z - fold.x) * fold.y, 0.);
	return vec2(exp(-fold.z * d), 1. - exp(-fold.z * d * .40));
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(hash(i), hash(i + vec2(1., 0.)), f.x), mix(hash(i + vec2(0., 1.)), hash(i + vec2(1.)), f.x), f.y);
}

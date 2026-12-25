// 모형과 그림(GroveCard.gdshader)이 점점이 섞이며 바뀐다. 양쪽이 같은 점을 나눠 가져 겹치거나 비지 않는다.
// 나무 한가운데(모형의 자리에서), 바뀌기 시작하는 거리와 다 바뀌는 거리. 끝이 0 이면 바뀌지 않는다.
uniform vec3 middle = vec3(0.);
uniform vec2 swap = vec2(0.);

// 그림이 차지한 몫. 그림자를 그릴 때도 걷는 사람의 눈에서 잰다.
float faded(mat4 model, mat4 walker) {
	if (swap.y<=0.) return 0.;
	return smoothstep(swap.x,swap.y,distance((model*vec4(middle,1.)).xyz,walker[3].xyz));
}

float fade_grain(vec2 at) { return fract(52.9829189*fract(dot(floor(at),vec2(.06711056,.00583715)))); }

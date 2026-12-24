// 햇살 줄기와 그 속의 먼지가 함께 쓰는 볕의 모양
uniform vec3 corner;               // 창의 한 모서리
uniform vec3 u;                    // 창의 가로
uniform vec3 v;                    // 창의 세로
uniform vec3 way;                  // 볕이 가는 쪽. 길이는 줄기의 길이
uniform vec2 panes = vec2(1.);     // 창살이 나눈 칸 수
uniform float bar = .02;           // 창살의 반폭(창 크기에 대한 비율)
uniform float haze = .03;          // 창가에서 볕 가장자리가 번지는 폭
uniform vec3 sun = vec3(0.);       // 지금 볕의 빛깔. 0 이면 아무것도 보이지 않는다

// q 는 창의 가로·세로와 줄기를 따라간 비율(0~1). 멀어질수록 가장자리와 창살 그늘이 번진다.
float daylight(vec3 q) {
	float soft = haze*(1.+2.*q.z);
	vec2 edge = smoothstep(vec2(0.),vec2(soft*2.),q.xy)*smoothstep(vec2(0.),vec2(soft*2.),1.-q.xy);
	vec2 cell = abs(fract(q.xy*panes+.5)-.5)/panes;
	vec2 gap = mix(vec2(1.),smoothstep(vec2(bar-soft*.5),vec2(bar+soft*.7),cell)*.80+.20,step(vec2(1.5),panes));
	return edge.x*edge.y*gap.x*gap.y*exp(-.9*q.z)*smoothstep(1.,.70,q.z)*smoothstep(-.02,.16,q.z);
}

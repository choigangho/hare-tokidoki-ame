// 햇살 줄기와 그 속의 먼지가 함께 쓰는 볕의 모양
uniform vec3 corner;               // 창의 한 모서리
uniform vec3 u;                    // 창의 가로
uniform vec3 v;                    // 창의 세로
uniform vec3 way;                  // 볕이 가는 쪽. 길이는 줄기의 길이
uniform vec2 panes = vec2(1.);     // 창살이 나눈 칸 수
uniform float bar = .02;           // 창살의 반폭(창 크기에 대한 비율)
uniform float haze = .03;          // 창가에서 볕 가장자리가 번지는 폭
uniform float leaves = 0.;          // 0 보다 크면 창살 대신 잎 사이로 샌다. 1 m 안에 드는 틈의 수
uniform vec3 sun = vec3(0.);       // 지금 볕의 빛깔. 0 이면 아무것도 보이지 않는다

float speck(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p-i;
	f = f*f*(3.-2.*f);
	vec4 r = fract(sin(vec4(0.,1.,57.,58.)+dot(i,vec2(1.,57.)))*43758.55);
	return mix(mix(r.x,r.y,f.x),mix(r.z,r.w,f.x),f.y);
}

// 잎 사이의 틈. 바람에 조금씩 흔들려 줄기가 짙어졌다 옅어진다.
float through_leaves(vec2 at) {
	vec2 sway = vec2(sin(TIME*.55+at.y*.8),cos(TIME*.43+at.x*.7))*.05;
	float n = speck((at+sway)*leaves+corner.xz)*.65+speck((at-sway)*leaves*2.3+corner.zx)*.35;
	return smoothstep(.52,.78,n);
}

// q 는 창의 가로·세로와 줄기를 따라간 비율(0~1). 멀어질수록 가장자리와 창살 그늘이 번진다.
float daylight(vec3 q) {
	float soft = haze*(1.+2.*q.z);
	vec2 edge = smoothstep(vec2(0.),vec2(soft*2.),q.xy)*smoothstep(vec2(0.),vec2(soft*2.),1.-q.xy);
	vec2 cell = abs(fract(q.xy*panes+.5)-.5)/panes;
	vec2 gap = mix(vec2(1.),smoothstep(vec2(bar-soft*.5),vec2(bar+soft*.7),cell)*.80+.20,step(vec2(1.5),panes));
	if (leaves>0.) gap = vec2(through_leaves(q.xy*vec2(length(u),length(v))),1.);
	return edge.x*edge.y*gap.x*gap.y*exp(-.9*q.z)*smoothstep(1.,.70,q.z)*smoothstep(-.02,.16,q.z);
}

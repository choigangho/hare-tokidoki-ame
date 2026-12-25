// 「창문 속 방」을 켜기 전의 창 안쪽. 켜기로 정하면 이 파일과 Window.gdshader 의 갈래를 함께 지운다.
vec3 plain_drapes(vec2 uv,vec2 inner,vec2 size_m,float seed,float detail) {
	float dye = fract(seed*31.73);
	float pull = fract(seed*59.17);
	float tie = fract(seed*13.61);
	float center = .5+(dye-.5)*.13;
	float y = uv.y-(.28+.23*tie);
	float tuck = exp(-25.*y*y);
	float half_gap = .018+pull*.24;
	float left = half_gap*(.72+.7*tie);
	float right = half_gap*(1.42-.72*tie);
	if (seed<.39) {
		// 한쪽으로 걷은 창
		left = tie<.5 ? .52 : pull*.11-.18;
		right = tie<.5 ? pull*.11-.18 : .52;
	} else if (seed<.56) {
		left = -.01;
		right = -.01;
	} else if (seed<.76) {
		left *= .61+.81*tuck;
		right *= .53+.92*tuck;
	}
	float x = uv.x-center;
	float edge = max(-x-left,x-right)*size_m.x;
	// 묶은 쪽만 주름을 당기고 바깥 끝은 창틀 가까이에 그대로 둔다.
	float pattern = edge*min(1.75,.5/max(.5-(x<0. ? left : right),.12));
	float folds = pattern*(34.+17.*tie)+.24*sin(uv.y*4.+dye*6.);
	float wave = .79+detail*(.14*cos(folds)+.056*sin(folds*1.94+.8));
	float hem = min(abs(edge-.023),abs(uv.y*size_m.y-.058));
	wave *= 1.-.16*detail*(1.-smoothstep(.003,.009,hem));
	vec3 linen = mix(vec3(.42,.382,.319),vec3(.198,.285,.30),dye);
	if (dye<.12) { linen = vec3(.295,.17,.145); }
	if (dye>.83) { linen = vec3(.30,.33,.216); }
	if (seed>=.56 && seed<.76) {
		float ribbon = 1.-smoothstep(.018,.029,abs(y+.046*x)*size_m.y);
		wave *= 1.-.39*ribbon*detail;
	}
	vec3 behind = vec3(.031,.042,.048);
	if (tie>.24) {
		float pleat = .76+.13*detail*sin(inner.x*size_m.x*74.);
		float border = smoothstep(.005,.036,abs(inner.x-.5));
		behind += vec3(.16,.173,.167)*pleat*border;
	}
	float cloth = smoothstep(-.005,.005,edge);
	return mix(behind,linen*wave,cloth);
}

vec3 plain_inside(vec2 uv,vec2 inner,vec2 size_m,float seed,float detail) {
	vec3 inside = vec3(0.035,0.043,0.052);
	if (size_m.y<=0.32 || size_m.x<=0.42 || seed>=0.87) return inside;
	if (seed>=0.24) return plain_drapes(uv,inner,size_m,seed,detail);
	// 내린 길이가 다른 가로 블라인드
	float variant = fract(seed*31.73);
	float edge = 0.02+0.61*fract(seed*59.17);
	float slat = (uv.y-edge)*size_m.y*19.0;
	float band = .81+.19*detail*sin(slat*6.28318);
	if (variant>.64) { band = .93-.21*detail*(1.-smoothstep(.008,.021,abs(slat-.38)*.052)); }
	vec3 blind = mix(vec3(0.40,0.37,0.30),vec3(0.19,0.26,0.26),variant);
	return mix(inside,blind*band,smoothstep(edge-0.006,edge+0.006,uv.y));
}

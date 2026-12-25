// 색만 있던 부재의 재질 넷. 0 칠한 쇠, 1 나무, 2 시멘트, 3 회벽(tools/finish/parts.py).
// 그림의 값을 재질마다 다른 깊이로 풀어 준다. xy 기울기, z 그늘과 얼룩, w 거칠기의 차이.
// 화소보다 고운 요철은 사라지지 않고 거칠기로 넘어간다. 멀리서도 반짝임이 번져 매끈한 플라스틱처럼 보이지 않는다.
vec4 part_look(sampler2DArray sheet,vec2 at,float made_of) {
	const vec4 DEEP = vec4(.045,.17,.21,.15);
	const vec4 WIDE = vec4(.020,.0,.075,.065);
	const vec4 TONE = vec4(.035,.105,.075,.045);
	const vec4 MATT = vec4(.105,.075,.075,.060);
	int k = int(made_of+.5);
	vec4 near = (texture(sheet,vec3(at,made_of))-.5)/.15;
	// 몇 걸음에 걸친 울렁임. 비스듬한 볕에서 넓은 벽이 고르게 밝지 않은 까닭이다.
	vec4 far = (texture(sheet,vec3(at.yx*.17+.37,made_of))-.5)/.15;
	vec2 tilt = near.xy*DEEP[k]+far.yx*WIDE[k];
	float px = max(length(dFdx(at)),length(dFdy(at)))*1024.;
	float lost = DEEP[k]*smoothstep(1.,12.,px);
	return vec4(tilt,near.z*TONE[k]+far.z*TONE[k]*.55,near.w*MATT[k]+far.w*MATT[k]*.6+lost*.35);
}

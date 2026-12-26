// 자갈 그림의 밝고 어두움을 높이로 읽어 볕에 알알이 그늘이 지게 한다. 색은 바꾸지 않는다.
// relief_at 은 마을 좌표(m)에 per_m 을 곱한 그림 자리다. 마을 좌표의 기울기를 돌려준다.
vec3 stone_relief(sampler2D relief_stones,vec2 relief_at,float per_m,float relief_far) {
	const vec3 RELIEF_LUMA = vec3(.3,.56,.14);
	float relief_step = .0025;
	float here = dot(texture(relief_stones,relief_at).rgb,RELIEF_LUMA);
	vec2 rise = vec2(dot(texture(relief_stones,relief_at+vec2(relief_step,0.)).rgb,RELIEF_LUMA),
		dot(texture(relief_stones,relief_at+vec2(0.,relief_step)).rgb,RELIEF_LUMA))-here;
	vec2 lean = clamp(rise/relief_step*per_m*.014,vec2(-.7),vec2(.7))*(1.-smoothstep(25.,50.,relief_far));
	return vec3(-lean.x,0.,-lean.y);
}

// 남쪽 수로에서 비탈 위로 지나가는 바람. 같은 위치에서는 재질에 관계없이 같은 세기를 받는다.
float breeze(vec3 p, float clock) {
	float phase = clock * 1.28 - dot(p.xz, vec2(.172,-.32));
	return .34 + .36 * sin(phase) + .30 * sin(.47 * phase + .085 * p.x + 1.7);
}

vec3 sway(vec3 local, mat4 model, float weight, float clock) {
	vec3 p = (model * vec4(local,1.)).xyz;
	float gust = breeze(p,clock);
	float ripple = sin(4.7 * clock + dot(p,vec3(2.3,2.1,1.2)));
	vec3 shift = vec3(.52,.04,-.85) * gust + vec3(.21,-.17,.09) * ripple * (.45 + abs(gust));
	// 수목은 균일 배율이다. 회전된 인스턴스도 바람의 방향은 마을 좌표에 맞춘다.
	return transpose(mat3(model)) * shift * (weight * inversesqrt(dot(model[0].xyz,model[0].xyz)));
}

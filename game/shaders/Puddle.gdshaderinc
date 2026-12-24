// 물이 고이는 자리. 바닥의 마감(Finish)과 튀는 물(Rainfall)이 같은 웅덩이를 본다.
float finish_hash(vec2 p) {
	vec3 q = fract(p.xyx*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float finish_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(finish_hash(i),finish_hash(i+vec2(1.,0.)),f.x),mix(finish_hash(i+vec2(0.,1.)),finish_hash(i+1.),f.x),f.y);
}

// 클수록 낮아서 물이 먼저 고이고 늦게 마른다.
float finish_basin(vec2 p) {
	return .66*finish_noise(p*.58)+.34*finish_noise(p*1.9+7.);
}
// 웅덩이의 물가. finish_basin 이 이 값을 넘는 곳부터 물이 고인다. 많이 젖었던 길은 비가 그쳐도 한동안 넓게 고여 있다.
float finish_shore(float wet,float pour) {
	return mix(.56,.40,max(pour,.6*smoothstep(.6,1.,wet)))+.30*(1.-smoothstep(0.,1.,wet));
}

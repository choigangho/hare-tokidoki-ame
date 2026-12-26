// 화강암 겉면. 알갱이, 정으로 쫀 자국, 허옇게 벗겨진 자리, 흰 장석, 물때를 돌빛 위에 얹는다.
// 통로 석축(TracedStone)에서 떼어 낸 것으로, 돌벽이면 모양이 달라도 모두 이것을 쓴다.
float dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1.,0.)),f.x),mix(dice(i+vec2(0.,1.)),dice(i+vec2(1.,1.)),f.x),f.y);
}
float heap(vec2 p) {
	return cloud(p)*.5+cloud(p*2.1+7.)*.3+cloud(p*4.3+3.)*.2;
}
// 드문드문 박힌 동그란 알갱이
float dots(vec2 p,float few) {
	vec2 i = floor(p);
	vec2 c = vec2(dice(i+3.),dice(i+17.))*.6+.2;
	return step(few,dice(i+31.))*smoothstep(.34,.12,length(p-i-c));
}
// col 돌빛(선형). at 돌마다 옮겨 놓은 자리(m), wall_at 벽에 편 자리(m, 위가 +), own 돌마다 다른 0~1, inside 모서리 0에서 안쪽 1까지.
// old 닳고 때 탄 정도, pits 정 자국의 깊이. slope 는 겉면이 벽을 따라, 위로 기운 정도다. soot 와 blot 은 이어서 쓰라고 돌려준다.
void stone_skin(inout vec3 col,vec2 at,vec2 wall_at,float own,float inside,float old,float pits,out vec2 slope,out float soot,out float blot,out float speck) {
	blot = heap(at*7.);
	float wide = heap(wall_at*1.3+11.);
	float blur = length(fwidth(wall_at));
	// 화강암 알갱이. 멀어져 한 점보다 작아지면 평균으로 사라진다.
	float fine = 1.-smoothstep(.0015,.005,blur);
	float coarse = 1.-smoothstep(.004,.014,blur);
	speck = mix(.5,cloud(at*270.),fine)*.5+mix(.5,cloud(at*120.),coarse)*.5;
	// 정으로 깬 자국. 한쪽으로 조금 길게 패어 있다.
	float spin = own*6.283;
	mat2 lean = mat2(vec2(cos(spin*.2+.5),sin(spin*.2+.5)),vec2(-sin(spin*.2+.5),cos(spin*.2+.5)));
	vec2 cut = lean*at*vec2(60.,74.);
	float step_in = max(blur*50.,.08);
	float h0 = cloud(cut)+.55*cloud(cut*2.3+4.)+.3*coarse*cloud(cut*5.1);
	float hx = cloud(cut+vec2(step_in,0.))+.55*cloud(cut*2.3+4.+vec2(step_in*2.3,0.))+.3*coarse*cloud(cut*5.1+vec2(step_in*5.1,0.));
	float hy = cloud(cut+vec2(0.,step_in))+.55*cloud(cut*2.3+4.+vec2(0.,step_in*2.3))+.3*coarse*cloud(cut*5.1+vec2(0.,step_in*5.1));
	slope = vec2(hx-h0,hy-h0)/step_in*vec2(60.,74.)*lean*.0056*pits;
	float hollow = smoothstep(.75,1.25,h0);
	col *= .50+1.*speck;
	col *= mix(1.,mix(.74,1.10,hollow),pits);
	col *= mix(vec3(1.),vec3(1.12,1.,.82),smoothstep(.42,.7,blot)*.4);
	col *= .86+.28*blot;
	// 묵은 겉이 떨어져 허옇게 드러난 자리
	float pale = smoothstep(.55,.68,heap(at*11.+5.)+.16*(1.-clamp(inside,0.,1.)))*smoothstep(.42,.60,wide+.35*(own-.5));
	col = mix(col,vec3(dot(col,vec3(.34)))*vec3(1.75,1.75,1.70),pale*.65*old);
	// 반짝이는 흰 장석
	float spark = max(dots(lean*at*vec2(150.,210.),.80),dots(at*85.+5.,.93))*coarse;
	col = mix(col,vec3(.52,.51,.48),spark*.75*old);
	// 그을음과 물때
	soot = smoothstep(.50,.72,heap(vec2(wall_at.x*4.2,wall_at.y*1.1)+2.));
	col *= mix(1.,.66,soot*old);
}

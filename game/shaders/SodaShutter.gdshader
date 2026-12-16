shader_type spatial;
// 역 앞 찻집의 빛바랜 인쇄 그림. 닫힌 셔터 골에는 칠이 덜 닿는다.
float noise_at(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float stroke(vec2 p,vec2 a,vec2 b) {
	vec2 ab=b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.,1.));
}
void fragment(){
	vec2 p=(UV-.5)*vec2(1.68,-1.);
	vec3 milk=vec3(.86,.754,.521);
	vec3 mint=vec3(.112,.446,.354);
	vec3 red=vec3(.62,.066,.032);
	vec3 navy=vec3(.029,.109,.135);
	vec3 c=mix(milk,vec3(.665,.561,.374),.14);
	c=mix(c,mint,1.-smoothstep(-.33,-.321,p.y+.047*sin(6.*p.x)));
	if(abs(p.y+.39+.034*sin(7.*p.x))<.009)c=milk;
	vec2 q=p-vec2(-.399,0.);
	if(length(q)<.344)c=navy;
	if(abs(length(q)-.362)<.006)c=red;
	if(stroke(q,vec2(.028,.029),vec2(.137,.291))<.011)c=red;
	if(stroke(q,vec2(0.,-.226),vec2(0.,-.11))<.012 || stroke(q,vec2(-.081,-.231),vec2(.081,-.231))<.012)c=milk;
	float r=.106+.249*q.y;
	if(q.y>-.16 && q.y<.09 && abs(q.x)<r)c=abs(q.x)>r-.012 || q.y>.073 || q.y<-.143 ? milk : mint;
	if(abs(q.x+.065)<.009 && q.y<.052 && q.y>-.071)c=milk;
	if(length(q-vec2(-.017,.104))<.092)c=milk;
	if(length(q-vec2(-.087,.165))<.04)c=red;
	if(stroke(q,vec2(-.089,.182),vec2(-.118,.236))<.005)c=mint;
	for(int i=0;i<7;i++){
		float j=float(i);
		float b=length(q-vec2(.19*sin(4.1*j),.22*cos(2.69*j)));
		if(abs(b-.014)<.005)c=milk;
	}
	vec2 label=p-vec2(.322,.018);
	if(abs(label.x)<.368 && abs(abs(label.y)-.148)<.006)c=red;
	float grain=noise_at(floor(p*184.));
	float fade=.12+.15*grain+.14*noise_at(floor(p*495.));
	c=mix(c,milk,fade);
	float slot=(p.y+.5)*23.;
	float t=fract(slot);
	float groove=.65+.35*smoothstep(.018,.12,t)-.28*smoothstep(.84,.99,t);
	ALBEDO=c*mix(groove,.94,smoothstep(.13,.55,fwidth(slot)));
	ROUGHNESS=.81;
}

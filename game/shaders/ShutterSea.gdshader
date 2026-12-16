shader_type spatial;
float noise_at(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 p=vec2(UV.x*2.,1.-UV.y);
	vec3 cream=vec3(.76,.702,.56);
	vec3 ink=vec3(.05,.139,.168);
	vec3 c=cream;
	// 낡은 셔터에 남은 해협과 섬, 작은 연락선.
	if(distance(p,vec2(1.37,.65))<.197)c=vec3(.724,.195,.098);
	float ridge=.39+.048*sin(p.x*8.)+.021*sin(p.x*15.)+.009*sin(p.x*37.);
	if(p.y<ridge)c=vec3(.28,.454,.442);
	if(p.y<.48-.27*p.x+.028*sin(p.x*11.) || p.y<.58-.61*(2.-p.x)+.033*cos(p.x*21.))c=vec3(.10,.263,.276);
	if(p.y<.305){
		c=vec3(.172,.379,.442);
		float line=floor(p.y*40.);
		float x=p.x+.15*sin(37.*line);
		if(fract(p.y*40.)<.21 && sin(x*24.+line)>.14)c=cream;
		if(abs(x-1.37)<.15 && fract(p.y*40.)<.46)c=vec3(.834,.561,.266);
	}
	vec2 f=p-vec2(.849,.235);
	if(f.y>0. && f.y<.061 && abs(f.x)<.231+f.y*.54)c=ink;
	if(f.y>.061 && f.y<.139 && abs(f.x)<.172)c=cream;
	if(f.y>.081 && f.y<.119 && abs(f.x)<.151 && fract(f.x*23.)>.27)c=ink;
	if(f.y>.139 && f.y<.193 && abs(f.x+.069)<.032)c=ink;
	if(f.y>.139 && f.y<.235 && abs(f.x-.105)<.006)c=ink;
	if(f.y>.142 && f.y<.151 && abs(f.x)<.189)c=ink;
	float age=.12+.14*noise_at(floor(p*110.))+.12*noise_at(floor(p*430.));
	c=mix(c,cream,age);
	float slat=p.y*23.;
	float fade=smoothstep(.16,.67,fwidth(slat));
	float d=fract(slat);
	float shade=.7+.32*smoothstep(.035,.15,d)-.33*smoothstep(.86,.99,d);
	ALBEDO=c*mix(shade,.965,fade);
	ROUGHNESS=.74;
}

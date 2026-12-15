shader_type spatial;
// 돌담 위 셔터 두 짝. 세로로 번진 물자국과 가로 접힘에 걸린 낡은 도료.
uniform bool soda = false;
float noise_at(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float ellipse(vec2 p,vec2 center,vec2 r) {
	return length((p-center)/r);
}
vec3 citrus(vec2 p,vec3 paint) {
	// 레몬 단면과 유리병
	vec2 q = p-vec2(.398,.37);
	float d=length(q);
	float a=atan(q.y,q.x);
	if(d<.285) paint=vec3(.93,.506,.037);
	if(d<.262) paint=vec3(.91,.806,.456);
	if(d>.028 && d<.231 && abs(sin(a*5.)) * d>.028) paint=vec3(.98,.66,.092);
	if(ellipse(q,vec2(-.101,.034),vec2(.016,.009))<1. || ellipse(q,vec2(.02,.118),vec2(.008,.017))<1.) paint=vec3(.99,.91,.64);
	vec2 b = p-vec2(-.21,.115);
	b=mat2(vec2(1.003,.41),vec2(-.41,1.003))*b;
	float w=.107-.061*smoothstep(.365,.462,b.y)+.009*step(.649,b.y);
	if(b.y>0. && b.y<.702 && abs(b.x)<w) {
		paint=vec3(.022,.16,.186);
		if(abs(b.x)<w-.013 && b.y>.024) paint=vec3(.051,.426,.429);
		if(b.y>.114 && b.y<.331) paint=vec3(.91,.843,.582);
		if(b.y>.16 && b.y<.267) paint=vec3(.73,.15,.081);
		if(abs(b.x+.57*w)<.008) paint=mix(paint,vec3(.86,.99,.91),.64);
		if(b.y>.68) paint=vec3(.88,.51,.108);
	}
	return paint;
}
vec3 cat(vec2 p,vec3 paint) {
	vec3 fur=vec3(.86,.324,.087);
	vec3 stripe=vec3(.45,.116,.048);
	vec3 milk=vec3(.91,.799,.56);
	vec3 ink=vec3(.049,.095,.115);
	vec2 q=p-vec2(0.,.26);
	if(abs(q.x)<.61 && q.y<0. && q.y>-.13) {
		paint=ink;
		if(abs(q.x)<.575 && q.y<-.019 && q.y>-.111)
			paint=mix(milk,vec3(.32,.246,.1),.39*step(.84,fract(q.y*73.)));
		if(q.x>.336 && q.x<.391 && q.y<-.016) paint=stripe;
	}
	if(ellipse(q,vec2(.124,.136),vec2(.415,.176))<1.) {
		paint=fur;
		if(q.y>.20+abs(fract((q.x+.25*q.y)*9.)-.5)*.4) paint=stripe;
		if(q.y<.09) paint=milk;
	}
	if(ellipse(q,vec2(.248,.041),vec2(.279,.058))<1.) paint=mix(fur,stripe,.75*step(.66,fract(q.x*11.+q.y)));
	vec2 h=q-vec2(-.242,.174);
	vec2 e=vec2(abs(h.x),h.y);
	if(e.x<.19 && e.y>.06 && e.y<.235-1.34*abs(e.x-.155)) paint=fur;
	if(length(h*vec2(.77,1.))<.154) {
		paint=fur;
		if(e.y<.041-e.x*.93) paint=milk;
		if(e.x<.06 && e.y>.07 && abs(sin(e.x*75.))<.57) paint=stripe;
		if(abs(e.x-.088)<.047 && abs(e.y+.003-.31*abs(e.x-.088))<.006) paint=ink;
		if(e.x<.018 && abs(e.y+.021)<.009) paint=stripe;
	}
	if(e.x>.116 && e.x<.24 && (abs(e.y+.014+.096*e.x)<.003 || abs(e.y+.019+.217*e.x)<.003)) paint=ink;
	if(ellipse(q,vec2(-.362,.029),vec2(.103,.05))<1. || ellipse(q,vec2(-.139,.023),vec2(.083,.04))<1.) paint=milk;
	return paint;
}
void fragment() {
	vec2 p=vec2((UV.x-.5)*1.46,1.-UV.y);
	float grain=noise_at(floor(p*780.));
	float streak=noise_at(floor(p*vec2(310.,3.)));
	vec3 base=vec3(.45,.482,.426);
	vec3 paint=soda?vec3(.065,.333,.404):vec3(.61,.552,.374);
	if(soda) {
		for(int i=0;i<16;i++){
			vec2 at=vec2(noise_at(vec2(float(i),8.))-.5,noise_at(vec2(float(i),3.))*.57+.16);
			if(abs(length(at-p)-.008-.002*float(i))<.003) paint=vec3(.55,.782,.722);
		}
		paint=citrus(p,paint);
	} else {
		paint=cat(p,paint);
	}
	float rib=fract(p.y*25.);
	float gap=1.-smoothstep(.014,.087,rib);
	float fade=smoothstep(.04,.79,fwidth(p.y)*25.);
	float weather=.14*grain+.095*streak+.16*(1.-smoothstep(.01,.11,p.y));
	paint=mix(paint,base,weather+.31*gap);
	paint*=.935+.10*smoothstep(.55,1.,rib)-mix(.42*gap,.027,fade);
	ALBEDO=paint;
	ROUGHNESS=.82;
}

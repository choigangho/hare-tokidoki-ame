shader_type spatial;
uniform bool sunny;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

// 손으로 그린 우산의 살과 곡선 손잡이.
vec3 umbrella(vec2 p,vec3 base) {
	p = mat2(vec2(.955,.296),vec2(-.296,.955))*p;
	vec2 q = p-vec2(0.,.04);
	float cap = length(q*vec2(1.,1.32));
	float fold = abs(fract(q.x/.38)-.5);
	vec3 ink = vec3(.046,.087,.105);
	if(abs(p.x)<.023 && p.y<.741 && p.y>-.544) base=ink;
	if(p.y<-.531 && abs(length(p-vec2(.125,-.532))-.125)<.026) base=ink;
	if(cap<.951 && q.y>-.014+.067*cos(fold*3.14)) {
		float u = q.x/max(.01,sqrt(1.-min(.999,pow(abs(q.y*1.32/.95),2.))));
		base=mix(vec3(.607,.098,.049),vec3(.794,.225,.11),.5+.5*cos(u*16.53));
		if(abs(fract(u/.38)-.5)<.023 || cap>.939) base=ink;
	}
	return base;
}

// 제비의 두 날개와 갈라진 꼬리를 곡선 네 개로 그린다.
float bird(vec2 p) {
	float x = abs(p.x);
	float wing = smoothstep(.12,.91,x);
	float hi = .21+.28*wing+.12*sin(x*3.72);
	float lo = -.054+.442*pow(x,1.5);
	float body = length((p-vec2(0.,.041))*vec2(2.72,1.));
	float tail = abs(x+.34*p.y);
	if(body<.265 || (x<.98 && p.y<hi && p.y>lo) || (p.y<-.063 && p.y>-.64 && tail<.093+.137*p.y)) return 1.;
	return 0.;
}
void fragment(){
	vec2 p = (UV-vec2(.5))*vec2(2.814,-2.224);
	float px = max(.001,length(fwidth(p)));
	float mottling = texture(grain,p*.91).r;
	float spots = texture(grain,p*4.4).g;
	vec3 base = vec3(.535,.527,.425);
	vec3 paint = base;
	if(sunny){
		float sun = length(p-vec2(-.25,.06));
		if(sun<.594) paint=vec3(.818,.389,.091);
		vec2 w = mat2(vec2(.931,-.365),vec2(.365,.931))*(p-vec2(.07,.028));
		if(bird(w)>.5) paint=vec3(.034,.103,.141);
		if(bird((p-vec2(.799,.583))*3.25)>.5) paint=vec3(.075,.137,.155);
	} else {
		vec2 rain = vec2(p.x-.256*p.y,p.y);
		rain.y+=floor(rain.x/.256)*.143;
		vec2 drip = mod(rain,vec2(.256,.429))-vec2(.128,.2145);
		if(abs(drip.x)<.012 && abs(drip.y)<.076 && p.y>-.61 && (p.y>.19 || abs(p.x)>.89)) paint=vec3(.115,.281,.316);
		paint=umbrella(p,paint);
	}
	float worn = smoothstep(.18,.44,mottling+.23*(spots-.24));
	vec3 color = mix(paint,base,.16+.47*worn);
	float fold = fract((p.y+1.046)/.09);
	float ridge = .74+.24*smoothstep(.01,.21,fold)+.12*(1.-smoothstep(.23,.42,fold));
	float valley = smoothstep(.014,.071,min(fold,1.-fold));
	float detail = mix(.88,ridge*(.57+.43*valley),1.-smoothstep(.018,.08,px));
	float stain = smoothstep(.0,.22,UV.y)*(.71+.29*smoothstep(.0,.14,1.-UV.y));
	ALBEDO = color*detail*(.56+.44*stain)*(.65+.63*mottling+.24*spots);
	ROUGHNESS = .79;
}

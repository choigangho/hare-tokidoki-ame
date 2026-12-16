shader_type spatial;

// 펼친 책장과 그 위로 날아오르는 갈매기. 셔터의 굴곡은 접힌 곳에서만 짙다.
float hash_at(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	vec2 p = (vec2(UV.x,1.-UV.y)-.5)*vec2(3.976,2.236);
	float aa = max(.001,length(fwidth(p))*.55);
	vec3 blue = vec3(.036,.108,.15);
	vec3 paper = vec3(.93,.815,.595);
	vec3 red = vec3(.69,.137,.062);
	vec3 paint = mix(vec3(.23,.474,.478),paper,smoothstep(-1.1,.82,p.y));
	paint = mix(paint,red,1.-smoothstep(.236-aa,.236+aa,length(p-vec2(-1.07,.23))));
	// 가까운 거리에서 책등을 따라 보이는 주홍색 제본실과 겹친 종이
	float x = abs(p.x);
	float y = p.y+.63-.12*sin(3.45*x);
	if (x<.968 && y>-.068 && y<.034) paint = blue;
	if (x<.89 && y>.028 && y<.42) {
		paint = mix(paper,blue,.22*(1.-smoothstep(.0,.23,x)));
		if(y<.137 && fract(y*29.)<.30) paint *= .62;
	}
	if(x<.013 && y>-.04 && y<.38) paint = red;
	if(abs(p.x-.55)<.042 && y>-.24 && y<.14) paint = red;
	for(int i=0;i<4;i++){
		float k=float(i);
		vec2 g = p-vec2(-.28+.46*k,.048+.125*k+.06*sin(4.*k));
		g.y -= g.x*(.24-.14*k);
		float wing = abs(g.x)/(.37-.047*k);
		float dist = abs(g.y-.145*wing*(2.-wing))-.042*(1.-wing);
		paint = mix(paint,blue,(1.-smoothstep(-aa,aa,dist))*(1.-smoothstep(.97,1.,wing)));
	}
	float row = UV.y*27.;
	float rib = fract(row);
	float visible = 1.-smoothstep(.15,.8,fwidth(row));
	float joint = 1.-smoothstep(.012,.078,rib);
	float scratch = hash_at(floor(p*vec2(405.,520.)));
	float rain = hash_at(floor(p*vec2(170.,2.)));
	float wear = .08+.16*rain+.13*scratch+.25*joint*visible+.17*smoothstep(.7,1.1,-p.y);
	ALBEDO = mix(paint,vec3(.422,.411,.357),wear)*(1.-visible*(.57*joint+.09*rib));
	NORMAL = normalize(vec3(0.,visible*(.4*joint-.26*smoothstep(.89,1.,rib)),1.));
	ROUGHNESS = .78;
}

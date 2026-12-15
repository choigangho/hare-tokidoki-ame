shader_type sky;

// 수평선에 낮게 뭉치는 구름과 그 위로 엷게 흩어지는 구름
float seed(vec2 a) {
	vec3 p = fract(a.xyx*vec3(.1031,.1030,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float clouds(vec2 p) {
	vec2 a = floor(p);
	vec2 u = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(seed(a),seed(a+vec2(1,0)),u.x),
		mix(seed(a+vec2(0,1)),seed(a+vec2(1,1)),u.x),u.y);
}
float bank(vec2 p) {
	float total = 0.;
	float weight = .51;
	for(int i=0;i<6;i++){
		total += clouds(p)*weight;
		p = mat2(vec2(1.68,1.24),vec2(-1.24,1.68))*p+vec2(5.4,13.1);
		weight *= .5;
	}
	return total;
}
// 구름 윗면은 햇빛을 받고 아랫면은 바다 쪽 푸른빛을 받는다.
// 같은 구름을 햇빛 쪽으로 한 번 더 읽어 가장자리와 속그늘을 나눈다.
void sky() {
	float h = max(EYEDIR.y,0.);
	float glow = max(0.,dot(EYEDIR,LIGHT0_DIRECTION));
	vec3 air = mix(vec3(.66,.797,.869),vec3(.056,.284,.584),1.-exp(-h*4.3));
	vec2 plane = EYEDIR.xz/(h+.19);
	vec2 uv = plane*1.51+vec2(2.6,8.9);
	float veil = bank(plane*vec2(.62,1.69)+17.);
	air += vec3(.145,.13,.112)*smoothstep(.42,.73,veil)*smoothstep(.09,.45,h);
	vec2 offset = LIGHT0_DIRECTION.xz-plane*LIGHT0_DIRECTION.y;
	vec2 shift = offset*inversesqrt(dot(offset,offset)+.04);
	float density = bank(uv);
	float lit_side = bank(uv+.123*shift);
	float shape = density+.095*veil-.155*h;
	float edge = smoothstep(.499,.552,shape);
	float relief = smoothstep(-.088,.145,density-lit_side);
	float billow = smoothstep(.54,.75,shape);
	float silver = (1.-smoothstep(.532,.61,shape))*relief;
	vec3 shadow = vec3(.414,.55,.688);
	vec3 cream = vec3(.973,.946,.874);
	vec3 cloud = mix(shadow,cream,.17+.51*relief+.31*billow);
	cloud += vec3(.17,.156,.128)*silver;
	float distance_fade = smoothstep(.012,.19,h);
	air = mix(air,cloud,edge*distance_fade);
	air += vec3(1.,.84,.62)*(.102*pow(glow,9.)+1.3*pow(glow,620.));
	COLOR = air;
}

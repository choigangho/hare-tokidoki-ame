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
void sky() {
	float h = max(EYEDIR.y,0.);
	float glow = max(0.,dot(EYEDIR,normalize(vec3(.19,.85,.49))));
	vec3 air = mix(vec3(.68,.814,.88),vec3(.088,.338,.637),1.-exp(-h*3.8));
	vec2 plane = EYEDIR.xz/(h+.16);
	float density = bank(plane*1.47+vec2(2.6,8.9));
	float veil = bank(plane*vec2(.62,1.69)+17.);
	float shape = density+.12*veil-.19*h;
	float opacity = smoothstep(.48,.655,shape)*smoothstep(.002,.081,h);
	vec3 cloud = mix(vec3(.55,.666,.754),vec3(1.,.98,.90),smoothstep(.47,.68,shape+.065*veil));
	air = mix(air,cloud,opacity*.89);
	air += vec3(1.,.84,.62)*(.17*pow(glow,9.)+1.3*pow(glow,620.));
	COLOR = air;
}

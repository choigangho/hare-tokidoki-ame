shader_type spatial;

// 한 칸 9 cm. 섬과 배는 줄눈을 가로질러 그린다.
float grain(vec2 id) {
	return fract(sin(dot(id,vec2(27.61,73.19)))*721.63);
}

float box(vec2 p, vec2 half_size, float aa) {
	vec2 d = abs(p)-half_size;
	return 1.0-smoothstep(-aa,aa,max(d.x,d.y));
}

void fragment() {
	vec2 grid = vec2(UV.x,1.0-UV.y)*vec2(35.,11.);
	float noise = grain(floor(grid))-.5;
	vec2 p = grid/11. + noise*.003;
	float aa = max(.001,fwidth(p.x)*.55);
	float x = p.x;
	float y = p.y;
	vec3 ivory = vec3(.99,.85,.58);
	vec3 ink = vec3(.024,.095,.13);
	vec3 color = mix(vec3(.99,.65,.36),vec3(.24,.57,.68),smoothstep(.36,1.1,y));
	color = mix(color,ivory,1.-smoothstep(.114-aa,.114+aa,length(p-vec2(2.14,.738))));
	float ridge = .55+.079*cos(6.*x)+.034*sin(15.*x)+.01*sin(44.*x);
	color = mix(color,vec3(.265,.442,.518),smoothstep(-aa,aa,ridge-y));
	float island = .36+max(.38-.57*abs(x-.34),.31-.51*abs(x-2.92))+.019*sin(26.*x)+.008*cos(61.*x);
	color = mix(color,vec3(.042,.218,.219),smoothstep(-aa,aa,island-y));
	// 수면에 가로로 부서지는 빛과 배가 남긴 물결
	float row = floor(y*73.);
	float glitter = grain(vec2(row,3.));
	float wave = grain(vec2(floor(x*6.+glitter),row));
	vec3 sea = mix(ink,vec3(.074,.389,.455),y*2.6);
	sea += wave*wave*.085;
	float shine = abs(x-2.14+.18*(glitter-.5));
	sea = mix(sea,ivory,smoothstep(.2,.7,wave)*(1.-smoothstep(.03,.21,shine)));
	color = mix(color,sea,smoothstep(-aa,aa,.41-y));
	vec2 b = p-vec2(1.36,.245);
	float wake = abs(b.y+.024+.013*sin(37.*x))+.04*b.x;
	color = mix(color,ivory,.72*step(0.,b.x)*(1.-smoothstep(.022,.039,wake)));
	color = mix(color,ink,box(b-vec2(.083,.167),vec2(.034,.062),aa));
	color = mix(color,ivory,max(box(b-vec2(0.,.087),vec2(.224,.046),aa),
		box(b-vec2(-.105,.151),vec2(.086,.031),aa)));
	float glass = box(b-vec2(0.,.093),vec2(.207,.016),aa)*step(.28,fract(b.x*24.));
	color = mix(color,ink,max(glass,box(b-vec2(-.113,.154),vec2(.062,.013),aa)));
	color = mix(color,vec3(.69,.124,.051),box(vec2(b.x,b.y-.028),vec2(.237+b.y*.65,.03),aa));
	for(int i=0;i<3;i++){
		vec2 g = p-vec2(.92+.17*float(i),.787+.05*sin(float(i)*4.));
		float wing = abs(g.y-.021*sin(abs(g.x)*36.))+.09*abs(g.x);
		color = mix(color,ink,1.-smoothstep(.005,.006+aa,wing));
	}
	vec2 edge = .5-abs(fract(grid)-.5);
	float joint = min(edge.x,edge.y);
	// 비스듬히 지나칠 때 한 픽셀보다 가는 줄눈은 면적에 맞춰 흐린다.
	vec2 footprint = max(fwidth(grid),vec2(.001));
	vec2 grout = clamp((.015-edge)/footprint+.5,0.,1.) - clamp((-.015-edge)/footprint+.5,0.,1.);
	grout = mix(grout,vec2(.03),smoothstep(vec2(.35),vec2(1.),footprint));
	float tile = (1.-grout.x)*(1.-grout.y);
	ALBEDO = mix(vec3(.19,.18,.143),color*(1.+.135*noise),tile);
	ROUGHNESS = mix(.93,.41+.13*noise,tile);
	NORMAL = normalize(vec3((fract(grid)-.5)*(1.-smoothstep(.0,.085,joint))*.38,1.));
}

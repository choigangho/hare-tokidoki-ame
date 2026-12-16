shader_type spatial;
// 빛바랜 양장점 셔터에 펼친 재단 가위와 천의 시침선.
float speck(vec2 p) {
	vec3 s = fract(p.xyx*vec3(.123,.131,.137));
	s += dot(s,s.yzx+23.14);
	return fract((s.x+s.z)*s.y);
}
float line(vec2 p,vec2 a,vec2 b,float from,float to){
	float f=clamp(dot(p-a,b-a)/dot(b-a,b-a),0.,1.);
	return distance(p,mix(a,b,f))-mix(from,to,f);
}
void fragment() {
	vec2 p = vec2(UV.x-.5,.5-UV.y)*vec2(2.685,2.204);
	float aa = max(.001,length(fwidth(p))*.6);
	vec3 cream = vec3(.86,.73,.54);
	vec3 ink = vec3(.022,.078,.09);
	vec3 vermilion = vec3(.56,.11,.054);
	vec3 brass = vec3(.94,.618,.213);
	vec3 base = mix(vec3(.074,.199,.212),ink,.4+.26*sin(p.y*3.));
	float edge = p.y+.446-.14*sin(4.*p.x);
	base = mix(base,cream,smoothstep(-aa,aa,edge));
	float seam = abs(edge-.103)-.007;
	base = mix(base,vermilion,step(.35,fract((p.x+.03*sin(8.*p.x))*17.))*(1.-smoothstep(-aa,aa,seam)));
	vec2 t = p-vec2(-.09,.067);
	vec2 q = vec2(.937*t.x+.349*t.y,-.349*t.x+.937*t.y);
	vec3 steel = ink;
	float d = 10.;
	for(int i=0;i<2;i++){
		float side = i==0 ? 1. : -1.;
		float radius = i==0 ? .146 : .119;
		vec2 ring = (q-vec2(-.564,.218*side))*vec2(i==0 ? .76 : 1.,1.);
		d = min(d,abs(length(ring)-radius)-.036);
		d = min(d,line(q,vec2(-.428,.158*side),vec2(0.),.029,.043));
		d = min(d,line(q,vec2(-.025,0.),vec2(.93,-.181*side),.061,.004));
	}
	base = mix(base,steel,1.-smoothstep(-aa,aa,d));
	base = mix(base,brass,1.-smoothstep(.04-aa,.04+aa,length(q)));
	float rib = fract(UV.y*25.);
	float visible = 1.-smoothstep(.23,.85,fwidth(UV.y)*25.);
	float joint = 1.-smoothstep(.018,.087,rib);
	float wear = .14+.18*speck(floor(p*vec2(177.,3.)))+.11*speck(floor(p*402.))+.14*joint*visible;
	ALBEDO = mix(base,vec3(.39,.396,.362),wear)*(1.-visible*(.51*joint+.086*rib));
	NORMAL = normalize(vec3(0.,visible*(.46*joint-.22*smoothstep(.87,1.,rib)),1.));
	ROUGHNESS = .83;
}

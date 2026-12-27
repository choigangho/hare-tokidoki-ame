shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// 차창 유리. 비 그친 뒤라 옆창과 뒤창에 물방울이 남았다.
varying vec3 at;
varying vec3 face;
varying float shine;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
uniform float crack = 0.;
// 부딪힌 자리에서 뻗은 금. 0~1
float cracks(vec2 p) {
	vec2 d = p-vec2(-.34,1.06);
	d.y *= 1.9;
	float r = length(d);
	float a = atan(d.y,d.x)*19./6.2832;
	float k = floor(a);
	float turn = fract(sin(k*91.7)*437.5);
	float ray = abs(fract(a)-.5-.32*(turn-.5)-.03*sin(r*55.+k*3.))*r*.33;
	float out_ = .10+.26*fract(turn*7.3);
	float w = max(fwidth(p.x)*.45,.0007);
	float c = (1.-smoothstep(w*.4,w*1.4,ray))*step(r,out_);
	float ring = abs(r-.045-.018*turn)*step(.3,fract(turn*3.7));
	c = max(c,(1.-smoothstep(w*.5,w*1.6,ring))*step(r,.09));
	return max(c,(1.-smoothstep(.004,.016,r))*.6);
}
void vertex() { at = VERTEX; face = NORMAL; }
void fragment() {
	if (at.y<.96 || at.y>1.375) discard;
	float side = smoothstep(.50,.60,abs(normalize(face).x));
	vec2 p = side>.5 ? at.zy : vec2(at.x,at.y*1.6);
	float drop = 0.;
	vec2 push = vec2(0.);
	for (int k=0;k<2;k++) {
		float size = k==0 ? .017 : .008;
		vec2 q = p/size+float(k)*7.3;
		vec2 cell = floor(q);
		vec2 d = fract(q)-.5-.5*(vec2(hash(cell),hash(cell+4.))-.5);
		float big = .10+.17*hash(cell+9.);
		float here = step(hash(cell+2.),side>.5 || at.z>0. ? .42 : .06);
		float in_ = here*(1.-smoothstep(big*.75,big,length(d)));
		drop = max(drop,in_);
		push += d*in_/big;
	}
	ALBEDO = mix(vec3(.02),vec3(.10),drop);
	ALPHA = mix(.05,.38,drop);
	ROUGHNESS = .3;
	float split = crack>0. && side<.5 && at.z<0. ? crack*cracks(at.xy) : 0.;
	ALBEDO = mix(ALBEDO,vec3(.55,.60,.62),split);
	ALPHA = max(ALPHA,split*.5);
	shine = split*.3+drop*(.35+.65*smoothstep(-.2,.9,push.y));
}
// 등을 그대로 비추면 하얗게 터지므로 방울에만 옅게 받는다.
void light() {
	DIFFUSE_LIGHT += min(LIGHT_COLOR*ATTENUATION,vec3(3.))*shine*.5;
}

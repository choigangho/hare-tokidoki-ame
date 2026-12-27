shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// 차창 유리. 비 그친 뒤라 옆창과 뒤창에 물방울이 남았다.
varying vec3 at;
varying vec3 face;
varying float shine;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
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
	shine = drop*(.35+.65*smoothstep(-.2,.9,push.y));
}
// 등을 그대로 비추면 하얗게 터지므로 방울에만 옅게 받는다.
void light() {
	DIFFUSE_LIGHT += min(LIGHT_COLOR*ATTENUATION,vec3(3.))*shine*.5;
}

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
// 앞유리의 피. blood 0~1, 와이퍼가 문질러 놓은 정도 smear 0~1, 지금 와이퍼의 각도 sweep(라디안)
uniform float blood = 0.;
uniform float smear = 0.;
uniform float sweep = 0.;
uniform float run = 0.;
float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
// x 진하기, y 두께
vec2 gore(vec2 at_) {
	// 유리를 눕힌 그대로 편 자리. 부딪힌 데가 원점
	vec2 g = vec2(at_.x,(at_.y-.93)*1.9);
	g = floor(g/.0055)*.0055;
	vec2 d = g-vec2(-.27,.36);
	float a = atan(d.y,d.x);
	float r = length(d);
	float ray = soft(vec2(a*4.2+3.,2.))*.7+soft(vec2(a*11.,5.))*.5;
	float wet = step(r,.06+.30*ray*ray);
	for (int k=0;k<2;k++) {
		float size = k==0 ? .075 : .036;
		vec2 c = floor(g/size);
		vec2 q = g-(c+.5)*size-(vec2(hash(c+3.),hash(c+8.))-.5)*size*.6;
		float far = exp(-length((c+.5)*size-vec2(-.27,.36))*2.6);
		wet = max(wet,step(length(q),size*.42*hash(c+1.)*far*step(hash(c+5.),far*1.3)));
	}
	// 흘러내리는 줄기
	float lane = floor(g.x/.022);
	float from = .34*hash(vec2(lane,4.))+.10;
	float drip = step(.60,hash(vec2(lane,9.)))*step(abs(g.x-(lane+.5)*.022),.0045)*step(abs((lane+.5)*.022+.30),.20);
	wet = max(wet,drip*step(from-run*.5*hash(vec2(lane,2.)),g.y)*step(g.y,from+.05));
	float film = 0.;
	for (int k=0;k<2;k++) {
		vec2 h = g-vec2(k==0 ? -.50 : .10,.02);
		float rr = length(h);
		float b = atan(h.y,h.x);
		if (rr>.10 && rr<.56 && b>.06 && b<1.86) {
			float done = smear>0. ? 1. : step(b,sweep);
			// 날이 지나간 결을 따라 얇게 펴진 피
			float line = soft(vec2(rr*150.,b*1.4+float(k)*9.))*.75+soft(vec2(rr*46.,b*.6))*.6;
			float thin = smoothstep(.38,.95,line)*(1.2-.3*float(k))*exp(-max(0.,abs(at_.x+.20)-.30)*2.4);
			float rim = smoothstep(.045,.0,abs(b-(smear>0. ? 1.82 : sweep-.02)))*.9+smoothstep(.012,.0,abs(rr-.55))*.8;
			film = mix(film,max(thin*.85,rim*step(.35,soft(vec2(rr*60.,3.)))),done);
			wet *= 1.-done;
		}
	}
	return vec2(max(wet,film),wet);
}
void vertex() { at = VERTEX; face = NORMAL; }
void fragment() {
	if (at.y<.96 || at.y>1.375 || at.z>1.50) discard;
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
	if (blood>0. && side<.5 && at.z<0.) {
		vec2 g = gore(at.xy)*blood;
		ALBEDO = mix(ALBEDO,mix(vec3(.10,.006,.005),vec3(.035,.002,.002),g.y),step(.02,g.x));
		ALPHA = max(ALPHA,min(g.x*1.05,.96));
		split = max(split,g.x*.45);
		// 뒤의 불빛이 피를 비쳐 든다.
		EMISSION = vec3(.012,.0005,.0005)*g.x;
	}
	shine = split*.3+drop*(.35+.65*smoothstep(-.2,.9,push.y));
}
// 등을 그대로 비추면 하얗게 터지므로 방울에만 옅게 받는다.
void light() {
	DIFFUSE_LIGHT += min(LIGHT_COLOR*ATTENUATION,vec3(3.))*shine*.5;
}

shader_type spatial;
render_mode cull_disabled;
// 직접 만든 꽃(Flowers.gd). 면은 성기게 두고 잎과 꽃잎의 둘레, 잎맥, 꽃 속 무늬를 여기서 그린다.
// UV2.x: 0 줄기와 화분, 1 톱니 잎, 2 세 갈래 잎, 3 수국 꽃잎, 4 나팔 모양 꽃, 5 홑·겹 꽃잎(UV2.y 는 끝 모양 난수). UV2.y: 잎마다 다른 난수, 나팔꽃은 0, 능소화는 1.
#include "res://shaders/Breeze.gdshaderinc"
uniform float sway_reach = .02;
const float LEAF_PEAK = 1.7;
// 옅은 꽃잎이 한낮 볕에 하얗게 날아가 결이 사라지지 않도록 더 낮게 막는다.
const float PETAL_PEAK = .80;
varying float kind;
varying flat float tint;

void vertex() {
	kind = UV2.x;
	tint = INSTANCE_CUSTOM.x;
	// 줄기에 붙은 자리는 덜, 끝은 더 흔들린다. 화분과 받침(UV2.y<0)은 가만히 있다.
	VERTEX += sway(VERTEX,MODEL_MATRIX,step(0.,UV2.y)*smoothstep(.05,.9,length(VERTEX))*sway_reach);
}

float fl_line(float x,float w) {
	return 1.-smoothstep(w*.4,w,abs(x));
}

vec3 fl_bump(vec3 n,vec3 at,float height) {
	vec3 across = dFdx(at);
	vec3 along = dFdy(at);
	vec3 a = cross(along,n);
	vec3 b = cross(n,across);
	float area = dot(across,a);
	vec3 pull = sign(area)*(dFdx(height)*a+dFdy(height)*b);
	float most = abs(area)*1.2;
	return normalize(abs(area)*n-clamp(pull,vec3(-most),vec3(most)));
}

void fragment() {
	vec3 body = COLOR.rgb;
	float x = UV.x*2.-1.;
	float y = UV.y;
	float height = 0.;
	ROUGHNESS = .85;
	SPECULAR = .25;
	if (kind>.5 && kind<1.5) {
		// 끝이 뾰족한 달걀꼴. 둘레에 톱니가 있고 곁맥이 끝 쪽으로 휜다.
		float side = abs(x);
		float wide = pow(clamp(sin(3.14159*pow(y,.72)),0.,1.),.78)*(1.-.18*y);
		float teeth = abs(fract(y*17.)-.5)*.085*smoothstep(.06,.2,y);
		if (side>wide-teeth || y>.995) discard;
		float reach = (y-side*.38)*7.5+UV2.y*.4;
		float rib = fl_line(side,.045*(1.15-y));
		float veins = fl_line(fract(reach)-.5,.085)*smoothstep(.98,.55,side/max(wide,.01));
		float net = fl_line(fract(side*9.+floor(reach)*.37)-.5,.10)*.25;
		float puff = sin(fract(reach)*3.14159);
		body *= .86+.16*puff+.08*y;
		body = mix(body,body*1.22+vec3(.010,.016,.004),max(rib,veins*.6));
		body *= 1.-.12*net;
		// 볕에 마른 가장자리는 몇 장에만
		body = mix(body,vec3(.16,.085,.03),smoothstep(wide*.80,wide,side)*step(.86,fract(UV2.y*7.31))*.8);
		height = puff*.0016-rib*.0020;
		ROUGHNESS = .55;
		SPECULAR = .35;
	} else if (kind>1.5 && kind<2.5) {
		// 나팔꽃 잎. 가운데 큰 갈래와 양옆 작은 갈래.
		vec2 p = vec2(x,y);
		float mid = pow(clamp(sin(3.14159*pow(clamp(y,0.,1.),.95)),0.,1.),1.1)*.36;
		vec2 s = vec2(abs(x),y)-vec2(.12,.20);
		vec2 way = normalize(vec2(.86,.42));
		float far = dot(s,way);
		float off = abs(dot(s,vec2(-way.y,way.x)));
		float lobe = .23*sin(3.14159*clamp(far/.86+.18,0.,1.));
		bool inside = abs(x)<mid || (off<lobe && far>-.1) || length((p-vec2(0.,.24))*vec2(1.,1.15))<.27;
		if (!inside || (y<.10 && abs(x)<(.10-y)*.9)) discard;
		float rib = max(fl_line(x,.026)*step(.08,y),fl_line(dot(s,vec2(-way.y,way.x)),.024)*step(0.,far));
		float veins = fl_line(fract((y-abs(x)*.55)*8.)-.5,.08)*.5;
		body *= .86+.20*y;
		body = mix(body,body*1.45+vec3(.02,.03,.008),max(rib,veins*.5));
		height = -rib*.0016;
		ROUGHNESS = .72;
	} else if (kind>2.5 && kind<3.5) {
		// 수국의 둥근 꽃잎. 안쪽은 옅고 잔맥이 부챗살로 퍼진다.
		float wide = sqrt(clamp(1.-pow(abs(y*1.75-.98),2.4),0.,1.))*(.45+.62*smoothstep(0.,.45,y));
		float notch = .045*sin(x*17.+UV2.y*30.)*smoothstep(.6,1.,y);
		if (abs(x)>wide || y>.99+notch) discard;
		float ray = fl_line(fract((x/max(wide,.2))*3.5+.5)-.5,.10)*smoothstep(.05,.3,y)*smoothstep(1.,.75,y);
		body = mix(body*.72+vec3(.10,.12,.06),body,smoothstep(.0,.38,y));
		body *= vec3(1.+.20*tint,1.-.05*tint,1.-.09*tint);
		body *= 1.-.13*ray;
		body *= .93+.12*smoothstep(.55,1.,y);
		height = -ray*.0004;
		ROUGHNESS = .78;
		SPECULAR = .18;
	} else if (kind>4.5) {
		// 달걀꼴 꽃잎. 밑은 짙고 끝은 옅다.
		float wide = pow(clamp(sin(3.14159*pow(clamp(y,0.,1.),.80)),0.,1.),.62);
		float notch = .05*sin(x*9.+UV2.y*30.)*smoothstep(.7,1.,y);
		if (abs(x)>wide || y>.985+notch) discard;
		float ray = fl_line(fract(x*2.5+.5)-.5,.12)*smoothstep(.1,.4,y);
		body *= mix(.66,1.10,smoothstep(.0,.8,y))*(1.-.10*ray);
		ROUGHNESS = .8;
		SPECULAR = .15;
	} else if (kind>3.5) {
		// 나팔 모양 꽃. UV.x 는 다섯 갈래로 나눈 둘레, UV.y 는 목에서 끝까지다.
		float arm = abs(fract(UV.x)-.5)*2.;
		float star = smoothstep(.72,.97,arm);
		float fold = fl_line(fract(UV.x*6.)-.5,.12)*smoothstep(.3,.8,y);
		if (UV2.y<.5) {
			body = mix(body,body*.5+vec3(.40,.36,.46),star*.62*smoothstep(.35,.7,y));
			body = mix(vec3(.88,.84,.80),body,smoothstep(.30,.66,y));
			body = mix(body,vec3(.92,.88,.90),smoothstep(.985,1.,y)*.5);
		} else {
			vec3 deep = vec3(.86,.44,.08);
			body = mix(deep,body,smoothstep(.38,.78,y));
			body = mix(body,vec3(.52,.045,.015),fold*.6*smoothstep(.95,.55,y)+star*.28*smoothstep(1.,.6,y));
		}
		body *= 1.-.10*fold;
		height = -star*.0008-fold*.0003;
		ROUGHNESS = .7;
		SPECULAR = .2;
	}
	vec3 face = NORMAL;
	if (kind>.5) face = fl_bump(face,VERTEX,height);
	NORMAL = face;
	if (!FRONT_FACING && kind>.5) {
		body = mix(body,vec3(dot(body,vec3(.333))),.22)*(kind>2.5 ? .92 : 1.18);
	}
	ALBEDO = body;
}

void light() {
	float thin = kind>2.5 ? .55 : (kind>.5 ? .38 : 0.);
	float facing = dot(NORMAL,LIGHT);
	float amount = clamp(facing,0.,1.)+thin*clamp(-facing,0.,1.);
	vec3 lit = DIFFUSE_LIGHT+LIGHT_COLOR*ATTENUATION*amount/PI;
	vec3 seen = lit*ALBEDO;
	DIFFUSE_LIGHT = lit*min(1.,(kind>2.5 ? PETAL_PEAK : LEAF_PEAK)/max(max(seen.r,max(seen.g,seen.b)),1e-3));
}

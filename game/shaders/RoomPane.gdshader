shader_type spatial;
// 실내의 유리. 0 창유리, 1 젖빛 유리, 2 장식장·유리그릇
render_mode unshaded,fog_disabled,shadows_disabled,cull_back,depth_draw_never;
#include "Room.gdshaderinc"
uniform int kind = 0;
uniform float wet = 0.;
varying vec3 spot;
varying vec3 facing;

void vertex() {
	spot = VERTEX;
	facing = NORMAL;
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5);
}

// 맺힌 빗방울과 흘러내린 줄. x 밝은 테, y 어두운 위쪽
vec2 drops(vec2 uv) {
	vec2 sum = vec2(0.);
	float px = max(fwidth(uv.x),fwidth(uv.y));
	for(int k=0;k<2;k++) {
		float size = k==0 ? .085 : .036;
		vec2 p = uv/size+float(k)*3.7;
		vec2 id = floor(p);
		vec2 h = hash2(id+float(k)*17.);
		vec2 g = hash2(id+31.);
		if(h.x>(k==0 ? .34 : .42)) continue;
		float r = mix(.07,.17,g.x*g.x);
		vec2 q = (fract(p)-.25-.5*g)/r;
		q.y *= .84;
		float w = px/size/r;
		// 두 화소보다 작아지면 옅게 사라진다.
		float inside = (1.-smoothstep(1.-w,1.+w,length(q)))*clamp(1.6-w*1.6,0.,1.);
		sum += inside*vec2(smoothstep(.0,.9,q.y),smoothstep(.3,-.9,q.y)*.8);
	}
	// 줄기
	float col = floor(uv.x/.085);
	vec2 h = hash2(vec2(col,5.));
	float x = (fract(uv.x/.085)-.2-.6*h.x-.07*sin(uv.y*23.+h.y*6.))*.085;
	float y = fract(uv.y*.55+TIME*(.012+.02*h.y)+h.y);
	float run = step(h.x,.55)*(1.-smoothstep(.0016,.0034,abs(x)))*smoothstep(.35,.95,y)*step(y,.97);
	sum += vec2(run*.30,run*.25)*clamp(1.5-px*220.,0.,1.);
	return clamp(sum,0.,1.);
}

float hash1(vec2 p) {
	return hash2(p).x;
}

float drift(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p-i;
	f = f*f*(3.-2.*f);
	return mix(mix(hash1(i),hash1(i+vec2(1,0)),f.x),mix(hash1(i+vec2(0,1)),hash1(i+vec2(1,1)),f.x),f.y);
}

// 체육관 아래 창에 어리는 바깥. 담과 덤불은 흐린 그늘로, 볕은 흔들리는 나뭇잎 그림자로 비친다.
vec3 yard(vec2 uv) {
	float x = spot.x+spot.z*.7;
	vec2 sway = vec2(sin(TIME*.55+x*.8),cos(TIME*.43+x))*.05;
	float bush = .72+.80*drift(vec2(x*.75,3.))+.22*drift(vec2(x*2.6,9.)+sway);
	float low = 1.-smoothstep(bush-.26,bush+.30,spot.y);
	// 나무 줄기 몇 개가 서로 다른 굵기로 선다.
	float trunk = smoothstep(.66,.86,drift(vec2(x*1.15+.12*spot.y,21.)))*.42;
	float leaf = drift(vec2(x,spot.y)*2.1+sway*3.)*.6+drift(vec2(x,spot.y)*5.3-sway*5.)*.4;
	float patches = smoothstep(.36,.62,leaf);
	vec3 sky = day*vec3(.104,.112,.114)*(.72+.28*smoothstep(.4,2.3,spot.y));
	vec3 green = day*vec3(.024,.036,.022);
	vec3 seen = mix(sky,green,clamp(low*.88+trunk*(1.-low)+.30*(1.-patches)*smoothstep(1.,2.2,spot.y),0.,1.));
	// 남쪽 창에만 볕이 든다.
	seen += sun*vec3(.066,.061,.047)*patches*step(16.,spot.z)*(1.-.62*low)*(1.-trunk);
	// 눌러 만든 유리의 잔무늬
	float px = max(fwidth(uv.x),fwidth(uv.y));
	float grit = drift(uv*85.)*.6+drift(uv*190.)*.4;
	seen *= 1.+(grit-.5)*.42*clamp(1.5-px*110.,0.,1.);
	return seen+tube*lit.x*warm*.030;
}

void fragment() {
	vec3 look = normalize(spot-eye);
	vec3 n = normalize(facing);
	float edge = pow(1.-clamp(abs(dot(look,n)),0.,1.),5.);
	if(kind==1) {
		// 간유리. 양쪽에서 스민 빛으로 뿌옇게 빛난다.
		float cell = .5+.5*sin(UV.x*420.)*sin(UV.y*420.);
		float up = smoothstep(1.,2.1,spot.y);
		vec3 lab = day*mix(.085,.05,up)+tube*lit.x*.12;
		vec3 hall = day*mix(.15,.11,up)+sun*.03+tube*lit.y*.10;
		ALBEDO = mix(lab,hall,.5)*vec3(.88,.96,.92)*(.90+.10*cell)*gain;
		if(shop)
			ALBEDO = (day*.15*mix(.62,1.,smoothstep(.7,1.75,spot.y+.10*sin(spot.x*2.3+spot.z*1.7)+.05*sin(spot.x*5.1-spot.z*4.3)))+tube*lit.x*warm*.035)*vec3(.98,.97,.90)*(.93+.07*cell)*gain;
		if(arena)
			ALBEDO = yard(UV)*gain;
		ALPHA = .94;
	} else {
		vec3 shine = mirror(spot,reflect(look,n),.03);
		ALBEDO = shine*gain;
		ALPHA = clamp(kind==2 ? .05+.6*edge : .035+.6*edge,0.,1.);
		if(kind==0 && wet>0.) {
			vec2 w = drops(UV)*wet;
			ALBEDO = mix(ALBEDO,day*mix(.25,1.15,w.x)*gain,clamp(w.x+w.y,0.,1.));
			ALPHA = max(ALPHA,max(w.x*.5,w.y*.45));
			// 김이 옅게 서린 아래쪽
			ALPHA = max(ALPHA,wet*.10*smoothstep(1.4,.9,spot.y));
		}
	}
}

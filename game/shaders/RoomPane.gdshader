shader_type spatial;
// 실내의 유리. 0 창유리, 1 젖빛 유리, 2 장식장·유리그릇, 3 전구 언저리, 4 창 둘레에 번지는 빛
render_mode unshaded,fog_disabled,shadows_disabled,cull_back,depth_draw_never;
#include "Room.gdshaderinc"
uniform int kind = 0;
uniform float wet = 0.;
varying vec3 spot;
varying vec3 facing;
varying vec2 margin;           // 번지는 판의 끝

void vertex() {
	spot = VERTEX;
	facing = NORMAL;
	margin = abs(UV);
	if(kind==3) {
		// 2cm 판을 보는 쪽으로 돌려 편다. 갓에 잘리지 않게 눈 쪽으로 조금 당긴다
		vec2 wing = vec2(UV.x-.5,.5-UV.y);
		vec3 heart = VERTEX-vec3(wing*.02,0.);
		vec3 seen = (MODELVIEW_MATRIX*vec4(heart,1.)).xyz;
		float far = max(length(seen),.01);
		seen *= 1.-min(.03,far*.5)/far;
		seen.xy += wing*.62;
		VERTEX = (inverse(MODELVIEW_MATRIX)*vec4(seen,1.)).xyz;
	}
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

// 가게의 젖빛 창에 어리는 거리. 앞쪽은 육교로 오르는 계단, 옆은 큰길 건너 집들과 전봇대다.
vec3 town(vec3 n,vec2 bend) {
	bool side = abs(n.x)>.5;
	float u = (side ? spot.z : spot.x)+bend.x;
	float y = spot.y+bend.y;
	vec3 sky = day*mix(vec3(.112,.108,.096),vec3(.150,.161,.166),smoothstep(1.,2.3,y));
	vec3 seen = sky;
	if(side) {
		float roof = 1.50+.34*smoothstep(1.55,1.75,u)-.22*smoothstep(2.45,2.62,u)+.30*smoothstep(3.10,3.28,u);
		float house = 1.-smoothstep(roof-.07,roof+.09,y);
		vec3 wall = day*mix(vec3(.040,.032,.022),vec3(.022,.030,.034),smoothstep(2.4,2.7,u))*(.90+.22*drift(vec2(u*2.2,4.)));
		// 창문 몇 개는 어둡고 하나는 불이 켜져 있다
		wall *= 1.-.26*band(fract(u*1.9+.15),.28,.66,.13)*band(y,1.26,1.42,.05);
		wall += tube*lit.x*warm*.028*band(u,3.38,3.56,.07)*band(y,1.46,1.62,.06);
		// 기와지붕은 벽보다 어둡고 푸르다
		wall = mix(wall,day*vec3(.020,.025,.031),smoothstep(roof-.20,roof-.12,y));
		seen = mix(seen,wall,house*.90);
		seen = mix(seen,day*vec3(.078,.077,.073),(1.-smoothstep(1.02,1.16,y))*.9);
		seen *= 1.-.42*band(u,2.13,2.19,.035);
		seen *= 1.-.16*band(y,1.90+.05*u,1.915+.05*u,.018);
		// 이따금 지나가는 차의 흐린 그림자
		float car = mod(TIME*.85,17.)-2.;
		seen *= 1.-.40*band(u,car,car+.95,.13)*band(y,.90,1.20,.06);
	} else {
		float step_y = 1.06+min(u-1.,2.35)*.33;
		float stair = (1.-smoothstep(step_y-.05,step_y+.07,y))*mix(1.,.38,1.-smoothstep(step_y-.52,step_y-.30,y));
		// 계단을 받치는 기둥
		stair = max(stair,.92*max(band(u,2.30,2.42,.05),band(u,3.72,3.84,.05))*(1.-smoothstep(step_y-.05,step_y+.05,y)));
		seen = mix(seen,day*vec3(.022,.026,.024)*(.9+.2*drift(vec2(u*1.7,7.))),stair*.85);
		seen *= 1.-.45*band(y,step_y+.30,step_y+.335,.030);
		seen *= 1.-.26*band(fract(u*3.4),.42,.52,.12)*band(y,step_y,step_y+.30,.04);
		seen = mix(seen,day*vec3(.026,.040,.022),.60*smoothstep(.50,.72,drift(vec2(u,y)*2.3+vec2(sin(TIME*.4)*.04,3.)))*smoothstep(1.7,2.1,y)*smoothstep(2.6,1.6,u));
	}
	return seen;
}

// 옛 가게의 눌러 만든 유리. 16mm 볼록한 눈이 엇갈려 늘어서 눈마다 바깥이 작게 뒤집혀 맺힌다. xy 휘는 정도, z 눈의 밝기
vec3 pressed(vec2 uv) {
	vec2 p = uv/.016;
	p.x += .5*mod(floor(p.y),2.);
	vec2 q = fract(p)-.5;
	q += (hash2(floor(p))-.5)*.10;
	float r = length(q);
	float px = max(fwidth(uv.x),fwidth(uv.y))/.016;
	float near = clamp(1.4-px*2.2,0.,1.);
	float dome = 1.-smoothstep(.34,.52,r);
	// 눈과 눈 사이의 골은 어둡고 위쪽 테에 하늘빛이 걸린다
	float tone = .30*q.y*dome-.26*(1.-dome)+.30*smoothstep(.13,.0,length(q-vec2(-.13,.17)));
	return vec3(-q*.62*dome*near,tone*near);
}

// 뒷계단 지붕의 골판. 위에 쌓인 흙먼지와 이끼, 떨어진 잎이 비쳐 보인다. uv.x 는 판마다 다른 정수에서 시작한다.
vec3 roofing(vec2 uv) {
	vec2 at = vec2(fract(uv.x)*1.64,uv.y*1.15);
	float px = max(fwidth(at.x),fwidth(at.y));
	float id = floor(uv.x+.001);
	vec3 seen = day*mix(vec3(.132,.139,.128),vec3(.150,.148,.130),hash1(vec2(id,4.)));
	// 골 32mm. 멀어지면 고른 밝기로 돌아간다
	seen *= 1.+.13*sin(at.x*196.)*clamp(1.5-px*70.,0.,1.);
	vec2 far = at+vec2(id*3.7,id*1.9);
	float film = drift(far*1.7)*.6+drift(far*vec2(9.,2.3))*.4;
	seen *= 1.-.30*smoothstep(.35,.80,film);
	// 서까래에 걸려 고인 흙과 이끼
	float low = 1.-smoothstep(.0,.20,at.y+.10*drift(far*7.));
	seen = mix(seen,seen*vec3(.44,.50,.30),low*.75);
	for(int k=0;k<2;k++) {
		float size = k==0 ? .17 : .11;
		vec2 p = far/size+float(k)*5.3;
		vec2 h = hash2(floor(p)+float(k)*11.);
		if(h.x>.08+.24*low) continue;
		vec2 q = (fract(p)-.32-.36*hash2(floor(p)+7.))*size;
		float turn = h.y*6.28;
		q = vec2(cos(turn)*q.x+sin(turn)*q.y,cos(turn)*q.y-sin(turn)*q.x);
		q *= mix(1.,1.9,hash1(floor(p)+19.));
		float leaf = length(vec2(q.x/.034,q.y/(.013*(1.2-q.x/.05))));
		seen *= 1.-.62*(1.-smoothstep(.75,1.15+px*30.,leaf));
	}
	return seen;
}

void fragment() {
	vec3 look = normalize(spot-eye);
	vec3 n = normalize(facing);
	float edge = pow(1.-clamp(abs(dot(look,n)),0.,1.),5.);
	if(kind==3) {
		float r = length(UV-.5)*2.;
		float glow = pow(clamp(1.-r,0.,1.),3.)*.045+.10*exp(-r*r*70.);
		vec3 tone = spot.z>boxes[1].y && nook.w>.5 ? safe : tube*lit.x*warm;
		ALBEDO = tone*vec3(1.,.72,.48)*gain*glint;
		ALPHA = glow*glint*min(1.,dot(tone,vec3(1.)));
	} else if(kind==4) {
		// 창 안쪽은 고르게, 바깥은 거리에 따라 사그라진다
		vec2 out_by = max(abs(UV)-1.,0.);
		vec2 most = max(margin-1.,vec2(1e-3));
		float fade = 1.-clamp(length(out_by/most),0.,1.);
		ALBEDO = day*vec3(.30,.31,.31)*gain;
		ALPHA = .013*fade*fade*(3.-2.*fade)*glint;
	} else if(kind==1) {
		// 간유리. 양쪽에서 스민 빛으로 뿌옇게 빛난다.
		float cell = .5+.5*sin(UV.x*420.)*sin(UV.y*420.);
		float up = smoothstep(1.,2.1,spot.y);
		vec3 lab = day*mix(.085,.05,up)+tube*lit.x*.12;
		vec3 hall = day*mix(.15,.11,up)+sun*.03+tube*lit.y*.10;
		ALBEDO = mix(lab,hall,.5)*vec3(.88,.96,.92)*(.90+.10*cell)*gain;
		if(shop)
			ALBEDO = (day*.15*mix(.62,1.,smoothstep(.7,1.75,spot.y+.10*sin(spot.x*2.3+spot.z*1.7)+.05*sin(spot.x*5.1-spot.z*4.3)))+tube*lit.x*warm*.035)*vec3(.98,.97,.90)*(.93+.07*cell)*gain;
		if(shop && n.y<-.5)
			ALBEDO = (roofing(UV)+tube*lit.x*warm*.035)*gain;
		if(shop && street)
{
			vec3 eyes = pressed(UV);
			vec3 beyond = town(n,eyes.xy);
			// 창살 곁과 아래쪽에 닦이지 않은 때가 남는다
			float grime = smoothstep(.45,.85,drift(UV*vec2(5.,2.2)+3.)*.65+drift(UV*17.)*.35);
			ALBEDO = (beyond*1.12*(1.+eyes.z)+tube*lit.x*warm*.035)*mix(vec3(.99,.98,.94),vec3(.80,.74,.60),grime*.40)*gain;
		}
		if(arena)
			ALBEDO = yard(UV)*gain;
		ALBEDO *= blaze;
		ALPHA = blaze>1. ? 1. : .94;
	} else {
		vec3 shine = mirror(spot,reflect(look,n),probed ? .008 : .03)*glint;
		ALBEDO = shine*gain;
		ALPHA = clamp(kind==2 ? .05+.6*edge : .035+.6*edge,0.,1.);
		if(kind==2 && street) {
			// 뿌연 막과 손자국, 닦다 만 둥근 줄
			float px = max(fwidth(UV.x),fwidth(UV.y));
			float film = .020*smoothstep(.30,.80,drift(UV*3.1)*.6+drift(UV*8.)*.4);
			float arc = length(UV-vec2(.35,-.25));
			film += .014*smoothstep(.55,.90,drift(vec2(arc*46.,atan(UV.y+.25,UV.x-.35)*1.5)))*smoothstep(.35,.6,drift(UV*2.+7.));
			vec2 cell = UV/.052;
			vec2 h = hash2(floor(cell)+3.);
			vec2 q = (fract(cell)-.3-.4*h.yx)*.052;
			q = mat2(vec2(.88,.47),vec2(-.47,.88))*q;
			float print = (1.-smoothstep(.0050,.0085,length(q*vec2(1.,.72))))*step(h.x,.30*smoothstep(.60,.78,drift(UV*2.6+11.)));
			print *= mix(.6,.45+.55*sin(length(q+vec2(.003,.0))*5200.),clamp(1.4-px*1500.,0.,1.));
			float smear = film+.050*print*clamp(1.5-px*260.,0.,1.);
			vec3 haze = (day*.075+tube*lit.x*warm*.085)*gain;
			ALBEDO = (ALBEDO*ALPHA+haze*smear)/max(ALPHA+smear,1e-3);
			ALPHA = clamp(ALPHA+smear,0.,1.);
		}
		if(kind==0 && wet>0.) {
			vec2 w = drops(UV)*wet;
			ALBEDO = mix(ALBEDO,day*mix(.25,1.15,w.x)*gain,clamp(w.x+w.y,0.,1.));
			ALPHA = max(ALPHA,max(w.x*.5,w.y*.45));
			// 김이 옅게 서린 아래쪽
			ALPHA = max(ALPHA,wet*.10*smoothstep(1.4,.9,spot.y));
		}
	}
}

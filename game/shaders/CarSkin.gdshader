shader_type spatial;
render_mode cull_disabled;
// 상표 없는 승용차의 겉면. 창, 문틈, 등, 공기구멍을 차체 좌표로 그린다. 앞은 -Z, 바닥 가운데가 원점이다.
uniform vec3 paint : source_color = vec3(.6);
uniform vec3 plate : source_color = vec3(.85,.72,.24);
// 앞뒤 끝까지의 거리, 창 아래, 창 위
uniform vec4 body = vec4(1.70,1.70,1.02,1.52);
// 옆창 세 칸을 나누는 자리: 앞 끝(창 아래 높이에서), 두 기둥, 뒤 끝
uniform vec4 cuts = vec4(-.92,-.22,.72,1.55);
// 앞기둥이 눕는 정도, 앞창 아래와 위의 폭 절반
uniform vec3 screen = vec3(.95,.62,.52);
// 바퀴 앞뒤 자리, 바퀴 중심 높이, 바퀴집 반지름
uniform vec4 axle = vec4(-1.16,1.24,.28,.335);
// 앞등 가운데의 옆과 높이, 절반 폭과 높이
uniform vec4 lamp = vec4(.53,.77,.17,.105);
// 그릴 아래, 위, 절반 폭
uniform vec3 grille = vec3(.70,.84,.33);
// 뒷등의 자리와 크기. 비우면 앞등에 맞춘 세로 등
uniform vec4 tail = vec4(0.);
// 켜진 밝기: 앞등, 뒷등, 깜빡이
uniform vec3 shine = vec3(0.);
// 따로 열리는 트렁크 뚜껑: 앞 끝, 아래 높이, 위쪽 폭의 절반, 뒷면 폭의 절반. part 0 전체, 1 뚜껑을 뺀 몸, 2 뚜껑만, 3 뚜껑 안쪽
uniform vec4 lid = vec4(0.);
uniform int part = 0;
uniform vec3 shift = vec3(0.);
// 1이면 창을 뚫어 차 안이 보인다.
uniform float clear = 0.;
// 왼쪽 앞이 찌그러진 정도(0~1). 그쪽 앞등은 깨져 꺼진다.
uniform float dent = 0.;
varying float crushed;
uniform float crack = 0.;
varying vec3 at;
varying vec3 face;

float slab(vec2 p,vec2 c,vec2 h,float r) {
	vec2 q = abs(p-c)-h+r;
	return length(max(q,0.))+min(max(q.x,q.y),0.)-r;
}

float cover(float d) {
	float w = max(fwidth(d),.0008);
	return 1.-smoothstep(-w*.5,w*.5,d);
}

// 멀어지면 점선으로 깨지지 않고 옅어지는 틈
float seam_at(float d) {
	float w = max(fwidth(at.y)+fwidth(at.z)+fwidth(at.x),.0008);
	return (1.-smoothstep(.0025,.0025+w,d))*clamp(.009/w,0.,1.);
}

// 뚜껑 테두리까지의 거리. 안쪽이 음수
float boot(vec3 p) {
	float wide = mix(lid.w,lid.z,smoothstep(-.10,-.03,p.y-tail.y-tail.w));
	return max(max(abs(p.x)-wide,lid.x-p.z),lid.y-p.y);
}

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

void vertex() {
	at = VERTEX+shift;
	face = NORMAL;
	crushed = 0.;
	if (dent>0.) {
		vec3 d = (at-vec3(-.50,.74,-2.12))/vec3(.40,.36,.52);
		crushed = dent*exp(-dot(d,d)*1.3);
		float fold = sin(at.x*23.+at.z*9.)*.5+sin(at.z*31.-at.y*17.)*.5;
		VERTEX += crushed*vec3(.05,-.055,.20)+crushed*(1.-crushed)*vec3(.0,.085,.03)*fold;
	}
}

void fragment() {
	vec3 n = normalize(face);
	float side = smoothstep(.50,.60,abs(n.x));
	float front = step(at.z,0.)*(1.-side);
	float back = step(0.,at.z)*(1.-side);
	vec2 s = vec2(at.z,at.y);
	vec2 f = vec2(abs(at.x),at.y);
	// 바퀴집은 오려 낸다.
	float w0 = length(s-vec2(axle.x,axle.z))-axle.w;
	float w1 = length(s-vec2(axle.y,axle.z))-axle.w;
	float arch = min(w0,w1);
	if (arch<0. && abs(at.x)>.40) discard;
	float gap = boot(at);
	if (part==1 && gap<.0025 || part==2 && gap>-.0025 || part==3 && gap>-.022) discard;
	vec3 tone = paint;
	float rough = .30;
	float metal = .30;
	// 문틈. 앞문과 뒷문, 앞 흙받이
	float seam = 1.;
	float door = step(.30,at.y)*step(at.y,body.w+.03);
	for (int k=0;k<3;k++) {
		float z = k==0 ? cuts.x+.10 : cuts[k];
		seam = min(seam,mix(1.,(1.-seam_at(abs(at.z-z))),side*door));
	}
	seam = min(seam,mix(1.,(1.-seam_at(abs(at.y-.30))),side*step(cuts.x+.10,at.z)*step(at.z,cuts.z)));
	// 보닛 둘레
	float hood = step(at.z,-body.x+.80)*step(at.y,body.z+.03);
	seam = min(seam,mix(1.,(1.-seam_at(abs(abs(at.x)-lamp.x-lamp.z*.55))),hood*(1.-side)*smoothstep(.5,.7,n.y)));
	seam = min(seam,mix(1.,(1.-seam_at(abs(at.y-lamp.y-lamp.w-.02))),front*step(n.y,.72)*step(f.x,lamp.x)));
	seam = min(seam,mix(1.,(1.-seam_at(abs(at.y-lamp.y+lamp.w+.03))),max(front,back)*step(at.y,body.z-.1)));
	tone *= mix(.16,1.,seam);
	// 옆구리 아래로 갈수록 튄 흙먼지
	tone = mix(tone,vec3(.36,.33,.28),.30*smoothstep(.55,.22,at.y));
	// 옆창
	float glass = 0.;
	float gum = 0.;
	float low = body.z+.03;
	float high = body.w-.015;
	vec2 mid = vec2(0.,(low+high)*.5);
	for (int k=0;k<3;k++) {
		float a = cuts[k]+.035;
		float b = cuts[k+1]-.035;
		float d = slab(s,vec2((a+b)*.5,mid.y),vec2((b-a)*.5,(high-low)*.5),.045);
		if (k==0) d = max(d,(cuts.x+.10+(at.y-low)*screen.x-at.z)*.72);
		glass = max(glass,side*cover(d));
		gum = max(gum,side*cover(d-.018));
	}
	// 앞창과 뒤창
	float lean = mix(screen.y,screen.z,clamp((at.y-body.z)/(body.w-body.z),0.,1.));
	float pane = max(abs(at.y-(body.z+body.w)*.5-.005)-(body.w-body.z)*.5+.035,f.x-lean);
	glass = max(glass,(1.-side)*step(n.y,.90)*cover(pane));
	gum = max(gum,(1.-side)*step(n.y,.90)*cover(pane-.022));
	tone = mix(tone,vec3(.022),gum);
	rough = mix(rough,.6,gum);
	metal *= 1.-gum;
	if (clear>.5 && (glass>.5 || pane<0. && at.z<0.)) discard;
	// 어두운 안쪽. 등받이 윗선이 희미하게 비친다.
	float seat = smoothstep(.02,-.02,at.y-body.z-.24+.05*cos(at.z*7.+at.x*9.));
	tone = mix(tone,mix(vec3(.050,.060,.064),vec3(.030,.033,.035),seat),glass);
	rough = mix(rough,.05,glass);
	if (crack>0. && at.z<0.) tone = mix(tone,vec3(.34,.37,.38),glass*(1.-side)*crack*cracks(at.xy));
	// 와이퍼
	float wiper = abs(at.y-body.z-.055-.05*sin(at.x*5.+1.))-.007;
	tone = mix(tone,vec3(.012),front*step(f.x,screen.y-.06)*cover(wiper));
	// 앞등은 모서리를 돌아 옆면까지 이어진다.
	float nose = step(at.z,-body.x+.34);
	float round_x = f.x+max(0.,at.z+body.x-.16)*1.1;
	float eye = slab(vec2(round_x,at.y-.10*(f.x-lamp.x)),lamp.xy,lamp.zw,.05);
	float lit = nose*cover(eye);
	tone = mix(tone,vec3(.05),nose*cover(eye-.010));
	float bulb = length(vec2(f.x,at.y)-lamp.xy+vec2(.02,.005));
	vec3 lens = mix(vec3(.62,.64,.64),vec3(.20,.21,.22),smoothstep(.065,.075,bulb)*(1.-smoothstep(.088,.098,bulb)));
	lens = mix(lens,vec3(.75,.76,.75),smoothstep(.03,.0,bulb));
	lens = mix(lens,vec3(.70,.38,.12),smoothstep(lamp.x+lamp.z*.74,lamp.x+lamp.z*.78,f.x));
	lens *= .82+.18*step(.35,fract(at.x*46.));
	tone = mix(tone,lens,lit);
	rough = mix(rough,.08,lit);
	metal = mix(metal,.45,lit);
	// 그릴, 아래 공기구멍, 안개등
	float mouth = front*cover(slab(f,vec2(0.,(grille.x+grille.y)*.5),vec2(grille.z,(grille.y-grille.x)*.5),.025));
	float bars = smoothstep(.30,.42,abs(fract((at.y-grille.x)*24.)-.5));
	tone = mix(tone,mix(vec3(.030),vec3(.46,.47,.47),bars),mouth);
	metal = mix(metal,.5*bars,mouth);
	float scoop = front*cover(slab(f,vec2(0.,.345),vec2(.44,.062),.03));
	float mesh_bars = smoothstep(.32,.40,abs(fract(at.y*32.)-.5));
	tone = mix(tone,mix(vec3(.014),vec3(.05),mesh_bars),scoop);
	float fog = front*cover(slab(f,vec2(.575,.36),vec2(.075,.05),.045));
	tone = mix(tone,vec3(.045),fog);
	tone = mix(tone,vec3(.55),front*cover(length(f-vec2(.575,.36))-.032));
	metal *= 1.-max(scoop,fog);
	// 번호판은 비운다.
	float card = front*cover(slab(f,vec2(0.,.505),vec2(.165,.082),.008));
	tone = mix(tone,plate*(.88+.12*step(.006,abs(slab(f,vec2(0.,.505),vec2(.150,.068),.006)))),card);
	rough = mix(rough,.55,card);
	metal *= 1.-card;
	// 뒷등
	vec4 rear = tail.z>0. ? tail : vec4(lamp.x+.12,.98,.075,.22);
	float red = step(body.y-(tail.z>0. ? .42 : .12),at.z)*cover(slab(vec2(f.x+(tail.z>0. ? max(0.,body.y-.14-at.z)*.9 : 0.),f.y),rear.xy,rear.zw,.03));
	tone = mix(tone,vec3(.40,.03,.025),red);
	float amber = red*step(tail.z*.0+rear.y+rear.w*.25,at.y)*step(.001,tail.z);
	tone = mix(tone,vec3(.45,.22,.10),amber);
	// 문 손잡이와 옆 보호대
	for (int k=1;k<3;k++) {
		float d = slab(s,vec2(cuts[k]-.13,body.z-.12),vec2(.078,.016),.012);
		tone = mix(tone,vec3(.05),side*cover(d-.008));
		tone = mix(tone,paint*1.05,side*cover(d));
	}
	tone = mix(tone,vec3(.055),step(at.y,.235)*cover(at.y-.235));
	tone = mix(tone,paint*.35,side*cover(abs(arch-.012)-.007));
	if (crushed>.02) {
		// 눌린 면은 새로 기울기를 잡고, 접힌 자리는 칠이 벗겨진다.
		vec3 bent = normalize(cross(dFdy(VERTEX),dFdx(VERTEX)));
		if (dot(bent,NORMAL)<0.) bent = -bent;
		NORMAL = normalize(mix(NORMAL,bent,smoothstep(.02,.15,crushed)));
		float chip = smoothstep(.60,.75,fract(sin(dot(floor(at*70.),vec3(12.9,78.2,37.7)))*43758.5)*.45+crushed*.6);
		tone = mix(tone,vec3(.10,.10,.105),chip*(1.-glass));
		tone = mix(tone,vec3(.012),lit*step(at.x,0.)*step(.25,fract(sin(dot(floor(at*38.),vec3(3.1,5.7,9.2)))*917.)));
		rough = mix(rough,.6,chip);
	}
	if (dent>.5 && at.x<0.) lit = 0.;
	ALBEDO = tone;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = .5;
	float ribs = .55+.45*smoothstep(.2,.5,abs(fract(at.x*30.)-.5));
	EMISSION = vec3(1.,.93,.80)*lit*shine.x*smoothstep(.10,.0,bulb)+vec3(1.,.035,.015)*red*(1.-amber)*shine.y*ribs+vec3(1.,.36,.03)*(amber*ribs+lit*smoothstep(lamp.x+lamp.z*.74,lamp.x+lamp.z*.78,f.x))*shine.z;
	if (!FRONT_FACING || part==3) { EMISSION = vec3(0.); ROUGHNESS = .8; ALBEDO = vec3(.015); METALLIC = 0.; }
	// 뚫린 창으로 보이는 안쪽: 천장 천과 문 안쪽
	if (!FRONT_FACING && clear>.5) { ROUGHNESS = .9; ALBEDO = mix(vec3(.030,.031,.033),vec3(.20,.195,.18),smoothstep(body.z+.02,body.z+.05,at.y))*mix(1.,.10,smoothstep(.75,1.05,at.z)); }
}

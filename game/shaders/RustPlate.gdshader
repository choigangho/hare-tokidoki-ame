shader_type spatial;
// 자전거 두는 쪽(N350)의 녹슨 안내판. 흰 칠이 위와 오른쪽부터 벗겨지고 녹물이 아래로 흘렀다. 상자 한 장에만 쓴다.
varying vec3 spot;

float rnd(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*45758.5);}
float mist(vec2 p){
	vec2 q = floor(p),t = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(rnd(q),rnd(q+vec2(1.,0.)),t.x),mix(rnd(q+vec2(0.,1.)),rnd(q+1.),t.x),t.y);
}

void vertex() {
	spot = VERTEX+.5;
}

void fragment() {
	vec2 p = spot.xy;
	float fine = mist(p*vec2(46.,38.))*.6+mist(p*130.)*.4;
	float ragged = mist(p*vec2(5.,2.6)+3.1)*.38+mist(p*vec2(17.,9.))*.30+mist(p*vec2(43.,24.))*.18+fine*.14;
	// 가장자리와 한쪽 모서리부터 먹어 든 녹
	float rim = min(min(p.x,1.-p.x),min(p.y,1.-p.y));
	float bare = smoothstep(.45,.54,ragged+.36*smoothstep(.16,.0,rim)+.17*smoothstep(.5,1.,p.x)+.12*smoothstep(.7,1.,p.y)-.13);
	// 녹물. 가로로 촘촘하고 세로로 길다.
	float run = mist(vec2(p.x*26.,p.y*1.3))*.6+mist(vec2(p.x*61.,p.y*2.1+7.))*.4;
	float drip = smoothstep(.38,.72,run)*(.35+.65*smoothstep(.95,.25,p.y));
	vec3 paint = mix(vec3(.56,.52,.45),vec3(.42,.36,.28),ragged);
	paint = mix(paint,vec3(.36,.17,.075),drip*.85);
	vec3 rust = mix(vec3(.115,.045,.022),vec3(.33,.125,.045),clamp(fine*.8+run*.35-.1,0.,1.));
	ALBEDO = mix(paint,rust,bare)*(.82+.3*fine);
	ROUGHNESS = mix(.72,.95,bare);
}

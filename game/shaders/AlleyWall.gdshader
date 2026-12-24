shader_type spatial;
// 뒷골목(N301·N306)의 벽과 바닥. UV는 벽의 가로와 아래로 잰 높이(m)이고 벽 밑이 0 근처다.
// 0 겹쳐 댄 자주색 판자, 1 낡은 회벽, 2 갈색 골함석, 3 분홍 뿜칠벽, 4 엇갈려 깐 판석, 5 이끼 낀 물길, 6 벽 밑의 낡은 콘크리트 턱
uniform int kind;
uniform vec3 tint : source_color;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

float hash(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}

float cloud(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}

// 크고 작은 얼룩. 대략 -1~1이다.
float soft(vec2 q) {
	return clamp((.62*cloud(q)+.38*cloud(q*2.3+17.)-.5)*2.6,-1.,1.);
}

void fragment() {
	vec2 q = vec2(UV.x,-UV.y);
	vec2 px = max(fwidth(q),vec2(.0004));
	float broad = soft(q*vec2(.55,.46));
	float mid = soft(q*2.6+.3);
	float fine = clamp((texture(grain,q*1.9).r-.362)*25.,-1.,1.);
	// 위에서 흘러내린 빗물 자국
	float drip = soft(vec2(q.x*6.,q.y*.45));
	vec3 col = tint;
	float rough = .86;
	vec2 lean = vec2(0.);
	if (kind==0) {
		const float LAP = .172;
		float row = floor(q.y/LAP);
		float s = fract(q.y/LAP);
		float show = clamp(1.6-px.y/(LAP*.35),0.,1.);
		float along = q.x/3.64+hash(vec2(row,3.))*.9;
		float butt = 1.-smoothstep(.0025,.0035+px.x,abs(fract(along)-.5)*3.64);
		float wood = soft(vec2(q.x*5.+row*3.7,q.y*95.))*clamp(1.4-px.y*50.,0.,1.);
		col *= 1.+.16*(hash(vec2(row,floor(along+.5)))-.5)+.09*wood+.08*fine+.10*broad;
		// 판자 아랫단의 그늘과 닳아서 밝은 모서리
		col *= mix(1.,1.-.72*smoothstep(.88,.97,s)+.24*smoothstep(.0,.06,s)*(1.-smoothstep(.06,.16,s)),show);
		col *= 1.-.5*butt*show;
		col = mix(col,col*1.25+vec3(.006),smoothstep(.15,.85,drip)*.35);
		col = mix(col,vec3(.085,.078,.066),smoothstep(.75,.0,q.y+.12*mid)*.5);
		lean.y = -.16*show;
		rough = .70;
	} else if (kind==1) {
		col *= 1.+.10*fine+.16*broad+.10*(hash(floor(q/.006))-.5)*clamp(1.5-px.x/.006,0.,1.);
		col *= 1.-.46*smoothstep(.05,.8,drip)*smoothstep(.4,4.2,q.y+.8*mid);
		// 가는 금
		float a = abs(q.x-1.02-.05*mid-.02*fine);
		float c = abs(q.x-2.02+.04*broad+.02*fine);
		float d = abs(q.y-2.94+.05*mid-.10*(q.x-1.));
		float crack = (1.-smoothstep(.002,.003+px.x,a))*step(1.7,q.y)+(1.-smoothstep(.002,.003+px.x,c))*step(q.y,2.35)+(1.-smoothstep(.002,.003+px.y,d))*step(q.x,1.6);
		col *= 1.-.45*min(crack,1.)*clamp(1.6-px.x/.006,0.,1.);
		// 다시 바른 자리
		vec2 e = smoothstep(vec2(.0),vec2(.012),q-vec2(1.50,1.42))*smoothstep(vec2(.0),vec2(.012),vec2(2.02,1.96)-q);
		col *= 1.+.09*e.x*e.y;
		rough = .93;
	} else if (kind==2) {
		const float PITCH = .076;
		float s = fract(q.x/PITCH);
		float show = clamp(1.6-px.x/(PITCH*.35),0.,1.);
		float rib = smoothstep(.0,.10,s)*(1.-smoothstep(.16,.26,s));
		float sheet = floor(q.x/.684);
		float seam = abs(q.y-2.24-.06*(hash(vec2(sheet,7.))-.5));
		float upper = step(2.24,q.y);
		col *= 1.+.22*(hash(vec2(sheet,upper))-.5)+.10*fine+.16*broad;
		// 아랫단은 칠이 바래 잿빛이 돈다.
		col = mix(col,vec3(.098,.090,.080)*(1.+.3*drip+.12*fine),(.55+.35*smoothstep(-.5,.7,mid+.5*drip))*(1.-upper));
		// 아래쪽에서 번진 녹
		float rust = smoothstep(.15,.75,broad*.6+drip*.5)*smoothstep(1.3,.2,q.y);
		col = mix(col,vec3(.21,.098,.038),rust*.45);
		col *= mix(1.,1.+.32*rib-.55*(1.-smoothstep(.0,.05,abs(s-.30))),show);
		col *= 1.-.55*(1.-smoothstep(.005,.007+px.y,seam));
		lean.x = show*(.55*(1.-smoothstep(.0,.05,abs(s-.03)))*-1.+.55*(1.-smoothstep(.0,.06,abs(s-.21))));
		rough = .72;
	} else if (kind==3) {
		col *= 1.+.09*fine+.10*broad;
		col = mix(col,vec3(.18,.135,.12),smoothstep(.1,.9,drip)*.38);
		rough = .92;
	} else if (kind==4) {
		// 골목을 가로질러 엇갈려 깐 판석. q.y는 골목을 따라간 거리다.
		const vec2 SIZE = vec2(.60,.385);
		float row = floor(q.y/SIZE.y);
		vec2 cell = vec2(q.x/SIZE.x+mod(row,2.)*.5+.13*hash(vec2(row,5.)),q.y/SIZE.y);
		vec2 edge = (.5-abs(fract(cell)-.5))*SIZE;
		float id = hash(floor(cell));
		float chip = .0016*mid;
		float joint = max(1.-smoothstep(.0010,.0026+px.x,edge.x+chip),1.-smoothstep(.0010,.0026+px.y,edge.y+chip));
		float near = clamp(1.5-max(px.x,px.y)*10.,0.,1.);
		// 화소보다 가는 이음은 그만큼 옅게 그린다.
		joint *= near*clamp(.0042/max(px.x,px.y),.22,1.);
		float speck = hash(floor(q/.006))*clamp(1.6-max(px.x,px.y)/.006,0.,1.);
		col *= .90+.19*(id-.5)+.13*speck+.13*fine+.17*broad+.10*mid;
		// 돌마다 다른 푸른 기와 누른 기
		col *= mix(vec3(1.03,1.,.95),vec3(.95,.995,1.04),hash(floor(cell)+7.));
		// 이음에 낀 흙과 이끼
		vec3 dirt = mix(vec3(.052,.050,.044),vec3(.060,.068,.030),smoothstep(-.1,.7,broad));
		col = mix(col,dirt,joint*.70);
		float rim = (1.-smoothstep(.0,.030,min(edge.x,edge.y)))*near;
		col *= 1.-.09*rim*(1.+mid);
		// 모서리가 살짝 닳아 둥글다.
		vec2 side = sign(fract(cell)-.5);
		lean = side*(1.-smoothstep(vec2(.002),vec2(.013),edge))*vec2(.30,-.30)*near;
		rough = .84+.08*mid;
	} else if (kind==5) {
		fine = soft(q*37.)*clamp(1.6-max(px.x,px.y)*45.,0.,1.);
		col *= 1.+.16*fine+.20*mid;
		float moss = smoothstep(-.85,.25,broad*.5+mid*.6+.25*fine);
		vec3 green = mix(vec3(.036,.050,.016),vec3(.088,.105,.030),smoothstep(-.3,.9,mid+.45*fine));
		col = mix(col,green*(1.+.55*fine),moss*.88);
		col = mix(col,vec3(.026,.025,.020),smoothstep(.35,1.,-mid-.4*broad)*.75);
		rough = .96;
	} else {
		// 골재가 드러나고 금이 간 턱. 물길 쪽으로 이끼가 번진다.
		float speck = hash(floor(q/.009))*clamp(1.6-max(px.x,px.y)/.009,0.,1.);
		fine = soft(q*31.)*clamp(1.6-max(px.x,px.y)*40.,0.,1.);
		col *= .92+.20*speck+.15*fine+.22*mid+.14*broad;
		float vein = abs(soft(q*vec2(1.7,1.1)+4.)+.18*fine);
		float crack = (1.-smoothstep(.006,.030+px.x*4.,vein))*clamp(1.5-px.x*60.,0.,1.);
		col *= 1.-.62*crack;
		float moss = smoothstep(.05,.70,broad*.8+mid*.5+.25*fine);
		col = mix(col,mix(vec3(.060,.072,.022),vec3(.115,.122,.034),smoothstep(-.2,.8,mid)),moss*.72);
		col = mix(col,vec3(.034,.032,.027),smoothstep(.4,1.,-broad)*.55);
		rough = .95;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	NORMAL = normalize(NORMAL+TANGENT*lean.x-BINORMAL*lean.y);
}

shader_type spatial;
render_mode cull_disabled;
// 찻집 골목의 작은 물결 함석(TinRow.gd). 녹은 골에 고인 물을 따라 아랫단에서 위로, 못에서 아래로 가늘게 번진다(N073·N077).
// UV 는 면 위의 자리(m), UV2 는 그 장의 윗끝과 아랫끝에서 잰 거리(m). 점 색은 장마다의 씨앗, 삭은 정도, 장 안의 가로 자리.
uniform vec3 paint : source_color;
uniform float pitch = .032;
uniform float amp = .0045;
uniform float gloss = .5;
uniform float metal = 0.;
uniform float nails = 1.;
uniform float grime = .4;
// 녹이 묵어 붉은 기가 빠진 정도
uniform float old = 0.;
varying vec3 tone;
varying vec3 side;

float hash(vec2 c) {
	vec3 p = fract(vec3(c.xyx)*.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}

void vertex() {
	tone = COLOR.rgb;
	side = (MODELVIEW_MATRIX*vec4(TANGENT.xyz,0.)).xyz;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float seed = floor(tone.r*255.+.5);
	float age = tone.g;
	float top = UV2.x;
	float low = UV2.y;
	float turn = u/pitch;
	float wide = fwidth(turn);
	float near = 1.-smoothstep(.22,.62,wide);
	float fine = 1.-smoothstep(.002,.012,fwidth(u));
	float valley = .5-.5*cos(turn*6.28318);
	// 골마다 다른 운. 골 한가운데가 정수에 오도록 반 칸 민다.
	float rib = floor(turn);
	float luck = hash(vec2(rib,seed+3.));
	float luck2 = hash(vec2(rib,seed+17.));
	float broad = noise(vec2(u*2.7+seed*3.1,v*.7+seed));
	float mid = noise(vec2(turn*.55+seed*7.,v*.55+seed*2.));
	float thin = noise(vec2(u*210.,v*5.+seed));
	float grit = noise(vec2(u,v)*210.)*.5+noise(vec2(u,v*.45)*75.)*.5;
	// 통째로 삭은 장. 골을 따라 세로로 길게 먹고, 덜 먹은 등줄기에 칠이 남는다.
	float bite = broad*.26+mid*.36+luck*.16+thin*.10+grit*.12;
	bite += .10*(valley-.5)*near;
	float edge = mix(1.05,.34,age);
	float fall = 0.;
	// 겹친 아랫단에 고인 물. 골에서 종 모양으로 벌어지며 올라간다.
	float climb = (.05+.75*luck*luck*luck+.25*age)*step(.25,luck2+age);
	float bell = mix(.16,.50,exp(-low/.022));
	float line = 1.-smoothstep(bell*.55,bell,abs(fract(turn)-.5)*mix(1.,.55,1.-near));
	fall = max(fall,line*(1.-smoothstep(climb*.35,climb,low))*(.75+.4*grit));
	// 윗장에서 넘어온 가는 줄기
	float drop = (.04+.9*luck2*luck2*luck2)*step(.45,luck+.6*age);
	fall = max(fall,(1.-smoothstep(.05,.17,abs(fract(turn)-.5)))*(1.-smoothstep(drop*.2,drop,top))*(.55+.5*grit));
	// 칠이 갈라진 골의 실 같은 녹
	float thread = step(.48-.25*age,hash(vec2(rib*1.7,seed+41.)))*(1.-smoothstep(.03,.10,abs(fract(turn)-.5)));
	fall = max(fall,thread*smoothstep(.30,.62,noise(vec2(rib*3.1,v*2.3+seed)))*.80);
	fall *= mix(1.,.45,1.-near);
	float rust = max(smoothstep(edge-.045,edge+.055,bite),smoothstep(.25,.8,fall));
	float stain = max(smoothstep(edge-.19,edge+.02,bite)*.75,smoothstep(.0,.6,fall)*.8);
	stain = max(stain,.55*exp(-low/.09)*(.4+.8*mid)+.22*exp(-top/.10));
	// 못과 그 밑으로 흐른 자국
	float dark = 0.;
	float step_of = 3.;
	for (int j=0; j<2; j++) {
		float row = floor((low-.055)/.62)+float(j);
		if (row<0.) continue;
		float k = floor(turn/step_of+.5);
		vec2 spot = vec2((turn-k*step_of)*pitch,low-(.055+row*.62)-.010*(hash(vec2(k,row+seed))-.5));
		float lot = hash(vec2(k+seed*2.,row+9.));
		float here = nails*step(.25,hash(vec2(k,row*5.+seed)))*fine;
		float d = length(spot*vec2(1.,.75));
		dark = max(dark,(1.-smoothstep(.0072,.0105,d))*here);
		stain = max(stain,(1.-smoothstep(.009,.026,d))*here*.9);
		float run = .03+.42*lot*lot*lot+.10*age;
		float under = step(spot.y,0.)*(1.-smoothstep(run*.3,run,-spot.y));
		float thick = mix(.0075,.0028,clamp(-spot.y/run,0.,1.));
		rust = max(rust,under*(1.-smoothstep(thick*.6,thick,abs(spot.x+.0015*(noise(vec2(v*40.,k))-.5))))*here*(.55+.45*lot));
		stain = max(stain,under*(1.-smoothstep(thick,thick*3.2,abs(spot.x)))*here*.55);
	}
	// 볕에 바랜 칠. 골에는 먼지가 앉아 누렇고 등은 허옇게 분이 났다.
	vec3 coat = paint*(.86+.20*broad+.08*mid);
	float dust = clamp(valley*.55*near+.30*(1.-near)+.45*(thin-.4)+.5*(mid-.45),0.,1.);
	coat = mix(coat,coat*vec3(.72,.64,.52),grime*dust);
	coat *= 1.+.10*(grit-.5)*fine;
	coat = mix(coat,vec3(.235,.150,.078),stain*(.42+.30*grit));
	vec3 fresh = mix(vec3(.215,.082,.030),vec3(.150,.050,.019),mid);
	vec3 deep = vec3(.062,.026,.015);
	float depth = clamp((bite-edge)*3.2+.55*thin+.35*grit-.42+.35*old,0.,1.);
	vec3 iron = mix(fresh,deep,depth);
	iron = mix(iron,vec3(.055,.040,.034),old*.55);
	iron *= .75+.5*grit;
	vec3 col = mix(coat,iron,clamp(rust,0.,1.)*.94);
	col = mix(col,vec3(.045,.033,.034),dark*.85);
	// 골의 그늘과 겹친 자리
	col *= 1.-.26*near*valley;
	col *= 1.-.45*(1.-smoothstep(.0,.007,top));
	float seam = tone.b;
	col *= 1.-.35*near*(1.-smoothstep(.0,.006,seam));
	ALBEDO = col;
	float slope = amp*6.28318/pitch*sin(turn*6.28318)*near;
	vec3 n = normalize(NORMAL);
	vec3 t = normalize(side-n*dot(side,n));
	NORMAL = normalize(n+t*slope*(FRONT_FACING?1.:-1.));
	ROUGHNESS = clamp(mix(gloss+.18*(1.-near),.93,max(rust,stain*.6))+.08*(grit-.5),0.,1.);
	METALLIC = metal*(1.-clamp(rust*1.4+stain*.5,0.,1.));
	SPECULAR = mix(.45,.2,rust);
}

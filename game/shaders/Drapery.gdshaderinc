// 창에 건 천. 주름은 굵기와 깊이가 저마다 다르고, 고리에 매달린 머리에서는 촘촘하다가 내려오며 서로 합쳐진다.
// PaneLife.gdshaderinc 의 pane_hash 를 쓴다. 그림 없이 셈하므로 집마다 천이 달라도 재질은 하나다.

float drape_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p-i;
	f *= f*(3.-2.*f);
	return mix(mix(pane_hash(i),pane_hash(i+vec2(1.,0.)),f.x),mix(pane_hash(i+vec2(0.,1.)),pane_hash(i+1.),f.x),f.y);
}

// 주름 한 줄. 마루가 한쪽으로 쏠리고, 얕은 주름과 깊은 주름이 섞인다.
float drape_ridge(float phase,float key) {
	float id = floor(phase);
	float f = phase-id;
	float lean = mix(.30,.70,pane_hash(vec2(id,key)));
	f = f<lean ? .5*f/lean : .5+.5*(f-lean)/(1.-lean);
	return pow(.5-.5*cos(6.28318*f),.8)*mix(.38,1.,pane_hash(vec2(id+7.,key)));
}

// x 는 천을 따라 잰 자리, down 은 매단 곳에서 내려온 길이(m), pitch 는 주름 한 줄의 폭. 돌려주는 값은 앞으로 나온 정도 0~1.
float drape_height(float x,float down,float pitch,float key) {
	float q = x/pitch+key;
	float loose = q+.36*sin(q*1.13+key*3.)+.21*sin(q*2.31+key*5.)+.20*sin(down*1.5+q*.7+key)*smoothstep(0.,1.2,down);
	float body = drape_ridge(loose,key);
	body += .16*(drape_noise(vec2(q*3.1,down*1.3+key))-.5);
	// 비스듬히 눌린 자국
	body += .20*(drape_noise(vec2(q*.9+down*2.1,down*3.4-q*.5+key))-.5);
	float head = .5-.5*cos(6.28318*q*2.);
	return mix(head*.75,body,smoothstep(.03,.42,down+.10*(drape_noise(vec2(q*1.7,key))-.5)));
}

// 집마다 다른 천의 빛깔
vec3 drape_dye(float pick) {
	int k = int(pick*11.99);
	return vec3[12](vec3(.47,.44,.375),vec3(.43,.385,.305),vec3(.245,.315,.33),vec3(.31,.345,.245),vec3(.36,.215,.165),vec3(.44,.45,.44),
		vec3(.42,.325,.17),vec3(.175,.215,.29),vec3(.42,.335,.32),vec3(.30,.245,.185),vec3(.36,.42,.40),vec3(.49,.47,.43))[k];
}

// 짜임과 무늬. m 은 천 위의 자리(m, 아래가 +), pixel 은 화면 한 점의 폭(m)
vec3 drape_print(vec3 dye,vec2 m,float kind,float key,float pixel) {
	float fine = 1.-smoothstep(.0012,.0045,pixel);
	float weave = drape_noise(m*vec2(520.,46.))+drape_noise(m*vec2(60.,430.))-1.;
	vec3 cloth = dye*(1.+.16*weave*fine);
	float soft = max(pixel*.8,.0012);
	vec3 ink = mix(dye*vec3(.52,.50,.50),vec3(.52,.50,.45),step(dot(dye,vec3(.33)),.30));
	if (kind<.40) return cloth;
	if (kind<.58) {
		// 굵고 가는 세로줄
		float s = abs(fract(m.x/.115)-.5)*.115;
		float t = abs(fract(m.x/.115+.32)-.5)*.115;
		float line = max(1.-smoothstep(.011-soft,.011+soft,s),.6*(1.-smoothstep(.0028-soft,.0028+soft,t)));
		return mix(cloth,ink,line*.62*(1.-smoothstep(.02,.05,pixel)));
	}
	if (kind<.82) {
		// 잔 꽃무늬. 꽃 둘레에 잎 두 장이 붙는다.
		vec2 grid = m/.105;
		grid.x += .5*mod(floor(grid.y),2.);
		vec2 id = floor(grid);
		vec2 p = (fract(grid)-.5+(vec2(pane_hash(id+key),pane_hash(id+key+3.7))-.5)*.34)*.105;
		float a = atan(p.y,p.x)+6.28*pane_hash(id+9.);
		float r = length(p);
		float edge = soft*1.4;
		float bloom = 1.-smoothstep(-edge,edge,r-.017*(.74+.26*cos(a*5.)));
		float heart = 1.-smoothstep(-edge,edge,r-.0045);
		float leaf = 1.-smoothstep(-edge,edge,abs(r-.024)+.022*abs(sin(a*1.+.6))-.009);
		vec3 petal = mix(vec3(.46,.24,.21),vec3(.24,.29,.42),step(.5,fract(key*3.7)));
		vec3 out_dye = mix(cloth,mix(vec3(.21,.29,.17),dye,.25),leaf*.75);
		out_dye = mix(out_dye,mix(petal,dye,.2),bloom*.85);
		out_dye = mix(out_dye,vec3(.50,.42,.20),heart*.8);
		return mix(out_dye,cloth,smoothstep(.02,.05,pixel));
	}
	// 가는 바둑판
	vec2 g = abs(fract(m/.078)-.5)*.078;
	vec2 line = 1.-smoothstep(vec2(.0085-soft),vec2(.0085+soft),g);
	return mix(cloth,ink,(line.x+line.y)*.30*(1.-smoothstep(.02,.05,pixel)));
}

// 두꺼운 커튼 한 폭. drop 은 천의 길이. 낮에 보이는 빛깔을 돌려주고 through 에 불을 켰을 때 비쳐 나오는 빛깔을 준다.
vec3 drape_cloth(float x,float down,float drop,float pitch,float key,vec3 dye,float kind,float detail,float pixel,out vec3 through) {
	float reach = max(.005,pixel);
	float h = drape_height(x,down,pitch,key);
	float slope = (drape_height(x+reach,down,pitch,key)-h)/reach*pitch*.32;
	slope = clamp(slope,-1.3,1.3);
	float turn = slope/sqrt(1.+slope*slope);
	// 접힌 만큼 무늬도 옆면에서 좁아진다.
	vec3 print = drape_print(dye,vec2(x*1.55+pitch*.42*h,down),kind,key,pixel);
	float hem = drop-down;
	float seam = 1.-smoothstep(.0015,.004+pixel,abs(hem-.062));
	float tape = 1.-smoothstep(.0015,.004+pixel,abs(down-.070));
	float light = mix(.34,1.10,smoothstep(-.05,.85,h))*(1.+.30*turn);
	light = mix(.86,light,detail);
	light *= 1.-.22*(seam+tape)*detail;
	// 겹친 단과 머리, 옆으로 선 주름은 불빛을 덜 지나게 한다.
	float pass = mix(1.,.40,abs(turn)*detail)*mix(.70,1.08,h);
	pass *= mix(.62,1.,smoothstep(.058,.066,hem))*mix(.66,1.,smoothstep(.066,.074,down));
	through = print*mix(vec3(1.),print/max(print.r,max(print.g,print.b)),.40)*pass;
	return print*light;
}

// 얇은 속커튼. rgb 는 빛깔, a 는 가린 몫이다. 실이 겹치는 옆면과 아래쪽 레이스 무늬에서 짙다.
vec4 drape_lace(float x,float down,float drop,float key,float detail,float pixel) {
	float pitch = mix(.052,.082,fract(key*1.9));
	float h = drape_height(x,down,pitch,key+17.);
	float slope = (drape_height(x+max(.004,pixel),down,pitch,key+17.)-h)/max(.004,pixel)*pitch*.32;
	float side = min(abs(slope),1.)*detail;
	float hem = drop-down;
	float soft = max(pixel,.0015);
	vec2 m = vec2(x*1.5+pitch*.4*h,hem);
	// 밑단 위 한 뼘에 놓인 꽃 레이스와 물결 끝단
	vec2 p = vec2(abs(fract(m.x/.09)-.5)*.09,hem-.115);
	float r = length(p);
	float a = atan(p.y,p.x);
	float motif = 1.-smoothstep(-soft,soft,abs(r-.027*(.8+.2*cos(a*6.)))-.0045);
	motif = max(motif,1.-smoothstep(-soft,soft,r-.008));
	motif = max(motif,1.-smoothstep(-soft,soft,abs(hem-.050-.012*cos(m.x*69.8))-.004));
	motif = max(motif,1.-smoothstep(-soft,soft,abs(hem-.182)-.003))*step(.30,fract(key*7.3));
	float net = .5+.5*drape_noise(m*vec2(430.,430.));
	float cover = .15+.24*side+.07*(1.-h)*detail+.34*motif*(1.-smoothstep(.012,.03,pixel))+.05*net*(1.-smoothstep(.001,.004,pixel));
	cover += .22*(1.-smoothstep(.018,.024,hem))+.20*(1.-smoothstep(.05,.056,down));
	return vec4(vec3(.70,.71,.69)*mix(.74,1.05,h),min(cover,.86));
}

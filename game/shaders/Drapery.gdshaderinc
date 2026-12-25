// 창에 건 천의 짜임과 무늬. PaneLife.gdshaderinc 의 pane_hash 를 쓴다. 그림 없이 셈하므로 집마다 천이 달라도 재질은 하나다.

float drape_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p-i;
	f *= f*(3.-2.*f);
	return mix(mix(pane_hash(i),pane_hash(i+vec2(1.,0.)),f.x),mix(pane_hash(i+vec2(0.,1.)),pane_hash(i+1.),f.x),f.y);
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

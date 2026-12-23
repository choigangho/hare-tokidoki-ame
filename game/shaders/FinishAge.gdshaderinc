// 세월의 흔적. 밟은 길은 반들해지고, 가장자리와 벽 밑에는 때와 이끼가 앉고, 거친 벽에는 빗물이 흐른 줄이 진다.
// 길바닥의 높이와 길 가장자리까지의 거리(안쪽 +, 바깥 -). tools/world/tread.py 가 만든다.
uniform sampler2D finish_tread : filter_linear, repeat_disable, hint_default_black;
uniform vec4 finish_ways = vec4(0.);

void finish_age(vec3 p,vec3 n,vec2 q,float coarse,float fade,inout vec3 albedo,inout float rough,inout float specular,inout float bite) {
	vec2 way = textureLod(finish_tread,(vec2(p.x,-p.z)-finish_ways.xy)*finish_ways.zw,0.).rg;
	float high = p.y-way.x;
	// 때의 가장자리를 잘게 부수는 알갱이. 멀면 밉맵이 알아서 고르게 만든다.
	float fleck = 4.5*(texture(finish_detail,q*1.55+.13).b-.5);
	float crumb = 4.5*(texture(finish_detail,mat2(vec2(.8,.6),vec2(-.6,.8))*q*.37+.57).b-.5);
	float broken = .5*fleck+.6*crumb;
	// 지붕 밑은 비가 닿지 않아 이끼와 물때가 없다. 처마 끝은 들쭉날쭉하게 흐린다.
	float sky = 1.;
	if (finish_area.z>0.) {
		vec2 at = p.xz+n.xz*.35+.9*(vec2(finish_noise(p.xz*1.9),finish_noise(p.zx*1.9+9.))-.5);
		sky = step(textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.,p.y+1.7);
	}
	if (n.y>.7) {
		if (abs(high)>.4 || finish_drain>.5) return;
		float blot = .6*finish_noise(p.xz*1.7)+.4*finish_noise(p.xz*5.3+3.);
		float mid = smoothstep(.10,.60,way.y+.40*(blot-.5)+.35*broken);
		// 넓은 마당과 큰길은 발길이 흩어져 가운데가 따로 닳지 않는다.
		float trod = fade*mid*(1.-smoothstep(2.,4.,way.y))*(.45+.55*smoothstep(.25,.7,blot));
		rough = mix(rough,rough*(.55+.25*clamp(broken+.5,0.,1.)),trod*coarse);
		specular = mix(specular,max(specular,.62),trod);
		bite = 1.-.6*trod;
		// 회색 보도는 닳아도 허옇게 뜨지 않게 하고, 까만 차도는 패인 자리의 때만큼 되돌려 전체 밝기를 지킨다.
		albedo *= 1.+.12*trod*mix(.5,1.,smoothstep(.05,.16,albedo.g));
		// 패인 자리에 남은 묵은 때
		float pit = fade*coarse*smoothstep(.10,.55,broken+.5*(blot-.5));
		albedo *= 1.-.26*pit;
		float grime = fade*(1.-mid)*smoothstep(-.1,.5,blot-.25+.8*broken)*mix(.35,1.,sky);
		albedo *= mix(vec3(1.),vec3(.50,.48,.43),grime);
		float moss = fade*(1.-smoothstep(.02,.30,way.y+.25*broken))*smoothstep(.50,.66,finish_noise(p.xz*3.1+20.)+.35*broken)*sky;
		albedo = mix(albedo,vec3(.075,.090,.040)*(1.+.8*fleck),moss*.80);
		rough = mix(rough,.97,max(grime,moss));
	} else if (n.y>-.2 && n.y<.6) {
		float broad = finish_noise(q*vec2(1.3,.9));
		float fine = finish_noise(q*vec2(6.,4.)+5.);
		float old = fade*coarse;
		// 밝게 칠한 벽은 덜 묵었고, 같은 때도 훨씬 도드라지므로 옅게 앉힌다.
		float stain = old*mix(1.,.20,smoothstep(.34,.56,dot(albedo,vec3(.333))));
		if (high>-.4 && high<1.3) {
			// 비 오는 날 튄 흙과 바닥에서 올라온 물기
			// 길 한가운데의 계단 앞면은 발에 채고 쓸려 가장자리보다 깨끗하다.
			float by = old*(1.-smoothstep(1.2,2.4,-way.y))*mix(1.,.45,smoothstep(.1,.8,way.y));
			float splash = by*(1.-smoothstep(.05,.50,high-.55*(broad-.5)-.20*(fine-.5)-.55*broken))*mix(.4,1.,sky);
			albedo *= mix(vec3(1.),vec3(.46,.42,.35),splash*.75);
			float moss = by*(1.-smoothstep(.0,.20,high-.3*(broad-.4)-.35*broken))*smoothstep(.45,.62,fine+.4*broken)*sky;
			albedo = mix(albedo,vec3(.075,.090,.040)*(1.+.8*fleck),moss*.65);
			rough = mix(rough,.96,splash);
		}
		// 오래된 시멘트와 회벽에 검게 앉은 때. 덩어리지고 알갱이가 거칠다.
		float soot = stain*mix(.5,1.,sky)*smoothstep(.05,.60,broken+1.1*(broad-.52)+.4*(fine-.5));
		albedo *= 1.-.34*soot;
		// 위에서 흘러내린 물때. 좁고 길며 줄마다 짙기와 길이가 다르다.
		float run = .55*finish_noise(q*vec2(8.,.35))+.45*finish_noise(q*vec2(26.,.8)+4.)+.25*broken;
		albedo *= 1.-stain*sky*.34*smoothstep(.52,.78,run)*smoothstep(.25,.6,broad);
	}
}

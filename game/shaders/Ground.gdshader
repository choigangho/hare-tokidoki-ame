shader_type spatial;
#include "res://shaders/IronCover.gdshaderinc"

uniform sampler2D surface_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D contact_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 contact_map;
uniform bool soil;
uniform sampler2D bedrock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 orchard_trail[11];
uniform vec2 chime_path[7];
uniform vec2 park_trail[20];
uniform vec2 station_path[11];
uniform vec2 tree_lane[16];
uniform vec2 net_path[10];
uniform vec2 meadow[17];
uniform vec2 ice_path[6];
uniform vec2 bank_path[12];
uniform vec2 park_rise[13];
uniform vec2 park_spur[9];
uniform vec4 slide_axis;
uniform vec2 market_walk_0[8];
uniform vec2 market_walk_1[16];
uniform vec2 market_walk_2[10];
uniform bool signed_margin;
uniform sampler2D earth_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_asphalt;
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weathering : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D trail : hint_default_black, filter_linear, repeat_disable;
// 서부 큰길에 까는 스캔 아스팔트의 색과 요철. 파일이 있는 컴퓨터에서만 켠다.
uniform bool has_scan;
uniform sampler2D scan_skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_dent : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// 상점가 앞 큰길에 까는 굵은 잔자갈 스캔. 역시 파일이 있을 때만 켠다.
uniform bool has_grit;
uniform sampler2D grit_skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_dent : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_sand;
uniform vec2 sand_west[15];
uniform vec2 sand_east[15];
uniform vec2 sand_garden[15];
varying vec2 ground_pos;
varying vec2 map_uv;
varying float upward;
varying vec2 bank_uv;
varying vec2 bank_profile;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	// F6 두 계단 사이의 흙이 빗물관 아래 돌 포장을 뚫지 않게 한다.
	if (soil && p.x>87.9 && p.x<90.1 && p.z< -71.9 && p.z> -74.1) {
		// N288 돌계단의 첫 참 아래로 지면 격자를 내린다.
		VERTEX.y -= max(0.,p.y-31.08);
	} else if (p.x>88.95 && p.x<95.85 && p.z< -72.37 && p.z> -78.65) {
		vec2 rel = p.xz-vec2(93.251,-74.317);
		float side = dot(rel,vec2(.768842,-.639439));
		float run = dot(rel,vec2(-.639439,-.768842));
		if (soil && side< -1.05 && side> -3.4 && run<3.4) {
			VERTEX.y -= max(0.,p.y-29.26-clamp(run*.185,0.,.5));
		} else if (side> -2.1 && side<1.67 && (soil || p.y<31.04)) {
			VERTEX.y -= max(0.,p.y-29.28-clamp(run*.60,0.,1.76));
		}
	}
	ground_pos = p.xz;
	map_uv = (vec2(p.x,-p.z)-contact_map.xy)*contact_map.zw;
	vec3 n = mat3(MODEL_MATRIX)*NORMAL;
	upward = smoothstep(0.3,0.85,n.y);
	bank_profile = vec2(p.y,smoothstep(.19,.79,abs(n.x)));
	bank_uv = vec2(abs(n.x)>abs(n.z) ? p.z : p.x,p.y);
}

float path_distance(vec2 point, vec2 a, vec2 b) {
	vec2 dir = b-a;
	float t = clamp(dot(point-a,dir)/dot(dir,dir),0.,1.);
	return length(point-(a+t*dir));
}

// 고리 안쪽이면 가장자리까지의 거리, 바깥이면 음수
float inside_court(vec2 p, vec2 ring[15]) {
	float rim = 99.;
	bool inside = false;
	for (int i=0;i<15;i++) {
		vec2 a = ring[i];
		vec2 b = ring[(i+1)%15];
		rim = min(rim,path_distance(p,a,b));
		if ((a.y>p.y)!=(b.y>p.y) && p.x<(b.x-a.x)*(p.y-a.y)/(b.y-a.y)+a.x) inside = !inside;
	}
	return inside ? rim : -rim;
}

void fragment() {
	float lift = 0.;
	float roughness = .87;
	vec4 contact = texture(contact_tex,map_uv);
	float occlusion = contact.r*upward;
	bool yard = abs(UV.y+128.)<.25;
	bool stair = abs(UV.y+256.)<.25;
	vec2 paving_uv = (yard || UV.y < -511.) ? ground_pos*.5 : UV;
	if (stair) {
		paving_uv = mix(bank_uv,ground_pos,step(.5,upward))*.74;
	}
	// 운동장처럼 넓은 풀밭에서도 같은 갈색 무늬가 줄지어 나타나지 않게 한다.
	vec3 field = vec3(1.);
	vec2 turf_uv = ground_pos*.59;
	if (soil) {
		vec2 skew = vec2(dot(ground_pos,vec2(.8,.6)),dot(ground_pos,vec2(-.6,.8)));
		vec2 bend = sin(.81*skew+sin(skew.yx*1.31));
		paving_uv += bend*.21;
		turf_uv = skew*.62+.15*bend.yx;
		float dry = texture(surface_tex,skew*.064+.018*bend).r;
		field = mix(vec3(.72,.86,.75),vec3(1.22,1.11,.96),smoothstep(.18,.57,dry));
	}
	vec3 base = texture(surface_tex,paving_uv).rgb*COLOR.rgb*1.35;
	// 낮은 단의 물때와 높은 옆벽의 빗물 자국. 젖은 자리는 골재가 진하게 보인다.
	if (stair) {
		float fleck = texture(cement_tex,paving_uv*3.17).g;
		vec2 runoff = mix(bank_uv*vec2(1.61,.24),ground_pos*.48,upward);
		float stain = texture(cement_tex,runoff).r;
		float depth = (1.-upward)*smoothstep(.04,.21,UV.x);
		float ochre = 1.-smoothstep(.18,.49,stain+.32*(fleck-.38));
		base *= (.56+fleck*1.27)*mix(vec3(1.),vec3(.69,.60,.51),ochre*.67);
		base *= 1.-depth*(.33+.24*ochre);
		float edges = smoothstep(.09,.91,contact.b+.91*(fleck-.31));
		base *= mix(vec3(1.),vec3(.62,.565,.51),edges*upward);
		roughness = .81+.12*edges;
	}
	// 보행이 잦은 가운데는 밝게 닳고, 포장 끝과 단 아래에는 모래와 물때가 남는다.
	if (!soil && !yard && UV.y > -511. && upward>.05) {
		vec2 skew = vec2(dot(ground_pos,vec2(.8,.6)),dot(ground_pos,vec2(-.6,.8)));
		float sand = texture(surface_tex,skew*2.17).g;
		float patch = texture(surface_tex,skew*.29).r;
		float grit = texture(surface_tex,skew*6.27).g;
		float speck = .45*(sand-.39)+.84*(patch-.39)+.31*(grit-.39);
		float dust = smoothstep(.05,.88,contact.b+speck*.85);
		float toe = (1.-contact.a)*.43;
		vec3 stone = base*vec3(.94,.965,1.01)*clamp(1.+speck,.67,1.27);
		stone *= mix(vec3(1.),vec3(.58,.515,.46),dust);
		stone *= 1.-toe;
		base = mix(base,stone,upward);
	}
	// N067 널담 옆 LN023. 닳은 시멘트 사이로 드러나는 잔돌과 단코의 깨진 자국.
	if (stair && ground_pos.y< -192.28 && ground_pos.y> -206.65 &&
			path_distance(ground_pos,vec2(168.1,-192.55),vec2(161.19,-205.31))<2.05) {
		vec2 cell = vec2(dot(paving_uv,vec2(.8,.6)),dot(paving_uv,vec2(-.6,.8)))*245.;
		float detail = 1.-smoothstep(.7,2.5,length(fwidth(cell)));
		cell += .36*sin(cell.yx*2.83);
		vec3 seed = fract(floor(cell.xyx)*vec3(.1031,.1030,.0973));
		seed += dot(seed,seed.yzx+33.33);
		float chip = fract((seed.x+seed.y)*seed.z);
		float grain = texture(cement_tex,paving_uv*1.83).g;
		float pits = texture(surface_tex,paving_uv*3.21).r;
		float aggregate = clamp(.95+3.3*(grain-.31)+1.7*(pits-.35),.42,1.58);
		// 참은 보행 자국과 접촉 그림자가 겹쳐도 골재가 묻히지 않게 한다.
		float grey = dot(base,vec3(.25,.65,.10));
		grey += .085*(1.-smoothstep(.0,.27,grey));
		occlusion *= .64;
		base = mix(base,grey*vec3(.68,.78,.84),.94)*aggregate;
		vec2 rock = paving_uv*96.;
		vec2 key = floor(rock+.32*sin(rock.yx*2.17));
		vec3 grit = fract(key.xyx*vec3(.1271,.3117,.1139));
		grit += dot(grit,grit.zxy+31.32);
		float pebble = fract((grit.x+grit.y)*grit.z);
		base *= .78+detail*(chip-.5)*.73+.46*(pebble-.5)*(1.-smoothstep(.6,1.9,length(fwidth(rock))));
		roughness = .95;
	}
	// 꽃집 뒷길의 타설 줄눈과 배수 점검구. 양쪽 골목의 벽 방향으로 줄눈을 돌린다.
	if (!soil && !yard && !stair && UV.y> -28. && UV.y< -18. && upward>.85 &&
			ground_pos.x>212. && ground_pos.x<231. && ground_pos.y< -33. && ground_pos.y> -44.8) {
		vec2 p = ground_pos-vec2(220.37,-36.69);
		float run = p.x< -2.7 ? dot(p,vec2(.694,.72)) : dot(p,vec2(.945,-.327));
		float seam = (fract((run+.86)/2.19)-.5)*2.19;
		float px = max(.001,length(fwidth(p)));
		float g = texture(weathering,ground_pos*.246).r;
		float grain = texture(asphalt,ground_pos*.64).r;
		float fade = 1.-smoothstep(.016,.085,px);
		base *= 1.-fade*(.44*iron_band(seam,.006,px)+.1*(1.-smoothstep(.012,.074,abs(seam))));
		if(dot(p,p)<.32) base = iron_cover(base,p,px,grain,g,roughness);
	}
	// 차도만 UV.y에 -512를 기록한다. UV.x는 포장 경계까지의 실제 거리(m).
	if (has_asphalt && UV.y < -511.) {
		vec2 rotated = vec2(dot(ground_pos,vec2(.8,.6)),dot(ground_pos,vec2(-.6,.8)));
		float grain = texture(asphalt,ground_pos*.64).r;
		float wear = texture(weathering,rotated*.128).r;
		float mottling = texture(surface_tex,rotated*.27).g;
		float shoulder = 1.-smoothstep(.02,.57,UV.x+.51*(grain-.19)+.55*(mottling-.38));
		// 선로 위 주차장 앞은 옛 길가가 찻길 가운데로 들어와 흙먼지 띠가 어울리지 않는다(N223·N238).
		if (ground_pos.x>222. && ground_pos.x<250. && ground_pos.y> -113. && ground_pos.y< -94.) shoulder *= .12;
		// 길게 갈라진 자리와 새로 메운 골재. 원거리에서 작은 돌의 대비만 낮춘다.
		float px = max(.0005,length(fwidth(ground_pos)));
		float film = smoothstep(.016,.053,wear);
		float aggregate = texture(asphalt,rotated*.31).r;
		float fracture = texture(weathering,ground_pos*.249+.025*mottling).r;
		float pits = 1.-smoothstep(.009,.024,fracture+.036*(aggregate-.19));
		float dust = smoothstep(.44,.55,mottling+.24*(grain-.19));
		float fade = 1.-smoothstep(.018,.085,px);
		float tone = .54+grain*2.7+aggregate*1.28+film*.48;
		base = vec3(.053,.056,.061)*tone*(1.-.38*pits);
		base *= 1.+fade*1.2*(grain-.19);
		base = mix(base,vec3(.128,.104,.08)*(.44+grain+film*.7),shoulder*.81);
		base *= mix(vec3(1.),vec3(1.18,1.09,.98),dust*.72);
		// 볕을 받아도 거리 사진처럼 어두운 회색에 머물고, 그늘에서도 새까맣게 뭉치지 않게 조금 띄운다.
		base *= vec3(.32,.35,.38);
		lift = .45;
		roughness = .78+.14*dust+.06*pits;
		// N344~N370 과 큰 건널목 둘레(N312·N319). 사진처럼 골재가 드러난 옅은 회색이고, 결은 스캔에서 가져온다.
		if (has_scan) {
			float west = smoothstep(-15.,-8.,ground_pos.x)*(1.-smoothstep(174.,188.,ground_pos.x))*smoothstep(-68.,-62.,ground_pos.y)*(1.-smoothstep(-12.,-8.,ground_pos.y));
			float cross_road = 1.-smoothstep(24.,36.,distance(ground_pos,vec2(196.,-49.)));
			// 정류장에서 역 앞 모퉁이까지(N371~N384)
			float shore_road = (1.-smoothstep(9.,12.,path_distance(ground_pos,vec2(178.,-22.),vec2(150.,7.))))*smoothstep(146.,152.,ground_pos.x-.4*ground_pos.y);
			float zone = max(max(west,cross_road),shore_road);
			if (zone>0.) {
				// 2 m 그림을 방향과 크기를 달리해 두 번 겹쳐 되풀이를 지운다.
				vec2 ua = ground_pos/2.;
				vec2 ub = rotated/2.7+.37;
				float pick = smoothstep(.42,.58,mottling+.9*(wear-.2)+.12);
				vec3 tex = mix(texture(scan_skin,ua).rgb,texture(scan_skin,ub).rgb,pick);
				vec2 da = texture(scan_dent,ua).xy*2.-1.;
				vec2 db = texture(scan_dent,ub).xy*2.-1.;
				db = mat2(vec2(.8,.6),vec2(-.6,.8))*db;
				vec2 slope = mix(da,db,pick)*vec2(1.,-1.);
				vec3 stone = tex/vec3(.143,.132,.122);
				vec3 worn = vec3(.034,.038,.043)*max(vec3(.10),mix(vec3(1.),vec3(dot(stone,vec3(.333)))*.7+stone*.3,has_grit ? .75 : 1.9));
				// 드러난 밝은 잔돌. 상점가 앞과 같은 굵은 잔자갈 스캔에서 알갱이의 밝기만 가져온다.
				if (has_grit) {
					vec2 ga = ground_pos/1.5;
					vec2 gb = rotated/1.9+.37;
					float pebble = dot(mix(texture(grit_skin,ga).rgb,texture(grit_skin,gb).rgb,pick),vec3(3.19));
					worn *= max(.16,1.+1.25*(pebble-1.));
					vec2 ea = texture(grit_dent,ga).xy*2.-1.;
					vec2 eb = mat2(vec2(.8,.6),vec2(-.6,.8))*(texture(grit_dent,gb).xy*2.-1.);
					slope = slope*.35+mix(ea,eb,pick)*vec2(1.,-1.)*.45;
				}
				// 건널목 앞 큰길은 새로 깐 지 얼마 안 돼 더 짙다.
				worn *= (.74+.42*film+.85*(mottling-.36))*mix(vec3(1.),vec3(.66,.72,.79),cross_road);
				worn = mix(worn,vec3(.128,.104,.08)*(.5+grain),shoulder*.55);
				base = mix(base,max(worn,vec3(.012)),zone);
				lift = mix(lift,.12,zone);
				roughness = mix(roughness,.90,zone);
				NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xyz*1.25*zone*upward);
			}
		}
		// 상점가 앞에서 육교 동쪽까지의 큰길(N297~N226). 밝기는 그대로 두고, 뿌연 얼룩 대신 잔 골재의 결을 보인다.
		if (has_grit && ground_pos.x>232. && ground_pos.x<302. && ground_pos.y< -64.) {
			float far = min(path_distance(ground_pos,vec2(242.3,-79.1),vec2(262.,-93.5)),path_distance(ground_pos,vec2(262.,-93.5),vec2(294.8,-114.1)));
			float zone = (1.-smoothstep(9.,12.,far))*(1.-smoothstep(290.,300.,ground_pos.x))*smoothstep(234.,242.,ground_pos.x);
			if (zone>0.) {
				float pick = smoothstep(.42,.58,mottling+.9*(wear-.2)+.12);
				vec2 ua = ground_pos/1.7;
				vec2 ub = rotated/2.1+.37;
				float stone = dot(mix(texture(grit_skin,ua).rgb,texture(grit_skin,ub).rgb,pick),vec3(3.19));
				vec2 da = texture(grit_dent,ua).xy*2.-1.;
				vec2 db = mat2(vec2(.8,.6),vec2(-.6,.8))*(texture(grit_dent,ub).xy*2.-1.);
				vec2 slope = mix(da,db,pick)*vec2(1.,-1.);
				vec3 even = vec3(.0275,.0317,.0376)*max(.12,1.+1.05*(stone-1.))*(.92+.16*film);
				base = mix(base,even,zone*(1.-.75*shoulder));
				roughness = mix(roughness,.90,zone);
				NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xyz*.6*zone*upward);
			}
		}
		// 항구 삼거리에서 집 사이로 내려가는 급경사. 콘크리트의 둥근 미끄럼 방지 홈.
		vec2 delta = ground_pos-vec2(47.16,-95.03);
		vec2 lane = vec2(dot(delta,vec2(.771,.637)),dot(delta,vec2(-.637,.771)));
		if (lane.y>4.25 && lane.y<26.53 && abs(lane.x)<1.55) {
			vec2 course = vec2(lane.x,(lane.y-4.25)*1.08);
			float row = floor(course.y/.213);
			vec2 cell = fract(course/vec2(.246,.213)+vec2(.5*mod(row,2.),0.))-.5;
			vec2 d = cell*vec2(.246,.213);
			float radius = length(d);
			float cut = abs(radius-.067);
			float groove = 1.-smoothstep(.004,.008+px*.54,cut);
			float rim = 1.-smoothstep(.002,.004+px*.48,abs(cut-.009));
			float side = dot(d,vec2(-.56,.83))/.068;
			float relief = rim*.124+groove*(-.42+.23*side*sign(radius-.067));
			float joint = abs(fract(course.y/2.982+.5)-.5)*2.982;
			float border = min(1.17-abs(lane.x),joint-.051);
			float close = 1.-smoothstep(.009,.049,px);
			float tone_shift = .78+.44*grain+.76*(mottling-.36)+.42*(aggregate-.23);
			tone_shift *= .87+.19*film-.23*pits;
			tone_shift *= .96+.08*sin(floor(course.y/2.982)*3.78);
			tone_shift += close*relief*smoothstep(.0,.036,border);
			tone_shift -= .36*(1.-smoothstep(.003,.008+px,joint))*fade;
			base = mix(base,vec3(.213,.204,.184)*tone_shift,.78-.34*shoulder);
			lift *= .22+.34*shoulder;
		}
		// 빵집 앞과 선로 옆길의 설비 위치는 연출 좌표다.
		vec2 lid = ground_pos-vec2(249.783,-68.846);
		if (ground_pos.x<232.) lid = ground_pos-vec2(224.061,-63.286);
		// 사진관에서 건널목으로. 차도를 비스듬히 가로지르는 배관 보수선과 두 점검구.
		if (ground_pos.x<193. && ground_pos.y> -76. && ground_pos.y< -45.) {
			lid = ground_pos-(ground_pos.x<176. ? vec2(166.13,-58.13) : vec2(183.36,-66.48));
			vec2 rel = ground_pos-vec2(166.13,-58.13);
			vec2 along = vec2(.8999,-.4361);
			float run = dot(rel,along);
			float side = dot(rel,vec2(-along.y,along.x));
			float strip = max(abs(side)-.26,abs(run-9.57)-9.56);
			strip += .13*(grain-.19)+.048*(mottling-.38);
			float seal = iron_band(strip,.011,px);
			float infill = 1.-smoothstep(-px,px,strip);
			base *= 1.-.19*infill-.38*seal*fade;
			roughness -= .07*infill;
		}
		if (ground_pos.y< -84.) lid = ground_pos-vec2(258.114,-94.879);
		if (ground_pos.x>273.) lid = ground_pos-vec2(281.431,-103.208);
		if (dot(lid,lid)<.32) {
			base = iron_cover(base,lid,px,grain,wear,roughness);
		}
		// 육교 북쪽 광장. 화강석 네모돌을 엇갈려 깔고 가운데에 큰 돌판 띠를 놓는다(plaza.py와 같은 축).
		if (UV.y < -600.) {
			lift = 0.;
			vec2 rel = ground_pos-vec2(249.33,-112.91);
			vec2 p = vec2(dot(rel,vec2(.7988,-.6016)),dot(rel,vec2(-.6016,-.7988)));
			bool band = p.x>-.10 && p.x<1.66 && p.y>2.45;
			bool mat = abs(p.x-.77)<.93 && p.y>.12 && p.y<1.98;
			vec2 unit = band ? vec2(.352,.40) : (mat ? vec2(.465,.465) : vec2(.236,.121));
			vec2 q = p-(band ? vec2(-.10,2.45) : (mat ? vec2(-.16,.12) : vec2(0.)));
			float row = floor(q.y/unit.y);
			if (band) q.y += .2*mod(floor(q.x/unit.x),2.);
			else if (!mat) q.x += unit.x*(.5*mod(row,2.)+.10*sin(row*2.4));
			row = floor(q.y/unit.y);
			vec2 id = vec2(floor(q.x/unit.x),row);
			vec2 cell = (fract(q/unit)-.5)*unit;
			float r0 = fract(sin(dot(id,vec2(12.99,78.23)))*43758.5);
			float r1 = fract(sin(dot(id,vec2(39.35,11.14)))*24634.6);
			bool large = band || mat;
			vec2 gap = unit*.5-abs(cell)-(large ? .003 : .006+.003*r1);
			gap += (large ? .001 : .007)*(texture(asphalt,ground_pos*2.7).r-.19);
			float inner = min(gap.x,gap.y);
			float joint = 1.-smoothstep(-px*.5,.004+px*.5,inner);
			float speck = texture(asphalt,ground_pos*1.9).r-.19;
			vec3 stone = mix(vec3(.236,.240,.246),vec3(.264,.254,.244),smoothstep(.45,.9,r0));
			stone = mix(stone,vec3(.190,.191,.194),step(.80,r1));
			stone *= .87+.24*fract(r1*7.3+r0);
			// 사진(N189)의 돌은 옅은 모래빛이 돈다.
			stone *= vec3(.95,.905,.84);
			if (large) stone = vec3(.322,.324,.322)*(.93+.12*r1);
			stone *= 1.+fade*(large ? .7 : 1.5)*speck;
			stone *= .80+.20*film+.5*(mottling-.36);
			base = mix(stone,(large ? vec3(.12,.12,.12) : vec3(.050,.050,.050))*(.8+speck),joint*(large ? .75 : .88));
			// 모서리가 닳은 네모돌의 볼록한 윗면
			vec2 lean = sign(cell)*(1.-smoothstep(vec2(0.),vec2(large ? .008 : .026),gap));
			vec2 tip = (lean.x*vec2(.7988,-.6016)+lean.y*vec2(-.6016,-.7988))*(large ? .16 : .42);
			tip += (vec2(r0,r1)-.5)*(large ? .01 : .07);
			NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(tip.x,0.,tip.y,0.)).xyz*upward*(1.-smoothstep(.01,.05,px)));
			roughness = .80+.12*joint;
		}
	}
	// 마당과 돌담 윗면. 집터 안으로 갈수록 굵은 흙에서 골재가 드러난 콘크리트로 바뀐다.
	if (yard) {
		vec3 rough = texture(earth_tex,ground_pos*.59).rgb;
		float grain = texture(earth_tex,ground_pos*1.73).g;
		float grit = texture(surface_tex,ground_pos*4.3).g;
		float margin = (contact.g-.5)*1.36;
		float broken = margin+.59*(rough.g-.28)+.31*(grain-.28)+.16*(grit-.38);
		float earth = 1.-smoothstep(.065,.43,broken);
		float footing = smoothstep(.15,.66,contact.r+.26*(grain-.24));
		vec3 cement = base*vec3(1.24,1.18,1.09)*clamp(.65+.64*grit+.49*grain,.63,1.32);
		cement *= mix(vec3(1.),vec3(.55,.49,.44),footing);
		vec3 grit_color = vec3(.34,.237,.139)*(rough+.22)*(.77+grain);
		// 집터 경계에 흙을 남기고 마을 바깥의 독립된 돌담 갓은 유지한다.
		base = mix(cement,grit_color,earth*smoothstep(.01,.27,contact.g)*upward);
	}
	if (soil) {
		// 급한 비탈은 위에서 투영한 흙 무늬가 늘어지므로 옆면의 높이를 쓴다.
		if (upward < .999) {
			// 경사가 급해질수록 빗물에 씻긴 흙과 돌이 드러난다. 두 방향을 섞어 모서리의 늘어짐을 줄인다.
			vec2 east = vec2(ground_pos.x,bank_profile.x);
			vec2 south = vec2(ground_pos.y,bank_profile.x);
			float turn = bank_profile.y;
			vec3 rock = mix(texture(bedrock,east*.67).rgb,texture(bedrock,south*.67).rgb,turn);
			vec2 sweep = vec2(dot(ground_pos,vec2(.74,.67)),bank_profile.x);
			float wash = texture(bedrock,sweep*vec2(.33,.083)).r;
			float crack = texture(bedrock,sweep*1.87).g;
			float bare = smoothstep(.105,.21,wash+.44*rock.r+.29*crack-.13*upward);
			vec3 bank = texture(surface_tex,bank_uv*.67).rgb*COLOR.rgb*1.27;
			bank *= clamp(.47+3.1*rock.g+1.59*crack,.54,1.3);
			vec3 shale = vec3(.155,.125,.094)*(.15+rock*4.1+crack*2.7);
			base = mix(mix(bank,shale,bare*.89),base,upward);
		}
		vec3 rough = texture(surface_tex,turf_uv).rgb;
		base = mix(base,rough*COLOR.rgb*1.36,.46*upward)*mix(vec3(1.),field,upward);
		float noise = dot(rough,vec3(0.33));
		float pad = signed_margin ? min(1.,2.*contact.g) : contact.g;
		float edge = smoothstep(0.34,0.96,pad+clamp(noise-0.23,-0.16,0.23)*1.8);
		vec3 grit = texture(surface_tex,ground_pos*1.73).rgb;
		vec3 dirt = vec3(0.34,0.237,0.139)*(rough+0.22)*(.77+grit.g);
		base = mix(base,dirt,edge*upward*0.88);
		// 실제 보행선에 맞춘 흙길. 양옆은 풀과 자갈이 들쭉날쭉하게 남는다.
		vec2 extent = vec2(textureSize(trail,0))*.125;
		vec2 at = (vec2(ground_pos.x,-ground_pos.y)-vec2(310.-extent.x,100.)+.0625)/extent;
		float worn = texture(trail,at).r;
		if (ground_pos.x>65. && ground_pos.x<91. && ground_pos.y< -146. && ground_pos.y> -161.) {
			vec2 p = ground_pos+.074*sin(ground_pos.yx*2.45);
			float width = 2.;
			for(int i=1;i<11;i++){
				width = min(width,path_distance(p,orchard_trail[i-1],orchard_trail[i]));
			}
			worn = max(worn,.95*(1.-smoothstep(.18,.85,width+.43*(noise-.27))));
			// 동쪽 난간에서 걷어낸 풀의 옛 그림자.
			occlusion *= smoothstep(.4,.9,width);
		}
		// 역 남쪽 꽃집 앞에서 열차를 따라 동쪽 녹나무 밑으로.
		if (ground_pos.x>95. && ground_pos.x<134. && ground_pos.y> -3. && ground_pos.y<25.) {
			vec2 p = ground_pos+.075*sin(ground_pos.yx*2.91);
			float walk = path_distance(p,vec2(99.7,20.35),vec2(106.4,20.64));
			walk = min(walk,path_distance(p,vec2(106.4,20.64),vec2(109.1,18.73)));
			walk = min(walk,path_distance(p,vec2(109.1,18.73),vec2(111.7,14.84)));
			walk = min(walk,path_distance(p,vec2(111.7,14.84),vec2(119.2,10.61)));
			walk = min(walk,path_distance(p,vec2(119.2,10.61),vec2(123.,6.25)));
			walk = min(walk,path_distance(p,vec2(123.,6.25),vec2(125.3,3.26)));
			walk = min(walk,path_distance(p,vec2(125.3,3.26),station_path[0]));
			float front = length(vec2(max(0.,abs(p.x-106.18)-2.),p.y-21.65));
			float flow = min(walk,front);
			worn = max(worn,(1.-smoothstep(.46,1.22,flow+.46*(noise-.27)))*(1.-smoothstep(131.,133.,p.x)));
			occlusion = max(occlusion,.72*(1.-smoothstep(.0,.43,length(max(abs(p-vec2(106.18,24.4))-vec2(2.51,1.98),vec2(0.))))));
		}
		if (ground_pos.x>129. && ground_pos.x<174. && ground_pos.y<3. && ground_pos.y> -30.) {
			vec2 p = ground_pos+.078*sin(ground_pos.yx*2.14)+.054*sin(ground_pos.yx*.77);
			float d = 20.;
			for (int i=1; i<11; i++) {
				d = min(d,path_distance(p,station_path[i-1],station_path[i]));
			}
			// N371·N354. 풀이 반쯤 남은 옅은 발자국 길이다.
			worn = max(worn,.52*(1.-smoothstep(.20,1.05,d+.54*(noise-.27))));
		}
		// 서쪽 공원 입구에서 녹나무까지, 그네 앞에서 옆길로 나가는 지름길.
		if (ground_pos.x> -24. && ground_pos.x<1. && ground_pos.y> -20. && ground_pos.y<8.) {
			vec2 p = ground_pos+.047*sin(ground_pos.yx*3.1)+.095*sin(ground_pos.yx*.93);
			float walk = path_distance(p,vec2(-4.18,-18.),vec2(-4.18,-13.));
			walk = min(walk,path_distance(p,vec2(-4.18,-13.),vec2(-6.8,-6.)));
			walk = min(walk,path_distance(p,vec2(-6.8,-6.),vec2(-6.,4.)));
			walk = min(walk,path_distance(p,vec2(-6.8,-6.),vec2(-14.,-5.)));
			walk = min(walk,path_distance(p,vec2(-14.,-5.),vec2(-21.,-5.8)));
			float swing = length(vec2(max(abs(p.x+11.)-1.18,0.),p.y+8.));
			float bench = length(vec2(max(abs(p.x+6.)-.86,0.),p.y-4.48));
			float wear = min(walk,min(swing-1.54,bench-.36))+.53*(noise-.27);
			worn = max(worn,.94*(1.-smoothstep(.27,1.24,wear)));
		}
		if (ground_pos.x> -7.5 && ground_pos.x<16. && ground_pos.y>2. && ground_pos.y<8.) {
			vec2 p = ground_pos+.041*sin(ground_pos.yx*2.7)+.081*sin(ground_pos.yx*.97);
			float d = 20.;
			for (int i=1; i<7; i++) {
				d = min(d,path_distance(p,chime_path[i-1],chime_path[i]));
			}
			worn = max(worn,.88*(1.-smoothstep(.23,1.12,d+.61*(noise-.27))));
		}
		// 수돗가와 승강장을 잇는 길은 벤치 앞에서 넓어진다.
		if (ground_pos.x> -18. && ground_pos.x<57. && ground_pos.y> -3. && ground_pos.y<26.) {
			vec2 p = ground_pos+.054*sin(ground_pos.yx*2.1)+.086*sin(ground_pos.yx*.94);
			float d = path_distance(p,vec2(-5.66,24.4),vec2(-4.36,22.26));
			for (int i=1; i<20; i++) {
				d = min(d,path_distance(p,park_trail[i-1],park_trail[i]));
			}
			d = min(d,path_distance(p,park_trail[19],vec2(51.58,1.38)));
			d = min(d,path_distance(p,vec2(51.58,1.38),vec2(54.14,0.)));
			d = min(d,path_distance(p,vec2(54.14,0.),vec2(55.37,-1.27)));
			float fade = smoothstep(-2.65,-1.5,p.y);
			worn = max(worn,.88*fade*(1.-smoothstep(.22,1.01,d+.66*(noise-.27))));
		}
		if (ground_pos.x>50. && ground_pos.x<56. && ground_pos.y< -5. && ground_pos.y> -19.) {
			vec2 p = ground_pos+.07*sin(ground_pos.yx*1.23);
			float d = path_distance(p,vec2(53.09,-6.54),vec2(52.93,-11.35));
			d = min(d,path_distance(p,vec2(52.93,-11.35),vec2(53.51,-16.39)));
			worn = max(worn,.86*(1.-smoothstep(.25,1.04,d+.57*(noise-.27))));
		}
		// 교정 화단 사이와 백엽상 앞에서 두 갈래로 갈라지는 발자국.
		vec2 garden = ground_pos-vec2(188.,-182.);
		if (abs(garden.x)<8. && garden.y> -5. && garden.y<30.) {
			vec2 p = garden+.059*sin(1.46*garden.yx)+.036*sin(4.43*garden.yx);
			vec2 q = abs(p);
			float aisle = length(vec2(max(q.x-4.8,0.),q.y));
			float ends = length(vec2(abs(q.x-3.54),max(q.y-2.38,0.)));
			float beds = length(vec2(max(q.x-3.54,0.),abs(q.y-2.38)));
			float walk = min(aisle-.14,min(ends,beds));
			float to_bench = abs(p.x-.32*sin(p.y*.81))+.5*max(0.,abs(p.y-5.)-2.68);
			float seat = length(vec2(max(q.x-.96,0.),p.y-8.02));
			float visit = length(vec2(max(abs(p.x-4.34)-.78,0.),p.y+1.06));
			float foot = min(min(seat,visit),max(to_bench,0.));
			float line = .81*(1.-smoothstep(.08,.73,walk));
			float side = .69*(1.-smoothstep(.04,.79,foot));
			// 서쪽 내리막에서 녹나무 오른편을 지나 화단으로. 벤치 앞에서 샛길이 합류한다.
			float entry = path_distance(p,vec2(-4.6,29.),vec2(.85,23.5));
			entry = min(entry,path_distance(p,vec2(.85,23.5),vec2(1.45,17.)));
			entry = min(entry,path_distance(p,vec2(1.45,17.),vec2(2.73,11.)));
			entry = min(entry,path_distance(p,vec2(2.73,11.),vec2(3.54,2.38)));
			entry = min(entry,path_distance(p,vec2(2.94,8.7),vec2(.64,7.9)));
			float trail_wear = .77*(1.-smoothstep(.12,.92,entry+.12*sin(p.y*1.26)));
			worn = max(worn,max(trail_wear,max(line,side)));
		}
		// 서쪽 관찰원에서 운동장을 지나 그늘 벤치와 계단 끝으로 이어지는 샛길.
		if (ground_pos.x>187. && ground_pos.x<225. && ground_pos.y> -171. && ground_pos.y< -157.) {
			vec2 p = ground_pos*vec2(1.,-1.)+.056*sin(ground_pos.yx*2.7);
			float lane = path_distance(p,vec2(189.3,163.8),vec2(196.,165.1));
			lane = min(lane,path_distance(p,vec2(196.,165.1),vec2(205.8,164.8)));
			lane = min(lane,path_distance(p,vec2(205.8,164.8),vec2(213.5,162.46)));
			lane = min(lane,path_distance(p,vec2(213.5,162.46),vec2(218.63,162.46)));
			lane = min(lane,path_distance(p,vec2(218.63,162.46),vec2(222.45,160.52)));
			float sand = length(vec2(max(0.,abs(p.x-200.82)-2.64),p.y-162.15));
			float shade = length(vec2(max(0.,abs(p.x-216.15)-.78),p.y-164.1));
			float tracks = .83*(1.-smoothstep(.18,1.21,lane+.41*(noise-.23)));
			worn = max(worn,max(tracks,.93*(1.-smoothstep(.69,1.94,min(sand,shade)))));
		}
		if (ground_pos.x>229. && ground_pos.x<256. && ground_pos.y> -57. && ground_pos.y< -26.) {
			vec2 scuff = ground_pos+.09*sin(ground_pos.yx*2.1)+.045*cos(ground_pos*.93);
			float track = 3.;
			for (int i=1;i<16;i++) {
				track = min(track,path_distance(scuff,tree_lane[i-1],tree_lane[i]));
			}
			float margin = track+.54*(noise-.27)+.046*sin(ground_pos.y*4.7);
			worn = max(worn,.87*(1.-smoothstep(.06,.66,margin)));
		}
		if (ground_pos.x>253. && ground_pos.x<267. && ground_pos.y> -30. && ground_pos.y< -11.) {
			vec2 scuff = ground_pos+.085*sin(ground_pos.yx*2.1)+.056*cos(ground_pos*.93);
			float track = 3.;
			for (int i=1;i<12;i++) {
				track = min(track,path_distance(scuff,bank_path[i-1],bank_path[i]));
			}
			float margin = track+.54*(noise-.27)+.046*sin(ground_pos.y*4.7);
			worn = max(worn,.89*(1.-smoothstep(.12,.77,margin)));
		}
		// 아침 시장에서 해안도로를 건너 녹나무 사이로 난 흙길.
		if (ground_pos.x>218. && ground_pos.x<266. && ground_pos.y> -38. && ground_pos.y<16.) {
			vec2 scuff = ground_pos+.08*sin(ground_pos.yx*1.85)+.05*cos(ground_pos*3.);
			float track = 3.;
			if(ground_pos.x<226.){
				for(int i=1;i<16;i++) track=min(track,path_distance(scuff,market_walk_1[i-1],market_walk_1[i]));
			}else if(ground_pos.y>0.){
				for(int i=1;i<8;i++) track=min(track,path_distance(scuff,market_walk_0[i-1],market_walk_0[i]));
			}else{
				for(int i=1;i<10;i++) track=min(track,path_distance(scuff,market_walk_2[i-1],market_walk_2[i]));
			}
			float margin = track+.56*(noise-.27)+.048*sin(ground_pos.y*4.7);
			worn = max(worn,.91*(1.-smoothstep(.15,.82,margin)));
		}
		// 시장 북쪽의 공터. 미끄럼틀 출구와 계단 밑은 풀이 닳아 흙이 드러난다.
		if(ground_pos.x>219. && ground_pos.x<246. && ground_pos.y<1. && ground_pos.y> -27. && slide_axis.x>0.){
			vec2 p = ground_pos+.078*sin(ground_pos.yx*1.9)+.043*cos(ground_pos*3.1);
			float track = 4.;
			if(p.x<234.) for(int i=1;i<13;i++) track=min(track,path_distance(p,park_rise[i-1],park_rise[i]));
			if(p.x>231.) for(int i=1;i<9;i++) track=min(track,path_distance(p,park_spur[i-1],park_spur[i]));
			float edge = track+.62*(noise-.28)+.051*sin(p.y*3.1);
			worn = max(worn,.86*(1.-smoothstep(.16,.84,edge)));
			vec2 s = slide_axis.xy;
			vec2 d = slide_axis.zw;
			float dust = path_distance(p,s-1.86*d,s+4.04*d)+.68*(noise-.24);
			worn = max(worn,.91*(1.-smoothstep(.52,1.44,dust)));
		}
		// 그물길에서 시장까지 풀밭을 가로질러 난 길과 얼음 가게 앞의 지름길.
		if(ground_pos.x>192. && ground_pos.x<244. && ground_pos.y>4. && ground_pos.y<21.){
			vec2 p = ground_pos+.084*sin(ground_pos.yx*1.9)+.057*cos(ground_pos*3.1);
			float track = 3.;
			for(int i=1;i<17;i++) track=min(track,path_distance(p,meadow[i-1],meadow[i]));
			if(abs(p.x-211.)<2.){
				for(int i=1;i<6;i++) track=min(track,.14+path_distance(p,ice_path[i-1],ice_path[i]));
			}
			float margin = track+.54*(noise-.27)+.061*sin(p.x*2.7+p.y);
			worn = max(worn,.93*(1.-smoothstep(.19,.91,margin)));
		}
		// 길에서 나무 사이로 돌아 벤치 앞에서 넓어지는 발자국.
		if(ground_pos.x>190. && ground_pos.x<199. && ground_pos.y>10. && ground_pos.y<24.){
			vec2 p = ground_pos+.08*sin(ground_pos.yx*1.9);
			float track = path_distance(p,net_path[9],vec2(192.8,16.34));
			track = min(track,path_distance(p,vec2(192.8,16.34),vec2(194.03,21.15)));
			track = min(track,path_distance(p,vec2(194.03,21.15),vec2(196.44,21.01))-.23);
			worn = max(worn,.86*(1.-smoothstep(.13,.94,track+.55*(noise-.27))));
		}
		// 해안도로에서 건조대 옆을 지나 창고 골목으로 들어오는 길.
		if(ground_pos.x>186. && ground_pos.x<194. && ground_pos.y> -5. && ground_pos.y<13.){
			vec2 p = ground_pos+.082*sin(ground_pos.yx*1.9)+.049*cos(ground_pos*3.24);
			float track = 4.;
			for(int i=1;i<10;i++) track=min(track,path_distance(p,net_path[i-1],net_path[i]));
			float edge = track+.45*(noise-.26)+.05*sin(ground_pos.y*3.1);
			worn = max(worn,.96*(1.-smoothstep(.28,1.06,edge)));
		}
		// 창고 처마를 지난 뒤 녹나무 그늘로 합쳐지는 길.
		if(ground_pos.x>211. && ground_pos.x<223. && ground_pos.y< -17. && ground_pos.y> -23.){
			vec2 p = ground_pos+.072*sin(ground_pos.yx*1.74)+.034*cos(ground_pos*3.3);
			vec2 bend = vec2(217.12,-20.81);
			float dist = min(path_distance(p,vec2(212.2,-19.26),bend),
				path_distance(p,bend,vec2(220.95,-21.2)));
			worn = max(worn,.88*(1.-smoothstep(.16,.73,dist+.51*(noise-.27))));
		}
		// 수국집 샛길에서 키 큰 관목을 비켜 시장의 녹나무 길로 이어진다.
		if(ground_pos.x>211. && ground_pos.x<222. && ground_pos.y< -20. && ground_pos.y> -26.5){
			vec2 p = ground_pos+.073*sin(ground_pos.yx*2.16)+.041*cos(ground_pos*3.);
			vec2 bend = vec2(216.25,-24.02);
			float dist = min(path_distance(p,vec2(212.67,-22.64),bend),
				path_distance(p,bend,vec2(218.74,-25.18)));
			dist = min(dist,path_distance(p,vec2(218.74,-25.18),vec2(220.33,-24.94)));
			worn = max(worn,.96*(1.-smoothstep(.19,.87,dist+.52*(noise-.27))));
		}
		// 꽃집 뒤 콘크리트에서 공동주택 뒤뜰의 녹나무 길로 합류한다.
		if(ground_pos.x>229. && ground_pos.x<237. && ground_pos.y< -39. && ground_pos.y> -44.){
			vec2 scuff = ground_pos+.081*sin(ground_pos.yx*1.86)+.043*cos(ground_pos*3.);
			vec2 bend = vec2(232.54,-41.11);
			float track = min(path_distance(scuff,vec2(230.08,-40.65),bend),
				path_distance(scuff,bend,vec2(235.3,-42.27)));
			worn = max(worn,.91*(1.-smoothstep(.13,.84,track+.5*(noise-.27))));
		}
		// LN119에서 과수원 쪽으로 갈라지는 좁은 흙길.
		vec2 farm = ground_pos-vec2(142.65,-112.63);
		if (dot(farm,farm)<110.) {
			float along = dot(farm,vec2(.731,-.682));
			float across = dot(farm,vec2(.682,.731));
			float wander = .065*sin(2.2*along)+.041*sin(4.5*along);
			float margin = abs(across+wander)+.05*sin(8.5*along)+.24*(noise-.3);
			float band = smoothstep(-.12,.38,along)*(1.-smoothstep(9.15,9.91,along));
			worn = max(worn,band*.82*(1.-smoothstep(.06,.56,margin)));
		}
		// 교실 앞 수돗가로 모이는 길은 녹나무 서쪽에서 갈라진다.
		vec2 sink = ground_pos-vec2(202.0695,-199.8472);
		if (dot(sink,sink)<181.) {
			vec2 p = vec2(dot(sink,vec2(.921308,-.388833)),dot(sink,vec2(.388833,.921308)));
			float pad_dist = length(vec2(max(0.,abs(p.x)-1.96),p.y-2.15));
			float flow = min(path_distance(p,vec2(-1.51,2.23),vec2(-7.7,7.35)),
				path_distance(p,vec2(.66,2.32),vec2(4.73,11.28)));
			float fade = 1.-smoothstep(6.,12.7,length(p));
			worn = max(worn,fade*(1.-smoothstep(.09,1.22,min(pad_dist-.27,flow)+.56*(noise-.26))));
		}
		float grain = dot(grit,vec3(.333));
		float blend = smoothstep(.06,.96,worn+(noise-.28)*1.05+(grain-.27)*.76);
		vec3 earth = vec3(.367,.283,.208)*(.21+rough*.77+grit*.48);
		base = mix(base,earth,blend*upward*min(1.,worn*6.));
		// N344~N359 자전거 줄과 철망 밑. 겨울 사진처럼 마른 흙에 시든 풀 부스러기와 잔돌이 섞인다.
		vec2 rack = ground_pos-vec2(102.1,-29.6);
		float inward = dot(rack,vec2(.247,.969));
		float westing = dot(rack,vec2(.969,-.247));
		float verge_zone = smoothstep(1.2,1.6,inward)*(1.-smoothstep(5.6,7.,inward+1.6*(noise-.28)))*smoothstep(-27.,-24.,westing)*(1.-smoothstep(20.,24.,westing));
		if (verge_zone>0.) {
			float litter = texture(earth_tex,ground_pos*vec2(1.9,1.1)).g;
			float clod = texture(earth_tex,ground_pos*.61+.3).r;
			vec3 parched = mix(vec3(.105,.078,.054),vec3(.215,.158,.092),smoothstep(.20,.46,litter+.35*(noise-.28)))*(.50+1.05*clod+.55*grain);
			base = mix(base,parched,verge_zone*upward*.94);
		}
		// N149. 교문에서 넓어지는 다진 흙 운동장. 관찰원과 벤치 아래는 잔디를 남긴다.
		if (ground_pos.x>177. && ground_pos.x<229. && ground_pos.y< -152. && ground_pos.y> -207. && bank_profile.x>22.8) {
			vec2 yard_m = vec2(ground_pos.x,-ground_pos.y);
			// N098. 수돗가 앞에서 모래밭이 넓어지되 관찰원의 두 화단과 그늘은 비워 둔다.
			float wing = smoothstep(167.,177.,yard_m.y);
			float garden_edge = 192.85-5.35*smoothstep(183.3,187.5,yard_m.y);
			float west = yard_m.x-mix(191.3+.16*(yard_m.y-164.),garden_edge,wing);
			float east = mix(221.8-.13*(yard_m.y-166.),224.4-.279*(yard_m.y-181.),wing)-yard_m.x;
			float south = yard_m.y-159.1-.09*(yard_m.x-190.);
			float north = 193.35+.409*(yard_m.x-194.)-yard_m.y;
			north = min(north,202.9-yard_m.y);
			float apron = min(min(west,east),min(south,north));
			if (max(west,north)<2.) apron = min(apron,2.-length(vec2(west,north)-2.));
			float along = clamp((yard_m.y-154.)/8.,0.,1.);
			float mouth = path_distance(yard_m,vec2(184.65,154.35),vec2(193.,163.4));
			float corner = min(5.1-abs(yard_m.x-189.35),4.7-abs(yard_m.y-161.7));
			apron = max(max(apron,corner),min(1.68+along*3.55-mouth,yard_m.y-153.45));
			// N098. 피난계단 앞마당도 길 밑까지 모래흙이다.
			apron = max(apron,min(min(yard_m.x-178.2,194.-yard_m.x),min(yard_m.y-182.6,203.5-yard_m.y)));
			apron = max(apron,min(min(yard_m.x-178.2,184.2-yard_m.x),yard_m.y-172.));
			float scuff = texture(earth_tex,ground_pos*.102).r;
			// 모래와 잔디 사이 발자국이 모인 곳은 흙빛이 더 짙다.
			float rim = apron+2.1*(scuff-.28)+1.22*(grain-.25)+.31*sin(yard_m.x*1.7+yard_m.y*.9);
			float dust = smoothstep(-.74,.73,rim);
			float fleck = clamp(.68+.43*noise+.54*grain+.22*scuff,.68,1.24);
			float rake = texture(earth_tex,ground_pos*vec2(.32,.049)+.34*scuff).g;
			vec3 sand = vec3(.306,.222,.153)*fleck*(.79+.71*rake);
			sand *= 1.-.16*(1.-smoothstep(.08,1.34,abs(rim)));
			sand *= clamp(.89+.46*scuff,.83,1.12);
			sand *= 1.-.105*worn-.13*(1.-smoothstep(.1,2.4,apron));
			// 교문 안쪽의 닳은 포장에는 마사토가 덮인 자국이 불규칙하게 남는다.
			float seam_m = yard_m.y-156.7+.24*(yard_m.x-185.)+1.8*(noise-.26)+.9*(grain-.25);
			vec3 sealed = vec3(.128,.127,.124)*(.62+grain+.54*noise);
			sand = mix(sealed,sand,smoothstep(-.65,.75,seam_m));
			base = mix(base,sand,dust*upward*smoothstep(22.8,23.21,bank_profile.x));
		}
		// 신사 아랫마당은 비로 쓸어 둔 밝은 모래. 두 자리가 맞닿은 선은 지운다.
		if (has_sand && ground_pos.x>253. && ground_pos.x<306. && ground_pos.y< -193. && ground_pos.y> -223.) {
			vec2 p = ground_pos+.10*sin(ground_pos.yx*2.3);
			float cover = max(max(inside_court(p,sand_west),inside_court(p,sand_east)),inside_court(p,sand_garden));
			float spread = smoothstep(-.12,.45,cover+.5*(noise-.27));
			vec3 dust = vec3(.31,.305,.29)*(.62+rough*.55+grit*.62);
			base = mix(base,dust,spread*upward);
		}
	}
	// 목욕탕 동쪽 급경사의 미끄럼 방지 원형 홈. 멀리서는 윤곽을 흐린다.
	if (!soil && !yard && upward>.78 && ground_pos.x>199. && ground_pos.x<207.) {
		vec2 delta = ground_pos-vec2(204.53,-108.16);
		vec2 local = vec2(dot(delta,vec2(.938,-.347)),dot(delta,vec2(-.347,-.938)));
		float width = max(.0008,fwidth(local.x)+fwidth(local.y));
		if (local.y>0. && local.y<11.15 && abs(local.x)<1.27) {
			vec2 cell = local*vec2(1.,1.07)/.236;
			cell.x += .5*mod(floor(cell.y),2.);
			vec2 q = (fract(cell)-.5)*.236;
			float ring = 1.-smoothstep(.003,.008+width,abs(length(q)-.076));
			float visible = 1.-smoothstep(.024,.097,width);
			float joint = abs(fract(local.y/2.23+.5)-.5)*2.23;
			base = mix(base,vec3(.19,.184,.168),.45);
			base *= 1.-(.31+q.y*1.95)*ring*visible;
			base *= .63+.37*smoothstep(0.,.014+width,joint);
		}
	}
	// N312·N319. 큰 건널목의 두 선로 사이와 앞길에 덧씌운 아스팔트. 앞쪽 이음은 건널판에서 1.6 m 떨어져 길을 가로지른다.
	// 판석 모퉁이와 노란 도색은 railway/Crossing.gd 와 건널판 모형이 맡는다.
	if (!soil && has_asphalt && upward>.85 && ground_pos.x>182. && ground_pos.x<202. && ground_pos.y< -47. && ground_pos.y> -69.) {
		vec2 rel = ground_pos-vec2(192.35,-56.16);
		float s = dot(rel,vec2(.8165,-.5774));
		float d = dot(rel,vec2(-.5774,-.8165));
		float grit = texture(asphalt,ground_pos*.78).r;
		float smear = texture(weathering,ground_pos*.31).r;
		float px = max(.0008,fwidth(d));
		float front = d+3.02-.045*sin(s*1.7)-.10*(grit-.19);
		float back = 9.4-d+.05*sin(s*2.1);
		float inside = smoothstep(-.012-px,.012+px,front)*smoothstep(-.012-px,.012+px,back)*(1.-smoothstep(5.2,6.,abs(s+.54)));
		if (inside>0.) {
			vec3 tone = vec3(.030,.032,.035)*clamp(.50+grit*2.7+.5*(smear-.2),.61,1.5);
			base = mix(base,tone,inside*.85);
			lift = mix(lift,.45,inside);
		}
		// 이음에 낀 검은 때
		float seam = (1.-smoothstep(.006,.016+px,abs(front)))*step(abs(s+.5),5.);
		base *= 1.-.55*seam*(1.-smoothstep(.02,.09,px));
	}
	ALBEDO = base*(1.0-occlusion*vec3(0.96,0.94,0.88));
	EMISSION = ALBEDO*lift;
	// 아스팔트는 잔 요철이 볕을 흩어 거의 번들거리지 않는다. 젖으면 Finish 가 다시 올린다.
	SPECULAR = mix(.5,.18,lift/.45);
	ROUGHNESS = roughness;
	// 육교 북쪽 주차장은 물이 빠지게 기울어 있어 비가 와도 통째로 고이지 않고 낮은 데만 얕게 젖는다.
	// 거칠기의 정수 자리로 고이는 양을 넘긴다(Finish.gdshaderinc 의 fw_slab).
	vec2 lot = vec2(dot(ground_pos-vec2(235.11,-104.79),vec2(.8092,-.5874)),dot(ground_pos-vec2(235.11,-104.79),vec2(.5874,.8092)));
	if (has_asphalt && upward>.8 && lot.x>-14. && lot.x<13.5 && lot.y>-5. && lot.y<7.) {
		float low = texture(weathering,ground_pos*.043).r*.7+texture(weathering,ground_pos*.19).r*.3;
		ROUGHNESS = min(roughness,.98)+2.+floor(5.*smoothstep(.24,.40,low));
	}
}

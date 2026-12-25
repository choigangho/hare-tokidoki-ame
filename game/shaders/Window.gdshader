shader_type spatial;
render_mode specular_schlick_ggx;

#include "res://shaders/Interior.gdshaderinc"
#include "res://shaders/PaneLife.gdshaderinc"

uniform sampler2D skyline : filter_linear, repeat_disable;
uniform float rows = 0.;
// 낮에 방 안이 바깥보다 어두운 몫. 유리가 큰 가게는 볕이 깊이 들어 더 밝다.
uniform float room_dim = .26;
// 저녁에 켜는 방 안의 불(world/Air.gd)
uniform float lamp = 0.;
// 창에 비치는 사람 기척과 유리에 맺힌 빗방울. 0 이면 끈다.
uniform float stirring = 1.;
// 한낮 1, 한밤 0. 유리에 비친 하늘은 낮에만 밝다.
global uniform float wx_day;
varying flat float horizon_row;

void vertex() {
	horizon_row = -1.;
	if (UV.x>7.5) {
		vec2 cell = floor((UV-vec2(8.,0.)+.25)*.5);
		horizon_row = cell.x+64.*cell.y;
		UV -= vec2(8.,0.)+2.*cell;
	}
}

// 미닫이 장지. p 는 짝의 왼쪽 위에서 잰 자리(m)
vec3 paper_door(vec2 p, vec2 size_m, float detail) {
	vec2 cell = vec2(size_m.x/3.,size_m.y/max(2.,floor(size_m.y/.24)));
	vec2 line = min(mod(p,cell),cell-mod(p,cell));
	vec2 rim = min(p,size_m-p);
	float bar = max(1.-smoothstep(.004,.007,min(line.x,line.y)),1.-smoothstep(.024,.028,min(rim.x,rim.y)));
	return mix(vec3(.40,.375,.31),vec3(.135,.085,.05),bar*mix(.35,1.,detail));
}

// 얇은 속커튼은 바깥 천보다 더 깊은 곳에 두고 유리창은 불투명하게 유지한다. cover 는 천이 가린 몫이고 나머지로 방이 보인다.
vec3 drapes(vec2 uv, vec2 inner, vec2 size_m, float seed, float detail, out float cover) {
	float dye = fract(seed*31.73);
	float pull = fract(seed*59.17);
	float tie = fract(seed*13.61);
	float center = .5+(dye-.5)*.13;
	float y = uv.y-(.28+.23*tie);
	// 묶은 자리 위로는 비스듬히 벌어지고 아래로는 거의 그대로 늘어진다. uv.y 는 위가 1이다.
	float tuck = exp(-(rooms>0. ? (y<0. ? 1.2 : 4.5) : 25.)*y*y);
	float half_gap = .018+pull*.24;
	float left = half_gap*(.72+.7*tie);
	float right = half_gap*(1.42-.72*tie);
	if (seed<.39) {
		// 한쪽으로 걷은 창
		left = tie<.5 ? .52 : pull*.11-.18;
		right = tie<.5 ? pull*.11-.18 : .52;
	} else if (seed<.56) {
		left = -.01;
		right = -.01;
	} else if (seed<.76) {
		left *= .61+.81*tuck;
		right *= .53+.92*tuck;
	}
	float x = uv.x-center;
	float edge = max(-x-left,x-right)*size_m.x;
	// 묶은 쪽만 주름을 당기고 바깥 끝은 창틀 가까이에 그대로 둔다.
	float pattern = edge*min(1.75,.5/max(.5-(x<0. ? left : right),.12));
	float folds = pattern*(34.+17.*tie)+.24*sin(uv.y*4.+dye*6.);
	float wave = .79+detail*(.14*cos(folds)+.056*sin(folds*1.94+.8));
	float hem = min(abs(edge-.023),abs(uv.y*size_m.y-.058));
	wave *= 1.-.16*detail*(1.-smoothstep(.003,.009,hem));
	vec3 linen = mix(vec3(.42,.382,.319),vec3(.198,.285,.30),dye);
	if (dye<.12) { linen = vec3(.295,.17,.145); }
	if (dye>.83) { linen = vec3(.30,.33,.216); }
	if (seed>=.56 && seed<.76) {
		float ribbon = 1.-smoothstep(.018,.029,abs(y+.046*x)*size_m.y);
		wave *= 1.-.39*ribbon*detail;
	}
	vec3 behind = vec3(.031,.042,.048);
	float sheer = 0.;
	if (tie>(rooms>0. ? .66 : .24)) {
		float pleat = .76+.13*detail*sin(inner.x*size_m.x*74.);
		float border = smoothstep(.005,.036,abs(inner.x-.5));
		behind += vec3(.16,.173,.167)*pleat*border;
		sheer = (.44+.30*pleat)*border;
	}
	float cloth = smoothstep(-.005,.005,edge);
	cover = rooms>0. ? max(cloth,sheer) : 1.;
	return mix(behind,linen*wave,cloth);
}

void fragment() {
	float seed = COLOR.r;
	// 화면 한 점의 폭은 갈래에 들기 전에 잰다.
	vec2 wide_x = dFdx(UV);
	vec2 wide_y = dFdy(UV);
	// 창밖의 발은 가까이서만 엮은 끈과 대나무 살을 구분한다.
	if (UV.x>3.5 && UV.x<5.5) {
		// 젖빛 유리와 세로 골 유리. 멀어지면 가는 골만 사라진다.
		float x = (UV.x-4.)*COLOR.g*6.;
		float grain = cos(x*297.)*(1.-smoothstep(.003,.013,fwidth(x)));
		float edge = min(min(UV.x-4.,5.-UV.x),min(UV.y,1.-UV.y));
		vec3 frost = mix(vec3(.25,.32,.325),vec3(.50,.49,.435),seed);
		ALBEDO = frost*(.78+.16*UV.y+.085*grain)*(.68+.32*smoothstep(.0,.11,edge));
		EMISSION = vec3(.018,.026,.031)*wx_day;
		ROUGHNESS = .56;
		SPECULAR = .23;
	} else if (UV.x>1.5 && UV.x<3.5) {
		vec2 p = (UV-vec2(2.5,0.0))*COLOR.gb*vec2(6.0,4.0);
		vec2 pixel = fwidth(p);
		float row = p.y*77.0;
		float slat = 0.13*sin(row*6.28318)+0.09*sin(floor(row)*43.74);
		float cord = abs(fract(p.x/.145+0.5)-0.5)*.145;
		float string_mask = 1.0-smoothstep(.002,.004+pixel.x*.5,cord);
		vec3 reed = mix(vec3(.47,.29,.13),vec3(.31,.215,.12),seed);
		reed *= 1.0+slat*(1.0-smoothstep(.002,.0065,pixel.y));
		reed *= 1.0-.76*string_mask*(1.0-smoothstep(.006,.028,pixel.x));
		ALBEDO = reed*(1.0-.33*smoothstep(.75,1.0,UV.y));
		ROUGHNESS = .85;
		SPECULAR = .12;
	} else {
		// 6부터는 가게의 큰 유리. 커튼 없이 정해 준 방이 보인다.
		bool shop = UV.x>5.5;
		vec2 at = UV-vec2(shop ? 6. : 0.,0.);
		vec2 size_m = max(COLOR.gb * vec2(6.0,4.0),vec2(0.1));
		vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
		vec3 norm = mat3(INV_VIEW_MATRIX)*NORMAL;
		float facing = clamp(dot(VIEW,NORMAL),.12,1.);
		vec3 right = cross(vec3(0.0,1.0,0.0),norm);
		vec2 ray = vec2(dot(eye,right),eye.y)/(size_m*facing);
		float dist = length(VERTEX);
		// 가까운 유리에 맺히고 흐르는 빗물. 방울 속은 뒤집혀 보이고 윗면이 하늘을 받는다.
		vec3 water = vec3(0.);
		if (stirring>0. && wx_wet.x>.05 && dist<9.) {
			vec3 place = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
			float share = stirring*pane_open(place,norm)*(1.-smoothstep(5.,9.,dist));
			if (share>0.) {
				float held = wx_wet.x*mix(.45,.55+.45*wx_wet.y,wx_wet.z);
				water = pane_water(vec2(at.x,1.-at.y)*size_m,share*wx_wet.z*(.12+.8*wx_wet.y),share*held,PANE_NOW,seed);
			}
		}
		vec2 bend = water.xy*vec2(-1.,1.)*water.z*.13/size_m;
		vec2 uv = at + bend - .085*ray;
		vec2 border = min(at,1.0-at)*size_m;
		float frame = 0.53+0.47*smoothstep(0.0,0.09,min(border.x,border.y));
		float shade = 1.0-0.38*smoothstep(0.65,1.0,UV.y);
		float detail = 1.0-smoothstep(8.0,26.0,dist);
		vec3 inside = vec3(0.035,0.043,0.052);
		float variant = fract(seed*31.73);
		float open = fract(seed*59.17);
		float cover = 0.;
		if (!shop && size_m.y>0.32 && size_m.x>0.42) {
			if (seed<0.24) {
				// 내린 길이가 다른 가로 블라인드
				float edge = 0.02+0.61*open;
				float slat = (uv.y-edge)*size_m.y*19.0;
				float band = .81+.19*detail*sin(slat*6.28318);
				if (variant>.64) { band = .93-.21*detail*(1.-smoothstep(.008,.021,abs(slat-.38)*.052)); }
				vec3 blind = mix(vec3(0.40,0.37,0.30),vec3(0.19,0.26,0.26),variant);
				cover = smoothstep(edge-0.006,edge+0.006,uv.y);
				inside = mix(inside,blind*band,cover);
			} else if (rooms>0. && seed<.56 && variant>.45) {
				// 한 짝만 열렸거나 다 닫은 장지
				vec2 leaf = vec2(.5,1.)*size_m;
				float side = step(.5,uv.x);
				if (seed>=.39 || side==step(.5,open)) {
					inside = paper_door(vec2(uv.x-.5*side,uv.y)*size_m,leaf,detail)*(.92+.08*side);
					cover = 1.;
				}
			} else if (seed<0.87) {
				inside = drapes(uv,at-.163*ray,size_m,seed,detail,cover);
			}
		}
		// 천 사이로 보이는 방
		vec3 room_by_day = vec3(0.);
		vec3 room_by_lamp = vec3(0.);
		if (rooms>0. && cover<.99) {
			int id = int(seed*16.);
			float where = fract(seed*16.);
			if (!shop) {
				where = fract(seed*211.7);
				float pick = fract(seed*173.9);
				// 바닥까지 트인 창은 거실과 다다미방, 작은 창은 부엌이나 복도인 때가 많다.
				if (size_m.y>1.5) id = int[6](0,1,2,7,8,9)[int(pick*5.99)];
				else if (size_m.x<1.1 || size_m.y<.8) id = int[4](3,4,5,6)[int(pick*3.99)];
				else id = int(pick*9.99);
			}
			vec3 hall = room_size[id].xyz;
			float fit = min(1.,(hall.x-.1)/size_m.x);
			fit = min(fit,(hall.y-.1)/size_m.y);
			vec2 pane_m = size_m*fit;
			float sill = shop || size_m.y>1.5 ? .05 : clamp(2.02-pane_m.y,.3,1.25);
			vec2 spot = vec2(hall.x*.5+(where-.5)*(hall.x-pane_m.x-.1)+(at.x+bend.x-.5)*pane_m.x,sill+(at.y+bend.y)*pane_m.y);
			look_in(spot,vec3(-dot(eye,right),-eye.y,-facing),id,fract(seed*389.3)<.5 && !shop,wide_x*pane_m,wide_y*pane_m,int(mix(6.,36.,detail)),room_by_day,room_by_lamp);
			// 같은 방이라도 집마다 벽지와 장판의 빛깔이 조금 다르다.
			vec3 cast = shop ? vec3(1.) : mix(vec3(1.10,.98,.86),vec3(.90,1.,1.08),fract(seed*127.1))*mix(.72,1.12,fract(seed*71.3));
			room_by_day *= cast*(1.-cover);
			room_by_lamp *= cast*(1.-cover);
			inside *= cover;
		}
		vec3 slick = normalize(norm+(right*water.x-vec3(0.,1.,0.)*water.y)*water.z*.45);
		vec3 reflected = reflect(-eye,slick);
		float sky = smoothstep(-.24,.5,reflected.y);
		if (horizon_row>=0. && horizon_row<rows) {
			float azimuth = .5+atan(dot(reflected,right),facing)/PI;
			float height = texture(skyline,vec2(azimuth,(horizon_row+.5)/rows)).r;
			float angle = .5+asin(clamp(reflected.y,-1.,1.))/PI;
			float blur = mix(.038,.009,detail);
			sky = smoothstep(height-blur,height+blur,angle);
		}
		float rim = pow(1.0-facing,3.0);
		ALBEDO = inside*frame*shade;
		EMISSION = room_by_day*room_dim*(shop ? 2.1 : 1.15)*wx_day*frame+mix(vec3(.009,.015,.019),vec3(.091,.136,.18),sky)*(.53+rim)*frame*wx_day;
		// 셋에 하나쯤 불이 켜진다. 커튼에 막힌 만큼 어둡고 등 가까이가 밝다.
		if (shop) {
			// 닫은 가게(11)만 밤에도 어둡다.
			if (lamp>0. && int(seed*16.)!=11) EMISSION = EMISSION*.5+lamp*room_by_lamp*frame*1.1;
		} else if (lamp>0. && size_m.x>.42 && fract(seed*97.31)<.36) {
			// 안이 밝으면 유리에 비친 하늘은 묻힌다.
			// 등은 창 위쪽 어딘가에 있고, 거기서 멀어질수록 어둡다.
			vec2 bulb = (uv-vec2(.3+.4*variant,.84))*size_m*vec2(.9,1.15);
			float high = .20+1.05*exp(-dot(bulb,bulb)*1.9);
			// 바닥에 비치는 불빛은 WetGlow 가 따로 그린다. 반사 상자에는 옅게만 남긴다.
			if ((CAMERA_VISIBLE_LAYERS&131072u)==0u) high *= .12;
			vec3 warm = mix(vec3(1.,.47,.15),vec3(1.,.60,.27),open);
			ALBEDO *= .35;
			EMISSION = EMISSION*.35+lamp*warm*(.10+2.5*dot(inside,vec3(.33)))*high*frame*shade;
			EMISSION += lamp*room_by_lamp*mix(warm,vec3(1.),.45)*frame;
			// 불 켜진 방을 가끔 누가 지나간다. 커튼과 장지에는 그림자로, 트인 틈에는 검은 모습으로 보인다.
			if (stirring>0. && size_m.x>.8 && size_m.y>.7 && dist<45.) {
				float floor_up = size_m.y>1.5 ? .05 : clamp(2.02-size_m.y,.3,1.25);
				float person = pane_person(vec2((uv.x-.5)*size_m.x,floor_up+uv.y*size_m.y),size_m.x*.5,PANE_NOW,seed);
				EMISSION *= 1.-.87*person*stirring;
			}
		} else if (stirring>0. && lamp>0. && size_m.x>.8 && size_m.y>.7 && fract(seed*97.31)<.46) {
			// 불을 끄고 텔레비전만 켜 둔 방
			vec2 from_set = (uv-vec2(open<.5 ? .22 : .78,.12))*size_m;
			vec3 glare = pane_screen(PANE_NOW,seed)*(.10+.95*exp(-dot(from_set,from_set)*.9));
			if ((CAMERA_VISIBLE_LAYERS&131072u)==0u) glare *= .12;
			ALBEDO *= .5;
			EMISSION = EMISSION*.5+lamp*stirring*glare*frame*(.03+1.25*dot(inside,vec3(.33))*shade+room_by_day*.8);
		}
		ROUGHNESS = 0.39;
		SPECULAR = 0.27;
		if (water.z>0.) {
			EMISSION += water.z*wx_day*vec3(.17,.20,.225)*smoothstep(.12,.75,reflected.y);
			NORMAL = normalize(mat3(VIEW_MATRIX)*slick);
			// 방울 아랫자락은 땅빛을 받아 어둡다.
			ALBEDO *= 1.-.45*water.z*smoothstep(.1,.9,water.y);
			ROUGHNESS = mix(ROUGHNESS,.10,water.z);
			SPECULAR = mix(SPECULAR,.5,water.z);
		}
	}
}

shader_type spatial;
render_mode specular_schlick_ggx;

#include "res://shaders/Interior.gdshaderinc"
#include "res://shaders/PaneLife.gdshaderinc"
#include "res://shaders/WindowPlain.gdshaderinc"
#include "res://shaders/GlassGleam.gdshaderinc"

uniform sampler2D skyline : filter_linear, repeat_disable;
uniform float rows = 0.;
// 낮에 방 안이 바깥보다 어두운 몫. 유리가 큰 가게는 볕이 깊이 들어 더 밝다.
uniform float room_dim = .26;
// 저녁에 켜는 방 안의 불(world/Air.gd)
uniform float lamp = 0.;
// 밤에 비치는 텔레비전 불빛과 유리에 맺힌 빗방울. 방을 켰을 때만 보이고 0 이면 끈다.
uniform float stirring = 1.;
// 불 켜진 창을 지나가는 사람. 넣을지 정할 때까지 꺼 둔다.
uniform float passers = 0.;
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
		if (rooms>0. && stirring>0. && wx_wet.x>.05 && dist<9.) {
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
		vec3 through = vec3(0.);
		float variant = fract(seed*31.73);
		float open = fract(seed*59.17);
		float dress = fract(seed*173.3);
		float cover = 0.;
		if (rooms<=0.) {
			if (!shop) inside = plain_inside(uv,at-.163*ray,size_m,seed,detail);
		} else if (!shop && size_m.y>0.32 && size_m.x>0.42) {
			if (dress<.16) {
				// 걷어 올린 길이가 다른 가로 블라인드. 끝까지 내린 집은 드물다.
				float edge = open>.90 ? .03 : mix(.90,.52,open);
				float slat = (uv.y-edge)*size_m.y*mix(22.,30.,variant);
				float curve = fract(slat);
				float band = mix(.86,.62+.46*smoothstep(0.,.75,curve),detail)*(1.-.55*detail*smoothstep(.86,.97,curve));
				// 살을 꿴 끈
				float cord = abs(abs(uv.x-.5)-.32)*size_m.x;
				band *= 1.-.35*detail*(1.-smoothstep(.002,.005,cord));
				vec3 blind = mix(vec3(0.44,0.42,0.37),variant>.75 ? vec3(.30,.19,.11) : vec3(0.25,0.32,0.32),step(.45,variant));
				cover = smoothstep(edge-0.004,edge+0.004,uv.y);
				inside = blind*band;
				through = blind*mix(.45,1.,smoothstep(.55,1.,curve)*detail);
			} else if (dress<.30) {
				// 한 짝만 열린 장지. 드물게 다 닫았다.
				vec2 leaf = vec2(.5,1.)*size_m;
				float side = step(.5,uv.x);
				if (dress>.285 || side==step(.5,open)) {
					inside = paper_door(vec2(uv.x-.5*side,uv.y)*size_m,leaf,detail)*(.92+.08*side);
					through = inside;
					cover = 1.;
				}
			}
		}
		through *= cover;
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
			vec3 cast = shop ? vec3(1.) : pane_cast(seed);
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
		if (!shop && rooms>0.) {
			room_by_day = pane_day(room_by_day,seed,dist);
		}
		EMISSION = room_by_day*room_dim*(shop ? 2.1 : 1.45)*wx_day*frame;
		// 어림해 그린 하늘빛은 가까운 유리에서 진짜 둘레가 비치는 만큼 물러난다.
		float near = gleam_near(dist);
		// 밝은 바깥이 비치는 동안 방 안은 그만큼 가라앉아 보인다.
		ALBEDO *= 1.-.4*near;
		EMISSION *= 1.-.4*near;
		EMISSION += mix(vec3(.009,.015,.019),vec3(.091,.136,.18),sky)*(.53+rim)*frame*wx_day*(1.-.8*near);
		// 셋에 하나쯤 불이 켜진다. 커튼에 막힌 만큼 어둡고 등 가까이가 밝다.
		if (shop) {
			// 닫은 가게(11)만 밤에도 어둡다.
			if (lamp>0. && int(seed*16.)!=11) EMISSION = EMISSION*.5+lamp*room_by_lamp*frame*1.1;
		} else if (lamp>0. && size_m.x>.42 && fract(seed*97.31)<.36) {
			// 안이 밝으면 유리에 비친 하늘은 묻힌다.
			// 등은 창 위쪽 어딘가에 있고, 거기서 멀어질수록 어둡다.
			vec2 bulb = (uv-vec2(.3+.4*variant,rooms>0. ? .84 : .16))*size_m*vec2(.9,1.15);
			float high = .20+1.05*exp(-dot(bulb,bulb)*1.9);
			// 바닥에 비치는 불빛은 WetGlow 가 따로 그린다. 반사 상자에는 옅게만 남긴다.
			if ((CAMERA_VISIBLE_LAYERS&131072u)==0u) high *= .12;
			vec3 warm = pane_bulb(seed);
			ALBEDO *= .35;
			if (rooms<=0.) {
				warm = mix(vec3(1.,.47,.15),vec3(1.,.60,.27),open);
				through = vec3(dot(inside,vec3(.33))*2.5+.10)/2.9;
			}
			EMISSION = EMISSION*.35+lamp*warm*(.05*cover+2.9*through)*high*frame*shade;
			EMISSION += lamp*room_by_lamp*mix(warm,vec3(1.),.35)*frame;
			// 불 켜진 방을 가끔 누가 지나간다. 커튼과 장지에는 그림자로, 트인 틈에는 검은 모습으로 보인다.
			if (passers>0. && size_m.x>.8 && size_m.y>.7 && dist<45.) {
				float floor_up = size_m.y>1.5 ? .05 : clamp(2.02-size_m.y,.3,1.25);
				float person = pane_person(vec2((uv.x-.5)*size_m.x,floor_up+uv.y*size_m.y),size_m.x*.5,PANE_NOW,seed);
				EMISSION *= 1.-.87*person*passers;
			}
		} else if (rooms>0. && stirring>0. && lamp>0. && size_m.x>.8 && size_m.y>.7 && fract(seed*97.31)<.46) {
			// 불을 끄고 텔레비전만 켜 둔 방
			vec2 from_set = (uv-vec2(open<.5 ? .22 : .78,.12))*size_m;
			vec3 glare = pane_screen(PANE_NOW,seed)*(.10+.95*exp(-dot(from_set,from_set)*.9));
			if ((CAMERA_VISIBLE_LAYERS&131072u)==0u) glare *= .12;
			ALBEDO *= .5;
			EMISSION = EMISSION*.5+lamp*stirring*glare*frame*(.03+1.5*through*shade+room_by_day*.8);
		}
		ROUGHNESS = 0.39;
		SPECULAR = 0.27;
		if (near>0.) {
			vec3 place = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
			NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*gleam_wave(place,norm)*near);
			// 1 이면 마주 보아도 일곱에 하나쯤 비치고, 비스듬하면 엔진이 거울처럼 올린다.
			SPECULAR = mix(SPECULAR,1.,near);
			ROUGHNESS = mix(ROUGHNESS,.02,near);
		}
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

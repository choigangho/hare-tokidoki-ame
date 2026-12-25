shader_type spatial;
render_mode specular_schlick_ggx;

#include "res://shaders/Interior.gdshaderinc"
#include "res://shaders/PaneLife.gdshaderinc"
#include "res://shaders/Drapery.gdshaderinc"
#include "res://shaders/WindowPlain.gdshaderinc"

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

// 커튼. inner 는 속커튼이 걸린 조금 더 깊은 자리다. cover 는 천이 가린 몫이고 나머지로 방이 보인다.
// through 는 방에 불을 켰을 때 천을 지나 나오는 빛깔이다.
vec3 drapes(vec2 uv, vec2 inner, vec2 size_m, float seed, float detail, float pixel, out float cover, out vec3 through) {
	float dye = fract(seed*31.73);
	float pull = fract(seed*59.17);
	float tie = fract(seed*13.61);
	float way = fract(seed*241.3);
	float key = floor(seed*255.)*.37+.13;
	// 양옆에 모인 천의 폭(창 폭에 대한 몫)과 천을 당긴 정도
	float left = mix(.09,.21,pull);
	float right = mix(.09,.21,tie);
	bool tied = false;
	bool closed = false;
	if (way<.24) {
		// 한쪽으로만 몰아 둔 창
		if (dye<.5) { left = mix(.18,.36,pull); right = -1.; } else { right = mix(.18,.36,pull); left = -1.; }
	} else if (way<.50) {
		tied = true;
		left = mix(.20,.33,pull);
		right = mix(.20,.33,tie);
	} else if (way>.90) {
		closed = true;
		left = .5+(dye-.5)*.13;
		right = 1.01-left;
	}
	// 레일은 창틀 뒤에 숨기도 하고 유리 안으로 보이기도 한다. 아랫단은 창턱에 닿거나 조금 뜬다.
	float rail = fract(seed*83.9)<.55 ? .045 : -.05;
	float short_by = fract(seed*37.7)<.35 && size_m.y>.9 ? mix(.03,.09,pull) : -.03;
	float down = (1.-uv.y)*size_m.y-rail;
	float drop = size_m.y-rail-short_by;
	bool on_left = closed ? uv.x<left : uv.x<.5;
	float width = max((on_left ? left : right)*size_m.x,.001);
	float from_side = (on_left ? uv.x : 1.-uv.x)*size_m.x;
	float gather = 1.;
	float band = 0.;
	if (tied) {
		// 끈으로 묶은 자리에서 가장 좁고, 위로는 레일까지 둥글게 벌어진다.
		float knot = drop*mix(.56,.66,tie);
		float y = down-knot;
		gather = y<0. ? mix(1.,.40,smoothstep(0.,1.,exp(y*3.2/knot)*1.05)) : mix(.40,.62,smoothstep(0.,drop-knot,y));
		band = 1.-smoothstep(.020,.024+pixel,abs(y+.12*(from_side-width*.2)));
	}
	float key_side = on_left ? key : key+41.;
	float reach = width*gather+.007*sin(down*5.3+key_side)+.004*sin(down*13.+key_side*2.);
	float x = from_side/gather;
	float edge = (on_left ? left : right)<0. ? -1. : reach-from_side;
	float pitch = closed ? mix(.085,.135,pull) : tied ? .078 : mix(.050,.074,tie);
	// 주름 끝마다 아랫단이 조금씩 오르내린다.
	float wavy = drop-.012*drape_height(x,down,pitch,key_side);
	float blur = max(pixel,.002);
	float cloth = smoothstep(-blur,blur,edge)*smoothstep(-blur,blur,wavy-down)*step(0.,down);
	vec3 print = vec3(0.);
	through = vec3(0.);
	if (cloth>0.) {
		print = drape_cloth(x,down,wavy,pitch,key_side,drape_dye(fract(seed*101.9)),fract(seed*67.3),detail,pixel,through);
		// 앞으로 말린 옆단
		print *= 1.-.25*detail*(1.-smoothstep(.002,.006+pixel,abs(edge-.022)));
		print *= 1.-.26*band*detail;
		through *= 1.-.55*band;
	}
	vec4 lace = vec4(0.);
	if (!closed && fract(seed*149.3)<.45) {
		float far_down = (1.-inner.y)*size_m.y-rail;
		// 반은 끝까지 치고 반은 한 짝만 친다.
		float drawn = fract(seed*19.7)<.5 ? 1. : smoothstep(-blur,blur,(dye<.5 ? .52-inner.x : inner.x-.48)*size_m.x);
		if (far_down>0. && drawn>0.) lace = drape_lace(inner.x*size_m.x,far_down,drop-.012,key,detail,pixel);
		lace.a *= drawn*smoothstep(-blur,blur,drop-.012-far_down);
	}
	// 두꺼운 천이 속커튼과 방에 드리운 그늘
	lace.rgb *= 1.-.45*(1.-smoothstep(0.,.05,-edge))*step(0.,wavy-down);
	float rod = rail>0. ? 1.-smoothstep(.009,.009+blur,abs(down+.012)) : 0.;
	cover = mix(lace.a,1.,cloth);
	vec3 seen = mix(lace.rgb*lace.a,print,cloth);
	through = mix(lace.rgb*lace.a*.85,through,cloth);
	// 레일과 고리
	float ring = rail>0. ? (1.-smoothstep(.004,.004+blur,abs(abs(fract(x/pitch*2.+.5)-.5)*pitch*.5)))*step(0.,edge)*step(-.016,down)*step(down,.006) : 0.;
	rod = max(rod,ring);
	seen = mix(seen,vec3(.36,.35,.32),rod);
	through = mix(through,vec3(.03),rod);
	cover = max(cover,rod);
	return seen/max(cover,.001);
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
			} else if (dress<.88) {
				inside = drapes(uv,at-.163*ray,size_m,seed,detail,max(length(wide_x*size_m),length(wide_y*size_m)),cover,through);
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
		if (!shop && rooms>0.) {
			// 볕이 드는 바깥에 견주면 방은 어둡고 푸르스름하다. 떨어져 보면 하늘이 비쳐 안이 묻히고 다가서면 드러난다.
			float grey = dot(room_by_day,vec3(.3,.59,.11));
			room_by_day = mix(vec3(grey),room_by_day,.72)*vec3(.90,1.,1.10);
			room_by_day *= mix(1.,.48,smoothstep(4.,17.,dist))*mix(.62,1.12,fract(seed*53.9));
		}
		EMISSION = room_by_day*room_dim*(shop ? 2.1 : 1.45)*wx_day*frame+mix(vec3(.009,.015,.019),vec3(.091,.136,.18),sky)*(.53+rim)*frame*wx_day;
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

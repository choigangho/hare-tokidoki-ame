// 마을 전체가 함께 쓰는 마감. world/Finish.gd 가 구역 셰이더의 끝에 이어 붙인다.
// 요철(r, g)과 결(b). 셋 다 .5 가 평균이다. 면마다 한 번만 읽도록 한 장에 모았다.
uniform sampler2D finish_detail : filter_linear_mipmap, repeat_enable;
// 날씨(world/weather/Weather.gd). 젖음, 비의 세기, 비가 내리는 중인지
global uniform vec4 wx_wet;
// 바람. 방향(동, 남)과 풍속
global uniform vec4 wx_wind;
// 해가 있는 쪽과 볕의 세기(world/weather/Sky.gd)
global uniform vec4 wx_sun;
// 풀과 흙, 자갈은 물이 스며들어 고이지도 번들거리지도 않는다(1).
uniform float finish_drain = 0.;
// 잔 요철을 얹는 정도. 둘레가 또렷이 비치는 전철 겉면은 줄여야 비친 풍경이 자글거리지 않는다.
uniform float finish_relief = 1.;
// 윤기의 단계. 0이면 거칠기로 어림하고, 1 약하게(흙·녹·시멘트·맨돌), 2 중간(나무·벽돌·기와·칠한 벽), 3 강하게(칠한 쇠·타일·간판·차), -1 없음(천)
uniform float finish_sheen = 0.;
// 견줄 때 0으로 끈다.
uniform float finish_sheen_on = 1.;
// 위에서 본 지붕 높이(16을 더한 값)와 그 넓이(서쪽, 북쪽, 폭의 역수)
uniform sampler2D finish_cover : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 finish_area = vec4(0.);
// 담과 물건이 땅에 닿는 선(world/Sow.gd). 닿는 바닥의 높이, 벽까지의 거리, 축축한 정도, 비가 드는 정도
uniform sampler2D finish_touch : filter_linear, repeat_disable, hint_default_white;
// 그 그림의 서쪽과 북쪽 끝, 폭의 역수, 세기. 세기가 0이면 계산하지 않는다.
global uniform vec4 wx_touch;
// 빛을 셈할 때 쓰는 비침의 세기. fragment 끝에서 넘겨준다.
varying float finish_shine;
// 튕긴 빛. 빛 계산에서 땅에서 되비친 빛 차례에 더한다.
varying vec4 finish_gi;
// 해가 드는 몫. 그림자가 닿지 않는 먼 지붕 밑에서만 1보다 작다.
varying float finish_sun;
#define BOUNCED
#include "res://shaders/Daylight.gdshaderinc"

vec2 finish_plane(vec3 p,vec3 n) {
	vec3 a = abs(n);
	if (a.y>a.x && a.y>a.z) return p.xz;
#ifdef AGED
	// 둥근 돌에서 자리마다 방향이 달라지면 물때가 나뭇결처럼 휜다. 여덟 방향으로 끊어 곧게 내린다.
	float turn = round(atan(n.z,n.x+1e-5)*1.27324+.17)*.785398-.1335;
	return vec2(dot(p.xz,vec2(sin(turn),-cos(turn))),p.y);
#else
	return vec2(dot(p.xz,normalize(vec2(n.z,-n.x)+vec2(1e-5,0.))),p.y);
#endif
}

#include "res://shaders/Puddle.gdshaderinc"

// 빗방울이 떨어진 자리에서 퍼지는 물결. 기울기(x, y)와 물마루의 밝은 선(z).
// 세 겹이 서로 다른 박자로 겹친다. 비가 약하면 동그라미가 드물다.
// 구역 셰이더의 uniform 과 이름이 겹치면 엔진이 잘못 읽으므로 앞에 ring_ 을 붙인다.
vec3 finish_ring(vec2 q,float now,float ring_pour) {
	vec3 ring_sum = vec3(0.);
	for (int i=0;i<3;i++) {
		vec2 ring_cell = floor(q);
		float ring_late = finish_hash(ring_cell+float(i)*17.);
		float ring_beat = now*1.25+ring_late;
		float ring_turn = floor(ring_beat);
		float ring_age = fract(ring_beat);
		float ring_on = step(finish_hash(ring_cell+ring_turn*1.7+float(i)*9.),mix(.35,1.,ring_pour));
		vec2 ring_drop = vec2(finish_hash(ring_cell+ring_turn*3.1),finish_hash(ring_cell.yx+ring_turn*5.3+7.))*.2+.4;
		vec2 ring_way = fract(q)-ring_drop;
		float r = length(ring_way);
		// 바깥 고리 하나와 뒤따르는 옅은 고리
		float ring_off = (r-ring_age*.38)*34.;
		float ring_fade = (1.-ring_age)*(1.-ring_age)*ring_on;
		ring_sum.xy += ring_way/max(r,.001)*sin(clamp(ring_off,-6.28,3.14))*step(-6.28,ring_off)*step(ring_off,3.14)*ring_fade*(ring_off<-3.14 ? .5 : 1.);
		// 한쪽 비탈만 하늘을 밝게 받는다.
		ring_sum.z += (1.-smoothstep(.2,1.5,abs(ring_off)))*ring_fade*(.55+.6*ring_way.y/max(r,.001));
		q = q*1.31+vec2(.43,.71);
	}
	return ring_sum;
}

// 비가 닿으면 1, 지붕 밑이면 0. 들이치는 비만큼 가장자리는 흐리다.
float finish_open(vec3 p,vec3 n,float far) {
	if (finish_area.z==0.) return 1.;
	vec2 at = p.xz+n.xz*.22;
	if (far>.99) return step(textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.,p.y+1.7);
	// 지붕이 높을수록 비가 멀리 들이쳐 마른 자리의 가장자리가 흐려진다.
	float gap = textureLod(finish_cover,(at-finish_area.xy)*finish_area.z,0.).r-16.-p.y;
	// 바람에 기운 비는 바람받이 쪽 처마 밑까지 들이치고, 반대쪽은 그만큼 더 마른다.
	at -= wx_wind.xy*(wx_wind.z*.085*wx_wet.z*clamp(gap,0.,6.));
	// 격자의 네 귀퉁이를 부드럽게 섞는다. 단계가 나뉘면 바닥에 등고선 같은 자국이 진다.
	// 벽에서는 이 가장자리가 위아래로 길게 이어지므로 더 흐리게 한다.
	float fw_grid = gap>2.5 || abs(n.y)<.5 ? .8 : .3;
	at += fw_grid*(vec2(finish_noise(p.xz*2.1),finish_noise(p.zx*2.1+9.))-.5);
	at = at/fw_grid-.5;
	vec2 fw_part = fract(at);
	fw_part = fw_part*fw_part*(3.-2.*fw_part);
	float open = 0.;
	for (int i=0;i<4;i++) {
		vec2 fw_corner = vec2(float(i%2),float(i/2));
		vec2 fw_share = mix(1.-fw_part,fw_part,fw_corner);
		vec2 uv = ((floor(at)+fw_corner+.5)*fw_grid-finish_area.xy)*finish_area.z;
		open += fw_share.x*fw_share.y*step(textureLod(finish_cover,uv,0.).r-16.,p.y+1.7);
	}
	return open;
}

// 그 자리가 다 마르는 때. 마을의 젖음(wx_wet.x)이 이 값 밑으로 내려가면 마른 바닥이다. 클수록 먼저 마른다.
// 볕이 드는 곳과 비가 덜 들이친 처마 가장자리가 먼저, 그늘과 웅덩이 둘레가 나중이다.
float finish_dries(vec3 p,float open,float lie) {
	float fw_when = .62*finish_noise(p.xz*.95+3.)+.38*finish_noise(p.xz*4.3+p.y);
	fw_when -= .45*smoothstep(.40,.62,finish_basin(p.xz))*smoothstep(.97,.995,lie);
	fw_when = .10+.46*fw_when+.22*(1.-smoothstep(.3,1.,open));
	if (wx_sun.w>.02 && finish_area.z>0.) {
		// 해 쪽으로 세 번 짚어 지붕이 가리는지 본다. 자리를 조금 흔들어 그늘의 가장자리가 자로 그은 듯하지 않게 한다.
		float fw_lit = 0.;
		vec2 fw_shake = .5*(vec2(finish_noise(p.xz*1.7+20.),finish_noise(p.zx*1.7+40.))-.5);
		for (int i=0;i<3;i++) {
			vec3 fw_ray = p+wx_sun.xyz*(i==0 ? 1.2 : i==1 ? 3.2 : 7.);
			fw_lit += step(textureLod(finish_cover,(fw_ray.xz+fw_shake-finish_area.xy)*finish_area.z,0.).r-16.,fw_ray.y+.3);
		}
		fw_when += (step(2.5,fw_lit)-.5)*.20*wx_sun.w;
	}
	return clamp(fw_when,.05,.85);
}

// 마르는 동안의 짙은 자국(x)과 윤기(y). 윤기가 먼저 가시고, 짙은 자국은 또렷한 가장자리를 두고 줄어든다.
vec2 finish_drying(float when) {
	return vec2(smoothstep(when-.035,when+.05,wx_wet.x),smoothstep(when,when+.36,wx_wet.x));
}

// 한 색으로 칠한 면의 손때와 빗자국. 평균 밝기는 바꾸지 않는다.
float finish_tone(vec3 p,vec3 n,float amount) {
	vec2 q = finish_plane(p,n);
	// 벽은 위아래로 길게 늘여 빗물 자국처럼 읽는다.
	float mark = texture(finish_detail,q*mix(vec2(.62,.13),vec2(.23),abs(n.y))+.41).b-.5;
	return 1.+amount*clamp(mark*1.25,-.3,.25);
}

// 마른 면의 윤기. 칠이 남은 자리와 손발이 닿은 자리는 매끈하고 삭은 자리는 무디다.
// 비스듬히 볼수록 조금 더 비친다. 시멘트와 흙은 이 정도만 받아 맑은 날 젖어 보이지 않는다.
void finish_gloss(vec2 q,float facing,float dist,inout float rough,inout float specular) {
	if (finish_sheen_on<=0. || finish_sheen<0. || specular<=0.) return;
	float fg_tier = finish_sheen>0. ? (finish_sheen-1.)*.5 : smoothstep(.90,.50,rough);
	float fg_worn = 0.;
	if (dist<45.) {
		fg_worn = (texture(finish_detail,q*.21+.3).b-.5)*4.2+(texture(finish_detail,q*.57+.7).b-.5)*3.;
		fg_worn = clamp(fg_worn,-1.,1.)*(1.-smoothstep(25.,45.,dist));
	}
	// 단계마다 목표로 하는 거칠기. 이미 더 매끈한 재질은 그대로 둔다.
	float fg_goal = mix(mix(.80,.50,min(fg_tier*2.,1.)),.27,max(fg_tier*2.-1.,0.))-mix(.08,.20,fg_tier)*fg_worn;
	fg_goal -= mix(.20,.06,fg_tier)*pow(1.-facing,4.);
	rough = mix(rough,min(rough,max(fg_goal,.14)),finish_sheen_on);
	specular = mix(specular,max(specular,.62),fg_tier*finish_sheen_on);
}

#ifdef AGED
#include "res://shaders/FinishAge.gdshaderinc"
#endif

// 비를 맞는 담의 윗선에서 넘쳐 벽을 타고 내린 검은 물때. 줄기마다 길이와 짙기가 다르다.
void finish_runs(vec3 p,vec2 ft_at,float ft_fade,inout vec3 albedo,inout float rough) {
	vec4 fr_map = textureLod(finish_touch,ft_at+vec2(.5,0.),0.);
	if (fr_map.g+fr_map.a<=.01) return;
	// 높이에는 정도가 곱해져 있다. 아랫단의 윗선보다 위에 있으면 윗단의 물때다.
	fr_map.rb /= max(fr_map.ga,vec2(.001));
	vec2 fr_top = fr_map.g>.01 && p.y<fr_map.r+.04 ? fr_map.rg : fr_map.ba;
	float fr_down = fr_top.x-p.y;
	if (fr_top.y<=.01 || fr_down<-.04 || fr_down>2.2) return;
	float fr_wide = finish_noise(p.xz*1.7+3.1);
	float fr_streak = finish_noise(p.xz*8.+vec2(0.,p.y*.35));
	float fr_thin = finish_noise(p.xz*27.+vec2(p.y*.6,0.));
	float fr_grain = texture(finish_detail,vec2(p.x+p.z,p.y)*.9).b-.5;
	// 넓은 자리마다 물이 많이 넘치는 곳과 마른 곳이 갈린다.
	float fr_much = smoothstep(.28,.72,fr_wide);
	float fr_long = mix(.14,1.9,fr_much*smoothstep(.35,.85,.65*fr_streak+.35*fr_thin));
	float fr_ink = (1.-smoothstep(.15,1.,fr_down/fr_long))*mix(.55,1.,fr_streak);
	fr_ink = clamp(fr_ink*(1.+.9*fr_grain),0.,1.)*clamp(fr_top.y*1.7,0.,1.)*ft_fade;
	// 이미 어두운 돌에는 옅게 앉힌다. 그대로 곱하면 돌 하나만 새까매진다.
	fr_ink *= mix(.3,1.,smoothstep(.04,.15,dot(albedo,vec3(.2126,.7152,.0722))));
	albedo = mix(albedo,albedo*vec3(.36,.35,.32)+vec3(.006,.007,.005),fr_ink*.92);
	rough = mix(rough,.92,fr_ink*.6);
}

// 비에 튄 흙과 고인 먼지, 그늘진 자리의 이끼로 땅과 벽의 이음선을 덮는다. 폭은 자리마다 들쭉날쭉하다.
void finish_seam(vec3 p,vec2 q,float ft_fade,inout vec3 n,inout vec3 albedo,inout float rough,inout float specular) {
	vec2 ft_at = (p.xz+n.xz*.07-wx_touch.xy)*wx_touch.z;
	if (any(lessThan(ft_at,vec2(.01))) || any(greaterThan(ft_at,vec2(.99)))) return;
	ft_at.x *= .5;
	if (abs(n.y)<.6) finish_runs(p,ft_at,ft_fade,albedo,rough);
	vec4 ft_map = textureLod(finish_touch,ft_at,0.);
	float ft_high = p.y-ft_map.r;
	// 뒤집혀 놓인 바닥판도 있어 위아래를 가리지 않는다.
	float ft_up = smoothstep(.55,.85,abs(n.y));
	if (ft_map.g>.6 || ft_high>.65 || ft_high<-.10) return;
	// 윗면은 닿는 높이에 있는 것만 바닥으로 친다. 물건의 윗면에는 앉히지 않는다.
	ft_fade *= mix(1.,1.-smoothstep(.05,.09,abs(ft_high)),ft_up);
	float ft_grain = texture(finish_detail,q*1.9+.31).b-.5;
	float ft_clump = texture(finish_detail,q*.43+.67).b-.5;
	float ft_broad = finish_noise(p.xz*1.3+p.y)-.5;
	float ft_broken = 1.5*ft_grain+1.7*ft_clump;
	float ft_edge = max(mix(ft_high,ft_map.g,ft_up),0.);
	float ft_wide = mix(.20,.34,ft_map.b)*mix(1.,.62,ft_up)*(1.+1.1*ft_broad);
	float ft_soil = 1.-smoothstep(.15,1.,ft_edge/max(ft_wide*(1.+1.3*ft_broken),.015));
	float ft_line = 1.-smoothstep(.006,.055,ft_edge+.03*ft_broken);
	float ft_lum = dot(albedo,vec3(.2126,.7152,.0722));
	// 밝은 벽에서는 같은 때도 도드라지므로 조금 덜 앉힌다.
	float ft_most = mix(.72,.56,smoothstep(.25,.55,ft_lum))*mix(.7,1.,ft_map.a)*mix(1.,clamp(.72+1.1*ft_clump+.5*ft_broad,.2,1.),ft_up);
	// 벽은 제 색이 비치게 물들고, 바닥은 고인 흙이 덮는다.
	vec3 ft_mud = mix(albedo*vec3(.44,.39,.31)+vec3(.018,.014,.009),vec3(.082,.068,.048)*(1.+.9*ft_grain)+albedo*.24,.65*ft_up);
	albedo = mix(albedo,ft_mud,ft_soil*ft_most*ft_fade);
	albedo *= 1.-.42*ft_line*ft_fade;
	// 이끼는 비가 들고 그늘진 이음선에 덩어리로 앉는다.
	float ft_moss = smoothstep(.30,.75,ft_map.b)*ft_map.a*(1.-smoothstep(.25,.85,ft_edge/max(ft_wide,.02)));
	ft_moss *= smoothstep(.02,.22,ft_broad+.9*ft_clump+.35*ft_grain);
	albedo = mix(albedo,vec3(.066,.082,.030)*(1.+1.6*ft_grain),ft_moss*.72*ft_fade);
	rough = mix(rough,.95,max(ft_soil*.8,ft_moss)*ft_fade);
	// 흙이 덮인 자리는 하늘빛을 되비치지 않는다.
	specular *= 1.-.8*max(ft_soil*ft_most,ft_moss)*ft_fade;
	// 벽 밑동에 흙이 비스듬히 쌓여 날카로운 모서리가 무뎌진다.
	n = normalize(n+vec3(0.,.8,0.)*ft_line*(1.-ft_up)*ft_fade);
}

void finish_surface(vec3 vertex,vec3 view,mat4 to_world,mat4 to_view,inout vec3 normal,inout vec3 albedo,inout float rough,inout float specular,float now) {
	// 판석 바닥(StreetSlab)은 거칠기의 정수 자리에 이음매의 깊이를 실어 보낸다. 2는 판, 10은 이음매 한가운데.
	float fw_slab = floor(rough+.002)-1.;
	if (fw_slab>=1.) rough = fract(rough);
	// 재질마다 들쭉날쭉하던 흑백의 끝을 실제 물건의 범위로 모은다.
	float lum = dot(albedo,vec3(.2126,.7152,.0722));
	albedo = mix(albedo,vec3(lum),.10*smoothstep(.25,.6,(max(albedo.r,max(albedo.g,albedo.b))-min(albedo.r,min(albedo.g,albedo.b)))));
	albedo = clamp(albedo,vec3(.018),vec3(.80));
	// 둘레가 또렷이 비치는 유리(GlassGleam)에 결을 얹으면 비친 풍경이 뭉개진다.
	if (rough<.03) return;
	float dist = length(vertex);
	float near = 1.-smoothstep(6.,18.,dist);
	float coarse = smoothstep(.45,.92,rough);
	vec3 p = (to_world*vec4(vertex,1.)).xyz;
	vec3 n = normalize(mat3(to_world)*normal);
	vec2 q = finish_plane(p,n);
	finish_gloss(q,clamp(dot(view,normal),0.,1.),dist,rough,specular);
	float ft_fade = wx_touch.w>0. ? wx_touch.w*(1.-smoothstep(20.,32.,length(vertex))) : 0.;
	// 멀고 마른 면은 결이 보이지 않으므로 여기서 끝낸다.
#ifdef AGED
	float fade = 1.-smoothstep(35.,60.,length(vertex));
	if (fade<=0. && wx_wet.x<=0. && ft_fade<=0.) return;
#else
	if (near<=0. && wx_wet.x<=0. && ft_fade<=0.) return;
#endif
	float lie = n.y;
	float bite = 1.;
#ifdef AGED
	if (fade>0.) finish_age(p,n,q,coarse,fade,albedo,rough,specular,bite);
#endif
	if (ft_fade>0.) finish_seam(p,q,ft_fade,n,albedo,rough,specular);
	if (near>0.) {
		// 거친 면일수록 결이 깊다. 매끈한 칠과 쇠는 거의 평평하게 둔다.
		vec3 detail = texture(finish_detail,q*.83).rgb-.5;
		vec3 side = abs(n.y)>.7 ? vec3(1.,0.,0.) : normalize(vec3(n.z,0.,-n.x));
		side = normalize(side-n*dot(side,n));
		vec3 up = cross(n,side);
		n = normalize(n+(side*detail.x+up*detail.y)*mix(.12,1.15,coarse)*near*bite*finish_relief);
		rough = clamp(rough+detail.b*.12*near*finish_relief,.05,1.);
	}
	float far = smoothstep(8.,40.,length(vertex));
	float wet = wx_wet.x;
	float fw_in = wet>0. ? finish_open(p,n,far) : 0.;
	wet *= fw_in;
	float fw_gloss = 1.;
	if (wet>0. && wx_wet.x<.995) {
		// 멀리서는 얼룩이 자글거리므로 고르게 옅어진다.
		vec2 fw_left = mix(finish_drying(finish_dries(p,fw_in,lie)),vec2(smoothstep(.12,.55,wx_wet.x)),far);
		wet = fw_in*fw_left.x;
		fw_gloss = fw_left.y;
	}
	if (wet>0.) {
		float flat_up = smoothstep(.55,.95,n.y);
		// 낮고 평평한 곳에만 얕게 고인다. 벽은 세로로 젖은 줄이 진다.
		// 지붕이나 비탈에는 고이지 않는다. 멀리서는 하얗게 뭉치므로 옅어진다.
		float level = smoothstep(.975,.996,lie)*(1.-.85*far);
		float pool = level*smoothstep(.02,.35,wet)*(1.-finish_drain);
		// 지붕 밑으로 들이친 비는 바닥을 적실 뿐 고이지 않는다.
		pool *= smoothstep(.45,.95,fw_in);
		// 물이 마를수록 웅덩이가 가운데로 줄어든다.
		float fw_shore = finish_shore(wx_wet.x,wx_wet.y);
		if (pool>0.) pool *= smoothstep(fw_shore,fw_shore+.2,finish_basin(p.xz));
		// 판석은 돌이 먼저 넓게 짙어지고 물은 낮은 이음매에만 고인다.
		if (fw_slab>=1.) pool = level*fw_in*(1.-finish_drain)*smoothstep(.45,.9,wet)*(fw_slab-1.)/8.;
		float streak = .35;
		if (flat_up<.5 && far<.99) streak = smoothstep(.35,.75,finish_noise(q*vec2(6.,.5)));
		streak *= 1.-step(.5,flat_up);
		float damp = wet*(n.y<-.3 ? 0. : mix(clamp(.35+.4*streak-dot(n.xz,wx_wind.xy)*wx_wind.z*.10*wx_wet.z,.1,1.),1.,flat_up));
		// 물을 먹는 재질일수록 짙어진다. 벽은 물이 흘러내려 바닥만큼 짙어지지 않는다.
		albedo *= mix(1.,mix(.88,mix(.76,.60,flat_up),coarse),damp);
		rough = mix(rough,mix(rough*.6,mix(mix(.19,.50,far),.62,finish_drain),flat_up),damp*mix(.25,1.,fw_gloss));
		rough = mix(rough,.07,pool);
		n = normalize(mix(n,vec3(0.,1.,0.),pool*.93));
		if (wx_wet.z>0. && level>.5) {
			float close = 1.-smoothstep(7.,15.,length(vertex));
			// 고이지 않은 젖은 바닥에도 얇은 물막이 있어 옅게 인다.
			if (close>0.) {
				vec3 wave = finish_ring(p.xz*3.6,now,wx_wet.y)*close*wx_wet.z*wet*(1.-finish_drain);
				n.xz += wave.xy*mix(.07,.26,pool)*mix(1.,.6,wx_wet.y);
				// 물마루가 하늘을 받아 옅게 빛난다. 비친 모습을 일그러뜨리는 일은 Mirror.gdshader 가 한다.
				albedo += vec3(.09,.10,.105)*wave.z*pool*mix(1.,.6,wx_wet.y);
				n = normalize(n);
				// 물결마다 해가 하얗게 튀지 않게 조금 흐린다.
				rough = max(rough,.24*min(1.,length(wave.xy)*1.2));
			}
		}
		if (wx_wet.y>.3) {
			// 센 비에는 비탈을 따라 얇은 물이 주름지며 흘러내린다. lie 는 결을 더하기 전 면의 기울기다.
			vec2 fw_down = normalize((to_world*vec4(normal,0.)).xz+vec2(1e-5,0.));
			vec2 fw_at = vec2(dot(p.xz,vec2(-fw_down.y,fw_down.x)),dot(p.xz,fw_down));
			float fw_on = smoothstep(.9985,.988,lie)*flat_up*wet*(1.-finish_drain)*(1.-far)*smoothstep(.3,.9,wx_wet.y);
			vec3 fw_wave = texture(finish_detail,vec2(fw_at.x*.9,fw_at.y*.28-now*.5)).rgb-.5;
			n = normalize(n+vec3(fw_wave.x,0.,fw_wave.y)*.8*fw_on);
			// 쏟아지는 비에 튄 물이 길을 희뿌옇게 덮어 거울 같은 비침이 사라진다.
			float fw_churn = damp*flat_up*smoothstep(.45,1.,wx_wet.y);
			rough = mix(rough,.40+fw_wave.b*.5,fw_churn*.75);
			albedo = mix(albedo,vec3(.13,.134,.138),fw_churn*(.35+.3*fw_wave.b));
		}
		// 좁은 골목에서는 담만 비쳐 물이 검은 얼룩으로 보인다. 비스듬히 볼수록 흐린 하늘빛을 조금 섞는다.
		float graze = 1.-max(dot(view,mat3(to_view)*n),0.);
		albedo = mix(albedo,vec3(.24,.27,.30),.35*pool*graze*graze);
		// 둘레의 집과 담이 비치는 일은 Mirror.gdshader 가 한다. 여기서 하늘을 세게 비추면 좁은 골목이 눈 덮인 듯 하얘진다.
		specular = mix(specular,mix(.34,.16,far),max(damp*fw_gloss*flat_up*(1.-finish_drain),pool));
	}
	normal = normalize(mat3(to_view)*n);
}

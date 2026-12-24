shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

#include "res://shaders/CloudField.gdshaderinc"
#include "res://shaders/Breeze.gdshaderinc"
global uniform vec4 wx_rain;
uniform vec3 sun_ray;
uniform float sun_strength = 1.;
// 보는 사람 자리를 구름이 가린 몫. 그만큼은 weather/Sky.gd 가 햇빛을 직접 줄인다.
uniform float here_shade = 0.;
uniform float cloud_cover = 0.;
uniform float cloud_part = 1.;
uniform bool fine_detail = false;
// 잎이 많은 숲에서는 잎 사이마다 틈으로 읽혀 온통 푸르게 덮이므로 줄인다.
uniform float crease_most = .52;
// 처마 밑, 벽 아래, 골목 안쪽처럼 하늘이 적게 보이는 곳의 넓은 그늘. 0이면 계산하지 않는다.
uniform float wide_shade = 0.;
// 낮은 곳에 엷게 깔린 안개(world/Air.gd). 0이면 계산하지 않는다.
uniform float haze = 0.;
uniform vec3 haze_tint : source_color = vec3(.7);
// 해를 바라볼 때의 볕줄기를 보통 화질에서도 그린다.
uniform bool beams = false;
// 먼 비의 장막. 거리가 다른 세 겹의 가는 줄기를 깊이에 맞춰 그린다. 0이면 계산하지 않는다.
uniform float curtain = 0.;
// 바닥과 차 지붕 위에 깔리는 물보라. 0이면 계산하지 않는다.
uniform float spray = 0.;
// 안개가 가리는 끝과 짙어지는 거리(m)
uniform float haze_most = .6;
uniform float haze_reach = 38.;
// 비구름은 위로 갈수록 어둡다. 안개가 그 앞의 하늘보다 밝게 뜨지 않게 올려다보는 만큼 함께 어둡게 한다.
uniform float haze_dusk = 0.;
uniform vec3 curtain_tint : source_color = vec3(.70,.75,.79);
uniform sampler2D finish_cover : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 finish_area = vec4(0.);

float rain_chance(vec2 p) {
	vec3 q = fract(p.xyx*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float mist_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(rain_chance(i),rain_chance(i+vec2(1.,0.)),f.x),mix(rain_chance(i+vec2(0.,1.)),rain_chance(i+1.),f.x),f.y);
}

// 바람이 바닥의 물보라를 훑고 가며 길게 끄는 결. 결은 바람 쪽으로 늘어나고 바람만큼 빠르게 흐른다.
float swept(vec2 at) {
	vec2 q = (at-wx_run.xy)*1.35;
	vec2 along = wx_wind.xy*.95;
	float n = mist_noise(q)+mist_noise(q+along)+mist_noise(q+along*2.)+mist_noise(q+along*3.);
	return smoothstep(.32,.72,n*.25);
}

// 눈에서 far 만큼 떨어진 원통 위의 빗줄기. look 은 바라보는 쪽.
float rain_sheet(vec3 look,vec3 eye,float far,float z_m,float pixel) {
	float flat_len = length(look.xz);
	// 위아래를 똑바로 볼 때는 원통이 뒤틀리므로 옅어진다.
	float fade = smoothstep(.25,.6,flat_len)*smoothstep(far/flat_len,far/flat_len*1.15,z_m);
	if (fade<=0.) return 0.;
	vec3 p = eye+look*(far/max(flat_len,.05));
	if (textureLod(finish_cover,(p.xz-finish_area.xy)*finish_area.z,0.).r-16.>p.y) return 0.;
	// 비는 바람에 밀린 만큼 비스듬하다. 눈앞을 가로지르는 바람일 때 가장 눕는다.
	vec2 across = normalize(vec2(look.z,-look.x));
	float slant = dot(wx_rain.zw,across)/8.;
	float high = p.y;
	float round_u = atan(look.x,look.z)*far+(p.y-eye.y)*slant;
	// 한 칸에 한 줄기. 칸 폭은 두 화소보다 좁아지지 않는다.
	float wide = max(.045,pixel*far*3.);
	float column = floor(round_u/wide);
	float luck = rain_chance(vec2(column,far));
	float v = (high+TIME*(6.5+2.5*luck))/1.15+luck*13.;
	float row = floor(v);
	float here = rain_chance(vec2(column+far*7.,row));
	float x = abs(fract(round_u/wide)-.5-(here-.5)*.4);
	float y = fract(v);
	float line = (1.-smoothstep(.06,.30,x))*smoothstep(0.,.16,y)*smoothstep(.36,.18,y)*.85;
	// 돌풍을 따라 짙은 비가 띠를 이루어 지나간다.
	return line*step(.25,here)*(.4+.6*luck)*fade*clamp(.75+.5*gust_wave(p.xz),.2,1.5);
}

// 돌풍을 따라 몰려왔다 옅어지는 비의 물결. 바람이 흘러간 거리로 밀리므로 풍속이 바뀌어도 튀지 않는다.
float surge(vec2 at) {
	vec2 q = at-wx_run.xy;
	return smoothstep(.22,.78,.62*mist_noise(q*.062)+.38*mist_noise(q*.17+5.));
}

// 센 비의 뿌연 장막. 줄기는 보이지 않고, 바람에 누운 옅고 짙은 결이 흘러간다. far 는 눈에서 떨어진 거리.
float rain_veil(vec3 look,vec3 eye,float far,float z_m) {
	float flat_len = length(look.xz);
	float fade = smoothstep(.2,.6,flat_len)*smoothstep(far*.75,far*1.5,z_m*flat_len);
	if (fade<=0.) return 0.;
	vec3 p = eye+look*(far/max(flat_len,.05));
	float over = textureLod(finish_cover,(p.xz-finish_area.xy)*finish_area.z,0.).r-16.-p.y;
	fade *= 1.-smoothstep(-.6,.2,over);
	if (fade<=0.) return 0.;
	vec2 across = normalize(vec2(look.z,-look.x));
	float drift = dot(wx_rain.xy,across);
	float slant = dot(wx_rain.zw,across)/8.;
	float u = atan(look.x,look.z)*far+(p.y-eye.y)*slant-drift;
	// 위아래로 길게 늘인 결 두 겹. 가는 결일수록 빨리 떨어진다.
	float broad = mist_noise(vec2(u*.55+far,(p.y+TIME*5.)*.16));
	float fine = mist_noise(vec2(u*3.1,(p.y+TIME*8.)*.42+far));
	return fade*mix(.35,1.,smoothstep(.2,.8,broad))*mix(.6,1.,fine)*mix(.12,1.25,surge(p.xz));
}

// 불투명한 면 사이의 오목한 틈. 유리와 글씨보다 먼저 그림.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;

void vertex(){
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

float distance_at(vec2 uv, vec2 unpack_z){
	float d = textureLod(depth_map, uv, 0.).r;
	return 1. / max(.0001, dot(vec2(d,1.), unpack_z));
}

// 양쪽 기울기가 상쇄되는 평면과 멀리 떨어진 윤곽은 제외.
float crease(vec2 uv, vec2 unpack_z, float z, vec2 offset, float radius){
	vec2 dz = z - vec2(distance_at(uv+offset,unpack_z), distance_at(uv-offset,unpack_z));
	vec2 slope = dz * inversesqrt(dz*dz + vec2(radius*radius));
	float fade = 1. - smoothstep(.085,.38,max(abs(dz.x),abs(dz.y)));
	return max(0., slope.x+slope.y-.075) * fade;
}

// lens 는 화면 끝의 기울기. 행렬을 곱하지 않고 깊이만으로 자리를 되살린다.
vec3 spot_at(vec2 uv,vec2 unpack_z,vec2 lens){
	return vec3((uv*2.-1.)*lens,-1.)*distance_at(uv,unpack_z);
}

// 화면에서 깊이로 되살린 면 위에 반구를 얹고, 둘레의 물체가 가린 만큼 센다.
float enclosed(vec2 uv,vec2 unpack_z,vec2 lens,vec2 pixel,vec2 screen){
	vec3 c = spot_at(uv,unpack_z,lens);
	vec3 r = spot_at(uv+vec2(pixel.x,0.),unpack_z,lens)-c;
	vec3 l = c-spot_at(uv-vec2(pixel.x,0.),unpack_z,lens);
	vec3 u = spot_at(uv+vec2(0.,pixel.y),unpack_z,lens)-c;
	vec3 d = c-spot_at(uv-vec2(0.,pixel.y),unpack_z,lens);
	vec3 n = normalize(cross(abs(r.z)<abs(l.z) ? r : l,abs(u.z)<abs(d.z) ? u : d));
	n *= dot(n,c)>0. ? -1. : 1.;
	// 방향은 고정하고 거리만 한 칸 안에서 흔든다. 점무늬가 눈에 띄지 않는다.
	float jitter = fract(52.9829189*fract(dot(screen,vec2(.06711056,.00583715))));
	float reach = min(.75/(abs(lens.y)*-c.z),.30);
	float sum = 0.;
	for (int i=0;i<10;i++) {
		float t = (float(i)+.25+.5*jitter)/10.;
		float a = float(i)*2.39996+.35*jitter;
		vec2 at = uv+vec2(cos(a)*pixel.x/pixel.y,sin(a))*reach*t*t;
		vec3 v = spot_at(clamp(at,0.,1.),unpack_z,lens)-c;
		float far = dot(v,v);
		sum += max(0.,dot(v,n)*inversesqrt(far+.0001)-.10)*(1.-smoothstep(1.2,5.,far));
	}
	return sum/10.;
}

void fragment(){
	vec2 unpack_z = vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
	float z = distance_at(SCREEN_UV,unpack_z);
	float shade = 0.;
	if(z < 28.){
		float pixel = 2.*z*INV_PROJECTION_MATRIX[1].y / VIEWPORT_SIZE.y;
		float span = clamp(floor(.085/pixel+.5),2.,10.);
		vec2 delta = span / VIEWPORT_SIZE;
		float r = span*pixel;
		shade = crease(SCREEN_UV,unpack_z,z,vec2(delta.x,0.),r)
			+ crease(SCREEN_UV,unpack_z,z,vec2(0.,delta.y),r);
		vec2 small = floor(span*.42+.5)/VIEWPORT_SIZE;
		float s = small.y*VIEWPORT_SIZE.y*pixel*1.4142;
		shade += crease(SCREEN_UV,unpack_z,z,small,s)
			+ crease(SCREEN_UV,unpack_z,z,small*vec2(1.,-1.),s);
		// 높은 해상도에서는 같은 거리를 대각선과 가로세로로 교차해 계단과 난간 밑을 부드럽게 한다.
		if (fine_detail) {
			vec2 diag = floor(span*.7071+.5)/VIEWPORT_SIZE;
			float dr = diag.y*VIEWPORT_SIZE.y*pixel*1.4142;
			vec2 near_uv = floor(span*.59+.5)/VIEWPORT_SIZE;
			float nr = near_uv.y*VIEWPORT_SIZE.y*pixel;
			shade += crease(SCREEN_UV,unpack_z,z,diag,dr)
				+ crease(SCREEN_UV,unpack_z,z,diag*vec2(1.,-1.),dr)
				+ crease(SCREEN_UV,unpack_z,z,vec2(near_uv.x,0.),nr)
				+ crease(SCREEN_UV,unpack_z,z,vec2(0.,near_uv.y),nr);
			shade *= .55;
		}
	}
	// 그늘 빛깔. 트인 곳의 푸른 기가 지붕 밑에서는 어색해 조금 눌렀다.
	ALBEDO = vec3(.013,.016,.021);
	float contact = min(crease_most,shade*.175)*(1.-smoothstep(13.,28.,z));
	if (wide_shade>0. && z<45.) {
		float dim = enclosed(SCREEN_UV,unpack_z,vec2(INV_PROJECTION_MATRIX[0].x,INV_PROJECTION_MATRIX[1].y),1./VIEWPORT_SIZE,FRAGCOORD.xy);
		float open_part = 1.-clamp(dim*wide_shade,0.,.62)*(1.-smoothstep(25.,45.,z));
		contact = 1.-(1.-contact)*open_part;
	}
	// 깊이 버퍼의 한 점에서 해를 향해 올려다본 구름을 읽는다.
	vec3 ray = (INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,1.,1.)).xyz;
	vec3 world = (INV_VIEW_MATRIX*vec4(ray*z,1.)).xyz;
	float range_m = length(ray)*z;
	vec2 uv = cloud_at(world,sun_ray);
	float cover = textureLod(summer_clouds,uv,3.4).r;
	float shade_cloud = smoothstep(.466,.686,cover+cloud_cover)*cloud_part;
	// 눈앞보다 더 가려진 곳만 어둡게 한다.
	shade_cloud = max(0.,shade_cloud-here_shade)*(1.-smoothstep(600.,2400.,range_m));
	float shadow = 1.-(1.-contact)*(1.-.42*shade_cloud*sun_strength);
	// 해를 바라볼 때만 하늘이 열린 방향을 깊이 버퍼에서 샘플링한다.
	float beam = 0.;
	vec3 light = mat3(VIEW_MATRIX)*sun_ray;
	if ((fine_detail || beams) && light.z<-.42 && sun_strength>.01 && z<120.) {
		vec4 clip = PROJECTION_MATRIX*vec4(light,0.);
		vec2 sun = clip.xy/clip.w*.5+.5;
		vec2 step_uv = (sun-SCREEN_UV)*.036;
		float open_sky = 0.;
		for (int i=1;i<=16;i++) {
			vec2 uv2 = SCREEN_UV+step_uv*float(i);
			if (any(lessThan(uv2,vec2(.002))) || any(greaterThan(uv2,vec2(.998)))) break;
			open_sky += 1.-step(.000001,textureLod(depth_map,uv2,0.).r);
		}
		beam = open_sky*.009*sun_strength*(1.-.9*here_shade)*smoothstep(1.,13.,z)*smoothstep(.53,1.,dot(normalize(ray),light));
	}
	ALPHA = shadow+beam*(1.-shadow);
	ALBEDO = mix(ALBEDO,vec3(1.,.79,.45),beam/max(.001,ALPHA));
	if (curtain>0. && finish_area.z>0.) {
		vec3 look = mat3(INV_VIEW_MATRIX)*normalize(ray);
		float grain = 2.*INV_PROJECTION_MATRIX[1].y/VIEWPORT_SIZE.y;
		grain = abs(grain);
		float rain = rain_sheet(look,CAMERA_POSITION_WORLD,11.,range_m,grain)*.52
			+ rain_sheet(look,CAMERA_POSITION_WORLD,17.,range_m,grain)*.46
			+ rain_sheet(look,CAMERA_POSITION_WORLD,27.,range_m,grain)*.40;
		// 비가 세찰수록 줄기는 묻히고 장막이 앞선다.
		float heavy = smoothstep(.8,1.65,curtain);
		rain = min(rain*curtain*mix(.8,.28,heavy),.6);
		if (heavy>0.) {
			float veil = rain_veil(look,CAMERA_POSITION_WORLD,6.,range_m)*.20
				+ rain_veil(look,CAMERA_POSITION_WORLD,13.,range_m)*.30
				+ rain_veil(look,CAMERA_POSITION_WORLD,27.,range_m)*.38;
			rain = 1.-(1.-rain)*(1.-min(veil*heavy,.8));
		}
		float wet = 1.-(1.-ALPHA)*(1.-rain);
		ALBEDO = (ALBEDO*ALPHA*(1.-rain)+curtain_tint*rain)/max(wet,.001);
		ALPHA = wet;
	}
	if (spray>0. && finish_area.z>0. && z<120.) {
		vec3 look = mat3(INV_VIEW_MATRIX)*normalize(ray);
		// 바람이 셀수록 물보라가 높이 뜨고 결이 뚜렷해진다.
		float blown = smoothstep(3.,11.,wind_speed(world));
		float deep = mix(.4,.85,blown);
		// 비를 바로 맞는 면 위 40cm 를 눈길이 비스듬히 지날수록 짙다.
		// 처마 밑 벽이 지붕으로 읽히지 않게 두 곳을 보고 낮은 쪽을 바닥으로 친다.
		// 지붕 지도의 칸이 계단으로 드러나지 않게 반 미터 격자의 네 귀퉁이를 섞는다.
		vec2 lattice = world.xz*2.-.5;
		vec2 part = smoothstep(0.,1.,fract(lattice));
		float layer = 0.;
		for (int i=0;i<4;i++) {
			vec2 corner = vec2(float(i&1),float(i>>1));
			vec2 near_at = (floor(lattice)+corner+.5)*.5-finish_area.xy;
			float ground = min(textureLod(finish_cover,(near_at-look.xz*.3)*finish_area.z,0.).r,textureLod(finish_cover,(near_at-look.xz*.85)*finish_area.z,0.).r)-16.;
			float high = world.y-ground;
			vec2 share = mix(1.-part,part,corner);
			layer += share.x*share.y*(1.-smoothstep(0.,deep,high))*smoothstep(-.35,-.05,high);
		}
		// 눈보다 높은 면은 윗면이 보이지 않는다.
		layer *= deep*smoothstep(.005,-.03,look.y);
		float gust = clamp(.75+.45*gust_fine(world.xz,2.3),.2,1.6)*mix(1.,.35+2.1*swept(world.xz),.35+.65*blown);
		float mist = mix(.14,.42,blown)*mix(.35,1.45,surge(world.xz))*spray*(1.-exp(-.9*layer*gust/max(abs(look.y),.035)))*smoothstep(2.,7.,range_m);
		float both = 1.-(1.-ALPHA)*(1.-mist);
		ALBEDO = (ALBEDO*ALPHA*(1.-mist)+curtain_tint*mist)/max(both,.001);
		ALPHA = both;
	}
	if (haze>0. && z<(curtain>0. ? 3900. : 1500.)) {
		// 멀수록, 눈높이보다 낮을수록 짙다. 가까운 바닥은 흐려지지 않는다.
		// 센 비는 높은 곳에서도 내리므로 먼 산까지 고르게 가린다.
		float low = exp(-clamp((world.y-CAMERA_POSITION_WORLD.y+1.)*mix(.07,.001,curtain>0. ? smoothstep(.25,.7,haze) : 0.),-.12,4.));
		// 지붕 밑을 지나는 거리는 덜 흐리다. 눈길을 여덟 번 짚어 트인 몫을 센다.
		float outside = 1.;
		if (finish_area.z>0.) {
			vec3 reach_to = world-CAMERA_POSITION_WORLD;
			reach_to *= min(1.,110./range_m);
			float jitter = fract(52.98*fract(dot(FRAGCOORD.xy,vec2(.0671,.00584))));
			float open_steps = 0.;
			for (int i=0;i<8;i++) {
				vec3 q = CAMERA_POSITION_WORLD+reach_to*(float(i)+jitter)/8.;
				open_steps += step(textureLod(finish_cover,(q.xz-finish_area.xy)*finish_area.z,0.).r-16.,q.y+.4);
			}
			outside = mix(.16,1.,open_steps/8.);
		}
		float mist = haze*(1.-exp(-max(range_m-6.,0.)*outside/haze_reach))*low;
		mist = min(mist,haze_most);
		vec3 tint = haze_tint*(1.-haze_dusk*smoothstep(.02,.40,(world.y-CAMERA_POSITION_WORLD.y)/range_m));
		// 그늘 위에 안개를 겹친 결과를 한 번에 섞는다.
		float both = 1.-(1.-ALPHA)*(1.-mist);
		ALBEDO = (ALBEDO*ALPHA*(1.-mist)+tint*mist)/max(both,.001);
		ALPHA = both;
	}
}

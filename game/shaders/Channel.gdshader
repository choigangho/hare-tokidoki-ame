shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D shore : hint_default_white, filter_linear, repeat_disable;
uniform sampler2D relief : hint_default_black, filter_linear, repeat_disable;
uniform vec4 ferry;
uniform vec4 tug = vec4(-5000.,-5000.,1.,0.);
uniform vec2 tug_wake[8];
uniform float thrust;
uniform vec4 berth = vec4(-5000.,-5000.,1.,0.);
varying vec2 sea;
void vertex() {
	sea = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 b = floor(p);
	vec2 u = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(hash(b),hash(b+vec2(1,0)),u.x),mix(hash(b+vec2(0,1)),hash(b+vec2(1,1)),u.x),u.y);
}
float wave(vec2 p) {
	return sin(p.x+sin(p.y*0.27))*cos(p.y+cos(p.x*0.32));
}
// 수면에서 시선을 위로 꺾어 맞은편 지형과 수관에 닿는지 본다.
// 첫 표본은 해안까지의 최단 거리에서 시작하고 먼 산으로 갈수록 간격을 벌린다.
float bank_image(vec2 ray, float slope, float deep, float jitter) {
	float reach = max(3.,deep*212.5-6.);
	float cover = 0.;
	float stride = 9.;
	for (int i=0;i<14;i++) {
		float step_m = reach+stride*jitter;
		vec2 at = sea+step_m*ray;
		vec2 uv = (vec2(at.x,-at.y)+vec2(2105.,2205.))/vec2(4560.,3610.);
		float roof = textureLod(relief,uv,0.).r*255.;
		float height = step_m*slope;
		float hit = smoothstep(-1.4,2.1,roof-height)*smoothstep(.25,3.,roof);
		cover = max(cover,hit*(1.-smoothstep(64.,540.,step_m)));
		reach += stride;
		stride *= 1.22;
	}
	return cover;
}

// 배의 길이와 폭을 바라보는 방향에 투영해, 옆에서 본 선실과 뱃머리의 폭을 달리한다.
vec3 ferry_image(vec3 tone, vec2 ray, vec2 rel, float slope, vec2 chop) {
	float ahead = -dot(rel,ray);
	if (ahead<1. || ahead>640.) {
		return tone;
	}
	vec2 side = vec2(-ray.y,ray.x);
	vec2 facing = abs(vec2(dot(side,ferry.zw),dot(ray,ferry.zw)));
	float span_m = dot(facing,vec2(14.4,5.));
	float depth_m = dot(facing,vec2(5.,14.4));
	float x = abs(dot(rel,side)+chop.x*min(5.,1.1+.055*ahead));
	float y = (ahead-depth_m)*slope+chop.y*1.7;
	float body = (1.-smoothstep(span_m-1.,span_m+1.,x))*(1.-smoothstep(1.6,2.2,y));
	float cabin = (1.-smoothstep(-.6,.6,x-dot(facing,vec2(9.7,4.))))*(1.-smoothstep(4.5,5.1,y));
	float bridge = (1.-smoothstep(2.8,4.,x))*(1.-smoothstep(6.6,7.6,y));
	vec3 tint = mix(vec3(.26,.051,.026),vec3(.03,.16,.155),smoothstep(1.3,2.,y));
	tint = mix(tint,vec3(.62,.68,.64),.78*smoothstep(2.9,4.5,y));
	float fade = smoothstep(-.4,.45,y)*(1.-smoothstep(46.,305.,ahead));
	return mix(tone,tint,max(body,max(cabin,bridge))*.62*fade);
}

// 안벽의 윗면보다 높이 보이는 등실과 기둥만 색을 드리운다.
vec3 pier_image(vec3 tone, vec2 ray, vec2 offset, float slope, vec2 chop, vec3 paint) {
	float ahead = dot(offset,ray);
	float height = ahead*slope+chop.y*1.35;
	float side = abs(dot(offset,vec2(-ray.y,ray.x))+chop.x*(.65+ahead*.092));
	float edge = 1.-smoothstep(.42,1.1+ahead*.026,side);
	float visible = smoothstep(1.94,2.84,height)*(1.-smoothstep(8.,9.1,height));
	return mix(tone,paint,edge*visible*.67*(1.-smoothstep(24.,92.,ahead)));
}

// 가까운 항적 구간을 따라 물거품이 넓어진다. 선회할 때도 선미와 항적이 이어진다.
vec3 tug_surface(vec3 tone,vec2 ray,float slope,vec2 chop,float foam){
	vec2 offset = sea-tug.xy;
	float ahead = -dot(offset,ray);
	if(ahead>0. && ahead<205.){
		vec2 side = vec2(-ray.y,ray.x);
		float span_m = 3.4+6.1*abs(dot(side,tug.zw));
		float x = abs(dot(offset,side)+chop.x*(.63+.038*ahead));
		float h = max(0.,ahead-span_m*.55)*slope+chop.y*1.27;
		float hull = (1.-smoothstep(span_m-.6,span_m+1.,x))*(1.-smoothstep(1.32,2.49,h));
		float cabin = (1.-smoothstep(2.3,4.86,x))*(1.-smoothstep(5.3,6.45,h));
		vec3 paint = mix(vec3(.017,.089,.101),vec3(.64,.71,.63),smoothstep(1.6,2.9,h));
		paint = mix(paint,vec3(.735,.42,.13),smoothstep(4.8,5.6,h));
		tone = mix(tone,paint,.65*max(hull,cabin)*(1.-smoothstep(42.,205.,ahead)));
	}
	if(dot(offset,offset)>5184.)return tone;
	float along = dot(offset,tug.zw);
	float across = abs(dot(offset,vec2(-tug.w,tug.z)));
	float shadow = (1.-smoothstep(8.,12.,abs(along)))*(1.-smoothstep(3.,6.,across+chop.x));
	tone *= 1.-.64*shadow;
	float dist = 1e5;
	float trail = 0.;
	for(int i=0;i<7;i++){
		vec2 a = sea-tug_wake[i];
		vec2 b = tug_wake[i+1]-tug_wake[i];
		float u = clamp(dot(a,b)/max(.01,dot(b,b)),0.,1.);
		vec2 delta = a-b*u;
		float d = dot(delta,delta);
		if(d<dist){
			dist = d;
			trail = float(i)+u;
		}
	}
	float speed = length(tug_wake[1]-tug_wake[0])/9.;
	// 항적이 오래될수록 잔물결이 희게 부서진 자리를 잠식한다.
	float age = smoothstep(1.25,7.,trail);
	float bubbles = noise(sea*vec2(1.68,1.32)+vec2(-.17,.22)*TIME);
	float swirl = noise(sea*.46+chop*.35+TIME*.054);
	float radius = sqrt(dist)+foam*1.74+(swirl-.5)*(1.15+3.5*age);
	float bow = (1.-smoothstep(.23,1.45,abs(across-3.76+.213*along+foam)))*smoothstep(-3.,1.,along)*(1.-smoothstep(8.,11.,along));
	float axis = radius-3.42-1.95*trail*speed;
	float ripple_edge = abs(axis+.57*sin(4.2*trail+chop.y));
	float crest = (1.-smoothstep(.24,1.92,ripple_edge))*smoothstep(-2.,0.,-along);
	float inner = (1.-smoothstep(.22,1.47,abs(axis+2.2)))*smoothstep(1.,3.,trail);
	float jet = radius/(1.1+.54*trail);
	float churn = smoothstep(7.,10.,-along)*(1.-smoothstep(.24,1.65,jet));
	float broken = smoothstep(.1+.38*age,.68+.14*age,.45*swirl+.39*bubbles+.16*foam+.12);
	float wake = max(churn,max(crest,inner*.53))*(1.-age)*(.23+.77*broken);
	return mix(tone,vec3(.92,.986,.935),speed*max(bow,wake)*(.75+.23*foam));
}

void fragment() {
	float d = length(VERTEX);
	float t = mod(TIME,3600.0);
	vec2 p = vec2(sea.x*0.955+sea.y*0.298,sea.y*0.955-sea.x*0.298);
	float ripple = noise(p*vec2(.35,1.18)+vec2(.22,.31)*t)*2.0-1.0;
	float swell = wave(sea*vec2(.054,.28)-vec2(.083,.21)*t);
	float glitter = noise(p*vec2(.59,2.69)-vec2(.05,.47)*t);
	float shine = smoothstep(1.25,1.87,ripple*.74+glitter+0.48*swell);
	vec3 tone = mix(vec3(.061,.232,.254),vec3(.175,.384,.44),.46+.27*swell+.19*ripple);
	vec2 uv = (vec2(sea.x,-sea.y)+vec2(2105.,2205.)+vec2(ripple*3.,swell*2.))/vec2(4560.,3610.);
	float deep = texture(shore,uv).r;
	float bank = 1.0-smoothstep(.03,.34,deep);
	float breeze = noise(p*vec2(.009,.032)+t*.016);
	tone *= mix(vec3(.60,.78,.76),vec3(.89,1.,1.),deep)*(.86+.24*breeze);
	tone = mix(tone,vec3(.034,.11,.098),bank*(.52+.17*ripple));
	tone += vec3(.59,.60,.55)*shine*(1.-bank*.78)*(1.0-smoothstep(390.0,840.0,d));
	vec2 sight = sea-CAMERA_POSITION_WORLD.xz;
	float range_m = max(.01,length(sight));
	vec2 bearing = sight/range_m;
	float slope = max(.0,CAMERA_POSITION_WORLD.y-.25)/range_m;
	float streak = noise(p*vec2(.035,.329)+vec2(-.013,.089)*t);
	vec2 chop = vec2(.74*ripple+.39*swell,glitter-.5+.68*ripple+.36*(streak-.5));
	if (d<1250. && slope<.39) {
		vec2 ray = bearing+vec2(-bearing.y,bearing.x)*chop.x*.071;
		float tilted = max(.001,slope*(1.+.44*chop.y)+.082*chop.y);
		float image = bank_image(ray,tilted,deep,clamp(.47+.41*chop.x,.04,.96));
		float strength = .69*(1.-smoothstep(.07,.39,slope))*(1.-smoothstep(650.,1250.,d));
		tone = mix(tone,vec3(.037,.119,.112)+tone*.13,image*strength);
	}
	// 배와 안벽이 드리우는 그늘. 물결의 방향에 맞춰 가장자리만 흔들린다.
	vec2 offset = sea-berth.xy;
	if (dot(offset,offset)<676.) {
		vec2 local = vec2(dot(offset,berth.zw),dot(offset,vec2(-berth.w,berth.z)));
		float ripple2 = noise(local*vec2(1.8,6.4)+vec2(-.33,.64)*t)-.5;
		float land = (1.-smoothstep(-1.95,.49,local.y+.33*ripple2))*(1.-smoothstep(17.6,19.,abs(local.x+2.4)));
		float hull = length((local-vec2(.09,.04)+vec2(ripple*.19,ripple2*.38))/vec2(4.69,1.51));
		tone *= 1.-.54*max(land,1.-smoothstep(.58,1.43,hull));
		float glint = smoothstep(.26,.53,ripple2+.18*glitter);
		tone += vec3(.39,.46,.46)*glint*(1.-smoothstep(.05,.4,abs(hull-.88)));
	}
	// 부두와 같은 좌표계에서 양쪽 안벽까지 거리를 잰다.
	if (dot(offset,offset)<16384.) {
		vec2 across_pier = vec2(-berth.w,berth.z);
		vec2 quay = vec2(dot(offset,berth.zw),dot(offset,across_pier))+vec2(2.4,17.935);
		vec2 ray = vec2(dot(bearing,berth.zw),dot(bearing,across_pier));
		vec2 left = max(abs(quay-vec2(-52.5,30.5))-vec2(23.5,12.5),vec2(0.));
		vec2 right = max(abs(quay-vec2(74.,32.5))-vec2(28.,12.5),vec2(0.));
		float gap = min(length(left),length(right));
		tone *= .47+.53*smoothstep(.15,6.8,gap+chop.x*.98);
		tone = pier_image(tone,ray,vec2(-31.5,40.)-quay,slope,chop,vec3(.39,.062,.039));
		tone = pier_image(tone,ray,vec2(49.,42.)-quay,slope,chop,vec3(.74,.71,.64));
	}
	// 수리장 선체 아래 그늘과 파도에 끊어지는 반영. 선체 앞면까지 시선을 연장한다.
	vec2 yard = sea-vec2(342.,271.);
	if (abs(yard.x)<36. && abs(yard.y)<15.) {
		float edge = max(abs(yard.x)-26.,abs(yard.y)-5.+max(0.,-yard.x-14.)*.29);
		tone *= 1.-.65*(1.-smoothstep(-.7,5.,edge+ripple*1.35));
	}
	if (sight.y>0. && sea.y<266. && sea.y>55.) {
		float ratio = (266.-sea.y)/max(.01,sight.y);
		vec2 image = vec2(sea.x+ratio*sight.x,(CAMERA_POSITION_WORLD.y-.25)*ratio);
		image += vec2(4.*ripple+2.*swell,1.35*ripple+2.2*glitter-.97);
		float metal = (1.-smoothstep(25.,29.,abs(image.x-342.)))*(1.-smoothstep(3.6,6.,image.y));
		float cabin = (1.-smoothstep(3.,6.,abs(image.x-362.)))*(1.-smoothstep(9.,13.,image.y));
		float blur = smoothstep(55.,191.,sea.y)*(.32+.22*glitter+.14*swell);
		tone = mix(tone,vec3(.043,.079,.095),metal*blur);
		tone = mix(tone,vec3(.53,.61,.61),cabin*blur*.64);
	}
	// 양방향 연락선. 항적은 출발할 때 길어지고 접안하면서 짧아진다.
	vec2 rel = sea-ferry.xy;
	tone = ferry_image(tone,bearing,rel,slope,chop);
	float along = dot(rel,ferry.zw);
	float across = abs(dot(rel,vec2(-ferry.w,ferry.z)));
	float speed = abs(thrust);
	float stern = -along*sign(thrust)-11.0;
	float turbulence = .56*ripple+.36*glitter+.18*swell;
	float trail = 1.0-smoothstep(13.0*speed,80.0*speed+.01,stern);
	float churn = smoothstep(-4.0,3.0,stern)*(1.0-smoothstep(1.3,5.8,across+1.9*turbulence));
	float bow = stern+24.0;
	float crest = abs(across-3.8-.245*bow+1.18*turbulence);
	float arms = (1.0-smoothstep(.38,2.45,crest))*smoothstep(-1.0,4.0,bow);
	float shadow = (1.0-smoothstep(11.,16.,abs(along)))*(1.0-smoothstep(4.,9.,across+ripple));
	tone *= 1.0-.57*shadow;
	tone = mix(tone,vec3(.95,1.,.96),speed*trail*max(churn,arms)*(.75+.23*turbulence));
	tone = tug_surface(tone,bearing,slope,chop,turbulence);
	// 언덕 위에서 보이는 반사광. 멀리서는 잔물결을 바람결을 따라 긴 띠로 모은다.
	float reflection = pow(max(0.,dot(bearing,vec2(.46947,.88295))),12.);
	float distant = smoothstep(93.,380.,d);
	// 언덕에서는 작은 파도가 한 픽셀보다 좁아진다. 표면에 길게 남는 바람 자국으로 묶는다.
	float gust = noise(p*vec2(.011,.087)+vec2(-.022,.056)*t+.8*breeze);
	float lane = smoothstep(.56,.84,streak*.62+gust*.38);
	float sheen = smoothstep(.34,.75,breeze)*(.038+.115*lane);
	tone += vec3(.78,.94,1.)*sheen*distant*deep*(1.-smoothstep(820.,1460.,d));
	// 같은 방향의 긴 흰 선이 생기지 않도록 큰 물결과 엇갈리는 짧은 잔물결을 겹친다.
	float cross_wave = noise(sea*vec2(.19,.137)+vec2(.089,-.131)*t);
	float spark = smoothstep(.56,.92,.56*streak+.44*cross_wave+.14*(breeze-.5));
	tone += vec3(1.,.945,.784)*reflection*distant*(.026+.32*spark)*(.38+.62*deep);
	// 멀리 내려다본 수로는 해안의 옅은 녹색에서 짙은 남색 물길로 이어진다.
	float offshore = distant*smoothstep(.12,.79,deep)*(1.-smoothstep(950.,1580.,d));
	tone *= mix(vec3(1.),vec3(.61,.81,1.02),offshore);
	tone += vec3(.98,.87,.66)*spark*reflection*offshore*.29;
	vec3 haze = mix(vec3(.354,.551,.694),vec3(.61,.764,.838),smoothstep(760.,2230.,d));
	vec2 edge = abs(sea-vec2(175.,400.))/vec2(2260.,1780.);
	float rim = max(smoothstep(.83,1.,max(edge.x,edge.y)),smoothstep(2040.,2550.,d));
	vec3 water = mix(tone,haze,1.-exp(-d*.00086));
	water = mix(water,vec3(.61,.764,.838),rim);
	ALBEDO = mix(water,vec3(.65,.795,.867),smoothstep(2490.,3170.,d));
}

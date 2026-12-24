// 실내 셰이더가 함께 쓰는 빛의 세기와 비침
uniform vec3 day = vec3(1.);
uniform vec3 tube = vec3(0.);
uniform vec3 sun = vec3(0.);
uniform vec3 safe = vec3(0.);
uniform float gain = 1.;
uniform vec3 eye = vec3(0.);
uniform float glint = 1.;         // 비침의 세기. 비친 모습을 찍을 때만 끈다
uniform float blaze = 1.;         // 젖빛 창의 세기. 화면에서는 눌러 보이므로 비친 모습을 찍을 때 제 밝기로 올린다
uniform bool probed = false;      // 구운 큐브맵(tools/rooms/probe.py)으로 비추는 방
uniform vec4 probe[2];            // 큐브맵을 찍은 자리와 천장 높이
uniform samplerCube seen_day : filter_linear_mipmap,hint_default_black;
uniform samplerCube seen_tube : filter_linear_mipmap,hint_default_black;
uniform samplerCube seen_back : filter_linear_mipmap,hint_default_black;
uniform vec4 lit = vec4(0.);      // 지학실·복도·준비실 형광등
uniform vec4 zone = vec4(0.);     // 지학실 끝, 깊이, 복도 벽, 준비실 시작
uniform vec4 high = vec4(0.);     // 창 아래·위, 천장, 창 간격
uniform vec4 west = vec4(0.);     // 복도 창 시작, 간격, 폭, 개수
uniform vec2 pane = vec2(0.);     // 창 시작, 폭
uniform bool shop = false;        // 학교가 아닌 작은 방
uniform vec4 boxes[2];            // 방 둘의 x·z 처음과 끝
uniform vec4 bulbs[6];            // 매단 등의 자리
uniform vec4 nook = vec4(0.);     // 뒷방에 매단 등의 자리. w 가 0 이면 없다
uniform vec4 wins[8];             // z=0 벽의 창. x·y 처음과 끝
uniform vec3 warm = vec3(1.);     // 등 색
uniform bool street = false;      // 젖빛 창에 바깥 거리가 어리는 가게
uniform vec4 hatch = vec4(0.);    // 가게 옆벽(boxes[0].x)의 창. z·y 처음과 끝
uniform bool arena = false;       // 체육관
uniform vec4 rows[3];             // 줄지은 창: 북쪽 위, 남쪽 위, 남쪽 아래의 시작·간격·폭·개수
uniform vec4 levels = vec4(0.);    // 위 창의 아래·위, 아래 창의 아래·위
uniform vec4 hang = vec4(0.);     // 매단 등의 첫 x, 간격, 벽에서 떨어진 거리, 높이

vec4 lamps(vec3 p) {
	if(shop)
		return lit.xxxx;
	return p.z>zone.y+.06 ? lit.yyyy : p.x>zone.w-.06 ? lit.zzzz : lit.xxxx;
}

float band(float x,float a,float b,float w) {
	return smoothstep(a-w,a+w,x)*(1.-smoothstep(b-w,b+w,x));
}

// 구운 방의 모습. 방 상자에 닿는 자리로 방향을 고쳐 가까운 벽과 창이 제자리에 비친다. 멀리 비칠수록, 거칠수록 흐린 밉을 쓴다.
vec3 echo(int i,vec3 lo,vec3 hi,vec3 p,vec3 ray,float soft) {
	vec3 way = mix(vec3(1e-4),ray,step(vec3(1e-4),abs(ray)));
	vec3 far = (mix(lo,hi,step(vec3(0.),way))-p)/way;
	float reach = max(min(far.x,min(far.y,far.z)),.0);
	vec3 to = p+ray*reach-probe[i].xyz;
	float lod = clamp(log2(1.+soft*46.*clamp(reach*.7,.25,1.)),0.,5.);
	if(i==1) {
		vec3 c = textureLod(seen_back,to,lod).rgb;
		return c*c*2.*safe;
	}
	vec3 a = textureLod(seen_day,to,lod).rgb;
	vec3 b = textureLod(seen_tube,to,lod).rgb;
	return a*a*2.*day+b*b*2.*tube*lit.x;
}

// 작은 방의 비침. 벽은 고르게, 매단 등은 둥근 빛으로 비친다.
vec3 lamplight(vec3 p,vec3 ray,float soft) {
	int i = p.z>boxes[1].y ? 1 : 0;
	vec3 seen = i==1 ? safe*.05 : day*.03+tube*lit.x*.09*smoothstep(-.6,.5,ray.y);
	vec3 lo = vec3(boxes[i].x,0.,boxes[i].y);
	vec3 hi = vec3(boxes[i].z,probe[i].w,boxes[i].w);
	if(i==1) {
		if(nook.w<.5) return seen;
		if(probed) seen = echo(1,lo,hi,p,ray,soft);
		else
		// 뒷방: 밝은 벽 띠와 매단 등 하나
		seen += safe*.17*smoothstep(-.9,-.1,ray.y)*(1.-smoothstep(.30,.80,ray.y));
		vec3 to = nook.xyz-p;
		float far = length(to);
		float r = .05+soft*.34*min(far,2.5);
		seen += safe*step(0.,dot(ray,to))*(1.-smoothstep(r*.30,r*1.3,length(cross(ray,to))))*3.*(.006/(r*r+.0025));
		return seen;
	}
	if(probed)
		seen = echo(0,lo,hi,p,ray,soft);
	else if(ray.z<-.001 && p.z>.02) {
		vec3 hit = p-ray*p.z/ray.z;
		float s = .02+soft*min(length(hit-p),4.)*.55;
		for(int k=0;k<8;k++) {
			vec4 w = wins[k];
			if(w.z<=w.x) continue;
			float across = smoothstep(w.x-s,w.x+s,hit.x)*(1.-smoothstep(w.z-s,w.z+s,hit.x));
			float along = smoothstep(w.y-s,w.y+s,hit.y)*(1.-smoothstep(w.w-s,w.w+s,hit.y));
			seen += day*(street ? .15 : .9)*across*along;
		}
	}
	if(street && !probed && ray.x<-.001) {
		vec3 hit = p+ray*(boxes[0].x-p.x)/ray.x;
		float s = .02+soft*min(length(hit-p),4.)*.55;
		seen += day*.15*band(hit.z,hatch.x,hatch.z,s)*band(hit.y,hatch.y,hatch.w,s);
	}
	for(int k=0;k<6;k++) {
		if(bulbs[k].w<.5) continue;
		vec3 to = bulbs[k].xyz-p;
		float far = length(to);
		float r = .035+soft*.30*min(far,2.5);
		float off = length(cross(ray,to));
		seen += tube*lit.x*warm*step(0.,dot(ray,to))*(1.-smoothstep(r*.35,r*1.25,off))*3.*(.0035/(r*r+.0018));
	}
	return seen;
}

float row_of(float x,vec4 r,float w) {
	float i = clamp(floor((x-r.x)/r.y+.5*(1.-r.z/r.y)),0.,r.w-1.);
	return band(x-r.x-i*r.y,0.,r.z,w);
}

// 체육관 마루의 비침. 양쪽 벽에 줄지은 창과 높이 매단 등을 센다.
vec3 arenalight(vec3 p,vec3 ray,float soft) {
	vec3 seen = day*.05+tube*lit.x*.055*smoothstep(-.6,.5,ray.y);
	if(p.x<-.02)
		return seen;
	// 무대, 벽, 천장은 미리 찍어 둔 모습으로, 창과 등은 아래에서 또렷하게 비춘다
	vec3 whole = probed ? echo(0,vec3(0.),vec3(boxes[0].z,probe[0].w,boxes[0].w),p,ray,soft) : vec3(0.);
	if(probed) seen *= .4;
	bool south = ray.z>0.;
	float reach = (south ? boxes[0].w-p.z : -p.z)/(abs(ray.z)<1e-4 ? 1e-4 : ray.z);
	vec3 k = p+ray*reach;
	float w = .02+soft*min(reach,14.)*.30;
	// 넓게 번질수록 옅어진다.
	float thin = 1.6/(1.6+w);
	if(reach>.05 && k.x>0. && k.x<boxes[0].z) {
		float up = band(k.y,levels.x,levels.y,w);
		seen += day*.85*thin*up*(south ? row_of(k.x,rows[1],w) : row_of(k.x,rows[0],w));
		if(south)
			seen += day*.16*band(k.y,levels.z,levels.w,w)*row_of(k.x,rows[2],w);
	}
	if(ray.y>0.) {
		float t = (hang.w-p.y)/ray.y;
		vec3 q = p+ray*t;
		if(t>0. && (reach<0. || t<reach)) {
			vec2 at = vec2(hang.x+hang.y*clamp(round((q.x-hang.x)/hang.y),0.,3.),q.z<boxes[0].w*.5 ? hang.z : boxes[0].w-hang.z);
			float r = .20+soft*min(t,12.)*.30;
			seen += tube*lit.x*3.4*(1.-smoothstep(r*.35,r*1.2,length(q.xz-at)))*.05/(r*r+.01);
		}
	}
	return max(seen,whole);
}

// 방을 상자로 보고 비친 자리에 창이나 형광등이 있는지 센다. 화면 비침보다 싸고 끊기지 않는다.
vec3 mirror(vec3 p,vec3 ray,float soft) {
	if(arena)
		return arenalight(p,ray,soft);
	if(shop)
		return lamplight(p,ray,soft);
	bool hall = p.z>zone.y+.06;
	bool prep = !hall && p.x>zone.w-.06;
	vec3 lo = hall ? vec3(-.75,0.,zone.y+.12) : prep ? vec3(zone.w,0.,0.) : vec3(0.);
	vec3 hi = hall ? vec3(15.06,high.z,zone.z) : prep ? vec3(14.8,high.z,zone.y) : vec3(zone.x,high.z,zone.y);
	vec3 safe_ray = mix(vec3(1e-4),ray,step(vec3(1e-4),abs(ray)));
	vec3 far = (mix(lo,hi,step(vec3(0.),safe_ray))-p)/safe_ray;
	float reach = min(far.x,min(far.y,far.z));
	vec3 q = p+ray*reach;
	float w = .015+soft*min(reach,4.)*.35;
	vec3 room = day*.09+tube*lamps(p).x*.10;
	if(prep)
		room = tube*lit.z*.10+safe*.02;
	// 지학실은 미리 찍어 둔 방을 비춘다. 창밖과 형광등은 아래에서 또렷하게 더한다
	vec3 seen = probed && !hall && !prep ? echo(0,lo,hi,p,ray,soft) : room;
	float glass = 0.;
	if(!hall && !prep && ray.z<0.) {
		vec3 k = p+ray*far.z;
		float side = band(mod(k.x,high.w),pane.x,pane.x+pane.y,w)*band(k.x,0.,zone.x,w);
		// 세로 창틀이 끊어 준다.
		float bar = abs(fract((mod(k.x,high.w)-pane.x)/pane.y*4.+.5)-.5)*pane.y/4.;
		side *= mix(1.,smoothstep(.02,.03+w,bar),1.-smoothstep(.02,.20,w));
		glass = side*band(k.y,high.x,high.y,w);
	} else if(hall && ray.z>0.) {
		vec3 k = p+ray*far.z;
		float i = floor((k.x-west.x)/west.y);
		glass = band(k.x-west.x-i*west.y,(west.y-west.z)*.5,(west.y+west.z)*.5,w)*band(k.y,high.x,high.y,w)*step(-.5,i)*step(i,west.w-.5);
	}
	seen = mix(seen,day*mix(.45,1.05,smoothstep(1.,2.2,q.y)),glass);
	if(ray.y>0. && !prep) {
		vec3 k = p+ray*far.y;
		float lampy = 0.;
		if(hall)
			lampy = band(k.z,(zone.y+zone.z)*.5-.03,(zone.y+zone.z)*.5+.15,w)*max(band(k.x,4.7,5.9,w),max(band(k.x,9.,10.2,w),band(k.x,.5,1.7,w)));
		else
			lampy = band(mod(k.x,high.w),high.w*.5-.6,high.w*.5+.6,w)*max(band(k.z,1.68,1.82,w),band(k.z,4.78,4.92,w));
		seen += tube*lamps(p).x*lampy*step(far.y,min(far.x,far.z))*4.*.07/(.07+w);
	}
	return seen;
}

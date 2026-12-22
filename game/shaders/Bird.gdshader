shader_type spatial;
// 작은 새의 깃. 몸은 짧은 깃이 비늘처럼 겹친 결, 날개와 꼬리는 깃대가 있는 긴 깃 한 장씩이다.
render_mode cull_disabled;
uniform bool quill = false;
uniform float fine = 1.;                         // 몸집이 작을수록 깃이 촘촘하다
uniform vec3 sheen : source_color = vec3(0.);    // 목에 도는 윤기
varying vec3 tint;
varying vec3 rest;
varying vec3 facing;
varying flat float own;
varying float soft;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);
}

// 어긋나게 겹친 짧은 깃 한 겹: (밝기, 가장자리)
vec2 scales(vec2 p) {
	float row = floor(p.x);
	p.y += .5*mod(row,2.)+.2*hash(vec2(row,3.));
	vec2 cell = vec2(row,floor(p.y));
	vec2 f = fract(p)-vec2(0.,.5);
	float tip = length(vec2(f.x,f.y*1.5));
	float barb = sin((f.y*9.+f.x*sign(f.y)*4.)*6.283);
	return vec2(hash(cell)+.22*barb*smoothstep(1.,.3,tip),smoothstep(.62,.95,tip));
}

void vertex() {
	tint = COLOR.rgb;
	soft = COLOR.a;
	own = quill ? UV2.x : 0.;
	rest = quill ? vec3(UV,0.) : vec3(UV,UV2.x);
	facing = NORMAL;
}

void fragment() {
	vec3 c = tint;
	float rough = .86;
	if (quill) {
		float across = rest.x;
		float along = rest.y;
		c *= .88+.22*fract(own*7.31);
		float barb = sin((along*62.-abs(across)*7.)*6.283);
		c *= 1.+.09*barb*smoothstep(1.2,.2,fwidth(along)*62.);
		c = mix(c,c*1.45+.02,smoothstep(.62,1.,abs(across))*.45);
		c *= 1.-.35*smoothstep(.10,.03,abs(across));
		c *= 1.-.25*smoothstep(-.4,-1.,across);
		rough = .7;
	} else if (soft>.06) {
		// 등·옆·배를 저마다 바로 보는 면에 펴서 결을 그린다
		vec3 n = abs(normalize(facing));
		vec2 side = scales(vec2(-rest.x*150.,rest.y*190.)*fine);
		vec2 over = scales(vec2(-rest.x*150.,rest.z*190.)*fine);
		vec2 ahead = scales(vec2(-rest.y*150.,rest.z*190.)*fine);
		n = pow(n,vec3(3.));
		vec2 s = (side*n.x+over*n.y+ahead*n.z)/(n.x+n.y+n.z);
		float near = smoothstep(.9,.25,fwidth(rest.x)*150.*fine);
		c *= mix(1.,.93+.13*s.x,near*.8);
		c *= 1.-.07*s.y*near;
		float glow = pow(clamp(dot(NORMAL,normalize(VIEW+vec3(.2,.6,.3))),0.,1.),5.);
		c += sheen*glow*smoothstep(.0,.12,tint.g-tint.r);
		// 솜털 가장자리는 빛을 머금어 부옇다
		c = mix(c,c*1.25+.03,pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.5));
	} else {
		rough = .42;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = .25;
	BACKLIGHT = quill ? c*.45 : vec3(0.);
}

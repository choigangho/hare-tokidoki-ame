shader_type spatial;
// 흰 칠이 벗겨지고 녹이 번진 난간 쇠관. 이음쇠 둘레가 가장 심하고, 녹물이 아래로 흐른다.
uniform float more = 0.;
uniform float base_y = -100.;
uniform vec3 start;
varying vec3 pos;

float hash(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise(vec3 c) {
	vec3 i = floor(c);
	vec3 f = fract(c);
	f = f*f*(3.-2.*f);
	vec4 a = vec4(hash(i),hash(i+vec3(1,0,0)),hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)));
	vec4 b = vec4(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)));
	vec4 m = mix(a,b,f.z);
	vec2 n = mix(m.xy,m.zw,f.y);
	return mix(n.x,n.y,f.x);
}

void vertex() { pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }

void fragment() {
	float near_joint;
	if (base_y>-50.) {
		float h = pos.y-base_y;
		near_joint = max(max(1.-abs(h-.29)/.15,1.-abs(h-.67)/.15),max(1.-abs(h-1.06)/.13,1.-h/.16));
	} else {
		near_joint = 1.-distance(pos,start)/.26;
	}
	float patchy = noise(pos*vec3(48.,17.,48.))*.55+noise(pos*vec3(120.,60.,120.))*.28+noise(pos*260.)*.17;
	float rust = patchy+.62*clamp(near_joint,0.,1.)+more;
	float bare = smoothstep(.66,.72,rust);
	float edge = smoothstep(.54,.66,rust)*(1.-bare);
	vec3 paint = vec3(.52,.55,.55)*(.86+.24*noise(pos*vec3(30.,9.,30.)));
	vec3 deep = mix(vec3(.060,.020,.012),vec3(.155,.052,.028),noise(pos*95.));
	deep = mix(deep,vec3(.27,.115,.055),.45*smoothstep(.62,.85,noise(pos*150.+4.)));
	vec3 col = mix(paint,vec3(.40,.24,.15),edge*.75);
	ALBEDO = mix(col,deep,bare);
	ROUGHNESS = mix(.55,.95,bare);
	SPECULAR = .35;
	// 들뜬 칠의 가장자리만 도드라지게 한다.
	vec3 view_dx = dFdx(VERTEX);
	vec3 view_dy = dFdy(VERTEX);
	float lift = (1.-bare)*.0011+noise(pos*170.)*.0007*bare;
	vec3 r1 = cross(view_dy,NORMAL);
	vec3 r2 = cross(NORMAL,view_dx);
	float det = dot(view_dx,r1);
	vec3 grad = sign(det)*(dFdx(lift)*r1+dFdy(lift)*r2);
	NORMAL = normalize(abs(det)*NORMAL-grad);
}

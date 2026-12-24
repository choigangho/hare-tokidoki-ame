shader_type spatial;
// 낱장으로 놓은 널. 칠이 남은 곳은 짙고, 비바람에 씻긴 곳은 결을 따라 맨 나무가 드러난다.
// 긴 쪽이 결의 방향이고, 널마다 자리에 따라 무늬와 짙기가 다르다.
uniform vec3 paint : source_color;
uniform vec3 bare : source_color;
// 칠이 벗겨진 정도
uniform float worn = .4;
// 땅에서 튄 물에 검게 삭은 높이. 0 이면 없다.
uniform float splash = 0.;
varying vec2 board;
varying vec2 dim;
varying float seed;
varying vec3 along;
varying vec3 across;

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
float grain(vec2 p) {
	float bend = noise(p*vec2(1.7,9.))*.035;
	vec2 q = vec2(p.x,p.y+bend);
	return noise(q*vec2(1.1,95.))*.5+noise(q*vec2(2.6,230.))*.3+noise(q*vec2(.5,38.))*.2;
}

void vertex() {
	vec3 extent = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 local = VERTEX*extent;
	bool front = abs(NORMAL.z)>.5;
	bool end = abs(NORMAL.x)>.5;
	vec2 face = front ? local.xy : (end ? local.zy : local.xz);
	dim = front ? extent.xy : (end ? extent.zy : extent.xz);
	vec3 a = normalize((MODEL_MATRIX*vec4(front||!end ? vec3(1.,0.,0.) : vec3(0.,0.,1.),0.)).xyz);
	vec3 b = normalize((MODEL_MATRIX*vec4(front||end ? vec3(0.,1.,0.) : vec3(0.,0.,1.),0.)).xyz);
	bool tall = dim.y>dim.x;
	board = tall ? face.yx : face;
	dim = tall ? dim.yx : dim;
	along = tall ? b : a;
	across = tall ? a : b;
	seed = fract(sin(dot(floor(MODEL_MATRIX[3].xyz*60.),vec3(12.99,78.23,37.72)))*4375.85);
}

void fragment() {
	vec2 p = board+vec2(seed*37.,seed*11.);
	float g = grain(p);
	float slip = .0016;
	float lift = grain(p+vec2(0.,slip))-g;
	float near = 1.-smoothstep(.0015,.006,fwidth(board.y));
	float wash = noise(p*vec2(.42,8.))*.55+noise(p*vec2(1.1,27.))*.45;
	float peel = smoothstep(.62-.34*worn,.86-.34*worn,wash*.62+g*.38);
	vec3 tone = paint*(.62+.55*seed)*(.62+.72*g);
	tone = mix(tone,bare*(.55+.8*g),peel*(.35+.65*worn));
	if (splash>0.) {
		// 널 아래 끝에서 물이 튄 자리
		float foot = board.x+dim.x*.5;
		float rot = (1.-smoothstep(splash*.3,splash,foot+.25*splash*(noise(p*vec2(3.,31.))-.5)))*(.45+.55*noise(p*vec2(4.,60.)));
		tone = mix(tone,vec3(.018,.014,.012),rot*.8);
	}
	// 널 사이 홈으로 어두워지는 가장자리
	float rim = dim.y*.5-abs(board.y);
	tone *= mix(.42,1.,smoothstep(.0,.006,rim));
	vec3 world = normalize(NORMAL);
	NORMAL = normalize(world-(VIEW_MATRIX*vec4(across,0.)).xyz*lift*1.5*near);
	ALBEDO = tone;
	ROUGHNESS = mix(.62,.9,peel);
	SPECULAR = .3;
}

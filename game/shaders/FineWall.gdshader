shader_type spatial;
// 가는 줄이 촘촘한 벽. 줄을 상자로 하나씩 세우면 몇 걸음 밖에서 물결무늬로 뭉개지고 그림자도 얼룩진다.
// 0 잔 타일(정사각), 1 골함석(세로 골)
uniform int weave = 0;
uniform vec3 tint : source_color;
uniform vec3 grout : source_color = vec3(.4);
uniform float cell = .05;
varying vec3 place;
varying vec3 facing;

float rnd(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	bool flat_top = abs(facing.y)>.7;
	vec3 along = flat_top ? vec3(1.,0.,0.) : normalize(vec3(facing.z,0.,-facing.x));
	vec3 up = flat_top ? vec3(0.,0.,1.) : vec3(0.,1.,0.);
	vec2 p = vec2(dot(place,along),dot(place,up))/cell;
	vec2 px = max(fwidth(p),vec2(1e-4));
	vec3 n = facing;
	if (weave==0) {
		// 화소보다 가는 줄눈은 사라지지 않고 넓이만큼 옅게 섞인다.
		const float JOINT = .13;
		vec2 wide = clamp(vec2(JOINT),px,vec2(.5));
		vec2 blur = px*1.5;
		vec2 off = 1.-abs(fract(p)*2.-1.);
		vec2 line = (1.-smoothstep(wide-blur,wide+blur,off))*clamp(JOINT/wide,vec2(0.),vec2(1.));
		line = mix(line,vec2(JOINT),clamp(px*2.-1.,vec2(0.),vec2(1.)));
		float joint = mix(line.x,1.,line.y);
		float near = 1.-smoothstep(.25,.7,max(px.x,px.y));
		vec2 id = floor(p);
		ALBEDO = mix(tint*(1.+(rnd(id)-.5)*.13*near),grout,joint);
		// 장마다 조금씩 다르게 기울어 볕이 드는 쪽에서 몇 장씩 반짝인다.
		vec2 lean = (vec2(rnd(id+7.),rnd(id+13.))-.5)*.05*near;
		n = normalize(facing+along*lean.x+up*lean.y);
		ROUGHNESS = mix(.42,.92,joint)+.12*(1.-near);
		SPECULAR = mix(.5,.25,joint);
	} else {
		float near = 1.-smoothstep(.22,.62,px.x);
		float wave = p.x*TAU;
		n = normalize(facing-along*cos(wave)*.62*near);
		ALBEDO = tint*mix(.90,.76+.28*(.5+.5*sin(wave)),near);
		ROUGHNESS = mix(.58,.44,near);
		SPECULAR = .5;
	}
	NORMAL = normalize(mat3(VIEW_MATRIX)*n);
}

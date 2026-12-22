shader_type spatial;
// 선로 위 길을 받치는 옹벽. UV.x 는 벽을 따라간 거리(m), UV.y 는 밑에서 잰 높이(m).
// COLOR.r 이 1이면 육교 옆의 매끈한 콘크리트, 0이면 줄눈을 바른 막돌담이다. COLOR.g 는 위 갓돌까지 남은 높이다.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5453);
}

// x 돌 가장자리까지 거리, y 돌마다 다른 값
vec2 stones(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 near = vec2(0.);
	vec2 id = vec2(0.);
	float best = 9.;
	for (int j=-1;j<=1;j++) for (int i=-1;i<=1;i++) {
		vec2 g = vec2(float(i),float(j));
		vec2 r = g+.12+.76*hash(cell+g)-f;
		float d = dot(r,r);
		if (d<best) { best = d; near = r; id = cell+g; }
	}
	float edge = 9.;
	for (int j=-1;j<=1;j++) for (int i=-1;i<=1;i++) {
		vec2 g = vec2(float(i),float(j));
		vec2 r = g+.12+.76*hash(cell+g)-f;
		if (dot(r-near,r-near)>.0001) edge = min(edge,dot(.5*(near+r),normalize(r-near)));
	}
	return vec2(edge,hash(id+3.7).x);
}

void fragment() {
	float broad = texture(grain,UV*vec2(.11,.17)).r;
	float fine = texture(grain,UV*1.7).r;
	float drip = texture(grain,UV*vec2(.83,.07)+.31).r;
	vec2 s = stones(UV*vec2(2.1,2.7)+(fine-.5)*.35);
	float joint = 1.-smoothstep(.02,.13,s.x);
	vec3 rock = mix(vec3(.112,.100,.080),vec3(.196,.182,.152),s.y)*(.62+.9*fine);
	vec3 mortar = vec3(.118,.112,.097)*(.7+.75*fine);
	vec3 wall = mix(rock,mortar,joint*.8);
	vec3 smooth_wall = vec3(.188,.187,.176)*(.58+.55*broad+.42*fine);
	vec3 col = mix(wall,smooth_wall,COLOR.r);
	// 위에서 흘러내린 물때와 밑동의 이끼
	float wet = smoothstep(.42,.62,drip)*smoothstep(3.6,.2,COLOR.g*4.);
	col *= mix(1.,.52,wet);
	float moss = smoothstep(1.7,.1,UV.y+(broad-.5)*2.2)*(1.-.45*COLOR.r);
	col = mix(col,vec3(.085,.105,.038)*(.7+.8*fine),moss*.72);
	ALBEDO = col;
	ROUGHNESS = .95;
	SPECULAR = .18;
	float h = (1.-COLOR.r)*(1.-joint)*(.65+.35*s.y)*.045+fine*.012;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy,NORMAL);
	vec3 r2 = cross(NORMAL,dx);
	float det = dot(dx,r1);
	float fade = clamp(1.4-length(fwidth(UV))*18.,0.,1.);
	NORMAL = normalize(abs(det)*NORMAL-sign(det)*(dFdx(h)*r1+dFdy(h)*r2)*fade);
}

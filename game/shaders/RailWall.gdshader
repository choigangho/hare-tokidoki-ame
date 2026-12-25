shader_type spatial;
// 선로 위 길을 받치는 옹벽. UV.x 는 벽을 따라간 거리(m), UV.y 는 밑에서 잰 높이(m).
// COLOR.r 이 1이면 육교 옆의 매끈한 콘크리트, 0이면 줄눈을 바른 막돌담이다. COLOR.g 는 위 갓돌까지 남은 높이다.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 rock_dark = vec3(.112,.100,.080);
uniform vec3 rock_light = vec3(.196,.182,.152);
uniform vec3 smooth_tone = vec3(.188,.187,.176);
uniform float moss_amount = .72;
uniform float streaks = 0.;
// 물이 배어 검은 이끼로 덮인 면. soot_from 은 벽을 따라 검어지기 시작하는 자리(m)
uniform float soot = 0.;
uniform float soot_from = 0.;

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5453);
}

float strip(float x) {
	float i = floor(x);
	return mix(hash(vec2(i,7.)).x,hash(vec2(i+1.,7.)).x,smoothstep(0.,1.,fract(x)));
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
	vec3 rock = mix(rock_dark,rock_light,s.y)*(.62+.9*fine);
	vec3 mortar = (rock_dark*.72+vec3(.037,.040,.039))*(.7+.75*fine);
	vec3 wall = mix(rock,mortar,joint*.8);
	vec3 smooth_wall = smooth_tone*(.58+.55*broad+.42*fine);
	vec3 col = mix(wall,smooth_wall,COLOR.r);
	// 새 옹벽에 세로로 길게 번진 빗물 자국. 위쪽이 짙고 줄마다 길이가 다르다.
	float line = strip(UV.x*2.1+.10*broad);
	float thin = strip(UV.x*9.+.25*fine+40.);
	float run = smoothstep(.45,.9,line*.55+thin*.45)*(1.-smoothstep(.1+.5*line,.35+.75*line,COLOR.g*1.15));
	col *= 1.-streaks*(.62*run+.16*thin*line+.30*(1.-smoothstep(.0,.05,COLOR.g)));
	// 검은 이끼는 넓게 번지다가 가장자리에서 얼룩으로 흩어진다. 갓돌 바로 밑과 서쪽 위는 마른 콘크리트가 남는다(N253 H000).
	float cloud = texture(grain,UV*vec2(.21,.16)+.6).r*.6+texture(grain,UV*vec2(.77,.52)).r*.4;
	float reach = UV.x-soot_from-.34*UV.y+(cloud-.25)*7.;
	float film = smoothstep(-.5,1.5,reach)*(.62+.38*smoothstep(.14,.34,texture(grain,UV*vec2(1.3,.46)+.2).r));
	col = mix(col,vec3(.021,.0215,.0175)*(.55+1.9*fine+.9*broad),film*soot);
	// 위에서 흘러내린 물때와 밑동의 이끼
	float wet = smoothstep(.42,.62,drip)*smoothstep(3.6,.2,COLOR.g*4.);
	col *= mix(1.,.52,wet);
	float moss = smoothstep(1.7,.1,UV.y+(broad-.5)*2.2)*(1.-.45*COLOR.r);
	col = mix(col,vec3(.085,.105,.038)*(.7+.8*fine),moss*moss_amount);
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

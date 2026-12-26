shader_type spatial;
// 돌 하나하나를 따로 쌓은 낡은 화강암 석축. TracedWall.gd 가 쓴다.
// COLOR.rgb 돌빛, COLOR.a 앞으로 나온 깊이, UV 벽 위의 자리(m), UV2.x 모서리에서 안쪽 3cm까지 0~1(-1이면 틈), UV2.y 돌 번호
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dent : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metres = .62;
uniform float even = .29;
uniform float old = .5;
// 회반죽이 덮은 정도와 그 그림이 놓인 자리(왼쪽 아래, 크기)
uniform sampler2D lime_map : hint_default_black, filter_linear, repeat_disable;
uniform vec4 lime_box = vec4(0.,0.,1.,1.);
uniform float pits = .5;
varying vec3 tone;
varying vec3 out_way;
varying float deep;
varying vec3 place;

float dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1.,0.)),f.x),mix(dice(i+vec2(0.,1.)),dice(i+vec2(1.,1.)),f.x),f.y);
}
float heap(vec2 p) {
	return cloud(p)*.5+cloud(p*2.1+7.)*.3+cloud(p*4.3+3.)*.2;
}
// 드문드문 박힌 동그란 알갱이
float dots(vec2 p,float few) {
	vec2 i = floor(p);
	vec2 c = vec2(dice(i+3.),dice(i+17.))*.6+.2;
	return step(few,dice(i+31.))*smoothstep(.34,.12,length(p-i-c));
}
void vertex() {
	tone = mix(pow((COLOR.rgb+.055)/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(.04045)));
	out_way = NORMAL;
	deep = COLOR.a*.5;
	place = VERTEX;
}
void fragment() {
	vec3 n = normalize(out_way);
	vec3 share = pow(abs(n),vec3(4.));
	share /= share.x+share.y+share.z;
	float spin = UV2.y*6.283;
	mat2 roll = mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)));
	vec2 shift = vec2(fract(UV2.y*7.13),fract(UV2.y*3.71));
	vec2 ax = roll*place.zy/metres+shift;
	vec2 ay = roll*place.xz/metres+shift;
	vec2 az = roll*place.xy/metres+shift;
	float light = dot(texture(rock,ax).rgb*share.x+texture(rock,ay).rgb*share.y+texture(rock,az).rgb*share.z,vec3(.3,.5,.2))/even;
	vec2 bx = texture(dent,ax).xy*2.-1.;
	vec2 by = texture(dent,ay).xy*2.-1.;
	vec2 bz = texture(dent,az).xy*2.-1.;
	bx = vec2(bx.x,-bx.y)*roll*share.x;
	by = vec2(by.x,-by.y)*roll*share.y;
	bz = vec2(bz.x,-bz.y)*roll*share.z;
	vec3 lift = vec3(by.x+bz.x,bx.y+bz.y,bx.x+by.y);

	// 깊이만큼 자리를 옮겨 읽어 옆면에서 무늬가 늘어나지 않게 한다.
	vec2 at = UV+shift*3.+vec2(.05,.4)*deep;
	float blot = heap(at*7.);
	float wide = heap(UV*1.3+11.);
	float blur = length(fwidth(UV));
	// 화강암 알갱이. 멀어져 한 점보다 작아지면 평균으로 사라진다.
	float fine = 1.-smoothstep(.0015,.005,blur);
	float coarse = 1.-smoothstep(.004,.014,blur);
	float grain = mix(.5,cloud(at*270.),fine)*.5+mix(.5,cloud(at*120.),coarse)*.5;
	// 정으로 깬 자국. 한쪽으로 조금 길게 패어 있다.
	mat2 lean = mat2(vec2(cos(spin*.2+.5),sin(spin*.2+.5)),vec2(-sin(spin*.2+.5),cos(spin*.2+.5)));
	vec2 cut = lean*at*vec2(60.,74.);
	float step_in = max(blur*50.,.08);
	float h0 = cloud(cut)+.55*cloud(cut*2.3+4.)+.3*coarse*cloud(cut*5.1);
	float hx = cloud(cut+vec2(step_in,0.))+.55*cloud(cut*2.3+4.+vec2(step_in*2.3,0.))+.3*coarse*cloud(cut*5.1+vec2(step_in*5.1,0.));
	float hy = cloud(cut+vec2(0.,step_in))+.55*cloud(cut*2.3+4.+vec2(0.,step_in*2.3))+.3*coarse*cloud(cut*5.1+vec2(0.,step_in*5.1));
	vec2 slope = vec2(hx-h0,hy-h0)/step_in*vec2(60.,74.)*lean*.0056*pits;
	float hollow = smoothstep(.75,1.25,h0);
	vec3 col = tone*mix(1.,clamp(light,.35,2.2),.45);
	col *= .50+1.*grain;
	col *= mix(1.,mix(.74,1.10,hollow),pits);
	col *= mix(vec3(1.),vec3(1.12,1.,.82),smoothstep(.42,.7,blot)*.4);
	col *= .86+.28*blot;
	// 묵은 겉이 떨어져 허옇게 드러난 자리
	float pale = smoothstep(.55,.68,heap(at*11.+5.)+.16*(1.-clamp(UV2.x,0.,1.)))*smoothstep(.42,.60,wide+.35*(UV2.y-.5));
	col = mix(col,vec3(dot(col,vec3(.34)))*vec3(1.75,1.75,1.70),pale*.65*old);
	// 반짝이는 흰 장석
	float spark = max(dots(lean*at*vec2(150.,210.),.80),dots(at*85.+5.,.93))*coarse;
	col = mix(col,vec3(.52,.51,.48),spark*.75*old);
	// 그을음과 물때
	float soot = smoothstep(.50,.72,heap(vec2(UV.x*4.2,UV.y*1.1)+2.));
	col *= mix(1.,.66,soot*old);
	// 모서리 틈에 낀 흙
	float inside = UV2.x;
	col *= mix(.16,1.,smoothstep(-.38,.03,inside))*mix(.62,1.,smoothstep(-.02,.22,inside+.2*(blot-.5)));
	slope *= smoothstep(-.1,.02,inside);
	if (inside<-.5) {
		col = tone*(.55+.9*blot)*(.75+.5*grain);
		lift *= .5;
		slope *= .5;
	}
	// 회반죽은 돌 위로 번져 너덜너덜하게 끝나고, 돌과 돌 사이에는 흙손으로 그은 줄이 남는다.
	float spread = texture(lime_map,(UV+(vec2(heap(UV*31.),heap(UV*31.+50.))-.5)*.035-lime_box.xy)/lime_box.zw).r;
	float paste = smoothstep(.40,.52,spread+(cloud(UV*95.)-.5)*.22);
	vec3 lime = vec3(.36,.355,.325)*(.60+.75*heap(UV*13.))*(.82+.36*grain)*mix(1.,.75,soot);
	if (inside>-.5) {
		lime *= mix(.5,1.,smoothstep(-.05,.16,inside+.12*(cloud(UV*40.)-.5)));
	}
	col = mix(col,lime,paste);
	lift *= mix(1.,.3,paste);
	slope *= mix(1.,.3,paste);
	vec3 up_wall = normalize(vec3(0.,1.,0.)-n*n.y);
	vec3 along = cross(up_wall,n);
	lift = lift*1.1-along*slope.x-up_wall*slope.y;
	ALBEDO = col;
	NORMAL = normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(n+lift));
	ROUGHNESS = .93;
	SPECULAR = .22;
	AO = mix(.45,1.,smoothstep(-.1,.35,inside+paste));
	AO_LIGHT_AFFECT = .25;
}

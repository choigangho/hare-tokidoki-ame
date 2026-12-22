shader_type spatial;
render_mode cull_disabled;
// N288. 돌마다 다른 돌결 위에 담 전체를 따라 흘러내린 빗물과 흙 튐을 겹친다.
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 q = UV;
	vec2 stone_uv = q*.84 + COLOR.rg * 5.;
	vec3 raw = texture(rock,stone_uv).rgb;
	float fleck = texture(rock,stone_uv*3.3).g;
	float grain = texture(cement,q*vec2(.52,1.3)).r;
	float patch = texture(rock,q*vec2(.35,.15)).g;
	float run = texture(rock,q*vec2(1.15,.073)).r;
	float edge = COLOR.b;
	float worn = smoothstep(.028,.145,patch+.33*run);
	float h = p.y-29.75;
	float wet = 1.-smoothstep(.02,.73,h+patch*1.6+.36*run);
	float moss = smoothstep(.08,.23,patch+run*.78+.22*fleck);
	vec3 base = mix(vec3(.125,.115,.10),vec3(.255,.241,.214),COLOR.r);
	base *= (.13+raw*7.5+fleck*4.4+grain*1.14)*(.71+.37*worn);
	base = mix(base,vec3(.078,.082,.045),moss*.17);
	base *= mix(vec3(1.),vec3(.49,.47,.415),wet);
	base = mix(vec3(.074,.067,.060)*(.46+grain+fleck*2.2),base,mix(.55,1.,edge));
	// 비탈 계단의 바닥선을 따라 젖은 줄눈과 잔이끼가 이어진다.
	float along = dot(p.xz-vec2(93.251,-74.317),vec2(-.639439,-.768842));
	float sill = max(0.,along*.6+.15);
	float clearance = p.y-29.6-sill;
	float damp = 1.-smoothstep(.02,.38,clearance-.26*fleck);
	float lichen = smoothstep(.27,.58,run+grain*.45+fleck*.78+.24*damp+.18*(1.-edge));
	base = mix(base,vec3(.085,.126,.037)*(.61+fleck*4.),lichen*.72);
	base *= (1.-.51*damp)*(.72+.28*smoothstep(0.,.13,31.76-p.y));
	base *= mix(vec3(.98,.94,.93),vec3(1.1,1.,.94),COLOR.g);
	float relief = raw.g+.46*fleck;
	vec3 n = normalize(NORMAL);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 a = cross(dy,n), b = cross(n,dx);
	float det = dot(dx,a);
	NORMAL = normalize(max(abs(det),.0000001)*n - sign(det)*.038*(dFdx(relief)*a+dFdy(relief)*b));
	float mineral = texture(rock,q*6.1).g;
	base *= vec3(1.18,.96,.94)*clamp(.67+mineral*4.2+grain*.8,.63,1.5);
	ALBEDO = base;
	ROUGHNESS = .86-.35*damp-.12*wet;
	// 골목의 밝은 바닥에서 올라오는 따뜻한 반사광.
	EMISSION = base*vec3(.092,.067,.042)*smoothstep(.01,.58,h);
}

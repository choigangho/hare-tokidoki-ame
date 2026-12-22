shader_type spatial;
// 크고 촉촉한 눈. 동공이 넓게 열리고 홍채는 아래쪽이 밝다.
uniform vec3 iris : source_color = vec3(.55,.38,.15);
uniform vec3 inner : source_color = vec3(.36,.34,.15);
uniform float pupil : hint_range(0.,1.) = .80;   // 어두울수록 넓어진다
uniform float blink = 0.;
void fragment() {
	vec2 p = (UV-.5)*2.;
	float r = length(p);
	// 눈꺼풀이 내려온 만큼 눈알을 걷어 뒤의 살갗이 보이게 한다
	float lid = mix(1.3,-.45,smoothstep(.05,.80,blink))-p.x*p.x*.35;
	if (p.y>lid || (blink>.05 && p.y<mix(-1.3,-.40,blink))) {
		discard;
	}
	float a = atan(p.y,p.x);
	float ray = .5+.5*sin(a*23.+sin(a*9.)*2.)*sin(a*41.+1.7);
	vec3 tint = mix(inner,iris,smoothstep(.45,.80,r+ray*.05));
	// 빛은 위에서 들어와 홍채 아래쪽에 고인다
	tint *= .62+.75*smoothstep(.45,-.75,p.y)+.10*ray;
	tint *= 1.-.70*smoothstep(.84,.97,r);
	float hole = length(p/vec2(mix(.10,.66,pupil),mix(.70,.70,pupil)));
	tint = mix(vec3(.006,.005,.007),tint,smoothstep(.90,1.10,hole));
	// 윗눈꺼풀 그늘
	tint *= 1.-.55*smoothstep(.20,.75,p.y);
	// 눈에 맺힌 하늘빛: 큰 점 하나와 맞은편 작은 점
	float spark = smoothstep(.20,.13,length((p-vec2(.24,.36))*vec2(1.,.92)));
	spark = max(spark,.55*smoothstep(.105,.055,length(p-vec2(-.27,-.33))));
	tint *= mix(1.,smoothstep(.02,.16,lid-p.y),step(.05,blink));
	ALBEDO = tint;
	EMISSION = tint*.10+vec3(.86,.92,1.)*spark*.75;
	ROUGHNESS = .06;
	SPECULAR = .45;
}

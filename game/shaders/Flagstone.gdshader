shader_type spatial;
// 모퉁이 보도의 큰 화강석 판. UV 는 건널목 틀의 자리(m), UV2 는 차도 끝에서 잰 거리와 끝을 따라간 거리(m)다.
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 wx_wet;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(12.99,78.23)))*43758.5);
}

void fragment() {
	// 판의 줄은 큰길과 나란하다. 줄마다 폭과 길이가 다르다.
	vec2 p = vec2(dot(UV,vec2(.966,.259)),dot(UV,vec2(-.259,.966)));
	float px = max(.0005,length(fwidth(UV)));
	float pair = floor(p.y/1.05);
	float y = p.y-pair*1.05;
	float split = .45+.15*step(.5,hash(vec2(pair,3.)));
	float row = pair*2.+step(split,y);
	vec2 band = y<split ? vec2(0.,split) : vec2(split,1.05);
	float unit = 1.5+.3*step(.5,hash(vec2(row,7.)));
	float x = p.x+hash(vec2(row,1.))*unit;
	float col = floor(x/unit);
	x -= col*unit;
	float cut = unit*(.40+.24*hash(vec2(col,row)));
	vec2 id = vec2(col*2.+step(cut,x),row);
	vec2 cell = x<cut ? vec2(0.,cut) : vec2(cut,unit);
	float inner = min(min(x-cell.x,cell.y-x),min(y-band.x,band.y-y));
	// 차도 쪽 끝을 따라 좁은 경계석이 한 줄 돈다.
	const float EDGE = .28;
	if (UV2.x<EDGE) {
		float run = UV2.y/.60;
		id = vec2(floor(run),-91.);
		float f = (fract(run)-.5)*.60;
		inner = min(.30-abs(f),EDGE-UV2.x);
	}
	float joint = 1.-smoothstep(.0025-px*.5,.0045+px*.8,inner);
	joint *= mix(1.,.45,smoothstep(.004,.03,px));
	float fleck = texture(grain,UV*1.7).r-.19;
	float fine = texture(grain,UV*4.3).r-.19;
	float cloud = texture(stain,UV*.11).r;
	float smear = texture(stain,UV*.43+.2).r;
	float near = 1.-smoothstep(.004,.03,px);
	float tone = .92+.13*hash(id)+near*(1.15*fleck+.95*fine)-.20*smoothstep(.30,.62,cloud)-.12*(smear-.4);
	vec3 stone = mix(vec3(.150,.166,.190),vec3(.176,.182,.188),hash(id+4.))*tone;
	// 철망 쪽 끝에는 흙과 풀때가, 줄눈에는 검은 때가 낀다.
	float soil = COLOR.r*smoothstep(.2,.62,COLOR.r+.5*(smear-.4)+.6*fleck);
	stone = mix(stone,vec3(.115,.098,.070)*(.8+2.*fleck),soil*.8);
	stone = mix(stone,vec3(.050,.048,.045),joint*.82);
	ALBEDO = stone*(1.-.34*wx_wet.x);
	ROUGHNESS = mix(.74+.14*soil,.34,wx_wet.x*(1.-joint));
	SPECULAR = .42;
}

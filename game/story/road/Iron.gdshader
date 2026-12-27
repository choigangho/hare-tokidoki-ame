shader_type spatial;
// 터널 인도의 철문. 옅은 풀색 칠이 아래부터 녹으로 일어난다.
uniform sampler2D rust : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float cloud(vec2 p) { return value(p)*.5+value(p*2.03+5.)*.27+value(p*4.1+9.)*.15+value(p*8.3)*.08; }
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = at.zy;
	float eaten = cloud(p*vec2(5.,2.4))+.55*smoothstep(-.35,-.95,p.y)+.30*smoothstep(.34,.45,abs(p.x));
	float bare = smoothstep(.60,.70,eaten);
	vec3 c = mix(vec3(.17,.23,.20)*(.8+.35*cloud(p*3.)),texture(rust,p*.9).rgb*vec3(.55,.40,.32),bare);
	// 녹물이 흘러내린 줄
	c = mix(c,vec3(.13,.060,.028),smoothstep(.55,.75,cloud(vec2(p.x*22.,p.y*.8)))*.55*(1.-bare));
	// 눌러 만든 테두리 두 칸
	float a = max(abs(p.x)-.31,abs(abs(p.y)-.45)-.33);
	c *= mix(.45,1.,smoothstep(.0,.012,abs(a)));
	ALBEDO = c;
	ROUGHNESS = mix(.48,.9,bare);
	METALLIC = .25*(1.-bare);
	NORMAL_MAP = texture(bump,p*1.4).rgb;
}

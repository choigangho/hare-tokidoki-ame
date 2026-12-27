shader_type spatial;
render_mode cull_disabled;
// 두 줄 산길. UV2.x 는 길 가운데에서 잰 거리, UV.y 는 길 따라 잰 거리(m). 터널 안은 말랐고 밖은 비에 젖었다.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 dry = vec2(160.,400.);

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float cloud(vec2 p) { return value(p)*.5+value(p*2.03+5.)*.27+value(p*4.1+9.)*.15+value(p*8.3)*.08; }

void fragment() {
	vec2 p = vec2(UV2.x,UV.y);
	vec3 c = texture(stone,p*.36).rgb*mix(.8,1.15,cloud(p*vec2(.6,.12)));
	c = mix(c,texture(stone,p*.13+.4).rgb,.35)*.72;
	vec3 n = mix(texture(bump,p*.5).rgb,texture(bump,p*2.).rgb,.35);
	// 바퀴가 지나는 자리는 닳아 매끈하다.
	float lane = abs(abs(p.x)-1.5);
	float track = smoothstep(.34,.10,abs(lane-.74));
	c *= mix(1.,.80,track);
	// 덧씌운 자리와 때운 금
	float patch_ = step(.72,hash(vec2(floor(p.y/17.),floor(p.x/3.3+.5))))*step(.25,fract(p.y/17.))*step(fract(p.y/17.),.6);
	c *= mix(1.,.66,patch_);
	float w = max(fwidth(p.y)*.5+fwidth(p.x),.002);
	float seam = abs(p.x*.7+cloud(vec2(p.y*.25,1.))*2.4-1.3+.10*cloud(p*3.));
	c *= mix(1.,.42,(1.-smoothstep(.010,.02+w,seam))*smoothstep(.48,.60,cloud(p*vec2(.3,.11)+7.)));
	// 가운데 노란 실선, 가장자리 흰 실선
	float grain = value(p*120.);
	float worn = smoothstep(.30,.52,cloud(p*vec2(6.,2.5))+.2*grain);
	float mid = (1.-smoothstep(.07,.07+w,abs(p.x)))*worn;
	float edge = (1.-smoothstep(.07,.07+w,abs(abs(p.x)-2.95)))*worn;
	c = mix(c,vec3(.62,.36,.05)*(.7+.4*cloud(p*7.)),mid*.85);
	c = mix(c,vec3(.55,.55,.52)*(.7+.4*cloud(p*7.)),edge*.85);
	// 젖은 정도. 바퀴에 묻어 들어온 물이 어귀 안쪽으로 이어진다.
	float inside = max(0.,min(p.y-dry.x,dry.y-p.y));
	float rain = 1.-smoothstep(.0,3.,inside);
	float carried = track*(1.-smoothstep(5.,46.,inside+14.*cloud(vec2(p.y*.4,p.x))));
	float wet = max(rain,carried*.8);
	float low = cloud(p*vec2(.9,.22)+3.)+.12*cloud(p*4.);
	float pool = smoothstep(.60,.66,low)*rain;
	c *= mix(1.,.50,wet);
	float r = mix(.78,.36,wet)+.10*(grain-.5);
	r = mix(r,.05,pool);
	n = mix(n,vec3(.5,.5,1.),pool*.95);
	ALBEDO = c;
	ROUGHNESS = r;
	SPECULAR = .5;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = .9;
}
